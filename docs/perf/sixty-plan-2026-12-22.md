# Getting this scene from 51 frames a second to 60 (2026-12-22)

Performance and Platform, for the week after the 26th. From numbers already taken; nothing new was run. The scene: two-player Pile-On near a town, one picture, 1280x720, on the development machine, the second copy (0783d710b).

**The processor's main thread is the limit, not the graphics card** (0.2 ms of measured card time). Getting the median frame under 16.7 ms takes about 1.5 to 2 ms off a typical frame. **Holding 60 is far harder: the 1-in-20 frame is 30 ms**, and trimming will not get it there.

**Since measured** ([step 1](sixty-step1-2026-12-22.md)): idea 2 below saves only about 0.2 ms, so ideas 1 and 2 are not enough for the median.

## Where the frame goes

Means of the two runs, per frame. The mean frame is 19.7 ms (median 18).

| Slice | ms | share |
| :-- | --: | --: |
| 1. View update (building the picture, on the main thread) | 10.7 | 54% |
| 2. Simulation: effects-and-camera step 3.1, sim tick 1.9 | 5.0 | 25% |
| 3. In none of my timers (the engine's own frame work, HUD drawing, driver, waits) | 3.0 | 15% |
| Draw submission (measured) | 0.8 | 4% |

- A frame runs 1.18 sim ticks on average. **18% of frames run two or more**, and those take 26 ms against 17: a late frame makes the next one dearer.
- The effects-and-camera step is **2.7 ms a tick against a budget of 0.6**, and it costs more than the sim itself.
- Inside the view update I have no split for this scene. The nearest ([21 December](native-readings-2026-12-21.md), one player, headless, 8.3 to 9.2 ms in all): ground tiles 4, of which the fill 3; fighters 2.1 to 2.3; planet strip 0.9; effects, HUD and audio 0.7.

## What I would try first

1. **The effects-and-camera step.** Time its consumers one by one and cut the largest. It is bookkeeping, so the look need not change, and each millisecond counts 1.18 times. Owners: VFX and Camera.
2. **Bodies that are in no picture.** Thirteen fight here, and [the pose solver is most of a body's cost](fighter-pieces-2026-10-31.md). Check what is already skipped off screen; skip the solve for the rest. Owners: Animation and Rendering.
3. **The largest part of the view update**, once split. I would not pick it from December's figures.

I expect the first two to be enough for the median and not for the 1-in-20 frame. That needs the sim or the picture's preparation on a second thread, which is a larger job for Simulation and Rendering and should be decided after the timings.

**One trap.** The ground fill is elastic: it takes 0.75 ms at least, plus half of whatever the frame leaves under 16.7 ms (`render/core/tile_ground.gd`). In late frames it should already be at its floor, so it is no saving here. Once frames come under 16.7 it takes room back, and **the frame time will show less than was saved**. Before-and-after comparisons should hold the fill at its floor.

## What I need to measure

| What | How |
| :-- | :-- |
| The view update and the effects step, piece by piece, in this two-player scene | a scratch build with stage timers (`tools/pileon-chase` has most of the view's); headless will do, so no window |
| The 3 ms in no timer | add the engine's frame-setup time and a timer round the whole process frame |
| How often, and why, the 1-in-20 frame happens | the worst frames by piece, with the ticks each ran |
| The result as a player sees it | a visible window at normal priority. The guard cannot do that, so Orb or Orb 2 plays with a timing log, or Tools changes the guard |

## Limits

These runs were on a hidden desktop at below-normal priority, so the sizes may be higher than in play. The shares are what to go by. A LAN pair draws one picture a PC, as here; two pictures on one screen add about 2.5 to 3 ms.
