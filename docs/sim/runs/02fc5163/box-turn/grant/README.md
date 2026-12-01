# Box-turn: the grant to Encounter, run records (Simulation, 2026-12-01)

For `docs/architecture/pending/box-turn/grant-encounter-box-turn.patch`. The tree is a clean export of 02fc5163 plus `box-turn.patch` (re-cut `ea76d216`) and the grant. Runs were headless, below normal priority, one Godot job at a time, with a fresh data folder each.

- `knock_wall_check.txt`, `launch_cone_check.txt`, `arc_check.txt`, `walk_check.txt`, `phrase_check.txt`, `chase_tap_check.txt`, `beam_ai_check.txt`, `swing_check.txt`: 0 failed, each.
- `box_turn_check.txt`: 0 failed, with the `footIn` row.
- `golden.txt` and `golden-moves-vs-main.txt`: the same 5 planet matches as box-turn alone, the same file (sha256 `e1cf1042ac43f055dc23e015f758833d2e641bc6cce3e5c8055dc076755ffeff`).
- `director-probe.txt`: the turned branches called on 415 turned buildings after a 30° turn (`scripts/box_dir_probe.gd`, run from a copy in the tree's `sim/core/tools/`).
- `scripts/`: the runner (`bt_dir.sh`) and the cut-and-prove script (`bt_cut.sh`).
