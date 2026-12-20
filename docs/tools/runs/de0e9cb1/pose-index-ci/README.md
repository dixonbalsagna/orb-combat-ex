# pose-index-ci: the pose index check in CI (Tools, 2026-12-20)

Use `pose-index-ci.patch` (sha1 4c00566a) **instead of** `docs/sim/pending/swing-index/grant-tools.patch`. It lands with `swing-index.patch`, which adds the script.

Same two steps, in `godot-parity-c` instead of `godot-states`: `godot-states` has run up to 28.6 of its 30 minutes, `godot-parity-c` up to 21.7 (seven runs).
The pair takes about 72 s on Simulation's PC. 0 CR bytes.
