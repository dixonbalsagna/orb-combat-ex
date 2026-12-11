# Park: a felled pack body sent down into a house roof (World; Game Design's rulings 2026-12-11, sections 1 and 1b)

World's part: the downward arcs, the house broken from roof to street, and the place pick for Pile-On's start. Behind one switch, `data/biomes/roof.json` `enabled`, **off**. Nothing calls it yet: Encounter wires it.

**Re-cut for section 1b:** angles 10 to 70 degrees (was 20 to 70), and the new start pick.

| Patch | Whose | Files |
| :--- | :--- | :--- |
| `roof-send.patch` | World | `sim/world/brunt.gd`, `data/biomes/roof.json` (new), `sim/world/tools/roof_send_check.gd` (new, with its `.uid`) |
| `grant-tools-roof-send.patch` | Tools (grant) | `tools/schemas/biomes-roof.schema.json` (new), `tools/schemas/map.json`, `tools/fixtures/cases.json` (three invalid cases), `tools/world-checks.json` (the check, last in `run`). **Unchanged by the re-cut** |

Land them together (the data file fails CI without its schema). Both apply on `20e41ead5`. No `sim/core` or director line is changed.

## How often a roof gets a plan, at 10 degrees

Real Pile-On falls on planet 7 (six seeds, 150 s each; `docs/world/runs/roof-send/share.txt`):

| | At the new start pick | Over six starts near that town | At 20 degrees (before) |
| :--- | :--- | :--- | :--- |
| Of roofs aimed, those with a plan | 25 of 64 (**39%**) | 174 of 391 (**44%**) | 18% |
| Heavy falls in the first 30 s with a roof to go into | 7 of 59 (**12%**) | 74 of 384 (**19%**; 7 to 30% by start) | 16% |
| The same over the whole run | 10 of 232 (4%) | 89 of 1,358 (7%) | 5% |

- **10 degrees did its job on aimed roofs** (more than twice as many have a plan), **but falls with a roof are still under the 25 to 45% target.** My 32% forecast came from one start spot.
- **The start decides a lot, and unpredictably.** Moving the seats a few hundred units gives anything from 7% to 30%. A fight's course is chaotic, so no pick rule will hold the share. Keeping the fight over the town (Encounter's pack lean) matters more than where it begins.
- After about 30 s the fight has left town, as before.

## The start pick (`roofStart`)

It searches the whole ring and returns `{ok, x, houses, sends, place, small}`. **`houses`** is the houses in roof reach (what `roofCandidates` counts from 8 bh up). **`sends`** is how many of those a send from that spot can actually take.

**The rule:** a spot with at least 10 houses in reach beats one with fewer; among those, the most sends; then the nearest.

**This reads the ruling's "most houses in roof reach" as "at least 10, then the most you can hit", and I need Game Design to confirm it.** Read strictly, the pick is the spot with the very most houses in reach, and those are houses a send cannot take: on planet 7 that spot has 24 in reach and 1 send (planet 3: 25 and 0), and over six runs there one roof was aimed and none planned. Setting `startHouses` in the data above any count (say 999) gives the strict reading, with sends only breaking ties.

| Planet (landing 3, medium) | Houses in roof reach | With a send | From the game's start | Cost |
| ---: | ---: | ---: | ---: | ---: |
| 7 | 12 | 4 | 4,269 units | 64 ms |
| 12 | 18 | 6 | 28,701 | 39 ms |
| 3 | 21 | 4 | 14,572 | 47 ms |
| 13 | 16 | 4 | 55,152 (the far side) | 37 ms |
| 17 | 22 | 5 | 5,936 | 22 ms |

Every planet has a spot with 10 or more. The search is the whole ring at under 100 ms, so no radius cap is needed (times taken on a busy PC).

## Encounter's interface (all in `WorldBrunt`)

| Call | Gives |
| :--- | :--- |
| `roofOn()` | the switch (`setRoof(true)` for a tool) |
| `roofCandidates(S, D)` | the houses a felled body `D` may be sent into, nearest first: standing, under five floors, rows 1 or 2, never a barred landmark, in reach (30 bh), roof 1 bh or more below him, in the depth band |
| `aimDown(S, A, D, S.buildings[bi], force, tierF)` | a plan or null. `{"ux", "uy" (below 0), "fm": 1, "name": "ROOF SMASH", "roof": true, "deg", "brunt": {...}}`. Pass it to `DirLaunch.doLaunch` as it is; `bruntScore` reads it |
| `roofStart(S, S.fighters[0].x)` | the start pick above. Move the seats there before the pack spawns, keeping their height above ground |

**Encounter still has to:** apply the cone (`DirLaunch._coneAt`, 20 degrees) and the side rule to each candidate, as for BUILDING SMASH; ask only for a felled pack body; order the houses by care and stop at the first plan; add "ROOF SMASH" to the "down" sends; hold the 3 s ration a seat; tune the score; lean the pack toward the town (section 1b). `launch.gd`'s pity counter reads the name "BUILDING SMASH" only.

## What happens on a roof send

- **Arcs:** up to three, each solved for the angle (10 to 70 degrees below level) that passes through the middle, the near quarter or the far quarter of the roof. It counts if it enters the roof or the top third of the near wall at 500 or more, within 30 bh.
- **The plan is the outcome:** the live hit uses the same entry test.
- **The house** collapses by the house rules (its memory, the splash on neighbours, the usual `building_hit` event), as half a link.
- **Then the street:** he keeps falling, slowed along the street so he lands inside the footprint or within 1 bh past it, square enough to the ground to dig a crater.

Ruled yes in section 1b: no hit-stop; he goes to the house's own depth; a path through another standing building is refused; a house breaks at any arrival speed; no ricochet, chain or lodge.

## Proof

- `roof_send_check` ("ROOFSEND: 0 check(s) failed"): switch off gives nothing and the data hash is as before; every candidate obeys the rules; no plan beyond 30 bh or outside 10 to 70 degrees; of 47 sends flown, 47 broke the planned house, 0 other buildings were hit, 47 landed inside the footprint or just past it (worst 62 units past), 44 cratered (the others skidded on slopes); the start has 10 or more houses in reach on each of the five planets, `roofCandidates` counts the same there, and asking changes nothing. The negative control (the same sends without the roof mark) fails four rows.
- Switch off: GDScript parity golden check passed. `brunt_check`, `horde_check` (226 of 226), the data validator and its self-test, and the check list pass (`a4c22a7a5` plus the park).
- Cost of a send (a busy PC): `roofCandidates` 0.2 ms; `aimDown` 0.03 ms for a house out of reach, up to 4 ms for one it flies; stop at the first plan.

## Not mine, for the record

The look (the roof breaking as he enters it) is Rendering's gate. The replay data hash carries `roof.json` only while the switch is on. When Encounter wires it on, a Pile-On golden may move: Simulation's to certify.
