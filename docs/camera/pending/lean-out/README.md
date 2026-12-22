# lean-out: the fallback for Orb's copy (Camera, 2026-12-22)

**Apply this only if the landscape lean's pictures are bad or don't come by 05:15.** It takes the lean change back out of `building-meet` and keeps the half whose pictures have been seen: the camera noticing building hits.

- `lean-out.patch` changes one place in `render/camera/split_rig.gd`: the lean goes by the zoom asked for again, as it did before `building-meet`. Nothing else.
- It passes `git apply --check` on main 44dbb565b. No game run has been made with it.
- **What comes back with it:** after a bounce, while a landscape shot is on, the camera's code swings the picture by 0.050 of its width in a tick. That was there before `building-meet` too.
- `building_meet_read.gd` reads that 0.050 again on its "bounce, low" row. It's a reading, not a check, so nothing fails.
