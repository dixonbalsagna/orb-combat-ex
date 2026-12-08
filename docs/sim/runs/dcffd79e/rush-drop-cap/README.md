# rush-drop-cap on main dcffd79e (Simulation, 2026-12-06)

The proof runs for `docs/sim/pending/rush-drop-cap/` (`rush-drop-cap.patch`, 314c40cd), on an export of main dcffd79e plus that patch alone.
- **How:** the tree's own `godot-run.sh`, headless, below-normal priority, new data folders (the warm golden reuses the cold one's).

**The files:**
- `golden_cold.txt`, `golden_warm.txt`: the two golden runs. Cold and warm give one file, sha256 in `golden-cap-alone.sha256` (`ae48687d…`; main's is `2d3a2e23…`). The file itself isn't kept: the mood window certifies its own.
- `moves_vs_main.txt`: which golden entries move against main's (`golden_moves.py`).
- `viewcam_vs_main.txt`: per match, the checkpoints whose view or camera differ, leaving out the state hash (`scripts/stampfx.py.txt`). Two planet matches play differently; the rest differ only in the new hashed field.
- `parity.txt`: parity through `tools/gate.mjs` with this golden in place: exit 0, 89 rows, 0 FAIL.
- `node_*.txt`: `validate.js`, the determinism lint, the two-fighter ratchet and the fighter-specific ratchet.
- `rdc1.log` and `scripts/`: the runner and the edit, as `.txt`.

**The horde side** is in `docs/sim/runs/dcffd79e/horde-w9/rush-drop-cap-horde/`.
