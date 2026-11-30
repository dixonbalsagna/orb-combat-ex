# trial-setup runs (Netcode, 2026-11-29)

**Trees.** Scratch copies of main a213442b with Simulation's three beam-segments patches applied.
- "setup" (`ta`) adds `trial-setup.patch`.
- "digest" (`tt`) adds `trial-setup.patch` and `trial-digest.patch`.

**How they ran.** Each through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 Godot processes at once. The PC was shared, so the times are local and not CI's. The logs here are the runs' own output, unedited. No SCRIPT ERROR line in any.

| File | Command (after `--script res://net/tools/...`) | Result |
|---|---|---|
| setup-rollback-1200.txt | `rollback_check.gd -- --setup=trial --seeds=2 --ticks=1200 --hash-every=30 --profiles=lan,p120` | PASS, 0 failures; 2 streams, 2 grabs, 3 ballistic shots; 413 s |
| setup-rollback-negative.txt | `rollback_check.gd -- --setup=trial --seeds=2 --ticks=600 --hash-every=30 --profiles=p120,far --negative-control` | PASS, 4 of 4; 399 s |
| setup-desync.txt | `desync_check.gd -- --setup=trial --seeds=2 --ticks=900 --profiles=lan,p120` | PASS, 6 runs, 0 failures; 640 s |
| setup-desync-negative.txt | the same with `--negative-control` | PASS, 10 of 10; 920 s |
| digest-rollback.txt | `rollback_check.gd -- --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | PASS, 0 failures; 240 s |
| digest-rollback-negative.txt | as setup-rollback-negative | PASS, 4 of 4; 297 s |
| digest-desync.txt | as setup-desync | PASS, 8 runs, 0 failures, the stream caught at 660; 870 s |
| digest-desync-negative.txt | as setup-desync-negative | PASS, 12 of 12, the stream-blind digest among them; 1,147 s |

## Without trial-digest

The digest misses a stream. The same desync row with the stream injection, before the digest read the stream:
- `FAIL stream lan divergence missed (peer 0 did not, peer 1 did not)`, and the same on p120.
- `SimHash` differed at the checkpoint, but the digest didn't.

## Probes (scratch only, not kept)

**Events, before the trial bots.** Seeds 1 to 12, 1,800 ticks, input delay 2, the plain bots: grabs happened on 6 of 12 seeds, once each. Seed 2 had none.

**Events, with the trial bots.** With the trial's A presses, seed 2 had by tick 600 a stream, two reaches, a clinch, a throw and two ballistic shots.

**Ballistic shot lives.** In seed 2's match the shots live 1 to 5 ticks (charged shots at close range): ticks 211 to 215, 343, and 828 to 832. So that injection turns a shot back at its first live tick, instead of waiting for a checkpoint.
