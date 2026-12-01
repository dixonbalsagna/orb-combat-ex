# Length L4's run records (Simulation, 2026-11-30)

For the park `docs/architecture/pending/length-l4/`. The README there has the results.

- `l4.log` is the runner's summary.
- `golden/`:
  - The golden runs' outputs, on three trees:
    - `w2l4`: window 2's tree, 9822a08f plus the six, plus L4;
    - `sl4a`: main 87b429e8 plus length-proposed;
    - `sl4b`: `sl4a` plus L4.
  - `golden_moves.py`'s lists:
    - `moves_l4_vs_w2target.txt`: L4 against window 2's target `7790cd69`;
    - `moves_l4_vs_a.txt`: L4 on top of length-proposed;
    - `moves_a_vs_main.txt` and `moves_b_vs_main.txt`: each tree against main.
  - `sha256.txt` lists every golden file's hash.
- `length/`: the rough read's `WAVE` lines, one file per cell (level, switches, arm), and `summary.txt`.
- `scripts/`: the runners and tools, as `.txt`. The account folder in paths is scrubbed to `<user>`.

For window 2's tree, the runner swapped L4's `wounds.json` into a scratch copy of the EP's gate tree for one golden run. It then put back both files it touched, the wounds data and the golden, and checked them (`l4.log`).
