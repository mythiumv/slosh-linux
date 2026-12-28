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
  <b><a href="https://mythiumv.github.io/slosh-linux/">Documentation</a></b> &nbsp;·&nbsp; <a href="#install">Install</a> &nbsp;·&nbsp; <a href="#uninstall">Uninstall</a> &nbsp;·&nbsp; <a href="https://github.com/mythiumv/slosh">Slosh for Windows 11</a>
</p>

<img src="screenshots/blob.gif" width="100%" alt="The blob stretches and springs from icon to icon as the pointer moves along the bar">

<p>
  <img src="screenshots/desktop.jpg" width="75%" alt="A desktop above the clouds with the Slosh bar along the bottom and its telemetry panel open">
  <img src="screenshots/calendar.gif" width="23.4%" alt="The calendar jumps up from the clock, the notifications come out from behind it, and a timer starts">
</p>

- **A bar of pills** on any edge of the screen, with a layout editor, themes and your accent color
- **Search and launcher** for apps, files, settings, sums and the web
- **Quick settings, telemetry and a task manager**
- **Audio Lab**: equalizer, effects, volume boost, headphone profiles and microphone effects
- **Calendar, timer and notification center**, quiet while you play
- **Wallpapers** from four sites, put on with a click, and an accent color to match
- **Clipboard history, emoji and Alt+Tab** with live previews
- **Window snapping** that shows nothing while you drag, if you turn it on
- **A log out screen** of its own
- **Profiles, custom modules and commands** for your own scripts

### Up close

<p>
  <img src="screenshots/snapping.jpg" width="75%" alt="Two windows snapped to the left and right half of the screen, with the same space all around">
  <img src="screenshots/calendar.png" width="23.4%" alt="The calendar with a timer below it and missed notifications above it">
</p>

### In motion

| Wallpapers on Super+Shift+W | Alt+Tab |
|:---:|:---:|
| <img src="screenshots/wallpapers.gif" alt="A slanted strip of wallpapers scrolls by, one goes on the desktop and the accent color follows"> | <img src="screenshots/alttab.gif" alt="Alt+Tab with live previews, the blob marks the chosen window"> |
| **Window snapping, with nothing in the way** | **Search, also for sums** |
| <img src="screenshots/snapping.gif" alt="Windows are dropped at the edges, a corner and the top of the screen and snap there"> | <img src="screenshots/launcher.gif" alt="Typing fire finds Firefox, typing 12*34 shows 408"> |

<sub>The hardware numbers, the song and the app windows in the pictures are made up.</sub>

<h2 id="install"><img src="assets/install.svg" width="100%" alt="Install"></h2>

For CachyOS with KDE Plasma on Wayland. Other Arch systems with Plasma 6 should work too.

```bash
git clone https://github.com/mythiumv/slosh-linux.git
cd slosh-linux
./install.sh
```

Run it as yourself, not with `sudo`. It installs missing packages together with your pending system updates, and asks before it removes Plasma's own panel. [What it does, step by step](https://mythiumv.github.io/slosh-linux/install/)

Slosh tells you when there is a new version. To update by hand, run `git pull`, then `./install.sh` again. What changed is under [Releases](https://github.com/mythiumv/slosh-linux/releases).

## Uninstall

```bash
./install.sh --uninstall
```

Uninstalling brings back Plasma's **standard** panel, not one you customized. Your old layout stays in `~/.config/slosh/plasma-layout-backup`, and your Slosh settings are kept.

## License

[MIT](LICENSE). Built with [Quickshell](https://quickshell.org). Headphone profiles come from [AutoEQ](https://github.com/jaakkopasanen/AutoEq) by Jaakko Pasanen (MIT) and the people who measured them. The reverb, distortion and echo work the way they do in the player [Riff](https://github.com/rootscripts/riff) (MIT). The limiter and the equalizer's filters are Steve Harris's LADSPA plugins, the pitch comes from [Rubber Band](https://breakfastquay.com/rubberband/); both are installed as packages.
