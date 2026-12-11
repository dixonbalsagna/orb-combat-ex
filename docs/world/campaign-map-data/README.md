# Planet summaries for a campaign map (World, 2026-12-10)

For the stand-in's campaign-map prototype (EP brief w13-planet-summary). One JSON file a planet, read from the real generator. **The game reads none of this**, and nothing in the game changed.

| File | Planet |
| :--- | :--- |
| `planet-7-medium.json` | Seed 7: the default match's planet and the canon proposal, **Everhold** |
| `planet-12-medium.json`, `planet-3-medium.json` | Two other medium planets |
| `planet-13-small.json` | A small planet |
| `planet-17-big.json` | A big planet |

Make them again (the same code and data give the same bytes; two fresh runs matched):

    bash tools/godot-run.sh --fresh --path . --script res://sim/world/tools/campaign_map_export.gd

`--planets=<seed>:<size>,...` picks others, and `--out=<folder>` writes elsewhere. A checkout whose script cache is older than the code needs an `--import` first.

## The ring after a turn (`--turns`, off by default)

`--turns=<routes>` also writes `turns-<seed>-<size>.json`. The planet files are byte for byte the same with it or without it. The sample, `turns-7-medium.json`, was made with:

    bash tools/godot-run.sh --fresh --path . --script res://sim/world/tools/campaign_map_export.gd -- --planets=7:medium --turns=30,-45@600

- Routes are split by commas. A turn is `<degrees>@<column>`: fly that many columns along the ring from where it starts (negative goes the other way), then turn there. No `@` means turn at the start. `30@600+-15@500` is two turns, one after the other. `all@600` is 15, 30, 45 and 60 degrees both ways.
- **A positive turn bends to the right** (clockwise) on a north-up map. This is the game's own sign. A web map that turns its rings with the usual right-handed `lat`/`lon` vectors bends left for a positive angle, so flip the sign there.
- A route starts on the default opening ring (`fromTouchDown` 3). The turned ring is the same length, a whole circle.
- Each entry of `rings` has the opening rings' `spans`, `bands`, `places`, `line`, `heights480` and `landShare`, plus `route` and `turns` (`deg`, `atCol`). **Positions are measured from the last turn's point**, not from the touch-down.
- Each turned ring is also built as a match, and its ground must be the same column for column, or nothing is written.
- **Size:** about 21 KB a ring (the two-ring sample is 42 KB; a planet file is about 100 KB), and a few seconds a ring to make.
- The campaign planner runs its first four columns on half-length rings. Those are different circles, and this does not write them.

## The ring from any point (`--rings`, off by default)

`--rings=<lat>:<lon>:<heading>,...` also writes `rings-<seed>-<size>.json`: the whole circle that leaves each point on that heading. It is for a route that starts a new ring at a fight site. The planet files are byte for byte the same with it or without it. A point belongs to one planet, so give one planet with it.

**Which way is positive (the game's convention, for both `--rings` and `--turns`):** a heading is a compass bearing in degrees, **clockwise from north** (0 north, 90 east, 180 south), on the north-up map the files' `lat` and `lon` draw. **A bigger heading, and a positive turn, is to the right.** Latitude comes first, then longitude. A page that keeps its ring as a point `T` and a travel direction `v` in the usual right-handed vectors gets the heading as `atan2(v · east, v · north)`.

The sample, `rings-7-medium.json`, is three rings the campaign toy draws on planet 7 in its sample save (as the toy was on 2026-12-11; a change to the toy's rules would move its sites):

    bash tools/godot-run.sh --fresh --path . --script res://sim/world/tools/campaign_map_export.gd -- --planets=7:medium --rings=41.65:-82.65:52.37,35.72:-16.19:110,-40.44:19:223.11

| `asked` | In the toy's sample save |
| :--- | :--- |
| 41.65, -82.65, heading 52.37 | Episode 1, fight 2: a new ring at the first fight's site |
| 35.72, -16.19, heading 110 | Episode 2, fight 1: a later episode starting on a fresh heading |
| -40.44, 19.00, heading 223.11 | Episode 2, fight 3: the ring on screen when the toy opens |

- Each entry of `rings` has the opening rings' `spans`, `bands`, `places`, `line`, `heights480` and `landShare`, plus `asked`. Positions are measured from the asked point.
- Each ring is also built as a match, and its ground must be the same column for column, or nothing is written.
- Two decimals of a degree are enough: asking for the opening ring that way gives the same places in the same columns, with heights within 11 units.
- **Size:** about 25 KB a ring (the three-ring sample is 74 KB), and a few seconds each to make. A web page cannot run this: for rings it did not export ahead of time, use the grid below.

## Any ring, in a web page (`--grid`, off by default)

`--grid` also writes `grid-<seed>-<size>.json`: the whole planet's ground as the game reads it, about 0.75 degrees apart, packed. [`ring-reader.js`](ring-reader.js) reads any ring from it. The files here are the five planets:

    bash tools/godot-run.sh --fresh --path . --script res://sim/world/tools/campaign_map_export.gd -- --grid

    const planet = openGrid(gridJson);                 // once a planet: about 7 ms
    const ring = readRing(planet, lat, lon, heading);  // under 1 ms
    // ring.heights[480], ring.ground[480], ring.places [{id, kind, col, at, halfCols, offsetUnits}]

- The point and heading are as for `--rings`: latitude first, heading clockwise from north, **bigger is to the right**.
- `heights` and `ground` are the same 480 samples as `heights480`, from the point. The ground names are the ones listed under Fields, except `lake`.
- It is a plain script: paste it into the page, or `require` it in Node.
- **Size:** 111 to 129 KB a planet, 593 KB for the five.
- In the file: `rowWidths` (240 rows from the north, 480 cells round the equator, fewer toward the poles; 73,346 cells); `height` (one byte a cell on a square-root scale, finest at sea level: with `c = (byte - zero) / scale`, the height is `c * |c|`); `ground` (`names`, and `runs` of byte pairs: how many cells, which name); `settle` and `places`, to level the ground under a town.

### How close it is to the game

Measured against `--rings`, above sea level (a body height is 75 units):

| Rings | Skyline off by, mean | 95 in 100 within | Worst | Same ground name | Water or land the same |
| :--- | ---: | ---: | ---: | ---: | ---: |
| The three sample rings, planet 7 | 7 | 34 | 117 | 82% | 97.6% |
| 24 rings, planet 7 (medium) | 6 | 26 | 213 | 83% | 98.1% |
| 12 rings, planet 13 (small) | 5 | 16 | 119 | 75% | 99.3% |
| 8 rings, planet 17 (big) | 12 | 45 | 385 | 79% | 98.5% |

- **Towns and cities:** every place a ring passes is found, within a column, and every town and city sample is marked. The ground under them is levelled as a match levels it.
- **Lakes are not there** (4 to 8 samples in 100). The reader shows the ground the lake lies on. A lake does not change the height.
- **Edges between grounds** sit a little off, and a match makes them ragged where the reader does not. This is most of the rest of the difference in names.
- The worst heights are sharp peaks and cliffs between two cells.
- On planet 7's 24 rings, the 144 by 72 `surface` map is off by 61 units on average and 520 at worst, against 6 and 213 here.

## Units and positions

- A **column** is 32 units. A body height is 75 units. A **ring** is the circle a fight and a campaign route run along.
- `lat` and `lon` are degrees. North is positive; longitude runs -180 to 180.
- A **ring position** is measured from that ring's touch-down, going one way round: `from` and `col` in columns, `at` as a share of the lap (0 to 1). The ring wraps, so 1 is 0 again. The fight starts at the touch-down.
- Heights are in units. Below 0 is under the sea.

## Fields

**`planet`**: `seed`; `generation` (3, what the game plays); `size` (`small`, `medium`, `big`); `ringColumns` and `ringLengthUnits` (a lap); `radiusUnits`; `canonName` (only Everhold has one); `dataHash` (the generator's data: if it changes, the files are stale).

**`places`**: every city and town on the whole planet, not only those on a ring. `id` (the planet's own), `kind` (`city` or `town`), `lat`, `lon`, `radius` (units), `ground` (the land it stands on), `name` and `landmark` (null unless canon names it).

**`rings`**: the three rings a match can open on. **The first (`touchDown` 3) is the default match's**, checked against the match's own ground.
- `spans`: the ground in order round the ring: `from`, `cols`, `ground`, `water`, `meanHeight`, `minHeight`, `maxHeight`. They add up to the lap.
- `bands`: the same, simplified for drawing: a stretch shorter than a hundredth of the lap is given to its longer neighbour. Cities and towns are never dropped.
- A shallow strip lifted beside a town can still be called `ocean` though it stands just above the sea. `ground` is one of: `ocean`, `sea_ice`, `lake`, `beach`, `plains`, `savanna`, `forest`, `jungle`, `taiga`, `tundra`, `wetland`, `desert`, `highland`, `mountains`, `volcanic`, `ice_sheet`, `town`, `city`.
- `places`: the places the ring passes: `id`, `kind`, `col`, `at`, `halfCols` (half its width along the ring), `offsetUnits` (how far its centre lies to one side; positive is to the right of the way the columns run, on a north-up map), `name`, `landmark`.
- `line`: 120 points of `[lat, lon]`, evenly spaced from the touch-down, to draw the ring on the planet.
- `heights480`: 480 heights, evenly spaced from the touch-down, for a skyline.
- `landShare`: the share of the lap on dry land.

**`surface`**: the whole planet as a coarse map, 144 across by 72 down. Row 0 is the north; column 0 starts at longitude -180.
- `biomeRows`: one character a cell, looked up in `legend`.
- `heightRows`: `~` is sea; otherwise the character's place in `0123456789abcdefghij` times `heightStepUnits` (400) is the height.
- `landShare` and `biomeShare` are by area.

**`mountainRanges`**: connected stretches of mountain cells on that map, largest first: centre `lat` and `lon`, `cellCount`, `top` (the highest cell), `cells` (index = row x 144 + column), `name` (null, or canon's).
**`regions`**: the largest ocean, plains, forest and desert, with the same fields.
**`peaks`**: up to 32 peaks, tallest first: `lat`, `lon`, `height`.

## What the generator does not hold

- No names. A planet is only its seed and the data.
- No roads, borders, factions or routes between places.
- Rivers are switched off in the data, so there are none.
- It holds the whole planet (every place, any ring through any point, latitude and climate), so more rings can be asked for.

## Names

The canon proposal (`docs/world/canon-planet.md`) was drawn on the planet as it was before generation 2. **None of its 42 places is where a place stands now** (seed 7 now has 54). Its written rule is therefore applied to today's planet, for seed 7 at medium only:

- Bellgate (the city nearest all the others), with the Clock Tower; Kilnstead (the town nearest it); Farwatch (the town farthest from it); Netmend (a town on the coast).
- Longwater (the largest sea), Furrowlea (the largest plains), Deepholt (the largest forest), Sunwaste (the largest desert), Anvilfell (the largest mountain range).

Every other place has no name in these files; Narrative's name grammar (`docs/narrative/place-names.md`) is the source for any more. Legal has seen every name here (RL-163 to RL-168 for the nine kept names and Everhold, RL-214 and RL-386 for the Clock Tower).
