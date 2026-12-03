# lan-rematch runs (Netcode, 2026-12-02)

**Tree.** A scratch copy of main 3fc79db8 with, in order:
- `lan-kit-readme` (`7ef9bb4698b9`);
- `lan-setup-hello` (`57d62367be73`);
- `lan-states` (`aafb63702310`);
- `lan-discovery` (`fce85cbba5a9`);
- `lan-rematch` (`869705f19073`).

Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once. No SCRIPT ERROR lines. transport_check.txt ran before the fix to the rematch's old session, which it doesn't reach.

| File | Command (after `--script res://net/tools/...`) | Result |
|---|---|---|
| lan_check.txt | `lan_check.gd` | **LAN: 0 check(s) failed**: the rematch (both on match 1, the same new seed, the new match agreeing; states over_waiting, friend_wants_rematch, starting); the lost-again rematch; leave after and in the match. Exit 0, 565 s |
| lan_check-negative.txt | `lan_check.gd -- --negative-control` | **LAN: 0 check(s) failed**, the rounds control caught. Exit 0, 249 s |
| transport_check.txt | `transport_check.gd` | PASS, 0 failures |

**The first run** (not kept) passed every row, but both lan_check runs crashed at exit (139): a rematch let go of the old session with its checkpoint hashes still running on worker threads. The rematch now closes the old session first.
