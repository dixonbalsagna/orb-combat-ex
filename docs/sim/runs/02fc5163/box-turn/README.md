# Box-turn step 1: run records (Simulation, 2026-12-01)

For `docs/architecture/pending/box-turn/`. The tree is a clean export of 02fc5163 plus `box-turn.patch`. Runs were headless, below normal priority, one Godot job at a time, with a fresh data folder each.

- `box_turn_check.txt`: 0 failed.
- `box_turn_check_negative.txt`: the negative control, which fails all 5 corner rows as it must.
- `swing_check.txt`: 0 failed.
- `golden.txt` and `golden-moves-vs-main.txt`: the golden on the tree, and what moves against main's (5 planet matches).
- `first-turn-probe.txt`: for each of the golden's planet matches, the tick the line first leaves the first frame's, its first swing, and its first flight at a turned footprint (`scripts/box_first_turn.gd`).
- `cost-probe.txt`: the pose loop with and without footprints, and `meets` and `span` per call, turned and square (`scripts/box_cost.gd`). The PC was busy, so these are rough.
- `scripts/`: the runners (`bt_go.sh`, `bt_reg.sh`) and the two probes. Each probe was run from a copy in the tree's `sim/core/tools/`.
