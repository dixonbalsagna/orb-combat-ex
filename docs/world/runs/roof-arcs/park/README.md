# Roof arcs: more arcs would add nothing (World; Game Design's rulings 2026-12-11 section 4, lever 1)

**I have not built the six arcs. They cannot raise the share.** The three arcs already plan every roof that any angle from 10 to 70 degrees could plan.

## What was measured

Aimed roofs (a house in reach, ahead of the blow, inside the 20 degree cone) on real Pile-On falls, planets 7, 12 and 3 (`docs/world/runs/roof-arcs/why.txt`):

| Of 130 aimed roofs | | |
| :--- | ---: | ---: |
| Planned by today's arcs | 42 | **32%** |
| **Too far for any angle:** even at 10 degrees he is below the house before reaching it | 65 | 50% |
| In range, but the ground rises into every path | 23 | 18% |
| Planned only by some other angle (swept every half degree) | **0** | 0% |

On the check's 926 test spots, swept every quarter degree, some other angle plans 4 more roofs: 25.4% instead of 24.9%.

**So 60% of aimed roofs is not reachable by any number of arcs.** The limit is how far a pack send flies before it falls to roof height, and the ground in the way.

## What would move it (Game Design's call)

The same 130 roofs:

| Change | Aimed roofs with a plan | What it costs |
| :--- | ---: | :--- |
| As today | 32% | |
| Send force x 1.25 | about 46% | a harder send. Section 1 (d) kept the force unless aims failed on arrival speed; they fail on range instead, which force also helps |
| Send force x 1.5 | about 50% | more so |
| Minimum angle 0 degrees (nearly level) | about 55% | no longer "a send down"; section 1 gave shallower than 10 to SMASH ACROSS |

None reaches 60% alone. The force and angle changes were not measured together.

**The bigger loss is earlier.** Encounter's read has a house in reach for 76 to 91% of heavy falls, but in my runs (which have no pack lean, so the fight drifts out of town) only about 1 fall in 10 had a house ahead and inside the cone, and 40% of those (18 of 45) got a plan. Encounter's breakdown by reason (section 4) will say, and Game Design's third lever (the pack folding toward the houses) acts on exactly that.

My recommendation: drop the 60% row (or restate it at about 30%, today's), take Encounter's breakdown, and if more offers are still wanted after the fold, try force x 1.25 before touching the angle.

## The patch: one check row

`roof-share-row.patch` (`sim/world/tools/roof_send_check.gd`, World's; applies on `9ac13a3b1`) prints the plan share and fails if a sweep of every angle finds more than 2% of aimed roofs the arcs missed. Today: 231 of 926 (24.9%), 4 more by sweep. It adds about 35 s to the check on a loaded PC (212 s against 177). With it the check passes. It does not change the game.

The plan's cost is unchanged: no arc was added.
