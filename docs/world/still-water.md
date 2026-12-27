# Still water, worked out once

Research's third way for water in holes, in GDScript. **Off** (`data/biomes/still.json` `enabled`), and nothing in the game calls it. A proposal for World. Orb's page: `research/water-in-holes/`; why this way: `docs/research/water-in-holes.md`.

**It gives the right answers. It is too slow as it stands:** one hole by the sea takes 25 to 76 ms, and the bar was 12.

## What it does

When a hole opens, one pass over squares of 64 units finds which of them water can reach, how high it stands and on which tick each pool is full. Nothing runs after that.

- The sea, lakes and rivers never drain, and water never rises above where it came from.
- Water never stands on dry ground that wasn't dug. High ground keeps it out, and a trench lets it in.
- Holes that touch share one answer. A new hole takes the older holes joined to it into its own.
- A fight reads a square as dry until its pool is full, at least 40 ticks after the blow. The run-in is only a picture.
- Nothing is hashed, saved or sent. The answers follow from the ordered records. A rollback calls `Answers.cut(n)`, and the older water stands again.

| File | What |
| :--- | :--- |
| `sim/world/still.gd` | `WorldStill`: the pass (`Job.run(units)`, which can be cut into slices), the answers and the read. It asks the ground only through `Land` |
| `sim/world/still_land.gd` | `WorldStillLand`: the planet as `Land`: the 32-unit lattice over all six faces, the field, World's records and the store's marks |
| `data/biomes/still.json` | The rule's numbers |
| `sim/world/tools/still_check.gd` | The check, about 20 s. `-- --negative-control` must fail |
| `sim/world/tools/still_cost.gd` | The timings below, and `-- --survey` |
| `sim/world/tools/still/` | water.js's own answers (`cases.json.gz`, from `node research/water-in-holes/export.mjs`), its flat land, and the test shores |

## What it costs

Milliseconds, headless, on the development machine with seven to ten other Godot jobs running. Each is the least of many runs, so the differences count for more than the figures. **Performance should time it again on a quiet PC.**

*Cold:* the ground as a match holds it after loading, with none of the 32-unit nodes off the fight's line. *Warm:* every node already read, as where the closest drawn tiles have been. A real blow falls between the two.

| Planet | 7 | 4 | 5 | 9 |
| :--- | ---: | ---: | ---: | ---: |
| **One hole by the sea, radius 480: cold** | **76** | **56** | **30** | **25** |
| The same, warm | 12 | 15 | 18 | 9 |
| Ten in one tick: cold | 184 | 135 | 226 | 240 |
| The same, warm | 74 | 45 | 81 | 68 |
| Ten at full power, radius 975: cold | 154 | 77 | 262 | 200 |
| The same, warm | 53 | 34 | 77 | 57 |
| A trench of 50 cuts, answered ten at a time: all five answers, cold | 90 | 82 | 98 | 79 |
| The same, each cut alone: all fifty, cold | 397 | 419 | 386 | 382 |
| The game's largest bowl, radius 8,320: cold | 247 | 279 | 83 | 221 |

**Reading the ground is about nine tenths of a cold hole and three quarters of a warm one.** For a trench it is about half; the rest is the pass.

## What costs it

1. **Each crater square reads the planet twice.** The pass reads its node. Then the store's level floor (`WorldStore._sum`, `_fieldH`) reads the same ground again through a point, which takes four nodes. On planet 7 one hole makes 919 cold nodes for 232 squares.
2. **Those nodes are cold.** 64-unit squares fall between the 128-unit nodes a match loads.
3. **The quick look lets too many holes by.** Of 600 holes on dry land (150 a planet), 119 stop there, in about 0.1 ms. 21 take water. **460 are read in full and stay dry.** It asks whether the ground nearby is low, not how deep the hole goes: 388 of the 460 lie wholly above the shore.

## What would bring it under the bar

Only the first two rows were timed. Neither is in the main patch.

| Change | One hole by the sea, cold: 7, 4, 5, 9 |
| :--- | :--- |
| **Tell the store the ground already read.** `given-ground.patch`, three lines in `store.gd` | 24, 23, 14, 11 |
| **That, and 128-unit squares** (`least` 4), which are nodes a match already holds | **2.2, 2.5, 3.3, 1.7** |
| **Ask how deep the hole goes** in the quick look. With the level floor, its bottom is the ground at its middle less its depth: one read | Not built. Most dry holes would stop at once |

**128-unit squares lose some detail.** Over 224 holes by the sea, 13 are wet with one size and dry with the other. Of the squares both have, 1,580 are wet in both and 172 in only one. A gap narrower than 128 units can be missed. The body's trenches were not tried at that size.

## Holes near the shore often stay dry, whichever rule is used

A crater's level floor sits at the height of the ground at its middle, less its depth. That lifts the side facing the sea into a wall. Shores where the sea gets into a radius-480 hole, out of 14 a planet:

| Middle of the hole, units inland | 0 | 100 | 200 | 300 |
| :--- | ---: | ---: | ---: | ---: |
| As the game is | 46 of 56 | 31 | 8 | 2 |
| With no level floor (`flatten` off) | 53 | 46 | 39 | 28 |

So a hole two and a half body heights behind the beach usually stays dry, and needs a trench or a second blow.

## Beside World's own park

`docs/world/pending/planet-water/` (World, 23 December) keeps one level a hole in the record, reads the far bake and its worst level search took 5 ms. It already keeps water behind high ground.

| | World's park | This |
| :--- | :--- | :--- |
| Cost | Meets its 6 ms limit | Over its 12 ms bar |
| Water runs over a low side, down a trench, between two pools | No | Yes |
| When the first water reaches each place | No: full at once | Yes |

They must not both be on.

## What would have to call it

None of this is written:

- **World:** where a record is added, group the tick's holes and start a job; finish it inside the ten ticks of the delay, in slices or on the second thread. Every player must finish by the same tick.
- **Simulation:** `sim/core/field.gd` reads `WorldStillLand.depthAt` under the switch; a rollback calls `cut`.
- **Rendering and VFX:** the run-in, from `arrive` and the levels.

## What was checked

`still_check.gd`, 0 failed:

- **Equal to water.js:** 85 piles, 238 answers, 87,130 squares, and every one of the 93,024 wet 32-unit columns. Levels, ticks, pools, arrivals and thin runs: 0 differ. The same when the work is cut into slices of one step.
- **On planets 7, 4, 5 and 9:** a slow solver written another way agrees on all 2,286 wet squares; the ground read is the game's own at 6,000 places; blows taken back and played again on a planet read afresh give the same water; the 67 holes the quick look stopped, of 480 tried, were dry when read in full.
- **Over the cube's edges:** 3,000 squares, 1,038 of them on an edge and 151 at a corner.

**Not checked:** a real match, a second make of PC, or anything on screen. The other limits are in `docs/research/water-in-holes.md`.
