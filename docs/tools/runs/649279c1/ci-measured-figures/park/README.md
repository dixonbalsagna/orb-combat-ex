# Measured CI figures after the rebalance (Tools, 2026-12-17)

Parked. Made on 649279c16. `measured-figures.patch`: time notes only, in `ci.yml` (the `timeout-minutes` comment of eight jobs) and `tools/ci-budgets.json`. No job, step or limit changes. This replaces the worked-out figures of the 2026-12-15 rebalance (908e56598) with measured ones.

Runs, all green, with 908e56598 in them: 49974360817 (a9b9c8b84), 49990815470 (c7c4f233a), 50006471084 (3acad3ca8). Minutes a job took, lowest to highest of the three:

| Job | Written before | Measured | Budget | Longest step |
| :--- | :--- | :--- | ---: | :--- |
| `godot-parity-c` | 14.3 to 23.0 (without grab) | 14.0 to 20.1 | 30 | fall flight 348 to 501 s |
| `godot-grab` | 13.9 to 22.4 (worked out) | 16.1 to 23.1 | 30 | grab_charge_check 927 to 1348 s |
| `godot-sim-b` | 10.9 to 16.9, crater pair added | 12.0 to 15.1 | 30 | crater pair 45 to 59 s a step |
| `orb-state-d` | 13.8 to 22.9 (without HUD) | 16.7 to 23.4 | 30 | grab and charges 966 to 1364 s |
| `orb-state-e` | 20.5 to 23.6 | 21.8 to 22.3 | 30 | HUD check 524 to 533 s |
| `net-b` | 19.0 to 22.0 | 17.4 to 24.6 | 30 | LAN side's control 305 to 404 s |
| `net-3` | 15.7 to 23.5 (with the control) | 12.2 to 19.3 | 30 | LAN game side 557 to 898 s |
| `world` (7 shards) | about 14, 19 on a slow runner | slowest shard 16.8 to 19.5 | 20 | shards 2 and 3 |

**The crater pair costs less than I said:** 45 to 59 s each step on the runners (about 2 minutes together), and `godot-sim-b` has the room (15.1 at most).

**Margins.**
- `world`: the slowest shard reached 19.5 of 20 on the third run (shard 2 on the first, shard 3 at 18.9 on the third). A slower runner goes over the budget but not the limit (35). The seven shards were balanced by `tools/world-checks.json` "seconds", which is older than these runs. Re-balancing it is a separate job; I did not touch it.
- `net-b`: 24.6, up from 19.0 to 22.0 written. The takeover pair took 223+331 s on the first run, 155+221 and 163+230 on the others.
- `orb-state-d`: 23.4 at the most; grab and charges in Orb's state is most of it and varies 966 to 1364 s between runners.

**Checked.** `ci-budgets-check` and its self-test (9), `check-workflows` and its self-test (34), `check-workflow-shell` (543 scripts parse), `check-scripts-table --check` (0 unreviewed), the content screen. 0 CR bytes; `git apply --check` passes on the shared tree. Run data: `gh run view <id> --json jobs` for each run; step times are completedAt minus startedAt.

    git -c core.autocrlf=false apply docs/tools/pending/ci-measured-figures/measured-figures.patch
