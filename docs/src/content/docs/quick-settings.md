---
title: Quick settings
description: The popup with volume, brightness, night light, power mode and more.
---

![Quick settings popup with volume, brightness, network, night light and power mode](../../../../screenshots/quick-settings.png)

Click the quick settings button next to the clock. Middle click mutes, and scrolling over it changes the volume.

The name and number on a slider have a pill behind them, so you can read them on any accent. **Pills on sliders**, under **Tools › Quick settings**, keeps only the number's or none.

## Add, remove and arrange

The plus button turns on editing: add what is missing, remove what you never use, and drag to reorder. Only what your PC has is offered.

| Name | Does | For [commands](../commands/#quick-settings) |
|---|---|---|
| Volume | Slider, its icon mutes | `volume` |
| Microphone | Slider, its icon mutes | `microphone` |
| Brightness | Slider for your screens | `brightness` |
| Digital vibrance | Slider for stronger colors, NVIDIA only | `vibrance` |
| Equalizer | On and off | `equalizer` |
| Mic effect | On and off | `micfx` |
| Share sound | App sound into the microphone | `share` |
| Wi-Fi or Network | Wi-Fi on and off, or opens the network settings | `network` |
| Bluetooth | On and off | `bluetooth` |
| Night light | On and off | `night` |
| Do not disturb | Only urgent notifications come through | `quiet` |
| Keep awake | The screen stays on | `awake` |
| Power mode | Goes to the next one | `power` |
| Miniplayer | Hides and shows the player on the bar | `player` |
| Screenshot | Pick an area | `screenshot` |
| Lock | Locks the screen | `lock` |
| Power | Opens the [screen to log out, restart or shut down](../tools/#leaving) | `session` |

Your own [command modules](../profiles/#custom-modules) can go in there too, as `custom:` and their name.

## App volumes

Under Volume, the popup lists the apps that play something, each with its own volume. Turn that off with **App volumes in quick settings** in Audio Lab's Apps tab.

## Digital vibrance

It works on Wayland and talks to the NVIDIA driver directly. Slosh sets it again after a restart. 50% is the normal picture. A driver update may break it until Slosh catches up; it then turns itself off.
