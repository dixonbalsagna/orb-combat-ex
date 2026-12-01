# Stream carve's run records (Simulation, 2026-11-30)

For the park `docs/architecture/pending/stream-carve/`. The README there has the results. Everything here ran on main 87b429e8, with and without the park's two patches.

- `gate/`: the gate on the build (main 87b429e8 plus both patches).
  - `gate.log` is the runner's summary.
  - The checks' outputs: `golden.txt`, `parity.txt`, `beam_segments.txt`, `wave1_levers.txt`, `rollback_trial.txt` and `desync_trial.txt`.
  - `beam_trial_main.txt` and `beam_trial_build.txt`: `beam_trial_check` at full size on main and on the build. Engine lines are dropped, and the rest is identical.
  - `render15/`: Rendering's 15.
- `read/`: QA's 48 seeds at Medium (`qa/godot/wave_read.gd`, `--wall=900`).
  - `wave_off.txt` holds every `WAVE` line with everything off; `wave_build6.txt` holds the build with the six switches. Each line starts with the run's name (build, arm, first seed).
  - `summary.txt` is `scripts/sc_read_sum.py.txt`'s sum, including the partial wedge read from before ruling (b).
- `moments/`: `scripts/sc_moments.gd.txt`'s pass for the look gate's moments, on the build and on main, both with the six switches on.
- `scripts/`: the run scripts, as `.txt`. The account folder in paths is scrubbed to `<user>`.
