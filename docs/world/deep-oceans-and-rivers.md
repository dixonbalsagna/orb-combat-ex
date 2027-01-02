# Deep oceans, rivers and glaciers: the plan (World, 23 December)

Orb's ask: `docs/ep/vision.md`, "Orb on deep oceans, rivers and glaciers". One planet change, off, after the 26th, landing with the holes that hold their water. Heights are in body heights (bh). The EP's answers of 23 December are written in. The deep sea is built and parked, off (`docs/world/pending/deep-sea/`); the rivers routed from high ground are built and parked, off (`docs/world/pending/routed-rivers/`); glaciers are not built.

## What exists

- **Cold and hot.** A planet's temperature comes from latitude (with a wide wobble) and height. Orb's build adds the climate setting (Cold to Hot: the equator's warmth). No planet is colder or hotter by itself.
- **Big rivers** (parked): see `rivers.md`, the routed rivers. Heads stand at least 30 bh above the sea; 47 rivers on the 12 check planets, 31 from glaciers and 16 from lakes.
- **Lakes** are planned along the match's line, per match. There is no planet-wide lake to feed a river.
- **The sea is many seas.** On most seeds the biggest body below zero is under two thirds of it.
- **Glaciers:** none. An ice sheet in the south, sea ice in the north.

## The deep ocean: two prices

Game Design: middle 12 (10 to 14), over 6 in 60%, over 11 in 50%, under 26 in 90%; near a shore never over 1.5 + half the distance to land; no bed over 45°.

| Planets 7, 4, 5, 9, 2,800 points of bare generator sea | Middle | Over 6 | Over 11 | Breaks the shore rule | Beds over 45° |
|---|---|---|---|---|---|
| Today | 2.5 | | | | 1% |
| **Stretch by depth** (best of three curves) | 9.5 | 58% | 46% | **29% of sea points, by 7 bh (19 at worst)** | **10%** |
| **The most the shore rule allows at all** | 10.5 | 68% | 46% | never | none added |

- **The stretch alone is not enough.** A shallow point far out and a shallow point by a beach look the same to it. It breaks the shore rule often and makes walls, and 20 bh past a shore the middle stays 1 to 2.
- **The targets sit at the edge of the shore rule.** Half the sea is within 18 bh of land, so even at the rule's limit everywhere the middle is 10.5 and "over 11" is 46%, not 50%.
- **A slope limit** needs each point to know its neighbours, so it is a grid too.
- **Recommend the distance grid:** deepen by distance from land, never past the rule, never shallower than today. It is worked once a planet on the climate grid (cells about 11 bh, so near shores it is only right to about a cell, and a small island may be missed).

| | Work (rough tokens) | Match start | Tick | Meets the targets |
|---|---|---|---|---|
| Stretch only | small (0.5M) | none | none | no: shore and slope |
| Distance grid | medium (1M) | one pass over 18,432 cells (not measured) | none | yes, to about a cell near shores; "over 11" about 46% |

**Which waters deepen** (both prices need this): bodies below zero over a set size. Inland hollows, small seas, lakes and river beds keep today's ground. Today's small waters can exceed Game Design's 5; capping them is a further line. No coast moves either way.

## Rivers

| Rule | How | Cost |
|---|---|---|
| Every river has a source | Walk each river up to high ground. Cold head: a glacier. Otherwise a lake, using a real basin or digging a small one | The biggest piece: large (2M) with the next two |
| Never at a place | The route bends round places and match starts; if it can't, that river is left out | |
| Never uphill, no dry point | One level profile from source to sea, worked once a planet. Where the route climbs, the channel is cut deeper, to a limit; past it, reroute or drop | Ground reads at plan time (not measured) |
| Reaches the ocean | The mouth must be on a sea over the size above | none |
| Depth | The depth the oceans have today (Orb): big rivers and source lakes about 2.5 to 3 bh in the middle where the banks carry it, never over 5, shallower toward the source. Where a deeper channel would cut the land too hard it stays shallow, and the check says how often. The old 100-unit cap goes for them | none |

**Built:** the course is worked once where the planet is made (0.8 to 1.9 s a planet, sliced) and kept with it; a match start costs under 0.1 s more.

**High ground first.** The bar is 30 bh above the sea (the EP's yes, `docs/world/pending/river-bar/`). Fewer rivers that are right beat four that aren't.

"Land identical to the switch off" can only hold **outside the water and ice**: a channel and a dug lake are cuts.

## Glaciers

- **Its own fine biome, read as ice sheet by everything else** (so no town, tree or start lands on it), with its own ground row: ice look, crevasses. Art's hard snow line is the edge.
- **Can the bones' `ice` thickness be the glacier?** For what a hole breaks into, **yes**: ice in plates and ledges. For the shape, **no**: it is a layer inside the generated ground and never raises it; it is derived from the height itself (a high valley would be solid ice down to the sea); and the bones are switched off. The glacier gets its own depth from its record.
- **First version: the valley floor and head painted as glacier**, no height change. Its foot meets the water with nothing between, so it reads as the source. A raised tongue is decided on a picture.
- Cost: medium (1M). No tick cost.

## Colder and hotter planets (a price, not built)

- A random planet draws its climate step (Cold to Hot) from its own seed where the setup names none; 7, 4, 5 and 9 stay as they are. Small (about 0.3M tokens): one draw, plus checks on cold and hot planets.
- Those planets have no baked starts, so they search for one as they load (seconds, once).

## To draw

- **Rendering:** deep water darkening with depth; river surfaces that slope; rivers and source lakes seen from far off and on the planet picture; glacier ground.
- **Art:** the glacier's snout and meltwater, a source lake's shore, a river mouth, deep-sea colour.

## What I'd drop first

1. The raised glacier tongue (paint it only).
2. Crevasse props.
3. Any river that can't reach a real source (the rules allow it).
4. The "4 at 20, 8 at 40" near-shore wish.

Never: downhill, a source you can see, ending in the ocean.

## Checks and pictures

12 planets, with the climate setting used in the check for cold and hot, each row with a control that fails. Before landing: old against new, the whole planet, and one river from source to sea. Order: oceans, rivers, glaciers.
