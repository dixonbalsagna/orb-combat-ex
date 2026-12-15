# Controls' input tests run in Orb's full state (new job orb-state-e)

Tools, 2026-12-15. EP's ask, after Controls' parks landed: CI runs the input suite in Orb's state too, in orb-state-d if it fits, in orb-state-e if not.

## What it does

A new CI job, `orb-state-e`: puts the checkout in Orb's full state (every trial row and the three `--lan` rows, each key read back), imports, then runs **the same 51 input tests as `godot-sim` runs on main's data** (all of `sim/input/test` except `b_no_beam_layouts_test`, 3 at a time, each through `tools/gate.mjs` so a SCRIPT ERROR under exit 0 fails it).

| Patch | sha1 (12) | Files | Owner |
| :-- | :-- | :-- | :-- |
| `orb-state-input-tests.patch` | `395eb3ec5b46` | `.github/workflows/ci.yml` (the new job), `tools/ci-budgets.json` (its budget row: limit 30, budget 20) | Tools (CI lines) |

Cut on `7fd9c3444`. Apply with `git -c core.autocrlf=false apply`.

## Why a new job, not orb-state-d

- `orb-state-d` is at about 26 of its 30 minutes (grab and charges 5 to 7, HUD about 10, render determinism about 9; none of them measured on CI yet).
- Controls counted 294 s in all for 44 tests on their PC (about 2 minutes at 3 at a time); it is 51 tests now, and the job notes say a runner is about twice as slow. So about 4 minutes of tests: **about 30 of 30 in d, over the line.**
- The new job is about 8 minutes (4 of tests, 4 of set-up) against a budget of 20; room for more. It is the **sixth** Orb-state job; each job repeats the checkout, Godot set-up and import.
- Cheaper alternative if you would rather not add a job: `orb-state-anim` (about 14 of 20) would take it at about 18.

## Checks

- In my scratch clone at `7fd9c3444`, put into Orb's full state with `orb-state.mjs` (26 keys of 23 rows, 0 wrong, read back), **all 51 input tests ran: 51 of 51 passed, every one `0 failed`, 0 SCRIPT ERROR lines, every exit 0.** Same as the EP's gate. `b_no_beam_layouts_test` left out as in main's run.
- Time: 747 s added up over the 51 (two at a time, the PC loaded by other sessions' runs: **not a valid timing, so no CI figure is taken from it**). The slowest: b_no_beam_test 93 s, target_tap_test 88, hold_toggle_test 53, touch_glue_test 51 (these were 29, under 20 and 16 s on Controls' quiet PC). The job's first CI run gives the real minutes; I'll write them into `ci-budgets.json` then.
- `ci-budgets-check` ok; `check-workflows` ok; `check-workflow-paths` ok; `check-workflow-shell` ok (533 scripts parse); `check-scripts-table` 0 unreviewed (the second step with the same glob is accepted); its self-test ok (28); 0 CRLF.

## Risks

- A test that passes on main's data and fails in Orb's state is the job working; none did here.
- Runner timings are an estimate until the first run.
