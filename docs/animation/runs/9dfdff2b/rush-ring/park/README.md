# rush-ring (Animation, 2026-12-18)

The last solved poses kept during any rush, for VFX's copies along a lunge (the attack-polish brief; VFX's Leave step: "solid copies of the pose you really had"). Render only; no data. **Stacks on `set-back-latch/`** (so on `rush-brace/`); account in `docs/animation/rush-brace.md` ("The kept poses"), edited by the patch.

    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/rush-ring/rush-ring.patch

## What changes

`AnimFighter.press_pose(back)` used to hand VFX poses only while a styled blow played or a zip flew. A Pile-On lunge is neither, so VFX had nothing real to draw. `press_ring` (12 poses or 0.4 s) is now filled during any rush too. Each entry: `q`, `hips`, `root_off`, `pos` (the fighter's world position), `vface`, `T`. `press_pose(0)` newest, `press_pose(4)` the fifth back. Switch `RenderAnim.rush_ring`, `--no-rush-ring` the before. Cost: one copy of the 27 bones a tick while a rush flies. Nothing is drawn by this patch; it changes no picture.

## Checked

`_test_rush_ring` (new, in the push set, 12 s): five poses kept from the sixth tick of a staged lunge's flight, each a full pose, in time order and strung along the path; with the switch off a flight keeps next to nothing. The row ran with `rush-brace` under it. The patch applies on the stack (checked on a copy of the six files).

## Not checked

The whole push set with this patch (it ran the new row only, with the brace row).
