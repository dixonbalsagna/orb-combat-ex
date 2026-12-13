# hud-anchor-limit: a place behind the camera stays near the screen (Camera, 2026-12-12)

`SplitFrame.hud_anchor` tells the interface where a fighter is on the screen. For a point level with the camera or behind it, the answer ran into the hundreds of thousands of pixels, and so did the height it gave.

**Now neither goes further than 4 screens past an edge,** on the side the point is on. A point near the screen gets exactly the answer it got before, and `visible` is untouched.

One patch against main at `fac7f3815`: `render/camera/split_frame.gd` and a new row in `split_vision_check.gd`, which CI already runs.

| `split_vision_check`, main's data | |
| :--- | :--- |
| With the limit | 1,303 of 1,303 |
| The new row without it | fails 349 times, as it should |

It doesn't depend on `calm-two`; they apply in either order. Nothing drawn should change, since the interface draws only what is visible. I haven't run UI's own checks with it.
