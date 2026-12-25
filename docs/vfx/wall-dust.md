# The puff off a wall (VFX, 2026-12-25)

A flight or dash that comes to a building's side turns up it (Simulation's `walls-turn`; event `wall_meet`). At the touch a few small puffs of masonry dust leave the face, out from the wall and down it. More and larger with speed: 2 at 300 units a second, 6 at 3,300 and over; nothing under 300. Halved under reduced motion, fewer at lower quality. Behind any body nearby, as all dust is. Drawing only; numbers in `data/vfx/react.json` `wall`.

It shows only once the sim sends `wall_meet` (walls on, `wayOver` on).
