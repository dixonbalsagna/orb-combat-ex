# CI line for Rendering's crater_still_check

For the EP, 2026-12-16. Base: `82030d6ed` (crater-still is `ecbc8cdfa`). One patch, `crater-still-ci.patch`:

| File | Change |
| :--- | :--- |
| `.github/workflows/ci.yml` | two steps at the end of `godot-sim-b` ("2 of 3, b"), and that job's time note |
| `tools/ci-budgets.json` | `godot-sim-b` note |
| `docs/tools/check-scripts.md` | regenerated table (it also picks up `sim/input/test/warn_behind_test.gd`, already in CI) |

## The steps

- **The check**, through `tools/gate.mjs --verdict`.
- **The negative control**, which passes only when the script exits non-zero, has no script error and ends on `CRATER STILL: 3 check(s) failed`.

Both run on main's data; the script sets its own switches.

## Where, and the times

`godot-sim-b` had the most room: 10.9 to 16.9 minutes on the five runs `49682756234` to `49735315010`, against a budget of 30. On this PC the check took 59 s and the control 55 s after an 18 s import, not the 11 minutes in the brief. About 19 minutes at most is expected. The first run measures it.

`godot-roll-render-b`, where Rendering's other ground checks live, was not used: it read 28.9, 21.6, 29.1, 28.1 and 21.3 minutes against its budget of 30.

## Proved

- On `ecbc8cdfa`: the check exits 0 with 0 failed; the control exits 1 with exactly 3 (still, pan, shake). No script errors.
- The control step's shell, run as written: exits 0. The same step with `--negative-control` removed (the fixes on) exits 1, so it can fail.
- `check-workflows`, `check-workflow-paths`, `check-workflow-shell` (543), `ci-budgets-check`: ok. `check-scripts-table --check`: 366 scripts, 334 in CI, 0 unreviewed.
- The patch has no CR bytes and `git apply --check` passes on the shared tree.
