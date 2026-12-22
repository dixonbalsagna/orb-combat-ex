# Speed rows 1 and 2: the scene, the commands and how to compare (2026-12-21)

Performance and Platform, for Rendering (row 1) and Camera (row 2). The rows are in [budgets.md](budgets.md) ("Over the hard limit, cheapest first"). One scene serves both.

| Row | What | Now | Limit | Owner |
| -: | :-- | :-- | :-- | :-- |
| 1 | Frame time, p99, plain match | 15.5 to 16.9 ms | 12 ms | Rendering |
| 2 | A full second pane, mean cost | +2.5 to +3.1 ms as shown; the work is between that and 3.8 to 4.7 | +2.0 ms, on the work | Camera |

## The scene

The game's own `--bench`: a plain AI match (**not** Pile-On, **not** Orb's switches), seed 4, 2,400 ticks, one tick a frame, vsync off, a 2560 by 1440 window (a smaller `--resolution` was not kept), OpenGL Compatibility, a release export of main `e8414f419`, on the development machine, quiet. It draws the split: two full panes in 12% of frames. Gameplay hash at tick 2400: `cba568b562a0f2eb`. Raw output: [runs/e8414f419/native/bench.txt](runs/e8414f419/native/bench.txt).

## The commands

Git Bash, from the repository root. `<x>` is a new folder in your scratch.

Build one commit (headless, no window; the program is `<x>/build/win/orb-combat-ex.exe`):

```bash
node docs/perf/tools/make-desktop-export.mjs --out <x>/build --rev <commit>
```

Run the bench through the window guard ([window-launcher.md](../tools/window-launcher.md)):

```bash
ORB_RUN_DATA=<x>/data node tools/machine/window-guard.mjs --limit 300 --proof <x>/proof.json -- --program <x>/build/win/orb-combat-ex.exe --fixed-fps 60 -- --seed=4 --frames=2400 --bench
```

**The proof file holds private window titles: keep it in scratch, never commit it.** Copy only the `BENCH` lines and the hash.

## The numbers, three runs (ms)

| | Run 1 | Run 2 | Run 3 |
| :-- | ---: | ---: | ---: |
| frame p50 | 10.4 | 10.2 | 9.9 |
| frame p95 | 14.4 | 13.8 | 13.2 |
| **frame p99** (row 1) | **16.9** | **15.9** | **15.5** |
| frame max | 26.4 | 28.4 | 22.6 |
| view update p50 | 7.4 | 7.3 | 7.2 |
| view update p99 | 11.4 | 10.7 | 10.6 |
| frame mean, two full panes | 12.2 | 12.2 | 12.0 |
| frame mean, other frames | 9.6 | 9.2 | 8.9 |
| **second pane, mean** (row 2) | **+2.5** | **+3.0** | **+3.1** |
| second pane, p95 | +1.5 | +1.9 | +2.8 |

## The ground fill hides part of a difference (read this first)

Camera found it ([second-pane-cost.md](../camera/second-pane-cost.md)); checked here in `render/core/tile_ground.gd` `_fill_slice` and `render/core/tile_field.gd` `fill`. The fill's slice is 0.75 ms plus half of (16.7 ms less the frame time smoothed over about ten frames), between 0.75 and 6 ms. So a millisecond of extra work takes half a millisecond off the fill, and **an uncapped frame shows two thirds of it**: the work is 1.5 times what is shown.

**That holds only when all of this is true:** the frame is about 6 to 16.7 ms; tiles are waiting to be filled; and the urgent budget is off. **The second rule limits it:** while a waiting tile is within 3,000 units of the camera the fill gets at least 4.5 ms, which at this bench's 9 to 10 ms frames is at or above the formula's slice, so nothing is given back and the full work shows. How often that is so in the bench is not logged. So **the work is between 1.0 and 1.5 times the difference shown**, and this bench does not say where.

**Which rows it touches**

| Reading | Touched? |
| :-- | :-- |
| Frame time, view update and second pane from the uncapped `--bench` ([budgets.md](budgets.md), [native-readings](native-readings-2026-12-21.md) section 4, both rows here) | **Yes** |
| Sim tick, FX and camera, render CPU and GPU, draw calls, memory, build time | No: timed or counted on their own |
| Headless Pile-On readings, capped at 60 a second (Pile-On frame, [native-readings](native-readings-2026-12-21.md) section 3, [see-through-and-beam](see-through-and-beam-2026-12-21.md) section 2, the crash-through bench) | Differently: there the formula sits at its floor, but the 4.5 ms urgent budget comes and goes with the frame's room, and the fill's median was 3.1 to 4.5 ms in three runs of one medium scene. Compare them less the fill (`f_all` minus `g_fill`) |

**Two rules.** Never compare across Rendering's fill-pace fix unless the "before" is taken with the fix in, or out, on both sides. And to see the work itself, pin the fill in **both** arms: `RenderTileField.steady_fill = true` (the captures' setting: the same work every frame) in a scratch build. No command-line flag sets it today; two lines that add `--steadyfill` are asked of Rendering ([pending/steadyfill/](pending/steadyfill/README.md)). Frame times with it pinned are for differences only, not what a player gets.

## How to compare

1. **Take your own "before" on the parent commit.** Main has moved since `e8414f419`; do not compare with the absolutes above.
2. **Three runs each, interleaved** (before, after, before, after). Throw away the first run of a new build (it pays the shader cache).
3. **Load before and after each run is written down.** A run on a busy machine is void.
4. **The hash does not change** for a render-side change.
5. **Row 1:** about 3 ms of an uncapped frame is the ground's tile fill using spare room by design, which is what the fill-pace fix changes. Read the view update lines beside the frame lines. At 60 Hz the fill sits near its floor unless urgent, so say which of your gain a 60 Hz screen would get.
6. **Row 2 is not a controlled A/B:** the two-pane frames are different moments of the match from the rest. A tighter control is the same command with `--nosplit` added after `--bench` (the flag is in `render/core/main.gd`; I have not run it).

**What the scene does not cover:** a Pile-On with two panes (the window guard does not allow that program), any machine but this one, and crash-through ([crash-through-2026-12-21.md](crash-through-2026-12-21.md)).
