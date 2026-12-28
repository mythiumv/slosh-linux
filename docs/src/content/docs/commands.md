---
title: Commands
description: Control Slosh from a terminal, a script or a Plasma shortcut with qs ipc.
---

Slosh listens to commands while it runs. Bind them in Plasma's shortcut settings, or use them in scripts. They all start the same way:

```bash
qs -c slosh ipc call slosh <command>
```

To list them all:

```bash
qs -c slosh ipc show
```

## Open and close

Calling the same one again closes it, except for the settings.

| Command | Opens |
|---|---|
| `launcher` | The launcher |
| `search` | Search |
| `quick` | Quick settings |
| `clipboard` | The clipboard history |
| `emoji` | Emoji |
| `calendar` | The calendar and your notifications |
| `wallpapers` | Your saved wallpapers, side by side |
| `telemetry` | Telemetry |
| `tasks` | The task manager |
| `power` | The screen to log out, restart or shut down |
| `settings` | The settings |
| `page lab` | The settings on one page |
| `open firefox` | An app, by the name of its desktop file |
| `close` | Nothing: closes everything Slosh has open |

The pages are `look`, `motion`, `walls`, `layout`, `bar`, `apps`, `system`, `clock`, `custom`, `lab`, `media`, `quick`, `stats`, `tasks`, `clips`, `switcher`, `snap`, `keys`, `actions` and `profiles`.

## Quick settings

`press` does what a click on a tile does, and `slide` moves a slider to a percentage. The names are in the [table](../quick-settings/#add-remove-and-arrange), and they work whether or not the popup shows them.

```bash
qs -c slosh ipc call slosh press night          # or quiet, awake, power, volume (mutes)...
qs -c slosh ipc call slosh slide brightness 60  # or volume, microphone, vibrance
```

Something your PC does not have answers `Not here`.

## Timer and updates

```bash
qs -c slosh ipc call slosh timer 10     # minutes, 0 stops it
qs -c slosh ipc call slosh updates      # looks now, and tells you in a notification
```

## Settings and profiles

```bash
qs -c slosh ipc call slosh get bounce
qs -c slosh ipc call slosh set bounce 70
qs -c slosh ipc call slosh undo
qs -c slosh ipc call slosh profile "my profile"
```

Values are JSON, so text and colors need quotes inside quotes:

```bash
qs -c slosh ipc call slosh set accent '"#ff7a3c"'
qs -c slosh ipc call slosh set edge '"top"'
qs -c slosh ipc call slosh set blob false
```

`set` answers with the value it has now. If that is not yours, the value did not fit. All keys are in the [settings reference](../settings/).
