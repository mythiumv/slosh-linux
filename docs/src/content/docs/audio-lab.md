---
title: Audio Lab
description: Equalizer, tone, effects, volume boost, headphone profiles, app outputs and microphone effects.
---

Audio Lab is under **Sound › Audio Lab** in the settings. Everything in it is off until you turn it on, and then it works for all you hear.

## Sound

- **Equalizer:** 23 presets, from Deep bass to Footsteps, or your own. Save yours under a name.
- **Tone:** Bass Boost, Bass, Vocals and Treble. **Strength** decides how strongly they and the equalizer act; below 0 it turns them around.
- **Effects:** Distortion, Pitch, Echo and Reverb with its Room size and Damping. Distortion, Echo and Reverb are laid over the song.
- **Moods:** slowed style, nightcore style, 8D, vinyl, radio, concert hall, next room and underwater.
- **Sound Boost:** lets the volume go up to 400%. A limiter keeps it from clipping.

A slider's **Boost** button lets it go further. How far is under **Boost limits**.

**Your sounds** keeps the whole tab under a name. **Everything back to neutral** clears it.

:::caution[Mind your ears]
Turn the volume down before you use Sound Boost or a slider's Boost, above all with headphones.
:::

:::note[Pitch adds a delay]
Changing the pitch delays the sound by about 60 ms, up to 90 ms for a whole octave down. You can notice that in videos and games. At 0 there is no delay from it.
:::

## Headphones

Search the [AutoEQ](https://github.com/jaakkopasanen/AutoEq) list for your headphones to even out their sound. Turn on **Always use it with** this output, and the profile comes and goes with that output.

You can also open a ParametricEQ or GraphicEQ file of your own.

Searching loads AutoEQ's list from GitHub, and picking headphones loads their profile. Used ones stay on your computer, and nothing about your devices is sent.

## Apps

Each app that plays something has a volume and an output here. An app with an output of its own plays there without Audio Lab's effects, as those belong to the default output. The exception is an app with a sound of its own.

## App sounds

Give an app a sound of its own, such as more bass for your music while calls stay clean. Pick the app, turn it on, and it has its own equalizer, tone, effects and moods. Your saved presets and sounds work there too.

- It plays with its own sound **instead of** the one under **Sound**, not on top of it. Left neutral, it is simply clean.
- The headphone profile and Sound Boost still apply, as long as the app plays on the default output.
- It is remembered for the next time the app opens. Turned off, what you had set is kept.
- **Undo** does not cover this tab.

Each app with its own sound takes some 50 MB of memory, and a little processor time while it plays. Other volume controls may show it as an output named "Slosh: " and the app. App sounds stay on this computer: they are not part of your profiles.

## Microphone

- **Effects:** potato, microwave, walkie-talkie, robot, underwater, phone, or your own. Every app that listens to your microphone hears it.
- **Hear yourself** lets you check it. Use headphones, or it will howl.
- **Share sound into the microphone:** pick apps, and the people you talk to hear them along with your voice.
- **Levels:** boost a quiet microphone up to 500%, or lock its volume so apps cannot change it.

## Visualizer

Small frequency bars show next to the tray while something plays. A bigger one is a module you can add under **Bar › Layout**. Both read nothing while it is quiet.
