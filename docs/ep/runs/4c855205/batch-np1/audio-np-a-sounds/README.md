# Parked: the sounds for NP slice A (the knock, and a bruiser's guard)

Audio, 2026-12-20. Game Design's rulings of 20 December, sections 3 and 1; Encounter's `docs/director/pending/np-a-knock-tough`.

`np-a-sounds.patch` (444fd4d0bff0): `audio/audio_horde.gd`, `audio/audio_brawl.gd`, `audio/data/horde_cues.json`, `audio/tools/horde_sound_check.gd`, `docs/audio/horde-sounds.md`. No grant.

**It can land with slice A or before it.** It applies on 03828966b, also after `fell-vs-chunky`. The cues only come with slice A's switches on, so until then nothing changes. **It must not land after the switches go on:** without it, `horde_sound_check` fails on the two cues the data doesn't know.

| Cue | Sound |
| :--- | :--- |
| `horde_knock` | silent, with its reason: the blow's own hit is the sound |
| `horde_guard` | the blow it met sounds as the fight's blocked hit, lower (pitch ×0.8, 1 dB under), `[blocked]`. One guard blocks one hit; the cue and the damage can come in either order |

A guarded bolt keeps its bolt sound.

## Runs (one Godot at a time, below normal; slice A's three patches applied in scratch)

| Run | Result |
| :--- | :--- |
| Main's data: `horde_sound_check`, `brawl_check` | 0 failed each, 0 script errors |
| A real match row with both switches on in memory, guard from wave 1 | 877 knocks, 194 guards met by a blow, 194 blocked sounds, no unknown cue |
| Orb's state: `horde_sound_check`, `brawl_check` | `brawl_check` 0 failed. `horde_sound_check` 7 failed, the known thud, half and knock-sound rows that `fell-vs-chunky` fixes; the new rows pass (real match: 864 knocks, 201 guards, 201 blocked sounds) |

Nobody has listened. Slice A's slide is as tested on 20 December; if Encounter re-cuts it, the check's real row needs one more run.
