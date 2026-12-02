# The snap's sounds (Audio and Music, 2026-12-02)

Sounds for Encounter's snap on the gravity well (`docs/director/pending/snap/README.md`). **Heard only with the well and its snap on.** With the well off the sim sends none of these, and the match sounds exactly as before. All of it is made by code that AI wrote; **nobody has listened to it.**

Code: `audio/audio_snap.gd`. Numbers: `audio/data/snap_cues.json`. Check: `audio/tools/snap_check.gd`.

## Cue to sound

| The sim says | Sound | When | Peak level (before the master) |
| :--- | :--- | :--- | :--- |
| a lunge (`lunge_light`, `lunge_heavy`) whose approach is a snap | `snap.go`: a low push-off thump with a short tear of air, 0.2 s | on the tick the dart **leaves** (after the crouch), not at the press. A heavy sits lower | light -12 dBFS, heavy -10.5 |
| `snap_miss` "commit" (the rival slipped it) | `snap.miss`: a brake, air dragged down and a plant, 0.35 s | at the miss, on the one who snapped | -14 |
| `snap_miss` "escape" (the rival flew flat out or ran) | the same, lower and softer | | -16 |
| `snap_miss` "drift" (neither) | the same, lowest and softest | | -18.5 |
| `charge_in_place` (a held-away press: charging where the fighter stands) | `amb.snaphold`: a low pulsing loop that rises over 1.5 s; a heavy one sits lower | for as long as the charge is held | -24 rising to -19 |
| the stick comes back (`charge_light`, `charge_heavy`), the button is let go (`charge_feint`), or something else takes over | the loop fades out in 0.15 s | that tick | |

- **The lunge's own whoosh** (`rush.whoosh`, at the press) is unchanged. A snap is heard as: whoosh as the crouch starts, thump as the dart leaves, then the hit or the brake.
- **No sound of its own was left out.** The miss was the candidate for silence. It has one because the whoosh otherwise just ends, and a player cannot tell a miss from a blow that has not landed yet.
- **There is no cue named "snap".** Encounter's snap plays on the lunge's cues, so the push-off reads the approach's snap mark (`DirBands.SNAP`) from the sim. It only reads. If that mark is renamed, `snap_check` fails in a build with the well ("every snap that leaves has its push-off").
- **Loudness and place:** movement's rung of the ladder (`direction.md` 6.1), under every hit. Push-off priority 56, brake 54, held charge 50. Over the whoosh (-16), under a heavy hit (-3).
- **Chunky and low:** all three are in `tone_check` (heard centroid limits 800, 750 and 450 Hz).
- **Captions:** none added. The held charge has no caption line; if UI wants one for players who play with sound off, its voice class is `snap.hold`.

## To listen for, once the well is on in Orb's build

| # | Do | Listen for |
| --: | :--- | :--- |
| 1 | Press from a little way off so you snap in. | A thump as you leave, not when you press. Is it heard over the whoosh? Too much, a hundred times a match? |
| 2 | Snap at a rival who gets away. | A brake that says "missed". |
| 3 | Hold the stick away, press and keep holding. | A low charging sound that rises, and stops as soon as you let go or fly in. |
| 4 | Any of them | Anything tinny, or lost under the music? |
