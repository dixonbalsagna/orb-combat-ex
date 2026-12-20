# Pile-On charged strikes: the sounds

Audio, 2026-12-20. Built on 3ce1cd569 (Encounter's `np-c-charge`), gated on 0791cef54. What plays is in `docs/audio/horde-sounds.md` ("Charged strikes"), which the first patch adds. Heard only with `data/fight/horde.json` `charge.enabled` on: off, the sim sends none of the cues and nothing changes.

## The patches (land together)

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-c-charge-sounds.patch` | `audio/audio_horde.gd`, `audio/audio_brawl.gd`, `audio/data/horde_cues.json`, `audio/tools/horde_sound_check.gd`, `docs/audio/horde-sounds.md`, `docs/audio/pile-on-juggle-plan.md` | Audio's |
| `grant-tools-horde-cues-schema.patch` | `tools/schemas/audio-horde-cues.schema.json`: the `charge` block | **Tools' (a grant)** |

## Measured

- Clip, off the game's players after the limiter (`wav/charged-strikes.wav`): the same match before and after, three holds each (a tap, a full hold, a spoiled one). Loudest quarter second: tap -12.0 and -12.0 dB (unchanged); full hold -12.2 to -10.8 dB; spoiled -29.7 to -23.5 dB.
- Before this, a hold was silent until its blow.
- Before the limiter a level 3 blow is 3.6 dB over a tap's. After it the gain is smaller, so level 3 also carries a second, much lower hit.
- Four seeded matches with the charge forced on: 160 holds (92 released, 68 spoiled), 92 reached a stage and each had one hum, cut once; 68 spoils, 68 fizzles; 19 charged blows landed, all heavier (the other 5 releases were spoiled on the way).

## Gates

- A fresh copy of 0791cef54 (beams in) with both patches: `horde_sound_check`, `brawl_check`, `beam_sound_check`, `warm_check` 0 failed; `validate.js` 364 files, 0 errors.
- The same copy in Orb's state: brawl, warm and tone 0 failed; `horde_sound_check` 7 failed, the thud rows that wait on Orb's pick. The check forces the charge on for its own match: 158 holds, each that reached a stage had one hum, cut once; 42 spoils, 42 fizzles.
- On f0bf8c35b, two commits earlier: all 20 audio checks, 0 failed; the validator's self-test 10721 of 10721; content screen 0; no user paths. `audio_proof_main` in Orb's state failed 25 level rows **with and without my patch**: they read main's mix, not Orb's.
- The charge is not yet a row in `tools/trial-switches.json` (Encounter's rows of 435f579e1 are a proposal), so nothing here is heard in Orb's build until it is added.

## UI

The spoil sound's class is `horde.spoil`. Legal cleared "{name}: charge lost" (RL-441); it needs its row in `ui/data/sound_captions.json`. The full-charge tick uses class `chargetick`, which has its line already.

## For Orb to judge (nobody has listened)

1. Can you tell a full hold's hit from a tap's?
2. Does the fizzle say "you lost the charge", or does it sound like another hit?
3. Is the hum loud enough to notice? It is at the duel's level, far under the hits.
