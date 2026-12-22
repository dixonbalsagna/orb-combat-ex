# Broken ground at a millisecond a frame

Research, 21 December 2026. The question from the Executive Producer: how can a big slam's broken ground be worked out fast enough for a fight? Counts are from `node research/planet-ground/budget.mjs`.

**The answer: work out the pieces, not the ground.** Between the blocks, broken rock and soil already are the smooth bowl, and the game draws a smooth bowl today. In a street, the bed under the plates is within 16 units of it nine times in ten. So a blow costs a few dozen to a few hundred flat pieces, plus a strip for soil's torn edge, instead of hundreds of thousands of points.

![Rock, soil and street under a full-power tier 3 hit: before, part way and after](img/budget.png)

| Ground | Blow | Steps, every point | Steps, pieces on the bowl | Pieces | Frames at 1 ms | Done by frame 20 |
| :--- | :--- | ---: | ---: | ---: | ---: | :--- |
| Layered rock | big slam | 254 M | 0.2 M | 82 | 5 to 6 | all |
| Layered rock | full hit, tier 4 | 1,500 M | 1.1 M | 468 | 31 to 38 | the hole; the raised edge follows |
| Soil over rock | big slam | 458 M | 0.7 M | 40 | 22 to 27 | the middle, and 70 to 91% of the torn edge |
| Soil over rock | full hit, tier 4 | 2,793 M | 2.3 M | 292 | 67 to 84 | 70 to 87% of the blocks, none of the torn edge |
| Street | big slam | 565 M | 0.4 M | 212 | 13 to 16 | all |
| Street | full hit, tier 4 | 2,723 M | 1.4 M | 667 | 40 to 49 | the hole; the plates outside it follow |

A step is one simple sum. "Every point" is a square of ground read every 4 units. The frames are an estimate: steps, times the speed I timed for one rule in the engine.

## The four questions

1. **How coarse can the grid go?** As one plain mesh, not far. From the fight's camera, rock and street hold up at 8 units, look ragged at 16 and lose their blocks at 32, today's finest. Soil holds at 16. With the pieces drawn as pieces, today's 32 can stay.
2. **What can be done per block?** Its height and tilt, once. Each piece is one flat plane: nine places in ten are within about 5 units of it in rock, and within half a unit in a street. Soil's torn edge is a row of spokes, one every 32 units along the lip, with corners on the lip and at the foot of each step. Nine places in ten are within 13 units.
3. **How does it split into 1 ms a frame?** A piece takes about 0.06 to 0.1 ms and a spoke about 0.2 to 0.25 ms, so the work can stop after any of them. Go from the middle outward and hand over one finished ring at a time.
4. **What does the player see?** The smooth bowl opens at once, as today, under the dust. Then the blocks break outward from the middle, each appearing whole: no fade and no dissolve.

**Soil is the one that misses the dust.** The fix is to do the work on a second processor thread, which a desktop game can (ADR 0016). Even soil at tier 4 would then take about 4 to 6 frames, and the main thread only takes delivery. I recommend that for every ground, with the 1 ms slices as the fallback.

## What the match reads

The match must never wait for the picture, so it asks the block rule itself at the few places it needs. I ported bedded rock's rule to GDScript, and 0 of 8,000 places differ from the lab. One read takes about 10 millionths of a second in a big slam and 21 in a tier 4 hole. That suits feet, landings and skids, but not a flight prediction that reads hundreds of places.

## Not shown here

- **The engine speed is rough.** It was timed on a busy machine, with the noise table already filled, for rock's rule only. The best runs were about a third faster. Soil and street borrow rock's speed.
- **Outlines are priced, not built:** 12 places a piece, at four noise reads each.
- **The graphics side is untimed:** building the meshes, handing them over, and colouring rock's layers pixel by pixel. The first test for Rendering or Performance is 700 flat pieces, handed over in rings, over one crater.
- **The game's bowl would have to take the lab's depth curve and raised edge.** Its ground shader also holds only the 16 nearest craters, and pieces need their bowl to still be there.
- **One blow at a time.** Where four overlap, a point costs roughly two to three times as much. A new blow re-settles only the pieces within its own reach.
- **Left out:** loose slabs lying on top, and cracks, which the picture takes from the full answer.

If anything is still worked out point by point, four savings bring a big slam down to 18 million steps in rock and 36 million in soil and street: stop at the blow's reach, keep noise in a table, ask each piece once, and read every 8 units instead of 4. The middle two changed none of the 20,000 places tried on each ground.
