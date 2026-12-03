# lan-link runs (Netcode, 2026-12-03)

**Tree.** A scratch copy of main 2ae0adef with, in order:
- `beam-alert-split`;
- `h7-split-words`;
- UI's `lan-cards` (`43174423`);
- `lan-link.patch` (`59c5e90f27a6`);
- `grant-rendering-lan-link.patch` (`3bf4eefceb84`).

Every run went through `tools/godot-run.sh --fresh`, headless, below normal, at most 3 of my Godot processes at once. No SCRIPT ERROR lines, and no socket opened.

| File | Command (after `--script res://...`) | Result |
|---|---|---|
| compile-probe.txt | a scratch probe that loads the touched scripts, main.gd and sim_host.gd included | all compile |
| lan_cards_check.txt | `net/tools/lan_cards_check.gd` | **LAN CARDS: 0 check(s) failed** (16 rows), about 30 s |
| lan_cards_check-negative.txt | `... -- --negative-control` | PASS: the states held back, 1, 2 and 1 rows missed |
| lan_check.txt | `net/tools/lan_check.gd` | **LAN: 0 check(s) failed**, the Reduce flashing rows included, about 12 min |
| lan_check-negative.txt | `... -- --negative-control` | **LAN: 0 check(s) failed**, the Reduce flashing gate's control caught |
| transport_check.txt | `net/tools/transport_check.gd` | PASS, 0 failures |

**Two runs of these files came before the last change to them.** The LAN log moving into the saved folder is in `lan_link.gd` and `lan_cards_check.gd` only, so the cards pair was run again after it. `lan_check`, its control and `transport_check` don't load those two files, so their runs stand.

**An earlier tree** (UI's first cut, `ae8553de`, before RL-362) also passed `lan_check` and its control. They aren't kept.
