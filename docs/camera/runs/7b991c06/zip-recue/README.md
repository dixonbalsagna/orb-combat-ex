# zip-recue: a zip cued during a zip hold eases, it doesn't step (CI fix)

CI on 9d7431f2a and b79775e46, "Godot headless checks 1 of 3, d (camera)", launch_shots_check: 1 of 1061 FAILED,
"AI fight 3, energy model: a jolt of 0.100" (the line is 0.10). It passed on d5e1a42ab. Reproduced on main 5d048bdfa
in main's state: the same 0.100.

## What happened

Tick 3062 of AI fight 3. The one view is holding a zip (`_lg_slot` 0). Both fighters stand nearly still. A second zip
cue arrives while the first hold is still on the screen. `_read_move_cue` set the hold's frame (`_lg_mid`, `_lg_f`) to
the live pair at once. The shared view's target moved 216 units in a tick (75,432 to 75,648). The shared camera leads
its target's speed, so the whole step reached the screen over two ticks (0.112 then 0.099 of the width), then stopped
dead. That stop is the 0.100 jolt.

The camera code hasn't changed since the fight passed. The fight did: after the chain, the computer's signature is its
stick hold, so fight 3 now plays a zip straight after a zip.

## The fix (render/camera/split_rig.gd, one function)

In `_read_move_cue`, a zip cued while a hold, or its ease back (`_lg_rel`), is on the screen keeps the frame where it
is. The frame is re-measured from the new middle and eased to the new pair's box by `_update_lunge`, the same ease a
hold already uses (ZIP_FRAME_TAU). A zip with no hold on the screen starts as before. A new counter, `lunge_recues`,
counts the re-cues.

It changes only the camera. No sim state is touched and every hash is the same.

## Results

See results.txt. Short form:
- launch_shots_check, main's state: AI fight 3's jolt goes from 0.100 to 0.008. Fights 1 and 2 are unchanged
  (0.039, 0.006).
- The camera job's 19 checks, plus chase_rush_check and pile_calm_check, pass in main's state and in Orb's state.
  hud_check passes in Orb's state. split_sweep (the nightly) passes in main's state.

## Apply

`git apply docs/camera/pending/zip-recue/zip-recue.patch` on 5d048bdfa. Camera's own file only, no grant needed.
