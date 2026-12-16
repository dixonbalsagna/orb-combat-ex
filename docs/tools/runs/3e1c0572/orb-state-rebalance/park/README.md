# Orb's-state CI jobs back inside their budgets (Tools, 2026-12-15)

Parked. Made on 3e1c05723. `rebalance.patch`: `ci.yml` and `tools/ci-budgets.json`. Apply before or after `deploy-needs-guard`.

**Change.** A sixth job, `orb-state-f`, takes the longest check out of each of the two jobs that ran over:

- "Camera pile-on calm" from `orb-state-c`;
- "Render determinism" from `orb-state-d`.

No check is cut or changed: the run lines of `ci.yml` are the same set before and after (the new job's own set-up and import aside). `orb-state-f` is in the deploy's `needs`. The time notes of every Orb's-state job are now measured ones.

**Measured** from the step times of runs 49629165416, 49657710694, 49668224694, 49682756234 and 49702701373 (minutes; limit 45 and budget 30 unless said):

| Job | Now | After |
| :--- | :--- | :--- |
| `orb-state` | 15.9 to 21.5 | same |
| `orb-state-b` | 18.4 to 21.7 | same |
| `orb-state-c` | 25.3 to 36.1 | 13.0 to 19.1 |
| `orb-state-d` | 25.4 to 33.0 | 17.6 to 25.5 |
| `orb-state-e` (limit 30, budget 20) | 6.5 to 9.0 | about 14 at most, with VFX's effects check (not yet run in CI) |
| `orb-state-f` | new | 20.2 to 25.4 |
| `orb-state-anim` (limit 30, budget 20) | 10.1 to 21.9 | same |

The "after" figures for `c`, `d` and `f` are sums of measured steps, not a run. The first CI run measures them.

**Margins to watch.**

- `orb-state-d`: grab and charges took 8.0 to 16.1 minutes across those runs (the longer times are on the newer commits). It is the next check to move if it grows.
- `orb-state-f`: the pile-on calm check took 12.2 to 17.1.
- `orb-state-anim`: one of the five runs took 21.9, over its budget of 20 (49657710694). Not moved.
- A new check in Orb's state goes to `orb-state-e`.

**Checked.** `check-workflows`, `check-workflow-paths`, `check-workflow-shell`, `ci-budgets-check`, `check-scripts-table` and the content screen pass. No CRLF. No Godot run: no command changed.
