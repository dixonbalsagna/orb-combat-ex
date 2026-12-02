# Simulation's well grant to Netcode, checked on the network stack (Netcode, 2026-12-02)

**What was reviewed:** `docs/sim/pending/well/grant-netcode-well.patch` (sha1 560bbf50, 44 lines), which sits on Simulation's `well.patch` (sha1 8330b866):
- `net/tools/trial.gd`: the trial setup knows `well` by its setup key.
- `net/desync.gd`: the digest reads each fighter's well and the draw's arm while `S.wellOn`, as SimHash does.
- `net/tools/desync_check.gd`: the coverage row reads the well's fields.

**Accepted as it is.** Rollback needs nothing: `NetSnapshot` copies every field of the state by reflection, the well's included.

**Tree.** A scratch copy of main dccecb86 with, in order:
1. Netcode's eight parks: `lan-kit-readme`, `lan-setup-hello`, `lan-states`, `lan-discovery`, `lan-rematch`, `enet-trial`, `net-addr-check`, `net-ci-moves`.
2. Then `well.patch`, `grant-tools-well.patch` and `grant-netcode-well.patch`.

The other order (the well and its grants first, then the eight) also applies cleanly and gives the same files.

Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once. No SCRIPT ERROR lines, and no socket opened. The two-PC network check's trial row is CI only, so its straight runs were played by a probe instead.

| File | Command | Result |
|---|---|---|
| desync.txt | `desync_check -- --setup=trial --seeds=auto --ticks=720 --profiles=lan,p120` (net-7's row) | Seed 3 picked. Coverage 73 of 73 fields, the well's included. PASS, 10 runs, 0 failures |
| desync_neg.txt | the same, `--profiles=lan --negative-control` | PASS, 2 of 2 caught |
| rollback.txt | `rollback_check -- --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | PASS, 120 comparisons, 0 failures; 1 stream, 3 grabs, 3 ballistic shots |
| rollback_neg.txt | `rollback_check -- --setup=trial --seeds=2 --ticks=600 --hash-every=30 --profiles=p120,far --negative-control` | PASS, 4 of 4 caught |
| probe.txt | a scratch probe: the touched scripts compiled; `NetTrial.apply`; `NetStraight.run` seed 2, 900 ticks, delays 2, 4, 6 and 8 (enet-trial's CI row) | All compile. Every kind happens at every delay (1 to 2 streams, 2 to 3 grabs, 3 ballistic shots); nothing missing, so seed 2 still serves the ENet trial row with the well on |
