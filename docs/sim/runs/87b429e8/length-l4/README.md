# Length L4's run records (Simulation, 2026-11-30)

For the park `docs/architecture/pending/length-l4/`. Its piece for window 3 is `length-l4-275.patch` (Game Design ruled 275). The top-level folders here are the read at 250: history, since the 250 cut was dropped. The README there has the results.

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

## `at-275/`: L4 at 275 (Game Design pulled it, 2026-11-30)

The same runs at 275, with `length-l4-275.patch`:
- `l4p.log` is the runner's summary.
- `golden/` has the same contents as above, for 275.
- `length/` holds the `WAVE` lines and `summary.txt`. `brink-250-vs-275.txt` compares the two reads: the brink comes sooner at 275, and the time from the brink to the KO grows.
- `scripts/` has the runner, the 275 edit and the comparison tool.
- `at-275/probe/`: the probe Game Design asked for through the EP, run on the same 32 matches at 275.
  - `scripts/l4_probe.gd.txt` is `wave_read.gd` plus a timeline of the brink and finisher events (made by `l4_probe_make.py`).
  - `wave/` holds its `WAVE` lines, timeline included.
  - `summary.txt`: per match and per cell, the openings on the loser after his brink (kind, time, what became of each) and the finisher contests (time, chance, outcome). Its first line checks that all 32 match the plain read's lengths to the tick.
  - `steps.txt`: opening to finisher start, finisher to contest, and openings that closed with no finisher.
