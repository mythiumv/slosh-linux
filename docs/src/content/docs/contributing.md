---
title: Tests and contributing
description: Run Slosh from its folder, test it away from your desktop, and build these docs.
---

Slosh is written in QML and runs on [Quickshell](https://quickshell.org). A few small helpers are in Python and C.

| Folder | |
|---|---|
| `core/` | Settings (`schema.js`), springs and the blob |
| `bar/`, `panels/`, `tasks/`, `settings/` | What you see |
| `services/` | Sound, apps, stats and everything else behind it |
| `scripts/`, `paste/`, `sound/` | Helpers |
| `switcher/` | Alt+Tab, which KWin loads |
| `tests/` | Tests |
| `docs/` | This website |

A new setting is one line in `core/schema.js`. The settings window, search, validation and the [settings reference](../settings/) all come from there.

## Tests

```bash
tests/all.sh                    # everything, side by side
tests/all.sh "quick basics"     # only some, by name
tests/nested.sh 2 "python3 $PWD/tests/stress.py"
tests/nested.sh 1 "python3 $PWD/tests/mouse.py"
qml6 tests/schema_check.qml
```

`nested.sh` runs them in a headless KWin with that many monitors, away from your desktop. Run `tests/all.sh` before you send a change, and add a test next to the others for what you built.

Two rules for changes: nothing may use the CPU while it is off or nothing changes, and settings people already have must survive.

## This website

It is built with [Starlight](https://starlight.astro.build) and needs Node.js:

```bash
cd docs
npm install
npm run dev
```

`npm run build` builds it and checks every link. The settings reference is written from `core/schema.js` each time.

## License

[MIT](https://github.com/mythiumv/slosh-linux/blob/main/LICENSE). Headphone profiles come from [AutoEQ](https://github.com/jaakkopasanen/AutoEq) by Jaakko Pasanen (MIT) and the people who measured them. The reverb, distortion and echo work the way they do in the player [Riff](https://github.com/rootscripts/riff) (MIT). The limiter and the equalizer's filters are Steve Harris's LADSPA plugins, the pitch comes from [Rubber Band](https://breakfastquay.com/rubberband/); both are installed as packages.
