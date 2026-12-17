# calm-sweep: in a fast up-and-down fight near the ground, the picture eases out (Camera, 2026-12-17)

This fixes the dive-into-a-town flash fault, which is in Orb's copy today. A dash dive from high up into a town, and the up-and-down fight after it, read 4.5 against the flash gate of 2.5 on main 649279c16 in Orb's state (3, with the area reading at 4.5, on c66d2c3ab).
- **Whose:** held from tick 690 the camera reads 1.5, and the scenery alone with the camera moving reads 3.5 to 4.5. By the held-camera route, it's Camera's.
- **With this park it reads 2.5 (pass) in both modes.** The one-player Pile-On flash clips read exactly as they do without it, at every size and scale.

**What Orb would see:** in a fight near the ground where you dart up and down fast, the picture eases back so the town doesn't rush through it. You're drawn smaller for a moment (down to about 5% of the picture's height, against 10% today), with the enemies around you in view. It comes back in at the calm camera's usual slow pace. Nothing else changes.

Files:
- `calm-sweep.patch`: camera_params.gd, split_rig.gd, tests/pile_calm_check.gd, data/camera/swing.json, tools/schemas/camera-swing.schema.json. It applies to main 25a792e72.
- `results.txt`: every run, including the tries that didn't make it.

## What was wrong

After the landing the pack was still up in the air, so the fight became a run of lunges up and down at 25 to 40 body heights a second next to the town. The calm picture followed each one at 2 to 4 screen heights a second, and the town swept through the frame.
- Orb's existing dials don't help: the top speed at any step, and the lunge camera at either. Each lunge carries him to the picture's edge, where the picture must go with him.
- It's the up-and-down twin of GB-025 (the calm camera following a fast flight).

## What changes (switch: data/camera/swing.json `pieces.calmSweep`, off on main)

For one player's calm picture, within 20 body heights of the ground or sea (`CamParams.POC_SWEEP_LOW`):
- His speed up or down is smoothed: it rises over 0.15 s and falls over 0.8 s, so a run of lunges holds the picture out.
- The picture's zoom is capped where the ground would cross it at 1.5 screen heights a second (`POC_SWEEP_V`), and never draws him under 4.8% of the height (`POC_SWEEP_R`, 35 px at 720p, the halves' own sweep rule's floor).
- Only while the cap holds the zoom out (the goal is the cap's and the picture is still tighter) does the zoom go out at the sweep's pace (`POC_SWEEP_OUT`, 1.5 e-folds a second, eased). Every other zoom move keeps the calm camera's own pace.
- Higher up, going slowly, or with two players: as today.

## How small he gets

At worst 4.8 to 4.9% of the picture's height (the rows and the trace), against today's 10% floor. He is never off the picture.

## Checks

- **pile_calm_check: 68 of 68 in both states.** These include two new sweep rows; the governor is switched on for them whatever the data says.
  - After a dash dive into a town, the picture goes up or down faster than 2 heights a second on 10 ticks (main's data) and 2 ticks (Orb's state), against 23 and 15 with the switch off. The line is half.
  - The fastest is 2.30 and 2.23 against 4.53 and 3.86. He's drawn at least 4.9% of the height, and is off the picture on 0 ticks.
  - With the switch off the governor never acts.
- **target_frame_check:** 36 of 36 in both states.
- **Flash** (Orb's state, main c66d2c3ab, the same base with it off beside it):

| | Off | On |
| :--- | :--- | :--- |
| The dive, reduced, 1280x720 full / half | 3 (over) / area 4.5 (fail) | **2.5 / 2.5, pass** |
| The dive, normal | 3 (over) / area 4.5 (fail) | **2.5 / 1.5, pass** |
| pileon-town-night-1p, 960x540 and 1024x768, full and half | 1.5, 1.5, 2, 2 | the same |
| pileon-town-noon-1p | 2.5, 1.5, 1.5, 2 | the same |
| pileon-flight-1p | 2, 2, 2, 2.5 | the same |

- **The look gate:** the pictures are identical up to the dive. From the landing the governor's picture is out (up to 51% of the picture differs) and is back to the level one by about tick 1100. The stills show the fighter, so they stay outside the repo; ask and I'll send them.

## Needs

- **Tools:** a trial row turning `pieces.calmSweep` on in Orb's state.
- **A grant** for the schema line, which is in the patch.
