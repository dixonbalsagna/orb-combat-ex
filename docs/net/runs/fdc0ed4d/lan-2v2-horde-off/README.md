# lan-2v2-horde-off runs (Netcode, 2026-12-07)

**Trees:** two scratch exports of main `fdc0ed4dc`, each with `lan-2v2-horde-off.patch` (`2c858355e60c`).
- **f9:** the horde switch off, as main has it.
- **f9on:** a copy of f9 with `data/fight/horde.json` `enabled` true.

Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 2 of my Godot processes at once. `two_pc_check`'s self-test counts as 2, since it runs its own child process. No socket was opened: no enet, discovery or addr check.

| File | Tree | Command (after `--script res://...`) | Result |
| :--- | :--- | :--- | :--- |
| lan_check.txt | f9 | `net/tools/lan_check.gd` | LAN: 0 check(s) failed (NetLan.SETUP2 and SETUP2X 300 ticks in step) |
| lan_cards_check.txt | f9 | `net/tools/lan_cards_check.gd` | LAN CARDS: 0 check(s) failed |
| two_pc_check-selftest.txt | f9 | `net/tools/two_pc_check.gd -- --self-test` | 0 failed: 90 lines agree; the rematch the same |
| two_pc_check-selftest-fights2-switch-on.txt | f9on | `net/tools/two_pc_check.gd -- --self-test --setup=fights2` | 0 failed: with the switch on, NetLan.SETUP2 plays its two fights |
| probe-switch-off.txt | f9 | `zz_2v2_horde.gd` (source: zz_2v2_horde.gd.txt) | 5 of 5: all three setups as main plays them, and SETUP2 with or without the key the same two fights |
| probe-switch-on.txt | f9on | `zz_2v2_horde.gd` | 5 of 5: the 1v1 a horde run (5 bodies); SETUP2 and SETUP2X two fights, no horde; SETUP2 without the key (before the patch) a horde run of 5 bodies in one fight |

The probe's first runs on both trees each failed 2 rows on the probe's own expectation. It counted 4 bodies in a two-fight match, but S holds one fight at a time, so 2 is right. The fixed probe's runs are the ones kept.

The text files lose Godot's leak and `at:` lines, and scratch paths are shown as `<scratch>`.
