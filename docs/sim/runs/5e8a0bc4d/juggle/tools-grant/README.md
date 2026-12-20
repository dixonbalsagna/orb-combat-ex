# Simulation's juggle grant, with the Orb's-state run moved (Tools, 2026-12-20)

`grant-tools-v2.patch` replaces `docs/sim/pending/juggle/grant-tools.patch` (645729eb). Apply it after `juggle.patch` (0 CR bytes).

The one difference: the juggle check **in Orb's state** runs in `orb-state-c`, not `orb-state-b`. The check takes about 2.5 minutes. `orb-state-b` has run 23.1 to 28.3 minutes of its 30 on the last four runs; `orb-state-c` 14 to 21.

The schema and the two steps in `godot-parity-c` are Simulation's, unchanged: that job ran 16.5 to 19.6, so about 25 with the check and its control.

Checked on 7e9f70cb4 with `juggle.patch`: data job 43/43, eight wrong values rejected, validate fails without the grant, workflow checks, ci-budgets and check-scripts pass; applies with `enet-stall-ci-v2` and `walls-ci`.
