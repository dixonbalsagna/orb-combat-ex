# Two-player brawls: where the over-budget frames go, and what to change (2026-12-12)

Question (EP brief): Pile-On flight leaves 16.2% of two-player brawl frames over 16.7 ms. Find where the time goes on those frames, then propose one or two changes that bring it under 5% with the picture unchanged. Nothing here is built.

## Method

- **Times** are Performance's, from the quiet runs in `docs/perf/runs/c404cde05/re-time/` (A2, `brawl-2p`, both repetitions, 21,598 frames). I timed nothing.
- **Counts** are mine: the same scene at the same commit with all 20 trial rows on, headless, one process, with counters in a scratch tree. My runs and the quiet ones play the same fight: player one's place and the number of bodies alive agree on every shared tick. So counts and times can be joined tick by tick.
- The fill runs on a work clock in my runs (a busy PC would change it), so its counts are compared by total and by kind of frame, never tick by tick.
- Every "after" figure below is arithmetic on the quiet frames, not a measurement.

## Where the time goes

Frames over 16.7 ms average 19.57 ms against 12.64 for the rest. Half of them miss by 1.5 ms or less. The largest differences, ms a frame:

| part | frames under | frames over | difference |
| :--- | ---: | ---: | ---: |
| ground fill | 1.67 | 3.58 | +1.90 |
| sim step | 1.29 | 2.49 | +1.20 |
| fighters drawn | 2.98 | 3.98 | +1.00 |
| effects events | 0.76 | 1.33 | +0.57 |
| ground profile | 0.28 | 0.78 | +0.50 |
| effects drawn | 0.74 | 1.19 | +0.45 |
| keep-off | 0.86 | 1.18 | +0.33 |

The fill is over 3 ms on 26% of frames, and 38% of those are over budget; of the others, 8% are.

### Ground

- **Re-bakes are 52% of the points the fill reads** (429,778 points in 180 s, about 50 us each). When a mark lands, each tile it touches reads again every point in a box round it. **84.5% of those points come out exactly as they were**, and only 36.4% are within any new mark's reach.
- 28 of 153,775 points changed without a new mark reaching them. I looked at the 15 up to tick 5,290: each was reached by a newer mark that landed while the tile was baking, and that mark asks for its own re-bake. The other 13 were not looked at.
- **Keep-off** (the table that stands things on the drawn ground) reads 16.7 columns a frame. Any tile stored near the line makes it read all 384 again, but only 1.5 a frame stand on the tile that changed. It also reads the ground under each body twice a frame, at the same point.
- **On the dear frames the fill is new ground, not re-bakes**: 74% new tiles, 24% re-bakes. Of the new ground, 49% is in a player's picture, 39% is off every screen, 6% is behind the split line and 7% was asked for ahead. A third of the dear frames (781 of 2,324) are dear only for ground nobody can see. That is an upper bound: a tile in view can need its unseen neighbours before it can be drawn finer.

### Fighters

- **Why a body costs 0.57 ms with two players and 0.34 alone:** both views are open on every frame of the scene, and everything but the pose is done once a view: about 0.11 ms shared and 0.23 a view.
- **Bodies a view can't see: 22%** of body updates (20% off screen, 2% behind the split); 3.4 of about 13 on over-budget frames. Real, but not the largest part.
- **The largest part is the shadow.** Each body's shadow reads the ground at five points, crater marks and all, in each view. Fitted to the quiet times (R2 0.94, the two repetitions agree), that is **1.04 ms a frame, 1.3 on over-budget frames**. The second view asks for exactly what the first has just read.

## Proposal

**1. Ground: read again only what changed.** `render/core/tile_field.gd`.
   - A re-bake reads only the points a new mark reaches and keeps the rest as stored. A tile with none is not stored again.
   - Keep-off reads again only the columns standing on ground that changed, and each body's ground once.
   - Saves about 1.2 ms a frame.
   - Picture: the finished ground is the same. A mark's ground can show a frame or more sooner, never later. The danger is a reach rule that is too short, which would leave a stale ridge. A check row bakes the same tiles whole and compares them bit for bit, with a control that shortens the reach and must fail.

**2. Fighters: read each body's shadow ground once a frame, for both views.** `render/core/pane_world.gd`.
   - Saves about 0.5 ms a frame, 0.65 on over-budget frames. No gain with one player.
   - Picture: the same. Both views read the same ground in the same frame.

## What that reaches

Share of frames over 16.7 ms. Two figures: the fill's saving makes each dear frame smaller, or makes dear frames fewer. The truth lies between.

| | smaller | fewer |
| :--- | ---: | ---: |
| now | 16.2% | 16.2% |
| change 1 | 8.1% | 10.1% |
| change 2 | 12.4% | 12.4% |
| **both** | **6.3%** | **7.8%** |
| both, and bodies a view can't see get only their upkeep | 5.8% | 6.9% |
| both, and unseen new ground takes the plain slice | 5.0% | 6.6% |
| all four | 4.7% | 5.9% |

**So the two changes should get most of the way and are not likely to reach 5% alone.** The last two rows are worth deciding on only after a re-time:

- Unseen ground on the plain slice can arrive late if the camera swings onto it. That is the one step here that could show as a pop, so it needs the full side-by-side.
- About 4.8% of frames stay over even if the dear fill frames cost nothing extra. They are mostly not ground: the sim step (+3.4 ms over a normal frame) and effects events (+1.3) lead, and over a third of them are running two ticks to catch up after a late frame.

## Ruled out

**A smaller fill slice while a fight is on.** It reaches about 7% alone, but the put-off ground then waits: 1 piece in 20 for about 280 frames (nearly 5 s). That is the tile pop the brief forbids.

## Limits

One planet, one fight, headless: the CPU's side only. The scene opens both views all the time; a fight with the players close together would share one view and gain less from change 2.
