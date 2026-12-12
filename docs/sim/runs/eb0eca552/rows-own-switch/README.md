# The six restaged rows: the runs (Simulation, 2026-12-12)

The proof for [docs/sim/pending/rows-own-switch](../../../pending/rows-own-switch/README.md), which says what changed and why.

- [gates.txt](gates.txt): every run, with the rows as they print.
- [scripts/flip_trial.mjs](scripts/flip_trial.mjs) and [scripts/flip_lan.mjs](scripts/flip_lan.mjs): turn a scratch copy of main into Orb's full state, with Tools' own code (`node flip_trial.mjs <tree>`, then `node flip_lan.mjs <tree>`). Never point them at the repo.
