# Swing-line: the ground in front of the fighters holds still through a swing

Rendering, 18 December 2026, on the EP's go. This fixes a bug in Orb's copy. In Orb's state, crater_still failed at 25.66 px p99 (the limit is 6). The trace shows a true quiver, not legitimate camera motion.

- **Off by default.**
- **On in Orb's copy through a trial row** (`swing_line`), so it reaches the next copy.
- **The switch stays** for the bisect.

## What was wrong

- **Bisect** (670a3fc52, Orb's state, one key off at a time):
  - height tilt, calm Pile-On and calm sweep off: no change;
  - rest swing off: it passes (2.93 px p99).
- **During a rest swing**, a fixed planet point's drawn height in front of the fighters dropped 10 to 15 units a frame. Then it snapped back 30 to 46 units, every 4 ticks. That's up to 54 px a frame, jagged, so it's quiver.
- **The cause is in `render/core/tile_ground.gd`.**
  - While `S.swing.active`, F2's planet-fixed sight line is switched off, and the foreground rule's line is read again only every `TILE_PROFILE_FRAMES` (4) frames.
  - The view's heading turns every frame. Between reads, the shader sampled a line laid along the old heading, so the held ground drifted, then snapped back at the next read.
  - It started when the rest swing went on in Orb's copy. Orb's 15 December quiver was the older one, which F1 and F2 fixed.

## The change

**Through a swing, the line is read every frame.** That's one `if` before the read:
- with `swing_line` on and a swing turning, the read is due.

The switch is in Rendering's data, `data/render/sight-line.json` `swingLine` (false), so a trial row can set it.
- `RenderTileGround.sight_data()` reads it once.
- `main.gd` sets `RenderTileGround.swing_line` from it.
- Page words: `swingline` and `noswingline`, local only.

### Tried and not taken

| Variant | Swing frames: mean, 95 in 100, over 6 px (of 69) | First frame of the swing |
| :--- | :--- | :--- |
| HEAD (read every 4 frames) | 11.25 px, 37.2, 38 | 51 px |
| **Read every frame, 64 points about the camera (this park)** | **4.57, 8.1, 8** | 51 px |
| Read every frame at F2's spacing and count, about the camera | 7.33, 15.4, 21 | none |
| The same, its points a whole spacing from the swing's pivot | 8.38, 15.0, 31 | none |

- F2's spacing does take the first-frame snap away, as the EP expected. But inside the swing its finer points flicker about twice as much. So this park keeps the old 64 points and reads them every frame.
- Not fixed here, the next item (see the report): the snap on the swing's first frame (51 px), and the one after its last frame (55 px), where the line changes between F2's points and the swing's. Points crossing the fighters' plane as the view turns also jump. Both are the foreground rule's own edge.

## The check: crater_still row 6, and row 2's frame

- **Row 6, the swing.**
  - It runs a rest swing forced on (`DirSwing.setRestForce(1)`, so it runs on main's data), digs a crater every 150 ticks outside the swing, and measures the still crater's front over the swing's frames.
  - The limits: on average at most 6 px a frame, and at most 12 at 95 in 100.
  - A point is counted only while it is in front of the plane in both frames. Crossing the plane is the rule's own edge.
  - `--negative-swing` runs it with swing-line off and must fail exactly that row.
- **Row 2, still:** no longer counts the swing's frames, nor the two after one. Row 6 owns them, and row 2 is about a camera that only moves.
- `--negative-control` (F1 and F2 off) still fails exactly 3 rows, since row 6 runs with swing-line on there.

| crater_still | still (row 2) p99 | swing (row 6) | Verdict |
| :--- | :--- | :--- | :--- |
| Main's data | 2.90 | 154 frames: mean 3.22, 95 in 100 8.37 | 0 failed |
| Main's data, `--negative-swing` | 2.90 | mean 6.81, 95 in 100 19.66 | 1 failed, as it must |
| Main's data, `--negative-control` | (fails, as before) | mean 3.22 | 3 failed, as before |
| Orb's state with the trial row | 3.31 | 88 frames: mean 4.06, 95 in 100 6.99 | 0 failed |
| Orb's state before (HEAD) | 25.66 | n/a | 1 failed |

## Files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `swing-line.patch` | Rendering | `render/core/tile_ground.gd` (the switch, `sight_data`, the read), `render/core/main.gd` (the switch from data, page words), `render/tools/crater_still_check.gd` (row 6, row 2's frames, `--negative-swing`), `data/render/sight-line.json` (new) |
| `grant-tools.patch` | Tools | `tools/trial-switches.json` (the `swing_line` row, after `height_tilt`), `tools/schemas/render-sight-line.schema.json` (new), its `map.json` entry, and 3 invalid cases in `tools/fixtures/cases.json` |
| `grant-netcode.patch` | Netcode | `net/tools/trial.gd`: `swing_line` is NOT_SIM, since it is read by `render/core/tile_ground.gd` alone |
| `grant-ci.patch` | the workflow's owner | `.github/workflows/ci.yml`: crater_still's swing negative control beside its other two, in godot-sim-b (12 to 17 min of a 30 budget; this adds about 3) |

All four apply on b7cbbb7a2, checked on a clean copy of HEAD's files.

- They touch some of the same files as G0 (`docs/rendering/pending/ground-marks`): `main.gd`'s page-word lists, `tile_ground.gd`'s switches, and the same place in `ci.yml`.
- Whichever lands second may need a re-cut. I'll re-cut on request.

## Checks

Run in scratch, one Godot job at a time, below normal priority.

- **crater_still**, as in the table above. Since the EP asked, row 6 also asks three of the in-wave tips' small swings after the rest swing (`DirSwing.tipAsk`, 8 degrees each, eased as the tips ask them; the tips start their turn through `SimSwing.ask`, so `S.swing.active` covers them):
  - main's data: 191 frames (37 of them the tips'), mean 2.60 px, 95 in 100 7.59, 0 failed;
  - `--negative-swing`: mean 5.49, 95 in 100 18.14, 1 failed, as it must;
  - Orb's state with this trial row and the tips' trial row (docs/director/pending/tips-ready/trial-row) on: 126 frames (38 the tips'), mean 4.64, 95 in 100 8.04, 0 failed. Still (row 2) p99 3.31.
  - In crater_still's own seed no tip fires by itself (one swing, the rest's), so the tips are asked here as the director asks them.
- **The tile ground's gates in Orb's state with the trial row on:** tile, fore_line, drawn `--tiles`, ground, ground_link, drawn_place, shadow_share, depth, pane and flash all pass, with 0 SCRIPT ERROR.
- **CI's data job** (41 node steps) passes on the tree:
  - check-scripts-table, ci-budgets and check-workflows pass with the grants;
  - lint-horde-default, lint-city-ai and the narration lint are at their baselines (the git-listing steps ran with a throwaway scratch repo);
  - validate and its self-test pass with the new schema and cases.
- **The tips' trial row** (`grant-tools-pile-on-tips.patch`) applies on top of `grant-tools.patch`. Its `grant-netcode-pile-on-tips.patch` doesn't: both change `net/tools/trial.gd`'s comment block by NOT_SIM. Whichever lands second needs a re-cut, and I'll re-cut mine on request.

## Cost

- **Void so far.** A headless read through a rest swing on Orb's PC timed one sight-line read at 264 µs median, but the machine was at 86 to 99% load and the store held no marks. That's an upper bound for a cheap case, not a measurement.
- **Owed in the next quiet window:**
  - the read with a store of craters along the line (the scratch probe digs one every 50 ticks);
  - the web build's frame time through a swing, swing-line on and off.
- **A read happens only while a swing turns:** about 2 to 4 s at each wave's end, and a quarter second for a tip.
