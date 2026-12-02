# lan-kit-readme then lan-setup-hello, stacked (Netcode, 2026-12-02)

**Tree.** A scratch copy of main 53a0a6ce with `lan-kit-readme.patch` (`e5fc50c4d632`) and then `lan-setup-hello.patch` (`4d50d98b5484`), in the order they land. The runs went through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once. No SCRIPT ERROR lines.

| File | Command (after `--script res://net/tools/...`) | Result |
|---|---|---|
| lan_check.txt | `lan_check.gd` | **LAN: 0 check(s) failed.** Out of step: both PCs saved a report by themselves, marked desync. The offer: the joiner adopted the host's seed 4242 and touch-down 1, and the full SimHash agreed at all 19 checkpoints both PCs hold. 10 hostile offers were refused before anything was built. 465 s |
| lan_check-negative.txt | `lan_check.gd -- --negative-control` | **LAN: 0 check(s) failed**, every control caught, the three new ones among them (the worlds not compared, the out-of-step save off, a joiner that keeps its own match). 222 s |
| transport_check.txt | `transport_check.gd` | PASS: 0 failures |
