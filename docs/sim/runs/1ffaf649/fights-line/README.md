# fights-line: fights_check's swap row leaves out the rings' line (Simulation, 2026-12-21, urgent)

CI went red on c342d52a5, after rings step 1 (13aac01e8) landed: job "Godot headless checks 2 of 3", the fights check (`--ci`), "every field of a fight goes with it (21 fields; left behind: line)", plus two script errors reading `frame` on an empty object.

Cut on 522bf5ea4. It applies on 1ffaf6496. Gates: `docs/sim/runs/522bf5ea4/fights-line/gates.txt`.

## The patch

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `fights-line.patch` | 6abbfe44 | `sim/core/tools/fights_check.gd` (the swap row) | Simulation's |

The game's code is unchanged. It applies with `git apply`; 0 CR bytes.

## The cause

The swap row marks every field of a fight's record, enters the other fight, and asks that each field went with its fight to the field of the same name in the state. Rings step 1 added `Fight.line`, a split fight's own line. It's a record of its own: `SimRings.swapLine` exchanges its fields (the frame, the swing, the poses and the strip's marks) with the state's line fields every time a fight is entered. The state has no field called `line`, so the row read it as left behind, and its mark (an empty object) reached `swapLine`, which read `.frame` on it.

## The fix

The row leaves `line` out (`NOT_S`), with the reason in the check. `rings_check` already covers the line's swap: the hash sees each fight's own line, a rollback mid-split replays the same ticks, and the live state shares no arrays. The row still counts 20 fields, its floor.

## Gates

- On HEAD the row fails as CI did: 21 fields, `line` left behind, 5 script errors.
- With the patch, all 14 steps of CI's job (godot-sim) pass:
  - fights `--ci` (20 fields, none left behind) and its negative control;
  - power and rec, each with its negative control;
  - press_decides, match_recorder, match_end, stray_beam, aim_throw, launch_cone;
  - launch_tier and its negative control.
- The CI data job: 43 of 43 steps pass on 1ffaf6496 with the patch.

## Lesson

My rings gates didn't run fights_check: it sat in a CI job I didn't sample. From now on, a park that touches `stage.gd` or a fight's record runs the whole godot-sim job.
