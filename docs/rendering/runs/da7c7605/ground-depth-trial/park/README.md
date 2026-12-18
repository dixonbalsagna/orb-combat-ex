# Ground depth in Orb's copy: a trial row (G2a on)

Rendering, 18 December 2026, on the EP's ask. G2a, depth on healthy ground ([runs/798254b7/ground-depth](../../runs/798254b7/ground-depth/), landed as c9ad6e946), answers Orb's "flat, grey ... depthless" directly. So it goes into Orb's next copy through a trial row. It's off on main.

## The change

- **The key.** `data/render/ground-depth.json` gets `"enabled": false`. `main.gd` turns G2a on when it's true, as well as by `RenderLook.GROUND_DEPTH` or the page word `gdepth`. `nogdepth` still turns it off, whatever the data says.
- **The row** (`tools/trial-switches.json`, Tools): `ground_depth`, after `swing_line`. It sets that key to true in Orb's state (`tools/orb-state.mjs`).
- **Netcode** (`net/tools/trial.gd`): `ground_depth` joins NOT_SIM. Only the render reads it (`render/core/ground_depth.gd` and the tile ground's shader).
- **The schema** (Tools): `enabled`, a boolean.

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `ground-depth-trial.patch` | Rendering | `render/core/main.gd` (one line), `data/render/ground-depth.json` (the key and its note) |
| `grant-tools.patch` | Tools | `tools/schemas/render-ground-depth.schema.json` (`enabled`), `tools/trial-switches.json` (the `ground_depth` row) |
| `grant-netcode.patch` | Netcode | `net/tools/trial.gd` (`ground_depth` in NOT_SIM, and its note) |

All three apply on 23a3c1144 (checked on a clean copy of HEAD's files).

## Checks

On a scratch copy of a3615d0af with the three patches, in Orb's state (`tools/orb-state.mjs`: 37 keys of 34 rows, 0 wrong). There the row sets `enabled` true, beside the tips, the rest swing's lens and swing-line, all on. One Godot job at a time, below normal priority.

- **Rendering's tile-ground set, with no page word:** crater_still, tile, fore_line, ground, ground_link, drawn_place, shadow_share, ground_marks, depth, pane, flash and drawn `--tiles` all pass, with 0 SCRIPT ERROR. The data turns G2a on, through `main.gd`.
- **crater_still in Orb's state** now passes all its rows, its swing row included.
- **CI's data job** (41 node steps) passes on the main-data tree.
  - validate passes with the new key.
  - check-scripts-table, lint-horde-default, lint-city-ai and the narration lint ran with a throwaway scratch repo, since they list files with git.

## Notes

- G2a's look gate, flash read and frame cost are on its own record ([runs/798254b7/ground-depth](../../runs/798254b7/ground-depth/)). They were taken in Orb's state with `gdepth`, which is what this row turns on.
- G1 (cracks, `docs/rendering/pending/ground-cracks`) also edits `main.gd`'s switch lines. Whichever lands second needs a re-cut.
