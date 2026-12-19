# Roads that appear on open ground, and the road along the heading (World, 2026-12-18)

The EP's brief from Orb's playtest of a6e1b168 ([orb-playtest-2026-12-18.md](../ep/reviews/orb-playtest-2026-12-18.md)). Rendering leads the drawing. Read on 41ad68fa4. No code or data changed.

## The answer

**The road paint is laid out along the fight's line, and nothing moves it when the line turns.** After a turn the same stretches of the line lie over different country, and the paint goes with the line: median dashes and sidewalk on hills, running exactly the way you are heading. No crater, slide or deform makes a road.

## How roads are stored and drawn

- **There is no road layer and no per-column road class.** Roads are not ground data at all.
- World keeps a small lane table, `S.lanes` (`sim/world/lanes.gd`; numbers in `data/biomes/lanes.json`): the streets as bands in depth, each district's interval **along the line** (`x0`, `x1`), and the cross streets' intervals.
- It is written when settlements are laid: at the match's start (`planet_world.gd` on a planet, `terrain.gd` for the hand-made arena) and at a calm-moment turn (`epoch.gd`). Those are the only writes.
- The ground shader paints from it (`render/shaders/ground.gdshaderinc`: `street_weight`, `street_paint`, `block_paint`): any ground pixel whose position along the line falls in a district's interval and whose depth falls in a street band is painted road, kerb or sidewalk, whatever is there. It skips only steep slopes and the sea bed.

**The turn that breaks it** is the turntable (`sim/core/swing.gd`): the course changing under a rest, a launch, a chase, a form or a brawl. It turns `S.frame`, the line. Buildings are fixed to the planet and are re-posed; `S.lanes` is not touched. The calm-moment turn is not the problem: it lays the lanes afresh and every pane rebuilds.

## What I measured

[runs/road-paint/probe.gd](runs/road-paint/probe.gd): medium and small planets, three seeds each. It turns the line as the turntable does (about the first fighter's place) and asks what lies under the painted stretches, on the three streets, dry ground only. The figure is the share of painted points with **no building within 1,500 units** (20 body heights). It is a floor on the wrong paint: paint near a building can be wrong too.

| Planet, seed | No turn | 15° | 45° | 90° | 180° |
| :--- | :--- | :--- | :--- | :--- | :--- |
| medium 7 | 0% | 49% | 19% | 35% | 40% |
| medium 11 | 0% | 2% | 45% | 71% | 10% |
| medium 23 | 0% | 8% | 45% | 19% | 39% |
| small 7 | 0% | 0% | 39% | 62% | 52% |
| small 11 | 0% | 5% | 65% | 29% | 31% |
| small 23 | 0% | 14% | 26% | 31% | 31% |

The bare points are on mountains, plains, forest and desert. At the start, paint covers 21 to 34% of the line, and the longest unbroken stretch is 3,600 to 10,800 units (48 to 144 body heights).

## Orb's three observations

1. **"Roads are buried under the dirt, like I was digging up roads."** The paint is already there on the turned ground. A crater's bowl is coloured as earth over the paint, so road shows round a hole of dirt. Nothing is being created: `S.lanes` is not written by a crater, a slide or a deform, and the ground's surface class (`WorldContact`, which does call city ground `paving`) comes from the biome, not from the lane table.
2. **"The direction I was heading was aligned with a long road."** It always will be: the paint is in the line's own coordinates, so after any turn a painted stretch runs exactly along the heading. **Not by design.** At the start of a match it is by design that a city's streets run along the fight's line (every district is laid on it, so a fight runs down a street). There is no road network between places. Over the sea the paint is left off, and it comes back on the far shore.
3. **Flutter during a turn** (Rendering's lead). The paint holds still in line coordinates while the ground and the buildings move under it. That is very likely part of it in a city. I have not checked the other ground patterns.

## The same fault in the sim

The depth rules read the same table by position along the line: `WorldLanes.avenueAt`, `depthRoom` and `home` (a brawl's drift in depth and its ease back, `sim/director/brawl.gd`). After a turn, a cross street they think is clear can have a building in it, so a body can drift into a footprint, and a real gap can be refused. I read this from the code; I have not seen it happen or probed it.

## Fix

1. **Paint the roads where they were laid (recommended).** Every district is laid on one great circle: the line at the lay. The shader keeps that line, takes each pixel's planet position (the tile ground already passes it, `v_q`), works out its place along and across **that** line, and paints from the table as now. Roads then stay under their buildings through any turn, nothing needs re-sending during one, and nothing in the sim or a golden moves. World's part: keep the laid line beside the lane table where the planet builds it (the match's start and the calm turn) (seven numbers, derived, not hashed) and give Rendering a read for it. I'd park that; the shader part is Rendering's.
2. **Stopgap:** send no streets once the line has swung (`SimField.swung()`), one line in Rendering. No road on a hill, but none in a city after the first turn either.

For the sim's depth rules, the same mapping would go into `avenueAt` (strip position to the laid line). It changes play in matches with a turn and a brawl in a city, so it moves those runs; it is a separate park, after the picture, if the EP wants it.
