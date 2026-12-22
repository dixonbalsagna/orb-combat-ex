# The planet with bones

World and Environment, 21 December 2026. The shared contract for [the planet-and-ground plan](../ep/proposals/planet-and-ground.md). **First cut: section 1 (the names) is ready to build against; sections 2 to 5 follow.** Nothing here is built.

## 1. The bones

**One pure, seeded function of a planet point that says what lies there.** The generator already knows height, biome, temperature, moisture, plate edges and drainage at any point. It has no rock, no layers, no depths. The bones add those, derived from what it knows. Craters, trenches, heaps, cracks, sound and the picture all read the same answer.

### 1.1 Names

`sim/world/bones.gd` (`class_name WorldBones`), numbers in `data/biomes/bones.json` (`biomes.bones/1`, `"enabled": false`).

| Call | Answers |
| :--- | :--- |
| `WorldBones.read(P, qx, qy, qz, out: Column, nm = null)` | the column at a planet point, as generated (no damage) |
| `WorldBones.matAt(col, y)` | the material at elevation `y` under that point |
| `WorldBones.bedAt(P, qx, qy, qz, y)` | the bed there: `{bed, mat, top, bottom}`; what a crater wall shows |
| `WorldBones.over(S, x, z, out: Over)` | built ground laid on top: street, square, foundation |
| `WorldBones.letGo(col, slope)` | does a slope of this rise over run let go: `0` no, `1` the loose layer, `2` rock too |

- **The point** is a unit vector (`y` north), the planet's own, not a strip `x`. So a crater reads the same bones after the course turns. From the strip: `SimField.pointAt`.
- **Heights** are elevations in game units, sea level 0, as the ground is today. A fighter is 75 units tall.

### 1.2 The column

Top down: snow, ice, skin, loose layer, bedrock in beds.

| Field | Unit, range | What it is |
| :--- | :--- | :--- |
| `surf` | units | the ground as generated |
| `snow` | units, 0 to 150 | snow lying on top |
| `ice` | units, 0 to 3,000 | glacier or floe ice |
| `skin`, `skinDepth` | material; 0 to 40 | the top thing: turf, litter, mud, crust, bare rock... |
| `loose`, `looseDepth` | material; 0 to 600 | soil, sand, gravel, mud or ash |
| `rock` | material | the bedrock's main kind |
| `rockTop` | units | elevation where bedrock starts |
| `seq` | 0 to 7 | which bed sequence this province has |
| `bed` | units, 0 (massive) or 40 to 400 | mean bed thickness |
| `warp` | units, ±600 | how far the beds are lifted or folded here |
| `wet` | 0 to 1 | how wet the loose layer is |
| `tableY` | units | the water table; a hole below it fills |
| `frost` | units, 0 to 300 | how deep the ground is frozen |
| `temp`, `moist` | 0 to 1 | the climate it was derived from |
| `repose`, `reposeRock` | rise over run, 0.3 to 2.5; 1.5 to 8 | the steepest slope that holds |

### 1.3 Materials

One list, `bones.json` `materials`, with these ids in this order:

| id | material | id | material | id | material |
| --: | :--- | --: | :--- | --: | :--- |
| 0 | air | 8 | soil | 16 | crust (lava) |
| 1 | water | 9 | sand | 17 | sandstone |
| 2 | paving | 10 | gravel | 18 | limestone |
| 3 | fill (road base) | 11 | mud | 19 | shale |
| 4 | concrete | 12 | ash | 20 | granite |
| 5 | rubble | 13 | snow | 21 | basalt |
| 6 | turf | 14 | ice | 22 | schist |
| 7 | litter | 15 | frozen ground | 23 | tuff |

Each row carries:

| Key | Who reads it |
| :--- | :--- |
| `look` | one of the 14 look classes there are today (`ground.gd` `LOOKS`), so craters, VFX and Audio work before they learn materials |
| `breaks` | `slabs`, `blocks`, `plates`, `shards`, `slump`, `ooze`, `tear` or `powder`: cracks, pieces and sound |
| `repose` | slopes |
| `colour`, `sound` | keys Art and Audio fill |

### 1.4 Layers that line up

A bed is chosen by **elevation plus warp**: `c = y + warp(point)`. Each sequence is a short repeating list of beds (thickness and material, such as sandstone, sandstone, shale, sandstone, limestone). `warp` is smooth noise of the planet point, so two craters in one province show the same beds at matching heights, with a gentle dip between them. The picture evaluates `bedAt` per vertex of a wall; nothing about beds is stored.

**Where each rock comes from** (provinces, from plates and height, **never from climate**, so bedrock is the same on a cold and a warm planet):

| Place | Rock |
| :--- | :--- |
| range cores on colliding plate edges | granite, schist flanks |
| rifts, volcanic ground, ocean floor | basalt, with tuff |
| high plate interiors | granite |
| low interiors | sandstone, limestone or shale, by a broad province noise |

### 1.5 Climate reaches the bones

`snow`, `ice`, `skin`, `loose`, `frost`, `wet`, `tableY` and `repose` come from the generator's temperature and moisture, which the climate dial already multiplies. So one spot of one seed differs: warm, turf over soil over sandstone, which tears and slumps; cold, snow over frozen ground over the same sandstone, which breaks in plates.

### 1.6 Built ground

`over(S, x, z)` answers from the match's town plan, which is fixed by the setup, not from the generator:

| `kind` | Laid over the generator's ground |
| :--- | :--- |
| `street`, `square` | paving 30 units, fill 90 |
| `foundation` | concrete 150 under a building's footprint |
| `none` | nothing |

A crater on a street digs paving, then fill, then the natural column.

### 1.7 Slopes

`letGo` compares the slope **as it now is** (measured from the ground after damage, over 128 units) with `repose`, already lowered for wet ground and raised for frozen. A slide cuts its top and throws pieces; it lays no new ground (Orb's rule: ground is never lifted).

### 1.8 Cost, cache, determinism

- **Cost (estimate, to be measured in the first park):** 8 to 15 µs a fresh column: one climate read, one nearest-plate read and three noise reads. `bedAt` alone about 2 µs.
- **Cache:** a column per 128-unit lattice cell, held with the planet object (a few thousand, oldest out), keyed by the planet's data hash and the bones'. A worker thread has its own. **Never in sim state:** a damage record keeps its point and depth, and everyone recomputes.
- **The same on every PC:** float64, `SimDetMath` trig, the planet's integer lattice noise and keyed draws; no `Vector3`, no shared scratch. The bones data joins the replay and match hash only when switched on.
