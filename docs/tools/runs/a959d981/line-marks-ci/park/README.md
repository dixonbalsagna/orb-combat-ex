# line-marks-ci: CI for Rendering's line-marks and World's store-near (Tools, 2026-12-12, on main a959d9817)

Rendering's `docs/rendering/pending/line-marks/` adds two checks. Review and one park:

| Check | Where it runs | What I did |
| :--- | :--- | :--- |
| `sim/world/tools/store_near_check.gd` (World's) | the `world` job, through `tools/world-checks.json` | **Yes to the line in `store-near.patch`** (`"store_near_check"`, after `crater_flatten_check`, in `run`). It prints `STORE NEAR: N check(s) failed`, the verdict line the world job reads. `world-checks --verify` passes with 116 checks (115 before). Nothing to park. |
| `render/tools/fore_line_check.gd` (Rendering's) | nothing picks it up by itself | **Parked: a CI step** in `godot-roll-render-b`, after "Lake water", with `gate.mjs --verdict` (it prints `FORE LINE: N check(s) failed`). |

`line-marks-ci.patch` (sha1 6a5003aebdec80ae00adb2a762c49925fda43582) changes `.github/workflows/ci.yml` (one step) and `tools/ci-budgets.json` (the `godot-roll-render-b` note). It applies on main a959d9817 alone and with both Rendering patches, in either order, and has no CR bytes.

**Why `godot-roll-render-b`:** it already holds the render checks of this kind (props, cover and water, lake water, determinism, seam sweep). Its last three runs took 14, 25 and 22 of 30 minutes (runs 48921317892, 48942277557, 48949387805), and the check is about a minute (Rendering's figure; I ran no Godot).

## Checked (scratch copy of a959d9817, both Rendering patches and this one applied)

- `check-scripts-table --check`: 359 scripts, 276 in CI, **54 unreviewed, ratchet 54**. Without my step: 55, a failure.
- `check-workflows`: ok, 19 files. `ci-budgets-check`: ok. `world-checks --verify`: ok, 116 checks. `trial-switches --check`: ok, 20 rows. Validate: 0 errors.
- The patch reverses cleanly.

## Lands

In one commit with Rendering's two patches. Alone, the step names a script that is not there.
