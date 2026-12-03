# net-addr-check runs (Netcode, 2026-12-02)

**Tree.** A scratch copy of main dccecb86 with, in order:
- `lan-kit-readme` (`7ef9bb4698b9`);
- `lan-setup-hello` (`57d62367be73`);
- `lan-states` (`aafb63702310`);
- `lan-discovery` (`fce85cbba5a9`);
- `lan-rematch` (`869705f19073`);
- `enet-trial` (`b2124b838101`);
- `net-addr-check` (`412c632caade`).

Every run went through `tools/godot-run.sh`, headless, below normal, at most 3 of my Godot processes at once. No SCRIPT ERROR lines. **No socket was opened:** `enet_check` and `discovery_check` are CI only, and the probe only compiled them.

| File | Command (after `--script res://...`) | Result |
|---|---|---|
| compile-probe.txt | a scratch probe that loads `discovery_check`, `enet_check`, `enet_peer`, `enet_transport` and `addr_check` | All five compile. Exit 0 |
| addr_check.txt | `net/tools/addr_check.gd`, on a fresh data folder | PASS, 0 files read (nothing to read). Exit 0 |
| addr_check-negative.txt | `net/tools/addr_check.gd -- --negative-control` | PASS: the 3 planted lines in files found, 0 clean lines flagged; in memory, 6 of 6 found (the IPv6 kinds and both codes), 7 of 7 clean lines passed. Exit 0 |
| addr_check-need-empty.txt | `addr_check.gd -- --need-peers=4 --need-discovery`, on a fresh data folder | FAIL as it should: 0 peer logs, and no discovery lines. Exit 1 |
| addr_check-seeded-clean.txt | the CI row's arguments, on a kept data folder seeded by a scratch script: 4 clean peer logs, and the seeding run's own Godot log (rotated by the scan's own start) with discovery_check's two lines | PASS: 4 peer logs and 1 Godot log read, discovery's lines found, nothing else |
| addr_check-seeded-planted.txt | the same, with a documentation address (RFC 5737) in the seeding run's own log | FAIL as it should: "an IPv4 address in logs/godot&lt;date&gt;.log, line 5", the text not printed |

The two seeded runs show the scan's real paths: user://enet_check/, user://logs/ after Godot's rotation, and its own log skipped. Their exit codes weren't captured (the launcher was called directly); the exit code of a FAIL is shown by addr_check-need-empty.txt.

**Also checked:** a Godot run with `--log-file` writes its log there and makes no user://logs folder, so enet_check's peers can't rotate their parent's logs away.
