# kept-capsules (Animation, 2026-12-18)

VFX's three asks for their Land and copies park: the kept poses as capsules, the brace cue, the switch names. **Stacks on `rush-ring/`** (so on `set-back-latch/` and `rush-brace/`). Render only; nothing is drawn. The answers, with names and shapes, are in `docs/animation/rush-brace.md` ("What VFX reads"), which this patch edits.

    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/kept-capsules/kept-capsules.patch

## What it adds

- `AnimCapsules.read_kept(view, entry, cam_basis, globe_r, out)`: a kept pose (`press_pose(0..4)`) in the shape `read_slot` fills (`anchor`, `seg[10]`, `rad[10]`, `box`, `a`, `b`), through the view's own transform. `AnimCapsules.read` gained an optional `kept` argument that it uses. Ring entries now carry `tick` (the sim tick solved on) and `curl` (the hands'; the capsules' hand ends need it).
- `AnimFighter.brace`: `{on, w, end, tick}`; `tick` is the arrival (the blow's landing tick).
- The switches are `RenderAnim.rush_brace` and `RenderAnim.rush_ring`.

## Checked

- `capsule_check.gd` (headless scene): 176 checks pass, including new rows: a kept pose of the pose he has now reads within 0.05 units of `read_slot` for all five slots, and an empty entry reads as not ok.
- `_test_rush_ring` and `_test_rush_brace` (new lines for the tick, the curl and the cue): 0 failed.
- The six patches apply in order on a copy of the eight files they touch.

## Not checked

The whole push set with this patch (it ran the two rows). A copy that faced the other way (a turn in flight) is the caller's to skip; the read does not mirror.
