# checks-2v2-horde-off runs (Netcode, 2026-12-07)

**Trees:** the same two scratch exports of main `fdc0ed4dc` as `../lan-2v2-horde-off/`, now with both of the park's patches: `lan-2v2-horde-off.patch` (`2c858355e60c`), then `checks-2v2-horde-off.patch` (`42b8f27557ce`).
- **f9:** the horde switch off, as main has it.
- **f9on:** `data/fight/horde.json` `enabled` true.

Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 2 of my Godot processes at once. No socket was opened: no enet, discovery or addr check.

| File | Tree | Command (after `--script res://net/tools/...`) | Result |
| :--- | :--- | :--- | :--- |
| lan_check.txt | f9 | `lan_check.gd` | LAN: 0 check(s) failed |
| lan_cards_check.txt | f9 | `lan_cards_check.gd` | LAN CARDS: 0 check(s) failed |
| two_pc_check-selftest.txt | f9 | `two_pc_check.gd -- --self-test` | 0 failed (90 lines agree; the rematch the same) |
| rollback_check-fights-switch-off.txt | f9 | `rollback_check.gd -- --setup=fights --seeds=1 --ticks=300 --profiles=lan,p120,far` | PASS, 1800 comparisons, 0 failures |
| rollback_check-fights-switch-on.txt | f9on | the same | PASS, 1800 comparisons, 0 failures, with the same rollbacks, re-runs and lost packets as with the switch off: the row plays the same two fights |
| rollback_check-fights2-switch-on.txt | f9on | `rollback_check.gd -- --setup=fights2 --seeds=1 --ticks=300 --profiles=lan,p120,far` (CI's row) | PASS, 1800 comparisons, 0 failures |
| lan_check-switch-on.txt | f9on | `lan_check.gd` | For information. Every row ran, the two-fight rows too, with no script error (on the s482 copy they stopped on `S.stage` null). **3 failed: the three rematch rows**, which end the 1v1 with a staged KO, and a horde run ends only by its own end. With the run's end staged instead, the rematch rows passed on the s482 copy (`../../b8d8eeba/horde-lan-pick/lan_check-variant.txt`). CI runs with the switch off |

The text files lose Godot's leak and `at:` lines, and scratch paths are shown as `<scratch>`.
