# VFX's effects check in Orb's full state (Tools, 2026-12-15)

Parked. Made on 615891976; both patches also apply on 25b2ed270. CI files only. Apply in any order, or either alone.

## effects.patch

Adds `render/vfx/tools/effects_check.gd` to `orb-state-e`, the Orb's-state job with the most room, with the same command as its step in `godot-audio-vfx`. Updates the job's name, its time note and its entry in `tools/ci-budgets.json`.

- **Timing run** (Orb's state, 28 of 28 keys on, on 615891976, below-normal priority, other sessions' Godot running): 338 s, exit 0, 1396 ok, 0 FAIL, no SCRIPT ERROR.
- **On a runner**: the step takes 273 to 290 s on main's data, and the job took 7 minutes (runs 49668224694, 49682756234, 49702701373). Expected with this: about 12 of its 20 minute budget.
- **The command takes no `--verdict`**, like the existing step: a failed check exits 1 and `tools/gate.mjs` passes that on.
- `check-scripts.md` already lists the check as `CI`, so the table does not change.

## deploy-needs.patch

Not in the brief. The `deploy` job's `needs` list left out three jobs, so a red one did not stop the site being published:

- `orb-state-e`: added by me on 2026-12-15 (04cfa6272) without adding it to the list.
- `net-7` and `net-8`: split off from a job that is in the list (2026-11-30 and 2026-12-03).

All three were green on the last three runs named above, and all are shorter than jobs `deploy` already waits for.

## Checked

`check-workflows`, `check-workflow-paths`, `check-workflow-shell`, `ci-budgets-check`, `check-scripts-table` and the content screen pass with `effects.patch`; `check-workflows` and `ci-budgets-check` pass with both. No CRLF in either patch.
