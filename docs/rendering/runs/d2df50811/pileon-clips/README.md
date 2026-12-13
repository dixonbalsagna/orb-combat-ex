# The seven Pile-On clips and their held-camera retakes, run (Rendering, 2026-12-12)

**The park works and is ready to land.** Four of the seven clips fail, the four expected to, and every retake names **Camera**. The three others pass. The one-player fight I found at the look gate is Camera's too, and Camera's two new patches don't change it.

Run on main at `d2df50811` with `pileon-hook.patch` (`2fc6c5f2`) and Tools' `pileon-tools-grant.patch` (`a8d9990ffcc8`), exported in Orb's full state, Reduce flashing on.

## The clips

The worst of four readings (two sizes, full and half scale). Our gate is 2.5. A clip also fails if either stricter reading is over 3.

| Clip | Worst reading | Stricter area test | Result | Expected |
| :--- | ---: | ---: | :--- | :--- |
| Town, night, 1 player | 2 | 2 | pass | pass |
| Town, noon, 1 player | 2.5 | 3 | pass, no room to spare | pass |
| Open sky, night, 2 players (the control) | 2.5 | 3 | pass, no room to spare | pass |
| Town, night, 2 players | 3 | 3 | **over our gate** | fail |
| Town, noon, 2 players | 4.5 | 4.5 | **fail** | fail |
| Pale towers, night, 2 players | 3 | 5 | **fail** | fail |
| Town, second fight, night, 2 players | 3 | 4.5 | **fail** | fail |

## Whose they are

Each failed clip was taken again as the same fight with the camera held still. All eight retakes (four clips, two sizes) go to **Camera** by QA's rule:

| Clip | Size | Clip | Camera held |
| :--- | :--- | ---: | ---: |
| Town, night | 960 by 540 / 1024 by 768 | 3 / 3 | 1 / 1 |
| Town, noon | the same | 3.5 / 4.5 | 1 / 2.5 |
| Pale towers | the same | 3 / 3 | 1 / 2 |
| Second fight | the same | 3 / 3 | 0 / 0.5 |

**All four stay failed** until Camera's calm camera for two players lands.

### Is the camera enough by itself? Not usually

The scenery-only clip has the same moving camera with no bodies, effects, interface or opened houses. Read inside the seconds that failed, at 960 by 540 unless it says otherwise:

| Failing stretch | The clip | Camera held | Scenery alone |
| :--- | ---: | ---: | ---: |
| Town, night, 178 to 232 | 3 | 0 | 1.5 |
| Town, noon, 178 to 231 | 3 | 0 | 1.5 |
| Town, noon, 653 to 730 | 3 | 0 | 2 |
| Town, noon, 1179 to 1243 | 3.5 | 0 | 2.5 |
| Towers, 717 to 763 | 3 | 0 | 0.5 |
| Towers, 1063 to 1121 | 3 | 0 | 1.5 |
| Second fight, 64 to 114 | 3 | 0 | **3.5** |
| Second fight, 64 to 118, 1024 by 768 | 3 | 0.5 at most | 2.5 |
| One player, seed 6, 588 to 626, 1024 by 768 | 3 | 0 | 1.5 |

- **The moving camera is in every one of them.** Hold it and those seconds read 0, or 0.5 at most.
- **But in all but one it needs something drawn over the scenery to go over.** In the noon clip's first stretch the scenery gives the first three light-dark changes at the same ticks as the clip; the extra pair at 212 and 217 comes only with the rest drawn. I haven't separated bodies, effects, interface and opened houses. In the towers stretch I looked at the pictures: no building is opened, and a broad pale tower slides past under bodies, debris and dark interface panels.
- **A calmer camera is still the right fix,** because it takes away the part they all share.
- This differs from my reading of 2026-12-12 on `a7f202259`, where the scenery alone matched the clip change for change. That was another version of the fight, at 1280 by 720 under the place's own sky.

**The retake tool prints the wrong scenery number for this question.** It gives the scenery-only clip's worst second anywhere (3, 4.5 and 3.5 here), which was mostly not in the seconds that failed. **For Tools:** print it inside the clip's failing stretches. I haven't touched the file.

### Two weak spots in the held readings

- **In the towers, the second fight and the one-player case, a player had left the held picture during a failing stretch,** so those readings miss what was on that player. The tool says so on each line.
- **The second fight goes over in its opening second,** so the camera has to be held from tick 1, and both players are gone by tick 52. I took its scenery-only clips by hand; the tool takes one only for the first failure of each kind.

No held clip was over only outside its own stretches, so the new warning line never fired. Only its self-test covers it.

## The one-player fight (planet 7's town, seed 6)

| Camera | Clip, 1024 by 768 | Camera held |
| :--- | ---: | ---: |
| main | 3 | 1 |
| with windup-nod and focus-ease | 3 | 1 |

- **Owner: Camera, by QA's rule.** Both cameras give the same numbers at the same ticks, so the two patches neither help nor hurt. At 960 by 540 it passes, at 2.5.
- **This is already the calm camera.** The player is flying fast in those ticks and the picture follows. So the question for Camera is whether it can follow more gently there.
- It is over our gate, not over the standard's limit of 3. It isn't one of the seven clips, so nothing watches it. **For QA:** should it be an eighth?

## What was proved, and how

| | |
| :--- | :--- |
| The hook plays both scenes | the seven clips |
| A build not in Orb's full state is refused | a plain export stopped on the first tick and named what was off |
| `run-pixels.mjs` refuses the retake words | `scenery=1` in `--path`: exit 2, nothing captured |
| **A retake is the same fight** | the noon clip at 960 by 540, frames kept. At ticks 583 and 1109 the held camera jumps to where the clip's stands, and the two pictures differ by 3.6% and 2.8%, with every body in the same place and pose. A tick earlier they differ by 30% and 43% |
| A retake repeats | the noon clip's, taken twice: 1 and 2.5 both times |
| A fail stays a fail | `FAIL stands` on every line, and exit code 1 |
| The two lines in `main.gd` change nothing in play | pane, flash, flash register and determinism checks pass; golden passes |
| The lists agree | `held-camera-selftest` 48 of 48, `nightly-ci-selftest` 56, `selftest.js` 104, `release-pass-selftest` 133, `run-pixels-selftest` passed |

**In a held clip the interface isn't the clip's own:** the enemy markers and the help card follow the picture, so they differ. Nothing else does.

**Time:** 4 to 5 minutes a capture on a busy PC. The seven clips took 65 minutes, and the retakes 42.

## Added later the same day: what "held" doesn't hold

The retake holds the camera, not the world. In a one-on-one the fight's line turns on the planet as the fighters fly apart, and the ground slides under a held camera: 45 degrees in 96 ticks on the transform clip (`docs/rendering/contrast-plan.md`, last section). **There, a held reading that stays over may be the turn and not an effect**, and the tool would send it to the effect's owner first. Since `docs/rendering/pending/held-turn/` its line says how far the world turned. The eight Pile-On retakes above all went to or under the gate, so their routes stand.
