# orb-state-d: a fourth CI job for Orb's full state (parked, not applied)

Tools, 2026-12-13, **second cut of `job.patch`** (the first failed `ci-budgets-check`: no entry for the new job). Two patches; `job.patch` is made on `4309a8968`. Read-only checks ran on a scratch copy; **the job itself has never run**.

| Patch | Adds | Lands with |
| :--- | :--- | :--- |
| `job.patch` | Job `orb-state-d` with `grab_charge_check.gd -- --ci --trial`, the job in `deploy`'s `needs`, its entry in `tools/ci-budgets.json` (30 of 45 minutes), and the two "a new Orb-state check goes to" notes now pointing at it | `docs/director/pending/stick-charge/` (without it the check fails in this state) |
| `hud-step.patch` | `hud_check` as a second step of that job. Applies only after `job.patch` | All of UI's parks (`end-from-state`, `pile-on-players`, the Difficulty word, `orb-state-rows`), not before: 28 rows fail without them |

    git -c core.autocrlf=false -c core.eol=lf apply docs/tools/pending/orb-state-d/job.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/tools/pending/orb-state-d/hud-step.patch

## Why a new job

Minutes on runs 49171804882 (`e6109a2bc`) and 49176900632 (`9131e2978`), budget 30 a job:

| Job | Took | With these two added |
| :--- | :--- | :--- |
| `orb-state-b` | 17.0, 17.3 | about 33: over |
| `orb-state-c` | 22.8, 17.7 | about 33 to 38: over |
| `orb-state-d` (new) | not run | about 16 to 20 |

`grab_charge_check` took 4.6 and 6.4 minutes on main's data on those runs. The HUD figure is a guess from UI's 8 minutes on Orb's PC; `hud_check` has never run on Linux, so the first run may find more than UI's 28.

With the grab check alone, `orb-state-c` would hold it (about 23 to 29), but with no room left.

## Checked

On `4309a8968` with both patches applied: `ci-budgets-check` (and its self-test), `check-workflows`, `check-workflow-shell`, `check-workflow-paths`, `check-scripts-table`, `lint-godot-launch` and `content-screen` pass, and `ci-budgets-check` passes with `job.patch` alone. `hud-step.patch` (unchanged) applies after the new `job.patch`, and stick-charge's second version applies on top. No Godot run.
