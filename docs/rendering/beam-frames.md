# Beam frames: less work in one frame, the same picture

Rendering, 2026-12-27. For the Executive Producer, Performance and whoever works on `sky_drive.gd`, `ground_scars.gd` or `tile_ground.gd` next.

Performance's reading of the copy baa32c3ff: after most later beam shots there is a frame over 33 ms, on average 36 ticks after the shot. This page says what that frame is made of on Rendering's side and what was changed.

## What the readings show

From Performance's saved frames (two runs of that copy, 16 later shots each) and their run with timers on a commit of 25 December. The timers add time of their own, so the figures below are differences between frames, not costs to add up.

- **There is no single job 36 ticks after a shot.** The longest frame falls anywhere from 3 to 59 ticks after it, nearly always while two views are drawn. 36 is an average.
- **A jolt every 30 ticks, all through the match.** About 10 ms outside every timer, on 1,094 of one run's 32,400 frames, and there on about half of all its frames over 33 ms. It was the sky: every half second it read the damage of every building on the planet, for the towns' glow. A stopwatch round that reading gives 10.5 ms on the big Planet 4 (6,676 buildings), and 0.4 ms in a frame now that it is spread out.
- **A crater or a beam mark sets off work in its own frame,** for each of the two views: about 5 ms more drawing work than in a frame without one (17.0 ms against 12.2).

## What changed

The towns' reading is a patch of its own (`town-glow-spread`): a share of the buildings a frame, over the same half second. The rest is `beam-frames.patch`, with no switch:

| What | Before | Now | The picture |
| :--- | :--- | :--- | :--- |
| Beam scars, slide cracks, glowing craters (`ground_scars.gd`) | Every record read again at each new mark, for each view | Only the new records, once for both views; all of them again after a rollback | The same, bit for bit |
| Sight line's lowest-ground rows (`tile_ground.gd`) | Every point of every window: about 8,600 reads a line | Each row from the one before: about 1,300 | The same, bit for bit |
| Settings the tiles copy from the strip's shaders, every 30 frames | The shader asked for its list, and a 35-name list built for each setting | The list kept | The same |

## The startled crowd (`startle-find.patch`)

A blast in a town startles everybody near it, all in the frame of the blast. Nine tenths of that time went on finding the buildings near each blow, and most of those have nobody at home. The pass now goes through the buildings with people at home once (275 of 3,055 in the medium town of the check) and asks which blows reach each.

For 120 blasts of up to 18 blows, in the editor's build on a busy PC, so for reading only:

| | At the median | At the most |
| :--- | :--- | :--- |
| Finding the buildings, before | 0.86 ms | 9.07 ms |
| The whole pass, now | 0.35 ms | 0.96 ms |

The same people jump in the same frame until the same time, so it has no switch. Spreading them over three frames was tried first and dropped: the finding came before the first share, so the blast's own frame took as long as before (8.5 ms against 8.3).

## Left as it is

- The buildings and people looked at again after a blast: already spread over frames (`BLAST_WAIT`, `VIEW_MOVED_N`).
- The strip's ground rows (about 0.35 ms more in a mark's frame): no part of it stands out without a timer of its own.
- The nearest cracks and bowls sorted again: small, and the order decides what is drawn.
- Both views copy their settings in the same frame. Putting the second view 15 frames later would let the two halves of a split picture differ for a moment.

## Not Rendering's, in the same frames

Game logic up to 15 ms (usually 2) and effects up to 15 ms (usually 3). Worked out on the saved frames, Rendering's part alone doesn't meet the bar.

## Checks

- `render/tools/beam_frames_check.gd`: three rows; `--as-was` must fail one.
- `render/tools/sky_check.gd`: three rows for the towns; `--towns-at-once` must fail one.
- `render/tools/startle_check.gd`: three rows; `--one-lost` must fail two.

They print times for reading only.
