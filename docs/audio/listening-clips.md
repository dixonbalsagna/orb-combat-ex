# Clips Orb judges by ear (Audio and Music, rule of 2026-12-13)

**A clip Orb picks from is recorded off the game's own players, never mixed from the sounds' buffers.** (The EP's ruling, 2026-12-13.)

## Why

The first finishing-thud clips were mixed from full layers. That skips two things the game does to every sound:

- **The voice cap.** A class holds only so many voices; a new one takes the oldest one's place (`AudioVoices._take`).
- **The master limiter.** The game lifts the whole mix 5 dB and holds it at -1 dB (`mix.json` `master_limiter`), so anything over -6 dB is held down.

So the loud moments stood out more on Orb's page than they would in the game.

## How

- Events go through `AudioCues.consume`, and the cues are played by an `AudioVoices`, in real time.
- Capture on the Master bus **after** the limiter (`AudioEffectCapture`).
- **No scaling.** The file is at the level the game plays it at default volumes. A pair is current, 1.2 s of silence, then new.
- Orb's build state, unless the clip is about something else.
- Same seed for both halves, so the picks of variant and the jitter match.
- Say on the clip what is recorded this way, and that the music in it, if any, is our placeholder made by code written with AI.
- The headless engine's dummy driver does the mixing; no sound card is used. It is the desktop mix, not the browser's.

## Levels quoted in checks

`horde_sound_check` and the tables in the sound docs sum buffers, so their levels are **before** the limiter. They are right for comparing quiet sounds, and overstate the differences between sounds that go over -6 dB.
