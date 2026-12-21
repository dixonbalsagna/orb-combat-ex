# Native readings: memory and build time by planet size, the tile fill, and the first windowed bench (2026-12-21)

Performance and Platform, for the EP (ADR 0016 plan, sections 1 to 4). Orb's PC (Ryzen 7 9800X3D, RTX 5070 Ti), main at e8414f419, quiet window called by the EP. Every run valid (load 7 to 18% before, 8 to 26% after, fewer than 8 Godot, one program at a time, below-normal). Raw: `runs/e8414f419/native/` (`size-read.txt`, the six run files, `bench.txt`). Tools: `tools/pileon-chase/size-mem.mjs`, `size-read.mjs` (new), `chase_frame.gd --size=` (new), `make-desktop-export.mjs` (now through `godot-run.sh`).

## 1. Memory by planet size (native release export, Pile-On brawl, one player, 60 s, two repeats each)

| Size (columns) | Private bytes when the match is built | Highest private | Highest working set |
| :-- | ---: | ---: | ---: |
| small (2,560) | 411, 396 MB | 426, 415 | 485, 483 |
| medium (4,800) | 412, 421 MB | 437, 447 | 484, 485 |
| big (9,600) | **501, 478 MB** | **515, 497** | **546, 530** |

- **A native match is about 0.4 to 0.5 GB, the same size as the web page's 495 to 537 MB.** The engine and the 118 MB export are most of it; the planet adds little. **Big adds about 80 MB over medium (about 19%); small is no smaller than medium.** Huge (19,200) is held in the data and not measured.
- So memory is not what limits bigger planets, as the plan said. Video memory was not read in these runs (the bench does not print it); a windowed run with the engine monitors would give it.

## 2. Build time by planet size

Launch to a built, drawing match (engine start of about 5 s is in every figure). **First run of a size is cold** (the planet cache has nothing for it); the second reads the cache.

| Size | Cold | Cached |
| :-- | ---: | ---: |
| small | 27.8 s | 24.7 s |
| medium | 20.8 s | 17.4 s |
| big | **46.1 s** | **28.3 s** |

- **Big costs about 18 s more than its cached self, 25 s more than medium cold, and 11 s more than medium even when cached.** That is the plan's item 1 in numbers: a planet on a worker is the biggest felt gain, and it grows faster than the area (twice the columns, over twice the cold cost).
- Small is slower than medium in both rows; I have no explanation yet (it should be quicker). Treat the small row as unexplained, not as a result.

## 3. The ground tile fill (Pile-On brawl, medium, one player, headless, frames 600 on, Orb's state)

Headless is the CPU side only: no texture upload and no GPU. Frame parts, means (p95) in ms, over the two medium repeats:

| Part | ms |
| :-- | ---: |
| whole frame, CPU (`f_all`) | 12.8 to 14.5 (p95 16.9 to 18.2) |
| sim step and effects (`f_advance`) | 4.0 to 4.7 |
| view update (`f_view`) | 8.3 to 9.2 (p95 11.3 to 12.1) |
| of which **tiles** (`v_tiles`) | **3.9 to 4.1** |
| of which tile **fill** (`g_fill`) | **3.0** (p95 5.1 to 5.3) |
| the rest of the tiles: keep-off, then select, sight line, feet | 0.34 to 0.42, then 0.10, 0.16 to 0.20, 0.13 to 0.16 (params, water, scar and bowls together about 0.15) |
| planet strip (`v_planet`) | 0.8 to 1.0 |
| fighters | 2.1 to 2.3 |
| VFX layer, particles, HUD and audio | 0.3, 0.05, 0.35 |

- **The fill is a third of the view update and about a fifth of the frame.** It is **elastic, not a fixed cost**: it takes half of the frame's spare room (0.75 ms at least, 6 ms at most; `RenderLook.TILE_FILL_*`), and it ran at 80% or more of its budget in 97 to 98% of frames. About 0.07 tiles are stored a frame (about 4 a second). At big the frame is longer, so the budget shrinks (fill 1.6 to 2.2 ms).
- **This corrects my plan's item 3.** The ground is not rebuilt as mesh arrays each frame; it is a time-boxed fill of tile layers from World's field and the sim's ground. The movable part is that fill: up to 3 ms mean and 5 p95 of the main thread, **but it reads the live ground (craters, rebakes), so a worker needs a versioned copy**: Rendering's call, not a free win.
- **By size (mean f_all, p95):** small 13.0 to 13.9 (17 to 18); medium 12.8 to 14.5 (17 to 18); **big 14.6 to 15.4 (22 to 24)**. At big, 7 to 10% of frames take over 20 ms of wall time on the CPU side alone, and the 60 fps line is missed before any GPU work.

## 4. The first windowed bench, through the guard (plain `--bench`, the AI match, seed 4, 2,400 ticks)

The guard's proof held on all three runs (never the foreground window, below-normal, hidden desktop). Same hash on all three: `cba568b562a0f2eb` (deterministic).

| | Run 1 | Run 2 | Run 3 | 2026-10-27 (d7647634) |
| :-- | ---: | ---: | ---: | ---: |
| frame mean / p50 / p95 / p99, ms | 9.9 / 10.4 / 14.4 / 16.9 | 9.6 / 10.2 / 13.8 / 15.9 | 9.2 / 9.9 / 13.2 / 15.5 | p50 3.3, p95 5.0, p99 9.2 |
| view update p50 / p95 | 7.4 / 9.5 | 7.3 / 9.3 | 7.2 / 9.1 | 1.5 / (not listed) |
| sim tick p50 / p95 | 0.56 / 1.19 | 0.55 / 1.09 | 0.53 / 1.03 | 0.32 |
| render CPU / GPU mean | 0.43 / 0.07 | 0.40 / 0.08 | 0.37 / 0.07 | GPU 0.05 |
| draw calls p50 / p99 | 158 / 264 | 158 / 264 | 158 / 264 | 114 / 167 |
| two full panes in 12% of frames: frame mean | 12.2 | 12.2 | 12.0 | |
| the other frames | 9.6 | 9.2 | 8.9 | |

- **The GPU is nowhere near the limit** (0.07 ms of render time on the RTX); the frame is the main thread. This is the number the web bench could not give.
- **A full second pane costs +2.5 to +3.1 ms mean (+1.5 to +2.8 at p95)** here, in a plain AI match: this is the nearest reading of the partner inset's worst case (a live, full pane). Rendering's cheaper "warm follower" is not built, so its shut and open costs are not measured; a Pile-On with two panes is not in the guard's allowlist (the chase program is not a `--bench` run).
- **Against October the same bench reads about three times slower** (frame p50 3.3 to 10.2 ms, view update p50 1.5 to 7.3). **Not like for like**: the match is different (the hash is not October's), the window here is 2,560 by 1,440 (my `--resolution` ask was not kept; October's size is not recorded), and the tile ground, crowds and more have landed since. But the direction matches the web reading (mashcity view update 6.5 to 11 ms) and says the view update has grown by several times on native too. I'd treat it as the biggest finding of today and a reason to look at which part grew, before anything is threaded.
- The first run took 64 s, the next two 40 and 39 s: the first pays the shader cache (cold start), as in October.

## What I did not do

- The **see-through scene with a building in the way**: it needs a staged scene (a hook that puts a fighter behind a building with the row on); not built. The earlier web pair drew the same list with the row on and off, so it never had a building in the way.
- **Native video memory** and **huge** (held).
- **Linux, macOS, Deck**: not measurable here.
- Laptop-class scaling of any of this: estimates only (ADR 0013).
