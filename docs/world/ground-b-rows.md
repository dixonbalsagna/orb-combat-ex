# Ground B: crack rows for soil and sand, the record's order, O_MAT (World, 2026-12-18)

For Rendering's [ground-b-plan.md](../rendering/ground-b-plan.md) and the stand-in's ground toy ([prototype/ground-toy/README.md](../../prototype/ground-toy/README.md)). Proposal; Art and Combat can comment. Nothing in the data has changed.

## 1. The rows (data/biomes/craters.json, `classes`)

Today `soil` and `sand` both say `"cracks": "none"`. The schema takes any non-empty string for `cracks` (`biomes-craters.schema.json`), so two new names need no schema change:

```json
"soil": { "radius": 1.0, "depth": 1.0, "rim": 1.0, "steep": 1.0, "cracks": "turned_earth", "ejecta": "clods" },
"sand": { "radius": 1.3, "depth": 0.7, "rim": 0.8, "steep": 0.6, "refill": 0.3, "refillTicks": 180, "embedMul": 1.2, "cracks": "smoothed_ripples", "ejecta": "sand_fan" },
```

What each name means (the toy's rules; the numbers stay in Rendering's own data, as the other five styles' do, not in this file):

| Row | Name | The look |
| :--- | :--- | :--- |
| soil | `turned_earth` | Turned earth out to 1.12 radii with a ragged edge (9, 12, 15 lobes by tier 1, 3, 4); fields near each other join. Thrown earth wedges and clods (the row's `ejecta: clods`). The dry-earth polygons between 0.92 radii and the reach open as cracks at half width **only from the strong blow up** (the toy's tier 3, energy 4.3 and over; a light blow never cracks soil) |
| sand | `smoothed_ripples` | Never a crack. Ripples wiped smooth out to 1.08 radii with a scalloped edge, the wall slumped in steps, ripples bent round the rim, thrown sand wedges (`sand_fan`). A fault on sand is a step only, with no dark line |

A name is a label for the look; `ejecta` already names the thrown pieces, so the two rows' `ejecta` stay as they are.

Not asked, left as they are: rubble, snow, mud, turf, ash and shingle keep `none` (the toy draws only paving, soil, rock, sand and ice). Turf is the plains' grass over soil; Art may want it to share `turned_earth` (its row has `rimKind: peeled_turf`). I'd leave it until Art says.

**Cost of the rows.** `cracks` is a look and the sim never reads it. `craters.json` goes into a replay's data hash only while its `enabled` is true (`WorldContact.dataHash`), and it is false in main's data, so on main's data **no hash, golden or replay moves**. In a state with the module on, the two strings change the data hash like any craters.json edit: old replays are refused. `craters_check` tests the numbers, not the crack names; it needs no change. The render can read a row's name at any time with `WorldCraters.data().classes[look].cracks`, with the module off.

## 2. The crater record's order is stable

A crater record in `S.store` (`WorldStore.add`, 16 numbers):

`[kind=0, px, py, pz, r, depth, rim, energy, t, special, cause, owner, mat, rep, water, sup]`

indices 0 to 15: kind, then the point (1 to 3), radius (4), depth (5), rim (6), **energy (7), t (8), special (9), cause (10)**, owner (11), then the four every record keeps at the end: `O_MAT` 12, `O_REP` 13, `O_WATER` 14, `O_SUP` 15. This is the order Rendering's plan names (energy, t, special, cause after rim). Index 11 is `O_LIP` for a trench or scar and the owner for a crater: it depends on the kind, which is why the render must read by kind.

The order is **stable**: every number is folded into `storeHash` in this order, so a change would move every golden with a crater and refuse every replay. I won't reorder or widen it without telling the EP first, and nothing is planned. The other kinds are in `store.gd`'s head (`KIND_CRACK` 1: ax..bz, intensity, halfWidth, t, owner, its two ends at 1 to 6). It is `STRIDE` 16 and the cap `MAX` 16,384 records.

## 3. O_MAT: read the look class at the centre for now

`O_MAT` is 0 on every record today. Craters by material is off in the data (`enabled: false`), and it is the module that would write the class, so feeding it now would also be a no-op. **My answer: yes, the render reads the class at the crater's centre**, and I'd feed `O_MAT` later, with the module's switch (see below). Two notes for that read:

- Read the **ground's own class** at the centre (the base biome's look), not the class including a later scorch. A beam's burn turns grass to `ash` (`WorldContact.lookAt` follows the strips), so a class read after a scorch could differ from the one at the blow. Reading it once when the mark arrives, as the plan says, is right; a re-read after a rollback should use the same ground-only read, or the same blow could change style.
- A crater whose centre is near a biome border takes the class of that point. The sim's own material for the bowl does the same, so the two agree.

**Feeding `O_MAT` later:** it needs the craters module on (a switch Game Design owns, with `touchBuilt` for planet worlds), the class code written at the slam (`WorldStore.add`'s `mat` argument, which exists), and it moves `storeHash` for every record that gets a class: the golden's planet match (a record with a class) and every replay with a crater. One golden move, taken together with switching the module on, never alone.
