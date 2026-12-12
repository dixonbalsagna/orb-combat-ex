# gap-125: the gate records (Simulation, 2026-12-12)

For the park [docs/sim/pending/gap-125](../../../pending/gap-125/README.md): Pile-On's lane gap at Medium, 113 to 125.

- `gates.txt`: every run, one line each, with its FAIL lines. Two runs in it are void and marked so.
- `on-113-against-125.txt`: the switches-on trees' FAIL lines, at 113 against 125.
- `scripts/`: `on.py` (flips the three switches in a scratch tree), `anim_part.gd` (two of `anim_check`'s tests alone, with the staging of tick 240 printed), `nodm.gd` (how much of that row's number is the nod).
