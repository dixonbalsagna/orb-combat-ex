# rings-grant: the grant for Simulation's rings step 1 (Tools, 2026-12-20)

Use `rings-grant.patch` (sha1 ba20220c) **instead of** `docs/sim/pending/rings/grant-tools.patch`. It applies after `rings.patch`, on 5b26c6f45. 0 CR bytes.

The same five files. The one change: the two `rings_check` steps are in `godot-parity` (up to 22.4 of its 30 minutes), not `godot-states` (up to 28.6).

Data job 43/43; `check-scripts-table --check` lists the script; 10 wrong values of `data/fight/rings.json` rejected. The schema does not require `rejoinGap` below `partGap` (the validator has no rule between two numbers).
