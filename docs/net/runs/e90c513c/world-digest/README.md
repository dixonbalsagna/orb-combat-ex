# world-digest runs (Netcode, 2026-12-01)

**Tree.** A scratch copy of main e90c513c with `world-digest.patch` applied.
- lan_check.txt and lan_check-negative.txt ran the parked code. The parked patch differs from it only in two comment and doc lines on the cost.
- The other three ran one step earlier, before two lan_check-only changes: the rows' test condition, and the first PC's world built once. Nothing they run changed.

**How they ran.** Each through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once, after one `--import`. Other sessions' Godot jobs were running too. The logs are the runs' own output, unedited.
- No SCRIPT ERROR lines.
- The "resources still in use at exit" line is in main's lan_check and transport_check logs too, with the same counts (13 and 11), for example `docs/net/runs/29a153f5/lan-hash/checks/`.

| File | Command (after `--script res://net/tools/...`) | Result |
|---|---|---|
| lan_check.txt | `lan_check.gd` (1,200 ticks) | **LAN: 0 check(s) failed.** The world rows: the second PC's ground, a far building moved, a building fewer and the match each refused on both PCs, naming the ground, "the towns, laid another way", "the towns, 3365 buildings here and 3364 there" and "the match at its first tick". The moved building left `SimHash` at tick 0 as it was (s 244fe783 on both), so only the towns part saw it. Then a clean pair started; 414 s |
| lan_check-negative.txt | `lan_check.gd -- --negative-control` | **LAN: 0 check(s) failed**, including the new control: with the worlds not compared, the pair on different ground started (both done, neither failed); 194 s |
| transport_check.txt | `transport_check.gd` | PASS: 0 failures (its hosts send their worlds, and they agree) |
| transport_check-negative.txt | `transport_check.gd -- --negative-control` | PASS: 4 of 4 caught |
| desync_check-default.txt | `desync_check.gd -- --seeds=1 --ticks=600 --profiles=lan,p120` | PASS: 18 runs, 0 failures (the loopback sends no world, and two empty ones aren't compared) |

**The first lan_check** (not kept) failed three rows on its own test condition, not on the digest: `"" in text` is false in GDScript, so a row with no extra words to find failed. Its lines named the same parts as above.

## The digest's cost

A scratch probe (not kept) timed `NetWorld.digest` on NetLan's 1v1 setup, planet 7, on the same busy PC:

| Size | Build | Digest | Buildings |
|---|---|---|---|
| Small | 4.2 s | 18 ms | 963 |
| Medium | 5.9 s | 49 ms | 3,365 |
| Big | 13.0 s | 93 ms | 7,267 |
