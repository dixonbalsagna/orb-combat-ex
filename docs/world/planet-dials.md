# Planet dials, first slice (proposal; World, 2026-12-06; EP brief for the alpha's "your own planet from a few dials")

Status: PROPOSAL. Nothing built. Game Design rules on the dials, Orb sees the choice, then World builds.
Source: the alpha audit's WORLD-02 (docs/ep/alpha/audit-2026-11-13/02-areas/WORLD.md, Q4): a seed plus three dials (cities, climate, water) at one planet size; sizes (small, medium, big) already exist as `planetSize`.

## The three dials

Each dial is a whole number from -2 to +2 in the setup (`dialCities`, `dialClimate`, `dialWater`). 0, or no key, is today's planet bit for bit, even with the switch on. Five steps keep the ends testable: the two extremes (-2, +2) are the proof; the steps between are data in `data/biomes/dials.json`, so Game Design can move any step without code.

| Dial | Words at -2 / +2 | What it moves (existing data) | First-guess ends at medium (to be measured) |
| :--- | :--- | :--- | :--- |
| **Cities** | Sparse / Crowded | `planet.json` `cities` (12) and `towns` (44), as a share of the size's own counts (so small and big scale the same way) | 4 cities, 16 towns / 18 cities, 66 towns (x0.33 / x1.5) |
| **Climate** | Cold / Hot | `climate.json` `temp.eq` (1.02): the equator's warmth; the ice caps grow or shrink and the deserts with it | eq about 0.80 / 1.25 |
| **Water** | Dry / Ocean | `planet.json` `seaShift` (0.15): the sea level against the land (negative is more sea); lakes follow the ground | seaShift about +0.30 / -0.05 |

## Safe ends

A dial's end is safe when, over a set of seeds (planets 3, 7, 11, 13, 17, 19, 23, 25, 31, 37, touches 0 to 3):

- the place picker's own minimums hold without relaxing (`minCities`, `minTowns`, `minBiomes`, `minLand` in `planet.json`), or the dial's end is pulled back until they do;
- the touch point and spawn rule still find land, with a clear opening;
- `world-checks --run` passes and Rendering's 15 gates pass at each extreme (the 6 corners: each dial at -2 and +2 with the others at 0);
- the frame record stays in the budget at each extreme (Performance's tool; the number of places and the water's read are what move it).

I expect Cities +2 and Water Ocean to be the costly ends (more places to bake; more sea to read). If an end fails, it is pulled back, not patched.

## How it would be built (M)

- `data/biomes/dials.json` (new, with a schema): `enabled` false, the 5-step table per dial. Off on main; on in Orb's build.
- A setup reads the three keys; `WorldPlanet.make` applies the table's values over the planet and climate data before it builds. With the switch off or a dial at 0, nothing changes.
- The applied values are part of the planet's data hash, so a replay or a LAN peer builds the same planet, and the planet cache (keyed by data) cannot serve a planet from another dial setting.
- A check, `dials_check.gd`: 0 is bit for bit today's planet; each end builds and meets the minimums on the seed set; the hash differs per setting; with the switch off the keys are ignored.
- Golden: no move with the switch off (the default planet is unchanged). The hand-made arena has no dials.

## Questions for Game Design (and Orb)

1. Are three dials of five steps right, or continuous (a slider) with the same two ends? Recommendation: five steps; a slider can come later on the same table.
2. Are the dials independent? A hot ocean world and a cold dry world both work in the data; I do not plan to forbid any combination (Orb 2026-12-01: no combination blocks in player customization), and will only report if a corner fails its checks.
3. Names for the ends (Sparse / Crowded, Cold / Hot, Dry / Ocean) are mine; Game Design owns the words the player sees.
4. Does the seed picker (re-roll) belong to this slice or to UI? I plan only the three dials plus the setup keys.

## Not in this slice

Planet size (already a setup key), terrain character beyond sea level (plates, rivers), the picker UI, a preview of the planet before the match.
