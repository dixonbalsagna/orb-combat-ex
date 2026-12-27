# Rivers for gen 2 (World, 2026-10-23 design; built as window 14, 2026-10-26)

**Built.** `sim/world/rivers.gd` (`WorldRivers`), `data/biomes/rivers.json` (**`enabled: false`**: off, a planet and a match are as they were, bit for bit), `sim/world/tools/rivers_check.gd`, parked in `docs/world/pending/rivers/`. It is the design below, with these changes and numbers:
- The flow field is routed on the climate grid as designed: a priority flood from the sea, then each cell the flood did not raise drains down its *steepest* way (the first cut, the flood's own receivers, drew straight diagonal lines; steepest descent follows the valleys), runoff added up downstream. Runoff is the carried moisture over a dry line (0.2) on land that is not frozen. About 4 to 5% of the land cells are river cells at `flow.river` 6 (a planet's flow field is 100 ms, a step of the planet job like the climate grid; `WorldPlanet.makeJob`'s budget is told).
- A ring's crossings are found by geometry (the segment from a river cell's centre to its receiver's against the ring's circle), snapped to the lowest ground within 14 columns of the crossing on the ring's own ground, widened by flow (5 to 24 columns), cut into the ground with a taper, and planted as a lake-format entry with a fifth element (the flow): so refill, the calm turn's carry, the trees' exclusion and water v2's fill all work as they do for a lake. Row 13's spacing is a greedy keep of the strongest crossing in any 3,000 units.
- A river is at most 70 units deep (the data refuses 100, the depth that hides a fighter), so it is never sea to a rule and always waded.
- Proof: 6 of 12 test rings (4 planets, 3 touch-downs) have a river, at most 2 on one; every one holds its water flat at its level in a channel of the data's width; no two within 3,000 units; no tree in one; a match with rivers is the same twice and the switch off is the plain match; a crater dug in a bed leaves the surface flat; after a calm turn every lake and river of the new ring lies flat. The flow field: every land cell drains to the sea, flow never falls downstream, same twice.
- Cost: the flow field 100 ms once a planet (in the job); a match start with rivers on, flow field included, was 103 ms on average over 12 rings in the check (the ring's own part was not timed apart).
- `planet_map.gd --rivers` draws the river cells (blue) on the height and fine pictures.

---

Written during the EP's quiet window (no Godot run). Nothing here is built. Inputs: Research's round-2 C (`docs/research/planet-gen.md` sections 2 and 5, `research/planet-gen/gen/erosion.mjs`), Game Design's 23b row 13 (crossings closer than 640 units merge into one span; at most one span in any 3,000 units; lakes and rivers follow the sea's rules: launches skim or sink, shallow water is waded), window 5's lakes, window 10's water v2.

## The idea in one paragraph

Route the rain over the grid gen 2 already makes. The climate grid (192 by 96 cells, about 800 units a cell, equal-area) already holds the ground's height and the carried moisture of every cell, so a river router costs no new ground reads: fill the depressions from the sea inward, send each cell to its lowest neighbour, add up the rain downstream, and a cell with enough flow is a river. A fight ring is a great circle through the planet; where it crosses a river's line, the ring's own ground (already known) says where the valley floor is, so the river is *snapped to the valley floor* and planted there as a narrow channel: the ring's bed is cut, the channel is filled with a flat water surface exactly as a window 5 lake is. The sim needs no new water machinery: a river span is a lake that is narrow, shallow and authorised by the drainage.

## Why not Research's whole C

Research's C builds its own 64 to 128 cell grid per face with 4 erosion passes and curves along the valleys. That is 1 to 5 s of GDScript (unmeasured; its routing and heap loops were not timed in GDScript) on top of gen 2's second, and what it buys that we need is only where a river crosses a ring. The ring is 32-unit columns; a river's curve inside an 800-unit cell is below what a ring can show. The erosion carve (valleys) is optional and nothing in the fights needs it. So: take C's *routing* idea (priority flood, steepest descent, accumulate), run it on the climate grid's cells, and leave the carve and the curves out. If Orb wants the map to show rivers as ribbons (far land, the planet picture), that is Rendering reading the same flow field, drawn with C's curve code later; it does not change the sim.

## What is built, step by step (windows, each parked behind a switch `data/biomes/rivers.json`, off)

**R1: the flow field.** After the grid's moisture carry, one more job step: priority flood from the sea (cells below 0 are the sea), receivers, rain accumulated downstream (rain per cell from the grid's carried moisture and the orographic term the climate already computes), a cell with flow over `riverFlow` is a river cell. Cost: 18,432 cells; JS-class work, an estimated 50 to 150 ms in GDScript, stepped like the grid (budget units of cells), carried on the planet (`P.flow`, a Float32 per cell and a receiver per cell). Frozen rivers: no river on an ice sheet or a snowcap (Research's rule), none on `desert` unless the flow is large (exotic river through a desert: a design call). A map tool overlay (`planet_map.gd --rivers`) to look at them against Research's compare images before anything else is built. Check: every river cell reaches the sea or a lake (no dead ends); flow is monotone downstream; the same twice.

**R2: crossings of a ring.** For a ring (a great circle sampled at 32-unit columns), find the river cells it passes through, and for each crossing the position along the ring of the river's line: the segment from a river cell's centre to its receiver's. Then *snap*: slide each crossing to the lowest ground column within the cell's reach (about 400 units each way) that is a local minimum of the ring's height; a crossing with no valley floor in reach (the ring crosses the river on a rise: the river is out of the ring's valley) is dropped. Rules from Game Design row 13: spans closer than 640 units merge into one (the bigger flow's), and of what remains at most one span in any 3,000 units (the greatest flow stays). A river that runs along the ring (a comb of crossings, Research's seed 23: 9 crossings, the closest 2 columns apart) is exactly the case the merge rule covers. Pure functions of the ring's ground and the flow field; no draw.

**R3: the span as water.** A span has a width, a depth and a level:
- width in columns from the flow, `4 + 3 * sqrt(flow / riverFlow)`, capped at 24 (about 130 to 770 units): Research's real widths (14 to 40 units a half-width) are a line at ring scale, below one column. The fight scale needs a stream a fighter reads as a stream; this is a data number.
- depth `riverDepth0 + riverDepth1 * sqrt(flow / riverFlow)`, capped below `HIDE_MIN_DEPTH` (100): a river is always waded (water v2's wade rule, below 75: no drag, no sink, a splash and a look), never deep enough to hide in or to sink a launch. A river that Game Design wants deep enough to skim is a number; row 13 says follow the sea's rules, which depth decides.
- level: the mean of the two banks' heights less a freeboard; the surface is flat across the span (as a lake), the bed cut to level minus depth with a taper over the outer fifth, so a bank never has a step.
- planted at the match's start by `WorldLakes.apply`'s own path: rivers are entries in `S.planetRing["lakes"]` with a `kind` field, so `refill`, the calm turn's carry (`onlyKept` / `onlyNew`), the tree exclusion (`dryTrees`), the dug-bed refill and water v2's fill (a river is "water already standing", so a hole dug beside it fills to its level: nothing new) all work unchanged. The hash carries the rivers' data only while the switch is on.

**R4: the look and the cue.** Rendering draws the water from `S.water` as it does a lake; the planet picture and the far land can draw the flow field as ribbons from the same data (World gives the cells and their flow; the drawing is Rendering's). Audio and VFX get no new event: a river is the existing wading and splash.

## Numbers I would start from (all data)

`riverFlow` 60 (Research's), width 4 + 3*sqrt, depth 20 + 10*sqrt capped 90, freeboard 6, taper a fifth of the width, merge 640, spacing 3,000 (row 13). To be tuned by eye on the maps and by counting: Research's rings cross 6 to 27 rivers on a planet-wide ring, which row 13's rules cut to about one a 3,000 units, so a 4,800-column (153,600 unit) ring may hold up to 50, usually 6 to 12 after merging; a *match's* ring (2,400 columns, 76,800 units) a handful. That is a lot of water in a match, so the switch will need a density knob (`maxPerRing`).

## Questions

For Game Design (row 13 follow-ups): (a) is a river span a fight's *scenery* only, or does it get a behavior beyond the wade (a current that carries a body along the ring, a bridge, a ford)? I assume scenery. (b) the width: a stream a fighter can step across, or one that fills a screen? I assume 4 to 24 columns. (c) may a river cross a city or town? Lakes keep a 10-column margin from a settlement; I assume the same, the river is dropped or moved to the next valley.

For Orb: whether rivers are wanted at all in the first gen 2 flip, or after the planet picture ships (they are the one thing in gen 2 that only exists to look right).

## Not in this design

Erosion carving, deltas and floodplains, tides, a river that changes course in a fight (water v2's fill is the only water that moves), and any ring-length river (a river along the ring is merged to one span by the rules).

## How many rivers a planet gets (21 December, from the code and data; nothing run)

**Today: none.** `rivers.json` is `enabled: false`, for gen 2 and gen 3 alike. No planet dial turns rivers on: the water dial moves only how much is sea.

**With the switch on,** every cell whose added-up runoff passes `flow.river` is river: measured in October at 4 to 5% of land cells on gen 2 planets, so a great many short streams. 6 of 12 test rings crossed one, at most 2 on a ring. **How many separate rivers that makes on a planet has never been counted.** A threshold also gives a dry planet none and a wet one very many.

**For a few big ones on every planet, choose by count, not by threshold** (not built):

1. Take the river mouths (a cell draining into the sea) in order of flow; keep the largest `majorCount`, 3 to 5, far enough apart to be different rivers.
2. From each, walk upstream by the largest inflow until the flow falls below a share of the mouth's. Those cells are the rivers; no other cell is.
3. Widen them: 5 to 24 columns today (160 to 768 units, 2 to 10 body heights), toward 48 at the mouth. They stay at most 70 units deep, so always waded.
4. A "Rivers" setting, if wanted, is the count: none 0, few 2, some 4, many 8.

All of it is in World's `rivers.gd` and `waterrec.gd`, pure and drawn from nothing, so the same on every PC. **Before any river is switched on for gen 3** the faults in `planet-with-bones.md` section 2 (row C: rivers through towns, trees cleared in the wrong place, buildings with their feet in the bed) have to be fixed.

## Big rivers on gen 3, routed from high ground to the sea (parked off; 23 December)

`rivers.json` `major`, read only with `enabled` on and only on gen 3. Gen 2 keeps the threshold rivers. It replaces the first try (rivers chosen by their drainage), whose heads stood 2.6 body heights (bh) above the sea.

**The rules** (the EP's and Orb's):

| Rule | How it is met |
| --- | --- |
| A visible source | A head stands at least 30 bh above the sea, and is the river's highest point. A planet that would get fewer than two rivers that way goes down to 20. Colder than `glacierT`: a glacier, painted (below). Otherwise a lake, and only where ground rises over it in at least 5 of 16 ways within 18 bh |
| Never uphill | One water level laid from source to sea, never rising. A fall over 2 bh between sections is eased where the cut allows; the rest is a waterfall |
| Reaches a sea | It ends in a sea of at least 100 climate cells |
| No dry point | In the channel the ground is the river's own bed, whatever lay there |
| Banks hold it | Beside the water the ground is raised over a dip (at most 1 bh planned) or cut back into a hillside (at most 5 bh) |
| Never at a place | The route and the course keep clear of every town, city, volcano and ice cap |
| It winds | Fitted into the valleys, then given gentle bends in hills and wide ones on the flat. A turn over 18 degrees between sections is eased before the levels and banks are worked, and what bend is left is laid on a curve |
| A soft mouth | It runs on up to 36 bh, turning to the lowest water, spreading and shallowing until the sea is deeper than its bed or the depth is gone. Where a place leaves no way out, its own last sections shallow instead |
| Depth | 1 bh at a head to 3 at the sea, 2.7 in a source lake, never over 5. Width 3 bh to 12, a source lake 14 |

**How it is worked** (`sim/world/rivercourse.gd`). One search of the climate grid from the sea inward finds every cell's way down. Heads are taken from the highest ground, two glaciers and two lakes where the planet has both, heads at least 160 bh apart. Each course is then fitted to the real ground. It is worked **once, where the planet is made**, sliced with the rest of the planet's job, and kept with it in the planet cache. A match reads it back.

**Glaciers** (`sim/world/glacier.gd`, `rivers.json` `major.ice`). A cold source is under a glacier: painted ground, the ice sheet the game already draws and skates on. Nothing is built, grown or started on it, and no height changes.

- It lies down the river's own valley from the source to a snout up to 30 bh away. **The water starts at the snout**, still 30 bh or more above the sea, with a river of 40 bh or more left below it.
- Above the source it climbs on up the valley, up to 20 bh, to the basin it gathers in.
- A short foot lies along the first 3 bh of water, with ice either side.
- It keeps off towns, cities and volcanoes. A lake's source has none.
- It is laid once from the planet's courses, the first time the ground is read. The nodes and the baked field are untouched, so switching it off leaves no trace.

**Near-river starts** (`starts.json` `river`, `sim/world/starts.gd`). Where a planet has rivers, some matches open beside one.

- The start search also tries points beside each river, on both sides, with the fight's line across the water or along it. A spot passes every rule any other start passes, and neither fighter stands in the river or on its bank. Along the water is often the one that passes: a line across a river's valley can make the match fill that valley as a lake.
- A spot within 36 bh of the water is marked. `share` (0.45) is how often a dealt match opens on a marked spot, where the dealt kind of ground has one. Every kind the planet offered before it still offers.
- Nine of twelve planets have a marked spot; 1, 2 and 6 have none. A river side is mostly refused for a town or a lake by it (counted on planets 4 and 7).

**How often a fight meets a river** in its first minute (AI against AI, a fighter within 20 bh of the water; 12 planets, the first fight and four dealt starts each; measured 23 December):

| Starts | First fights | Dealt starts | Together |
| --- | --- | --- | --- |
| Without near-river starts | 1 of 12 | 7 of 48 | 8 of 60 (13%) |
| With them | 1 of 12 | 14 of 48 | 15 of 60 (25%) |

A sample of 60 is good to about 6 points either way. At a share of 0.75 it was 18 to 20 of 60 (30 to 33%).

**Cost, on the development machine** (planets 7, 4, 5 and 9, everything on, planet cache cold):

| | Rivers off | Rivers on |
| --- | --- | --- |
| Planet load | 3.3 to 3.8 s | 4.1 to 5.2 s |
| Longest slice of the load | 24 to 26 ms (one outlier of 263) | 63 to 137 ms |
| Match start | 2.8 to 4.5 s | 2.9 to 4.6 s |
| Start search, for a planet with no baked starts | 15 to 19 s of work | 18 to 24 s |

Timed before the bends were eased. The run with the easing in was on a loaded machine, so it isn't a cost measure. In it the longest slice with rivers on was 83 to 235 ms against 22 to 27 ms off, so that hitch wants timing again.

The start search runs about 4 ms a frame behind the menu, so 18 to 24 s of work is about 70 to 100 s on the menu at 60 frames a second; the kinds show as they are found. Tick: no change.

**Numbers.** Twelve planets: 48 rivers (30 from glaciers, 18 from lakes), four on every one, 175 bh long in the middle. The biggest single drop is 9.5 bh. The longest stretch turning under 5 degrees is 20 bh.

**Wetter planets** (water dial +2, seeds 104, 163, 19, 72, 162, 120) get 3, 2, 2, 0, 3 and 2. They have little ground over 30 bh. Going down to 20 gives 19 and 120 their second river; 72 has no head that makes a course.

**Not done, or known.**
- A glacier is flat paint on the ground: no raised tongue, ice cliff or crevasse.
- No fall over 4 bh in one section or in two together (`major.dropMost`): the water upstream is cut down as far as `major.gorge` allows, and a course that would need more is refused. Nothing draws a fall as a fall.
- The baked starts go stale with rivers on: they have to be baked again at landing, and the search keeps a first fight's start off a river.
- The tile ground draws the part of a crater's pool inside the channel only; the part outside needs `planet-water/grant-rendering.patch`, asked as `floodOn() or riverFill(S)`.
- Water doesn't flow down a dug trench from far off.
- Making the courses still has one slice of about 0.15 s on the loading bar.
- A faint edge can show where a mouth's bed meets deeper sea.

**Lines for others.** Rendering: river surfaces that slope and fall; the far map now marks the courses (`sim/world/farmap.gd`). Simulation: the records go into `S.fieldRecs`; a granted change in `sim/core/planet_load.gd` counts the courses in the loading total, so the bar no longer rests near the end.

**Checks:** `sim/world/tools/glacier_check.gd` (eight planets: ice on every cold source and down to the water, the tongue whole, off every place, no height moved, gone when off, with three controls); `sim/world/tools/river_starts_check.gd` (marked spots, kinds kept, the water on the line, neither in the river, with a control); `sim/world/tools/major_rivers_check.gd`: twelve planets, six wetter and two cold and two hot, every rule read on the real ground, each with a river spoiled on purpose that must fail it; then the line's water, a hole in a bed, the cache, and that the switch off moves nothing.
