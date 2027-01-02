# The thud of one body hitting another (Audio and Music, 2026-12-26)

For an enemy sent flying into another (bowling the pack). Made by code written with AI. Nobody has listened to it.

**On** in the data (`audio/data/scene_cues.json`, `body_hit.enabled`; 2026-12-27, the EP's word), and heard only where body hits are on: without `data/fight/bodyhit.json` (the trial row `pile_body_hits`) the sim sends no `body_hit`. So the row brings the thud with it, and there is no second switch to forget. The clip and most of the checks stage the event by hand.

## The sound

`body.hit`, new (`audio/data/impacts.json`): two low falling tones, a soft slap under 240 Hz and a short rumble, about a third of a second. No crack and no bright noise. The tone check holds it to 400 Hz and 2% over 2 kHz (it measures 354 Hz; my heavy fist blow is 754).

## The rules

| What | Now |
| :--- | :--- |
| Speed | -8.1 dB at 600 closing speed, -2.1 at 1,500, -0.6 at 3,500; a little lower in pitch the faster |
| A graze | every hit that counted is heard, the quietest at -11 dB (`silent_below` 0) |
| At once | at most 2 a tick, the fastest; 3 voices |
| One run | each further hit is 3 dB quieter (to -9) and lower, for the same body or the one it struck; a second without a hit starts over |
| Next to fists | about 3 dB under a heavy blow; ranks under the warnings |
| The struck body's landing damage that tick | no fist sound on top (its effort voice stays) |

No caption: it is a hit you see.

## What it reads

Event `body_hit`: `actor` (the mover), `target` (the struck), `x`, `y`, `amount` (the closing speed). A pack body that changes slot mid-flight keeps its count.

Read against Simulation's event and Encounter's rule: the speed is `amount`; the struck body's damage is a `damage` event with `victim` = `target` and `kind` = `impact` on the same tick, and it makes no punch. Encounter's `horde_knock` and `horde_shrug` cues stay silent, and a body broken open by the hit keeps its break sound over the thud.

Not done: a sound for the held pair breaking (it comes with the grab).
