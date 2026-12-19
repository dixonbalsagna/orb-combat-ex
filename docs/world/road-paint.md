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

## The sim's depth reads: checked, and not the fault I first said

My first report said that after a turn a brawl's drift could carry a body into a building. **A probe says it does not.** These reads (`WorldLanes.avenueAt`, `depthRoom`, `home`) run only with depth on (`S.depthOn`, from `data/combat/depth.json`, `enabled: false`; no trial switch turns it on), so no game reaches them today. With depth forced on ([runs/road-paint/depth_probe.gd](runs/road-paint/depth_probe.gd), medium planet, seeds 7, 11 and 23, 1,100 to 1,400 spots each in the districts):

| Seed, turn | Answer holds a depth inside a building | Body left inside after moving there | Clear band answered as less |
| :--- | :--- | :--- | :--- |
| 7: none / 30° / 90° | 176 / 109 / 148 | 23 / 0 / 0 | 51 / 270 / 170 |
| 11: none / 30° / 90° | 93 / 59 / 36 | 0 / 0 / 0 | 97 / 87 / 29 |
| 23: none / 30° / 90° | 93 / 138 / 101 | 0 / 0 / 0 | 46 / 353 / 398 |

- **No body ends up inside a building.** The contact rule (`SimFighter.contact`) stops it at the face, and it already sweeps the streets once the line has turned. A later run on small planets with a town on the seam (seeds 27 and 40) did leave some bodies clipping a face after a turn, 4 to 15 spots of about 700, by 1 to 15 units of the body's 37.5 half-width; the centre stayed outside every time.
- **The table's clear answers are wrong as often with no turn as after one.** Neighbouring places' stretches of the line overlap, so one district's cross street can have another district's building in it. The contact rule catches that too.
- **A clear depth is refused more often after a turn on two seeds of three.** `depthRoom` counts a roof by position along the line only, whatever its depth, so more buildings can hold a body to a street. A body moves less than it could; nothing passes through anything.

So there is nothing to fix now. When depth is switched on, `depthRoom` should answer from the footprints as they stand, along and across, and not from the streets and cross streets. That is one function in `sim/world/lanes.gd`, and it belongs in that window.

## Fix

1. **Paint the roads where they were laid (recommended).** Every district is laid on one great circle: the line at the lay. The shader keeps that line, takes each pixel's planet position (the tile ground already passes it, `v_q`), works out its place along and across **that** line, and paints from the table as now. Roads then stay under their buildings through any turn, nothing needs re-sending during one, and nothing in the sim or a golden moves. World's part: keep the laid line beside the lane table where the planet builds it (the match's start and the calm turn) (seven numbers, derived, not hashed) and give Rendering a read for it. I'd park that; the shader part is Rendering's.
2. **Stopgap:** send no streets once the line has swung (`SimField.swung()`), one line in Rendering. No road on a hill, but none in a city after the first turn either.
