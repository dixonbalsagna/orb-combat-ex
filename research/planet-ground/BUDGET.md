# Broken ground at a millisecond a frame

Research, 21 December 2026, for the Executive Producer. How can broken ground be worked out fast enough for a fight, and what caps it in a Pile-On? Counts are from `node research/planet-ground/budget.mjs`.

**The answer: work out the pieces, not the ground, and add every blow's depth into one shared grid.** Between the blocks, broken rock and soil already are the smooth bowl, and the game draws a smooth bowl today. In a street, the bed under the plates is within 16 units of it nine times in ten. So a blow costs a few dozen to a few hundred flat pieces, plus a strip for soil's torn edge.

![Rock, soil and street under a full-power tier 3 hit: before, part way and after](img/budget.png)

## One blow

| Ground | Blow | Steps, every point | Steps, pieces on the bowl | Pieces | Frames at 1 ms | Done by frame 20 |
| :--- | :--- | ---: | ---: | ---: | ---: | :--- |
| Layered rock | big slam | 238 M | 0.2 M | 81 | 5 to 6 | all |
| Layered rock | full hit, tier 4 | 1,387 M | 1.0 M | 462 | 30 to 37 | the hole; the raised edge follows |
| Soil over rock | big slam | 458 M | 0.7 M | 40 | 21 to 26 | the middle, and 72 to 93% of the torn edge |
| Soil over rock | full hit, tier 4 | 2,730 M | 2.3 M | 290 | 67 to 83 | 70 to 87% of the blocks, none of the torn edge |
| Street | big slam | 565 M | 0.4 M | 212 | 13 to 16 | all |
| Street | full hit, tier 4 | 2,723 M | 1.4 M | 667 | 40 to 49 | the hole; the plates outside it follow |

A step is one simple sum. "Every point" is a square read every 4 units. Frames are an estimate: steps, times the speed of rock's rule timed in Godot.

- **How coarse:** as one plain mesh, rock and street hold up at 8 units and look ragged at 16; soil holds at 16. With the pieces drawn as pieces, today's 32 can stay.
- **Per block:** its height and tilt, once. Nine places in ten are within about 5 units of a flat plane in rock, and half a unit in a street. Soil's torn edge is a row of spokes, one every 32 units along the lip.
- **The split:** a piece takes about 0.06 to 0.1 ms, so the work can stop after any of them. Go from the middle outward and hand over finished rings. On a second thread, even soil at tier 4 takes about 4 to 6 frames; the 1 ms slices are the fallback.
- **What the player sees:** the smooth bowl opens at once under the dust, then blocks break outward from the middle, each appearing whole. No fade.

## The grid the match and the picture read

Timed in Godot for bedded rock, with cells 16 units wide. The port agrees with the lab at all 8,000 places tried: `node research/planet-ground/godot/compare.mjs`.

| | Big slam | Full hit, tier 4 |
| :--- | ---: | ---: |
| Asking the rule once | 9 millionths of a second | 19 |
| Looking up a finished cell | 0.33 | 0.35 |
| Filling every cell | 20 ms (1,752 cells) | 217 ms (8,824 cells) |

- **The grid is right for online play.** A dozen bodies, five reads each, replayed over eight frames is 480 reads: 5 to 9 ms by the rule, 0.2 ms from the grid.
- **But a tier 4 grid can't be filled the moment the blow lands.** Make each cell the first time anything needs it, keep it, and fill the rest from the middle outward. A cell depends only on the list of blows, so it comes out the same whoever asks first. If a replay goes back before a blow, that blow's cells are thrown away.
- **16 units is fine enough.** About 4 places in 100 are more than a quarter body off, all beside a block's edge, and the right height is in the next cell.

## A Pile-On: eight blows on one spot, bedded rock

| | 1st hit | 4th | 8th |
| :--- | ---: | ---: | ---: |
| Big slam, asking every old blow again | 5 to 6 ms | 14 to 17 | 25 to 31 |
| Big slam, with the depth grid | 6 to 8 ms | 9 to 11 | 9 to 12 |
| Tier 4, asking every old blow again | 31 to 39 ms | 72 to 90 | 106 to 132 |
| Tier 4, with the depth grid | 36 to 44 ms | 41 to 50 | 43 to 54 |
| Pieces standing, tier 4 | 448 | 736 | 1,009 |

**Can a live blow stay near 300 pieces?** That is about what 1 ms slices manage in 20 frames. These are the pieces one hit changes with the depth grid, over all eight hits:

| | Big slam | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Pieces the hit changes | 80 to 125 | 58 to 84 | 103 to 184 | 226 to 335 | 448 to 571 |
| Of them, inside the hole | 35 to 59 | 23 to 43 | 46 to 67 | 79 to 133 | 165 to 213 |

Yes up to tier 2, nearly at tier 3, and no at tier 4. But the hole itself stays under 300 at every tier. The rest are tipped slabs in the raised edge, which can follow. So in rock, slices from the middle outward finish the hole in about 20 frames, and tier 4's edge comes in after the dust. A tier 4 hit in a street (667 pieces) or in soil needs the second thread.

What caps it, in this order:

1. **One shared depth grid.** Each blow adds its depth at 32-unit corners, in whole sixteenths of a unit, so the total is the same in any order. A new hit then asks only itself. This makes the cost flat, and a limit on live craters isn't needed for it.
2. **Old pieces kept.** A piece whose depth did not change keeps its answer. That spares about a quarter to a third of them by the eighth hit.
3. **Waiting hits share one pass.** If several hits on the same ground are waiting, add all their depths first and settle the pieces once. The cost then follows the area, not the number of hits.
4. **A limit on pieces near the camera, not on craters.** Eight tier 4 hits leave about 1,000. I suggest 1,500, dropping the farthest back to the bowl only while they are off screen.

**The depth grid has to be the rule, not a shortcut.** Beside the exact sum it flips a few blocks that were near the edge of going: 1 place in 100 or fewer after 33 of the 40 hits tried, and 1 in 10 at worst. That is harmless only if the match, the picture and every player read the same grid, so decide it before World ports the rule.

## Not shown here

- **The engine speed is rough:** timed on a busy PC, for rock's rule only. Soil and street borrow it.
- **Outlines are priced, not built:** 12 places a piece, at four noise reads each.
- **The graphics side is untimed:** building the meshes, handing them over, and colouring rock's layers pixel by pixel. For the Pile-On, Performance's test should also try 1,000 pieces, not only 700.
- **The Pile-On was counted for bedded rock only.** Soil's torn edge and the street's plates should gain the same way, but I haven't counted them. Points 3 and 4 are reasoning, not measurements.
- **The game's bowl would have to take the lab's depth curve and raised edge.** Its shader holds the 16 nearest craters; drawing the bowl from the depth grid would lift that limit.
- **Left out:** loose slabs lying on top, and cracks, which the picture takes from the full answer.
