---
title: Troubleshooting
description: What to do when something in Slosh does not work.
---

## Slosh is not there

Start it in a terminal, which also shows what is wrong:

```bash
qs -c slosh
```

If Quickshell complains about its Qt version, your system is only partly updated. Update everything and restart the PC:

```bash
sudo pacman -Syu
```

To see what a running Slosh reports:

```bash
qs -c slosh log
```

## Restart it

```bash
qs -c slosh kill
qs -c slosh -d
```

## A setting made it unusable

Take back the last change, or go back to a profile:

```bash
qs -c slosh ipc call slosh undo
```

To start over, close Slosh, move your settings aside and start it again. Profiles stay:

```bash
qs -c slosh kill
mv ~/.config/slosh/config.json ~/.config/slosh/config-old.json
qs -c slosh -d
```

## Super opens something else

Slosh only takes keys from Plasma's panel. If another program holds one, it keeps it. See who has it under System Settings › Shortcuts, and check that **Super shortcuts** is on under **Control › Shortcuts**.

## No notifications

Plasma keeps them to itself until it restarts after its panel is gone. Log out and in, or run:

```bash
systemctl --user restart plasma-plasmashell.service
```

## Pasting does not work

- **It only copies:** its helper is missing. Install `gcc` and `wayland`, then run `./install.sh` again.
- **One app misses the paste:** raise **Wait before pasting** under **Tools › Clipboard & emoji**.
- **A terminal:** add its name to **Terminals** there, so Slosh pastes with Ctrl+Shift+V.

## One app stays silent or plays on the wrong output

Pick the output again under the volume slider in quick settings. Apps come along, except those you gave an output of their own in Slosh. If an app like Discord still does not, set the output in its own settings to Default.

## Audio Lab

- **"PipeWire could not start it":** turn it off and on to try again.
- **An app sounds plain:** it has an output of its own. Effects belong to the default output.
- **Sound lags behind the video:** set Pitch back to 0.
- **The headphone list does not load:** it comes from GitHub, so you need to be online.

## Search finds no files

It asks Plasma's file index. Turn on File Search in System Settings and give it time to read your files.

## Alt+Tab looks old after an update

Log out and in once.

## Digital vibrance is gone

It needs an NVIDIA card. A driver update may break it until Slosh catches up; it then turns itself off.

## Still stuck

[Open an issue](https://github.com/mythiumv/slosh-linux/issues) with what you did, what happened, and the output of `qs -c slosh log`. Look through that output for private things first.
