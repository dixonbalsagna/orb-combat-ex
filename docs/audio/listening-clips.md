# Clips Orb judges by ear (Audio and Music, rule of 2026-12-13)

**A clip Orb picks from is recorded off the game's own players, never mixed from the sounds' buffers.** (The EP's ruling, 2026-12-13.)

## Why

The first finishing-thud clips were mixed from full layers. That skips two things the game does to every sound:

- **The voice cap.** A class holds only so many voices; a new one takes the oldest one's place (`AudioVoices._take`).
- **The master limiter.** The game lifts the whole mix 5 dB and holds it at -1 dB (`mix.json` `master_limiter`), so anything over -6 dB is held down.

**Measured the same day, the worry about the first thud clips did not hold.** Recorded with the limiter on and off, no blow in them reached it (loudest -1.4 dB), and the cap drops nothing from them, so their balance was the game's. The rule stands because neither is true of every sound: seven two-layer sounds do lose a layer to the cap, and a crowded fight or music on top can reach the limiter.

## How

- Events go through `AudioCues.consume`, and the cues are played by an `AudioVoices`, in real time.
- Capture on the Master bus **after** the limiter (`AudioEffectCapture`).
- **No scaling.** The file is at the level the game plays it at default volumes. A pair is current, 1.2 s of silence, then new.
- **No music and no ambient beds** unless the clip is about them: free the players' music player (it starts the menu loop by itself).
- A take the machine was too busy to record cleanly is thrown away and recorded again.
- Orb's build state, unless the clip is about something else.
- Same seed for both halves, so the picks of variant and the jitter match.
- Say on the clip what is recorded this way, and that the music in it, if any, is our placeholder made by code written with AI.
- The headless engine's dummy driver does the mixing; no sound card is used. It is the desktop mix, not the browser's.

## Levels quoted in checks

`horde_sound_check` and the tables in the sound docs sum buffers, so their levels are **before** the limiter and before the voice cap. To know what a player hears, record it.
