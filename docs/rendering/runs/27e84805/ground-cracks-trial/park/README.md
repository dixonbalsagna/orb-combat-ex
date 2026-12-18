# Ground cracks in Orb's copy: Art's three numbers and a trial row

Rendering, 18 December 2026, on the EP's ask. G1, cracks in the ground's own pixels ([runs/891c26f5/ground-cracks](../../runs/891c26f5/ground-cracks/), landed off as 9d3b4faf4), goes into Orb's next copy through a trial row. Art's town read is in this park too (`docs/art/crack-tones.md` section 5): keep the tones, lips and slabs, and change three numbers.

## The change

**Art's numbers** (`data/render/ground-cracks.json`):

| Key | Was | Now |
| :--- | :--- | :--- |
| `reach.radii` | 1.25, 1.5, 1.8 | 1.2, 1.35, 1.5 |
| `styles.slabs_tilted.shatterLines` | 1, 2, 3 | 1, 2, 2 |
| `lines.bandNoLip` | 150 | 220 |

Throat contrast is unchanged, as Art asked.

**The row:**
- `data/render/ground-cracks.json` gets `"enabled": false`.
- `main.gd` turns G1 on when it's true, or by `RenderLook.GROUND_CRACKS` or `gcracks`. `nogcracks` still turns it off.
- Tools: the `ground_cracks` row after `ground_depth`, and the schema's `enabled`.
- Netcode: `ground_cracks` in NOT_SIM. Only the render reads it.
- With it on, VFX's crack strips are off (`host.vfx.ground_cracks`, already in G1).

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `ground-cracks-trial.patch` | Rendering | `render/core/main.gd` (one line), `data/render/ground-cracks.json` (the key, Art's three numbers, the note) |
| `grant-tools.patch` | Tools | `tools/schemas/render-ground-cracks.schema.json` (`enabled`), `tools/trial-switches.json` (the `ground_cracks` row) |
| `grant-netcode.patch` | Netcode | `net/tools/trial.gd` (`ground_cracks` in NOT_SIM, and its note) |

All three apply on 4cbd29817, checked on a clean copy of HEAD's files.

## Checks

On a scratch copy of 4cbd29817 with the patches, in Orb's state (`tools/orb-state.mjs`: 40 keys of 37 rows, 0 wrong). There the row turns the cracks on beside G2a, swing-line, the tips and the lens. One Godot job at a time, below normal priority.

- **crater_still, tile, fore_line, ground, ground_marks, ground_cracks and drawn `--tiles`** all pass, with 0 SCRIPT ERROR. crater_still passes all its rows, its swing row included.
- **CI's data job** (41 node steps) passes. The git-listing steps ran with a throwaway scratch repo.

## Flash

- **The stretch:** Orb's state with the row on, pileon1, seed 12345, ticks 1 to 400.
- **The fixture:** the scratch capture hook digs a crater at the camera's ground point every 90 ticks, energies 1, 4.3 and 9 (G1's record has the method), so cracks grow in view in both modes.
- **The pairing:** cracks on by the data against the same build with `nogcracks`, at 1024x768, in both modes.
  - Kept lean at the EP's word, so 960x540 wasn't taken this time. G1's record read both sizes, with cracks on equal to off at each.
  - 4 captures, one at a time at quiet minutes, 6.2 to 6.8 frames a second, all valid. Read at scale 1 and 2.

| Mode | Cracks on | Cracks off |
| :--- | :--- | :--- |
| reduced | PASS (1.5/1.5/0.5; half 1.5/1.5/0.5) | PASS (the same) |
| normal | PASS (2/2/0.5; half 1.5/1.5/1) | PASS (the same) |

Each cell gives general / area / 2 s memory. The cracks add nothing; the readings are the new craters themselves.
