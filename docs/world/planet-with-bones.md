# The planet with bones

World and Environment, 21 December 2026. The shared contract for [the planet-and-ground plan](../ep/proposals/planet-and-ground.md). **Section 1 (the names) is the contract; sections 2 to 5 are the first full draft.** Nothing here is built.

## 1. The bones

**One pure, seeded function of a planet point that says what lies there.** The generator already knows height, biome, temperature, moisture, plate edges and drainage at any point. It has no rock, no layers, no depths. The bones add those, derived from what it knows. Craters, trenches, heaps, cracks, sound and the picture all read the same answer.

### 1.1 Names

`sim/world/bones.gd` (`class_name WorldBones`), numbers in `data/biomes/bones.json` (`biomes.bones/1`, `"enabled": false`).

| Call | Answers |
| :--- | :--- |
| `WorldBones.read(P, qx, qy, qz, out: Column)` | the column at a planet point, as generated (no damage) |
| `WorldBones.matAt(col, y)` | the material at elevation `y` under that point |
| `WorldBones.bedAt(col, y, out: Bed)` | the bed there: material, top, bottom, hard or soft, rust or not, tone |
| `WorldBones.beds(col, yHigh, yLow, out)` | every bed between two elevations, top down: what a crater breaks into ledges |
| `WorldBones.over(S, qx, qy, qz, out: Over)` | built ground laid on top: street, square, foundation. A planet point, as damage records are: the line turns |
| `WorldBones.letGo(col, slope)` | does a slope of this rise over run let go: `0` no, `1` the loose layer, `2` rock too |

- **The point** is a unit vector (`y` north), the planet's own, not a strip `x`. So a crater reads the same bones after the course turns. From the strip: `SimField.pointAt`.
- **Heights** are elevations in game units, sea level 0, as the ground is today. A fighter is 75 units tall.
- **One answer everywhere (the rule):** columns are worked out at the nodes of the ground's 128-unit lattice, and a column at any point is made from the four nodes round it. Depths, `warp`, `wet` and `repose` are **blended** between them, so nothing steps at a cell's edge; materials and the bed sequence come from the **nearest** node. `matAt`, `bedAt`, the sim, the picture and sound all read that column.
- **Broken rock is finer than the nodes, and the match reads it** (EP's ruling on Research's measure: plain ledges would be wrong by a whole bed over a third of the hole). The block rule is worked out **once, from the blow's record, when it lands,** into one small grid. The match reads that grid and the picture reads the same one. The grid is made from the record and the bones, so it is not sim state.
- **A cached column belongs to its node,** never to whoever asked. It is worked out at full detail, under the generation and dials the planet was made with; a read under other dials answers false.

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
| `jointDir` | radians from north, 0 to π | which way the rock's main cracks run: one for each plate and rock, from the seed, so craters side by side break along the same lines |
| `iceUnder` | units | the depth of water under floating ice; 0 where nothing floats, so a hole knows whether it opens to water |

**Later, if wanted** (Research): `flowDir`, which way lava ran, one per volcanic province; `sheet`, 0 to 150, the thickness of the outer shells of massive rock. **Not there yet:** ice on a lake.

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
| `breaks` | how it comes apart: cracks, pieces and sound |
| `repose` | slopes |
| `sound`, `pitch` | Audio's family and pitch, as `docs/audio/pending/ground-breaks/recipes.json` gives them |
| `colour` | points to Art's row (`art/concepts/broken-ground/materials.json`, by id); nothing in the sim reads it |

| `breaks` | What it does | Materials |
| :--- | :--- | :--- |
| `slabs` | lifts in flat pieces that tilt | paving, concrete |
| `blocks` | parts along beds and joints into chunks | sandstone, limestone, granite, basalt |
| `plates` | cracks into wide thin sheets | frozen ground, crust |
| `shards` | splits into thin sharp pieces | ice, shale, schist |
| `slump` | runs and settles | fill, rubble, soil, sand, gravel, tuff |
| `ooze` | flows and closes | water, mud |
| `tear` | holds together and rips | turf, litter |
| `powder` | bursts to dust | air, ash, snow |

### 1.4 Layers that line up, and break into ledges

A bed is chosen by **elevation plus warp**: `c = y + warp`. `warp` is a gentle noise of the planet point, plus folds where a range is strong (600 units up and down, about 5,000 apart, tilting a bed up to about 37 degrees). So two craters in one province show the same beds, level away from the mountains and tilted in them. Nothing about beds is stored.

- **Each province has a sequence of uneven beds**: one thick and a couple of thin, about 60 units on average (one number, `beds.thickness`, while Research tries 38), at least 600 units before it repeats, which is deeper than any crater short of the largest.
- **Each bed is hard or soft.** A crater breaks rock along its beds: the hard ones stand as ledges at their own elevations, the same in every crater. `beds()` gives their heights. About four in five are hard, two soft beds never meet (the sequence's end meeting its start included), and neighbours never share a `tone` (−1 shade, 0 base, 1 lit), so each bed reads apart.
- **No ledge or steep edge ships until a skid reads its slope over two body heights** (`docs/world/pending/wall-span/`): today anything over 45° across one step stops it dead.
- **A crater wall in layered rock** (Research's numbers, for the craters park): ledges 1.2 to 2.2 beds wide, narrowest for a slam and widest for a full hit, with the wall as a whole at 35 to 37 degrees. Beds stay 60.
- **One rare, strongly coloured bed** (a rust seam, thin) sits once in each sequence, so a player who sees it can find it again in the next hole at the same height. Two holes near each other both show it when both cut down to it. A hole that stops short of it does not, and no hole is promised one.

**Where each rock comes from** (provinces, from plates and height, **never from climate**, so bedrock is the same on a cold and a warm planet):

| Place | Rock |
| :--- | :--- |
| a range's core, by the range's own strength | granite |
| a range's flanks | schist |
| rifts, volcanic ground, ocean floor | basalt, with tuff |
| along the old shoreline, also where a range has since lifted it | limestone |
| other high ground | granite |
| other low ground | sandstone or shale, by a broad noise |

**Ordinary ground** (Game Design): skin and loose layer together about 150 units, beds about 60. So a tier 1 hit opens the soil, tier 3 reaches rock and tier 4 cuts about one body height into it. It varies by place: a ridge shows rock at once, deep desert sand hides it.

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

### 1.7 Slopes, rims and what a blow leaves

`letGo` compares the slope **as it now is** (measured from the ground after damage, over 128 units) with `repose`, already lowered for wet ground and raised for frozen.

- **It is never swept in one tick:** a set number of columns a tick, from a queue kept in the sim's state. The biggest crater is about 13,000 columns, 0.2 s of work.

- **A slide is one record holding both what it cut and what it laid:** its top comes down to its foot, never more than was cut. Pieces and an event go with it.
- **A fresh crater keeps its raised rim**, taller for a harder hit. Inside an older bowl nothing is raised (the cut-only rule).

### 1.8 Cost, cache, determinism

- **The sim never walks a crater's footprint.** For a blow it reads the centre and a ring of fixed points: angles and radius set by the blow's own point and size, so every PC reads the same ones. About 30 columns in one tick at any crater size. Slopes that need more are spread over ticks by a fixed rule.
- **Cache:** about 4,000 node columns for the sim, packed, under 1 MB, held with the planet object, keyed by the planet's data hash and the bones'. A worker thread has its own. The field, climate and noise reads underneath use shared scratch today: fine on one thread, and a worker needs its own before it reads bones. **Never in sim state:** a record keeps its point and depth, and everyone recomputes.
- **The picture does not share it.** It keeps what it needs with its tiles and reads bones only for dug or broken ground.
- **No planet-wide bake.**
- **The same on every PC:** float64, `SimDetMath` trig, the planet's integer lattice noise and keyed draws; no `Vector3`. The bones data joins the replay and match hash only when switched on.
- **Cost:** to be replaced by the measured figure from park 1's check.

### 1.9 Level ground for lava fields and towns

Research's craters read on a lava field or a street only where the ground is flat enough: slopes of 0.4 and 0.12.

| | What the generator does today | To meet it |
| :--- | :--- | :--- |
| Towns | each street block's lots are one tilted flat, leaning at most 0.12 along and across (`field.json` `lots`), with ramps up to 180 units between blocks. **Under buildings, met.** Open ground between streets is as the land is | nothing under buildings; streets and squares when built ground is laid (park 4) |
| Lava fields | **nothing.** "Volcanic" is a climate name given to high ground (500 up, or plates b's volcanic score); the height is not touched, so a lava field lies on whatever slope the mountain has | a generator change: ease volcanic ground toward 0.4. It moves every planet's hash, so it waits for the next generator window |

Neither slope has been measured on generated planets.

### 1.10 Does the order of blows matter

Research asked World to check its reading (`research/planet-ground/ORDER.md`). In the copy's settings:

- **Adding up is mostly free of order:** bowls sum, trenches take the deepest, heaps take the tallest, and the level floor reads the generator's height, not other blows.
- **Two rules in the read do depend on order, by design** (Orb: old craters are the new base). With `cutOnly` on, a newer crater's rim is not laid inside an older bowl; with `heapRecords` on, a later bowl removes a heap. The trench park adds one more: a newer crater takes the grooves under it.
- **At landing, the size is read from the ground:** the shaft limit and the settling of steep walls can shrink, widen or refuse a crater (`crater.gd`, `WorldGlobe.relief` and `settle`). **Repeat blows are off** (`globe.repeats` 0, `repeatCraters` 0), so that part of Research's reading is not live.
- **It parts no two PCs:** every PC holds the same records in the same order.

**Nothing more needs storing.** The record already keeps the finished radius, depth, rim and water level, so whatever order did is frozen into it. Only rebuilding the ground from blows in any order would need the raw blow (energy, vertical share, material) with every limit moved to the total, and a different rim rule. Don't, unless something needs it.

**For the 6 body height limit:** put it on the total (`craters.json` `globe.floor`, −2080 today, would be −450), so blows cannot add past it. A level floor's cut on a slope sits outside that floor, so it needs its own cap (section 2.4, last row).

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

### 2.4 Today's faults in broken ground

Read from the code on 21 December; nothing run. All four of QA's claims checked here hold.

| Fault | Cause | Smallest fix | Who, and size |
| :--- | :--- | :--- | :--- |
| Water stays put when the line turns (CR-5) | digs still write `S.water` on a planet (`water.gd:311-356`, `lakes.gd:248-259`) | on a planet, write none; readers use `depthOf`; a `water.json` switch | World, 25k |
| Trees are felled by strip place (CR-17, SV-17) | a tree is only `x` and `h` (`state.gd:779-784`) | a World helper gives each tree its planet point from the opening line; all readers use it | World, plus Rendering (`planet_view.gd:3628-3631` takes World's depth) and Encounter (`launch.gd:586-591`), 55k |
| A slide's lip and end lump stay on the line (TR-10) | `berm` writes the strip (`crater.gd:765-782`) | the trench park's heap record; with that off, skip the berm on a planet | World, 10k |
| Deepening looks for a crater at its old strip place (SV-10) | `crater.gd:509-513` | find it with `WorldStore.recentImpact` | World, 8k (camera and VFX read the old place too) |
| Any hole below sea level is sea (A-WORLD-04) | `sim/core/field.gd:601-627` | the parked flood patch still applies; **Simulation's part must be recut** at `field.gd:617-627`, `terrain.gd:498-503` needs its own fix, and Rendering must not draw sheet over dry holes. Not safe alone | World, Simulation, Rendering, 120k |
| Water does not slow a thrown body | `fill.gd:301-305` reads only `S.water` | read `WorldWater.depthOf` there and in the wave (`fill.gd:488`) | World, 20k (Encounter's `director/water.gd:51` changes behaviour) |
| The level floor cuts walls into hills and coasts | the cut to the centre's height has no limit (`store.gd:637-643`) | cap each crater's cut at k times its depth (`globe.flattenCut`, 0 = today); needs the look gate | World, 20k |

**To hand to Simulation:** the recut flood line in `sim/core/field.gd`, and the trees' helper if their reads in `sim/core/cover.gd` move with it.

## 3. Detail near a fight

What the sim reads: a lattice of 128 units, read at 32 where a cell's corners step by more than 75 units or meet the shore (`field.json` `refine`); planners read the 512 bake. A fighter is 75 units tall. The generator's finest term is a wave of about 375 units a few tens of units high, so 128 loses little on open ground. **How much peaks and shores are rounded has not been measured.**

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

### 4.1 The planet screen's two questions (UI, `docs/ui/make-a-planet.md`)

**(a) A true coarse globe early? Yes.** Land, sea, height and biome are pure functions of a point, so a coarse lattice of the planet (about 64 points to a cube face's edge, 25,000 in all) gives exactly the finished planet's ground at those points. What can differ is only what falls between them: an island or a strait narrower than about 600 units. So draw the screen's globe **always** from that lattice, during the build and after; the full build then only adds cities and counts, and nothing that was shown changes.

**(b) Several seconds a roll on the main thread, and does a coarse globe need the worker? Right for the whole planet; the coarse globe needs less.** Estimates, none timed: the whole planet is 1.1 to 1.7 s of native work, so 4 to 6 s at 5 ms a frame. A coarse globe with biomes needs the climate grid (about 0.4 s) and the samples (about 1 s at 64 to a face, 0.3 s at 32), so 2 to 4 s stepped on the main thread and about 1.5 s on the worker. Land and sea alone, with no biome colours, is under a second stepped. For "true coasts within a second": on the worker (step 2b), or stepped at 32 to a face. The first park should time it.

## 5. Parks

Each is off by its own switch, lands alone, and passes the look gate if it changes what is seen. Size is this session's tokens, a rough guess.

| # | Park | Switch | Check | Tokens |
| --: | :--- | :--- | :--- | --: |
| 0 | fix A (the field's dial key), alone and first | none | two dial settings on one seed in one process | 40k |
| T | **the skid's trench by force** (`docs/world/trench.md`): width and depth by the landing, a groove cuts from an old crater's floor, a heap where it stops, feet only scuff. After Orb's copy | `trench.enabled` | `trench_check`; QA's TR-8 | 120k |
| 1 | `bones.gd`, `bones.json`, schema: the column, beds, materials (`colour` left empty for Art). Nothing reads it | `bones.enabled` | `bones_check`: same columns in any read order, cold, warm and on a worker; beds line up; climate changes only what lies above rock; cost per column measured | 200k |
| F | today's faults (section 2.4) | each its own | a turn row, a water row, a floor row | 250k |
| 2 | craters read the bones: look class from the skin, material in the record (`O_MAT`), the material on the crater event (Audio), ledges from `beds()`. Game Design's numbers as data, each off (`brokenGives` 0.25, `placeFloor` 2, radius share by tier, refill 0). Later numbers, also off: rock's radius x0.7 and depth x1.3, walls stepped 0.8 body heights at most, ordinary holes to 4.5 and none past 6, burial depth raised to match | `bones.enabled` | `craters_check` rows by material; hashes with it off unchanged | 150k |
| 3 | the picture's read: beds for a wall, in the form Rendering asks (a small table per province and the warp on the tile) | Rendering's row | a probe: two walls, one bed at one height | 80k |
| 4 | built ground: `over()` for streets, squares, foundations | `bones.enabled` | a crater on a street digs paving, fill, soil; a barred landmark does not crack or move | 120k |
| 4b | **a town the fight starts beside**, a street running through the line, so co-op and duels both open with houses to go through (spots from Game Design's page, to come) | its own, off | at each start: houses across the line within 2,000 units for both fighters and for two seats; none inside one; no barred landmark on the line | 200k |
| 6 | water: a hole below the water table fills; a trench across a river | `bones.water` | low-bank and dry-bank rows; no barred landmark flooded; bystanders get clear | 150k |
| 5 | slopes let go: cut at the top, lay it at the foot as a record, a slope-lets-go event (needs Simulation's line). After it, the tilted crater floor on slopes (Game Design: yes) | `bones.slides` | past repose lets go; no more laid than cut; a barred landmark is untouched; bystanders get clear | 200k |
| 7 | detail: the measurement, then `refine` numbers | data | the measure tool before and after | 80k |
| 8 | plates b on: fix B, re-measure thresholds | `land.json` `b` | `b_check`, `rivers_check`, lake rows | 150k |
| 9 | rivers on: fixes C to F | `rivers.json` | a gen 3 river check (depth, towns, buildings) | 250k |
| 10 | settings, in section 4's order | each its own | `dials_check` per setting | 60k to 200k each |

**Needs from others:** Simulation (the contract for `O_MAT` and a slide event, hash and rollback size); Rendering (walls from beds, shader roughness); Game Design (crater numbers by material; dial numbers with plates b); Art and Audio (the `colour` and `sound` keys); UI (a menu for settings).

**Across every park (Legal, `docs/legal/planet-and-ground.md`):** nothing from outside without a licence row first; no real elevation data or copied coastlines; generated names for mountains, rivers and seas are screened like the towns.
