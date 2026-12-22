# Parked, off, not run: ice caps by temperature

World, 22 December 2026. Step 4 of Research's order. What it does: `docs/world/ice-caps.md`.

| Patch | Owner | What |
| :--- | :--- | :--- |
| `ice-caps.patch` | World | `sim/world/ice.gd`, two small hooks (`climate.gd`, `planet.gd`), `ice.json` (off) with its schema and map line, the check, its lines in `world-checks.json` and `world-statics.json`, this page's doc |
| `grant-tools-cases.patch` | Tools | Four schema cases in `tools/fixtures/cases.json` |

**Status:** the data check passes (376 files, 0 errors) and both list checks pass. **No Godot run: the scripts have not even been parsed.** The check's thresholds are guesses until its first run. Owed: the check and its control, `climate_check`, the hash standing still with the switch off, the `.uid` files.

**Order:** it applies on the commit it was cut on. It shares the run line of `world-checks.json` with the other ground parks: keep every name.
