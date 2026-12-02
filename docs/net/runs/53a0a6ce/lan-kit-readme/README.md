# lan-kit-readme runs (Netcode, 2026-12-02)

**Tree.** A scratch copy of main 53a0a6ce with `lan-kit-readme.patch`. The Godot runs went through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once. No SCRIPT ERROR lines. The kit itself was not run to build a folder: that needs the Windows export and an address of the hosting PC.

| File | Command | Result |
|---|---|---|
| lan_kit-self-test.txt | `node net/tools/lan_kit.mjs --self-test` | **6 checks, 0 failed**:<br>• the README's three paragraphs are in `docs/legal/page-fixed-lines.md` word for word (RL-204's privacy line, then RL-342's log and network paragraphs), under PRIVACY, in that order;<br>• no assurance words;<br>• the note (READ ME FIRST) still carries no privacy line of its own |
| (not kept) | the same, on a copy with "home network" changed to "local network" in the network paragraph | **1 failed** ("the network paragraph is RL-342's, word for word"), exit 1 |
| lan_check.txt | `--script res://net/tools/lan_check.gd` | **LAN: 0 check(s) failed.** Out of step (the second PC's state broken at tick 300): both PCs found it, and each saved a report by itself, marked desync. 474 s |
| lan_check-negative.txt | `... lan_check.gd -- --negative-control` | **LAN: 0 check(s) failed**, with the new control: with the save off (`NetLan.desyncSaves`), both PCs found it and no report was saved, and the check says so. 231 s |

The saved names in these runs read `lan-dev-...`, because a scratch tree has no page stamp. A real LAN folder's stamp gives its commit (`lan-<commit8>-...`), which Tools' make-report gathers.
