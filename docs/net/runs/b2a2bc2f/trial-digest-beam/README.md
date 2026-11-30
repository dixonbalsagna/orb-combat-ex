# trial-digest-beam, the re-cut (Netcode, 2026-11-30)

**Tree.** A scratch copy of main b2a2bc2f with the re-cut `trial-digest-beam.patch` (code as parked; the parked `95795fa88424` adds only a doc paragraph to it).

**What the re-cut changes.** Under `--setup=trial` the negative control plays only the trial's own rows (stream-blind and space-blind). The rest of the first cut's runs (`docs/net/runs/c7fe144f/trial-digest-beam/`) hold for it.

**How they ran.** Each through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once, after one `--import`. Other sessions' Godot jobs were running too, so the times are for comparing rows run side by side, not CI estimates. The logs are the runs' own output, unedited. There is no SCRIPT ERROR line in any of them.

| File | Command (after `--script res://net/tools/desync_check.gd --`) | Result |
|---|---|---|
| desync-trial-900.txt | `--setup=trial --seeds=2 --ticks=900 --profiles=lan,p120` | PASS: 10 runs, 0 failures; 2 streams, 2 grabs, 3 ballistic shots; 1,193 s |
| desync-trial-negative-900.txt | the same with `--negative-control` | PASS: 4 of 4 caught (stream-blind and space-blind on lan and p120); 471 s |
| desync-trial-720.txt | `--setup=trial --seeds=2 --ticks=720 --profiles=lan,p120` | PASS: 10 runs, 0 failures; coverage 64 of 64; the same catches at the same checkpoints (660, 660, 240, 180); 2 streams, 2 grabs, 2 ballistic shots; 962 s |
| desync-trial-negative-720.txt | the same with `--negative-control` | PASS: 4 of 4 caught; 386 s |

The 720-tick rows ran partly side by side with the 900-tick ones, under similar load. Each took about 0.8 of its 900-tick row's time: 0.81 for the desync row and 0.82 for the control.
