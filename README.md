<h1 align="center">
  <img src="assets/banner.svg" width="100%" alt="Slosh">
</h1>

<p align="center">
  <b>A liquid bar for KDE Plasma.</b><br>
  Flat pills, one springy blob that follows your cursor, and a setting for nearly everything.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/CachyOS-202020?style=for-the-badge&logo=cachyos&logoColor=white" alt="CachyOS">
  <img src="https://img.shields.io/badge/Plasma_6-202020?style=for-the-badge&logo=kdeplasma&logoColor=white" alt="Plasma 6">
  <img src="https://img.shields.io/badge/Wayland-202020?style=for-the-badge&logo=wayland&logoColor=white" alt="Wayland">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-202020?style=for-the-badge&labelColor=202020" alt="MIT license"></a>
</p>

<p align="center">
  <a href="#install">Install</a> &nbsp;·&nbsp; <a href="#tour">Tour</a> &nbsp;·&nbsp; <a href="#use">Use it</a> &nbsp;·&nbsp; <a href="#notes">Good to know</a> &nbsp;·&nbsp; <a href="https://github.com/mythiumv/slosh">Slosh for Windows 11</a>
</p>

<img src="screenshots/desktop.jpg" width="100%" alt="A desktop above the clouds with the Slosh bar along the bottom and its telemetry panel open">

<h2 id="install"><img src="assets/install.svg" width="100%" alt="Install"></h2>

For CachyOS with KDE Plasma on Wayland. Other Arch systems with Plasma 6 should work too.

```bash
git clone https://github.com/mythiumv/slosh-linux.git
cd slosh-linux
./install.sh
```

Run it as yourself, not with `sudo`. The installer:

1. **Gets what is missing**, such as Quickshell, with `pacman`. That also installs your pending system updates, because Arch does not support doing one without the other. pacman shows the list and asks first; Enter picks its defaults.
2. **Installs Slosh** into your home folder, starts it, and sets it to start with Plasma.
3. **Asks whether to remove Plasma's own panel.** Say no to try both side by side. If you say yes, your layout is saved first.

If pacman updated Plasma or the kernel, restart the PC afterwards.

| | |
|---|---|
| **Update** | `git pull`, then `./install.sh` |
| **Uninstall** | `./install.sh --uninstall` |

Uninstalling brings back Plasma's **standard** panel, not one you customized. Your old layout stays in `~/.config/slosh/plasma-layout-backup`, and your Slosh settings are kept.

<h2 id="tour"><img src="assets/tour.svg" width="100%" alt="Tour"></h2>

<p align="center"><img src="screenshots/bar.png" width="720" alt="Close-ups of the bar: Start, search and apps, now playing, telemetry, tray and clock"></p>

The blob rests on the app you are using, follows the cursor, and slingshots around the screen edges. The bar works on any edge of the screen.

<table>
  <tr>
    <td width="50%" align="center"><img src="screenshots/telemetry.png" width="380" alt="Telemetry panel with white graphs"></td>
    <td width="50%" align="center"><img src="screenshots/telemetry-accent.png" width="380" alt="Telemetry panel with orange graphs"></td>
  </tr>
  <tr>
    <td><b>Telemetry</b><br>CPU, GPU, memory, network and disk with graphs. A task manager is one click away, or on Ctrl+Shift+Esc.</td>
    <td><b>Your accent color</b><br>White by default. Pick any color, or let it follow the wallpaper or the album art.</td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/launcher.png" width="380" alt="Launcher with a search field and a grid of apps"></td>
    <td align="center"><img src="screenshots/settings.png" width="420" alt="Settings window on the Look page"></td>
  </tr>
  <tr>
    <td><b>Launcher and search</b><br>Finds apps, files, Slosh settings and sums, and searches the web.</td>
    <td><b>Settings</b><br>Themes, motion, a layout editor, profiles and undo. Every change shows at once.</td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/quick-settings.png" width="380" alt="Quick settings popup with volume, network, night light and power mode"></td>
    <td align="center"><img src="screenshots/emoji.png" width="380" alt="Emoji popup"></td>
  </tr>
  <tr>
    <td><b>Quick settings</b><br>Volume, brightness, night light, power mode and more. The plus button adds and removes them.</td>
    <td><b>Emoji and clipboard</b><br>Super+. for emoji, Super+V for everything you copied. Both paste into the app you were in.</td>
  </tr>
</table>

**Also in there**

- **Alt+Tab** with live previews or large icons
- **Audio Lab**: equalizer with 23 presets, bass, vocals and treble, distortion, pitch and reverb, effects such as radio or concert hall, and a volume boost up to 400% with a limiter. All off until you turn it on
- **Headphones**: search the [AutoEQ](https://github.com/jaakkopasanen/AutoEq) list for yours and link the profile to an output
- **Apps**: volume and output of each app, also in quick settings
- **Microphone**: effects, and sharing an app's sound with the people you talk to
- **Visualizer**: small frequency bars next to the tray while something plays
- **Digital vibrance** for NVIDIA cards, on Wayland
- **A tray** that tucks its icons behind an arrow, and draws them in one color
- **Command modules** that show the output of your own scripts

<sub>The hardware numbers in the pictures are made up.</sub>

<h2 id="use"><img src="assets/use.svg" width="100%" alt="Use it"></h2>

| Keys | |
|---|---|
| Super or Super+S | Search |
| Super+1 to 9 | Pinned apps |
| Super+Shift+1 to 9 | Switch desktops |
| Super+V | Clipboard history |
| Super+. | Emoji |
| Ctrl+Shift+Esc | Task manager |

| Where | Click | Middle | Right | Scroll |
|---|---|---|---|---|
| Start | Launcher | Overview | Settings | |
| Apps | Focus, minimize, next window | New window | Menu | |
| Song | Open player | Play or pause | | Volume |
| Telemetry | Panel | Task manager | Settings | Volume |
| Quick settings | Popup | Mute | Settings | Volume |

Everything except the app and tray icons can be changed under **Settings > Control > Actions**.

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

<h2 id="notes"><img src="assets/notes.svg" width="100%" alt="Good to know"></h2>

- Settings live in `~/.config/slosh/config.json`. You can edit it by hand while Slosh runs; only what differs from the defaults is in there.
- Importing a shared profile never brings its commands along.
- Searching for headphones loads AutoEQ's list from GitHub, and picking one loads its profile. Used ones stay on your computer, and nothing about your devices is sent.
- An app with an output of its own plays there without Audio Lab's effects, as those belong to the default output.
- Changing the pitch delays the sound by about 60 ms, up to 90 ms for a whole octave down. At 0 there is no delay from it.
- Weather is off until you enter a city. The name then goes to open-meteo.com.
- Alt+Tab is shown by KWin itself, so it keeps working even when Slosh does not run. Turn it off under Settings > Tools > Alt+Tab to get the one you had before. After an update of Slosh, its look may need one login to change.
- Digital vibrance talks to the NVIDIA driver directly. Slosh sets it again after a restart. A driver update may break it until Slosh catches up; it then turns itself off.
- GPU readings support NVIDIA and AMD.
- Needs KWin for the window list. Other compositors are not supported yet.
- Removing Plasma's panel also removes its Wi-Fi and Bluetooth menus (use System Settings) and its list of past notifications. Slosh shows new notifications once Plasma has restarted.

<details>
<summary><b>Tests</b></summary>

```bash
tests/all.sh                    # everything, side by side
tests/nested.sh 2 "python3 $PWD/tests/stress.py"
tests/nested.sh 1 "python3 $PWD/tests/mouse.py"
qml6 tests/schema_check.qml
```

`nested.sh` runs them in a headless KWin with that many monitors, away from your desktop.

</details>

## License

[MIT](LICENSE). Built with [Quickshell](https://quickshell.org). Headphone profiles come from [AutoEQ](https://github.com/jaakkopasanen/AutoEq) by Jaakko Pasanen (MIT) and the people who measured them. The limiter and reverb are Steve Harris's LADSPA plugins, the pitch comes from [Rubber Band](https://breakfastquay.com/rubberband/); both are installed as packages.
