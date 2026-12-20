# Frame drops while the camera turns (Orb, 2026-12-19)

Performance and Platform, 2026-12-20. Build: main at 9e75f17e9 in Orb's state (streets-laid, scars, place mask, landmarks cache on). Since then, only juggle pieces (switched off) and camera tilt and calm changes have landed in the game folders.

## What was measured

- Native build, headless (processor time only), this PC, 1280x720, a bot brawl of 90 s.
- The fight moved to the densest stretch of the ring (about 280 buildings in 6,000 units), or to a sparse one (about 55).
- A 90 degree swing asked every 5 s. This stands in for the rest swing and the tips. Tips were not triggered on their own, and the swings are not the director's own.
- Valid runs only (load and Godot-job count inside the rule).
- **Not measured: the graphics card and the shaders.** Anything the city adds there is not in these numbers.

## Turning frames against still frames

| Scene | Still: median, p95, over 16.7 ms | Turning: median, p95, over 16.7 ms |
|---|---|---|
| City, one player (2 runs) | 13.3, 18.6, 11% | 16.8, 33.4, 52% |
| City, two players (1 run) | 15.1, 26.0, 31% | 28.9, 69.6, 87% |
| Sparse stretch, one player (2 runs) | 14.2, 18.9, 15% | 17.5, 32.6, 60% |

**Why it snowballs.** A turning frame that ran one sim tick costs 2.9 to 3.1 ms more at the median than a still one. That takes the median to the 16.7 ms line or past it. A late frame then runs two ticks, so the sim and effects work doubles (two players: 2.0 ticks a frame while turning, 1.1 while still).

**The city is not much worse than the sparse stretch here.** The swing costs about the same in both. With two players it is far worse, because the ground work is done for both panes.

## What costs most (extra mean ms a frame, frames with one tick)

| Cause | Owner | City 1p | City 2p |
|---|---|---|---|
| 1. The near ground redone every frame of the swing (net) | Rendering | 1.4 | 2.8 |
| of which: the near-ground offsets round the bodies (`keep_off`) | Rendering | 1.2 | 1.6 |
| of which: the ground's sight line (`_profile`, the `swing_line` row) | Rendering | 1.1 | 1.9 |
| of which: tiles chosen again (`_select`) | Rendering | 0.4 | 0.3 |
| 2. The sim under a turning line, per tick | Simulation | 1.0 | 1.4 |
| of which: the swing tick itself (`SimSwing.tick`) | Simulation | 0.6 | 1.0 |
| 3. Effects (`vfx.consume`), not split further | VFX | 0.8 | 0.5 |

The parts "of which" overlap and are partly offset by less tile filling, so they do not add up to the net.

**Top two:** Rendering's ground work, then Simulation's swing tick and the sim work around it.

**Ruled out (no rise, or under 0.1 ms):** the building refresh, culling, occluder reads, the street-table refresh, the camera's sight-line reads (cached now) and re-posing the buildings in view. The sim's own re-pose is inside the swing tick and was not split out. The dense stretch has five times the buildings of the sparse one and its swing tick is only slightly dearer (0.69 against 0.56 ms).

## What to ask for

- **Rendering:** make the per-frame reads cheaper while the line turns, or share them across several frames. Do not just turn `swing_line` off: it fixed the near ground's quiver. The sight line's mark reads lose their by-column store while the line moves, which is a likely place to start (read from the code, not measured).
- **Simulation:** split the swing tick (poses, marks laid near the pair, ground read-ahead) and cut the largest.
- **VFX:** look at why `consume` costs more on a turning line.

Some frames are over 16.7 ms with the camera still (11% one player, 31% two players), so fixing the swing will not remove every drop.

## Records

`runs/9e75f17e9/rotation/turn-read.txt`. Tools: `tools/pileon-chase/` (`prepare.mjs --city`, `run-scenes.mjs --extra "--stage=city"`, `turn-read.mjs`).
