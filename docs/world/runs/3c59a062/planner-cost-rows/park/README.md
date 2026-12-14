# planner-cost-rows: World's rows for the launch planner's cost cuts

World & Environment, 2026-12-13. The EP asked for a review of [grant-world.patch](../../../director/pending/planner-cost/grant-world.patch). **Answer: yes, with rows.** Old and new give the same answers on small, medium and big planets.

| Patch | Files | sha1 |
|---|---|---|
| [planner-cost-rows.patch](planner-cost-rows.patch) | new `sim/world/tools/planner_cost_rows_check.gd` (and its .uid), and its two lines in `tools/world-checks.json` (Tools' grant) | ae98679558a2ad2f29142e6a7b4210a48ad454ee |

Apply it **after** Encounter's three patches (the check calls `WorldContact.glide`), with `git -c core.autocrlf=false -c core.eol=lf apply`. About 45 s.

## What the rows add

`planner_reads_check` plays one planet size (medium), runs `glide` high above everything, and meets a building's face in 29 of its flights. These rows run on all three sizes on offer, with the seam in each, after a damaging fight:

| Row | Fails with |
|---|---|
| No far read of ground or water over the 8-column bound, at every stretch | the bound taken 200 low |
| `glide`, run as the planner asks it, is `moveAir` and `groundPhase` to the bit near the ground | `glide` without the later contacts' gravity; the low bound |
| `flightTo` is the plain flight | "over the roof" said 82 units too eagerly |
| ... near the end of the drag's reach | the "drag stops him short" margin at 1.5 for 0.99 |
| One side's candidates are that side of the whole list | the side test moved by 400 |
| Lived-in mass with kept masses is lived-in mass | a kept mass counted over 0.8 of the reach |

The negative control (the bound 400 low) fails the bound and `glide` rows.

## Proof

All in [results.txt](results.txt).

- **Old against new:** 108,864 flights, the roof lists and plans with the switch off and on, the building lists and aims, and lived-in mass. One digest a planet size, equal on all three.
- **The bound:** every 8-column stretch of all three sizes at four ticks of a fight, none under a read.
- **`glide` near the ground:** 17,569 bodies and 1.25 million steps, none differ.
- **Encounter's check:** 0 failed.

## The review's three points

- **`glide` as a second copy of `moveAir`:** equal today, including the cap, the spin and the step counts. Anyone who changes `moveAir` or `spinStep` must change `glide`; the two checks then go red until they do.
- **"Over the roof" and "under the foot":** right. The sums match the flight's steps, and the margins (2 over, 13 under, 1% on the drag) are far over what rounding adds. They use no ground, so slopes don't enter; the seam is handled by the shortest arc, as before.
- **Water and ground only on hits:** right. Every refusal is the same `{"ok": false}`, so which test said no can't show.

The roof list's early reject (half the width plus half the depth) holds for square and turned footprints near the line. I read `field.gd`'s bound and biome changes where World's code leans on them; `hold` and `letGo` are Simulation's to judge.
