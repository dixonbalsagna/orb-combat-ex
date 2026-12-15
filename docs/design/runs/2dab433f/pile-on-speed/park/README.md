# Pile-On speed: two data changes for Orb's copy (Game Design, 2026-12-14)

The ruling and the reasons: `docs/design/rulings-2026-12-14.md` section 1. Both patches touch only `data/fight/horde.json` (Pile-On only; nothing else reads these keys). Each was made against main at 5df4d468e and passes `git apply --check` there. Applied one after the other on a scratch copy, the file parses and reads the values below.

| Patch | Keys | From | To |
| :--- | :--- | :--- | :--- |
| `circling.patch` | `pack.fodder.speedMul`, `pack.bruiser.speedMul`, `pack.speedster.speedMul`, and the `_pack` note | 0.8, 0.7, 1.0 | 0.35, 0.3, 0.35 |
| `arrival.patch` | `respawn.ticks`, `respawn.speedMul`, and the `_respawn` note | 2, 3.2 | 30, 2.0 |

Either can land without the other. Change 1 matters most.

- **Values are inside the schema** (`tools/schemas/fight-horde.schema.json`: `speedMul` over 0; `ticks` an integer 0 to 3600). No shape changes.
- **Goldens and checks:** any Pile-On golden or `horde_check` row that pins pack positions, arrival ticks or refill timing will move. Encounter and QA say which.
- **`circle_model.py`** is the paper model behind the table in section 1: one body circling a still player under `sim/director/horde.gd` `aiInput` and `sim/core/kick.gd` `move`, plus the wind-up's step-in. It's a model, not the game. Run it with `python circle_model.py`.
- **Proof wanted before Orb's copy:** the rows in section 1 (pack speeds before and after, blows landed, body lost, run length, twelve fodder), and the look gate's side-by-side (ADR 0010), since the change alters what Orb sees.
