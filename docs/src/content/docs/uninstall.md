---
title: Uninstall
description: Remove Slosh and get Plasma's panel back.
---

In the `slosh-linux` folder:

```bash
./install.sh --uninstall
```

:::caution[You get Plasma's standard panel]
Uninstalling brings back Plasma's **standard** panel, not one you customized. Your old layout stays in `~/.config/slosh/plasma-layout-backup`.
:::

It also gives Plasma its shortcuts, its Alt+Tab and its edge snapping back.

## What stays

- Your settings and profiles, in `~/.config/slosh`
- What you copied, in `~/.local/share/slosh/clipboard`
- The packages pacman installed, as other programs may use them by now

Installing again picks your settings up where you left them. If you want nothing left, delete those two `slosh` folders yourself. That also deletes the backup of your Plasma layout.
