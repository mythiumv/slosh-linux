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

<img src="screenshots/desktop.jpg" width="100%" alt="A desktop above the clouds with the Slosh bar along the bottom and its telemetry panel open">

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

<sub>The hardware numbers in the picture are made up.</sub>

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
