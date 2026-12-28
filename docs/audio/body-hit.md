# The thud of one body hitting another (Audio and Music, 2026-12-26)

For an enemy sent flying into another (bowling the pack). Made by code written with AI. Nobody has listened to it.

Built, and **off** (`audio/data/scene_cues.json`, `body_hit.enabled`). Simulation's `body_hit` event isn't built, so the checks and the clip stage it by hand.

## The sound

`body.hit`, new (`audio/data/impacts.json`): two low falling tones, a soft slap under 240 Hz and a short rumble, about a third of a second. No crack and no bright noise. The tone check holds it to 400 Hz and 2% over 2 kHz (it measures 354 Hz; my heavy fist blow is 754).

## The rules

| What | Now |
| :--- | :--- |
| Speed | -8.1 dB at 600 closing speed, -2.1 at 1,500, -0.6 at 3,500; a little lower in pitch the faster |
| Barely moving | silent under 300 |
| At once | at most 2 a tick, the fastest; 3 voices |
| One run | each further hit is 3 dB quieter (to -9) and lower, for the same body or the one it struck; a second without a hit starts over |
| Next to fists | about 3 dB under a heavy blow; ranks under the warnings |
| The struck body's landing damage that tick | no fist sound on top (its effort voice stays) |

No caption: it is a hit you see.

## What it reads

Event `body_hit`: `actor` (the mover), `target` (the struck), `x`, `y`, `amount` (the closing speed). A pack body that changes slot mid-flight keeps its count.

Two things to check against the real event when it lands:
- the speed is read from `amount`;
- the landing damage is matched as a `damage` event with `victim` = `target` and `kind` = `impact`, on the same tick. Any other kind keeps its fist sound.

Not done: a sound for the held pair breaking (it comes with the grab).
