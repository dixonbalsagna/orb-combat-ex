# Second CI rebalance: parity-c, world, net-3, orb-state-d (Tools, 2026-12-15)

Parked. Made on 0419a808b. `rebalance-2.patch`: `ci.yml`, `tools/ci-budgets.json`, `tools/world-checks.mjs`, its self-test and `tools/world-checks.json`. No check cut or changed.

## What grew

| Check | Since | Before | After | Owner |
| :--- | :--- | :--- | :--- | :--- |
| `grab_charge_check` (main's data and Orb's state) | 9eb753c7a, afd590e97, 0a65db542 (352 lines of rows) | 454 s (run 49629165416) | 806 to 1315 s (953 at 77bd10806) | Encounter |
| `fall_flight`, Orb's state only | between 04cfa627 and 5102f427; likely af5d0cb4a (`far_flat_out`, `entry_ease`), not proven by a run | about 395 to 435 s | about 555 s (713 on a slow runner) | Encounter |

The world shards and `net-3` did not grow: the runners come in two speeds, about 1.4x apart.

`fall_flight` in Orb's state, last five runs, seconds (roof send in the same job as the speed gauge): 552 (235), 555 (235), 480 (205), 584 (240), 713 (333), on 43fac56b, f87bd6e5, c8580cc3, 5d9e362a, 04f1a20b. It is not moved here.

## Changes

1. New job `godot-grab`: the grab and charges check alone, out of `godot-parity-c` (which reached its 45 minute limit, run 49702701373). It is in the deploy's `needs`.
2. World checks: seven shards, not five. The count is now `"shards"` in `tools/world-checks.json`; the self-test holds the matrix to it.
3. "LAN game side check, negative control" from `net-3` to `net-b`.
4. "HUD check, in Orb's state" from `orb-state-d` to `orb-state-e`, whose limit goes from 30 to 45 minutes (budget 20 to 30), as the other Orb's-state jobs have.

## Times

Worked out from the step times of runs 49657710694, 49668224694, 49682756234, 49702701373, 49714549901 and 49724459585 (minutes). The first run with the patch measures them.

| Job | Now | After | Budget |
| :--- | :--- | :--- | :--- |
| `godot-parity-c` | 27.7 to 44.9 | 14.3 to 23.0 | 30 |
| `godot-grab` | new | 13.9 to 22.4 | 30 |
| `world`, each shard | 17.2 to 26.5 (the slowest of five) | about 14, about 19 on a slow runner | 20 |
| `net-3` | 21.0 to 31.8 | 15.7 to 23.5 | 30 |
| `net-b` | 12.8 to 15.5 | 19.0 to 22.0 | 30 |
| `orb-state-d` | 25.4 to 34 | 13.8 to 22.9 | 30 |
| `orb-state-e` | 12.7 | 20.5 to 23.6 | 30 |

## Watch

- `world` has the least margin: about 1 minute on a slow runner.
- `godot-grab` and `orb-state-d` are one check each. If `grab_charge_check` grows by a third again they go over, and only a cut in the check or a split of it would help.
- The HUD check now runs after the input tests, LAN cards and effects check in one user folder. Those write their own test files, not the game's; the order was not run here.
- A new check in Orb's state goes to `orb-state-c` (14.4 on run 49724459585).
- Three more jobs (`godot-grab` and two world shards): on GitHub's limit of jobs at once a whole run may wait a little longer.
- Not in scope: `net-4` took 31.6 and 33.6 on runs 49541130014 and 49571455580, 23 to 25 since.

## Checked

`check-workflows` and its self-test, `check-workflow-paths`, `check-workflow-shell`, `ci-budgets-check`, `world-checks --verify` and its self-test (21), `check-scripts-table --check`, the content screen. The seven shards are 13.2 minutes each by the file's times. The check command lines in `ci.yml` are the same set before and after (352). No CRLF. No Godot run.
