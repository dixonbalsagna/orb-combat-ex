# opening-up-pace: the half's height over 0.5 s as a reduced split opens (Camera, 2026-12-20)

A one-number follow-up to opening-height (c342d52a5, the CI fix). That fix had each half take up its own height at the hurried opening's 0.28 s while a split opens under Reduce flashing, and it moved G4's scatter clip at 960 from 2.5 to 3 (over the gate). This takes the height up over 0.5 s instead.

## The change (`opening-up-pace.patch`, against c108f888f; applies, 0 CR)

- `render/camera/camera_params.gd`: new `POC_PANE_OPEN_UP_REDUCED = 0.5`.
- `render/camera/split_rig.gd` `_outputs`: the height blend's pace is `sep × POC_PANE_OPEN_REDUCED / POC_PANE_OPEN_UP_REDUCED` (it was `/ POC_PANE_OPEN`).
- Reduce flashing off, and everything outside a two-player Pile-On, are unchanged: the line runs only there.

## The readings (Orb's state, Reduce flashing on, the full clips; 960 full/half scale, 1024 full/half scale; primary, with the area reading where it decides)

| Height pace | Scatter | Apart |
| :--- | :--- | :--- |
| 0.28 s (main, c342d52a5) | 3 / 3, over the gate; 2 / 2 | 2 / 2; 2.5 (area 3.5) FAIL / 2.5 |
| 0.4 s | 3.5 / 3.5 FAIL; 2 / 2 | 2 / 2; 2 (area 3.5) FAIL / 2.5 |
| **0.5 s (this park)** | **2.5 / 2.5 PASS; 2 / 2 PASS** | 2 / 2; 2 (area 3.5) FAIL / 2.5 |

- Scatter is back to a pass at both sizes.
- Apart's fail, at 1024 full scale on the area-15% reading, is the same at every pace and is on main today. So it isn't this park's. A read of apart on 0791cef54 without opening-height is queued, to say whether it came with that fix or with other commits since f0c230c2f (where apart passed: 2.5 / 2, 2.5 / 2.5).

## Checks

- pile_calm_check "two, the opening": 0.17 of the height (at most 0.20; 0.4 s read 0.07, 0.6 s with no height pace 0.26).
- pile_calm_check 84/84 in main's state and in Orb's state (the 0.5 s tree, 0791cef54 + the change).

## The look gate (internal, fighters visible; in Camera's scratch)

The side-by-side is the scatter clip, seed 3, Reduce flashing on, 960x540, Orb's state. Left is main's camera (0.28 s); right is this park.
- The frames are pixel-identical through tick 90. They differ from 92 to about 130, while the split opens (each half's height comes in more gently), and are the same again by 150.
- Stills at ticks 90, 96, 100, 104, 112 and 120, and a GIF of ticks 84 to 140.
- No dissolve, fade or blur, and nothing is drawn over the fighters. The divider is the same hard line.
- The move hints sit differently in two stills, because UI keeps them off the fighters as the picture changes.
