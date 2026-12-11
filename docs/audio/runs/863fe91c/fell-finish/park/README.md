# fell-finish: the light that fells sounds like a finish (Audio and Music, 2026-12-11)

Brief: the EP, sprint. Pile-On's weak enemies now take three lights, and the stand-in asks that the third read as a finish, not a sponge. Built on main 863fe91c8; applies to 27e16eb70, where the tougher pack (fodder 3, bruiser 6) is already in.

## What changes

A body felled in place by a light (`horde_fall` "dropped") now plays `horde.fell`, a new synthesised thud, in place of `impact.medium` at -8 dB. It sits on top of the light's own hit. Two falling tones (135 to 52 Hz and 250 to 100 Hz), a low smack, a crunch and a little rubble; three takes. Heard centroid 525 Hz, under the medium (566) and heavy (754) hits, with 2.8% of what is heard above 2 kHz.

Inside the budget: one voice a fall (as before), the same class `horde.fall` and cap 3. Rank 46 to 48 (the "sent" fall's; a launch is 52). A bruiser's finish is a little heavier (+2.5 dB, was +4 on the old, quieter sound), a speedster's a little higher.

Not changed: the plain lights, the medium's send, the heavy's launch, any hold or freeze (the sim's), captions.

## The numbers (the blows as they play)

| | Peak | First 250 ms | Heard centroid | Audible |
| :--- | ---: | ---: | ---: | ---: |
| A light that fells nothing | -8.4 dB | -26.0 dB | 1018 Hz | 65 ms |
| Fells a fodder, before | -5.7 dB | -23.5 dB | 851 Hz | 124 ms |
| **Fells a fodder, after** | **-3.2 dB** | **-19.1 dB** | **724 Hz** | **210 ms** |
| Medium sends a fodder (unchanged) | -3.0 dB | -19.0 dB | 666 Hz | 152 ms |
| Heavy launches a fodder (unchanged) | +1.4 dB | -11.2 dB | 720 Hz | 881 ms |

| Kind | Over a plain light (before to after) | Under a heavy's launch of it, first 250 ms |
| :--- | :--- | :--- |
| Fodder | +2.5 to +6.9 dB | 7.9 dB under (peak 4.6 under) |
| Bruiser | +6.6 to +9.8 dB | 6.0 dB under (peak 3.9 under) |
| Speedster | +2.5 to +7.0 dB | 7.6 dB under (peak 4.2 under) |

## Listening pairs (`wav/`, not in the patch; 2 MB)

| Pair | What |
| :--- | :--- |
| `one-two-three-before.wav` / `-after.wav` | Three lights ending in a knock-out, three times, from a real match's cues |
| `fell-in-play-before.wav` / `-after.wav` | Ten seconds of the same seeded match, hits and falls only |

Both of a pair are rendered at the same gain, with no limiter and no per-file levelling, so the difference is the true one. They are 2 dB under the game's own level.

## Files

| File | What |
| :--- | :--- |
| `fell-finish.patch` (sha1 8bbb526700ce, +111 -6, 0 CRLF) | `audio/data/horde_cues.json` (the rule and the recipe), `audio/tools/horde_sound_check.gd` (section "the felling blow"), `audio/tools/tone_check.gd` (limit 600 Hz), `audio/audio_proof.gd` (the sound's row), `docs/audio/horde-sounds.md` |
| `records/` | The checks' output, user paths removed |

No Tools grant, no sim file, no data outside `audio/`.

## Checks

| Check | Result |
| :--- | :--- |
| `horde_sound_check` | 0 failed, on the build base and again on 27e16eb70 + the patch |
| Its new rows on the old sound | 3 fail (one voice named `horde.fell`; a fodder's and a speedster's finish under +3 dB), so they can tell |
| Every other audio check (20, with `warm_async` and `host`) and the sound proof | pass |
| `host_check` main and patched | identical logs (matches without the horde) |
| `validate.js`; self-test | 352 files, 0 errors; 10,524 of 10,524 |
| `git apply --check` on the live tree | passes |

## Not proven

- Nobody has listened. "Reads as a finish" is judged by level, length and pitch only.
- In a dense run the louder falls make the master limiter work a little more: the ten-second clip peaks 2.3 dB higher than before.
- A knock-out by an energy shot uses the same cue, so it gets the same thud.
- Co-op's two ears at once and the web build were not checked.
