# What the world generator does today (World, 2026-12-19)

For the stand-in's generation tool. Read from main; numbers are in `data/biomes/`.

## The pipeline

A **planet seed** and the data files make the whole planet; a match reads a ring of it. Everything is seeded and deterministic, and a data change is a new data hash (old replays are refused).

| Step | What it decides | Data |
| :--- | :--- | :--- |
| 1. Continents | Noise at one scale against a sea level: land and water, their size and raggedness | `planet.json`: `contScale`, `contOct`, `seaShift`, `hMul` |
| 2. Mountains | (a) broad blobs where the continent noise is high; (b) ranges and rifts along the edges of 14 drifting plates, where two plates close or part; plus plateaus, canyons, a ragged coast | `planet.json`: `rangeFrom`, `rangeMul`, `relief*`; `land.json`: `plates`, `ranges`, `rifts`, `plateaus`, `canyons`, `coast` |
| 3. Poles | Ice caps, pack ice, floes, bergs | `planet.json` (`polarY`, `pack*`, `floe*`), `climate.json` `planet` |
| 4. Climate and biomes | Temperature (latitude and height) and moisture give 15 fine biomes | `climate.json`, `ground.json` (what stands and how each ground behaves) |
| 5. Places | Cities (12) and towns (44) on a medium planet, each a point with a radius, spaced apart, scored by biome and by a little coast; never on sea, ice, mountains or volcano | `planet.json` (`cities`, `towns`, radii, heights), `sites.json` (biome weights), `sizes.json` (counts per size) |
| 6. The ring | A great circle through places, with minimums (standing cities and towns, kinds of ground, land share) | `rings.json` |
| 7. Buildings | Each place is laid from an archetype: a city is always one (Bellgate), a town always one other (the outskirts village). A plan of bands, turned to the ring | `settlements.json`, `density.json`, `lanes.json`, `field.json` `plans` |
| 8. Water on land | Lakes in closed valleys of the ring; rivers (written, **off**) | `lakes.json`, `rivers.json` |
| 9. The ground the game reads | The same surface sampled onto a cube-sphere field | `field.json` |
| 10. In the fight | Craters, trenches, scorches (and, pending, rubble heaps) are records on top; dug holes can fill with water | the planet store; `water.json`, `craters.json` |

A second land generator, Research's plate model (`plates-b.json`, about 150 numbers, including land share, continent area, island chains, hot spots and mountain shape), is written and **off** (`land.json` `b.enabled`).

## What a match can choose today

- `planet` (the seed), `touch` (where on it), `planetGen`, and `planetSize`: small (2,560 columns), medium (4,800), big (9,600) offered; tiny, huge, colossal built, not offered.
- **Three dials, built and switched off** (`dials.json`, steps -2 to +2): **cities** (0.6 to 1.5 times), **climate** (cold to hot), **water** (dry to ocean). Step 0 is today's planet exactly.

## Orb's examples against what exists

| Setting Orb named | Today | What it would take |
| :--- | :--- | :--- |
| Seed | **Yes** | Nothing |
| Where mountain ranges form (continents' east sides, west sides, random) | **Random only.** Ranges follow plate edges; the edges don't know which side of a continent they are on | A bias on plate drift or on the range's strength by which side of the nearest coast it is. New code |
| Continent shape (realistic, snaky, super-archipelago, random) | **One shape**, plus the water dial | Plates-b gives archipelagos and continent area; "snaky" needs a warp. Presets over several numbers; some new code |
| Mountains against flat land | No dial | Exists as numbers (`rangeMul`, `ranges.amp`, `plateaus`); one dial over them. Small |
| Number of cities | **Yes** (the cities dial, or `cities`) | A finer range. Small |
| Number of megacities | **No such kind** | A new place kind (bigger radius, its own archetype, its own count). Medium |

## Things the tool must allow for

- **Places may fail to fit.** The picker relaxes its minimums when a planet can't hold them; extreme settings need a fallback and a message.
- **Cost rises with places and water** (the build at match start, and reads in play). Every setting's ends need a timing.
- **Variety inside places is thin** (Orb's item 4): one archetype for all cities, so the tool's city settings are worth little until each city can differ.
- **Destruction** is layered on top and does not care how the ground was made: craters and trenches work on any of it. Buildings are boxes that fall (see the ADR 0015 answer in the report).
