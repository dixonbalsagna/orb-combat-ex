# lit-beams: two beams that meet stay lit

Rendering, 2026-12-22. Part 4 of Combat's B2 look proposal, cut on its own.

**Apply:** `apply.patch` on main (cut to HEAD on 03c08c13e; sha256 6573c6f1b028), before or after walls-cut-open. Two files, both Rendering's: render/core/beam_view.gd, render/tools/after_check.gd. No grants, no data, no switch.

## The fault

When two beams meet, the struggle draws its own pair of beams, and that pair always came up from dark over `RenderLook.CLASH_RISE_S`. So two beams already at full strength went out for a few ticks at the moment they met.

## The change

A side of the struggle starts at the strength its beam had in this view's last picture, and rises from there. Only a beam still leaving the hands counts; one that has already gone from them comes up from dark, as today.

## Look (ADR 0010)

`meeting.png`: 10 body heights apart (the upper pair of rows) and 40 (the lower), today above, the fix below. Today both beams go out as they meet and take about six ticks to come back; with the fix they stay lit.

`still-two-beams-10.png`, `still-two-beams-40.png`: the same moment at the capture's own size, today on the left. A single beam is drawn as before.

Flashes a second (the hidden window's own frames, 960x540, every proof HOLDS; the limits are 2.5 for the main count and 3 for the 15% area); main, area, two-second; red 0 everywhere. "Today" is main 03c08c13e in Orb's state; "the fix" is the same with this park and walls-cut-open on it.

| apart | mode | today | the fix |
| :-- | :-- | :-- | :-- |
| 10 body heights | normal | 0.5, 1, 0 | 0.5, 0.5, 0 |
| 10 body heights | reduced | 0.5, 0.5, 0 | 0.5, 0.5, 0 |
| 20 body heights | normal | 1, 1, 0.5 | 1, 1, 0.5 |
| 20 body heights | reduced | 1, 1, 0.5 | 1, 1, 0.5 |
| 40 body heights | normal | 1, 1.5, 0.5 | 1, 1, 0.5 |
| 40 body heights | reduced | 1, 1.5, 0.5 | 1, 2, 0.5 |

One reading is higher with the fix: the area at 40 body heights with reduced flashing, 2 against 1.5. That comes from the half-size reading only; at full size both sides read 1. What makes the extra count isn't traced.

**The one reading that rose, 40 body heights apart (reduced, 1.5 to 2), is the counting and not the picture.** At frames 92 to 94 the same area darkens on both sides, 24.0% of a window today and 23.7% with the fix, as the camera moves. A frame counts as brightening or darkening by which has more pixels: today brightening leads by 22 pixels at frame 94, with the fix darkening leads by 239. It shows only in the half-size reading.

## Gates

The new rows in after_check ("two beams that meet") must fail on today's beam_view.gd and pass with the fix, and do: today the two beams still leaving the hands drop to 0.00 of their strength at one tick a frame and 0.13 at three. A beam already gone from the hands comes up from dark in both.

- **`after_check`, in Orb's state:** passes with both parks on; with today's beam_view.gd it fails exactly the two new rows.
- **CI, on the side branch proof/copy2:** Rendering's twenty checks from `../ci-rows/` pass in Orb's full state, and eight of them on main's data too (run 51070115497, commit 8d3afa937, with other sessions' patches on the branch). The run main was taken from is 51097159873, commit 0783d710b: 28 of 28 of Rendering's checks passed, in 9.1, 15.7 and 15.0 minutes, and the whole run is green.
- **CI's data job, run here** on main + both parks: 46 steps, 0 failed.
- **The patch itself:** it applies to a fresh clone of 03c08c13e, and the clone's render code is the same as in the tree the readings came from.
