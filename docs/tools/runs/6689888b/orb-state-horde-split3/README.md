# CI: Orb's-state horde check in three jobs (Tools, 2026-12-20)

For the EP, before `np-trial-rows` lands. With the six Pile-On rows on, horde_check runs longer: T1 to T13 about 9 minutes, T14 to T22 about 15, T23 to T47 about 23 (your figures, a busy PC), so the two halves (1a, 1b) would pass the 45-minute limit. One patch, `orb-state-horde-split3.patch` (`.github/workflows/ci.yml`, `tools/ci-budgets.json`, `tools/horde-split.mjs`, and a new `tools/horde-split-selftest.mjs`; cut on eb386f02a, applies now, 0 CR bytes by node count).

- `tools/horde-split.mjs a|b|c`: a is t1 to t13, b is t14 to t22, c is every other section (t23 and up, and any section not named t<number>), so a **new section lands in part c by itself** and none can be left out or put twice. It reads the check's own list.
- CI: `orb-state` (1a) and `orb-state-horde-b` (1b) keep their ids and take the new ranges; **new job `orb-state-horde-c` (1c)**, in the deploy's `needs` and in `tools/ci-budgets.json` (limit 45, budget 30, all three). Each job still puts the checkout in Orb's full state first and runs `horde_check --trial "--only=$rows"`.
- `tools/horde-split-selftest.mjs` (8 checks, a step in the data job): the parts are every section and each in one part, in the check's order; the boundaries; a new `t48` or `pile_x` lands in c; the command's output and exit codes; the three jobs each pass exactly their own part and gate the deploy and have budgets. Job names carry no ": " (ci.yml needs plain names without it).

Checked on a clean clone: data job 46/46 (was 45 plus the new step), `check-workflows`, `check-workflow-shell`, `ci-budgets-check`, `check-scripts-table`, `lint-godot-launch` (24 against 24), `check-workflow-paths` all ok. Not run: the three jobs themselves (they need a runner; the first run is the measurement, and I read it).

Order with `np-trial-rows`: this first (or in the same push). Timings are yours, not mine; I did not run horde_check.
