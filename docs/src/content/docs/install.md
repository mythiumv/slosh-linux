---
title: Install and update
description: Install Slosh on CachyOS or another Arch system with KDE Plasma 6 on Wayland, and keep it up to date.
---

Slosh is made for CachyOS with KDE Plasma on Wayland. Other Arch systems with Plasma 6 should work too.

```bash
git clone https://github.com/mythiumv/slosh-linux.git
cd slosh-linux
./install.sh
```

Run it as yourself, not with `sudo`. It asks for your password if it needs it.

## What the installer does

1. **Gets what is missing**, such as Quickshell, with `pacman`. That also installs your pending system updates, because Arch does not support doing one without the other. pacman shows the list and asks first; Enter picks its defaults.
2. **Installs Slosh** into your home folder, starts it, and sets it to start with Plasma.
3. **Asks whether to remove Plasma's own panel.** Say no to try both side by side. If you say yes, your layout is saved first.

If pacman updated Plasma or the kernel, restart the PC afterwards.

To remove Plasma's panel without being asked, or later on:

```bash
./install.sh --replace-panel
```

:::note[What goes with Plasma's panel]
Its Wi-Fi and Bluetooth menus go too (use System Settings). Slosh shows new notifications once Plasma has restarted: log out and in, or run `systemctl --user restart plasma-plasmashell.service`.
:::

## Update

Once a day Slosh asks github.com whether there is a newer version, and your package mirrors about system updates (with `checkupdates` from `pacman-contrib`, if you have it). It shows a notification with what is new. Its button opens a terminal that gets the new version and asks before it installs. Choose what you want to hear about under **Bar › Tray & alerts › Updates**.

To look right away, open **Slosh Update** from the launcher. A notification tells you what it found.

To do it yourself, in the `slosh-linux` folder:

```bash
git pull
./install.sh
```

Your settings and profiles stay. After an update, the look of Alt+Tab may need one login to change.

## What it needs

The installer takes care of these packages: `quickshell`, `python`, `kirigami`, `plasma-workspace`, `plasma-desktop`, `pipewire`, `pipewire-audio`, `swh-plugins`, `rubberband-ladspa`, `libnotify`, `gcc` and `wayland`.

- **KWin** is needed for the window list. Other compositors are not supported yet.
- **GPU readings** support NVIDIA and AMD.
- **Digital vibrance** needs an NVIDIA card.

## Where things are

| Folder | |
|---|---|
| `~/.config/quickshell/slosh` | Slosh itself. An update replaces it, so do not edit it there |
| `~/.config/slosh` | Your settings, profiles, headphone profiles and the saved Plasma layout |
| `~/.local/share/slosh` | The clipboard history and small helper programs |

Next: [First steps](../first-steps/).
