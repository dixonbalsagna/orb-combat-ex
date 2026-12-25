# The swing tick's pose list and standing reads (Simulation, 2026-12-21)

Performance's cause 2 (`docs/perf/rotation-drops-2026-12-19.md`): the sim costs more under a turning line, and the swing tick is most of it. Two cuts in `sim/core/swing.gd`, both exact: the same pose list in the same order, the same standing answers, the same hash. Check: `sim/core/tools/pose_index_check.gd`.

## The pose list's index

A swing tick re-poses the buildings near the fight (`_poseList`, then `_poseThese`). The list is laid again when the pivot crosses `poseStep` and every `poseEvery` swing ticks. Laying it walked every building's planet point (`S.bDir`, 3,372 on the default world) against each centre: the pivot (`poseReach`), each of the pair (`poseBody`) and each shot (`poseShot`).

Now the buildings sit in a fixed grid of the sphere:
- **The grid.** Six cube faces of `IX_N` by `IX_N` cells (8, so 384 cells). A cell's edges are great circles, so the farthest point of a cell from its middle is a corner. Each cell keeps its middle and the cosine and sine of its radius, corner-wise, less a margin of 1e-6. The grid is the sphere's, made once.
- **The buildings' cells.** Made at the match's start (`SimSwing.warmIndex`, `MatchJob`'s last piece), for the `S.bDir` they came from: 15 ms for 6,676 buildings, which the first turn of a match paid before (tick 438 of one saved match, 20 ms in all). That array is never written and snapshots share it, so a rollback, a restore or a second state with the same planet reuses the cells. A new match's array makes them again.
- **A list.** For each centre, a cell is read when the centre's reach plus the cell's radius can reach the cell's middle: dot ≥ cos(R + K), with sines and cosines and no trig, less 1e-6. A reach and a radius past half the sphere reach every cell. The candidates are sorted and tested exactly as the walk tested every building, so the list is the walk's, bit for bit.
- **Tests only.** `ixOff` gives the walk; `ixBlind` gives cells with no radius (the negative control).
- **Not state.** Nothing in the index is hashed or copied.

## Standing, read once before the turn

A body's standing (`_standing`: not launched, and on its floor) was read by the pivot, the sweep law, the rise backstop and the turn's floor list. That's up to four floor reads of the same two bodies before the turn, when nothing changes them. Within a swing tick, from just before the pivot to just before `_applyTurn`, each body's answer is kept and reused (`_stOn`, `_stF`, `_stV`). After the turn the ground under them has moved, so it's read afresh.

## What it saves, and what's left

Measured headless in the densest city block, Orb's state, a 90° swing every 300 ticks (relative only: a busy PC):

| | Pile-On, two seats | Duel |
| :--- | :--- | :--- |
| Swing tick a turning tick, before | 0.52 ms | 0.75 ms |
| After | about 0.35 ms | about 0.64 ms |
| The pose list's lay (once every 7.4 turning ticks) | about 0.8 ms before, 0.3 after | |

Performance's turn read on exported builds (the city brawl, one and two seats, Orb's state, quiet windows): the swing tick 14 to 18% cheaper, 0.10 to 0.12 ms a tick; the share of turning frames over 16.7 ms unchanged. The rest of the turning frame is VFX, the ground tiles and the camera (`docs/sim/runs/47a568934/swing-index/turn-read.txt`).

The check is `sim/core/tools/pose_index_check.gd` (1,000 random sets of centres a planet on three planets, then two swinging city matches; its negative control runs the default world's sets only).

Left:
- **The ground's column re-reads after each turn**, the largest part of the sim's turning cost. Once the line turns, every column is a new planet point, so its memo is read again: 10.4 a turning tick in Pile-On at 0.057 ms each, about 0.6 ms. In the duel, 3.5 at 0.035 ms. The first floor read after the turn (the pose list's pivot) pays for them; the fighters' own reads would pay otherwise.
- **The listed buildings' poses**, which are state.

A cheaper column read (SimField's and World's field sampling) would be the next cut.
