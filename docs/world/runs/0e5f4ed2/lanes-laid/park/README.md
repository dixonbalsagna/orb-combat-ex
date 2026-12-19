# lanes-laid (World, 2026-12-18): the line the streets were laid on

The EP's go after [road-paint.md](../../road-paint.md): World's part of the fix. Made on 0e5f4ed25.

    git -c core.autocrlf=false apply docs/world/pending/lanes-laid/lanes-laid.patch

## What it adds

- **`WorldLanes.laid(S)`** (`sim/world/lanes.gd`): the line the lane table's positions are measured on. The data was already there: Simulation keeps the match's first line, `S.frame0` (the one the buildings' planet points were taken in), and the turntable never writes it. This read hands it over as `{p, t, n, x0, r}`, or `{}` off a field world. Nothing is stored, written or hashed; no golden or replay moves.
- **`sim/world/tools/lanes_laid_check.gd`**, listed in `tools/world-checks.json`.

A field world has no calm-moment turn (that is for worlds without a line), so the table is laid once, on `frame0`.

## For Rendering

The table's `x0`/`x1` (districts and cross streets) are positions along that line, its strips' `z` depths across it. For a ground pixel with planet direction `q` (normalise `v_q` first):

    z = r * asin(dot(q, n))
    x = x0 + r * atan(dot(q, t), dot(q, p))        // wrapped to the planet's circumference

Then paint from the table with that `(x, z)` instead of the pixel's strip position: `street_weight`, `street_paint`, `block_paint`. `{}` means the table is in world coordinates: paint as now.

- Read it once, when the street tables are sent (`PlanetView._set_lanes`): it does not change in a match, and a turn re-sends nothing.
- The avenues' and strips' line widths are in units, so they keep their size.
- The paint stays under the lane buildings (the peopled ones). The far-plan buildings beyond them have no streets, as now.
- `float` uniforms are accurate enough: about 0.02 units.

## Checked (a scratch tree of HEAD with the patch)

- `lanes_laid_check`: 0 failed ([results.txt](results.txt)). On a small and a medium planet, after 0, 30 and 90 degrees of turn: all 268 and 512 buildings of a district with a stretch come back to where they were laid (worst 0.000 units), and all 125 and 196 peopled ones stand in their district's stretch. The check works the formula above itself, not through `SimField`.
- `--negative-control` (the current line in place of the laid one): 8 rows fail.
- `lane_check`: 0 failed.
- `git apply --check` on the repo: clean; 0 CRLF.
- On a full shallow copy with the patch: `validate.js`, the horde-default, city-AI, scripts-table and record-paths checks, and `world-checks --verify` pass. The validator's self-test, determinism lint, ratchets and CI budgets pass on the scratch tree.
- Not run: parity (the patch adds a read and changes no behaviour).
