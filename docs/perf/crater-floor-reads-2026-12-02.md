# What a flattened crater costs to read, in a frame

Performance and Platform, 2026-12-02, for the EP, before window 5 (World's note: a ground read inside a flattened crater costs 5 to 7 times a normal one, `../world/pending/crater-floor-b/README.md`). Headless native, main 117a9f54 with `crater-flatten-code`, `crater-flatten-data` (the switch on), Rendering's `cover-on-flatten` and `crater-floor-b` (mode level), in scratch.

**The counts are solid. The times were taken on a busy PC** (while the EP's gate ran), so read them as sizes, not as a quiet-window reading.

## Answer

- **The game logic pays almost nothing.** It keeps its ground reads cached. Added to a tick: at most 0.007 ms on average and 0.18 ms at the 99th, against a budget of 0.4 and 1.0.
- **The picture pays.** Its code makes about 99% of these reads. Added to a frame: **0.14 to 0.68 ms on average and 1.0 to 3.7 ms at the 99th**, the worst frame 13 ms just after a big crater is dug.
- **Against the view-update budget** (2.0 ms average, 4 ms at the 99th): up to **a third of the average budget and most of the 99th**. Part of that is the tile bake, which runs inside its own time slice, so it slows the redraw of the ground rather than lengthening the frame.
- **It is not only the big craters.** Ordinary matches dig craters that are flattened too, and some read as dear as the staged big one.
- **Most of it is work thrown away** (below), so it looks cheap to fix before window 5.

## Per frame (picture)

AI against AI, 3,600 frames, 1280x720, two runs of each case. "Big" has World's special crater (radius about 1,990) dug under the fight at tick 60; "plain" has only what the match digs.

| Case | Reads inside a flattened crater | Added: average | 95th | 99th | Worst | Frames adding 1 ms or more |
| :-- | --: | --: | --: | --: | --: | --: |
| planet 7, plain | 20,000 | 0.14 ms | 0.91 | 1.43 | 8.5 | 134 |
| planet 7, big | 87,000 | 0.68 ms | 2.76 | 3.71 | 13.1 | 978 |
| planet 12, plain | 61,000 | 0.26 ms | 0.74 | 1.05 | 3.2 | 48 |
| planet 12, big | 150,000 | 0.61 ms | 2.00 | 2.94 | 4.4 | 764 |
| planet 3, plain | 110,000 | 0.65 ms | 2.30 | 2.94 | 5.0 | 1,094 |
| planet 3, big | 94,000 | 0.56 ms | 1.78 | 2.58 | 8.5 | 888 |

- A read costs **15 to 28 millionths of a second extra** in these runs (21 to 38 in the game-logic runs). The extra is one more sample of the terrain, to measure how far the floor was moved.
- The two repeats' read counts differ by about 1% (the ground's redraw is paced by the clock).

## Who reads

| Reader (`render/core/`) | Share of the cost | Needs the extra sample? |
| :-- | --: | :-- |
| The ground line in front of the fighters (`tile_ground.gd` `_profile`) | 53 to 66% | Only where a groove runs or a height limit bites |
| The tile bake (`tile_field.gd`) | 14 to 30% | **Yes.** Time-sliced |
| Where a fighter stands (`tile_field.gd` `_body_at`, `_stand_ground`) | 9 to 15% | **Never** |
| `ground_field.gd` `ground_at` | 1 to 18% | As the front line |

The front line reads 64 points a view each time it is redone (the camera moves or zooms, the ground changes, a swing): about 1 to 1.8 ms a view inside a crater, twice that with the screen split.

## Cheap fixes (proposed; not built, not timed)

1. **Where a fighter stands uses only the bowls' own figure** (`parts(...)[3]`), which does not depend on the floor's lift. A read that skips the lift gives the same number, bit for bit.
2. **The front line and `ground_at` add the lift and then take it straight out again.** Where no groove runs and the height limits do not bite, a read without it gives the same answer (to rounding; these are picture reads, not hashed state). Fall back to today's read otherwise.
3. Together that is **70 to 85% of the cost**, leaving mainly the tile bake. `WorldStore` already has the switch inside it (`_scan`'s `flatOn`); it needs a way in for these callers. World's `sim/world/store.gd` and Rendering's three files.

## Game logic (ticks)

Three minutes of AI against AI, sim only, planets 7, 12 and 3, two seeds, with and without the big crater. The two repeats agree on every count.

- Reads inside a flattened crater: 52 to 2,451 in 10,800 ticks.
- Added to a tick: 0.000 to 0.007 ms on average, up to 0.18 ms at the 99th. At most 6 ticks of 10,800 added 1 ms or more; one added 7.4 ms (21 reads, in a 12 ms tick).

## Limits

- **Busy PC:** machine load 48 to 73% (median 63) in the tick runs, 35 to 61% (median 47) in the frame runs. A quiet re-read of the six frame cases is about 20 minutes.
- The browser build and the Deck are not measured. Nothing is drawn headless: this is the processor's side only.
- Mode level only. World reads the two slope modes within noise of it.
- Two of the four patches change what is read (`cover-on-flatten`, `crater-floor-b`); a change to either means a re-count.

## Method and files

`tools/crater-floor/`: `hook-count.mjs` (counts and times the floor block in a scratch tree; `--view` for the game's frame), `count_match.gd` and `run.mjs` (ticks), `run-view.mjs` (frames). Tables: `runs/117a9f54/crater-floor/`. A frame's time is the smaller of its two runs.
