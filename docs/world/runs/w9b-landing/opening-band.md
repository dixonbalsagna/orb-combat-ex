# Park: the opening moves to the town's edge, 2,400 to 3,100 (World, 2026-12-07; Game Design's window 8 ruling; rides the mood window)

| File | sha1 | What |
| :--- | :--- | :--- |
| `opening-band.patch` | 633300c472d5 | `data/biomes/planet.json` `touchClear` 4876 to **2400**, `touchReach` 6600 to **3100**; `sim/world/tools/planet_vectors.json` re-pinned (the pick rows); `touch_clear_check` and `dials_check` follow the data's floor instead of 4876; `blockcheck`, `campaign_check`, `directcheck`, `floor_walk_probe` pinned to the old opening (`WorldPin.oldOpening()`, as the 17 before) |
| `opening-band-sizes.patch` | f53d51ffaa91 | `data/biomes/sizes.json` `spawnReach` 6600 to 3100 (tiny, small, big, huge), so the same band holds at every size. Separate so it can be dropped |

Apply on the window 9 tree (checked on a fresh export of s482; main lacks `dials_check.gd` until window 9 lands). **Golden moves:** new `sim/core/test/golden.json` sha256 **b7b7926ad91636131a8c1cbd4bcd72a5fbd0489e117896926aa42c9a36d45940** (made with `golden.gd` on s482 with this park; `parity.gd` passes on it). It does not depend on the sizes patch. If what lands as window 9 differs from s482, Simulation remakes it.

**Values: the in-window step, with one change.** The ruling's 1800/3000 failed the places bar, so `touchClear` is 2400; the reach is 3100, not 3000, because the same ruling asks the reach to be at least 700 over the floor.

## Medium, 96 matches a cell, switches off / on (QA's own collector and sum; `docs/world/runs/opening-band/`)

| Row | 1800/3000 | **2400/3100** | Needed |
| :--- | :--- | :--- | :--- |
| By a building, share of the fight | 46.7 / 48.5% | **50.9 / 43.4%** ok | 35 to 65% |
| First time by a building, median | 69 / 58 s | **43 / 69 s, FAILS** | 30 s or less |
| Never by a building | 0 / 0 | **0 / 0 of 96** ok | 2 of 96 or fewer |
| Places bar: over 30% / over 50% | 9.4% and 1 / 7.4% and 1: fails | **1.0% and 0 / 2.1% and 0** (highest 47.1 / 34.5%) ok | at most 10%, none over 50% (binds) |
| Length median / p10, s | 344 / 284; 345 / 288 | 336 / 279; 331 / 274 | (the wear's, not this park's) |

The reach-2500 step does not apply (the share is above 35%).

**Why the first building is still late.** The band is measured on the sphere, to the nearest place's edge, but the fight runs on a ring. On the default world (planet 7, touch 3) the distance along the ring to the first building the fight can reach is 2,072 units at 2400/3100 (9,699 at window 8, 6,688 at 1800/3000, 21 with the rule off). No value of the two numbers guarantees a town **on the ring**: that needs a picker rule (the ring must pass the opening's nearest place), which is code, not data. I can build it for a later window if Game Design wants the 30 s row.

**Reported beside it, section 5c at Easy** (60 matches over 10 planets): places visited **1.82** (band 2 to 4; 1.53 at window 8, 2.52 at window 7), and the places bar there fails (15 of 60 over 30%, 2 over 50%, highest 68%; window 7 was 18 of 60, none over 50%). The bar binds at Medium, where it passes.

## The band at each size (2,400 to 3,100)

Medium 40 of 40 openings in the band; big 20 of 20; small 18 of 20 (2 short of the floor, the nearest 1,556: small planets have little ground that far from every place). No opening without a ring the picker accepts.

## Checks

Every world check (112 names) on the window 9 tree with the park: 0 failed in each, after the vectors re-pin and the four new pins (`world-checks.txt`: the first run left `docs/` out of its tree, which `ringpick_check` reads). `parity.gd` passes on the new golden. Not run: Rendering's gates; the look (the default opening moves again).

## NEEDS FROM EP

- Land `opening-band.patch` (and `opening-band-sizes.patch` unless Game Design wants the sizes' reach left at 6,600) in the mood window; Simulation certifies the golden above.
- Game Design: the 30 s row fails (43 / 69 s) and needs the picker rule to meet it; the places-visited row at Easy is still 1.82.
- Orb's look at the new default opening (it moved from the forest shore).
