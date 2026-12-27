---
title: Tools
description: Search, launcher, telemetry, task manager, clipboard, emoji, Alt+Tab and the logout screen.
---

## Search and launcher

![Launcher with a search field and a grid of apps](../../../../screenshots/launcher.png)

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

## Alt+Tab

Slosh has its own Alt+Tab, with live previews or large icons. KWin itself shows it, so it keeps working even when Slosh does not run.

Turn it off under **Tools › Alt+Tab** to get the one you had before.

## Leaving

Press Ctrl+Alt+Del, or the power button in the launcher or quick settings. You can lock, sleep, log out, restart, open the PC's BIOS or shut down. Pick with the mouse or with the arrow keys and Enter, and go back with Esc.

Apps can still ask about unsaved work. When Slosh does not run, Plasma's own screen opens instead.

## Volume and brightness popup

Slosh can show volume, microphone and brightness changes itself, as a drop with the blob as the level. It is off at first. Turn on **Slosh's volume and brightness popup** under **Bar › Tray & alerts**.

Plasma then hides its own popup, and with it a few other small messages, such as the one for a changed keyboard layout. Turning Slosh's off brings them back.
