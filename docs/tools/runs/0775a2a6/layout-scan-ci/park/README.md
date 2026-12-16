# Controls' layout scan runs in CI again (Tools, 2026-12-15)

Parked. Made on 0775a2a6a, which brought `b_no_beam_layouts_test` back under 5 minutes (it must be in first). `layout-scan.patch`: `ci.yml`, `tools/check-scripts.json`, `tools/ci-budgets.json`, `docs/tools/check-scripts.md`.

**Change.** Both input-test steps (`godot-sim` on main's data, `orb-state-e` in Orb's state) now run all 52 `sim/input/test/*_test.gd`: the `grep -v b_no_beam_layouts_test` is gone. No nightly ran it, whatever the notes said; the notes now say what does (those two jobs and the landing gate).

**Cost.** The scan took 256 s on main's data and 292 s in Orb's state on Controls' PC. It is third in the list, so it takes one of the three lanes at the start while the other tests share two. Expected, not measured: 2 to 4 more minutes a job.

| Job | Before (runs 49629165416 to 49702701373) | Expected | Budget |
| :--- | :--- | :--- | :--- |
| `godot-sim` | 15.3 to 24.4 | up to about 28 | 30 |
| `orb-state-e` | 6.5 to 9.0, plus about 5 for VFX's effects check | about 18 at most | 20 |

The first run with it measures both. If `orb-state-e` should keep its room for new checks, drop the scan there (keep it in `godot-sim`).

**Table.** `check-scripts.md` is written afresh: 332 in CI, 21 in the gate only, 0 unreviewed. It also picks up scripts others added since 2026-12-12.

**Checked.** `check-workflows`, `check-workflow-paths`, `check-workflow-shell`, `ci-budgets-check`, `check-scripts-table --check` and the content screen pass. No CRLF. No Godot run.
