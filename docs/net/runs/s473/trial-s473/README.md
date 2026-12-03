# trial-s473 runs (Netcode, 2026-12-03)

**Tree.** A copy of the EP's s473 gate tree (main with the s473 list, Controls' strike-fast-settle and Tools' grant `9ddb0b2f`), with `trial-s473.patch` (`88c28f1acfba`). Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once. No SCRIPT ERROR lines, and no socket opened.

| File | Command (after `--script res://net/tools/...`) | Result |
|---|---|---|
| rollback_check.txt | `rollback_check.gd -- --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | PASS, 120 comparisons, 0 failures (the `trial.gd` change alone; `desync_check.gd` isn't loaded by it) |
| desync_check-seeds-1-24.txt | `desync_check.gd -- --setup=trial --seeds=auto --ticks=720 --profiles=lan,p120`, `SEED_PICK_MAX` 24 | FAIL: no seed of 1 to 24 covers the trial |
| desync_check-900-ticks.txt | the same at `--ticks=900` | FAIL: none at 900 either |
| desync_check.txt | `desync_check.gd -- --setup=trial --seeds=auto --ticks=720 --profiles=lan,p120`, `SEED_PICK_MAX` 96 | Seed 26, coverage 73 of 73, **PASS, 10 runs, 0 failures** |
| desync_check-negative.txt | the same with `--profiles=lan --negative-control` | Seed 26, **PASS, 2 of 2 caught** |
