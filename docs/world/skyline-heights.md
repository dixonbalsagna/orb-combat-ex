# Art's skyline heights against World's data (World, 2026-12-18)

The EP's brief: check Art's heights ([docs/art/skylines.md](../art/skylines.md), `art/concepts/skylines/numbers.json`) against what the planets actually stand. Proposal only; no data changed.

## What I measured

A probe ([runs/skyline-heights/probe.gd](runs/skyline-heights/probe.gd)) lays gen 3 planets and reads every standing building by place and every peak. Four seeds (7, 11, 23, 42) on **small** (2,560 columns, 4 cities, 12 towns) and **medium** (the default size, "standard"; 4,800 columns). Heights are the building's own standing height, above its pad. Peaks are above sea level.

Planet worlds have three landmark kinds, `city`, `town` and `peak` (plus the coast kind nobody asks for). **There is no harbour kind.** A city is laid as Bellgate's archetype and a town as the outskirts village's (`data/biomes/settlements.json`, with `density.json`'s widths). The harbour district and its cranes live only in Netmend, which the original (gen 1) planet uses.

## Heights by kind

| Kind | What stands | Small | Medium | Art's height | Verdict |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **City**, the whole set | A place's tallest (the clock-tower spire, a landmark at 65 body heights) | 3,911 in all 16 cities | 4,875 in all 46 | up to 1,300 | **too tall, 3.0 to 3.75 times** |
| City, the mass of towers | The 90th percentile building of a city | 2,570 median (max 2,700) | 2,613 median (max 3,450) | up to 1,300 | **too tall, about 2 times** |
| City, other landmarks | Crown tower (52 bh), stepped ledger hall (46 bh) | 3,900 / 3,450 | 3,900 / 3,450 | | too tall |
| City, downtown towers | shaft, stepped, spire: 18 to 40 bh, row factor to 1.2, aspect cap 5 | up to 2,700 | up to 2,700 | | every one is over 1,300 (the least is 1,350) |
| City, mid-rise | slab, block: 7 to 20 bh | up to 1,950 | up to 1,950 | | the upper half is over |
| City, industrial | chimney tower 12 to 25 bh; the chimney stack landmark 36 bh | 1,484 / 2,700 | 1,484 / 2,700 | | over |
| **Town**, the hall | Village hall landmark, 9 bh, one in every town (48 of 48 small) | 675 | 675 | 900 | **short, by 225 (25%)** |
| Town, houses and shops | 3 to 7 bh | 525 at most, median about 340 | 525 | 300 to 400 | fits |
| Town, a spike (chimney) | none | none | none | 900 | **missing** |
| **Harbour** | none on a planet world | | | cranes 1,050 | **no such kind** (Netmend's cranes are 900 to 1,875, gen 1 only) |
| **Peak** (the ridge) | summit above sea level, 32 at most | 1,503 least, median 2,452, max 7,582 (66 found over 4 seeds) | 1,507 least, median 3,318, max 9,442 (123) | 600 to 1,500 | **at or over Art's top** (relief over the foot not measured) |

So the answer is the reverse of what the brief expected for cities. Art asked for towers that keep their tops in the picture; ours are two to four times taller, and a town is a quarter short.

## The picture's ceiling is higher on the planet than on Art's sheet

Art's 954, 1,356 and 1,758 are for a flat ground and a camera 150 up with no tilt. The game's lens (`data/biomes/landmarks.json`, `lens`: 1,400 back, 105 up, pitch -6 degrees, 30 degrees tall) looks over a ground that falls away with the curve. Height of the picture's top edge over a landmark's foot, for a fight at sea level (my arithmetic; the medium radius is taken in proportion to the columns, so it is approximate):

| Landmark at | Art (flat) | Small planet | Medium planet |
| :--- | :--- | :--- | :--- |
| 3,000 | 954 | about 1,540 | about 1,200 |
| 4,500 | 1,356 | about 2,370 | about 1,750 |
| 6,000 | 1,758 | about 3,380 | about 2,400 |

So on the small planet a 2,600 tower still shows its top at 4,500 and 6,000, and on medium it shows at 6,000. Only the spires (3,900 to 4,875) are cropped at every distance there. Art's 1,300 is the right figure for a flat view and too low for the planet. It is worth Art and Rendering seeing this before anyone cuts a tower.

## What raising or lowering would cost

**Any change to a building's height is a hashed change.** `settlements.json` is in every replay's data hash (`WorldSettle.dataHash`) and the buildings are in the state. I tried the two smallest versions in a scratch copy of HEAD and ran Simulation's golden check (`parity.gd`) on each:

- **Town hall 9 to 12 body heights (900):** one number. Moves **tick-0 state, the intro phase, the composed intros, the default and swap matches, the human-input replay and the planet-world golden** (6 rows).
- **Cities capped at about 1,300** (downtown, mid-rise and industrial maximums to 14.5 bh, the four tall landmarks to 15 to 17 bh): the same 6 rows.

Both leave the other 84 rows of parity passing (90 in all; each run took 20 minutes on a busy machine). Every saved replay is refused as other data. Beyond the goldens, the numbers behind buildings follow the height: floors, hit points, people (`pop_height_exp`), the launch planner's building smashes, collision and the roof and pack landing checks. A city 2 to 3 times lower is a Game Design call about how heavy a fight in a city feels, not a World tweak. I haven't run the world checks or Game Design's rows on either variant. The landmarks-hash goldens are not touched by either: they depend on `landmarks.json`, which neither change edits.

`landmarks.json` itself holds no building heights, only the peak floor (1,500), so there is nothing there to raise.

## Look-only spikes: yes, and it is the cheaper way

A far landmark can carry taller pieces drawn by Rendering and never laid in the sim. Nothing is hashed, nothing collides, no golden moves, no replay is refused.

- Rendering already gets `inView`'s entry for each landmark: kind, id, centre, radius, building count, `top`. It would seed a few pieces from the place id (a chimney on a town, three cranes on a coastal town, a spire on a city) and read their heights from a data file of its own, for example `data/render/` (a new folder; Tools' schema grant). Not `landmarks.json`: that file goes into the replay hash for a Pile-On or the landmark swing, so a look number there would move it.
- **One edge:** `sees` and `inSight` judge a landmark by the sim's `top`. A 900 spike on a 675 hall could show over a hill that hides the hall, and the aim would call the landmark hidden. That is the safe way round (the course will not aim at what it cannot see, but may miss a spike that shows). If it matters, `sees` can take a look-top as an optional input from Rendering; small, my code.
- **Harbours** need a flag World does not give today. A coastal town is already scored at placement (`sites.json`'s coast term, the share of a ring of directions in the sea). A pure read of that, `coastal: true` on the town's entry, would let Rendering draw cranes and a sea band. It reads the planet, not the state, so it moves nothing. I'd park it if Art wants harbours on planet worlds.

## Proposal

1. **Leave the city and peak heights alone.** Art's 1,300 is a flat-view number. On the planet the lens clears 2,400 to 3,400 at 6,000 units, and the mass of the skyline (2,600) is the part that reads.
2. **Town: a look-only chimney spike at 900** from the place id, or, if Orb wants the sim to match, the hall to 12 bh with the six golden rows moving once.
3. **Harbour: a look-only crane set on coastal towns**, with World's `coastal` read.
4. **Ask Art** to redraw the ceiling with the planet's lens before cutting tower heights.

Nothing is committed to the data by this page. Probe output was four seeds on each size; the full list per place is not kept, the summary above is.
