# trial-setup re-cut runs (Netcode, 2026-11-30)

**Tree.** A scratch copy of main 53f524bc with Simulation's beam-segments applied in its order: `beam-segments.patch`, `grant-encounter-beam-segments.patch`, then Tools' `grant-tools-beam-segments-3d96f134.patch`. On top of those, the re-cut `trial-setup.patch` (`498ad315505d`) and `trial-digest.patch` (`dd0817e1381b`).

**What changed from the first cut.** `dev_keys` is now in `NetTrial.NOT_SIM`. Main's `dev_keys` row (23d32119) is a `ui/data/features.json` switch that no match reads, and the first cut refused it as unknown.

**How they ran.** Each through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once, after one `--import`. About 20 other sessions' Godot processes were running, so the times are not estimates of anything. The logs are the runs' own output, unedited. There is no SCRIPT ERROR line in any of them.

| File | Command (after `--script res://net/tools/...`) | Result |
|---|---|---|
| rollback.txt | `rollback_check.gd -- --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | PASS: 120 hash comparisons, 0 failures; 2 streams, 2 grabs (1 clinch, 1 throw), 3 ballistic shots; 395 s |
| rollback-negative.txt | `rollback_check.gd -- --setup=trial --seeds=2 --ticks=600 --hash-every=30 --profiles=p120,far --negative-control` | PASS: 4 of 4 caught; 508 s |
| desync.txt | `desync_check.gd -- --setup=trial --seeds=2 --ticks=900 --profiles=lan,p120` | PASS: 8 runs, 0 failures; coverage 64 of 64; caught the stream at 660, the ballistic shot at 240 and flee's wind at 180; 1,515 s |
| desync-negative.txt | the same with `--negative-control` | PASS: 12 of 12 caught, the stream-blind digest among them; 2,028 s |

The events, checkpoints and object counts are the same as in the first cut's record (`docs/net/runs/a213442b/trial-setup/`).
