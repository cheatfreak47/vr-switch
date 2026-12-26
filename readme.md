# vr-switch

AutoHotkey v1 wrapper for SteamVR on Windows. Sets up your desktop before launch, waits for VR to close, and puts things back afterward.

## Why

- Auto-hidden taskbars are annoying in VR because pointer hover at the screen edge is unreliable.
- HDR over VR streaming messes up colors.
- Audio switching is tedious to do by hand every session.

## What it does

- Audio (if `SoundVolumeView.exe` is present): saves current output and communications defaults, switches to `Steam Streaming Speakers` and `Steam Streaming Microphone`, and restores them on exit. Anytime switches happen, it also restarts [EarTrumpet](https://eartrumpet.app/), if installed.
- HDR: checks if HDR is enabled and sends `Win + Alt + B` to turn it off (normal mode only).
- Taskbar: disables auto-hide for the session (normal mode only).
- Process wait: runs your command, waits up to 30s for `vrmonitor.exe`, then blocks until both `vrmonitor.exe` and `vrserver.exe` exit.
- Cleanup: re-enables taskbar auto-hide, waits 500ms and toggles HDR back if it was disabled by the script, then restores audio defaults.

## Requirements

- [AutoHotkey v1.1](https://www.autohotkey.com/)
- [NirSoft SoundVolumeView](https://www.nirsoft.net/utils/sound_volume_view.html) (`SoundVolumeView.exe`, checked in `C:\tools\NirLauncher\NirSoft\`, `C:\tools\soundvolumeview\`, `C:\tools\SoundVolumeView\`, `%ProgramFiles%\NirSoft\SoundVolumeView\`, `PATH`, and recursively under `C:\tools`)

## Build

Compile `vr-switch.ahk` to `vr-switch.exe` first so argument forwarding and process watching behave properly:

```text
vr-switch.ahk --build
```

Uses `ahk2exe.exe` from the AutoHotkey install and grabs `vr-switch.ico` if it is in the same folder.

## Usage

### SteamVR launch options

Steam Library -> SteamVR -> Properties -> General -> Launch Options:

```text
"C:\Path\To\vr-switch.exe" %command%
```

### CLI / debug mode

```text
vr-switch.exe [--debug | -d] [command...]
```

- Normal: applies changes, waits for SteamVR, restores on exit.
- Debug/test: no args (or `--debug` / `-d`). Skips HDR, taskbar, and VR process waits; shows before/after audio `MsgBox` dialogs.

## Caveats

- `Win + Alt + B` is a toggle, not an explicit state setter, so outside changes can flip it backward on exit.
- Endpoint matching is hardcoded to `Steam Streaming Speakers` and `Steam Streaming Microphone`.
- No `OnExit` handler, so killing the script mid-session skips restore.
