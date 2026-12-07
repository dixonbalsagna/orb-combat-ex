# w8-core-pins: the records (Simulation, 2026-12-07)

**The tree:** a copy of the EP's window 8 tree s480b (main 0fee9b54 plus window 8 with every pin), with `docs/sim/pending/w8-core-pins/w8-core-pins.patch` (4f361d08). The park's README has the reading.

- **The checks with the pins, as CI runs them** (`tools/gate.mjs`, the tree's own `godot-run.sh`, headless, below-normal priority, a new data folder each):
  - `fs.txt`: `field_static_check`, 0 failed;
  - `fs_neg.txt`, `fs_neg_ceil.txt`, `fs_neg_bld.txt`: its three negative controls, each catching its fault;
  - `fc.txt`: `frame_check`, 204 checks, 0 failed;
  - `fc_neg.txt`: its negative control, 6 of 6 caught;
  - `lane_fs.log`, `lane_fc.log`: the runs' times and exits.
- **The probe** (`scripts/w8probe.gd.txt`, scratch only): frame_check's restBy and building-depth rows traced tick by tick.
  - `probe_new.txt`: on the clear opening;
  - `probe_old.txt`: with `WorldPin.oldOpening()`.
- **`scripts/`:** the runner, the probe and the edit, as `.txt`.
