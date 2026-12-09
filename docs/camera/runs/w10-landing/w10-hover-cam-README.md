# Parked: the camera on window 10's hovering start (w10-hover-cam)

Camera, 2026-12-08, on the EP's window 10 brief. Checks the picture on World's hovering start (`docs/world/pending/w10-opening-middle/`, HOVER.md) with World's three patches on main 86d0af0cb in a scratch tree. One row failed on World's tree (the air arrival snapped), and two camera checks failed after it. This park fixes all three. Records: `docs/camera/runs/86d0af0c/w10-hover-cam/results.txt`.

## Verdicts

| Row | World's tree (main + World's three patches) | With this park |
| :--- | :--- | :--- |
| 1. O5: both in one picture from tick 1, 45 openings | **Pass.** My own run: 26 of 45 hover. Intro ticks split 0. At fight tick 1: split 0, outside 0, smallest 81 px (big 17/2), tightest margin 136 px (World had 138). Ticks 1 to 120: split 0, outside 0, smallest 52 px, margin 120. Intro off: smallest 71 px, margin 146. Main for comparison: 340 split ticks in ticks 1 to 120, smallest 24 to 28 px. | The same numbers |
| 2. Smallest fighter at least 0.055 of the height from tick 0 (9b row) | **Pass.** split_sweep's opening (seed 3) is 0.099 (71 px) at tick 0, and that is the minimum over ticks 0 to 180 (cpu seats: 0.090 at tick 137). The highest hover (3/2, 1,289 units) is 0.099. Main had 0.047 and 0.034. The 0.047 stretch is gone. | The same numbers |
| 3. Air arrival eases, no snap | **Fail.** One tick after the smooth stop, a hard cut to the ground landing's low angle (pitch −6, anchor 0.74), a 9.37 px impact shake and the push. During the fall the set-down rule held the camera (the hover fall's first tick moves 394 units), then let go with a 68-unit step. In the classic intro, a 127 px jolt at mid-fall. | **Pass.** No cut at the arrival (cuts only at the fall's start and the stare). Pitch 0, shake 0.08 px (residual). He settles at the fall anchor 0.38 (274 px, as a ground landing does), then eases over 0.6 s to 0.62 and r 0.12. Largest speed change 17 px/tick² (classic 10). Reduced motion: the camera waits still on the spot, no cut. |
| 4. split_sweep and the camera checks | **Fail.** swing_shot_check, 2 of 164 (also fails on World's tree without my fix; passes on main). | **Pass.** All 20 camera checks, split_sweep, and Rendering's 26 gates exit 0 |

## Faults found, and the fix (`render/camera/split_rig.gd`, `camera_params.gd`)

1. **The arrival was treated as a landing.** `_intro_land` now takes the sim's `entrance_land` mode. Arriving in the air (`mode "air"`) is a new phase, `arrive`: no cut, push, shake or pitch. The fall shot stays on him and eases (smoothstep over INTRO_ARRIVE_T 0.6 s) to the anchor INTRO_ARRIVE_ANCHOR_Y 0.62 and the zoom INTRO_ARRIVE_R 0.12. The fall's reference height is his stopping height (`_arrive_y`: World's `openingHover` height for the hoverer, else the ground), so he settles on the anchor where he stops.
2. **The set-down rule held the camera through the fall.** An intro fall is excluded: the sim moves him by a closed form, so a big step there is the fall itself.
3. **A lurch after the fall's cut.** The hover fall starts at its fastest, so the follow's speed lead is seeded at that speed (2 × height / time), not at rest. From rest it was a 114 px lurch and a bob.
4. **A reset mid-intro adopted the wrong shot.** It adopted a fall shot on the hoverer for about 100 ticks while the other fighter was off screen. `_intro_adopt` now uses the stopping height, so it adopts the stare two-shot after his arrival (checked at resets 60, 105 and 200, and in the classic intro).
5. **One frame above the top edge.** With item 3 seeded, the fall's cut frame drew him 57 px above the screen (split_sweep: "intro resize latecomer first 1", "long_look first 1"). The drawn frame now keeps an intro fall's subject's chest INTRO_FALL_EDGE (0.05) of the height under the top edge. Only the output frame changes, not the rig's state: 57 px above becomes 36 px below, and the ground falls are tick for tick as before.

**swing_shot_check (a test fixture, not a fault).** Its brawl row needs a standing fighter off the pivot. With the hover on, the default match opens with one fighter in the air, where no foot limit applies. The row now sets `openingHoverDy` to 0 for its one match, as World's own hover_start_check does, then restores it.

## The patch

| Patch | Owner | What | sha1 (of the file) | sha256 | Lines |
| :--- | :--- | :--- | :--- | :--- | ---: |
| `w10-hover-cam.patch` | Camera | `render/camera/split_rig.gd`, `camera_params.gd` (INTRO_FALL_EDGE, INTRO_ARRIVE_T, _R, _ANCHOR_Y), `tests/swing_shot_check.gd` | 9a78eb64b0dec37ad014403778052b85d5ec8c19 | f4b655fd14e0c14175cc284fc545c8cb97889c960c3fb46960ea091c746a6104 | 76 added, 10 removed |

**Landing.** `git -c core.autocrlf=false apply` after World's three patches. It needs them: `_arrive_y` calls `WorldPlanetWorld.openingHover`. It also passes `--check` on bare main 86d0af0cb, since no hunk touches World's files. 0 CRLF. Applied to World's tree, the three files are byte for byte the ones the proof ran on.

**Golden.** Rendering only (camera), so the sim is untouched. The determinism gates (plain and intro) exit 0.

## Look gate

A web export of World's tree and of World's tree plus this park, each with the same scratch-only capture hook. Seed 5, default match (medium 7/3: p1 hovers 781 over the ground), intro on, ticks 0 to 160, both modes. Side-by-sides are in git-ignored `docs/camera/img/default-view-stack/w10-hover-cam/{normal,reduced}/`, with stills at 69, 72, 85, 99, 105 and 120 and a GIF of 60 to 160 (left 1598a335 = World's, right 1598a335c = with the park). The halves differ at every still. Flash check PASS in both modes on both builds (1 dip, at the fall's cut at tick 69, as before).

At tick 99, World's tree cuts to a low angle with him low in the frame. With the park he stays where the fall put him and eases down to 0.62.

## Not Camera's, seen in the stills

The air arrival still plays the ground landing's **ring, dust and crouch pose** in mid-air (VFX's landing ring and dust, Animation's landing atom). Camera can't change those. They are noted for the EP to route.
