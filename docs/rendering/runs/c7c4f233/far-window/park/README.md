# far-window: F2 picks its window by distance, so the flight clip passes and F1 and F2 can go on

Rendering, 2026-12-16. File: `far-window.patch` (366bb6465728), Rendering's files only, LF only. It applies to HEAD c7c4f233a (crater-still is in, ecbc8cdfa) as a check only. It changes F2 (`PLANET_LINE`) only, so with the switch off nothing changes. **With it, F1 and F2 can be turned on:** set `STEADY_LENS` and `PLANET_LINE` true in `render/core/look.gd`.

## Why

With F1 and F2 on, `pileon-flight-1p` failed the flash check at 960×540 (3, area 3.5; HEAD 2.5, 2.5). Read apart, F1 alone passes (2.5, like HEAD) and F2 alone fails (3, 3.5).

**The cause: the anti-fold windows.**
- Near the lens, a held point reads the lowest of the line within 1, 2, 4 or 8 points either side: the nearer the lens, the wider (`tile_fore`).
- F2's points are up to twice as close together as today's 64 about the camera. So each window covered up to half the distance.
- The held ground near the lens therefore stood higher, and its edge against the ground behind fell a few pixels away from where it falls today. In the flight clip's fast camera move (ticks 1437 to 1443), the flash count saw that edge: `docs/rendering/img/crater-still/flight-1443-off-on-diff.png`, git-ignored.

## The change

- F2 picks its window row by distance, as today's line does. The shader shifts the row by `plane_k = log2(today's spacing / F2's spacing)`, set every frame, so the shift follows a zoom smoothly.
- There is a fifth window row (16 points either side) for the closest points.
- `crater_still_check`'s twin reads the same way.
- In `tile_ground.gd`, `tile_read.gdshaderinc` and `crater_still_check.gd`: 21 lines in, 11 out.

## Measured

**Flash: the nine clips, both modes, both sizes, 4 readings each.** HEAD a9b9c8b84 with far-window, F1 and F2 on, in Orb's state. The captures ran at 7 to 11 frames a second (valid under RL-131).

| Clip | F1 + F2 with far-window | Before far-window | HEAD (switches off) |
| :-- | :-- | :-- | :-- |
| pileon-flight-1p | **PASS 2.5** (area 3) | FAIL 3 (area 3.5), twice | PASS 2.5 (area 2.5) |
| pileon-town-noon-1p | PASS 2.5 | PASS 2 | |
| pileon-town-night-1p | OVER GATE 3 | OVER GATE 3 | **OVER GATE 3, the same** (Camera's curve-one; Camera's fix c7c4f233a came after this read) |
| collapse, normal / reduced | PASS 1.5 / 1 | PASS 1.5 / 1 | |
| mashcity, normal / reduced | PASS 1 / 1 | PASS 1 / 1 | |
| rushcity, normal / reduced | PASS 2 / 2 | PASS 2 / 2 | |

- Read apart before the fix: F1 alone PASS 2.5; F2 alone FAIL 3 (area 3.5).
- F2 alone with far-window: PASS 2 (area 3).
- The flight clip's area reading is at its limit (3). Read again at 960×540 on both builds: far-window PASS 2 (area 3), HEAD PASS 2.5 (area 2.5). The primary reading is no worse than HEAD's; the area reading stays 3, inside the rule (RL-119 and RL-120: over 3 fails).

**Gates.** Main's data, every check with `--steadylens --planetline`, on the files of this park:
- crater_still: 0 failed. The median frame moves 0.84 px and 99 in 100 move 2.9 px; the worst pan step is 0.97 units; the shake moves nothing.
- crater_still `--negative-control`: exactly 3 failed.
- fore_line, tile, ground, drawn_place, shadow_share, pane: all pass.
- Orb's state, crater_still: 0 failed (0.67 px, 2.9 px).
