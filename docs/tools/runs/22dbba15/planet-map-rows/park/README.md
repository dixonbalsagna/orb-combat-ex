# planet-map-rows: the planet map and "Where you flew" in Orb's builds (Tools, 2026-12-11)

The EP's brief. `planet-map-rows.patch` (sha1 1f483dad, 0 CR) adds two rows to `tools/trial-switches.json` and changes nothing else. Built on df3b236a9; applies on 22dbba15f.

| Row | Switch (`ui/data/features.json`) | Orb's line (UI's help wording, Legal RL-391, RL-392) |
| :--- | :--- | :--- |
| `planet_map` | `features.planet_map` false to true | Planet map: a small globe at the top left with a red line where you have flown. Settings, Planet map, picks Off, Small, Medium or Large. |
| `planet_map_over` | `features.planet_map_over` false to true | Where you flew: at the end of a match, a card shows your whole flight on two globes. |

Owner of both: UI. Both are off on main.

`planet_map_over` has `needs: ["planet_map"]`: a plain `--trial` turns both on, and naming only `planet_map_over` is refused with "name both". Naming only `planet_map` is allowed (the map without the end card).

## Proof (scratch clone)

- `trial-switches.mjs --check`: 16 rows fit the tree. Self-tests: trial switches 12, build changes 14, local build 53, 0 failed.
- A real `--lan --trial --feature dev_keys=on` build (the scratch commit holds the patch): exit 0; both switches read `ON` from the built program's own data, "16 trial switch(es) asked for are on"; the record's "what changed" since 4007188e lists exactly these two, each with the line above.
- Not done: nobody has looked at the map or the end card in the built game.
