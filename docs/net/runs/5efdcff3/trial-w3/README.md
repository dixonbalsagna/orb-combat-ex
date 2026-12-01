# trial-w3 runs (Netcode, 2026-12-01)

**Tree.** A copy of the EP's window 3 tree: main 5efdcff3 plus lure-brink, brink-hunt, blur-loop, length-l4 275, pad-trim and the certified golden 2c1c2c7d. Its net/ is main's. Nothing in it was changed except a scratch probe script at the tree root (not kept).

**How they ran.** Each through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once, after one `--import`. Other sessions' Godot jobs were running too. The logs are the runs' own output, unedited. There is no SCRIPT ERROR line in any of them.

## The seed probe

`seed-probe.txt` is a scratch probe's output (the script isn't kept). It plays `desync_check --setup=trial`'s straight run for seeds 1 to 12, 1,200 ticks each, and reads it at lengths 720, 900, 1,080 and 1,200 and checkpoint spacings 60 and 30. For each, it shows the tick each trial injection would use (`desync_check._nearCheck`; -1 means none) and the trial's events by then.
- **Seed 2:** its only stream runs from 73 to 162, before the injections may start (tick 120 with a checkpoint at 180), so at a spacing of 60 the stream and beam-in-space injections have nothing at any length.
- **Seed 3:** the only one of 1 to 12 that has every injection and one of each event at 720 ticks and a spacing of 60.
- **Seed 2 at a spacing of 30:** has every injection in the probe, but the real run below shows its flee change heals.

## The rows

| File | Command (after `--script res://net/tools/desync_check.gd --`) | Result |
|---|---|---|
| desync-trial-seed3.txt | `--setup=trial --seeds=3 --ticks=720 --profiles=lan,p120` | PASS: 10 runs, 0 failures; coverage 65 of 65; caught the stream at 660, the trial beam's reach at 660, the ballistic shot at 420 and flee's wind at 180; 2 streams, 1 grab (a reach), 1 ballistic shot; 717 s |
| desync-trial-negative-seed3.txt | the same with `--negative-control` | PASS: 4 of 4 caught (stream-blind and space-blind, lan and p120); 284 s |
| desync-trial-seed2-every30.txt | `--setup=trial --seeds=2 --ticks=720 --every=30 --profiles=lan,p120` (the fallback) | FAIL: flee's wind healed by checkpoint 90 on both profiles, so it tested nothing; the other injections were caught; 716 s |

The rollback rows stay on seed 2. They need no checkpoint crossing, only the events:

| File | Command (after `--script res://net/tools/rollback_check.gd --`) | Result |
|---|---|---|
| rollback-trial-seed2.txt | `--setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | PASS: 120 hash comparisons, 0 failures; 1 stream, 3 grabs (2 clinches, 2 throws), 3 ballistic shots; 196 s |
| rollback-trial-negative-seed2.txt | `--setup=trial --seeds=2 --ticks=600 --hash-every=30 --profiles=p120,far --negative-control` | PASS: 4 of 4 caught; 245 s |
