# Does WorldLandmarks.inView match the picture? The rest-swing views of Encounter's view read, drawn

Rendering, 2026-12-17. **Verdict: inView matches the picture near the fight, and over-reports far away.**
- **Near:** every landmark it puts in the lens within 3,000 units of the player shows (13 of 13). That is mostly the town the fight is in.
- **Far:** of the 38 far ones (3,768 to 12,401 units), only 6 show, all within 6,041 units. No peak shows.
- **Why the far ones don't show:**
  - the planet's curve, seen from the camera's place (11);
  - the drawn ground between (11);
  - the frame's bottom edge (10).
- **Nothing is missed:** no city, town or peak the picture shows is missing from inView's sight list.
- **Coasts are outside its reach:** inView has no coast kind, and sea shows in 32 of the 128 pictures.

## How it was read

- **Data:** Encounter's view read, `docs/director/runs/c66d2c3a/view-read/`: `views.csv` and the 8 swing-on replays (seeds 7, 11, 23, 3, 5, 13, 17, 19; 16 views each, 128 in all).
- **Tree and setup:**
  - the tree: an archive of 53208ba72 plus the rear-third park (code and fodder), in Orb's full state (29 keys, 0 wrong), exported for the web;
  - each replay played back in the page with its own setup (no v2, no assists, as recorded), and slot 0's hp set to maxhp before every step;
  - all 128 views reached the replay's own checkpoints with no mismatch (387 to 398 checkpoints per replay headless; every 600th in the page).
- **Stills:** one 1280 × 720 still at each view's tick, reduced flashing, no HUD. One guarded capture at a time (`tools/machine/capture.mjs`).
- **The projection, from the page's own frame:**
  - **Placement:** every landmark of the planet (`WorldLandmarks.inView` with `horizonOverride` 0, a pure read) is placed on the tile ground's true globe exactly as `tile_vertex.gdshaderinc` places the ground: (R + h) along the view's `hd`, `pv`, `sd`, less R in y.
    - The drawn radius is the sim's (`share` 1: R = 13,038 in all 128 views).
  - **Projection:** each landmark is projected through the game camera (`unproject_position`) at its top and at sea level.
  - **Sight line:** the line from the lens to the top is traced against the drawn ground (`RenderTileField.height_at`, the mesh's own triangles, 240 samples) and against the sea-level sphere.
  - **"Seen"** means the top is in the frame, the line clears the ground, and at least 3 px of the landmark rise over the ground in between.
  - **Check of the projection:** the fighters' roots project onto the fighters in every still.
  - The scratch hook is `vreplay-probe.diff` (render/tools/flash_capture.gd, scratch only, not for landing).
- **Pictures:** `docs/rendering/img/inview-check/` (git-ignored: fighters).
  - `s<seed>/aNNNNN.png`: each still with marks. Yellow means in the lens per inView; orange, in sight but out of the lens; cyan, out of sight. Dashed shows the landmark's whole height; solid, the part seen over the ground.
  - `sheet0.png` to `sheet3.png`: all 128 stills, two seeds a sheet.
- **The table:** `tally.txt`, one line per in-lens entry.

## What the pictures show

| | Entries in the lens (views.csv) | Seen in the picture | Hidden |
| :-- | --: | --: | :-- |
| Near: under 3,000 units from the player | 13 | 13 | none |
| Far: 3,000 units or more | 38 | 6 (3,768 to 6,041 units; 19 to 111 px tall) | 11 by the planet's curve from the lens, 11 by the ground between (it stands 100 to 629 units over the sight line), 10 below the frame's bottom edge |
| (of the far ones, peaks) | 7 | 0 | |

- **By view:**
  - 38 views have a landmark in the lens; 19 of them show one.
  - 29 views have a far landmark in the lens; 6 of them show one.
  - The near ones are the town the fight is in, or one it touches. In those views the town is around the fighters, not behind them.
- **Where it goes wrong:** inView asks from the player's point, at the player's height, about the bearing only. The picture is taken from a lens 1,400 units from the fighters' plane toward the viewer, 440 to 2,200 units up, 30° tall.
  - **The curve:** the drawn curve is the sim's own, so it isn't the cause. But the lens stands 1,200 to 2,500 units farther from the landmark than the player, so the horizon cuts off more. 11 far entries fall under it (for example, seed 7 view 6: peak 26 at 11,747 units).
  - **The ground between:** inView does not look at it (as its head says). On this small planet the hills between hide 11 far entries the curve would allow (for example, seed 7 view 15: town 14 at 7,470 units falls on the near ground; seed 5 view 5: town 10, 629 units under the hill line).
  - **The frame's height:** when the fighters are high up, the camera tilts up and the far ground drops out of the bottom of the frame. 10 far entries fall below it (their tops at 725 to 839 px on a 720 px frame).
- **Haze:** no far landmark is hidden by haze. Those that show are drawn at full colour (seed 11 view 13: town 14 at 7,267 units from the lens). The fog's far edge (120,000 units) lies beyond the whole planet. The far land never gets that far.
- **Out of the lens but in the frame:** 36 entries. Most are the fight's own town at a wide bearing from the player, which the lens 1,400 units off still frames. Five are other towns at the frame's side edges (x 22 to 96 and 1,232 to 1,242), just outside 25.5° from the player but inside the frame from the lens. None is missed by inView's sight list.
- **Coasts:** sea shows in 32 of the 128 pictures. In 28 of them inView finds nothing in the lens. In some it is the whole horizon behind the fight (seed 3 views 12 and 13, seed 5 view 9, seed 13 view 13). inView has no coast kind, so a landmark aim can't pick these.

## For whoever brings inView's sight to the picture (World)

The picture is right by the rule. These are what the picture does that inView doesn't:
- it looks from the lens, not the player: 1,400 units toward the viewer, at the camera's height;
- the ground between hides what lies behind it;
- the frame's bottom edge depends on the camera's tilt.

In these 128 views, nothing farther than about 6,000 units from the player showed.

**Limits of this read:**
- Each landmark is judged by its centre at its top's height. A town's houses spread over its radius, so a town whose centre is outside the frame can still put houses in it (seed 7 view 13: town 4's houses at the frame's bottom, in front of the fight).
- The camera is 53208ba72's. Camera's calm-sweep (07d28a60c, on in Orb's state) has since eased one player's calm picture in fast up-and-down fights near the ground. The views here are at wave starts and ends.
