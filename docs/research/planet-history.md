# Ground that follows from the planet's history

Research, 22 December 2026, for the Executive Producer and World. The question: what does the game's planet lack, so that what is under a fighter's feet follows from how the planet was made?

**The answer: the reasons are already worked out, and thrown away.** For every piece of ground, the game works out whether plates collide or pull apart there. It uses that for the height and then drops it. Keep it, and the rock can follow from the same history as the mountains, for almost nothing. My plates, ported in October and switched off (`sim/world/plateb.gd`), know more: volcanoes, worn ranges, old shorelines.

![One planet from orbit, from the air and in six craters](../../research/planet-gen/img/history.png)

Counted on six planets with those plates on: one flight round the planet crosses 6 or 7 kinds of rock on land and changes rock 13 to 19 times. One kind lasts about 2,800 units (37 body heights) in the middle case. Today nothing lies under the surface.

## Topic by topic

| | The game today | The toy and our prototypes | What a player would notice | Cost |
| :--- | :--- | :--- | :--- | :--- |
| **Plates, mountains** | 14 plates raise ranges and open rifts. Continents come from noise | Toy: ranges only. Mine: continents, trenches, island arcs and volcano chains too | Orbit: real mountain chains and deep oceans. Air: long ranges. Crater: tilted beds | Load: about 0.5 s more on a medium planet, 1.8 s on a big one. Match: nothing for ground already read |
| **What rock lies where** | Nothing under the surface. World's `bones` is parked, off | Toy: the same beds everywhere. New: `rocks.mjs`, eight kinds | Orbit: nothing. Air: rock colour on cliffs. Crater: the biggest change of all | Load: none. Match: none if stored with each ground point, a byte or two |
| **Rivers, valleys** | Off. Big rivers are parked, at most 70 deep, with no valley | Toy: often none, so it adds one. Mine: valleys carved over the whole planet | Orbit: blue lines. Air: a valley to fly along. Crater: beds in the valley side, water running in | Load: 0.1 s for the flow. The valley isn't timed |
| **Ice caps** | Set by latitude and noise, never by temperature | Toy: its own ice setting. Mine: by temperature | Orbit: an ice age looks like one. Crater: ice plates where there was soil | Load and match: next to nothing |
| **Coasts, shelves** | Any land under 70 units is beach. No cliffs, no shelf | Neither has cliffs. Mine has a rough shelf | Orbit: a pale rim of shallow sea. Air: cliffs or beaches. Crater: bare ledges or wet sand | Next to nothing for labels and colour |
| **Deserts, dunes** | Dry areas behind mountains already work. No dunes | Toy: plain hills. The ground lab: dunes across the wind | Air: ridges all running one way. Crater: sand that slumps | None if drawn only |

## The order, best return first

1. **Rock from the mountains' own plates.** World's `bones` park with the changes below. It works on today's planet and needs nothing else on this list.
2. **The plates on.** The biggest change from orbit.
3. **The parked big rivers, each with a valley.** The beds hang at fixed heights, so a valley shows them on its sides for free.
4. **Ice caps from temperature,** so the climate setting moves them.
5. **Cliffs where the shore rock is hard, beaches where it is soft.** Real steep edges wait for skids to read slopes over two body heights.
6. **Dunes along the wind** the climate already has. Drawn ripples first.

**Leave out: rivers carving the whole planet,** my own idea from October. It would add an estimated 1 to 5 seconds to loading, and only 12% of the land ends up cut deeper than one bed.

## Change in `bones` before it lands (from reading, not run)

- **The rock band is narrower than the range.** It stops about 1,360 units from the plate edge, where the range still has about nine tenths of its strength; the range reaches about 6,100. Beyond the band, high ground turns back to granite and lower flanks get flat beds. Use the range's own strength instead (`_rA` in `land.gd`, `_rB` for rifts).
- **With my plates on, it asks the wrong plates.** `_rockAt` and `_jointAt` read `WorldLand.platesOf`, the old set, while the ground stands on `P.platesB`. Rock and cracks would ignore the mountains.
- **Beds never tilt.** Their lift is one gentle noise, 220 units over 40,000. Fold them where the range is strong and keep them flat elsewhere. Folds of 600 units up and down, about 5,000 apart, fit World's limit on lift and tilt the beds about 37 degrees at their steepest.
- **Limestone is placed by noise.** Put it near the old shoreline, where a shallow sea once lay.

## What switching the plates on takes

- **Fixes first:** the water setting does nothing with them on (World's fix B), and the climate comes out too dry on them. Lake limits need measuring again.
- **Every planet changes.** Towns move and old replays are refused. Orb has said they have no particular attachment to the current default world.
- **It changes the look,** so it needs the side-by-side and Orb's eye.

## How sure this is

- My prototype draws the game's own planet: land and sea agree with World's October maps at 98% or more of the points compared, on three planets.
- The plates' cost comes from World's October timing on a busy PC (38 to 51 millionths of a second a point), times the points made at load (34,656 on a medium planet, four times that on a big one). Nothing was timed tonight.
- **Dramatic rock is rare.** Folded ranges are about 5% of the land, lava and rifts about 1% each. Fights will seldom see them unless the starting spot favours them.
- Worn ranges, about 28% of the land, are placed by noise even in my plates.
- In the picture, the first map is World's October still. The craters use the lab's rules at real places on that flight, with the tilt and the pale rock set by hand.

To run it: `node research/planet-gen/history.mjs` for the counts, `node research/planet-gen/history-picture.mjs` for the picture.
