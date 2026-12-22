# pick-a-kind

The call behind "pick a kind of ground" ([pick-a-kind.md](../../pick-a-kind.md)). It ships off (`data/biomes/starts.json`, `enabled false`).

## Order

On top of `trench-by-force` (and its Tools grant), `trench-paths`, `trench-nose`, `stay-down` and `bones` (and its grant). `bones.patch` conflicts with the trench's in `tools/schemas/map.json` and `tools/world-checks.json`, and the two grants conflict in `tools/fixtures/cases.json`: keep both sets each time. It applies with or without `slide-out` before it.

| Patch | Whose |
| :--- | :--- |
| `pick-a-kind.patch` | World |
| `grant-tools-cases.patch` | Tools' file: the schema's cases; without it the data check fails |
| `render-grant.patch` | Rendering's file (`tile_ground.gd`, `setup_of`). **Lands in the same commit** (Rendering's condition) |

## What it changes

- `sim/world/starts.gd` (`WorldStarts`), its data and schema, `starts_check` (listed in `tools/world-checks.json`).
- **A whole ring named by the arena gets a field line**, as the touch's ring does: two tests in `planet_world.gd` (the warm-up and `_begin`) ask `st` of 1 or more instead of no `st`. I left the ring as it is made rather than taking `st` off it in `head()`: the slice is memoised under the ring's own numbers, so a changed ring would be read a second time, all at once.
- `setup_of` keeps an arena that has `c`, `t` and a number of columns equal to the planet's. Any other arena is dropped as before.
- **The run mode's Whole-ring stages also name a whole ring, so they gain the swinging ring** (the EP welcomes it). Campaign's first ring (2400 columns) is a part ring and is unchanged; `starts_check` has a row for that and one for a part ring of 1200.
- `net/offer.gd` refusing a badly formed arena is Netcode's, not in here.

## The first fight's start on the 12 planets (medium, generation 3)

| Planet | Start | Grip |
| :--- | :--- | :--- |
| 1, 4, 8, 10, 12 | two-way | 0.36 (slippery) |
| 2, 5 | two-way | 1.2 to 1.6 |
| 6, 7, 9, 11 | one-way | 0.9 to 1.3 |
| 3 | **none: the match starts as today** | |

- **The ground matches:** along the whole line the ground the call reads is the built match's, to 0.0 units, on all 11.
- **Throws** (tier 1 and 3, down and forward, every clean direction, trench on): every body touches down within 1 body height and rests inside the 60 (tier 1: 13 to 28, tier 3: 33 to 57). On grip 0.36 ground: 21 to 28 and 46 to 57. No body hits anything; on planets 10 and 11 the tier 3 blast at release damages buildings 54 to 83 body heights away.
- **Refused:** a line with a town, a lake, a far place's building, or ground falling away faster than the throw descends (19°). Planet 3's only clean line was such a fall.
- **Planet 7, where the game starts today, is one-way:** its other direction has a far building on it.

## Turning it on

`data/biomes/starts.json`, `enabled`. `starts_check` only notes the switch, so turning it on in the landing commit breaks no row. `WorldStarts.KINDS` is the list of every word `start` returns as a kind (Netcode's offer check reads it); the call is built from the same list, with a row for it.

## For UI

Run the call with `planetGen` 3. Start the first fight at tier 3. **It is slow** (tens of seconds, not measured on a quiet machine; single steps up to 0.18 s): see pick-a-kind.md, "How long it takes".
