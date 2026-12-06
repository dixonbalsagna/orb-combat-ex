# A-QA-11 re-check of GB-002, GB-003, GB-005, GB-006, GB-007 on current main (QA, 2026-12-06)

**Tree:** main `7ead0e3d`, exported clean (git archive, no docs, research, art concepts), imported, headless, fresh isolated data folder, at most 3 Godot jobs, below-normal priority. 74 commits touched the sim, camera, animation, VFX and tools since the last re-check (eed10810, 2026-12-01). **Nothing here was seen in a picture:** a headless run reads numbers, not the screen.

| ID | Check run | Result on 7ead0e3d | Mark |
| :--- | :--- | :--- | :--- |
| GB-002 (pale aura in the far sky) | `render/tools/sky_check.gd` | passes: by default nothing parts at tier 4 at camera 0 and 3,000 up; the reaction runs only under `--skyreact` | fixed (632f6c9) |
| GB-003 (split camera jolts on a knock-away) | `launch_shots_check.gd --fights=3 --ticks=3600`; `split_sweep.gd --seeds=3,10,17 --ticks=3600` | 1,242 checks pass, largest jolt 0.046 of the screen against 0.06 (0.048 last time); the sweep passes, sim hash equal with and without the rig | fixed (d7323551) |
| GB-005 (mountain tumbles gain momentum) | `run-arm.js --count=60 --jobs=3`, Easy, whole ring (the batch of cf909e93) | `5c.long` 0.0% (limit 20%; 24.5% at cf909e93); `slope.speedCap` 1.25 still in `data/biomes/contact.json`; `5c.bounces` 1.07 in its 1.0 to 1.3 band | fixed (2c4c0de7) |
| GB-006 (launched feet first) | `render/anim/tools/lead_scan.gd --strict --max=40`, seeds 4,12345,7,99,5,6,8,9, 3,000 ticks | 0 feet-first frames that are not a tumble in 48,000 fighter-frames (5 last time; budget 40) | fixed (cce8a59) |
| GB-007 (rocks ride along) | `render/vfx/tools/effects_check.gd` | passes: a dashing fighter keeps no rock, the nearest piece 496 units from him after 40 ticks (3 fighter heights is 225) | fixed (0c1d39f7) |

None is "still there", so no owner is needed for the five. **Not seen in play** (GB-002, GB-003, GB-006 were reported by Orb on web builds): the checks cannot show the picture, so the entries stay "fixed, not seen" until Orb or a clip says otherwise; GB-005 and GB-007 stay closed.

**Found on the way, not among the five** (World's, as before): the §5c batch's `5c.bounces.cap` FAIL (169 cases of 1,051 launches with more bounces than the tier's cap; 100 of 247 at tier 1 and 69 of 183 at tier 2, none at tiers 3 and 4) and `5c.firstContacts.low` FAIL (110 of 336 first contacts at tiers 1 and 2 are a ground bounce, band 0). They read bounces, not speed, and are the neighbours of PR-009. Rows: `gb005-rows.md`.
