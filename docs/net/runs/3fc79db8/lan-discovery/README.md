# lan-discovery runs (Netcode, 2026-12-02)

**Tree.** A scratch copy of main 3fc79db8 with, in order:
- `lan-kit-readme` (`7ef9bb4698b9`);
- `lan-setup-hello` (`57d62367be73`);
- `lan-states` (`aafb63702310`);
- `lan-discovery` (`fce85cbba5a9`).

Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once. No SCRIPT ERROR lines. No socket was opened: discovery ran on lan_check's in-memory home network, and `discovery_check` (UDP, CI only) was only loaded by a probe, which compiled it and `discovery_udp.gd` without running them.

| File | Command (after `--script res://net/tools/...`) | Result |
|---|---|---|
| lan_check.txt | `lan_check.gd` | **LAN: 0 check(s) failed**:<br>• the codes (254 of 254; 15,240 of 15,240 mistakes refused);<br>• discovery (one game listed, every bad answer left out; ageing none, waiting, quiet, none);<br>• one friend;<br>• the code and addresses kept out of the LAN log;<br>• `find()` and `join()`.<br>497 s |
| lan_check-negative.txt | `lan_check.gd -- --negative-control` | **LAN: 0 check(s) failed**; with the answer checks off, 4 games listed. 244 s |
