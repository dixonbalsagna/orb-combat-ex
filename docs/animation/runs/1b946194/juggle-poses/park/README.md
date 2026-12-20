# juggle-poses (parked 2026-12-20): the pack body's fifteen juggle and guard poses

Step 1 of `docs/animation/juggle-plan.md`. **Inert: nothing plays them yet.** The body's layer comes with the next park, once Encounter and Simulation name what a broken body says.

| File | Change |
| :--- | :--- |
| `render/anim/tools/waves/horde1.mjs` | 15 holds `jg_*`: break (up, driven), three juggle hits (fold, arch, turn), hang, fall, the bounce off the ground, open on the ground, slam (driven, impact), airborne reel (two), bruiser's guard and its jolt |
| `data/anim/waves/horde1.poses.json` | Generated from it; the 24 old poses and the sequences are unchanged |
| `render/anim/tools/anim_check.gd` | One row in `_test_horde_poses`: 15 holds, within the joint limits, no two (nor any and the knock-out) over 0.60 outline overlap |

Animation's own paths only; no grant. Patch sha1 `a69bb780dec8be39fd25eeaf8781d423491055a9`.

## Checked

- Applies on main, and on main after `body-forms/` and `heavy-chambers/`.
- `_test_horde_poses`: 26 checks, 0 failed. The new row fails when its bar is lowered (nearest pair: slam impact and knock-out, 0.56).
- `pose_lint` on the 15: 0 issues. `validate.js` 0 errors, self-test 10715/10715. Content screen 0 hits. No CR bytes.
- Not run: the whole `anim_check` (nothing that plays is changed).
