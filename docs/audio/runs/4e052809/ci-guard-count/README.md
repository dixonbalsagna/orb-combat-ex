# CI fix: the horde sound check's guard count

**Red on f87c38216**, "three matches of lights: 855 knocks said, 0 guards met by a blow, 167 blocked sounds". Reproduced on 4e0528091 with the same numbers.

**Cause: the check's count, not the game.** It counted a guard as met only when the blow's damage was kind `light` or `medium`. Encounter's slice A as landed sends a guarded blow's damage as kind `guard` (`sim/director/horde.gd`, the light path). That matches the cue contract. The cut of slice A that the row was first run against sent the blow's own weight, and the row was not re-run on the landed one.

**The fix** (`ci-guard-count.patch`, one line of `audio/tools/horde_sound_check.gd`): `guard` counts as a blow too. No sound, data or game change.

**Run on a copy of 4e0528091 with the patch**

| Check | Result |
|---|---|
| horde_sound_check, main's data | 0 FAIL; 167 guards met, 167 blocked sounds |
| horde_sound_check, Orb's state | 7 FAIL, the known thud rows (`../fell-vs-chunky/`); the guard row passes, 202 and 202 |
| audio_proof_main (same CI job, after the failed step) | 0 FAIL |
| render/vfx effects_check (same) | 0 FAIL |
