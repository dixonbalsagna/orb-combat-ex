# Where the planet and the damage collide today (stream 8 audit)

QA, 21 December 2026, for the plan in `docs/ep/proposals/planet-and-ground.md`. Main at `ecbab643a`.

**How it was done, and how far to trust it.** From reading the code only: **nothing was run and no picture was taken.** Four readers each took a set of damage types against every kind of ground; a second reader then tried to disprove every "wrong". None fell outright; 17 were made smaller, one of them had what the player sees wrong (SV-3), and the corrections are printed under each finding. A few faults the second readers found themselves are marked as such. What a player sees is therefore worked out, not seen. Judged as Orb's copy plays it (`tools/trial-switches.json`); rows that only matter once a switch goes on are marked `[off today]`. How often each happens in play was not measured.

**Verdicts:** `W` wrong, `N` never considered, `U` can't tell by reading. **Severity:** 1 breaks the game or splits two PCs; 2 a player plainly sees or feels it in ordinary play; 3 noticeable if you look, or unusual; 4 cosmetic or edge. No severity 1 was found.

## The pattern behind most of it

Damage is now kept as **records on the planet**, and the planet's own ground is a **height field**, but a lot of the game still reads the **old flat strip** or the **old biome answer**: water, trees, slide lips, the water-filling rules and building footings read strip columns; "is this a town?" is asked of a biome list that has no towns; and the picture keeps small tables (16 bowls, 12 beam burns, 8 crack pieces) over a store that holds 16,384 records.

## The ten worst, in order

| # | What a player gets | Check that would catch it for good | Owner of the fix |
| ---: | :--- | :--- | :--- |
| 1 | **Only the 16 nearest craters are holes.** With more than 16 near the view, the rest have no bowl, and craters come and go as the camera moves, while the game still has them all (CR-4, SV-1) | Dig 30 craters in one view; at each centre, drawn height equals the sim's ground, from two camera places | Rendering |
| 2 | **The sea and lakes are air to a thrown body.** It crosses the water at full speed, hits the bed, digs there, and only then rises; no splash wave (CR-3) | Headless: launch into water 500 deep; speed falls after entry, the flight ends at the surface, a slam makes a wave | World |
| 3 | **Any hole below sea level is sea water at once, anywhere, and it is not drawn.** A fighter can stand on an invisible sheet in a dry-looking crater (CR-1, CR-2; already logged as A-WORLD-04, fix parked) | Dig on inland ground far from water: it reads dry. Dig by a coast: the water is drawn and feet rest on it | World, Rendering |
| 4 | **Standing buildings ignore the crater under them.** One hangs in the air over a bowl at its edge; a bowl under its centre drops it whole; a rim lifts it and stretches its walls (HB-1, HB-2) | Dig at a building's centre, edge and one rim-width off; compare its base with the ground at its corners, and picture each | Rendering (plinth), World (the rule) |
| 5 | **What is still kept on the strip does not turn with the planet.** After a turn: the trees you hit are not the trees you see; the game still has water, which is not drawn, on ground that now looks dry, so bodies drag and splash there; a slide's lip is left behind (CR-5, SV-3, SV-17, CR-17, SV-9, TR-10, SV-10) | One turn test: fill, fell and slide; turn 45 degrees; every wet column, dead tree and lip is still inside its own damage on the planet, and the drawn tree you strike is the one that falls | World with Simulation |
| 6 | **On the planet the game does not know it is in a town.** No cracks when skidding down a street, brown soil dust in the city, the city and village beam looks never play, and the launch planner's town rules are off (TR-1, TR-2) | At a city spot on the default planet: the beam variant is the city one, a slide writes crack records, the planner reads town. **Fix with the crack tables below, or new faults appear** | World (one town-aware read), then Encounter |
| 7 | **In fought-over ground a beam or a skid leaves nothing.** A groove inside an older crater does not cut, and the burn scar is hidden on anything dug (TR-8, TR-6) | Carve across a crater floor: the line drops by the groove. A picture of a cooled beam trench shows a burn | World (TR-8); Art and Rendering (TR-6: it follows the current art rule) |
| 8 | **Every ground digs the same hole.** Rock, sand, snow, marsh, ice and paving make one bowl; the table for it is written, off, and breaks other things if switched on as it is (CR-9, CR-10) | Equal blows on rock, sand and ice differ in size and depth, then survive a turn | World |
| 9 | **The level crater floor cuts hills into walls.** A big blow low on a slope leaves a near-vertical face, and on a coast it pulls the shore under water (CR-8) | A meteor on a mountainside and on a coast makes no new wall steeper than the settling slope; pictures | World |
| 10 | **Skid trenches are narrower than the ground's mesh.** Likely solid only close up, then dashed or gone, changing with zoom (TR-7, SV-16; how visible needs a picture) | One skid pictured at four camera distances keeps one shape | Rendering (draw grooves per pixel), World (width by energy) |

## Proved by a run

On commit `c9899cdf8`, Orb's state, headless (21 December, late). Each check has a control row that passes today, fails now, and should pass when the fault is fixed. Lines: `docs/qa/runs/c9899cdf8/ground-faults/results.txt`. Checks: `qa/godot/ground_faults.gd` (game rules) and `qa/godot/ground_faults_drawn.gd` (drawn). Not in CI until the fixes land.

| Check | Finding | Today |
| :--- | :--- | :--- |
| `tr8` | TR-8 | A skid or a beam across a 122-deep crater floor cuts 0 (60 and 50 on flat ground) |
| `tr7` | TR-7 | Three blows cut trenches 36 wide each; the sim's own damage width for them is 176, 250, 389 |
| `cr5` | CR-5, SV-9 | After a turn all 217 columns of fight water are on dry land, and a slide's end mound has stayed behind |
| `sv17` | SV-17 | After a turn a blow fells a tree standing 14,881 units away |
| `cr3` | CR-3 | In the planet's own sea a thrown body hits the bed at 325 deep; where the sim counts the water it stops at 9 |
| `cr1` | CR-1 | An inland hole with no water within 6,000 units holds 98 of water two ticks after the blow |
| `hb1` | HB-1 | A crater beside a building leaves 35 units of air under its walls |
| `cr4` | CR-4 | 30 craters in view: 13 of the 29 deep enough to judge have no hole |

The other findings are still from reading only.

## Close behind

- **Online only:** after a mistaken guess about the other player is rolled back, one PC can keep a crater that never happened and miss the real one (CR-18, SV-2). Owner Rendering.
- **Very long matches:** past the 400th crater or 200th slide, each new one rebuilds part of the ground picture (SV-6). Not timed, and nobody has shown a match gets there.
- **Charred trees are redrawn at sea level**, so buried on high ground or floating (HB-16, found by the second reader).
- **Water never pours.** The filling rules look only for old strip holes, so wetland and beach craters stay dry (CR-6, TR-3).
- **Small drawn tables:** 12 beam burns and 8 crack pieces (SV-12, SV-4, SV-5); they matter more once the town read is fixed.

## Before anyone switches something on, or fixes one of these

| Switching on or fixing | Brings out |
| :--- | :--- |
| The town-aware read (fixing TR-1) | The crack tables are too small: 8 crack pieces and 64 mark rows (TR-12, SV-4, SV-5) |
| Craters by material | Loose strip ground over stored craters; ice never breaks (CR-10) |
| Rivers | Water ribbon across a crater (CR-11); buildings in the river (HB-10) |
| Flooding | Holes filling from unconnected sea, beam grooves denting it (CR-20) |
| Repeat-blow merging | Old and new bowl drawn together (SV-20) |
| Water filling stored craters (the fix for CR-6, TR-3) | The new water is not drawn: the tile ground never reads the fight's own water (SV-21) |
| Forest fire | More charred trunks at the wrong height (HB-16); tree felling by strip place (CR-17) |

## Not covered

No run and no picture. Also not traced: collapse animation inside, wreck shapes, building interiors, props in full, bergs and floes under damage (HB-14), lake planning, two-ring (2 against 2) handling of strip marks, depth-row damage, and behaviour on the tiny and small planets. The planet-size row is mostly "right" only because nothing in the damage code reads the size.

**Counts:** 79 findings: 60 wrong, 9 never considered, 10 can't tell. The second readers disproved 0 and made 17 smaller. Several readers met the same fault from two sides; the ten above merge them.

## The grids

Rows are kinds of ground (kinds of record in the last grid); columns are kinds of damage or what it must survive. A letter and number points to the finding of that reader's prefix; `R` is right.

### Craters, overlaps, meteor landings, water in holes (CR)

`R` = handled. A number is a CR finding.

| Row | C1 craters by tier | C2 overlapping | C3 landings | C4 water |
| :-- | :-- | :-- | :-- | :-- |
| sea/ocean | R | W4 | W3, W13 | W5 |
| shore/coast, shallows | W8, N9 | W4 | W13, W3 | W2, W5, N6, W8 |
| lakes | N9 | W4 | W3, W13 | W7, W5 |
| rivers [off today] | N9 | W4 | N9 | W11 |
| plains | N9 | W4, N15 | W12, W14 | W1, W2 |
| desert | N9 | W4, N15 | W12, W14 | W1, W2 |
| forest | N9, W17 | W4, N15, W17 | W14, W17 | W1, W2, N6 |
| mountains: slopes | W8, N9 | W4, N15 | W8, W14 | W1 |
| mountains: peaks | N9 (dig itself R) | W4 | N9 | R |
| poles, pack ice | N9, W10 | W4 | W10 | W1, W2, N6, W10 |
| plates-b [off today] | W8 | W4 | W8 | W1 |
| towns/villages | W16 | W4 | W12, W16 | W1, W2 |
| city | W16 | W4 | W12, W16 | W1, W2 |
| streets | R (bands stop paint; Orb's row) | W4 | W14 | W2 |
| landmarks | W16 | W4 | W16 | W2 |
| wrap seam, cube edges | R | R | R | R |
| five planet sizes | N21 | R | N21 | R |

All cells: W18 (network play only) and U19 (cost) apply wherever a crater is dug.

### Trenches, beam scars, scorch and fire, cracks (TR)

| Row | Trenches and furrows | Beam scars | Scorch and fire | Cracks |
| :--- | :--- | :--- | :--- | :--- |
| Sea / ocean | W4 | W4 W6 W11 | W5 N13 | R (ocean has no crack style) |
| Shore / coast, shallows | W4 W7 | W4 W6 | W5 | W20 |
| Lakes | W3 W7 | W6 | W5 | R |
| Rivers [off today] | W3 | W6 | W5 | R |
| Plains | W7 W8 W10 (wetland: W3) | W6 W8 W11 | N13 | W12 W16 N14 |
| Desert | W7 W8 W10 (beach: W3) | W6 W8 | N13 | W12 N14 |
| Forest | W7 W8 U18 (jungle, taiga: W3) | W6 W8 | N13 | W12 N14 |
| Mountain slopes | W7 W8 W10 | W6 W8 | N13 | W12 N14 |
| Mountain peaks | W7 W15 | W6 W15 | N13 | W12 N14 |
| Poles / pack ice | W3 W7 | W6 | N13 | N14 |
| plates-b [off today] | W7 W8 | W6 W8 | N13 | W12 |
| Towns / villages | W1 W7 W9 | W2 W6 | W2 N13 | W1 W12 |
| City | W1 W7 W9 | W2 W6 | W2 N13 | W1 W12 |
| Streets | W1 W7 | W2 W6 | W2 | W1 W12 |
| Landmarks | U18 | U18 | R | R |
| Wrap seam / cube edges | R | R | R | W20 |
| Five planet sizes | R | R | R | R |

Every row also carries U19 (record store full) and W17 (frame cost) for trenches and scars.

### Heaps, building falls, buildings and props, placement (HB)

R right, W wrong, N never considered, U unsure. The number is the HB finding. R where nothing can be built (sea, peaks, ice) means there is nothing there to go wrong.

| Row | Heaps and rubble | Building falls | Buildings and props on damaged ground | Placement |
|---|---|---|---|---|
| sea / ocean | R | R | R | R |
| shore / coast and shallows | R | R | N3, W1, W2 | R |
| lakes | R | R | N3 | R |
| rivers | R | R | W10 [off today] | W10 [off today] |
| plains | W6, W7 | W5 | W1, W2 | R |
| desert | W6, W7 | W5 | W1, W2 | R |
| forest | W7, W8 | R | W8, W9 | R |
| mountains: slopes | R | U11 | W1, W2, W8 | U11 |
| mountains: peaks | R | R | W8 | R |
| poles and pack ice | R | R | U14 | U12 |
| plates-b ranges and rifts [off today] | R | R | W1, W2 | U15 |
| towns / villages | W5, W6, W7, W13 | W1, W5, W13 | W1, W2, N3 | U11, U12 |
| city | W5, W6, W7, W13 | W1, W5, W13 | W1, W2 | U11, U12 |
| streets | W5, W6 | W5 | R | U12 |
| landmarks | W7 | R | W1, W4 | R |
| wrap seam and cube-face edges | R | R | R | R |
| five planet sizes | R | R | R | U15 |

### What the damage has to survive (SV)

Columns: Turn = line turning; Lap = round the planet and back; Replay; Rollback; Join = late joiner / spectator; Far = planet map and far view; Caps = limits and cost. Numbers are SV finding ids; R = right.

| Damage record | Turn | Lap | Replay | Rollback | Join | Far | Caps |
|---|---|---|---|---|---|---|---|
| Crater (bowl, rim) | W10 | R | W13 | W2 | N18 | W1, N14 | W1, W6, W7, U8 |
| Slide trench | R | R | W13 | R | N18 | U16, W15, N14 | W7, U8 |
| Beam scar (groove) | R | R | W13 | R | N18 | W15, N14 | W7, U8 |
| Scorch (burn, glow) | R | R | R | R | N18 | W12, N14 | W12, W7, U8 |
| Slide crack (paving) | R | R | R | R | N18 | W4, N14 | W4, W7, U8 |
| Crater crack web | R | R | R | W2 | N18 | W5, N14 | W5 |
| Rubble heap | R (main: W19) | R | R | U11 | N18 | W15, N14 | W7, U8 |
| Slide berm (lip) | W9 | R | R | R | N18 | N14 | R |
| Water in a dug hole | W3 | R | R | R | N18 | N14 | R |
| Wreck / damaged building | R | R | R | R | N18 | N14 | R |
| Felled / burnt tree (burning is off today) | W17 | R | R | R | N18 | N14 | R |
| Repeat-blow merged crater [off today] | R | R | W13 | W2 | N18 | W20 | R |

Ground and planet notes:
- Poles, cube-face edges, wrap seam: the store is a 3D grid with straight-line distance, so it has no seam (`sim/world/store.gd:302-338`; pole basis `sim/world/globe.gd:40-58`).
- Water (sea, lake): the record survives; what is missing is the fight's own water following it (SV-3).
- Planet sizes: caps are the same at every size (`store.gd:44`). Nothing was checked by running at tiny or small.
- Non-field worlds (generation 2 and older, not Orb's): a turn there drops all marks outside the carry zone by design (`sim/world/epoch.gd:698-764`).
- plates-b and rivers: nothing in my columns depends on them beyond the ground under a record.

## Every finding

### Craters, overlaps, meteor landings, water in holes

#### CR-1 [W] sev 2: any hole dug below sea level, anywhere inland, is instantly sea water in the sim
Cells: C4 x plains, desert, forest, slopes, poles, towns, city, plates-b.  
Code: the sea on this planet is derived from the ground including the craters: `g = h + low`, wet if below the wet line (`sim/core/field.gd:617-630`; `h` includes the store, `field.gd:524-536`). Only with `water.json flood.enabled` (off) is the crater's share taken out (`field.gd:618-620`). No source or connection is asked for. A column more than 240 below sea level also counts as open sea to `seaAt` (`sim/world/terrain.gd:498-501`).  
Seen as: a big blow on low dry land (desert included) makes a flat sea-level pool on the same tick, with no flow and no source. The strip model's "no flooding inland" rule (`sim/world/water.gd:6-11`) does not hold here.  
Check: gen 3 headless: dig a special crater on inland ground 100 above sea level, far from water; assert `WorldWater.surfaceAt` is dry.  
Owner: World with Simulation.  
Second reader: stands. No guard. `nativeDepth` takes off the crater's share only with flood on (sim/core/field.gd:618-620; data/biomes/water.json:69 false); any negative store delta moves the wet line to 0 (:621-625). `_dig` has no sea-level clamp (sim/world/crater.gd:400-406). Not new: recorded as A-WORLD-04, fix parked (docs/world/destruction-a1.md:8). How often inland ground is low enough for this was not measured.

#### CR-2 [W] sev 2: that water is not drawn, yet fighters can stand on it
Cells: C4 x shore, plains, desert, forest, towns, city, streets, poles, landmarks.  
Code: the ground tiles store heights with every crater bowl taken out (`render/core/tile_field.gd:911-917`), and mark a tile wet only if a node has record water or height below 0 (`tile_field.gd:786-787`, `:948-951`, `:989-990`). The water sheet is instanced only on wet tiles (`render/core/tile_ground.gd:985-989`) and the strip water meshes are hidden (`tile_ground.gd:578-579`). The sheet's own shader would flood the bowl if the tile had one (`render/shaders/water.gdshaderinc` tile vertex, `ground0 = h + tile_bowls`). The sim, meanwhile, treats this water as the ring's own, so the floor is its surface (`sim/world/water.gd:108-112`, `:177-194`).  
Seen as: a dry-looking crater in which a fighter rests on an invisible sheet at sea level, splashes and hides. Where a neighbouring tile has sea, the water stops on a straight tile edge.  
Check: picture: crater below sea level more than one tile from any coast; water must be visible, and the fighter's feet on it.  
Owner: Rendering (and CR-1 decides whether the water should exist).  
Second reader: stands. Tile wet only on record water or baked height < 0, with bowls taken out (render/core/tile_field.gd:789, :915-917); only wet tiles get a water instance (tile_ground.gd:985); strip water hidden (tile_ground.gd:578-579). The level floor cuts only to the centre's height, so it cannot wet an inland tile. `floorAt` stands fighters on it: `undugAt` includes the crater (sim/world/water.gd:177-194), so depth is real.

#### CR-3 [W] sev 2: the deep sea and lakes count as "waded", so a launched body is not slowed, does not sink or surface, and throws no wave
Cells: C3 x sea, shore, lakes.  
Code: `WorldFill.wading` reads only `S.water` (`sim/world/fill.gd:301-305`), and on a gen 3 planet `S.water` holds no natural water (`water.gd:244-245` returns early; `field.gd:595` says so). So `moveAir` skips drag, surfacing and sink (`sim/world/contact.gd:622-647`), the director's `top` returns dry (`sim/director/water.gd:49-52`), and `WorldFill.slam` sees depth 0 and makes no wave (`fill.gd:487-490`). The floor check runs gen 2 only (`sim/world/tools/floor_check.gd:15`). The exception is columns a fight has already written water into (CR-5).  
Seen as: smash someone into the ocean and they cross it like air, hit the sea bed at full speed, dig a crater there, and only then rise.  
Check: gen 3: launch into water 500 deep; assert speed drops after entry and the journey ends at the surface. Same for a wave on a slam. Use `depthOf`, not `S.water`.  
Owner: World.  
Second reader: stands. `wading` reads `S.water` only (sim/world/fill.gd:301-305); `init` leaves it empty on a field world (water.gd:244-245); no other drag in the contact path, which is on (contact.gd:622; data/biomes/contact.json:4; sim/core/fighter.gd:112-114). `slam` reads `S.water` before `touched` (crater.gd:495-497). Skims still work.

#### CR-4 [W] sev 2: only the 16 craters nearest the camera or a fighter are drawn
Cells: C2 x all rows.  
Code: the tiles carry no bowls at all (`tile_field.gd:916-917`); the vertex stage draws at most 16 (`render/core/look.gd:670`, `tile_ground.gd:461-485`, `render/shaders/tile_read.gdshaderinc:102-124`). The sim keeps every one (`sim/world/store.gd:32`, up to 16,384 records).  
Seen as: after a minute of heavy fighting, or in Pile-On, the 17th crater in view is flat ground; craters appear and vanish as the camera moves (breaks "never depends on the camera" and "the planet remembers"). Rims and level floors baked into tiles can remain without their bowl.  
Check: dig 30 craters in one view; picture from two camera places; all 30 present in both.  
Owner: Rendering.  
Second reader: stands. `TILE_BOWLS` 16 (render/core/look.gd:670, tile_ground.gd:457); tiles take off every bowl (tile_field.gd:916-917); no second path draws the rest. Small correction: rims are not left behind in the tiles (they are part of the bowl term); level floors are.

#### CR-5 [W] sev 2: water a blow writes is kept by strip column and stays put when the course turns
Cells: C4 x sea, shore, lakes.  
Code: a dig at or near the sea writes a depth into `S.water` (`water.gd:311-318`), flow windows write more (`water.gd:447`), and a dig inside a starting lake's column span writes `lake level - ground` (`sim/world/lakes.gd:248-259`, called from `water.gd:319-320`; the lake list is set on gen 3 at `sim/world/planet_world.gd:822`). A swing re-lays only cracks and scorch (`sim/core/swing.gd:387-412`, `:512` on); nothing clears or moves `S.water`. `depthOf` takes the larger of it and the natural water (`water.gd:64-67`).  
Seen as: after a turn, unseen water on dry land (not drawn, see CR-2): splashes, skims, a sea rule where there is a hill. A lake's level, up to 3,500 high, can be laid over unrelated ground if a later dig touches those columns.  
Check: gen 3: dig on the coast and on a lake, turn 90 degrees, assert `surfaceAt` is dry wherever the ground is naturally dry.  
Owner: World with Simulation.  
Second reader: stands. `sim/core/swing.gd` never writes `S.water`; `WorldLakes.refill` uses strip column spans (sim/world/lakes.gd:248-259) and gen 3 keeps that list, rivers included (planet_world.gd:649-655, :822). Likely commoner than it reads: any dig on a deep sea bed writes these columns (water.gd:311-318), and CR-3 sends ocean smashes to the bed.

#### CR-6 [N] sev 2: the water-filling rules never run for planet-store craters
Cells: C4 x shore (beach), forest (jungle, taiga), poles (tundra, sea ice), wetland.  
Code: `WorldFill.open` looks for a hole in the strip marks only (`fill.gd:327-336`), which a stored crater does not write (`crater.gd:433-434`). So no water table fill, no near-water fill, no front, no `water_fill` cue, no steam on scorch. `flood.enabled` (the planet-store version) is off.  
Seen as: a crater in a marsh or on a beach above sea level stays dry; water only ever appears instantly (CR-1), never pours.  
Check: gen 3: crater in wetland gets water within N ticks and sends `water_fill`.  
Owner: World.  
Second reader: stands. `WorldFill.open` looks only at strip marks (sim/world/fill.gd:333-344); a stored crater writes none (crater.gd:433).

#### CR-7 [W] sev 2: lake water does not follow a crater, and a lake never drains or drops
Cells: C4 x lakes.  
Code: a lake's water exists only in cells at or next to its planned nodes (`sim/world/waterrec.gd:231-254`); a spill lake only in cells with a corner under water (`waterrec.gd:304` on). The level is a fixed number (`waterrec.gd:233`, `:250`).  
Seen as: a crater across a shore holds water in part only, with a standing face of water or a dry hole below the lake's surface right beside it. Blow the dam side out and nothing happens to the lake. A crater in the bed deepens correctly.  
Check: crater straddling a lake shore: every point below the level and connected to the lake is wet.  
Owner: World.  
Second reader: stands. Lake depth is 0 outside the planned cells (sim/world/waterrec.gd:231-254). The strip refill (lakes.gd:248-259) adds sim-only water inside the old column span, which is not drawn and does not drain anything.

#### CR-8 [W] sev 2: the level floor shears hills, mountainsides and coasts down to the height at the crater's centre
Cells: C1, C3 x slopes, shore, plates-b; C4 x shore.  
Code: inside the lip the ground above the centre's untouched height is cut to it, fading out by 1.45 radii (`store.gd:623-655`, weight `:602-605`; `globe.flatten` true, `cutOnly` true in Orb's copy). The height limits are moved out by the cut (`store.gd:317-321`), and neither the depth cap nor the repose settling sees it (`sim/world/globe.gd:62-72`, `:84-99` read without it). Without `cutOnly` (main) it also raises the low side.  
Seen as: a heavy blow at a mountain's foot removes the slope above it, thousands of units if the radius is large, leaving a near-vertical wall between 1.0 and 1.45 radii; a blow centred on the sea bed or a river bed lowers the whole shore to it and floods it. A hit on a ridge does not notch it.  
Check: meteor and tier-4 craters on a mountainside and a coast; assert no new wall steeper than the repose slope; pictures.  
Owner: World.  
Second reader: stands. Code is as said (sim/world/store.gd:637-643, :317-321 `combine`); the relief cap and settling do not see it. By arithmetic the fade ring can be about 4.6 times the natural slope, so steeper than repose on slopes above about 0.27. Two corrections: the cut itself is designed (level floor, then Orb's cut-only: docs/world/crater-new-base.md), so the defect is the wall and the coast flooding. "A hit on a ridge does not notch it" is FALSE: the bowl is in `sum` and still digs the crest; only the lift is 0 there (store.gd:596-598, :641).

#### CR-9 [N] sev 2: the ground's material does not change the hole
Cells: C1 x every land row; C3 the same.  
Code: the material table is off (`data/biomes/craters.json` `enabled: false`; no trial row), so `shapeAt` returns nothing (`sim/world/craters.gd:329-331`, `sim/world/contact.gd:1283`). The meteor passes an empty shape whatever the switch says (`sim/director/arc.gd:113`); shots, beams, clashes and power-ups never ask (`sim/world/blast.gd:110`, `sim/core/fighter.gd:42`, `sim/director/beam.gd:814`).  
Seen as: rock, sand, snow, marsh, ice and paving all dig the identical bowl. Only drawn cracks and layer tones differ.  
Check: same energy on rock and sand gives different radius and depth.  
Owner: World.  
Second reader: stands. `craters.json` `enabled` false, no trial row (only cutOnly and heapRecords); only the contact slam calls `shapeAt` (sim/world/contact.gd:1283).

#### CR-10 [W] sev 2 [off today]: switching craters-by-material on writes strip ground over stored craters, and ice never breaks
Cells: C1, C3, C4 x poles, shore, desert, plains.  
Code: the refill job raises `S.deform` although no strip bowl was dug (`craters.gd:450-475`; `crater.gd:433`), and takes `S.water` with it; the fill writes strip water (`craters.gd:391`). The floe test needs the original ground above the sea and `original + strip` below it (`craters.gd:426-428`), but the original here already includes the stored bowl and the strip is flat, so it is never true.  
Seen as: sand, snow and mud "refill" as loose mounds that stay behind when the course turns, the stored hole unchanged; no floe ever breaks.  
Check: gen 3 with `enabled` and `touchBuilt` on: refill then turn; ice crater opens water.  
Owner: World.  
Second reader: stands. [off today] `stepRefill` raises `S.deform` under a stored crater (sim/world/craters.gd:450-475); `_floe` cannot be true (:421-431). Correction: the tile ground never draws `S.deform` (tile_field.gd:915-917; tile_ground.gd:578), so the mounds would be unseen bumps in the sim, not mounds a player sees.

#### CR-11 [W] sev 2 [off today]: a crater on a river leaves a water ribbon across a dry pit
Cells: C4 x rivers.  
Code: river water exists only within half the channel width (`waterrec.gd:459-464`; `sim/world/field.gd:799-805`). Nothing diverts, dams or pools it.  
Seen as: a crater wider than the river holds water in a strip with dry holes each side and vertical water faces.  
Check: crater of radius 600 on a river: pool to the river level, or a stated rule.  
Owner: World.  
Second reader: stands. [off today] River depth only inside half the width (sim/world/waterrec.gd:459-464). Rivers also sit in the strip lake list (planet_world.gd:655), which refills only the same narrow span.

#### CR-12 [W] sev 4: after 400 craters the meteor no longer levels buildings
Cells: C3 x plains, desert, towns, city.  
Code: the crater list is capped at 400 by dropping the oldest (`crater.gd:46`, `:484-486`); the meteor runs its blast only if the list grew (`arc.gd:111-116`).  
Seen as: in a long match a meteor digs its bowl and the towers in it stay standing.  
Check: fill the list to 400, land a meteor in a city, assert buildings fall.  
Owner: Encounter.  
Second reader: stands, weaker (new sev 4). The size test is as said (sim/director/arc.gd:112-116, crater.gd:484-486). But a match has one called meteor (data/director/launch.json `meteorBudget` 1; arc.gd:173), so it needs 400 craters before that one blow. Corrected: a late meteor after 400 craters would skip its blast.

#### CR-13 [W] sev 4: a meteor on water 75 deep does nothing to the ground; on 74 it digs the biggest crater in the game
Cells: C3 x sea, shore, lakes.  
Code: `if meteor and not seaAt` (`arc.gd:361-362`), `seaAt` turns at wade depth (`terrain.gd:498-503`). This also covers holes already deeper than 240 below sea level.  
Seen as: a meteor just offshore leaves the sea bed and the coast buildings untouched; a body length closer in, the coast is gone.  
Check: land at depths 70 and 80; results should differ by degree.  
Owner: Encounter.  
Second reader: stands, weaker (new sev 4). "Does nothing to the ground" is FALSE. Over water `_impact` is skipped, so `hopped` stays false (arc.gd:361-362, :109); he carries on down and the ground contact digs an ordinary crater on the bed (contact.gd `_land`: `slam = sea or ...`, `dig = not wasHopped`; :1284-1286). Corrected: at 75 deep or more the meteor-size bowl and its building blast are lost, and an ordinary bowl is dug; once a match at most.

#### CR-14 [W] sev 4: a slide's berm is written into the strip and travels with the course
Cells: C3 x plains, desert, forest, slopes, streets.  
Code: `berm` writes `S.deform` on every generation (`crater.gd:765-782`, called at `contact.gd:1359`); ground is read as field plus that strip value (`terrain.gd:458-460`); no swing clears it.  
Seen as: after a turn, a small raised lip on untouched ground and none at the end of the real trench. It is also ground lifted by a blow.  
Check: skid, turn, assert the lip stays at its planet point (or is not made).  
Owner: World.  
Second reader: stands, weaker (new sev 4). `berm` does write `S.deform` (sim/world/crater.gd:765-782; contact.gd:1359), but the tile ground never draws it (tile_field.gd:915-917; strip "Terrain" hidden, tile_ground.gd:578). Corrected: there is no visible lip; it is a small unseen bump in the sim (0.3 of a trench depth) that can lift whoever stops there, and it stays on the strip through a turn.

#### CR-15 [N] sev 3: a second hit on the same spot changes nothing in the ground
Cells: C2 x land rows.  
Code: repeats are off on the planet (`craters.json` `globe.repeats: 0`; `crater.gd:194-208`), and the depth cap leaves under the minimum, so the dig is refused (`crater.gd:402-406`). The fighter can still be buried (`contact.gd:1285-1291`).  
Seen as: pounding one place looks the same after the first blow, whatever the tier of the next (a much bigger blow does still dig).  
Check: two equal blows; decide whether the second widens. Owner: World with Game Design.

#### CR-16 [W] sev 3: stored craters ignore building footings
Cells: C1, C3 x towns, city, landmarks.  
Code: the footing mask is skipped for a stored crater (`crater.gd:433`), so rim and bowl run under standing buildings; a building's base is read from that ground (`field.gd:743`). A barred landmark is excluded from blasts (`arc.gd:128`) but not from the bowl.  
Seen as: buildings beside a crater ride down the bowl or up the rim; wide ones show a floating or buried edge.  
Check: crater beside a wide block; measure footprint corners against its base. Owner: World.  
Second reader: stands. Pins are skipped for stored craters (crater.gd:433); a building's base is the store ground at its own centre point, not its corners (sim/world/structures.gd:202-203, :227-231; sim/core/field.gd:645-660).

#### CR-17 [W] sev 3: trees are felled by strip position, not by where the crater is on the planet
Cells: C1, C2, C3 x forest.  
Code: `crater.gd:475-478` kills trees within 1.05 radii in x; a tree is only `x` and `h` (`sim/core/state.gd:779-784`) and stays on the line when it turns.  
Seen as: after a turn, trees stand in the crater and a felled gap sits on unbroken ground.  
Check: crater in forest, turn, no live tree inside the bowl. Owner: World.  
Second reader: stands. Trees are felled by strip x (crater.gd:475-478); swing.gd never touches `S.trees`.

#### CR-18 [W] sev 3: after a network rollback the drawn bowls can be the wrong ones
Cells: all columns, network play.  
Code: the bowl list restarts only if the store got shorter (`tile_ground.gd:420-435`). If a rollback removes a record and the re-run appends others before the next draw, the old entry stays. The tile cache does compare contents (`tile_field.gd:1167-1179`).  
Seen as: one player sees a crater where the sim has none. Check: truncate and re-append records in the view test. Owner: Rendering.  
Second reader: stands. `_bowls` restarts only when `storeN` is lower at draw time (render/core/tile_ground.gd:420-423); other views compare `storeHash` (tile_field.gd:1167-1179). Needs a rollback that changes a crater, so network play only.

#### CR-19 [U] sev 3: a very large crater is listed into thousands of grid boxes
Cells: C1, C3 x all.  
Code: every box in the cube of side 4 radii, box 1,024 (`store.gd:33`, `:96-107`): about 15,000 entries for a 6,100 meteor, more for a special at 8,320, repeated whenever the index is rebuilt (`store.gd:111-126`).  
Check: time one meteor dig and one index rebuild with 10 large craters. Owner: World, Performance.

#### CR-20 [W] sev 3 [off today]: with `flood.enabled` on, sources are not connected and beam grooves dent the sea
Cells: C4 x shore, sea.  
Code: the lowest level found at 8 bearings out to radius + 1,150 is taken, with nothing between checked (`fill.gd:260-270`); the sea's depth is then measured without the store's marks (`field.gd:618-620`) and only records with their own water slot get it back, which scorch samples lack (`store.gd:726-738`). The CR-2 drawing gap applies to these holes too.  
Seen as: a crater behind a coastal ridge fills with sea; a beam over the sea bed leaves a dip in the water's surface.  
Check: both cases headless before the switch goes on. Owner: World.  
Second reader: stands. [off today] Ring samples with no connectivity test (sim/world/fill.gd:262-270); sea depth is read without the store marks and scorch records carry no level (field.gd:618-620; store.gd addScorch).

#### CR-21 [N] sev 4: crater size does not know the planet's size
Cells: C1, C3 x sizes.  
Code: radii come from energy and fixed caps only (`crater.gd:15-17`, `:376-377`; meteor `rMax` 6,100); `data/biomes/sizes.json` has no crater number.  
Seen as: on the small planet (radius about 13,000) a meteor bowl is near half the radius. Check: picture on small. Owner: World, Game Design.

Also from the second reader: a meteor landing on an already deeply dented spot can level nothing (rare); and every write to the old strip ground is unseen on the tile ground, so CR-10 and CR-14 are not visible as described.

### Trenches, beam scars, scorch and fire, cracks

#### TR-1 [W] sev 2: on the planet, a slide never knows it is on paving, so streets never crack
Cells: towns, city, streets x trenches, cracks.  
Code: `WorldSlide._paved` asks `WorldBiomes.biomeAt` for "city" or "village" (`sim/world/slide.gd:100-102`), used by the live slide at `sim/world/contact.gd:1167`. On a field world `biomeAt` returns the field's biome (`sim/world/biomes.gd:42-45`, `sim/core/field.gd:1075-1101`), and the field's codes are 0 to 6 (`sim/world/planet.gd:14-18`). Towns (7, 8) are added only from the platform records by `contact.gd:473-475` and `_townAt` (`contact.gd:500-518`), which `_paved` does not call. `bindStep` sets the field match every step (`sim/core/field.gd:239-242`).  
Seen as: a skid through a city makes no crack record and no `S.crack`, brown soil dust and debris instead of grey (`contact.gd:1178-1179`), and the slide's record says unpaved (`contact.gd:1450`). Braking and trench depth still treat it as paving, because they use `_fcol`.  
Check: headless, generation 3, slide along a city street; the store must gain KIND_CRACK records.  
Owner: World.  
Second reader: stands. `_paved` is `biomeAt` only (`sim/world/slide.gd:100-102`). On a field world it returns the node's stored biome (`sim/world/biomes.gd:42-45`, `sim/core/field.gd:1091-1101`, `sim/world/field.gd:485`); 7 and 8 are added only in `contact.gd:473-475`. `KIND_CRACK` has one writer, `crater.gd:728-732`, so no other path cracks a street under a slide.

#### TR-2 [W] sev 2: the city and village beam variants never play on the planet
Cells: towns, city, streets x beam scars, scorch and fire.  
Code: the variant is keyed by `DirData.sigKeyAt` (`sim/director/data.gd:618-620`); `fineOn` is false (`data/combat/sigvariants.json:133`), so it reads `biomeAt`, which has no towns (see TR-1). `beam_space.gd:267` uses it for the trial beam (`carve.variant` is true).  
Seen as: a beam in a city plays the variant of the land under the town (field scar, or forest fire particles), never BOULEVARD RAZE. The same applies to VFX or other readers of `biomeAt`.  
Check: headless, ask `sigKeyAt` at a city column of the default planet; expect "city".  
Owner: World (one town-aware read), then Encounter.  
Second reader: stands. `sigKeyAt` with `fineOn` false reads `biomeAt` (`sim/director/data.gd:616-620`, `data/combat/sigvariants.json:133`); the trial beam passes it straight through (`sim/director/beam_space.gd:267`). No town-aware override found.

#### TR-3 [W] sev 3: trenches and craters near water or wet ground never fill
Cells: lakes, rivers [off today], shore, plains (wetland), desert (beach), forest (jungle, taiga), poles (tundra, sea ice) x trenches.  
Code: water v2 finds holes in the strip's marks only (`sim/world/fill.gd:325-336`, `lowD` = `S.deform`/`S.low`, `sim/world/terrain.gd:425-445`). On the planet, craters, grooves and slide trenches are store records and write no strip column (`sim/world/crater.gd:425-434, 601, 751`), so `deepC` stays -1 and no fill opens. The store's own flooding is off (`data/biomes/water.json` `flood.enabled` false).  
Seen as: a trench or crater cut into wetland or beach ground with a high water table stays bone dry, and so does one cut near a lake but past the lake's own lattice cells (a lake record only reaches the cells round its flooded nodes, `sim/world/waterrec.gd:241-251`). A dig right at a lake shore or below sea level does read wet (`sim/core/field.gd:620-625`).  
Check: headless, dig below the table on a wetland of a generation 3 planet; step 300 ticks; expect water depth above 0.  
Owner: World.  
Second reader: stands, weaker (new sev 3). Confirmed: fill looks only at strip marks (`sim/world/fill.gd:329-336`, `terrain.gd:442-445`), store craters and trenches write none (`crater.gd:429-437`, `751`), flood is off (`data/biomes/water.json`). But a dig below sea level still reads wet (`sim/core/field.gd:618-625`), which covers much beach and shore ground. Corrected: only digs that stay above sea level on table ground, or outside a lake's lattice, stay dry, and a dry hole there is a mild fault.

#### TR-4 [W] sev 2: a dig in the sea bed is drawn as grassland topsoil
Cells: sea, shore x trenches, beam scars.  
Code: crater bands replace the sea floor colour wherever the ground is more than 8 units dug (`render/shaders/terrain.gdshaderinc:283-312`). "ocean" has no entry in `data/render/crater-bands.json` tones and no alias (`render/core/biome_look.gd:21`), so it takes the plains tones: green over brown (`render/core/crater_bands.gd:44-57`).  
Seen as: through the shallows (sea surface alpha 0.55), a beam groove or bowl on the sea bed shows grass-green and soil-brown bands.  
Check: picture of a beam fired into coastal water.  
Owner: Rendering (with Art for sea-bed tones).  
Second reader: stands. The `cb_dug` block runs after the sea floor colour and overrides it with no water test (`render/shaders/terrain.gdshaderinc:283`, then `:300`); "ocean" is in neither the tones table nor `ALIAS`, so it takes plains (`render/core/crater_bands.gd:32`). The sea surface seen from above is alpha 0.55 at any depth (`water.gdshaderinc:260`, `look.gd:555`).

#### TR-5 [W] sev 3: beams burn, spark and smoke on the sea and lake bed
Cells: sea, shore, lakes, rivers x scorch.  
Code: the trial beam stops at ground only (`sim/director/beam_space.gd:238`); sampling compares the beam with the bed height and has no water test (`sim/director/beam.gd:801-822`, `sim/world/crater.gd:573-616`). Scorch events carry the bed's height; embers and heat are spawned there with no water test (`render/vfx/vfx_hub.gd:593-601`, `render/vfx/debris.gd:420-436`, `render/core/impact_fx.gd` `_scorch`). Only the biome puffs skip water (`render/vfx/biome.gd:294`).  
Seen as: a permanent burn record on the bed, a red glow, and embers and dust rising from under the water. Forest or volcanic fire particles can do the same.  
Check: headless count of fx spawned below the water surface; picture.  
Owner: VFX; Simulation and Encounter decide whether water takes the burn.  
Second reader: stands. No water test in the carve, the dust or the sparks (`sim/director/beam.gd:801-822`, `render/vfx/earth.gd:312-330`, `render/core/impact_fx.gd:127-140`); only the biome flecks skip water (`render/vfx/biome.gd:294`). Two corrections: the ocean variant's "embers" are spray puffs, not embers (`render/vfx/debris.gd:442-452`); and the burn band on the bed is itself mostly hidden by TR-6.

#### TR-6 [W] sev 2: Art's beam scar is hidden over nearly all of a beam trench
Cells: all rows with beams.  
Code: the scar is skipped wherever the ground counts as dug (`terrain.gdshaderinc:416`, `cb_dug` at line 235, 8 units). Every beam digs a groove at least about 20 units deep ((3 + 2.2 P) x 8 x variant factor, `crater.gd:73-74, 577`; P is at least 0.5), and the scar band is the central quarter of the groove, its deepest part. The store's groove counts as dug (`render/core/tile_field.gd:915-920, 839-842`). Only the shallow ends of a run, and the far 512-unit tiles that take no grooves (`tile_field.gd:729`), can still show it, so it can also appear and vanish with distance.  
Seen as: once the glow cools, a beam trench is clean topsoil and subsoil, the same as a slide trench; nothing looks burnt, and GLASS TRENCH leaves no glass. This follows the letter of `docs/art/crater-wall-bands.md` (beam trenches take the bands; only a flat, undug burn keeps its scar), but no beam leaves an undug burn.  
Check: picture of a cooled beam trench.  
Owner: Rendering and Art.  
Second reader: stands. Least groove depth is about 20 units against a dug threshold of 8 (`crater.gd:73-74, 577`); the scar band is at most 0.27 of the half width (`look.gd:685`), where depth is still about 0.86 of the maximum, and both band and fringe require `!cb_dug` (`terrain.gdshaderinc:416`). The crater look is on by default (`render/core/main.gd:324`). It is what `docs/art/crater-wall-bands.md:55-56` asks for, so the fix is Art's decision.

#### TR-7 [W] sev 2: slide trenches are narrower than the ground's mesh
Cells: every land row x trenches.  
Code: a slide's trench record has a half width of one column, 32 units, whatever the blow (`sim/world/crater.gd:739`; groove settling is off, `craters.json` `settleGrooves`). The tiles sample it at nodes 512, 256, 128, 64 or 32 units apart by distance (`render/core/tile_field.gd:18, 915-919`; split at 1.6 tile widths, `render/core/look.gd:604`), and the 512 level takes no grooves at all (`tile_field.gd:729`).  
Seen as: the trench is solid only close up; further off it becomes a row of dents or vanishes, and changes shape as the camera zooms (breaks plan test 4). The dug-layer colouring follows the same nodes.  
Check: pictures of one skid at four camera distances (confirms how visible it is).  
Owner: Rendering (draw grooves per pixel), World (width by energy).  
Second reader: stands. `addTrench` is given `SimConst.COL` (32) as half width (`crater.gd:739`), settling leaves it alone (`globe.gd:108-110`), the profile is `(1-u^2)^2` (`store.gd:890-905`), tiles point-sample it (`tile_field.gd:915-920`) and level 0 takes none (`:729`). The slide's scorch/crack table does not draw trenches per pixel.

#### TR-8 [W] sev 2: a slide or beam across an old crater leaves no groove
Cells: every land row x trenches, beam scars.  
Code: inside lowered ground the groove is `min(sum, groove)`, not added (`sim/world/store.gd:317-321`), so a groove shallower than the crater changes nothing. The floor already counts as dug, so by TR-6 no burn shows either.  
Seen as: in a fought-over area, a beam leaves only its glow, then nothing. Against "an old crater is the new base level".  
Check: headless, carve across a crater floor; the height on the line should drop by the groove.  
Owner: World.  
Second reader: stands. `combine` takes `minf(sum, groove)` wherever `sum <= 0` (`sim/world/store.gd:317-318`), so a groove shallower than the crater changes no height.

#### TR-9 [W] sev 3: a slide cuts a slot through a fallen house's rubble
Cells: towns, city x trenches.  
Code: the strip path spares rubble (`crater.gd:750-753`, rule T3), but the trench record is added before that and regardless (`crater.gd:733-739`); with heap records on, the groove is subtracted from the heap (`store.gd:318`).  
Seen as: a 64-unit slot through a heap the slide was meant to ride over (only where TR-7 lets it show).  
Check: headless, slide over a heap record; heap height on the line unchanged.  
Owner: World.  
Second reader: stands. The record is added before the rubble guard (`crater.gd:733-739` against `:751`); a heap is added into `sum` (`store.gd:606`, `_tallest` `:402`), and with `sum > 0` the groove is subtracted (`:318`). It cuts into the heap by the slide's depth, not necessarily through it.

#### TR-10 [W] sev 3: the lump at the end of a slide stays on the line, not on the planet
Cells: every land row x trenches.  
Code: `berm` writes `S.deform` only (`crater.gd:776-782`, called `contact.gd:1359`); the strip's marks are added under the current line (`terrain.gd:458-460`) and the turn of the line does not move them (no `deform` write in `sim/core/swing.gd`). It also raises ground, against "ground is never lifted by a blow".  
Seen as: after a swing, the lip (up to about 90 units) sits on unrelated ground and the trench it belonged to has none.  
Check: headless, slide, swing 30 degrees, read the ground at the berm's planet point and at its old strip x.  
Owner: World.  
Second reader: stands. `_berm` writes only `S.deform` (`crater.gd:776-782`), called at `contact.gd:1359`; `groundY` adds it by strip column (`terrain.gd:458-460`). No swing code moves or clears `deform` (only `sim/core/rings.gd:95` swaps whole lines).

#### TR-11 [W] sev 4: a swept beam loses part of its drawn scorch and glow
Cells: every row x beam scars.  
Code: samples of one owner are joined into one run (`render/core/ground_scars.gd:91-102`) drawn from the first sample toward the last; samples behind the first are ignored (`sl = maxf(sl, ...)`, lines 121-130).  
Seen as: steer a beam out and back past where it began, or fire the other way within a second and 460 units, and the part behind the start has no glow.  
Check: render check with samples on both sides of the first.  
Owner: Rendering.  
Second reader: stands, weaker (new sev 4). The arc code is as described (`render/core/ground_scars.gd:121-130`), but a new sample joins a run only within 460 units of the LAST sample and 1 s (`:95`), so the case is narrow. What it drops is mainly the 1.6 s glow, since the scar band is already hidden (TR-6). Corrected: in an unusual steer-back, part of a beam's brief glow can be missing.

#### TR-12 [W] sev 3: the drawn tables are far too small for cracks, and tight for scars
Cells: every row x cracks, beam scars.  
Code: one crack record per tick of a paved slide (`crater.gd:728-732`, `store.gd:666-667`, no merging), but only the 8 nearest segments are sent (`data/render/ground-scars.json` `cracks`; `ground_scars.gd:145`), and 12 beam runs. The G1 mark table holds 64 rows (32 on web, `look.gd:722-723`), takes crack records too (`render/core/ground_marks.gd:63, 93-108`) and then skips them (`render/shaders/ground_cracks.gdshaderinc`, "a slide's crack" branch); VFX's own crack strips are off while G1 is on (`render/vfx/vfx_hub.gd:55-57`).  
Seen as: once TR-1 is fixed, a skid shows cracks over only about an eighth of a second of its path, moving as the camera moves, and crack rows push crater cracks out of the 64. Today: more than 12 beam runs or 64 marks nearby and the far ones pop out and back.  
Check: render check, one 2-second paved slide; every segment drawn. Join segments into runs as scorch is.  
Owner: Rendering.  
Second reader: stands, weaker (new sev 3). Caps are as stated (`data/render/ground-scars.json` arcs 12, cracks 8; `ground_scars.gd:138`; `ground_cracks.gdshaderinc:323` skips crack rows). But the crack half cannot happen today: the only crack writer needs `paved` (TR-1). The arc half mostly drops glow and shallow ends (TR-6). Corrected: it is a fault that appears once TR-1 is fixed, with a minor scar-table limit today.

#### TR-13 [N] sev 3 [off today]: nothing burns, and a place's aftermath is absent
Cells: sea, plains, desert, forest, mountains, poles x scorch and fire, beam scars.  
Code: `data/biomes/fire.json` and `after.json` have `enabled` false, `sigvariants.json` `aftermathOn` false; no trial row turns them on. With fire on, only trees burn (`sim/world/fire.gd:144-203`): no ground burn mark is made. Only beams write scorch (`scorch(` callers: `beam.gd:811`, `struggle_meet.gd:135`, the latter off).  
Seen as: beam variants differ only in groove size, dust colour and particles; no glaze on ice, no grass fire, no parted sea; ki blasts and explosions leave no burn.  
Check: after turning on, one headless match per biome row.  
Owner: World.

#### TR-14 [N] sev 4: skids and beams never crack natural ground
Cells: plains, desert, forest, mountains, poles x cracks.  
Code: slide cracks require paving (`crater.gd:728, 748`); G1 draws only crater marks.  
Seen as: a skid over bare rock or ice leaves a groove with no splits.  
Owner: World and Art (a design choice to confirm).

#### TR-15 [W] sev 4: a dig on a snowy peak turns green
Cells: mountain peaks x trenches, beam scars.  
Code: snow is withheld from dug ground (`terrain.gdshaderinc:350`); the mountains' topsoil tone is dark green (`data/render/crater-bands.json` tones).  
Seen as: a green band along a groove or bowl through the snow cap.  
Check: picture of a beam across a peak above `snow_from`.  
Owner: Rendering and Art.  
Second reader: stands, weaker (new sev 4). Snow is withheld (`terrain.gdshaderinc:350`), but the green topsoil is only the band from the 8-unit threshold to about 10 (plus or minus 6 of jitter) on mountains (`data/render/crater-bands.json` `thin`, `render/shaders/crater_bands.gdshaderinc` `cb_layers`). Deeper ground is brown subsoil and rock. Corrected: a dig through snow shows brown and grey with a thin, broken green lip, not a green dig.

#### TR-16 [W] sev 3: after a network rollback the crack table can read the wrong records
Cells: every row x cracks.  
Code: `RenderGroundMarks` restarts its list only when the store gets shorter (`ground_marks.gd:71-74`); if re-simulation puts different records at the same indices with the count equal or higher, old indices are kept and written with whatever is there now (lines 95-113). `ground_scars` and `line_marks` compare the hash or the contents.  
Seen as: a beam sample or trench drawn as a crater's cracks, or missing cracks, for the rest of the match on that PC.  
Check: render check, replace records at the same count.  
Owner: Rendering.  
Second reader: stands. `update` restarts only when `storeN < _seen` (`render/core/ground_marks.gd:72`); `_row` then reads whatever record now sits at the old index, and the shader skips only kind 1 (`ground_cracks.gdshaderinc:323`), so a scorch row would be read as a crater. No hash check and no reset from the caller (`tile_ground.gd:298-303`).

#### TR-17 [W] sev 3: the scar table is rebuilt from the whole store on every new mark
Cells: every row x beam scars, cracks.  
Code: `ground_scars.gd:53-57, 78-113` loops over all records whenever the count or hash changes, which is every tick of a skid or beam, once per view. The store holds up to 16,384.  
Seen as: frame time creeping up through a long match.  
Check: time `update` with 4,000 records.  
Owner: Rendering (Performance to budget).  
Second reader: stands. `update` rebuilds on any count or hash change and `_build` walks every record (`ground_scars.gd:53-58, 85-113`); each pane owns a tile ground (`pane_world.gd:277`). Cost was not measured.

#### TR-18 [U] sev 3: what stands over a groove
Cells: landmarks, city, forest x trenches, beam scars.  
Code: records cut under footings and pads with no pin (`crater.gd:433`); the picture re-seats trees and props only where a crater's level floor moved the ground, and hides them only past 48 units (`tile_field.gd:1660-1668`).  
Seen as: possibly buildings or landmarks left over a ditch, and trees hanging over a shallow trench. Not traced for buildings.  
Check: picture of a beam groove through a surviving building and a tree line.  
Owner: Rendering and World.

#### TR-19 [U] sev 3: what happens when the record store fills
Cells: every row x trenches, beam scars, cracks.  
Code: past 16,384, `add*` returns -1 (`store.gd:157-160`) and damage falls back to the strip (`crater.gd:739, 751`), which does not turn with the planet (TR-10). A skid adds up to two records a tick.  
Seen as: in a very long or crowded match, later damage moves or disappears after a swing. Likelihood not measured.  
Check: record count at the end of a soak of long matches.  
Owner: Simulation.

#### TR-20 [W] sev 4: patterns are cut at the cube's face edges, and cracks run under water
Cells: wrap seam and face edges, shore x cracks.  
Code: the joint network uses per-face cells (`ground_marks.gdshaderinc` `gm_place`, `ground_cracks.gdshaderinc` `gc_cells`); a mark's style comes from its centre and is drawn on any ground it reaches, the bed included.  
Seen as: a straight break in crack joints along a face edge.  
Owner: Rendering.  
Second reader: stands. Cells are cut at face edges by construction (`ground_marks.gdshaderinc:37`); the crack pass has no sea or depth test (`terrain.gdshaderinc:497`) and takes its style from the mark's centre (`ground_cracks.gdshaderinc:340`).

### Heaps, building falls, buildings and props, placement

#### HB-1 [W] sev 2: a standing building hangs over a crater dug beside it
Cells: towns, city, landmarks, plains, desert, shore, slopes, plates-b x damaged ground; towns, city x falls.  
Code: the drawn plinth goes down to the lowest of nine ground reads (`render/core/planet_view.gd:1956-1972`, used at `:2099`). Those reads come from the ground tiles, and the tiles take the crater bowl out (`render/core/tile_field.gd:915-919`, `h += combine(...) - pp[3]`). The bowl is drawn only in the vertex stage (`render/shaders/tile_vertex.gdshaderinc:58-157`). The dig also takes no notice of footings for a stored crater (`sim/world/crater.gd:433`).  
Seen as: a bowl reaching under one side or corner of a building leaves air under the walls; the bottom stays at the old ground (plus any level-floor cut).  
Check: picture of a crater dug at a standing building's edge. Headless: compare plinth bottom with `height_at` plus the bowls at the nine points.  
Owner: Rendering.  
Second reader: stands (sev 2). The plinth bottom is min(nine tile reads, base): `render/core/planet_view.gd:1956-1972`, `:2099`. Tile heights drop the bowls (`render/core/tile_field.gd:915-919`); the vertex stage adds them back with no footing mask (`render/shaders/tile_vertex.gdshaderinc:60-68,130`, `tile_read.gdshaderinc:102-124`). No footing guard for a stored crater (`sim/world/crater.gd:433`). Tile ground is on by default (`render/core/main.gd:273`).

#### HB-2 [W] sev 2: a building's height in the sim is one point at its centre
Cells: towns, city, plains, desert, shore, slopes, plates-b x damaged ground.  
Code: `sim/world/structures.gd:199-232` takes the ground at the building's own planet point (`sim/core/field.gd:644-660`), stored craters, trenches and rims included. A blast leaves a standing building at 10% health rather than felling it (`sim/world/structures.gd:848-850`).  
Seen as: a bowl under the centre drops the whole building at once, level, by the bowl's depth. A bowl under an edge that misses the centre does not move it (then HB-1). A rim under the centre lifts it, and as the plinth stays at the low ground its walls stretch.  
Check: headless: dig at the centre, at one edge, and a rim's width away; record `baseY` and the ground at the four corners. Picture of each.  
Owner: World (rule), Rendering (look).  
Second reader: stands (sev 2). `sim/world/structures.gd:202-232`: on a field world the ground is the one centre point (`sim/core/field.gd:644-660`, `:721-744` adds the store's delta) plus the strip's marks, which a stored crater does not write. New craters do mark columns dirty (`render/core/ground_field.gd:559-564`), so the building is redrawn at the new base; `leaveFrac` keeps it standing (`structures.gd:848-850`). With flatten on, the level-floor cut moves it too, not only bowl and rim.

#### HB-3 [N] sev 2: nothing considers a standing building whose ground is cut below water
Cells: shore, lakes, towns x damaged ground.  
Code: `sim/world/structures.gd` has no water read for damage or standing (`baseY`, `:199-232`; `damageArea`, `:796-872`), while water depth does follow dug ground (`sim/world/water.gd:64-67`).  
Seen as: after a blast at a harbour or lake town, an otherwise whole building can sit deep in water with no effect in the rules.  
Check: headless: crater a shore building's centre, then compare `baseY` with the water surface there.  
Owner: World.  
Second reader: (n, sev 2 spot-check): stands. No water read in `sim/world/structures.gd`; the sea follows dug ground below sea level (`sim/core/field.gd:596-627`). It needs a crater that takes a surviving building's ground under 0, so shore and low town ground only.

#### HB-4 [W] sev 4: protected landmarks take no damage but still sink or rise with the ground
Cells: landmarks x damaged ground.  
Code: school, hospital and place of worship are skipped by blasts (`sim/world/structures.gd:820`); their height still comes from HB-2's rule.  
Seen as: an untouched chapel standing level at the bottom of a crater.  
Check: headless: crater beside each barred landmark and read `baseY`.  
Owner: World.  
Second reader: stands, weaker (new sev 4). The skip (`sim/world/structures.gd:820`) and the height rule are as said, but only one landmark in the data carries `noTarget`: `hill_chapel` (`data/biomes/settlements.json:68-74`), count 1, far village (`:885-889`). No school or hospital is marked. Corrected: the one hill chapel takes no area damage but sinks or rises with a crater dug under it.

#### HB-5 [W] sev 3: the rubble mound is there before the building has come down
Cells: plains, desert, towns, city, streets x falls and heaps.  
Code: the heap is laid on the death tick (`sim/world/structures.gd:638`); only then is the implode delay of up to 1 s chosen (`:639-645`) and the fall cue sent (`:648`). The tiles rebake from the stored record (`render/core/tile_field.gd:1192-1199`); I found no hold until the fall ends.  
Seen as: a mound can rise round or under a building still standing or mid-collapse, and fighters can touch it early. How visible depends on the rebake queue.  
Check: film one blast on a block, frame by frame.  
Owner: Rendering (or World, if the record should wait).  
Second reader: stands (sev 3). `sim/world/structures.gd:638-649`: heap first, then the delay; the record read has no age term (`sim/world/store.gd:415`, `render/core/tile_field.gd:921-924`). The gap is longer than stated in Orb's copy: `building_collapse` is on there, a fall of 1.5 to 2 s after up to 1 s of delay (`data/render/collapse.json` `_enabled`; `planet_view.gd` `_falls` collapse branch).

#### HB-6 [W] sev 3: a slide cuts a slot straight through a heap
Cells: plains, desert, towns, city, streets x heaps.  
Code: the slide keeps off rubble only for the old column heap (`sim/world/crater.gd:750-751`, comment: never cuts a slot through it). With heap records on, that column is empty, the trench is a stored groove (`:734-739`) and a groove cuts down from a heap (`sim/world/store.gd:317`). The rubble read used for contact takes no account of trenches (`sim/world/store.gd:402-411`).  
Seen as: a ploughed channel through a mound, while the channel still counts as rubble.  
Check: headless: lay a heap, carve a segment across it, compare ground height and `rubbleAt`.  
Owner: World.  
Second reader: stands (sev 3). `sim/world/crater.gd:734-739`, `:751`; `sim/world/store.gd:317` (sum + groove when the sum is above zero); `rubbleAt` ignores grooves (`store.gd:415`). No caller skips carving on rubble (`sim/world/contact.gd:1168-1173`, `slide.gd:144`). A contact trench runs up to 152 units deep (`slide.gd:25-30`), a house heap is often about 37.5 (`structures.gd:33-34`), so "straight through" holds for small heaps; a tower heap is only grooved.

#### HB-7 [W] sev 4: heaps and grooves are missing from the coarsest ground tiles
Cells: plains, desert, forest, towns, city, landmarks x heaps.  
Code: stored marks are added only on tile level 1 and finer (`render/core/tile_field.gd:729`).  
Seen as: a mound that is gone at the farthest view and grows back on approach; at 256-unit spacing a house-sized heap is also only a few points wide.  
Check: the same ruined block at three zooms.  
Owner: Rendering.  
Second reader: stands, weaker (new sev 4). The gate is real (`render/core/tile_field.gd:729`), but level 0 is drawn only beyond about 2.35 tile widths from the camera's ground point, about 30,000 units at medium size (`render/core/tile_ground.gd:931`, `look.gd:604`), or briefly while level-1 data is still baking (`tile_ground.gd:936-939`). A 37 to 300 unit mound at that range is a pixel or a few. Corrected: stored marks are absent only from the very far (or not yet baked) tiles, which ordinary play hardly shows.

#### HB-8 [W] sev 3: trees, cover and crowd shapes are re-seated only when a new crater appears
Cells: forest, slopes, peaks x damaged ground; forest x heaps.  
Code: the re-check runs when the crater list's generation changes, or on its later reseat pass (`render/core/tile_field.gd:1643-1650`; `render/core/ground_field.gd:629-631`). Trenches, scorch grooves, furrows and heaps do not start it. It removes a shape only when the ground under it is cut more than 48 units (`tile_field.gd:1662`), and re-seats on a height without the bowl (`:1663-1671`).  
Seen as: after beams or slides, shapes float over the groove or stand buried in a heap; shallow bowls leave them floating. A tree the sim still counts alive can be hidden.  
Check: picture of a beam run through forest, and a heap laid on cover.  
Owner: Rendering.  
Second reader: stands (sev 3), one mechanism line is wrong. "Heaps and trenches do not start it" is wrong: with flatten on (`data/biomes/craters.json` `globe.flatten` true) any tile rebake sets `_reseat_due` and the pass runs again (`render/core/tile_field.gd:949-960`, `:1649-1651`). The outcome holds anyway: it moves a shape only when the level-floor lift is non-zero (`:1663`) and removes one only past a 48-unit cut (`:1662`), so shallow grooves and bowls leave shapes floating and heaps bury them.

#### HB-9 [W] sev 4: trees fall by distance along the line only, but are drawn well behind it
Cells: forest x damaged ground.  
Code: a crater fells every tree within 1.05 radii by x alone (`sim/world/crater.gd:474-478`), a blast within 0.7 (`sim/world/structures.gd:861-863`); trees are drawn 240 to 960 units behind the line (`render/core/look.gd:378-379`).  
Seen as: with a small crater, trees vanish that stand visibly outside it.  
Check: picture of a small crater in forest.  
Owner: World or Rendering.  
Second reader: stands (sev 4). x-only tests at `sim/world/crater.gd:475-476` and `sim/world/structures.gd:861-863` (`absf(sdx(x, t.x)) < r * 0.7`); trees drawn at z -960 to -240 (`render/core/look.gd:378-379`, `planet_view.gd:3627-3631`).

#### HB-10 [W] sev 2 [off today]: rivers and near towns ignore each other
Cells: rivers x damaged ground and placement.  
Code: river records are taken by distance with no look at settlements (`sim/world/waterrec.gd:376-406`); the first ring of buildings checks sea, ice and peaks but no lake or river water (`sim/world/plan.gd:363-377`), unlike far places (`:767-791`); the drain under buildings handles lakes only (`sim/world/waterrec.gd:361-371`); lot flats are applied after the river bed is cut (`sim/world/field.gd:750-757`, `:767-771`). The separate ring rivers do refuse town spans (`sim/world/rivers.gd:464-469`).  
Seen as: buildings standing in a river, or a town's flat pad damming it.  
Check: with rivers on, over many seeds, count buildings with river water over their point and river points covered by a lot.  
Owner: World.  
Second reader: stands (sev 2, off today). `data/biomes/rivers.json` `enabled` false and no trial row. River records are picked by distance only (`sim/world/waterrec.gd:376-406`); the first ring tests sea and barred ground only (`sim/world/plan.gd:363-377`) while far places also test `recordWater` (`plan.gd:772`); lot flats override the bed (`sim/world/field.gd:750-757`, `:767-771`). `sites.gd` has no river read.

#### HB-11 [U] sev 3: near-town buildings on side lanes may sit on cliffs and get a cut terrace
Cells: slopes x placement and falls; towns, city x placement.  
Code: the first ring judges slope along the fight line only (`sim/world/terrain.gd:256-267`, `sim/world/plan.gd:363`), with no whole-footprint overhang test such as far places get (`plan.gd:767-791`). Lots then level the ground under them (`sim/world/field.gd:767-771`).  
Would tell: over many seeds, measure the ground spread under each first-ring footprint before the lot, and the step at each lot's edge; picture the worst.  
Owner: World.

#### HB-12 [U] sev 3: towns are sited from one point, so streets may run across gaps and ice
Cells: towns, city, streets, pack ice x placement.  
Code: a site is judged on one point's height and biome plus a coast ring (`sim/world/planet.gd:868-920`, `sim/world/sites.gd:172-187`), with no slope, river or rift test. Buildings are then refused one by one, and each district's street runs from its first kept building to its last (`sim/world/plan.gd:424-452`). Street paint is hidden on steep and wet ground (`render/shaders/terrain.gdshaderinc:286`); I saw no ice test there.  
Would tell: per seed, the share of each place's buildings refused and the longest building-free stretch of painted street; picture the worst.  
Owner: World.

#### HB-13 [W] sev 4: a heap's size depends on the order a block falls
Cells: towns, city x heaps and falls.  
Code: each heap's radius stops at neighbours still standing when it is laid (`sim/world/structures.gd:705-711`), so the first building a blast fells gets a small heap or none although its neighbours fall on the same tick.  
Seen as: uneven mounds in a levelled block (the same on both machines).  
Check: headless: flatten one block and list heap radius by building index.  
Owner: World.  
Second reader: stands (sev 4). `sim/world/structures.gd:705-716`: the radius is clipped by neighbours alive at that moment, and buildings fall one at a time in the blast loop (`:815-856`); under half a fighter height no heap is laid.

#### HB-14 [U] sev 3: bergs and floes under a blast or beam were not traced
Cells: pack ice x damaged ground.  
Code: small bergs are props laid on ice and water (`sim/world/ground.gd:278-283`); big ones are terrain cells, which the prop view skips (`render/core/prop_view.gd:89-90`). I did not trace what a dig does to either.  
Would tell: crater and beam a berg field, then picture it.  
Owner: World, Rendering.

#### HB-15 [U] sev 3 [off today]: plates-b ranges, rifts and small planet sizes against town placement
Cells: plates-b, planet sizes x placement.  
Code: siting has no rift or range test (HB-12). Only the per-building refusals guard it (`sim/world/plan.gd:363-377`, `:767-791`).  
Would tell: with `land.json` key `b` on, and at each offered size, count places and buildings refused per seed.  
Owner: World.

#### HB-16 [W] sev 2: a charred or burning tree is redrawn without the ground's height  
Cells: forest and any wooded ground x burnt trees.  
Code: on the tile ground a tree's height is put into its instance once, at load (`render/core/tile_field.gd:1681-1692`; the cover shader adds no ground there, `render/shaders/cover.gdshaderinc` `#ifndef TILE_GROUND`). When a tree's state changes, `render/core/tree_view.gd:104-115` rebuilds it at `y = -line * s`, with no ground. Beam variants that burn trees reach this today.  
Seen as: charred trunks buried on raised ground, or floating where the ground is below sea level.  
Check: picture of a tree-burning beam on a hill.  
Owner: Rendering.  
Second reader: this one was found by a second reader; QA opened the two files and it holds (not run).

#### HB-17 [W] sev 3: an older groove also slots a newer heap (widens HB-6)  
Cells: towns, city x heaps over slide or beam lines.  
Code: the store takes the deepest trench, scar or scorch with no regard to record order (`sim/world/store.gd:578-582`, `:629-631`, `:317`); only craters are ordered against heaps.  
Seen as: a building falling on an earlier beam or skid line gets a channel through its new mound.  
Check: carve, then lay a heap on the line; the heap's height on the line is unchanged.  
Owner: World.  
Second reader: found by a second reader; not re-checked.

### What the damage has to survive

#### SV-1 [W] sev 2: only 16 crater bowls are ever drawn on the 3D ground; every other crater is flat
Cells: Crater x Far, Caps.  
Code: the tiles carry the store's height minus ALL crater bowls (`render/core/tile_field.gd:915-919`); the vertex stage adds back at most 16, nearest the camera, bodies first (`render/core/tile_ground.gd:443-461`, `render/core/look.gd:670`, `render/shaders/tile_read.gdshaderinc:26-27,104`). The old strip rows skip store-held craters (`render/core/ground_field.gd:560-571`). Nothing else draws the 17th.  
Seen as: in a busy area or a wide view, craters beyond the nearest 16 have no hole, and they pop in and out as the camera moves. The sim still has the hole, so shots, debris and props near it disagree with the picture.  
Check: headless: dig 24 craters in view, update the tile ground, and for each centre compare (tile height + listed bowls) with the sim ground; plus a picture from high up.  
Owner: Rendering.  
Second reader: stands (sev 2). 16-slot pick `render/core/tile_ground.gd:443-461`; vertex loop `render/shaders/tile_read.gdshaderinc:102-124`; bake takes `marks - pp[3]` (`tile_field.gd:915-919`); strip rows skip store-held craters (`ground_field.gd:560-571`); strip meshes are not built with the tile ground on (`planet_view.gd:357-359`). No other drawer. Needs more than 16 craters near the view (hot spot, late match). With `flatten` on, the 17th still shows its level floor on a slope (baked, level 1 and finer), but no bowl.

#### SV-2 [W] sev 3: after a rollback the picture can keep a crater that never happened and miss the real one
Cells: Crater, crack web, merged crater x Rollback.  
Code: `tile_ground._bowls` restarts only if the store got SHORTER (`render/core/tile_ground.gd:420-437`); `RenderGroundMarks.update` the same (`render/core/ground_marks.gd:71-86`). A rollback plus re-run usually ends with the same or a larger count before the next frame, so records already "read" are never read again. The tile bake does compare the hash (`tile_field.gd:1167-1177`), and it subtracts the REAL bowls.  
Seen as (online, on a mispredicted input): a phantom bowl stays where the rolled-back blow landed, the real crater does not show, and its crack web can be built from the wrong record type.  
Check: headless: snapshot, dig A, update render, restore, dig B at another point, update; the bowl list must equal the store. `ground_scars.gd:53` shows the right test (count or hash).  
Owner: Rendering.  
Second reader: stands, weaker (new sev 3). `tile_ground.gd:423` and `ground_marks.gd:74` restart only on a shorter store; no rollback hook in `render/`. But a re-run that repeats the same dig leaves an entry identical to the real one. Corrected: online only, and only when the mispredicted input changes whether or where a blow digs does a phantom or missing bowl remain.

#### SV-3 [W] sev 3: water that filled a crater stays on the strip column when the line turns
Cells: Water in a hole x Turn.  
Code: a fight's water is `S.water`, per strip column (`sim/core/state.gd:36`, `sim/world/water.gd:63-68`); water fill is on (`data/biomes/water.json` enabled). The crater is a planet record and moves to a new column; SimSwing only PAUSES water while turning (`sim/core/swing.gd:418-446`) and never moves or clears `S.water`. The flood-held level that would sit on the record is off (`water.json` flood.enabled false).  
Seen as: after a swing, a filled crater is dry and a slab of water stands on whatever ground now lies under that column, a hillside included.  
Check: dig a coastal crater, let it fill, swing 30 degrees; every column with water must still be inside the hole's planet footprint. Also a picture.  
Owner: World with Simulation.  
Second reader: stands, weaker (new sev 3); the "seen as" is false. Sim half holds: `S.water` is per column and SimSwing only pauses it (`sim/core/swing.gd:418-455`). Picture half does not: with the tile ground on, no strip water mesh exists (`planet_view.gd:357-359`, `:470-471`), the tile sheet takes `recordWater` or sea level only (`tile_field.gd:925-926`, `water.gdshaderinc:127-143`), and flood is off (`water.json`, `fill.gd:294`). Corrected: after a swing an UNSEEN pool stays on whatever ground is under those columns, so splashes, drag and skim happen on dry-looking ground (`sim/world/water.gd:63-75`, `impact_fx.gd:198,214`); a crater below sea level is sea by the ground itself and moves correctly (`sim/core/field.gd:595-630`). See Notes.

#### SV-4 [W] sev 3: a sliding impact's paving crack shows only 8 short pieces
Cells: Slide crack x Far, Caps.  
Code: each skid tick on paving adds one crack segment record (`sim/world/contact.gd:1167-1171`, `sim/world/crater.gd:728-732`); the ground-scars table draws only the 8 nearest segments (`render/core/ground_scars.gd:106-107,155-158`, `data/render/ground-scars.json` cracks 8). The other crack shader skips slide cracks (`render/shaders/ground_cracks.gdshaderinc:322-323`).  
Seen as: a long slide across a city street leaves a crack only a few hundred units long near the camera; the rest, and every older slide, has none. It changes as the camera moves.  
Check: slide 60 ticks on paving; the drawn segments must cover the path (join a slide's segments into runs, as beam samples are).  
Owner: Rendering (or World, by joining segments).  
Second reader: stands, weaker (new sev 3). 8 nearest segments (`ground_scars.gd:178-181`, `data/render/ground-scars.json`); `gs_eval` replaces the strip's `v_crack` (`terrain.gdshaderinc:361-371`); the other shader skips them (`ground_cracks.gdshaderinc:322-323`). The trench itself is baked from every record, and crack paint is not drawn where dug more than 8 units anyway (`terrain.gdshaderinc:235,375`, crater_bands on). Corrected: the skid's groove stays full length; only the paving darkening along its edges is cut to a short patch.

#### SV-5 [W] sev 3: slide crack records crowd crater crack webs out of the 64-row mark table
Cells: Crater crack web x Far, Caps.  
Code: `RenderGroundMarks` takes the 64 nearest craters AND crack segments, with marks under a body first (`render/core/ground_marks.gd:33-34,88-109`, `render/core/look.gd:722`); the crack shader then skips every slide-crack row (`ground_cracks.gdshaderinc:322-323`). One second of paved slide is about 60 rows.  
Seen as: after a skid through town, the cracks around nearby craters disappear.  
Check: dig 10 craters, then slide past them; all 10 must still be in the table. Do not put crack rows in it.  
Owner: Rendering.  
Second reader: stands, weaker (new sev 3). Path holds: cracks are "wanted" (`ground_marks.gd:61-62`), one nearest-first table of 64, crack rows skipped by the shader. Selection is by distance from the camera point, with bodies first (`ground_marks.gd:96-113`). Corrected: on paved ground only, craters FARTHER from the view centre than the skid segments lose their crack webs; the nearest keep them.

#### SV-6 [W] sev 3: after the 400th crater (or 200th slide) every new one rebuilds the whole ground picture
Cells: Crater x Caps.  
Code: the lists drop their oldest entry (`sim/world/crater.gd:485-486`, `sim/world/slide.gd:205`); the renderer treats a changed first entry as "rebuild all" (`render/core/ground_field.gd:176-188,211-222`). The rebuild adds 400 craters, and each scans the store from record 0 to find its match (`ground_field.gd:141-142,600-615`), then walks 4,800 columns.  
Seen as: in a long match, a hitch on every further blow. The size of the hitch is an estimate (up to millions of GDScript loop steps); the path is certain.  
Check: bench `GroundField.update` with 400 craters and 5,000 store records, adding one more.  
Owner: Rendering.  
Second reader: stands, weaker (new sev 3). Path holds (`sim/world/crater.gd:46,485-486`, `slide.gd:42,205`, `ground_field.gd:176-188,598-615`). It needs more than 400 craters (or 200 slides) in one match, which nobody has shown happens; hitch size unmeasured. With ballistic shots on, only the charged shot digs (`sim/core/shots.gd:858-861`, `data/fight/shots.json` crater.kinds), so volleys do not inflate the count. Corrected: in a very long match past 400 craters, each further one rebuilds the strip rows.

#### SV-7 [W] sev 3: work that walks the whole store grows with damage
Cells: most store kinds x Caps.  
Code: after a rollback that removes a record, the store's index is rebuilt over every record on the next ground read (`sim/world/store.gd:342-357`), and the field memos are laid again; the scar table re-reads all records on every new record (`render/core/ground_scars.gd:53-57,87`); while the line turns, `_marksNear` walks all records for each fighter every 8 ticks (`sim/core/swing.gd:461-465,484-508`); a render test per new crater scans from 0 (`ground_field.gd:600-615`). Snapshots carry the store (up to 16,384 x 16 doubles, about 2 MB).  
Seen as: frame cost and rollback cost creep up through a long match. Not measured.  
Check: bench tick, rollback and frame at 0, 4,000 and 16,000 records.  
Owner: Simulation, World, Rendering.  
Second reader: stands (sev 3). Full-store loops confirmed: `ground_scars.gd:53-57,83-125`, `swing.gd:484-508`, `ground_field.gd:581-615`. Cost not measured, as the audit says.

#### SV-8 [U] sev 2: at 16,384 records new marks silently stop being permanent; unknown whether a match gets there
Cells: all store kinds x Caps.  
Code: `WorldStore._push` returns -1 at MAX (`sim/world/store.gd:44,372-375`); the caller writes the strip instead (`crater.gd:442-445,581-586,736-741`); nothing is merged or reported (KIND_MERGE is "nothing makes one yet", `store.gd:23`). At the next rest, cracks and scorch columns are overwritten from the store, so strip-only ones vanish (`swing.gd:538-547`); strip holes ride the line. One skid tick adds up to 2 records (trench + crack, no de-duplication), so 16,384 is a little over 2 minutes of summed paved skidding.  
Seen as (if reached): late-match grooves, burns and cracks move or vanish at the next turn.  
Check: log `storeN` at the end of long Pile-On and versus AI runs.  
Owner: World.

#### SV-9 [W] sev 3: the raised lip at the end of a slide is strip-only
Cells: Slide berm x Turn.  
Code: `berm` adds to `S.deform` with no store record (`sim/world/crater.gd:762-779`; callers `sim/world/slide.gd:171`, `sim/world/contact.gd:1359`); ground is field + `S.deform` (`sim/world/terrain.gd:458-460`); SimSwing never touches `S.deform`.  
Seen as: after a swing the trench has moved but its end mound has stayed behind on unmarked ground.  
Check: slide, swing, assert `S.deform` is zero away from store records (or make the berm a record).  
Owner: World.  
Second reader: stands (sev 3, low end). `crater.gd:762-779` writes `S.deform` only; callers `slide.gd:171`, `contact.gd:1359`; no `deform` write in `swing.gd`. The mound is low: 0.3 of trench depth (`slide.gd:31`), roughly 5 to 34 units against a 75-unit fighter.

#### SV-10 [W] sev 4: the crater list keeps the old strip position after a turn
Cells: Crater x Turn.  
Code: `S.craters[i].x` is a strip x that no swing updates (`ground_field.gd` header, lines 30-34, says the same). Readers that still trust it: the brawl bury's `deepen`, which adds a new store bowl at the current line's point for that x (`sim/world/crater.gd:504-525`, `sim/director/bury.gd:142`); the camera's "which side has the wreckage" (`render/camera/split_rig.gd:3034-3056`, slides too); water spray on crater rims (`render/vfx/water.gd:456,538`).  
Seen as: rarely, a buried fighter deepens a bowl that is not there; spray and camera lean react to empty ground.  
Check: dig, swing, deepen at the same x: it must find nothing.  
Owner: World, Camera, VFX.  
Second reader: stands, weaker (new sev 4). Camera reads strip x (`split_rig.gd:3034-3055`; `_place_dx` has no planet point for a crater, `cam_places.gd:104-114`); VFX rims `render/vfx/water.gd:456,538`. The `deepen` case needs a swing between the burial's own dig and its follow-up (`bury.gd:142` acts on the newest matching record). Corrected: a winner-shot lean and a rim spray can point at where a crater used to be on the line; the gameplay case is practically unreachable.

#### SV-11 [U] sev 3: the flight ceiling table ignores rubble heaps, which could split two PCs
Cells: Rubble heap x Rollback (and replay across machines).  
Code: `planetCeilAt` adds only crater rims (`sim/core/field.gd:858-899,951-964`); heap records add height (`sim/world/store.gd` heap branch in `_sum`) and are not in it. It answers "don't know" until a per-process table is warm (`field.gd:839`), and launch planning skips ground reads above it (`sim/director/launch.gd:470-487` and the flight loop). Its own note says it is only safe if it is a true upper bound.  
Seen as (if a heap tops the table's bound): a warm PC and a cold one plan a launch differently.  
Check: heap on flat ground, compare `planetCeilAt` with `groundCeilAt` and the heap top; add heaps to the rise.  
Owner: Simulation.

#### SV-12 [W] sev 3: only the 12 nearest beam burns are drawn
Cells: Scorch x Far, Caps.  
Code: burns are drawn from store runs, at most 12 runs and 6 glowing beam craters (`render/core/ground_scars.gd:155-166`, `data/render/ground-scars.json`); a run breaks after 1 s or a gap, per owner (`ground_scars.gd:91-105`).  
Seen as: in a match with many beams, older or farther burn lines lose their black scorch (the groove's shape stays) and regain it when the camera moves near.  
Check: fire 20 separate beams in view and picture it.  
Owner: Rendering.  
Second reader: stands, weaker (new sev 3). 12-run cap holds (`ground_scars.gd:173-177`, data `arcs` 12). But with crater_bands on, the scar band is not drawn on ground dug over 8 units at all (`terrain.gdshaderinc:235,416`), and the groove is drawn from every record. Corrected: with more than 12 beam runs near the view, the farther ones lose what scorch still shows (shallow edges, undug ground) and their glow.

#### SV-13 [W] sev 3: replay and handshake do not notice a change to most planet-store rules
Cells: Crater, trench, beam scar x Replay.  
Code: with `craters.json` enabled false, only `heapRecords` and `cutOnly` are folded into the data hash (`sim/world/contact.gd:163-171`); `flatten` (on), `flattenFade`, `floor`, `ceil`, `repose`, `repeats`, `settle`, `settleGrooves`, `furrow` are not, though they change the sim's ground (`sim/world/craters.gd:306-316`).  
Seen as: two builds differing in one of these are accepted, then desync; an old replay fails at a checkpoint instead of being refused.  
Check: flip each key and assert `SimReplay.dataHash` moves.  
Owner: World.  
Second reader: stands (sev 3), replay half overstated. Only `heapRecords` and `cutOnly` are folded while `enabled` is false (`contact.gd:163-171`); handshake has the data hash and world, no build id (`net/handshake.gd:229-233`). But a replay from another stamped build is refused by build id first (`sim/core/replay.gd:151-161`). Corrected: the gap is the LAN handshake, and replays only between two packages with the same build id but edited `craters.json`.

#### SV-14 [N] sev 3: the planet map shows no damage
Cells: all x Far (map).  
Code: `ui/widgets/ui_planet_map.gd` keeps and draws flight trails and marks only (header lines 7-11; `feed`, `sample`, `draw`); it reads no store, building or crater data.  
Seen as: by default the small globe and the end-of-match card never show what was destroyed.  
Check: design call first; then a picture.  
Owner: UI.

#### SV-15 [W] sev 4: the coarsest tiles carry no grooves or heaps
Cells: Trench, beam scar, heap x Far.  
Code: marks are baked only at tile level 1 and finer (`render/core/tile_field.gd:729`).  
Seen as: from far enough out, grooves, heaps and levelled floors are absent and appear as you come in. How far that is was not traced.  
Check: pictures of one marked spot at rising camera distance.  
Owner: Rendering.  
Second reader: stands, weaker (new sev 4). `tile_field.gd:729` confirmed (no marks at level 0). Level 0 is 3 tiles a face edge of 25 cells (`tile_field.gd:14,16,298`), about 500 units a node at medium, where a 64-unit groove could not show anyway. Level floors and large heaps are what could pop. Where level 0 is used was not traced by either of us.

#### SV-16 [U] sev 2: a slide trench may be too narrow for the ground mesh to show
Cells: Slide trench x Far (and near).  
Code: the store trench's half width is one column, 32 units (`sim/world/crater.gd:741`, `sim/core/constants.gd:20`); the tiles sample it at node points, and finest-level spacing is about that or coarser.  
Seen as (to confirm): a skid groove that is dashed, jagged or invisible.  
Check: picture of a long skid on plains, close and mid distance.  
Owner: Rendering with World.

#### SV-17 [W] sev 2: after a turn, the trees you hit and the trees you see are different trees
Cells: Felled / burnt tree x Turn.  
Code: the sim has no planet position for a tree: blows and running bodies (and fire, off today) test `S.trees[i].x` as a strip x (`sim/world/crater.gd:475-477`, `sim/world/contact.gd:1522-1525`, `sim/world/fire.gd:152-163`), and SimSwing poses buildings but not trees (`sim/core/swing.gd`, no tree handling). The view draws each tree at its opening place and turns it with the planet (`render/core/tile_ground.gd:222-231,591-592`, `planet._tree_mat` in the world materials; `render/shaders/bend.gdshaderinc:79-101`).  
Seen as (from reading; no picture taken): after a swing, a blast through the forest in front of you fells nothing you can see, while trees somewhere else on the planet fall; a fighter is slowed by trees that are not there.  
Check: fell trees, swing 45 degrees, blow at a drawn tree's foot: that tree must be the one that dies. Also a before/after picture.  
Owner: World with Simulation (give trees planet poses, as buildings have).  
Second reader: stands (sev 2). No tree handling in `swing.gd`; the calm turn that would re-lay trees is off on field worlds (`planet_world.gd:823`); sim blows use strip `t.x` (`crater.gd:475-477`, `contact.gd:1522-1525`); the tree material is turned with the planet from the opening line (`tile_ground.gd:220-231,587`, `tree_view.gd:49,100`). Applies only after the line has turned, near forest.

#### SV-18 [N] sev 3: there is no join-in-progress or state transfer
Cells: all x Join.  
Code: a spectator takes confirmed inputs from the first tick and re-runs the match (`net/spectator.gd:49-66,112-128`); a leaver's slot goes to the AI (`net/session.gd:19-25`). Nothing serialises `S.store` or the strip arrays for sending (`net/snapshot.gd` copies objects in memory only). No product code creates a `NetSpectator` (only `net/loopback.gd`).  
Seen as: damage is safe for a from-the-start viewer (deterministic re-run, cost = the whole match re-simulated). A true late join or rejoin cannot be done today.  
Check: when built, hash-compare the joiner against the host.  
Owner: Netcode.

#### SV-19 [W] sev 3, main only: with heap records off, rubble rides the line
Cells: Rubble heap x Turn (main's data; Orb's copy has the trial row on and is right).  
Code: `sim/world/structures.gd:675,736-763` writes `S.deform`/`S.rubble` when the switch is off.  
Owner: World (turn the row on).  
Second reader: stands (sev 3, main only). `structures.gd:676-679` takes the record path only with the switch on; otherwise strip rows. Orb's copy has `heap_records` on.

#### SV-20 [W] sev 3 [off today]: repeat-blow merging would draw the old and new bowl together
Cells: Merged crater x Far.  
Code: `tile_ground._bowls` adds every crater record, superseded ones included (`render/core/tile_ground.gd:426-430`), while the tiles subtract only live ones (`store.gd` `_sum` skips superseded). `craters.json` globe.repeats is 0 today.  
Check: repeats on, two blows on one spot, one listed bowl.  
Owner: Rendering.  
Second reader: stands (sev 3, off today). `tile_ground.gd:426-430` takes every `KIND_CRATER` with no `superseded` test, unlike `ground_marks.gd:100`.

#### SV-21 [W] sev 3: a fight's own water is never drawn on the tile ground  
Cells: any wet ground the fight fills x far and near.  
Code: the tile sheet takes record water (sea, lakes, rivers) or sea level (`render/core/tile_field.gd:925-926`); no strip water mesh is built with the tile ground on (`render/core/planet_view.gd:357-359`). The fill rules open only on strip marks (`sim/world/fill.gd:329-336`), which stored craters do not write, so today little is filled this way.  
Seen as: splashes, drag and skims on dry-looking ground, wherever the fight's own water lies. It becomes plain as soon as CR-6 is fixed.  
Check: picture of a deep hole that holds fight water above sea level.  
Owner: Rendering, with World.  
Second reader: found by a second reader. QA read the files and narrowed it: stored craters do not open a fill today.

Also from the second reader, online only and minor: a rollback that re-runs a dig can make the picture rebuild in full once, without any 400-crater wait.

## Handled well

**Craters, overlaps, meteor landings, water in holes**

- Craters are planet points, so they stay put through a turn and across the seam and face edges: `crater.gd:314-321`, `store.gd:189-195`, `:587-590`; drawn by chord distance, `tile_read.gdshaderinc:104-105`.
- Energy to size is one path per source, capped: `crater.gd:88-118`, `:373-377`; with the power model, tier enters impacts through speed only, `:88-94`.
- No shafts: depth is held to 0.26 of the radius less the relief: `crater.gd:402-406`, `globe.gd:76-79`; summed bowls are held at the floor, `store.gd:317-321`.
- Wall settling widens and shallows a bowl, volume kept: `globe.gd:121-131` (it does not see the natural slope; see CR-8).
- A small crater in a big one, and a big one over a small one, both add; with `cutOnly` a newer rim is not laid in an older bowl: `store.gd:596-601`.
- The buried fighter sits on the real floor, including on a refused dig: `crater.gd:261-271`, `contact.gd:1286-1311`.
- Sea-bed craters take on their water at once and draw wet (the tile already has sea): `field.gd:630`, `tile_field.gd:989-990`.
- A new bowl opens under a standing body at once, and bowls under bodies are preferred: `tile_ground.gd:430-449`, `:460-471`.
- Dug ground shows layers by biome, keyed to the planet (Orb's row): `render/core/crater_bands.gd:46-94`, `data/render/crater-bands.json`.

**Trenches, beam scars, scorch and fire, cracks**

- Scorch, craters, slide trenches and cracks are planet-point records, so they survive swings and have no seam or face break in height (`store.gd:191-192, 666, 726-738, 784-788`).
- Grooves never sum into shafts; repeat samples are deduplicated (`store.gd:317-321, 726-738`; `crater.gd:600-604`).
- Strip reads and writes use shortest-arc and modulo math (`crater.gd:720-725`, `ground_field.gd:525-530`, `fire.gd:132`).
- Drawn scars, cracks and bands are keyed to the planet, never the camera (`ground_scars.gdshaderinc`, `ground_cracks.gdshaderinc` `gc_frame`, `crater_bands.gdshaderinc` `cb_jitter`).
- The sight-line marks cache handles superseded records and rollback (`line_marks.gd:71-87`).
- Planet sizes: records and scar arcs use the planet's radius (`ground_scars.gd:82-83`); offered sizes are long enough for the longest beam run.
- A beam on sea ice or snow cuts its groove in that biome's own layer tones.

**Heaps, building falls, buildings and props, placement**

- A felled building's heap is a planet record and stays put through turns: `sim/world/structures.gd:698-720`.
- A later crater removes the part of a heap inside its lip; overlapping heaps take the tallest, not the sum: `sim/world/store.gd:402-411`.
- Heaps stop short of standing neighbours and are smaller inside a fresh bowl: `sim/world/structures.gd:705-717`.
- No building goes in the sea, on ice sheet or sea ice, or on peaks: `sim/world/plan.gd:372`, `:534`, `:566`.
- Far places refuse lake or river water, drowned corners and steep overhangs: `sim/world/plan.gd:767-791`.
- Spill lakes are drawn down under first-ring buildings: `sim/world/waterrec.gd:361-371`.
- A district crossing the wrap seam stays one street span: `sim/world/plan.gd:434-452`.
- Streets are not painted on water, dug ground or steep ground: `render/shaders/terrain.gdshaderinc:286`.
- Trees are laid only on dry ground and never in a town or city: `sim/world/ground.gd:240-265`.

**What the damage has to survive**

- Craters, trenches, scorch, cracks, heaps are planet-point records that survive turns and laps (`sim/world/store.gd:1-16`; `crater.gd:581-586,728-741`).
- Strip cracks and scorch are re-laid from the store during and after a turn (`sim/core/swing.gd:461-548`).
- Snapshot copies the whole state by reflection, store and strip arrays included (`net/snapshot.gd:249-272`).
- Store count and hash are in the state hash and the desync digest, with the strip arrays (`sim/core/hash.gd:324`; `net/desync.gd:24,154-166`).
- Sim-side store caches key on count and hash, so a restored state rebuilds them (`store.gd:342-357`; `field.gd:366-397`).
- Tile bake and scar table follow rollbacks by hash (`tile_field.gd:1167-1177`; `ground_scars.gd:53`).
- Buildings are posed from planet points, so wrecks turn with the planet (`sim/core/state.gd:68-71`).
- The swing and ground data are in the replay hash for generation 3 (`sim/core/replay.gd:297-301`).

## Not reached, by reader

**CR**

- Beam scorch grooves, strike craters and slide trenches as their own shapes (only where they meet water).
- The far land beyond the tiles, the planet map, and the old strip ground (`--notiles`).
- Rubble heaps over craters, buildings' collapse into them, and trees or props drawing after a turn beyond CR-17.
- Snapshot size, record cap behaviour at 16,384 (not traced past `store.gd:157-160`), replay data hash.
- Nothing was run: CR-1 to CR-5 are the ones to confirm first with a short gen 3 headless probe and two pictures.

**TR**

- Nothing was run or pictured; TR-7's and TR-18's visibility need pictures.
- `beam_seg.gd`'s segment sampling (whether a fast stream leaves gaps in scorch) and the VFX slide dust in detail.
- The UI planet map, `far_land`/far tiles' treatment of marks, and `waterrec.gd` river behaviour beyond what TR-3 covers.
- Ground-depth pattern rows other than as they carry cracks.

**HB**

- Collapse pose internals (`data/render/collapse.json` and its view), wreck shapes and throwable wrecks (`sim/world/wrecks.gd`), building interiors.
- Props in full (`render/core/prop_view.gd`, `data/biomes/props.json`), lake planning, far-land and planet-map drawing of damage and towns, coplanar walls across the seam, civilians moving over damaged ground.
- The seam, cube-face and planet-size cells marked R rest on records being held at planet points; no seam case was walked through.
- No run and no picture: how often each finding happens is not measured.

**SV**

- Nothing was run; every "Seen as" is from reading.
- Two-rings (2v2 split) handling of strip marks beyond the array swap (`sim/core/rings.gd:95-140`).
- Far buildings' picture (`render/core/far_land.gd`, building views) and building holes/collapse effects across a turn (VFX destruction is off in the live build).
- Depth-row (`S.deformZ`) damage: depth is not on in the rows I checked.
- Exact distances at which each tile level is used; behaviour at tiny and small planet sizes.
