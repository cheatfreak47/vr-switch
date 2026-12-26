#NoEnv
#NoTrayIcon
#SingleInstance Force
SetBatchLines, -1
SetRegView, 64
SetWorkingDir %A_ScriptDir%

; ================ SELF BUILDING CHECK ================
if (!A_IsCompiled) {
    ; Checks for --build flag for compilation
    Loop, % A_Args.Length()
    {
        if (A_Args[A_Index] = "--build") {
            goto Build
        }
        break
    }
}

; ================== MAIN OPERATION ==================
disabledHdrByScript := false
changedTaskbarByScript := false
changedAudioByScript := false

debugMode := false
targetCmd := ""

Loop, % A_Args.Length()
{
    arg := A_Args[A_Index]
    if (arg = "--debug" || arg = "-d") {
        debugMode := true
    } else {
        targetCmd .= (targetCmd != "" ? " " : "") . (InStr(arg, " ") ? """" . arg . """" : arg)
    }
}

; Run in debug/test mode when launched without a target command
if (targetCmd = "") {
    debugMode := true
}

svvExe := FindSoundVolumeView()
origOutDef := ""
origOutCom := ""
origInDef  := ""
origInCom  := ""
vrOutId    := ""
vrInId     := ""

if (svvExe != "") {
    audioState := GetAudioDefaultsAndTargets(svvExe)
    origOutDef := audioState.outDefault
    origOutCom := audioState.outComm
    origInDef  := audioState.inDefault
    origInCom  := audioState.inComm
    vrOutId    := audioState.vrOutId
    vrInId     := audioState.vrInId

    ; Fall back to main default if communications default is unset so restore is explicit
    if (origOutCom = "" && origOutDef != "")
        origOutCom := origOutDef
    if (origInCom = "" && origInDef != "")
        origInCom := origInDef

    ; Role 0 = Default (Console), Role 2 = Communications
    if (vrOutId != "") {
        RunWait, "%svvExe%" /SetDefault "%vrOutId%" 0,, Hide
        RunWait, "%svvExe%" /SetDefault "%vrOutId%" 2,, Hide
    }
    if (vrInId != "") {
        RunWait, "%svvExe%" /SetDefault "%vrInId%" 0,, Hide
        RunWait, "%svvExe%" /SetDefault "%vrInId%" 2,, Hide
    }
    changedAudioByScript := (vrOutId != "" || vrInId != "")

    if (changedAudioByScript)
        RestartEarTrumpet()
}

if (!debugMode) {
    if (IsGlobalHDREnabled()) {
        Send, #!b
        disabledHdrByScript := true
    }

    if (IsTaskbarAutoHideEnabled()) {
        SetTaskbarAutoHide(false)
        changedTaskbarByScript := true
    }

    if (targetCmd != "") {
        Run, %targetCmd%
    }

    ; Wait for SteamVR monitor to start, then block until VR closes
    Process, Wait, vrmonitor.exe, 30
    if (ErrorLevel != 0) {
        Process, WaitClose, vrmonitor.exe
        Process, WaitClose, vrserver.exe
    }
} else {
    MsgBox, 64, VR Audio Debug (Active), % "SoundVolumeView:`n" . (svvExe != "" ? svvExe : "[NOT FOUND]") . "`n`n"
        . "Captured Before Switch:`n"
        . "- Default Output: " . (origOutDef != "" ? origOutDef : "[none]") . "`n"
        . "- Comm Output:    " . (origOutCom != "" ? origOutCom : "[none]") . "`n"
        . "- Default Input:  " . (origInDef  != "" ? origInDef  : "[none]") . "`n"
        . "- Comm Input:     " . (origInCom  != "" ? origInCom  : "[none]") . "`n`n"
        . "Resolved VR Target IDs:`n"
        . "- Output (0 & 2): " . (vrOutId != "" ? vrOutId : "[NOT FOUND]") . "`n"
        . "- Input  (0 & 2): " . (vrInId  != "" ? vrInId  : "[NOT FOUND]") . "`n`n"
        . "Click OK to restore original devices and exit."
}

if (changedTaskbarByScript) {
    SetTaskbarAutoHide(true)
}

if (disabledHdrByScript) {
    Sleep, 500
    Send, #!b
}

if (changedAudioByScript && svvExe != "") {
    if (origOutDef != "")
        RunWait, "%svvExe%" /SetDefault "%origOutDef%" 0,, Hide
    if (origOutCom != "")
        RunWait, "%svvExe%" /SetDefault "%origOutCom%" 2,, Hide
    if (origInDef != "")
        RunWait, "%svvExe%" /SetDefault "%origInDef%" 0,, Hide
    if (origInCom != "")
        RunWait, "%svvExe%" /SetDefault "%origInCom%" 2,, Hide

    RestartEarTrumpet()

    if (debugMode) {
        afterState := GetAudioDefaultsAndTargets(svvExe)
        MsgBox, 64, VR Audio Debug (Restored), % "Attempted Restore:`n"
            . "- Default Output -> " . (origOutDef != "" ? origOutDef : "[skipped]") . "`n"
            . "- Comm Output    -> " . (origOutCom != "" ? origOutCom : "[skipped]") . "`n"
            . "- Default Input  -> " . (origInDef  != "" ? origInDef  : "[skipped]") . "`n"
            . "- Comm Input     -> " . (origInCom  != "" ? origInCom  : "[skipped]") . "`n`n"
            . "Current After Restore:`n"
            . "- Default Output: " . (afterState.outDefault != "" ? afterState.outDefault : "[none]") . "`n"
            . "- Comm Output:    " . (afterState.outComm    != "" ? afterState.outComm    : "[none]") . "`n"
            . "- Default Input:  " . (afterState.inDefault  != "" ? afterState.inDefault  : "[none]") . "`n"
            . "- Comm Input:     " . (afterState.inComm     != "" ? afterState.inComm     : "[none]")
    }
}

ExitApp

; =================== BUILD SECTION ===================
Build:
    RegRead, InstallDir, HKEY_LOCAL_MACHINE, SOFTWARE\Wow6432Node\AutoHotkey, InstallDir
    if (ErrorLevel) {
        RegRead, InstallDir, HKEY_LOCAL_MACHINE, SOFTWARE\AutoHotkey, InstallDir
    }
    if (ErrorLevel) {
        MsgBox, 48, Error, AutoHotkey installation not found.
        ExitApp
    }
    ScriptName := SubStr(A_ScriptName, 1, InStr(A_ScriptName, ".",, 0) - 1)
    if FileExist(ScriptName . ".ico") {
        RunWait, "%InstallDir%\Compiler\ahk2exe.exe" /in "%A_ScriptFullPath%" /out "%A_WorkingDir%\%ScriptName%.exe" /icon "%ScriptName%.ico"
    } else {
        RunWait, "%InstallDir%\Compiler\ahk2exe.exe" /in "%A_ScriptFullPath%" /out "%A_WorkingDir%\%ScriptName%.exe"
    }
    MsgBox, 64, Success, Compiled successfully!
    ExitApp

; ================= HELPER FUNCTIONS =================
IsEarTrumpetInstalled() {
    root := "Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages"
    Loop, Reg, HKCU\%root%, K
    {
        if (InStr(A_LoopRegName, "40459File-New-Project.EarTrumpet_") = 1)
            return true
    }
    return false
}

RestartEarTrumpet() {
    Process, Exist, EarTrumpet.exe
    if (!ErrorLevel)
        return

    if (!IsEarTrumpetInstalled())
        return

    Process, Close, EarTrumpet.exe
    Sleep, 200
    Run, explorer.exe shell:AppsFolder\40459File-New-Project.EarTrumpet_1sdd7yawvg6ne!EarTrumpet,, Hide
}

FindSoundVolumeView() {
    candidates := [ "C:\tools\NirLauncher\NirSoft\SoundVolumeView.exe"
                , "C:\tools\soundvolumeview\SoundVolumeView.exe"
                , "C:\tools\SoundVolumeView\SoundVolumeView.exe"
                , A_ProgramFiles . "\NirSoft\SoundVolumeView\SoundVolumeView.exe" ]

    for _, path in candidates {
        if FileExist(path)
            return path
    }

    tempOut := A_Temp . "\svv_where.txt"
    RunWait, %ComSpec% /c where SoundVolumeView.exe > "%tempOut%" 2>nul,, Hide
    if FileExist(tempOut) {
        FileRead, foundPath, %tempOut%
        FileDelete, %tempOut%
        foundPath := Trim(foundPath, " `r`n")
        if (foundPath != "" && FileExist(foundPath))
            return StrSplit(foundPath, "`n", "`r")[1]
    }

    if FileExist("C:\tools") {
        Loop, Files, C:\tools\SoundVolumeView.exe, R
        {
            return A_LoopFileFullPath
        }
    }

    return ""
}

GetAudioDefaultsAndTargets(svvExe) {
    result := { outDefault: "", outComm: "", inDefault: "", inComm: "", vrOutId: "", vrInId: "" }
    csvPath := A_Temp . "\svv_audio_dump.csv"
    if FileExist(csvPath)
        FileDelete, %csvPath%

    RunWait, "%svvExe%" /scomma "%csvPath%",, Hide
    if !FileExist(csvPath)
        return result

    FileRead, csvText, %csvPath%
    FileDelete, %csvPath%

    idxDefault := 0
    idxType    := 0
    idxDir     := 0
    idxId      := 0
    idxName    := 0

    Loop, Parse, csvText, `n, `r
    {
        if (Trim(A_LoopField) = "")
            continue

        cols := ParseCsvLine(A_LoopField)

        if (A_Index = 1) {
            for i, colName in cols {
                clean := Trim(colName)
                if (clean = "Default")
                    idxDefault := i
                else if (clean = "Type")
                    idxType := i
                else if (clean = "Direction")
                    idxDir := i
                else if (clean = "Command-Line Friendly ID")
                    idxId := i
                else if (clean = "Name" && idxName = 0)
                    idxName := i
            }
            if (!idxDefault)
                idxDefault := 5
            if (!idxType)
                idxType := 4
            if (!idxId)
                idxId := 10
            if (!idxName)
                idxName := 1
            continue
        }

        if (cols.Length() < idxId)
            continue

        defVal  := Trim(cols[idxDefault])
        devType := Trim(cols[idxType])
        devDir  := idxDir ? Trim(cols[idxDir]) : ""
        devId   := Trim(cols[idxId])
        devName := Trim(cols[idxName])

        if (devId = "")
            continue

        ; Only consider actual audio endpoints, skipping Application / Subunit entries
        isDeviceEndpoint := (devType = "Device" || InStr(devId, "\Device\") > 0)
        if (!isDeviceEndpoint)
            continue

        isRender  := (devDir = "Render"  || InStr(devId, "\Render") > 0  || InStr(defVal, "Render") > 0)
        isCapture := (devDir = "Capture" || InStr(devId, "\Capture") > 0 || InStr(defVal, "Capture") > 0)

        ; Resolve exact Device Command-Line Friendly IDs for SteamVR endpoints
        if (result.vrOutId = "" && isRender && (devName = "Steam Streaming Speakers" || InStr(devId, "Steam Streaming Speakers") > 0))
            result.vrOutId := devId
        if (result.vrInId = "" && isCapture && (devName = "Steam Streaming Microphone" || InStr(devId, "Steam Streaming Microphone") > 0))
            result.vrInId := devId

        if (defVal = "")
            continue

        isComm := InStr(defVal, "Communications") > 0

        if (isRender) {
            if (result.outDefault = "" && !isComm)
                result.outDefault := devId
            if (result.outComm = "" && isComm)
                result.outComm := devId
        } else if (isCapture) {
            if (result.inDefault = "" && !isComm)
                result.inDefault := devId
            if (result.inComm = "" && isComm)
                result.inComm := devId
        }
    }

    return result
}

ParseCsvLine(line) {
    fields := []
    cur := ""
    inQuotes := false
    i := 1
    len := StrLen(line)
    while (i <= len) {
        ch := SubStr(line, i, 1)
        if (ch = """") {
            if (inQuotes && SubStr(line, i + 1, 1) = """") {
                cur .= """"
                i++
            } else {
                inQuotes := !inQuotes
            }
        } else if (ch = "," && !inQuotes) {
            fields.Push(cur)
            cur := ""
        } else {
            cur .= ch
        }
        i++
    }
    fields.Push(cur)
    return fields
}

IsTaskbarAutoHideEnabled() {
    VarSetCapacity(abd, A_PtrSize = 8 ? 48 : 36, 0)
    NumPut(A_PtrSize = 8 ? 48 : 36, abd, 0, "UInt")
    state := DllCall("Shell32\SHAppBarMessage", "UInt", 0x4, "Ptr", &abd, "UInt")
    return (state & 0x1) != 0
}

SetTaskbarAutoHide(enable) {
    VarSetCapacity(abd, A_PtrSize = 8 ? 48 : 36, 0)
    NumPut(A_PtrSize = 8 ? 48 : 36, abd, 0, "UInt")
    offset := A_PtrSize = 8 ? 40 : 32
    NumPut(enable ? 0x1 : 0x2, abd, offset, "UPtr")
    DllCall("Shell32\SHAppBarMessage", "UInt", 0xA, "Ptr", &abd, "UPtr")

    if (IsTaskbarAutoHideEnabled() != enable) {
        key := "Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3"
        RegRead, hexVal, HKCU, %key%, Settings
        if (!ErrorLevel && StrLen(hexVal) >= 18) {
            byteVal := "0x" . SubStr(hexVal, 17, 2)
            byteNum := byteVal + 0
            newByte := enable ? (byteNum | 0x01) : (byteNum & ~0x01)
            newHex := Format("{:02X}", newByte)
            updatedHex := SubStr(hexVal, 1, 16) . newHex . SubStr(hexVal, 19)
            RegWrite, REG_BINARY, HKCU, %key%, Settings, %updatedHex%
            SendMessage, 0x1A, 0, "TraySettings", , 0xFFFF
        }
    }
}

IsGlobalHDREnabled() {
    root := "SYSTEM\CurrentControlSet\Control\GraphicsDrivers\MonitorDataStore"
    hKey := 0
    if (DllCall("RegOpenKeyEx", "UInt", 0x80000002, "Str", root, "UInt", 0, "UInt", 0x20019, "UInt*", hKey) != 0)
        return false

    index := 0
    VarSetCapacity(name, 260)
    hdrEnabled := false

    while (DllCall("RegEnumKeyEx", "UInt", hKey, "UInt", index, "Str", name, "UInt*", 260, "UInt", 0, "UInt", 0, "UInt", 0, "UInt", 0) = 0) {
        fullPath := root . "\" . name
        RegRead, hdrValue, HKLM, %fullPath%, HDREnabled
        if (ErrorLevel = 0 && hdrValue = 1) {
            hdrEnabled := true
            break
        }
        index++
    }

    DllCall("RegCloseKey", "UInt", hKey)
    return hdrEnabled
}
