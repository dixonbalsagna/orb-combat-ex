# world-digest re-cut runs (Netcode, 2026-12-01)

**Tree.** A scratch copy of main fb11e17c with `world-digest.patch`, re-cut twice since the first record (`docs/net/runs/e90c513c/world-digest/`):
- **Legal's condition:** the log line shows the other PC's parts as hex digits only (`NetWorld.line`, `_hex`).
- **UI's answer:** the title's sentence now points to the report channel.

`net/world.gd`, `handshake.gd`, `host.gd`, `lan.gd` and `tools/lan_check.gd` were compared with the parked patch's (`d8636c3b1cad`) and are the same, line endings aside.

**How they ran.** Through `tools/godot-run.sh --fresh`, headless, below normal, one Godot process of mine at a time, after one `--import`. The logs are the runs' own output, unedited. There are no SCRIPT ERROR lines.

| File | What | Result |
|---|---|---|
| lan_check.txt | `lan_check.gd`, with the hex-only log line and the first sentence (the sentence is a constant the rows compare by name) | **LAN: 0 check(s) failed**. The same four refusals naming their parts, then a clean pair; 409 s |
| lan_check-negative.txt | `lan_check.gd -- --negative-control`, the parked code | **LAN: 0 check(s) failed**, the world control among them; 178 s |
| log-line-probe.txt | the output of a scratch probe (not kept) | A real world prints its digits. A world whose parts were "a PC's name", "a folder path" and "a network address", with a count of 7.9, prints `g ? t ? s ? n 7`. Other kinds print "?" or digits only. The title's words print as parked |
