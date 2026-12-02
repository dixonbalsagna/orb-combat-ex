# lan-states runs (Netcode, 2026-12-02)

**Tree.** A scratch copy of main 00b00dc0 with, in order:
- `lan-kit-readme` (its first cut `e5fc50c4d632`; the re-cut `7ef9bb4698b9` changes only the kit's words and its note, which no Godot check reads);
- `lan-setup-hello` (`57d62367be73`);
- `lan-states` (`aafb63702310`).

Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once. No SCRIPT ERROR lines.

| File | Command (after `--script res://net/tools/...`) | Result |
|---|---|---|
| lan_check.txt | `lan_check.gd` | **LAN: 0 check(s) failed.** The states:<br>• a clean pair: host waiting, ready, starting, off; joiner ready, starting, off;<br>• the host 30 frames late: the joiner calling, ready, starting, off;<br>• the warning: at frame 240 neither session started, the host host_ready, the joiner join_warning (with the match); after accept_warning() the match started and agreed;<br>• a friend quiet 5 s: silent, back, never gone;<br>• a friend gone: silent, gone;<br>• a pause: paused_by_friend;<br>• out of step: saved true on both;<br>• failure reasons: version, files and slow from a hello, world on the world rows, files on every hostile offer, and port and no_answer for a host and a joiner whose link didn't open.<br>587 s |
| lan_check-negative.txt | `lan_check.gd -- --negative-control` | **LAN: 0 check(s) failed**. New controls: the events off raised 0 states on both PCs; the warning gate ignored let both sessions start before frame 240. 300 s |
| transport_check.txt, transport_check-negative.txt | `transport_check.gd`, and with `--negative-control` | PASS; 4 of 4 caught |
| desync_check-default.txt | `desync_check.gd -- --seeds=1 --ticks=600 --profiles=lan,p120` | PASS: 18 runs, 0 failures |
| rollback_check-default.txt | `rollback_check.gd -- --seeds=1 --ticks=600 --hash-every=30 --profiles=lan,p120` | PASS: 80 hash comparisons, 0 failures |

**The first run** (not kept) failed two rows:
- **A real fault, the warning gate.** A held joiner still agreed the delay when the host's hello came in, became done, and answered from the done branch, so its match started anyway. Fixed: a held joiner doesn't agree until it's released, and agrees on its first step after.
- **The test, not the code: "join_calling" on the loopback.** The host's first ping reaches the joiner within its first frame, so the clean pair never showed the joiner calling. It is now checked with the host starting 30 frames late.
