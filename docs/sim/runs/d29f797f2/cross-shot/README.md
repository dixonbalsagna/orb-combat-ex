# cross-shot: the runs (Simulation, 2026-12-12)

The proof for [docs/sim/pending/cross-shot](../../../pending/cross-shot/README.md), which says what was wrong and what changed.

- [gates.txt](gates.txt): every run.
- [sweep.txt](sweep.txt): every place a fight's record is handed to a call or read for a field, on main before the fix. [scripts/sweep.py](scripts/sweep.py) makes it: `python sweep.py <tree>`. It only reads.
