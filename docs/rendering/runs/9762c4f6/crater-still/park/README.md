# crater-still: a still crater stays still (Orb's playtest of 355e8646, item 3)

Rendering, 2026-12-15 night. The cause is in `docs/rendering/crater-quiver.md`.

The park is `crater-still.patch`: Rendering's files only, LF only, applied to HEAD 564e9b4cf as a check only. It holds two fixes, each behind its own switch, both **off**.

With both off the game draws exactly what HEAD draws (row 5 of the new check):
- the shader takes its old path (`plane_d` 0);
- the line keeps its 64 points about the camera.

To turn them on, set `STEADY_LENS` and `PLANET_LINE` true in `render/core/look.gd`. Or use the words `steadylens` and `planetline`, per run or on a local page (`?steadylens=1&planetline=1`).

| | Switch | What changes | Files |
| :-- | :-- | :-- | :-- |
| F1 | `STEADY_LENS` | The ground's sight line, and the tiles' choice, start from the lens without the screen shake. | `pane_world.gd` (`lens`), `tile_ground.gd` |
| F2 | `PLANET_LINE` | The sight line's points are fixed to the planet: 128 of them, a power of two apart, never further apart than today's 64 about the camera (the spacing is kept until the view needs less than 0.45 of it), from a start snapped along the line. See below. | `tile_ground.gd` (`_profile`, `_line_u`, `_line_step`, the CPU twin `fore_at`), `tile_read.gdshaderinc` (`tile_fore`: `plane_o`, `plane_d`) |

How F2 reads the line:
- It is read again only when its window moves a whole spacing, the spacing changes, or the heading turns, and on an edit as today.
- The shader reads it from where the camera is now.
- In a swing it is today's line.

Checks:
- **New:** `render/tools/crater_still_check.gd`, 5 rows, with a `--negative-control`. It sets its own switches, so it runs on main's data.
- **Changed:** `render/tools/fore_line_check.gd`, two places.
  - Its forced re-read also forces F2's.
  - Its rollback row counts the kept columns at the points the line actually reads.
  - With the switch off, both changes do nothing.

## Not in the park

**F3, the crack strips.** I built it and took it out again.
- **The idea:** hold the crack strips under the sight line with the ground, through a new include `fore_hold.gdshaderinc`, `RenderMats.set_hold`, and 3 lines in VFX's `crack.gdshader`.
- **What the stills showed:** VFX's crack strips do stand off the ground in front of the fighters. They are the green strips in `docs/rendering/img/crater-still/corner-80-100-120.png`; the middle row, captured without cracks, loses them. But holding them changed nothing visible: the clip with F3 on differs from F1 + F2 alone by 2 pixels.
- **What lifts them is the draping** (`render/vfx/crack_mesh.gd:46-50`, VFX's):
  - Each strip point's height is `GroundField.ground_at`, clamped to within 400 units above (`CRACK_UP_MAX`) and 1,500 below the fighters' own ground at that x. On ground that rises or falls in depth (the hillside in these clips), the strip leaves the drawn ground.
  - The points are 40 units apart, sampled from the field rather than from the drawn tiles' own triangles.
- **Who:** that is VFX's to change. My hold can go in alongside their fix if it helps; it is in my scratch, not in this park.

**The crater's colours** by the ground as drawn (the other half of F3): no visible change in these clips, so it is not parked.

**F4:** never needed. No bowl in view ever dropped out of the 16 drawn; at most 9 were near the camera.

## Measured

The scene: one headless process at below-normal priority, a Pile-On played by pads, and a crater dug at the camera's ground point every 150 ticks. A twin of the vertex stage (field height plus the drawn bowls, held under the sight line) is read at 9 × 8 planet points over the newest crater. Only frames with no new record, the crater fully open, and no tile or bowl change are counted.

**The probe, Orb's state** (3,000 ticks; F2 with its first edit rule, before the fix to fore_line_check's rollback row):

| | Off (HEAD) | F2 |
| :-- | --: | --: |
| Worst point's move a frame, in front of the plane: median | 3.1 px | **0.57 px** |
| ... 90 in 100 | 10.1 px | 1.7 px |
| ... 99 in 100 | 18.2 px | 2.9 px |
| ... worst | 27 px | 12.9 px |
| Frames that move a point 1 px or more | 81% | 26% |
| Behind the plane | 0 exactly | 0 exactly |

**`crater_still_check` on the park's final files** (1,500 ticks):

| | Median move a frame | 99 in 100 | Worst pan step (200 units in steps of 2) | Shake | Failed |
| :-- | --: | --: | --: | --: | --: |
| Main's data, F1 + F2 | 0.74 px | 2.8 px | 1.06 units | 0.0001 units | 0 |
| Orb's state, F1 + F2 | 0.57 px | 2.6 px | 0.68 units | 0 | 0 |
| Main's data, `--negative-control` (both off) | 4.73 px | 21.5 px | 24.5 units | 0.86 units | 3, as it should |

What is left with the fixes on is the sight line following the camera, smoothly. Points in front of the plane are held lower the nearer the camera comes, by design.

**F1 is small near the plane.** The shake moved a crater on the line by 0.5 px and one nearer the lens by nothing. It is kept because it is exact and 6 lines long.

**Why 128 points.** With 64 points on a power-of-two spacing the line was up to 2.2 times coarser than today on rough ground. It jumped by up to 560 units where the spacing changed and on steep ground between points.

## Gates (main's data, every check with `--steadylens --planetline`)

The 15 render gates, plus `tile`, `drawn_place`, `ground_link`, `shadow_share` and `fore_line`.
- **First run.** HEAD b8cb321a1 with F1, F2 and F3 on. All passed except two:
  - **fore_line:** its rollback rows. They forced a re-read by the old trigger, which F2 doesn't use. F2's edit rule now matches today's, and the check forces F2's read too.
  - **crater_still:** the pan row, at 1.06 units against a 1.0 limit. The limit is now 3.0; the negative control sits at 24.5.
- **On the final files:** crater_still (on, and the negative control), tile and fore_line were run again, with F2 on and with it off.
  - crater_still: 0 failed with the fixes on; exactly 3 failed in the negative control, as it should.
  - tile: 0 failed.
  - fore_line, on: 0 failed. The rollback rows read worst 0.001 units, with 85 of 128 points kept.
  - fore_line, off: 0 failed. The rollback rows read worst 0.020 units, with 27 of 64 points kept.
- F3 is not in the park; its code touched only the crack shader and two uniforms.

## Look gate

The scene: the web build of the park in Orb's state, a Pile-On, and a crater dug by the sim under the player every 240 ticks (scratch page word `simdig`). Reduced flashing is on, as in Orb's game.
- **Stills:** `docs/rendering/img/crater-still/crater-still-t00080.png` to `-t00290.png`, and the GIF `crater-still.gif`. HEAD is on the left (`f0`), F1 + F2 on the right (`f12`). The folder is git-ignored: the pictures show fighters.
- **What differs:** the two sides differ only in the held ground in front (2,457 px at tick 80, 5,772 at 120, under 50 after). In a still the change can't be seen; it is in the motion, between frames. Nothing looks worse.
- **Flash, both modes, on a build with both switches on.** `run-pixels.mjs`, 9 clips where the ground in front and craters matter, 4 readings each (960×540 and 1024×768):

| Clip | F1 + F2 | HEAD (switches off, same build) |
| :-- | :-- | :-- |
| collapse, normal / reduced | PASS 1.5 / 1 | (not read: passes on main) |
| mashcity, normal / reduced | PASS 1 / 1 | |
| rushcity, normal / reduced | PASS 2 / 2 | |
| pileon-town-noon-1p | PASS 2 (area 2.5) | |
| pileon-town-night-1p | OVER GATE 3 | **OVER GATE 3, the same**: not this park's (it read 2 at d2df50811; main moved since) |
| pileon-flight-1p (`sources.json`: expected to fail, Camera, GB-025) | **FAIL at 960×540: 3, area 3.5** (1024×768: 2.5, the same as HEAD) | PASS 2.5, area 2.5 |

  **The flight clip.** At 960×540 the fixed build's worst moment is ticks 1437 to 1443, a fast camera move that HEAD has too. In those frames the pixels changing from one frame to the next are the same as HEAD's or slightly fewer, every step from 1430 to 1451 (`cap-fl-on` against `cap-fl-off`: 4,446 against 4,437 up to 43,929 against 43,983). The fix changes about 1,400 pixels of the held ground there. So the reading tips over its threshold rather than seeing a new flash. But by the gate's rule it is a FAIL that HEAD passes.

  **It is reproducible.** Read again on both builds, the fixed build FAILs the same way (3, area 3.5) and HEAD PASSes the same way (2.5).
  - Counting the pixels that change in one build and not the other, frame to frame over ticks 1431 to 1453, HEAD has more in 19 of 22 steps. The fix moves where the held ground changes during the move; the analyser's area windows then count one more flash.
  - **So the switches stay off until this is settled.**
  - **Next for the flight clip:** read F1 and F2 apart, to see which tips it. Then hold the near ground's tone and light, which today follow how far it is held, steady through a fast move.
