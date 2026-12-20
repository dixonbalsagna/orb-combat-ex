# calm-streaks: the juggle clip's reduced reading, 2.5 to 2 (2026-12-20)

`apply.patch` (sha1 83bde44a, 5 files, +33 -5, clean on 8a81376e2, no grant): under reduced motion the speed streak (VfxSpeed, one on a launch and a landed heavy) draws `speed.calm_lines` (3) lines spread across the set, with no dark rim, in place of the first 4 of 7. Reduce flashing alone and the normal mode draw it exactly as before. Data `data/vfx/react.json` `speed.calm_lines`, its schema, one `effects_check` row.

## What drives the reading (Tools' `pileon-juggle-night-2p`, reduced mode, 1024x768, HEAD 446ddeff6 with the two juggle-flash-clip patches)

The worst second is ticks 337 to 398. Five changes count at the area threshold 15% lower; four at the standard one. Controls over the same ticks:

| Run | General | Worst of the readings |
|---|---|---|
| as it is | 2 | **2.5** (the fifth change, tick 373, reads 0.87 of the threshold: 2% over the 0.85 line) |
| camera held from tick 300 | 1.5 | 1.5 |
| HUD hidden | 2 | 2.5 |
| every effect off | 2 | 2 |
| one layer off at a time (earth, building bursts, press looks, rubble and cracks) | 2 | 2.5 |
| **speed streaks off** | 2 | **2** |

- The four big changes are the picture moving: the camera slides about 80 px over ticks 331 to 344, so every edge of the pale hillside against the night sky changes at once (the controls card going at tick 338 is part of one). That is Camera's, not an effect: nothing of VFX lights anything.
- The marginal fifth change is VFX's: the speed streaks. It is the only layer that matters.

No slam, crater flash or break crunch drives it: the VFX layer draws nothing for the juggle.

## The fix and its reading

Three lines spread across the set, no rim:

| Clip (reduced) | Before | After |
|---|---|---|
| 1024x768 | general 2, worst 2.5 | general 2, **worst 2** (the fifth change is gone) |
| 960x540 | | general 1, worst 2 |

Two lines read the same. The rest of the second is Camera's pan: with the camera held the clip reads 1.5, so **VFX alone cannot take it under 2**; that needs Camera's pan eased.

## Two things to know

1. **The clip's "reduced" mode is not a default player's.** `flash_capture.gd` sets `force_reduced`, so the hub is in reduced motion as well as Reduce flashing. A player with the default (Reduce flashing on, Reduced motion off) draws all 7 lines with a dark rim. I read that mode on the same clip with a scratch word (`nomotion`): 2, as in the clip, and the same with and without this fix, so the fix does not touch their picture and I left it alone. Extending it (`calm = hub.reduced_motion or hub.reduced_flashing`) is one line if you want the default look calmer too; it would change what the default player sees (7 lines and rim, to 3), so it wants the look gate and Orb.
2. The normal mode (Reduce flashing off) is untouched: the code path is the old one.

## Checks

`effects_check` passes (new row: a streak is 14 pieces as it was, 14 the same under Reduce flashing alone, 3 under reduced motion). `hash_check` passes (default seeds). `validate.js` 365 files, 0 errors. `git apply --check` passes.

## Look gate

`docs/vfx/img/calm-streaks/before-after.png` (git-ignored; it shows fighters): five ticks of the clip, before and after, same direction and length of streak, 3 spread lines against 4 bunched ones. Ticks 366 and 373 are the changes that mattered; 500, 502 and 1167 show the streaks plainly. No fade, dissolve or blur.

Record: `docs/vfx/runs/8a81376e2/calm-streaks.txt`.
