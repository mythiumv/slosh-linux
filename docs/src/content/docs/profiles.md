---
title: Profiles and custom modules
description: Save, share and restore your setup, and put the output of your own scripts on the bar.
---

## Profiles

A profile is a full copy of your settings. Under **Profiles** in the settings you can save the current ones under a name, switch between profiles, overwrite and delete them. Undo brings back what you had before a switch.

A command switches too:

```bash
qs -c slosh ipc call slosh profile "my profile"
```

### Share your look

**Copy my look** puts a short code on the clipboard, starting with `slosh:`. Send it to a friend. They paste it under **Profiles**, see a small preview, and press **Melt into it**: the bar melts into a puddle, changes, and rises again in your look. **Bring back my old look** goes back.

In it are colors, shapes, motion, clock formats and the bar's layout. Left out are commands, custom modules, pinned apps, your city, wallpapers and shortcuts, and theirs stay as they were.

![The bar melts into a puddle, changes color and rises again in a new look](../../../../screenshots/melt.gif)

### Share your whole setup

**Copy settings to share** puts them on the clipboard as text. Check it for private commands before you post it.

**Import from clipboard** takes such a text. A shared setup never brings along commands, microphone effects, sound sharing, or anything tied to the other PC's headphones and volume boost. Yours stay as they were.

### The file

Settings live in `~/.config/slosh/config.json`, and profiles in the `profiles` folder next to it. You can edit `config.json` by hand while Slosh runs. Only what differs from the defaults is in there:

```json
{
  "profile": "",
  "values": {
    "accent": "#ff7a3c",
    "bounce": 60
  }
}
```

The [settings reference](../settings/) has every key. If the file cannot be read, Slosh says so and leaves it alone.

## Custom modules

A custom module shows the first line a command prints, and runs commands of yours on click and scroll. Add one under **Bar › Custom modules**.

| Field | |
|---|---|
| Name | Shown when you point at it |
| Icon | An icon name, may be empty |
| Command | Prints the text |
| Every, in seconds | How often it runs |
| On click, middle click, right click, scroll up, scroll down | Commands to run |

Commands run in `sh` as you. For example, this shows how full your home folder's disk is:

```bash
df -h --output=pcent ~ | tail -1
```

And this shows the kernel you are running:

```bash
uname -r
```

On a bar at the left or right edge there is no room for text, so give the module an icon.

:::tip
Every command starts a process. Once a minute is plenty for most things.
:::

A module can also be a button in [quick settings](../quick-settings/).
