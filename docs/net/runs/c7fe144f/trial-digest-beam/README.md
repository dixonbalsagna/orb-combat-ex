# trial-digest-beam, first cut (Netcode, 2026-11-30)

**Tree.** A scratch copy of main c7fe144f (trial-setup, trial-digest and Simulation's beam-hash landed) with the first cut of `trial-digest-beam.patch` (`b14edc3b2461`).

**The first cut.** In this cut the trial's negative control still played every row, the other setups' too. The re-cut (`docs/net/runs/b2a2bc2f/trial-digest-beam/`) changes only that, so the other rows here hold for the parked patch.

**How they ran.** Each through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once, after one `--import`. Other sessions' Godot jobs were running too, so the times are not estimates. The logs are the runs' own output, unedited. There is no SCRIPT ERROR line in any of them.

| File | Command (after `--script res://net/tools/...`) | Result |
|---|---|---|
| desync-trial.txt | `desync_check.gd -- --setup=trial --seeds=2 --ticks=900 --profiles=lan,p120` | PASS: 10 runs, 0 failures; coverage 64 of 64; caught the trial beam's reach at 660 (the only field that differed: `S.beams[0].reachS`), the stream at 660, the ballistic shot at 240 and flee's wind at 180; 1,343 s |
| desync-trial-negative.txt | the same with `--negative-control` (first cut: every row) | PASS: 14 of 14 caught, the space-blind digest among them; 1,648 s |
| rollback-trial.txt | `rollback_check.gd -- --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | PASS: 120 hash comparisons, 0 failures; 287 s |
| desync-default.txt | `desync_check.gd -- --seeds=1 --ticks=600 --profiles=lan,p120` (main's own row) | PASS: 18 runs, 0 failures |
| transport.txt | `transport_check.gd` (the hello at PROTO 8) | PASS: 0 failures |
| transport-negative.txt | `transport_check.gd -- --negative-control` | PASS: 4 of 4 caught |

## With Encounter's struggle-balance

The same tree with `docs/director/pending/struggle-balance/` applied: `struggle-balance.diff`, `grant-tools-schema.patch`, `grant-combat-finishers.patch`. Its seventh trial slot (`DirBeamSpace.N` 7) is read by the digest's whole-`act.dirI` block, so nothing in net/ counts it.

| File | Command | Result |
|---|---|---|
| struggle-balance-desync-trial.txt | as desync-trial.txt | PASS: 10 runs, 0 failures; the same catches at the same checkpoints; 3 streams this time (2 without it); 1,210 s |
| struggle-balance-desync-trial-negative.txt | as desync-trial-negative.txt | PASS: 14 of 14 caught; 1,543 s |
