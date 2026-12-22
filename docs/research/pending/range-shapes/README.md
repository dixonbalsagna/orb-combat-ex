# Parked, off: the mountain shapes in the engine

Research, 22 December 2026, for World to own. Options 3 (jagged) and 4 (ribbed) of [A range that is a range](../../../../research/planet-gen/README.md), so Orb's pick can go in whichever it is. **Not landed.** Both need Research's plates (`land.json` `b`), which are still off.

**The switch is one word:** `"shape"` in `data/biomes/ranges.json`: `own` (as it ships), `jagged` or `ribbed`. On `own` no planet, hash or cached file changes.

| Patch | What |
| :--- | :--- |
| `range-shapes.patch` | World's files |
| `grant-tools.patch` | Tools' files: the schema, its map line, five cases, one name in a list |

Apply both together: the data job fails with only one.

## Results

In the engine, no window. **From these two patches, applied to a clean copy of commit `02dff7f6`:** the file checks (`world-statics`, `world-checks`, `validate` and its self-test), the import, `ranges_check`, its control and `b_check`. The planet comparison, World's other eight checks and the timings ran before the last edits, on `6c796ceb`; those edits touched only `ranges_check.gd` and its listed time.

| What | Result |
| :--- | :--- |
| Heights against the JavaScript: 300 places on each of planets 3, 4 and 7, for all three shapes | 2,700 of 2,700 the same to the last bit, and 2,700 of 2,700 volcanic scores |
| The same check with the switch ignored, which must fail | Fails, on exactly the 6 rows of jagged and ribbed |
| Steps in the ground, 24 walks over planet 3's ranges for each shape | None. The search finds every step of 5 units planted in it |
| The same in JavaScript, 480 walks on each of planets 3, 4 and 7 (`node research/planet-gen/check-walk.mjs`) | None. It finds all 216 planted steps of 2, of 3 and of 5 units |
| The switch on `own`: planets 7 and 13, old and new kinds, with and without rivers, and with the plates on, with and without the patch | The 8 digests are the same |
| World's checks with the patch in: `b_check`, `land`, `climate`, `planet`, `planet_cache`, `step`, `relief_cap`, `pack_land`, `world_default` | 0 failed in each |

The first version of the check's step search read the ground every 60 units and passed. It was half blind: with a step planted, it found only 12 and 14 of 24. It now reads every half unit.

## What it costs

`ranges_cost.gd`, the mean of planets 3, 4 and 7, the best of 3 rounds, on the development machine with eight or nine other jobs running. The figures are upper bounds; the differences between rows are the result.

| Ground | One planet, as a match loads it | One reading, anywhere | One reading, on a range | One reading, round a ring | A ring's slice |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Today's, no plates | 4.1 s | 53 µs | 50 µs | 18 µs | 206 ms |
| Plates, their own ranges | 6.4 s | 121 µs | 140 µs | 44 µs | 375 ms |
| Plates, jagged (option 3) | 6.8 s (+7%) | 133 µs (+10%) | 161 µs (+16%) | 57 µs (+29%) | 431 ms (+15%) |
| Plates, ribbed (option 4) | 7.1 s (+12%) | 133 µs (+10%) | 162 µs (+16%) | 57 µs (+27%) | 434 ms (+16%) |

- **The shapes are cheap beside the plates.** Turning the plates on adds 2.3 seconds to a planet, once, when it is made. A shape adds 0.4 (jagged) to 0.7 (ribbed) on top.
- **The switch costs nothing while it is on `own`.** The plates' own ground, read with and without the patch in turn, three runs each: 111.9 to 116.1 µs with it, 114.7 to 118.2 without, which is inside the noise.
- One planet is the set-up, the rivers, the places and the bake of its field, with nothing kept from the disk. It is made once; a match reads the baked field.

## Every line outside Research's paths

World's files, 15 with the engine's three `.uid` files:

| File | Change |
| :--- | :--- |
| `sim/world/ranges.gd` | New: `WorldRanges`, the two shapes |
| `data/biomes/ranges.json` | New: the switch and the numbers |
| `sim/world/plateb.gd` | 28 new lines and 10 changed: two fields on `State`, the hash's tail, the loader's errors, and `ground()`'s hooks |
| `sim/world/planet.gd` | 1 line: where mountains begin follows the shape (4,200 becomes 3,200) |
| `sim/world/climate.gd` | 1 line: where highland begins (3,000 becomes 2,300) |
| `sim/world/tools/b_check.gd` | 1 line: World's check of the plates always reads their own ranges, whatever the switch says |
| `sim/world/tools/ranges_check.gd` | New: the check |
| `sim/world/tools/ranges_cost.gd` | New: the timings above, no verdict |
| `sim/world/tools/ranges_vectors.mjs`, `ranges_vectors.json` | New: the JavaScript's places and heights, and the script that writes them and the numbers |
| `tools/world-checks.json` | 3 lines: the check, its time, the cost script's reason |
| `tools/world-statics.json` | 1 entry: the new file's six statics |

Tools' files:

| File | Change |
| :--- | :--- |
| `tools/schemas/biomes-ranges.schema.json` | New |
| `tools/schemas/map.json` | 1 entry |
| `tools/fixtures/cases.json` | 5 cases |
| `tools/world-statics.mjs` | 1 name, `ranges`, in the list of files a planet build runs |

## For World

- **The numbers have one home.** `node sim/world/tools/ranges_vectors.mjs data` writes them into `ranges.json` from `research/planet-gen/gen/game.mjs` and keeps the switch as it is. It stops, and writes nothing, if Research adds a number the engine doesn't read. The only renamed one is `pass`, a word of GDScript's: it is `saddle` here.
- **The gullies' noise has a memo of its own** (`State.rib`). Every peak has its own noise, and through the shared memo hundreds of peaks would fill its 4,096 slots, which are all dropped when it is full. It is on the planet, so a build on a worker writes no static.
- **`bones`:** its patch applies after this one, but one line has to follow the shape. `S.rangeS = clampf((apr + crest) / Pm.rangeH, ...)` must divide by `Q.rangeH` when a shape is on, or strong ranges read as stronger than they are.
- **Other parks:** every pending patch in `docs/` that applies today still applies after both of these, World's `bones`, `ice-caps`, `major-rivers`, `trench-by-force`, `line-turn` and `wall-span` among them. Each was tried on its own, not all together.
- **Other planet sizes:** peaks stand a fixed angle apart, so on a bigger planet they are wider and no taller. Only the medium planet has been looked at.
- **Option 1** is `own`. **Option 2** (rounded) is not here. It cuts the whole mountain with the plates' own softer noise and puts the height limit on after the cut, so it needs a third branch in `lifted` and its own set of numbers.

## Before it lands

- The world job, on World's say.
- **Snow. Options 3 and 4 have no snow until the snow line follows the planet.** The game draws snow above a fixed 6,720 units (`SNOW_FROM` in `render/core/look.gd`), and neither shape reaches it. On planets 1 to 24, 21 have peaks above that line with the plates' own ranges and none with either shape (tallest: 8,180 own, 6,523 jagged, 6,667 ribbed). The pictures Orb is choosing from use the same line, so they show this already. The Executive Producer's ruling (22 December): the fixed number is the fault, whichever mountains are picked. Snow should start at a share of each planet's own tallest peaks, moved by its climate. Rendering owns the drawing and World the climate figure; both are briefed once Orb has picked.
- Once the pick is made: the word in `ranges.json`, and the plates' own switch, which waits on the water fix and the climate numbers.
