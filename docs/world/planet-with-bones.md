# The planet with bones

World and Environment, 21 December 2026. The shared contract for [the planet-and-ground plan](../ep/proposals/planet-and-ground.md). **Section 1 (the names) is the contract; sections 2 to 5 are the first full draft.** Nothing here is built.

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
- **A lighter version:** the sim reads bones only when damage is written (a crater, a trench, a heap), never every tick. The picture can take one column a tile and skip the per-vertex beds at distance.
- **The same on every PC:** float64, `SimDetMath` trig, the planet's integer lattice noise and keyed draws; no `Vector3`, no shared scratch. The bones data joins the replay and match hash only when switched on.

## 2. Where it collides today

Read in the code, not run. **Nothing records what the ground is made of on any damage mark:** the material slot in a crater record (`store.gd:28`, `O_MAT`) is always 0 (`crater.gd:321` passes none), and every reader derives material again from the biome.

### 2.1 What breaks when the new terrain is switched on

| # | Trigger | What goes wrong | Where | Fix |
| --: | :--- | :--- | :--- | :--- |
| A | a climate or water dial | the field is memoised by seed and size only, the planet by the dials too: a second match on the same seed with another dial keeps the old ground, under new towns | `field.gd` `_fkey` (188) against `planet.gd:482` | add `WorldDials.keyInt()` to the field's key. A real bug, latent while no menu sets a dial |
| B | the water dial with plates b | the dial does nothing to the ground (plates b returns before `seaShift` is read) | `dials.gd:132`; `planet.gd:660-665`; `plateb.gd` | move `landShare` by the dial (Game Design's numbers) |
| C | rivers, gen 3 | the planned rivers (kept off towns and refused biomes) only reach the old strip; the field reads every drainage segment near the fight with none of those rules: rivers through towns, trees cleared in the wrong place, first-ring buildings with their feet in the bed | `waterrec.gd:376-406`, `363-369`; `planet_world.gd:654-679` | build the field's records from the strip's kept crossings |
| D | rivers, gen 3 | banks are sampled 96 units from the axis, channels are up to 768 wide: cliffs uphill, deep water downhill; segments run straight between climate cells 800 units apart | `waterrec.gd` `_level`, `riverBed` | sample at the bank; clamp the depth |
| E | rivers | the far map draws rivers planet-wide; the sim has them only near the opening ring | `farmap.gd:68-96`; `waterrec.gd:20` | records planet-wide, or the map stops at what exists |
| F | rivers, or a lake today | a crater near one refills water into fixed strip columns, though the line can swing: phantom water (from reading; needs one probe) | `water.gd:319-320`, `lakes.gd:247-259` | skip on a field world |
| G | the dials | the far land map is memoised by seed only | `render/core/far_land.gd:54-62` (Rendering's) | key by the dials too |

### 2.2 What the bones must get right

- **Three answers to "what biome is here":** the raw point function, the nearest field node, and the strip's columns, which blend borders per ring (`sites.gd:199`, `planet.gd:1361`). The bones read the point, and the picture and the damage must take material from the bones, never from a column.
- `WorldBiomes.fineNameAt` gives the coarse biome on a field world until the line has turned (`biomes.gd:25-37`), so fire and water tables read it today.
- The rule that asserts "plates b ships off" and "rivers ship off" (`b_check`, `rivers_check`) goes red by design when either is flipped.

### 2.3 Switched on one at a time

| Order | Switch | Before it |
| --: | :--- | :--- |
| 1 | none: fix A | |
| 2 | `bones.json` | section 5, parks 1 to 3. Needs none of the rest: **Orb's picture (two craters whose layers line up) comes from the bones alone** |
| 3 | `land.json` `b` (ranges, arcs, rifts, coasts) | fix B; re-measure lakes, peaks and river thresholds on the new landforms; golden window; look gate |
| 4 | `rivers.json` | fixes C to F; a gen 3 river check |
| 5 | `dials.json`, with a menu | fix G; a UI path (`render/core/main.gd` passes no dial today) |

## 3. Detail near a fight

What the sim reads: a lattice of 128 units, read at 32 where a cell's corners step by more than 75 units or meet the shore (`field.json` `refine`); planners read the 512 bake. A fighter is 75 units tall. The generator's finest term has a 1,500-unit wave, so 128 loses little on open ground. **How much peaks and shores are rounded has not been measured.**

| Option | What it does | Cost | |
| :--- | :--- | :--- | :--- |
| 1. measure first | a tool: the 128 and 512 reads against the point function, by biome, at summits and shores | one park, no game change | **pick, first** |
| 2. lower `refine.step` or widen `shoreBand` | more cells read at 32 where it matters | data only; a refined cell is 16 more reads of about 50 µs; golden moves | **pick, if 1 shows it** |
| 3. refine by curvature too | catches a round summit whose corners are level | a wider stencil, more reads | only if 2 misses summits |
| 4. material roughness in the shader | ripples, pebbles and rock grain under the feet, no change of shape | Rendering's; a few noise reads a pixel | **pick: the close-up quality** |
| 5. a finer lattice round the fight | 64 or 32 units within a radius | about 1.4 to 5.5 s of reads for a 6,000-unit disc, and the fight crosses that in seconds | no |

The rule that must hold: a cell's height depends on the cell, never on where the camera or the fight is.

## 4. The toy's settings

The toy has 25 settings and a landmark switch (`prototype/planet-toy/index.html:131-187`). The game has three dials (cities, climate, water), in the data and off on main.

| Order | Settings | What each needs | Under a point? |
| --: | :--- | :--- | :--- |
| 1 | Temperature; Land and sea; Cities (with towns) | the three dials, fixes A and B, a menu | temperature changes the layers above the rock; land changes where it is |
| 2 | Size | on already for Small to Big | yes |
| 3 | Rain; Polar ice; Volcanoes (patches) | a data number and a small override hook | wetness, soil, mud, ice, basalt and tuff |
| 4 | Mountains or plains; Height; Where mountains (plates) | hooks on the range terms; plates b on | rock provinces |
| 5 | Rivers; Lakes | switched and tuned, after section 2 | water, mud, gravel |
| 6 | Sprawl; Where built (coasts, plains) | overrides, when the planet is made | paving and fill |
| 7 | Worn | craters dug before the match; **with the bones these show the layers from the first second** | dug ground |
| 8 | Continents; Shape; Climate pattern; Ice caps (which pole); Forest | new generator code each | yes |
| last | Megacities; Roads; Variety; Landmarks; Great landmark | new content; nothing to do with what the ground is | mostly no |

Each new per-match setting needs a setup key and a wider dial key (`dials.gd:103-114` holds three), so replays and the other PC build the same planet.

## 5. Parks

Each is off by its own switch, lands alone, and passes the look gate if it changes what is seen. Size is this session's tokens, a rough guess.

| # | Park | Switch | Check | Tokens |
| --: | :--- | :--- | :--- | --: |
| 0 | fix A (the field's dial key) | none | two dial settings on one seed in one process | 40k |
| 1 | `bones.gd`, `bones.json`, schema: the column, beds, materials. Nothing reads it | `bones.enabled` | `bones_check`: same answer twice and on a worker; beds line up between near points; bedrock unchanged by climate; cost per read measured | 200k |
| 2 | craters read the bones: look class from the skin, material in the record (`O_MAT`), the material on the crater event | `bones.enabled` | `craters_check` rows by material; hashes with it off unchanged | 150k |
| 3 | the picture's read: beds for a wall, in the form Rendering asks (a small table per province and the warp on the tile) | Rendering's row | a probe: two walls, one bed at one height | 80k |
| 4 | built ground: `over()` for streets, squares, foundations | `bones.enabled` | a crater on a street digs paving, fill, soil | 120k |
| 5 | slopes let go: cut and throw pieces, a slide event (needs Simulation's line) | `bones.slides` | a slope past repose lets go; none raises ground | 200k |
| 6 | water: a hole below the water table fills; a trench across a river | `bones.water` | low-bank and dry-bank rows | 150k |
| 7 | detail: the measurement, then `refine` numbers | data | the measure tool before and after | 80k |
| 8 | plates b on: fix B, re-measure thresholds | `land.json` `b` | `b_check`, `rivers_check`, lake rows | 150k |
| 9 | rivers on: fixes C to F | `rivers.json` | a gen 3 river check (depth, towns, buildings) | 250k |
| 10 | settings, in section 4's order | each its own | `dials_check` per setting | 60k to 200k each |

**Needs from others:** Simulation (the contract for `O_MAT` and a slide event, hash and rollback size); Rendering (walls from beds, shader roughness); Game Design (crater numbers by material; dial numbers with plates b); Art and Audio (the `colour` and `sound` keys); UI (a menu for settings).
