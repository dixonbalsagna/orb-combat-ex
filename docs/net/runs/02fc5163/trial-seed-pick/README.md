# trial-seed-pick runs (Netcode, 2026-12-01)

**Tree.** A scratch copy of main 02fc5163 (window 3 landed in f7444032) with `trial-seed-pick.patch`.
- desync-trial-negative-auto.txt and desync-trial-negative-auto-lan.txt ran the parked code (`237dff01fa1b`).
- The other two ran it one edit earlier: the same pick, but its line had no time.

**How they ran.** Each through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once, after one `--import`. Other sessions' Godot jobs were running too. The logs are the runs' own output, unedited. There is no SCRIPT ERROR line in any of them.

| File | Command (after `--script res://net/tools/desync_check.gd --`) | Result |
|---|---|---|
| desync-trial-auto.txt | `--setup=trial --seeds=auto --ticks=720 --profiles=lan,p120` (net-7's row) | Picked seed 3, passing over 1 (no streams, grabs) and 2 (nothing for stream to change). PASS: 10 runs, 0 failures; coverage 65 of 65; caught the stream and the trial beam's reach at 660, the ballistic shot at 420 and flee's wind at 180; 859 s |
| desync-trial-negative-auto.txt | the same with `--negative-control` | Picked seed 3 in 18.7 s. PASS: 4 of 4 caught; 362 s |
| desync-trial-negative-auto-lan.txt | `--setup=trial --seeds=auto --ticks=720 --profiles=lan --negative-control` (net-7's control, on lan only) | Picked seed 3 in 20.0 s. PASS: 2 of 2 caught (stream-blind and space-blind); 192 s |
| desync-trial-auto-every30.txt | `--setup=trial --seeds=auto --ticks=720 --every=30 --profiles=lan,p120` | Picked seed 3, passing over 1 (no streams, grabs) and 2 (flee_wind heals by its checkpoint, as the real row on seed 2 showed in `docs/net/runs/5efdcff3/trial-w3/`). PASS: 10 runs, 0 failures; 46 checkpoints matched; 864 s |
