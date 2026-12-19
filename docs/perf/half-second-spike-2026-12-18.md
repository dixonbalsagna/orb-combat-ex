# The two-player Pile-On's half-second slow frames (2026-12-18)

Owner of this note: Performance. The EP's brief from QA's smoke of `a6e1b168`: 34 to 70 frames over 33 ms a two-player run (3 on `454c53c0`), 54 of 58 on a tick divisible by 30. Isolate it with the Orb-state rows one by one, name the owner and the cause. No fix here.

## Answer

- **Cause: the "shown landmarks" sample.** Every 30 live ticks in Pile-On the swing director asks, **for each seat that is in**, which towns, cities and peaks are in sight (`DirSwing._showSample` -> `reach` -> `WorldLandmarks.inView`). It costs **9 to 14 ms a seat**: a median 18.6 to 27 ms a sample with two players, 14 ms with one, all on the half-second tick.
- **What turns it on: the rows `pile_on_tips` and `rest_lens`, either one.** The list is kept while tips or the lens are on (`showOn()`). Both are new in this copy; `454c53c0` had neither, so it never ran.
- **Owners: Encounter** for the call and its schedule (`sim/director/swing.gd`, `_showTick`); **World** for what it costs (`sim/world/landmarks.gd`, `inView`). From reading the code, not measured: `inView` walks every building of every place in reach, reading the ground under each, on every call.
- **Why two players:** two seats make two reads in the same tick. With one player the half-second frame is about 26 ms, under 33; with two, about 40.

## Rows, one by one (two players, 3 minutes, Orb's full state with that row put back)

| copy | samples | sample, median ms | half-second tick, median frame | other ticks | frames over 33 ms (of them on the half second) |
|---|---:|---:|---:|---:|---:|
| Orb's state | 392 | 26.3 | 40.2 | 13.1 | 462 (306) |
| `pile_on_tips` off | 372 | 21.9 | 34.8 | 12.6 | 241 (221) |
| `rest_lens` off | 385 | 24.1 | 38.1 | 13.3 | 400 (286) |
| **both off** | **0** | none | **15.8** | 14.5 | 90 (**4**) |
| `plain_fight` off | 411 | 27.1 | 41.7 | 14.1 | 611 (353) |
| `layout_calm_normal` off | 395 | 24.4 | 40.0 | 14.0 | 512 (343) |
| Orb's state, one player | 369 | 13.9 | 25.9 | 11.8 | 60 (20) |

- With both rows off, the half-second tick costs what any tick costs. The extra on half-second ticks is the sim step (+21 to +27 ms in Orb's state), nothing on the drawing side.
- **Not the cause:** `plain_fight`, `layout_calm_normal`, `WorldCollateral.wakeFar`, the brawl swing's tall-land look (neither ever 1 ms), the ground's material copy every 30 frames.
- The same read also runs on other ticks, from the lens picks and the tips (about 100 more calls in 3 minutes, about 12 ms each): a smaller stall of the same source.

## Method, and what to trust

- Scratch export of `a6e1b168` in Orb's full state (41 keys of 38 rows), timers on the scheduled reads (`hook-spike.mjs`), headless at 1280 by 720, my two-seat bot (not QA's), below-normal priority with 0 to 6 other Godot programs running (load 0 to 37% before and after). The five other copies differ only in the rows named, checked in the packed data.
- **The counts of slow frames move with the machine's load** (Orb's state gave 205 over 33 ms in a first run and 462 in the six-copy set), and the fights differ between copies, because tips and the lens change the course. Read the sample's cost, its presence and the half-second against other ticks, not the raw counts.
- QA's counts (34 to 70) are lower than mine: a different bot and a different load.

## Files

`docs/perf/runs/a6e1b168/half-second/`: `read.txt` (each run's figures), `runs.txt`, `variants.mjs`. Tools: `docs/perf/tools/pileon-chase/` (`hook-spike.mjs`, `spike-read.mjs`; `prepare.mjs --spike`). `hook-frame.mjs` updated to the current ground code. Raw frames are kept outside the repo.
