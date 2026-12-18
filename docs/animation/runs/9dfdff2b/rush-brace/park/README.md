# rush-brace (Animation, 2026-12-18)

The attack-polish brief's P1 and VFX's Land step: a braced stop at the end of a lunge. Render only. Full account in `docs/animation/rush-brace.md` (inside the patch).

Apply in order on 670a3fc52 (or later main):

    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/rush-brace/grant-tools-rush-brace.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/rush-brace/rush-brace.patch

`grant-tools-rush-brace.patch` is Tools' file (`tools/schemas/anim-agency.schema.json`, the new `rush_brace` key): it lands with the main patch, because the schema refuses the data without it.

## What the player sees

When a lunge arrives (the seat's press at a body or rival from range) the legs, pelvis and lower back snap to the fighter's own braced stop on the arrival tick, hold 4 ticks under the blow's contact and let go over 4. On the ground it is the air brake's skid-in pose, in the air its plant; per fighter. The arms stay the blow's. Switch `RenderAnim.rush_brace`, `--no-rush-brace` is the before; data `agency.json` `rush_brace`.

## Checked

- `_test_rush_brace` (new, in the push set, 15 s): off, nothing is braced; on, the pelvis sinks 6 units (32 to 26) on the arrival and is back by 9 ticks after; the contact solve is whole on the landing tick either way.
- Push set in Orb's state: 0 failed. `_test_horde_strikes` and `_test_horde_poses` 0 failed. `tools/validate.js` 0 errors.
- Joint-limit lint (`joint_scan --strict`), with `set-back-latch` stacked: exit 0, 0 of 1166 poses.

## Not checked

- The look gate on a ground lunge: the web scene I stage puts the seat in the air, where the brace uses the plant pose and the difference at the Pile-On scale is small. The ground case is measured (pelvis, feet), not pictured. Say if you want it staged before the gate.
- Both flash modes (the brace is a 6-unit sink and a leg set, no flashes); determinism and the render gates (render only; no sim write).
- The kept last-5 poses for VFX's copies are not in this park.
