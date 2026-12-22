# Speed rows 1 and 2: the scene, the commands and how to compare (2026-12-21)

Performance and Platform, for Rendering (row 1) and Camera (row 2). The rows are in [budgets.md](budgets.md) ("Over the hard limit, cheapest first"). One scene serves both.

| Row | What | Now | Limit | Owner |
| -: | :-- | :-- | :-- | :-- |
| 1 | Frame time, p99, plain match | 15.5 to 16.9 ms | 12 ms | Rendering |
| 2 | A full second pane, mean cost | +2.5 to +3.1 ms | +2.0 ms | Camera |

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

## How to compare

1. **Take your own "before" on the parent commit.** Main has moved since `e8414f419`; do not compare with the absolutes above.
2. **Three runs each, interleaved** (before, after, before, after). Throw away the first run of a new build (it pays the shader cache).
3. **Load before and after each run is written down.** A run on a busy machine is void.
4. **The hash does not change** for a render-side change.
5. **Row 1:** about 3 ms of an uncapped frame is the ground's tile fill using spare room by design, which is what the fill-pace fix changes. Read the view update lines beside the frame lines. At 60 Hz that fill already sits at its floor, so say which of your gain a 60 Hz screen would get.
6. **Row 2 is not a controlled A/B:** the two-pane frames are different moments of the match from the rest. A tighter control is the same command with `--nosplit` added after `--bench` (the flag is in `render/core/main.gd`; I have not run it).

**What the scene does not cover:** a Pile-On with two panes (the window guard does not allow that program), any machine but this one, and crash-through ([crash-through-2026-12-21.md](crash-through-2026-12-21.md)).
