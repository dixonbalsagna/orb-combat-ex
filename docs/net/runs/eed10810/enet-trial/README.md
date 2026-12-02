# enet-trial runs (Netcode, 2026-12-02; no network)

**Tree.** A scratch copy of main eed10810 with `enet-trial.patch`. Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 2 of my Godot processes at once. **No ENet run:** `enet_check` and `enet_peer` open a port, so they run in CI only. No SCRIPT ERROR lines.

| File | What | Result |
|---|---|---|
| events-probe.txt | A scratch probe (not kept): the trial's events in the straight run (no network), seeds 1 to 3, input delays 2, 4, 6 and 8, by tick 600, 900, 1,200 and 1,800, as streams/grabs/ballistic | Seed 2 has all three by 600 at every delay. Seed 1 has no grab by 900 at any delay; seed 3 none at all at delay 8 |
| load-and-straight-probe.txt | A scratch probe (not kept): the three changed scripts loaded (compiled, not run), then `NetStraight.run` with the trial on (seed 2, 900 ticks, delays 2 and 6) | All three load; 900 digests and 15 hashes; 1 stream, 3 grabs, 3 ballistic shots; nothing missing |
| transport_check.txt | `transport_check.gd` (uses `NetStraight.run`, default setup, loopback) | PASS: 0 failures |
| transport_check-negative.txt | `transport_check.gd -- --negative-control` | PASS: 4 of 4 caught |
