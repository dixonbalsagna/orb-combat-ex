# calm-rebuild: a ground material made again mid-session takes the calm at once

Rendering, 2026-12-09, on the EP's brief: the gap found while building `../contrast-knobs/`.

`calm-rebuild.patch` (71 lines, sha1 abee515128f172d58f35a38128e663b66b518535) goes on top of `../contrast-knobs/contrast-knobs.patch` (6993d143). Both apply in that order on main ecb823ff6, which has the same render, sim and data as ff2a41fab and 260db9503. It has 0 CRLF. It touches two files:
- `render/core/planet_view.gd`: `set_calm` and `_make_materials`, through one `_calm_ground`;
- `render/tools/flash_reg_check.gd`: a new row.

It's render only, so golden-neutral.

## The gap

`PlanetView.set_calm(on)` sets the ground's calm uniforms only when the calm changes: it returns at once when `on == _calm`. The ground's materials are made again in the same pane when the arena's length changes, by `_bs_begin` when `_built_nc != SimConst.NC`. A material made that way while Reduce flashing (or reduced motion) is on kept the shader's defaults until the option was next turned:
- `heat_gain` 1, so a groove's glow at full strength;
- `char_gain` 1, so its char at full strength;
- `calm_ease` 0, so a new crater's colours at once.

On main the planet view is reused across matches, so a match after one of another length drew its grooves and craters in the full look under Reduce flashing. The tile ground copies the ground material's uniforms, so it had the same gap.

## What the patch does

One function, `_calm_ground`, sets the ground's calm uniforms from `_calm`:
- the grooves' glow and char;
- the crater ease;
- the contrast knobs, whose `_calm_knobs` it replaces.

`set_calm` calls it when the calm changes. `_make_materials` calls it for every new material, so a material made while the calm is on is calm from its first frame. When the calm is off, it sets exactly the shader's defaults, so nothing changes in normal mode or on a first build.

## The row

flash_reg_check gets row 6c, beside section 6's rows for these uniforms. It does four things:
- turns Reduce flashing on;
- makes the same pane build its ground's materials again (`_built_nc = -1`, then a new match);
- checks the new material's `heat_gain`, `char_gain` and `calm_ease` are `HEAT_CALM`, `CHAR_CALM` and 1;
- turns the option off and checks they're back to 1, 1 and 0.

**Before the fix** (main + contrast-knobs + the row): FAIL. The new material reads `[<null>, <null>, <null>]`, never set, so the shader's defaults. The other section 6 rows pass.

**After the fix:** `ok`, `[0.0, 0.35, 1.0]`, and back to full strength with the option off.

## Checks

On ff2a41fab + contrast-knobs + calm-rebuild, one Godot job at a time, below-normal, each with a fresh data folder and a time limit:
- **The EP's render gate set:** all 25 runs exit 0 (flash_reg_check with the new row included).
- **horde_draw_check:** 69,558 checks, 0 failed.
- **validate.js:** 0 errors.
- **Golden-neutral:** render determinism gives the same finals as clean main, 3281c6876088adea (seed 12345) and 88b4ebd6b45ece89 (seed 4); `--intro` passes.

Record: `docs/rendering/runs/ff2a41fa/calm-rebuild/` (readings and the scripts).
