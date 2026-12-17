# height-tilt: flying up, the camera tips down to keep the ground in shot (Camera, 2026-12-17)

Orb's playtest of 15 December, item 6: "as the fighter goes up into the sky, the camera should adjust to fit the ground in the shot dynamically ... this effect should be subtle". The plan is `docs/camera/height-tilt-plan.md`; the stand-in's picks are in `docs/ep/proposals/ground-speed-view-2026-12-16.md`.

**What Orb would see.** Flying up, the picture tips down a little at a time, so the ground and the town stay along the bottom of the picture instead of dropping out. Near the ground nothing changes. Coming down, the picture levels out again, finishing just after he lands. The two dev keys move where the horizon is held and how far the camera may tip.

Files:
- `height-tilt.patch`: camera_params.gd, split_rig.gd, tests/pile_calm_check.gd, data/camera/swing.json, tools/schemas/camera-swing.schema.json. Re-based on 2026-12-17 pm onto main 58584b237, with calm-sweep in and **without lead-room**. There pile_calm_check passes 80 of 80 in both states (Orb's state with calm-sweep, the rest swing and the tilt on) and target_frame_check 36 of 36; the end of results.txt has the runs. If lead-room lands first, one hunk in split_rig.gd needs re-basing.
- `results.txt`: every run.
- The stills are in `docs/camera/img/height-tilt/`.

## What it does

- **The rule.** Flying up, the picture tips down just enough to hold the horizon at 0.85 of the height (`CamParams.HT_HORIZON`), never more than the cap (`HT_CAP`, 15 degrees).
  - The sum is the probe's exact one: the camera stands in front of the fighter on the globe, and the tilt raises it as it swings round.
  - It reads the eye height from the camera's own last frame, over the ground or the sea.
  - Near the ground the sum asks for no tilt, so ground fights are today's picture to the digit.
- **The ease.**
  - The aim is smoothed over 0.8 s as it grows and 0.25 s as it falls.
  - The tilt turns at most 4 degrees a second tipping down and 12 coming back, with its speed changing at most 10 and 24 degrees a second each second.
  - Going down it reads the height 0.5 s ahead, so a dive levels out about when he lands.
  - No tick of it is a cut.
- **With the shots.** The tilt is the base. A low-angle shot lowers it by its own degrees, and a high-angle shot takes the larger of the two.
- **The three placement rules stay on.** The one view's up-down keep, the one-player box's up-down placement and the pair's Newton placement now switch off only for a shot's own pitch (`_pitch_shot`), not for the height tilt. Under the tilt the player stays in his box at every height (the rows below).
- **Where.** The one view: one-player Pile-On, two players in one picture, and a duel's one view. It eases back to level in a split, a solo shot, the intro, and on the old strip ground.
- **The switch.** `data/camera/swing.json` `pieces.heightTilt`, off on main. With it off, the picture is the same as today to the digit (the rows check this).
- **Orb's dials.** Two rig variables for Tools' dev keys:
  - `SplitRig.ht_horizon`: the horizon's place, 0.85 to start;
  - `SplitRig.ht_cap`: degrees, with the steps 12, 15 (the start) and 22.5; 0 turns the tilt off.

## Ground in the picture against height (rows, Orb's state; main's data the same)

| Cap | Small planet | Standard planet |
| :--- | ---: | ---: |
| Today, level | about 8.5 to 10 body heights | about 14 to 15 |
| 12 degrees | 25 | 40 |
| 15 degrees (the start) | 30 | 50 |
| 22.5 degrees | 50 | 80 (90 on the re-based build) |

These are the highest held heights (5 to 120 body heights) with ground still in the picture. They match the plan's sums (24, 29, 48 and 42, 53, 88).

Held still on the way up with the 15-degree cap, the horizon stays at 0.84 to 0.85 of the height while the tilt is under its cap, and the player's chest stays in his box. In a climb to 50 body heights and a dash dive back, the tilt keeps to its rates, makes no cut, never loses the player, is at 8.8 degrees at the landing and is level 47 ticks (0.8 s) later.

## Checks

- **pile_calm_check:** 76 of 76 in both states with the tilt on in Orb's state. With the cap-step rows added, every tilt row passes again in both states (12 rows).
- **target_frame_check:** 36 of 36 in both states.
- **The other camera checks** (CI runs them on main's data only, where the switch is off):
  - In Orb's state with the tilt on, eleven fail.
  - On the same build with the tilt off, the same eleven fail with the same lines. Those failures are Orb's state's, not the tilt's (results.txt section 3).
  - The split sweep floods an index error in `_many_pane_tick` in Orb's state, which this patch doesn't touch.
- **The look gate:** web exports of Orb's state (tilt off, the 15-degree cap, the 22.5-degree cap), two scratch scenes (a climb, and a dash climb to some 75 body heights), captured in both modes.
  - The pictures differ only while he is high: up to 39% of the picture on the climb and up to 51% on the high one.
  - They are identical before the climb and 0.8 to 1 s after the landing.
  - On the high scene the 22.5-degree step keeps a band of ground and town at the bottom where 15 degrees leaves a sliver (`high-15-vs-22-t600.png`).
- **Flash, both modes:**
  - **The climb:** 2.5 with the tilt off and 1.5 with either cap, both modes. All PASS: the tilt lowers it.
  - **The high scene fails in all three builds:** 4.5 tilt off, 4.5 at 15 degrees, 4 at 22.5. The worst second is the dash dive into the town in every build, so the fault is following a fast dive, not the tilt.
  - On the two-second-memory reading the 15-degree build reads one more than tilt off there (4.5 against 3.5 at half scale). The 22.5-degree build reads 3.5 and 4.
  - Most captures started on a quiet minute. The loads are in results.txt; the high scene's ran at 1 to 18%.

## Owed, not in this patch

- **Tools:** the two dev keys (render/core/dev_dials.gd, data/dev/dials.json) and a trial-switches row so Orb's state turns `pieces.heightTilt` on.
- **A grant** for the schema line (tools/schemas/camera-swing.schema.json, Tools').
- **Camera, a new finding:** a dash dive from high up into a town reads over the flash gate (4.5) with or without the tilt. Next step is a held-camera read (tools/flash/held-camera.mjs) to see whose it is, then a fix.
- **Per-pane pitch** (the halves of a split tilting each on its own): later, with Rendering's one line in main.gd.
