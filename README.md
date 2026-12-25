# Slosh for Linux

The Slosh bar rebuilt for KDE Plasma 6 on Wayland, with [Quickshell](https://quickshell.org). Made on CachyOS.

- **The blob** rests on the focused app, follows the cursor, and slingshots around the screen edges
- **Pills** for Start, apps, now playing, telemetry, tray, sound and clock, on any screen edge
- **Launcher, telemetry panel** with graphs, and your own **command modules**
- **A Material Design 3 search bar** for apps, files, Slosh settings, sums and the web, with results in Slosh's own look
- **Quick settings** for volume, brightness, night light, power mode and more. The plus button adds, removes and reorders them
- **Alt+Tab** of its own, with live previews or large icons, in the look you set
- **Digital vibrance** for NVIDIA cards, also on Wayland
- **A tray** that tucks its icons behind an arrow, and a button that hides the miniplayer
- **Hold and drag** an app to rearrange it; pins remember their order
- **A settings window** with search, undo, themes, motion presets, a layout editor and profiles. Every change shows at once

## Install

```bash
sudo pacman -S --needed quickshell
./install.sh
```

Slosh reserves its own space next to Plasma's panel. `./install.sh --replace-panel` also removes that panel, after saving its layout to `~/.config/slosh/plasma-layout-backup`. Slosh shows your notifications once Plasma has restarted. What goes with the panel: clipboard history, the Wi-Fi and Bluetooth menus (use System Settings) and the list of past notifications.

`./install.sh --uninstall` removes Slosh and brings back Plasma's standard panel.

## Use

| Where | Click | Middle | Right | Scroll |
|---|---|---|---|---|
| Start | Launcher | Overview | Settings | |
| Apps | Focus, minimize, next window | New window | Menu | |
| Song | Open player | Play or pause | | Volume |
| Telemetry | Panel | Task manager | Settings | Volume |
| Quick settings | Popup | Mute | Settings | Volume |

Everything except the app and tray icons can be changed under **Settings > Actions**.

For keyboard shortcuts, bind these commands in Plasma's shortcut settings:

```bash
qs -c slosh ipc call slosh launcher
qs -c slosh ipc call slosh settings
qs -c slosh ipc call slosh quick
qs -c slosh ipc call slosh press night          # or quiet, awake, power, volume (mutes)...
qs -c slosh ipc call slosh slide brightness 60  # or volume, microphone, vibrance
qs -c slosh ipc call slosh profile "my profile"
qs -c slosh ipc call slosh set bounce 70
```

## Good to know

- Settings live in `~/.config/slosh/config.json`. You can edit it by hand while Slosh runs; only what differs from the defaults is in there.
- Importing a shared profile never brings its commands along.
- Weather is off until you enter a city. The name then goes to open-meteo.com.
- Alt+Tab is shown by KWin itself, so it keeps working even when Slosh does not run. Turn it off under Settings > Alt+Tab to get the one you had before. After an update of Slosh, its look may need one login to change.
- Digital vibrance talks to the NVIDIA driver directly. Slosh sets it again after a restart. A driver update may break it until Slosh catches up; it then turns itself off.
- GPU readings support NVIDIA and AMD.
- Needs KWin for the window list. Other compositors are not supported yet.

## Tests

```bash
tests/all.sh                    # everything, side by side
tests/nested.sh 2 "python3 $PWD/tests/stress.py"
tests/nested.sh 1 "python3 $PWD/tests/mouse.py"
qml6 tests/schema_check.qml
```

`nested.sh` runs them in a headless KWin with that many monitors, away from your desktop.
