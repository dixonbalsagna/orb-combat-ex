# Performance budgets (desktop, 2026-12-21)

Owner: Performance and Platform. The game is a desktop download (ADR 0016), so these budgets are for the native program. The web table this replaces (2026-10-16) is in git history at `8f7bffde2`; its rows are cited by older notes.

**Every limit is PROVISIONAL**: a number to build toward until minimum specs are set before launch (ADR 0013: there is no target machine). A **target** is where we want to be; a **hard limit** is where a build is held.

**The readings are from one very fast PC** (the development machine; OpenGL Compatibility). They say nothing about any other machine. The frame targets keep the old rule of half a 60 fps frame at p95 (8.3 ms), so that a processor half as fast still has a chance.

## How to read "Status"

| Mark | Meaning |
| :-- | :-- |
| **READ** | Measured on the native release program, on the scene the row names |
| **PART** | A native number, but of part of the row: CPU only (headless), an editor build, another scene, or worked out from a reading |
| **GUESS** | No native reading. The limit and any figure are carried from the web build or are my proposal |

Sources: **[N]** [native-readings-2026-12-21.md](native-readings-2026-12-21.md) (main e8414f419), **[S]** [see-through-and-beam-2026-12-21.md](see-through-and-beam-2026-12-21.md), **[R]** [Rendering's city profile](../rendering/city-view-profile-2026-12-21.md) (cae0a7229, editor build, headless). "Plain match" is the game's own `--bench` (AI match, seed 4, 2,400 ticks, windowed at 2560 by 1440). "Pile-On" is the city brawl, 13 bodies.

## The frame

| Row | Target | Hard limit | Native reading | Status | Owner |
| :-- | :-- | :-- | :-- | :-- | :-- |
| **Frame time, plain match** | p50 6.0, p95 8.3 ms | p99 12 ms | p50 9.9 to 10.4, p95 13.2 to 14.4, p99 15.5 to 16.9 ms: **over** [N] | **READ** | Rendering, and every director for its share |
| **Frame time, Pile-On** (CPU side) | p95 8.3 ms | p99 12 ms | mean 12.8 to 14.5, p95 16.9 to 18.2 ms (medium); big planet p95 22 to 24: **over** [N] | **PART** (headless: no GPU, no draw) | the same |
| **No long frame** after the warm-up | none over 33 ms | none over 50 ms | plain match worst 22.6 to 28.4 ms [N]; a city with crash-through: not read | **PART**; crash-through **GUESS** | the same |
| **A full second pane** (partner view, two players apart) | +1.0 ms mean | +2.0 ms | +2.5 to +3.1 ms mean, +1.5 to +2.8 p95 (plain match) [N]; the work may be up to 4.7 ([why](speed-rows-1-2.md)): **over** | **READ** as shown; the work **PART**. The partner strip: not read, and **not cheaper** while live (same render call; in a Pile-On it also poses all 13 bodies); a still under Reduce flashing ([scene](partner-strip-scene.md)) | Camera, Rendering |

**Read the uncapped frame with care:** the ground's tile fill spends spare room by design, about 3 ms of an uncapped frame that a 60 Hz screen would spend waiting [R]. It also gives time back when a frame lengthens, so a difference read uncapped can be up to a third smaller than the work ([speed-rows-1-2.md](speed-rows-1-2.md)). Rendering's fill-pace fix is not on main yet.

## Inside the frame

| Row | Target | Hard limit | Native reading | Status | Owner |
| :-- | :-- | :-- | :-- | :-- | :-- |
| **Sim tick**, plain match | 0.4 ms mean | 1.0 ms p99 | mean 0.55 to 0.61, p99 1.63 to 1.71 ms: **over** [N] | **READ** | Simulation |
| **Sim tick**, Pile-On | 0.4 ms mean | 1.0 ms p99 | 1.6 to 2.1 ms in quiet frames [S]: **over** | **READ** (mean; p99 not tabled) | Simulation, Encounter |
| **Rollback: 8 ticks** (ADR 0001's revisit line) | 3 ms | 3 ms | Pile-On: about 14.6 ms plus 2.3 ms take and restore: **over** | **PART** (8 x a read tick, not a re-run) | Netcode, Simulation |
| **FX and camera, per tick** | 0.6 ms mean | 1.5 ms p99 | plain match mean 1.2 to 1.3, p99 2.3 to 2.7 ms: **over** [N] | **READ** | VFX, Camera |
| **View update, per frame** | 2.0 ms mean | 4 ms p99 | plain match mean 6.3 to 6.6, p99 10.6 to 11.4; Pile-On mean 8.3 to 9.2: **over** [N] | **READ** | Rendering, Animation, UI, VFX |
| **Ground tile fill** | inside the view update | 0.75 to 6 ms by design | 3.0 ms mean, 5.2 p95, Pile-On [N] | **PART** (headless) | Rendering |
| **Render time, GPU** | 4 ms | 8 ms (both proposed) | 0.07 ms mean, p99 under 0.3 [N] | **READ** (a very fast card) | Rendering, VFX |

## Drawing

| Row | Target | Hard limit | Native reading | Status | Owner |
| :-- | :-- | :-- | :-- | :-- | :-- |
| **Draw calls, per frame** | 100 | 300 | p50 158, p99 264, worst 267 (plain match) [N] | **READ** | UI, Rendering |
| **Primitives, per frame** | 300 k | 450 k | none (web, October: 523 to 624 k) | **GUESS** | World, Rendering, Camera |
| **Particles** | VFX's pools (`docs/vfx/effect-budgets.md`) | the pools' caps | none natively (web: at most 85 live in staged scenes) | **GUESS** | VFX |
| **Terrain deformation upload** | under 0.05 ms a tick | 0.15 ms | never measured on its own | **GUESS** | World, Simulation |

## Memory, size and loading

| Row | Target | Hard limit | Native reading | Status | Owner |
| :-- | :-- | :-- | :-- | :-- | :-- |
| **Process memory** (private bytes) | 600 MB | 1 GB (both proposed) | built match: small 396 to 411, medium 412 to 421, big 478 to 501 MB; highest 515 [N] | **READ** | Rendering, Tools |
| **Video and texture memory** | 128 MB | 256 MB | none (web: 73 to 91 video, 23 to 25 texture) | **GUESS** | Art, Rendering |
| **Allocation growth** | none over a 3,000-tick scene | any growth | not measured (the engine's counter reads 0 in a release build) | **GUESS** | every director with a per-frame loop |
| **Download** | 60 MB compressed | 100 MB (both proposed) | program 121.9 MB; 45.6 MB compressed (e8414f419, gzip) | **READ** (a size) | Tools |
| **Start to playable**, medium | 10 s cached | 30 s cold | about 15 s cold, 5 s cached to the menu (October, d7647634); a built Pile-On match 20.8 s cold, 17.4 cached [N] | **READ** (the October figures are old) | Tools, Rendering, World |
| **Build a big planet** | 15 s | 30 s cold | 46.1 s cold, 28.3 cached, engine start included [N]: **over** | **READ** | World |
| **Planet slice read** (once, at touch-down) | 150 ms in one call | 400 ms | none natively (web x1: 0.69 to 1.36 s) | **GUESS** | World |
| **Run-mode state** between stages | 50 KB, save under 20 ms | 150 KB | not built | **GUESS** | World, Simulation |

## Over the hard limit, cheapest first

A paper ranking, not measured. Rows 1 and 2 have their scene, commands and way to compare in [speed-rows-1-2.md](speed-rows-1-2.md). **S** one park by one director, **M** several parks or a timing split first, **L** many parks, new technology or a ruling.

| # | Row | Short by | Size | What would do it | Owner |
| -: | :-- | :-- | :-- | :-- | :-- |
| 1 | Frame p99, plain match | 3.5 to 5 ms | S | The fill-pace fix (about 3 ms, Rendering's estimate) and the planet refresh (about 0.5); lands near the line, maybe not under | Rendering |
| 2 | A second pane | 0.5 to 2.7 ms mean | M | Time it by piece, then stop posing bodies and visiting buildings that are not in that pane's picture ([Camera's cost note](../camera/second-pane-cost.md)). A smaller strip is no saving by itself | Camera (code: Rendering, Animation) |
| 3 | FX and camera p99 | about 1 ms | S to M | Time it by piece first; the split rig is about 1 ms a tick (editor build) | Camera, then VFX |
| 4 | Build a big planet, cold | 16 s (cached, 28 s, is inside) | M | Split the build's time first; a worker thread alone only keeps the window alive | World |
| 5 | Sim tick p99 | 0.7 ms plain, over 1 ms Pile-On | M | Slimmer parked and away bodies; the director's Pile-On cost | Simulation, Encounter |
| 6 | View update p99 | about 7 ms (about 4 after the fill-pace fix) | L | Cheaper fill jobs, the planet refresh, the body loop. The 4 ms line dates from the web | Rendering, Animation, UI, VFX |
| 7 | Frame, Pile-On | at least 5 to 6 ms (CPU alone) | L | All of rows 1, 5 and 6 together | Rendering, Camera, Animation, Simulation |
| 8 | Rollback, 8 ticks | about 14 ms | L | A native-code sim core, or a ruling that real rollbacks rarely replay 8 ticks | Netcode, Simulation |

## The build gate (proposed; QA and Tools own the wiring)

1. **Sim hash** unchanged by a render-side change (`--headless --bench --seed=4` prints it). Exact, and safe on any runner.
2. **Draw calls** from the windowed plain `--bench` through the guard (Tools' `tools/machine/window-guard.mjs`): fail on a change over 5% at p50 or p99. The same numbers on all three of the first runs.
3. **Timings are ratios** of a commit over its parent, three interleaved repeats on one machine: a median over 1.10 is a regression; 1.05 to 1.10 is reported. Never gate on a hosted runner's clock.
4. **A run on a busy machine is invalid**, not compared: load before and after is written with it.
5. **The absolute limits above gate only on a quiet, named machine.**

## Reading someone else's frame-time numbers

- **An average hides the frames that matter.** Ask for p50, p95, p99, the worst frame and the count over budget.
- **Ask what the scene was, and whether it has the first use of each effect** (a beam, a collapse, a crowd).
- **Headless is the CPU's side only**, and its screen is 64 by 64 unless a size is set.
- **Uncapped frames overstate the tile fill** (above).
- **Ask what machine, the load at the time, and whether it was a release build.** An editor build reads slower; only its shares hold.
- **A fast GPU is not a lead on the CPU.** The frame here is bound by the main thread.

## Readings owed

Primitives, video memory, particles and the worst frame with crash-through, on the native program. The crash-through bench is written ([crash-through-2026-12-21.md](crash-through-2026-12-21.md)).
