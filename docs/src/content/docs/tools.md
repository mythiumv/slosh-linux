---
title: Tools
description: Search, launcher, telemetry, task manager, clipboard, emoji, wallpapers, Alt+Tab and the logout screen.
---

## Search and launcher

![Launcher with a search field and a grid of apps](../../../../screenshots/launcher.png)

![Typing fire finds Firefox, typing 12*34 shows 408](../../../../screenshots/launcher.gif)

Press Super or Super+S to search, or click Start for the launcher with all your apps.

Search finds apps, files, Slosh's settings and the answer to sums such as `12*(3+4)`. The last result searches the web. Files come from Plasma's file index, so they need File Search to be on in System Settings.

Which website it searches is under **Bar › Apps**, as an address with `%s` for what you typed. Leave it empty to turn that off.

## Telemetry

![Telemetry panel with orange graphs](../../../../screenshots/telemetry-accent.png)

Click the telemetry pill for CPU, GPU, memory, video memory, network and disk with graphs. Click a card to pin it to the bar, or to take it off.

## Task manager

Press Ctrl+Shift+Esc, or middle-click the telemetry pill. It lists processes by kind and shows performance graphs for each device. It reads nothing while its window is closed.

End Task closes an app and everything it started. Slosh asks first when a process belongs to the system.

To open another task manager instead, enter its command under **Tools › Telemetry**.

## Clipboard

Super+V shows everything you copied. Type to search, press Enter to paste into the app you were in, and Ctrl+P to pin an entry. Passwords that their app marks as secret are left out.

If an app misses the paste, raise **Wait before pasting** under **Tools › Clipboard & emoji**.

## Emoji

![Emoji popup](../../../../screenshots/emoji.png)

Super+. opens the emoji, with the recent ones first. Enter pastes the one you picked.

## Wallpapers

![A slanted strip of wallpapers scrolls by, one goes on the desktop and the accent color follows](../../../../screenshots/wallpapers.gif)

**Appearance › Wallpapers** searches Wallhaven, Openverse, NASA and Bing's daily pictures. Click one to put it on your desktop. It is kept in `~/Pictures/Wallpapers`, or in the folder you choose. Your search words go to the site you picked, and Slosh asks it nothing until you open the page. From Wallhaven it only shows pictures marked as safe for work.

Super+Shift+W shows the ones you have side by side. Drag the strip and let go, and the one it stops on becomes your wallpaper. You can also scroll or use the arrow keys, then click or press Enter to put one on. Above them are accent colors from the wallpaper in the middle. The first one makes the accent follow the wallpaper, and the last one is for a color of your own.

### Match fastfetch

Turn on **Match fastfetch to the wallpaper** and Slosh colors fastfetch's text with each new wallpaper. Only grays written as `38;2;r;g;b` change, or the named colors of the keys and title when there are none. Turning it off puts them back, and keeps what else you changed in the file.

It also cuts your distribution's logo out of the wallpaper, as `~/.config/fastfetch/slosh.png`. To show it in kitty:

```bash
fastfetch --logo ~/.config/fastfetch/slosh.png --logo-type kitty-direct --logo-width 32 --logo-height 14
```

The logo needs `ffmpeg` and `rsvg-convert`.

## Alt+Tab

![Alt+Tab with live previews, the blob marks the chosen window](../../../../screenshots/alttab.gif)

Slosh has its own Alt+Tab, with live previews or large icons. KWin itself shows it, so it keeps working even when Slosh does not run.

Turn it off under **Tools › Alt+Tab** to get the one you had before.

## Window snapping

![Windows are dropped at the edges, a corner and the top of the screen and snap there](../../../../screenshots/snapping.gif)

Drop a window at the left or right edge of the screen and it takes that half. A corner gives it a quarter, and the top maximizes it. Nothing shows while you drag, and dragging it away brings its old size back.

It is off at first. Turn on **Snap windows where you drop them** under **Tools › Window snapping**, where you also set the sizes, the space around windows and how close to the edge counts. Plasma's own edge snapping, with its preview, makes way meanwhile. Super and the arrow keys keep working as before.

## Leaving

Press Ctrl+Alt+Del, or the power button in the launcher or quick settings. You can lock, sleep, log out, restart, open the PC's BIOS or shut down. Pick with the mouse or with the arrow keys and Enter, and go back with Esc.

If an app is still open after ten seconds, for example because it asks about unsaved work, Slosh's screen lists it. You can go on anyway, or cancel and save first. Without an answer Plasma goes on after two minutes. When Slosh does not run, Plasma's own screen opens instead.

## Volume and brightness popup

Slosh can show volume, microphone and brightness changes itself, as a drop with the blob as the level. It is off at first. Turn on **Slosh's volume and brightness popup** under **Bar › Tray & alerts**.

Plasma then hides its own popup, and with it a few other small messages, such as the one for a changed keyboard layout. Turning Slosh's off brings them back.
