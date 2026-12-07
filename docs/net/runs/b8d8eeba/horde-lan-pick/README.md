# horde-lan-pick runs (Netcode, 2026-12-07)

**Trees:** two copies of the EP's s482 gate tree (main `b8d8eeba` with window 9's list).
- **h482:** `data/fight/horde.json` `enabled` true (the switch on). `horde-lan-pick.patch` (`f3857536fe7f`) was applied after the "before" run and the first answer's two runs.
- **h482off:** the switch off, with the patch.

Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 2 of my Godot processes at once. No socket was opened: no enet, discovery or addr check.

| File | Tree | Command (after `--script res://...`) | Result |
| :--- | :--- | :--- | :--- |
| lan_setup_probe.txt | h482, no patch | `zz_horde_lan.gd -- --ticks=3600 --seed=2` (source: zz_horde_lan.gd.txt) | NetLan's setup is a horde run: both seats in, wave 2, 89 felled, the same 60 digests twice |
| rollback_check-lan.txt | h482, no patch | `net/tools/rollback_check.gd -- --setup=lan --seeds=2 --ticks=1500 --hash-every=30 --profiles=lan,p120` | PASS, 200 comparisons, 0 failures |
| horde_pick-on-before.txt | h482, no patch | `zz_horde_pick.gd` (source: zz_horde_pick.gd.txt) | 6 of 13 fail: Versus plays a horde run with the switch on |
| horde_pick-off.txt | h482off | `zz_horde_pick.gd` | 12 of 12 |
| horde_pick-on.txt | h482 | `zz_horde_pick.gd` | 13 of 13 |
| determinism-off.txt | h482off | `render/tools/determinism.gd` | passed; final hashes identical to the EP's s482 run |
| difficulty_check-off.txt | h482off | `ui/tools/difficulty_check.gd` | passed |
| two_pc_check-selftest-on.txt | h482 | `net/tools/two_pc_check.gd -- --self-test` | 0 failed (90 lines agree) |
| lan_check-on-first-lines.txt | h482 | `net/tools/lan_check.gd` | the 1v1 rows clean; then the two-fight rows stopped on `S.stage` null (the switch makes them horde runs) and the process waited without quitting: stopped by its PID |
| lan_check-variant.txt | h482, scratch: two-fight setups `"horde": false` in `net/lan.gd` and in the variant | `zz_lan_horde.gd` (lan_check with the two changes in zz_lan_horde.diff.txt) | LAN: 0 check(s) failed |
| lan_cards_check-on.txt | h482 | `net/tools/lan_cards_check.gd` | 2 of 16 fail: Play again, whose stand-in match ends by a staged KO |
| lan_cards_check-variant.txt | h482 | `zz_cards_horde.gd` (the change in zz_cards_horde.diff.txt) | LAN CARDS: 0 check(s) failed |

`tools/preview/preview-selftest.mjs` on both trees: 186 checks ok.

The text files lose Godot's leak and `at:` lines, and scratch paths are shown as `<scratch>`.
