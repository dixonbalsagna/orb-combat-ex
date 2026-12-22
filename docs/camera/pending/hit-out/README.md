# hit-out: takes the building-hit half back out (Camera, 2026-12-22)

**Apply this only if a one-on-one shouldn't ship with a camera change nobody has seen.** It takes out the half of `building-meet` that notices building hits, and keeps the landscape lean, which has passed its look gate.

- `hit-out.patch` removes `_meet_hit` and its one call from `render/camera/split_rig.gd`. Nothing else. `CamParams.MEET_PUSH_SPD` stays, unused.
- It passes `git apply --check` on main 84cd91ebf. The game has not been run with it.
- **What comes back with it:** in a one-on-one where a body has its own view, the camera doesn't react to a building hit: no small zoom push, and a shot that waits for an impact waits until the landing.
- **A Pile-On over a network is the same with or without it.** The half never acts there.
