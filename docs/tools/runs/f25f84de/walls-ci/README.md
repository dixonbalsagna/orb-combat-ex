# The walls rollback checks in CI (Tools, 2026-12-19)

The EP's brief: `rollback_check --setup=walls` and its negative control, as Netcode's `docs/net/pending/wall-contact/` asks.

`git apply docs/tools/pending/walls-ci/walls-ci.patch` (0 CR bytes; applies on ea55827da). It adds two steps to the end of `ci.yml`'s `net` job. No new job, so `deploy.needs` is unchanged.

## Lands with Netcode's wall-contact park, after the walls stack

`--setup=walls` doesn't exist until then, so these steps would fail on main today. Order, as Netcode gives it: World's heap-records, `heap-records-grant`, `heap-count`, Simulation's walls (3), Encounter's walls-director (2), `walls-trial`, `wall-contact`, then this.

## Checked

That whole stack applied in a scratch copy of ea55827da, one Godot at a time at below-normal priority (this PC busy with other sessions):

| Command | Result | Time here |
| :--- | :--- | :--- |
| `--setup=walls --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | PASS, 120 hash comparisons, 76 body-ticks at a wall | 56 s |
| `--setup=walls --seeds=2 --ticks=600 --hash-every=30 --profiles=p120,far --negative-control` | PASS, 4 breaks caught, 0 missed | 79 s |
| `--setup=trial` (the existing pair's first line, to compare) | PASS | 66 s |

check-workflows, check-workflow-paths, check-workflow-shell and ci-budgets pass.

**Job time:** the `net` job took 17 to 23 minutes on the last three green runs, against its budget of 30. The pair should add about 2 (an estimate from the trial pair, 90 s in CI).

## Re-checked 2026-12-21 on 78a50b228 (Simulation's walls, b7049e901, has landed)

The patch applies unchanged to today's main (the two steps go at the end of the `net` job, after the fighter-AI pair; check-workflows, check-workflow-paths and ci-budgets pass; the job's expected time is about 22 minutes, the pair adds about 2.5). `--setup=walls` is still not in `net/tools/rollback_check.gd`: it lands with Netcode's `wall-contact` park (after `walls-trial`), so these steps would fail on main today. Still needed; no change to the order above.
