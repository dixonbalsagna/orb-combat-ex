# ci-orb-c: a third job in Orb's state, Encounter's checks and the two-fights check in CI

Tools, 2026-12-12. Cut on `2e1427e09`. `git apply --check` is clean. sha1 of the patch: `e57b8f46ddec00e2d4f4ed5be639e5dcbb1ba1e6`.

## Push order

`2e1427e09` on its own fails CI's data job: `follow_check` was retired, so the scripts table reads 53 unreviewed against a ratchet of 54. This patch sets the ratchet to 24, so apply it in the same push.

## What it changes

| Where | Change |
|---|---|
| `godot-parity` | Encounter's 28 director checks on main's data, one step, 3 at a time |
| `godot-sim` | `fights_check --ci` and its negative control, after Cross check |
| `orb-state-c` (new) | In Orb's full state: coop, target frame, the 28 director checks, Pile-On calm, the animation check |
| `deploy` | Waits for `orb-state-c` too |
| `tools/check-scripts-table.mjs` | Reads `docs/director/tools/director-checks.json` for what a runner step runs; a name in a comment no longer counts as run |
| `tools/check-scripts.json` | `unreviewedMax` 54 to 24 |
| `tools/ci-budgets.json` | Entry for `orb-state-c`; notes for `orb-state-b` and `godot-parity` |
| `docs/tools/check-scripts.md` | Written again |

A red or broken director check fails its step. The end of the step's log names it, with its failing rows.

`horde_sound_check` joins `orb-state-c` when Orb has listened. A comment marks the place.

## Checked (Node only)

`check-workflows` (19 files) and its self-test, `check-workflow-shell`, `check-workflow-paths`, `ci-budgets-check`, `check-scripts-table --check` and its self-test (23 rows, 7 new), `run-checks --self-test` (19), `run-checks --list` with the step's own options (28 checks), `validate.js` (0 errors), the launch ratchet (24 of 24).

**Not run:** no Godot and no browser, so none of the new steps has run. The first CI run is the proof. Two are new to CI altogether: the director runner (on Linux) and `anim_check`.

## Times (expected, not measured)

| Job | Now | With this |
|---|---|---|
| `orb-state-c` | new | about 20 min plus `anim_check`, unknown; budget 30, limit 45 |
| `godot-parity` | 12 to 22 | about 5 more (about 29 on a slow runner) |
| `godot-sim` | 22 to 34 | about 2 more |

## The three jobs over 30 minutes (not built)

Times are the slowest and latest of the last seven green runs.

| Move | From | To | Slowest after |
|---|---|---|---|
| Horde and Horde one player (11 to 19 min) | `godot-sim-b` (37) | a new job | `sim-b` about 18; the new job about 20 |
| The two "Two states" steps (11 to 16 min) | `godot-parity-b` (32) | a second new job | `parity-b` about 16 |
| Field static (3 steps) and Cross check (2 steps), about 11 min | `godot-sim` (34) | the same second job | `sim` about 25; that job about 27 |

`godot-audio-vfx` also went over its own budget of 20 (24 at the slowest). The free runners take 20 jobs at once, so two more jobs may queue a little.
