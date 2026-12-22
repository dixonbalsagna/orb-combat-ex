# The planet and the ground: time and memory budget (2026-12-21)

Performance and Platform, stream 9 of [planet-and-ground.md](../ep/proposals/planet-and-ground.md). From kept records and code only: **no bench was run for this page.**

Every figure is from the development machine unless it says otherwise. It says nothing about any other machine.

## In short

- **The long frame at a big crater has never been timed on current native code.** In a town the measured cause is many buildings changing at once (56 to 65 ms, web, older code). In the open the likeliest from the code is the ground asking for all its re-bakes in one frame, which grows with the square of the crater.
- **The new ground gets little time:** 0.3 ms of a quiet frame and 2 ms on a crater's own frame, because the frame is already over its limits. Fix the two causes above first.
- **Most of the new pieces can be cheap** if they stay in the picture, are worked out from the record and the seed, and add no planet-wide lattice and no record per piece.
- **The bench is written** and needs only a free PC: today's crater baseline first, about 30 minutes.

## 1. Where the time and memory go today

**Read** = a native reading on a quiet PC. **Rough** = headless, a busy PC, the web build or older code. **Guess** = an estimate. **Old** = the path has changed since.

**In short:** the ground's dearest work per frame is the tile fill, about 3 ms of a budget that stretches and shrinks by design. Its dearest work at load is building the world, which grows with planet size. Its memory is small beside the whole process. Crater bands, cracks and cut-only craters have no frame reading at all.

### Load

| Planet (columns) | Launch to a built match, cold / cached | Process memory when built | Planet, ring and bake, cold / warm | Match start, cold / warm |
| :-- | :-- | :-- | :-- | :-- |
| small (2,560) | 27.8 / 24.7 s (not explained) | 396 to 411 MB | 1.2 / 0.06 s | 2.5 / 2.0 s |
| medium (4,800) | 20.8 / 17.4 s | 412 to 421 MB | 3.2 / 0.14 s | 3.0 / 2.0 s |
| big (9,600) | 46.1 / 28.3 s | 478 to 501 MB | 10.4 / 0.40 s | 8.7 / 5.3 s |
| huge (19,200, not offered) | not read | not read | 15.8 / 0.51 s | 14.4 / 7.2 s |

The first two columns are **read** ([native-readings](native-readings-2026-12-21.md), e8414f419, built program, engine start of about 5 s inside). The last two are **rough** ([planet-build-audit](../world/planet-build-audit.md), headless, PC shared). The height bake alone is 1.7 to 2.4 s cold and 12 ms from its cache (rough, [gen3-field](../world/gen3-field.md)). Ground lattice memory by size is a **guess**: about 1, 4, 15 and 61 MB for one planet, three times that with three kept ([planet-a1-design](../ep/proposals/planet-a1-design.md)).

### Flying: refresh and tiles

| What | Figure | How far to trust it |
| :-- | :-- | :-- |
| Tile fill, medium | 3.0 ms mean, 5.1 to 5.3 p95 | Rough (headless Pile-On, e8414f419). It spends spare frame room, so it is elastic |
| Tile fill, big | 1.6 to 2.2 ms | Rough. Smaller because the frame is longer, not because the work is |
| Whole tile ground | 2.7 to 4.1 ms | Rough (headless; one editor build) |
| One tile job | about 26 ms of work a tile, spread over frames | Rough ([city profile](../rendering/city-view-profile-2026-12-21.md)) |
| Arriving far off (a long send's landing) | 239 to 741 ms of work over 69 to 224 frames; worst slice 5 ms, once 19 | Rough (headless, [far tiles](../rendering/runs/2026-11-01a-far-tiles/README.md)) |
| Tile store | 800 layers of 5 levels (512 to 32 units), at most 512 drawn, one full pane wants about 190; about 5 MB | Guess from code and [planet-sizes-plan](../rendering/planet-sizes-plan.md) |

### Reading the damage records

| What | Figure | How far to trust it |
| :-- | :-- | :-- |
| One sight-line read, at 95 / 300 / 1,500 records | 6 / 10 / 29 µs after the store batching | Rough (PC 80% busy, [store-batch](../world/runs/0d10e920/store-batch/README.md)) |
| One height read, same counts | 10 / 17 / 35 µs | Rough, same run |
| Ground read with 40 / 170 heaps | 4.5 / 5.4 µs | Rough |
| A cold column read | 10 to 21 µs. The water step re-reads about 1,960 columns: **25 to 45 ms in one tick** | Rough ([late-ticks](late-ticks-2026-11-07.md), headless, November) |
| Memory | 128 bytes a record; nothing merges old marks, so the store only grows | From code |

### Cracks, depth, bands, cut-only

| Piece | Figure | How far to trust it |
| :-- | :-- | :-- |
| Cracks by material (G1) | **No frame reading.** A sketch of the planned grooves: +0.01 ms on the discrete graphics, +0.39 to 0.50 ms on integrated graphics at 720p | [hybrids bench](ground-hybrids-bench-2026-12-18.md); a sketch, not the game |
| Depth on healthy ground (G2a) | No cost visible above noise | Rough |
| Crater bands | **Never read** | |
| Cut-only craters | **Never read**. An earlier floor mode took 3.0 to 3.7 ms a dig on a busy PC | Rough |

### Snapshot and graphics card

- **Snapshot:** whole 13-body Pile-On, take 0.9 to 1.3 ms and restore 0.7 to 1.0 ms; bodies are 85 to 90% of it ([snapshot-cost](../sim/snapshot-cost.md)). The column arrays are 55 to 413 KB from small to huge (guess).
- **Graphics card:** the whole native frame takes 0.07 ms there on the development machine. The ground has never been split out. On the web on integrated graphics, before the tile ground, terrain was about half of a wide shot (old).

### Never measured

Huge (memory, launch, frame); native video and texture memory; the terrain upload on its own; graphics-card time for the ground; the frame cost of cracks, bands, the mark table and cut-only; record counts over a long real match; **the long frame at a big crater on current native code.**

## 2. Budgets for the new pieces, and what gives way first

**These are limits I propose, not measurements.** Today's frame is already over its limits ([budgets](budgets.md): p95 13 to 14 ms against 8.3), so the new ground gets very little steady time, and the long-frame fixes in section 3 come first.

**All new ground together:**

| | Normal setup | Lighter setup |
| :-- | :-- | :-- |
| Processor, a frame with nothing breaking | **0.3 ms** | 0.1 ms |
| Processor, added to a crater's own frame | **2 ms**, the rest spread at 2 ms a frame | 1 ms |
| Whole frame at a big crater (today's rule) | none over 33 ms; never over 50 | the same, on its own machine |
| Graphics card, integrated at 720p | **1.0 ms** | 0.4 ms |
| Draw calls | +10 | +4 |
| Load, cold / cached: medium | **+1.5 s / +0.2 s** | the same |
| Load, cold / cached: big | **+3 s / +0.4 s** (big is already over at 46 / 28 s) | the same |
| Memory: medium / big | +20 / +40 MB | +8 / +16 MB |

**By piece** (processor and card figures are the piece's share of the rows above):

| Piece | Steady | At the crater | Load and memory | Lighter setup |
| :-- | :-- | :-- | :-- | :-- |
| **The bones** (what lies under a point, [World's page](../world/planet-with-bones.md)) | 0: a column is worked out when something asks, and remembered | **0.4 ms**: about 30 columns, the centre and a ring ([the bones](#the-bones-what-worlds-estimates-mean)) | No load step; under 1 MB | The same: the sim reads them |
| **Grooves you can see into** (G1c): pixel work and a small table | Processor 0. Card 0.5 ms (the sketch read 0.39 to 0.50 at 720p); at most the nearest 8 runs | Table write 0.1 ms | 1 MB | Off; the painted crack stays |
| **Slabs thrown up** (G1d): placed once, drawn in one batch a kind | 0.05 ms, 1 to 6 draw calls, card 0.2 ms | **1 ms** to build, spread past that. At most 90 a crater, 400 alive, about 40 triangles each | 2 MB | Half as many, biggest blows only |
| **Layers in crater walls** | Processor 0. Card 0.2 ms | 0 | One byte a tile node, under 1 MB; reading the beds may add 2.5 ms to a tile job (26 today; World's 2 µs a bed read over 784 nodes is about 1.6) | The two crater bands already built |
| **Finer ground near the fight** | 0 on the frame: it is tile-fill work, so a dearer tile arrives later, not slower. A tile job **at most 30 ms** | No new tiles forced by the crater beyond today's | Picture only: no new planet-wide field | Drop the finest level (32 units) |
| **Rivers, plates, settings at load** | 0 | 0 | The load row above. Guesses from the code: plates add about a third to the height bake, rivers about 0.2 s once | No saving: the same planet on every PC |
| **Pieces that fly and stay** | Resting pieces cost nothing on the processor; at most 300 drawn | 0.5 ms; flying stays inside today's pool (460) | 4 MB | Effects "low" counts (×0.35), 100 resting |

**Three rules that keep it inside these:**

1. **No planet-wide finer lattice in the sim.** Half the spacing is four times the points: about 7 s of cold bake and 4 times the field memory at medium (a guess), and it changes the hash. Finer detail is drawn, or read only in creased cells as today.
2. **No record per piece or per slab.** A crater stays one record; what lies in it is worked out from the record and the seed. Records are read for as long as the match lasts, and the store is never merged.
3. **The lighter setup changes drawing only,** never the sim, so two players on different settings stay in step. It does not exist yet: the Light row is written and hidden, and nothing in `render/` reads it ([light-setup](light-setup-2026-12-20.md)).

**What gives way first,** in this order:

1. Pieces in flight (fewer).
2. Slabs (fewer, then biggest blows only).
3. Grooves (paint instead).
4. Layers (two bands).
5. The finest tile level.
6. Rivers on a big planet, if load cannot be met (only as a planet setting both players share).

**Never:** the crater's shape, the records, what is the same on every PC, and nothing drawn over a fighter.

## The bones: what World's estimates mean

World's [section 1.8](../world/planet-with-bones.md) gives **estimates**: 8 to 15 µs a fresh column, about 2 µs a bed read, a cache of a few thousand columns, one per 128-unit cell. The arithmetic below takes 12 µs. Nothing is built, so nothing is timed.

**At a big crater.** The cost is set by who reads, not by the crater:

| Radius | Cells inside the bowl | All of them, fresh | A ring round the rim only |
| --: | --: | --: | --: |
| 600 | 69 | 0.8 ms | 29 cells, 0.3 ms |
| 1,700 | 554 | 7 ms | 83 cells, 1 ms |
| 3,000 | 1,726 | 21 ms | 147 cells, 1.8 ms |
| 6,100 (meteor) | 7,137 | 86 ms | 299 cells, 3.6 ms |
| 8,320 | 13,275 | 159 ms | 408 cells, 4.9 ms |

**So the sim must never walk the footprint in one tick.** A centre and a fixed number of rim points (about 30 columns) is 0.4 ms at any size. If slopes need more (`letGo`), spread them over ticks by a fixed rule. A damaged crater does not make the bones stale (they are the ground as generated), and a rollback re-run hits the cache.

**Flying fast over fresh ground.**

| Reader | 3,500 a second (flat out, base level) | 18,600 a second (two levels up) |
| :-- | --: | --: |
| The sim, under one body | 0.005 ms a frame | 0.03 ms |
| The sim, under 13 bodies | 0.07 ms | 0.4 ms |
| A picture that coloured healthy ground from the bones, a band 6,400 wide | **0.3 ms a frame** | **1.5 ms a frame** |

For the tile fill, a tile at the two coarser fine levels holds 600 to 2,500 cells and 784 nodes, so reading bones for every node is up to **9 ms on a 26 ms tile job**: the tiles arrive about a third later.

**At load.** Nothing, if it stays on demand. Two things would change that: a planet-wide bake (about 540,000 cells at medium, **6.5 s**; big four times that: never), and a first picture that reads bones for its ground (54 whole-planet tiles and about 190 near ones: **0.5 to 2 s**, against a cached-load allowance of 0.2 s).

**Is the cache the right size?** **Yes for the sim, no for the picture.** The sim's reads are points under bodies and a ring at each crater: a few hundred live cells, so a few thousand is plenty. A picture walking footprints is another matter: the biggest craters hold 7,000 to 13,000 cells, and a tile set tens of thousands, and an oldest-out cache smaller than what is walked in turn misses every time. So:

1. Keep the cache at about 4,000 columns for the sim.
2. The picture keeps what it needs with its own tiles (one byte a node, above) and reads bones only for dug or broken ground. Healthy ground keeps the generator's look.
3. Store columns packed (about 200 bytes), so 4,000 are under 1 MB; an object a column would be several.

**The bench measures this first** (`bones_bench.gd`): a fresh column, a cached one, a bed read, each crater's footprint, and the flight lines. It waits for `sim/world/bones.gd`.

## 3. The long frame at a big crater

Read from code at f6c3a7d42 and the kept records. **Nobody has timed a big crater on current native code**, so the order below is my judgement, not a reading. The largest bowl is 8,320 units in radius and a meteor's 6,100. The old 600 cap for an ordinary blow does not hold for a body hitting the ground, because the power model is on (`data/fight/power.json`).

**What one frame does:** the sim digs, settles and records the crater, then damages every building in reach (falls, heaps, people); the picture takes the new record (buildings re-set, ground field re-uploaded, tiles asked to re-bake, sight line re-read); effects burst. A slow frame then runs two sim ticks, which makes the next one slow too.

| # | Cause | Evidence | Fix | Size, owner |
| -: | :-- | :-- | :-- | :-- |
| 1 | **In a town: many buildings change in one frame** | **Measured** ([building falls](building-falls-2026-12-03.md)): 14 to 18 falls, **56 to 65 ms** frames (web, integrated graphics, a staged blast). The view took 27 to 32, effects 13 to 15, sim 10 to 11. Cuts have landed since; not re-read. A *damaged* building in view is still re-set the same frame with no cap (`planet_view.gd`, `_visit_budgeted`: only ground-moved ones are spread) | Spread changed-building visits over 2 to 4 frames, nearest first; stagger the fall setup | M, Rendering and VFX |
| 2 | **The ground asks for its re-bake all at once** | From code. `tile_field.gd` `_mark_ask` walks a grid of points over the crater's whole footprint at four tile levels, with no cap or time budget: about **300 points at radius 600, 1,500 at 1,700, 16,000 at 6,100, 30,000 at 8,320**. The bakes are budgeted; the asking is not. Cost per point unmeasured (at 1 to 3 µs, a guess: 16 to 90 ms for the biggest) | Take each level's tile range from the footprint's bounds instead of walking points, or ask a level a frame | S to M, Rendering |
| 3 | **The dig itself** | **Measured** ([pre-play read](preplay-read-2026-11-01.md)): the meteor's dig took **11 to 17 ms** at radius 6,100, 2.3 at 3,000. Damage and heaps come on top | Time settle, the record and the building loop apart, then trim; a smaller meteor is a design call | M, World and Simulation |
| 4 | **The ground memory goes cold** | From code; per column measured. The record clears every remembered column it reaches, all of them for a very big crater. About 50 µs a coarse column: about 4 ms at radius 600, 11 at 1,700, 30 for the whole ring (estimates), paid by whoever reads next | Refill over a few ticks, same results | M, Simulation |
| 5 | **The picture reads in and round the new bowl** | **Measured** before two later cuts ([floor reads](crater-floor-reads-2026-12-02.md)): up to 13 ms in the worst frame after a crater of radius about 2,000, more than half of it the sight line | Re-time after 2 and 4; if still high, defer the re-read a frame where no body is in the bowl | S, Rendering |
| 6 | **The ground field re-uploads** | From code: every column in reach is recomputed and the whole strip texture sent again. 1.1 ms (worst 5.8) in other play | None until timed | S, Rendering |

**Already fixed or unlikely:** the meteor's first-use shader (129 ms, now warmed at load); the crowd's startle that walked every building (68 ms); particles, sounds and the camera are capped or small.

**Rollback:** every re-run tick repeats the dig, damage and memory clears, so a crater inside a rollback costs that many times over. Effects and sounds do not replay.

**What I would do first:** number 2, because it is small, in one file, and grows with the square of the crater; then 1. Both need the timing in section 4 to prove them.

## 4. The benches for the first quiet hour

**Written, never run.** The hooks apply to a scratch copy of the current code; nothing has been built or timed with them.

**One script covers every piece that has a switch** ([ground-bench.mjs](tools/pileon-chase/ground-bench.mjs), with `hook-ground.mjs` and `crater_stage.gd`). It builds today ("off") and the piece ("on") as two scratch programs and times them in turn. It is headless: the processor's side only.

| Scene | What it does | What is read |
| :-- | :-- | :-- |
| **bones** (first) | World's reads on their own, once the code is in | Fresh and cached column, bed read, crater footprints, flight lines |
| **crater** | In open ground and in the densest city, a crater of 600, 1,700, 3,000, 6,100 (meteor) and 8,320 in turn every 4 s, with the landing's damage and effects, the fill pinned | The worst frame in the half second after each dig, the time over the median, and each part: dig, damage, ground memory, **the re-bake asking**, ground field, building visits, sight line, effects, sim, view |
| **fly** | Flat out round the planet, medium and big, fill pinned | Frame, view, tiles and sim: p50, p95, p99 |
| **load** | Small, medium, big, cold then cached | Launch to a built match and process memory |

**Prepare (any time, while the PC is busy):**

```
node docs/perf/tools/pileon-chase/ground-bench.mjs prepare --dir <new folder> --rev HEAD
```

**Run (quiet PC, about 30 minutes, an estimate):**

```
node docs/perf/tools/pileon-chase/ground-bench.mjs run --dir <that folder> --out <new folder>
```

**The first quiet hour, in order:**

1. **The baseline, today's ground** (the two commands above, one arm). It settles section 3's order and gives the crater frame its first native reading.
2. **Then one piece at a time,** adding its switch to `prepare`:

| Piece | Add to `prepare` | Ready? |
| :-- | :-- | :-- |
| Crater bands (layers, first cut) | `--on data/render/crater-bands.json:enabled=true` | Yes |
| Plates and ranges | `--on data/biomes/land.json:b.enabled=true` | Yes |
| Rivers | `--on data/biomes/rivers.json:enabled=true` | Yes, with plates |
| Grooves (G1c), slabs (G1d) | their switch, or `--on-patch <park>` | Not built. A card reading is needed too (below) |
| Finer near-fight ground | `--on-patch <park>` | Not designed |
| Pieces that stay | `--on-patch <park>` | Not designed |

**What this bench cannot see:** the graphics card (grooves and layers are mostly card work), a real window's pacing, and integrated graphics. For the card, the grooves sketch has its own runner (`research/ground-hybrids/bench.mjs --igpu`); for a built piece I need a windowed staged run through the guard, which waits on Tools' `--staged-bench` flag.
