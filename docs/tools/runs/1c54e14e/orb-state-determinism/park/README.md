# Render determinism joins Orb's full state (orb-state-d)

Tools, 2026-12-14. EP's ask, after Simulation's one-line fix to `render/tools/determinism.gd` landed (1c54e14eb): run the render determinism check in Orb's state in CI too, not on main's data only.

## What it does

One new step in the CI job `orb-state-d` (after the checkout is put in Orb's full state and read back): `node tools/gate.mjs -- "$GODOT" --headless --path . --script res://render/tools/determinism.gd` (both seeds, 5,400 ticks, the same command as the main-data run in `godot-3b`). It fails if the renderer changes the sim with every trial row and the three `--lan` rows on.

| Patch | sha1 (12) | Files | Owner |
| :-- | :-- | :-- | :-- |
| `orb-state-determinism.patch` | `791f6cb4d462` | `.github/workflows/ci.yml` (one step, job name and the time note), `tools/ci-budgets.json` (the job's note) | Tools (CI lines) |

Cut on `1c54e14eb`. Apply with `git -c core.autocrlf=false apply`.

## Why this job

- `orb-state-d` is the one the CI file names for a new Orb-state check; it was at about 17 of 30 minutes (grab and charges 5 to 7, HUD check about 10).
- The check took 8.3 minutes on main's data on CI (run 45053322332) and 576 to 602 s on Simulation's PC in Orb's state. So the job goes to **about 26 of its 30-minute budget** (limit stays 45; budget check passes). It is the last room: **the next new Orb-state check needs `orb-state-e`**, which the note in `ci-budgets.json` now says.
- The alternative, `orb-state-anim` (about 14 of 20), has less room.

## Checks (scratch clone at 1c54e14eb)

- `ci-budgets-check` ok; `check-workflows` ok (20 files); `check-workflow-paths` ok; `check-workflow-shell` ok (529 scripts parse); 0 CRLF.
- **Not run: the check itself** (about 10 minutes of Godot). Simulation ran it with the fix in Orb's state, both seeds, 5,400 ticks: passes (602 s), and its negative control fails as it must (docs/sim/runs/a0503ab47/determinism-orb). CI's first run measures the job; I'll put the measured minutes in `ci-budgets.json` then.

## Risks

- The job could come in near 30 if the CI machine is slow: the time limit is 45, so it doesn't fail on time; I'd split it then.
- A step failing in Orb's state is the check working. If it fails there for a reason in the scene's setup again, it is Simulation's and Rendering's.
