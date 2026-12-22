# What a row of falling buildings costs the frame

Performance and Platform, 2026-12-03, for the EP, in the quiet window. Asked because tier 4 now brings down about 51.5 buildings a minute (about 19.6 before). Web build of dc7f4253, built-in graphics, 1280x720, High, Reduce flashing on.

## Answer

**The rate is not the problem; a row going down at once is.** When one blast fells 14 to 18 buildings, one frame takes **56 to 65 ms** (a hitch of three or four frames at 60). Frames elsewhere in the run average 19 ms and are at worst 46.

| Frames | Count | Average | Middle | 95th | Worst |
| :-- | --: | --: | --: | --: | --: |
| No falls near | 763 | 19.0 ms | 18.6 to 19.0 | 33 | 46 |
| With falls (from 1 tick before to 3 after) | 22 | 27.2 ms | 22.5 to 23.0 | 56 | 65 |
| The second after (4 to 60 ticks) | 114 | 26.6 ms | 23.8 to 24.9 | 34 to 35 | 64 to 67 |

| Burst | Buildings down | Damage stage changes | Worst frame, three runs | In that frame: world view / effects |
| :-- | --: | --: | :-- | :-- |
| tick 91 | 14 | 37 | 56.5 / 56.2 / 56.0 ms | 32 / 13 ms (elsewhere 13 / 2 on average) |
| tick 541 | 18 | 36 | 65.5 / 65.3 / 65.1 ms | 27 / 15 ms |

- **The processor is what is busy:** the picture's own scripts (world view and effects) take 40 to 45 ms of the worst frame. The blasts' own work in the game logic adds 9.5 to 11.3 ms. In this scene it runs beside the tick, so the tick column in the table file does not show it; in a match it is inside the tick.
- **It may be heard.** The web build's sound starves when the main thread stalls for more than about 40 ms (`impact-stutter.md`). These frames are past that. Not tested here.
- **At 51.5 a minute** (one every 70 frames or so), buildings falling one at a time should not show. Nothing here times a single fall.

## Limits

- **A staged scene, not a match:** the flash capture's `collapse` scene with a scratch hook that aims each blast into the thickest stand of buildings near the pair, at tier 3.
- **"The second after" is not all the falls' doing.** The other frames come from other moments, with the camera elsewhere. A run of the same scene with no blasts would separate the two; not run.
- The effects mod for collapses is off, as it ships. One PC, one renderer, 720p. The Windows program and the Deck are not read.
- The share between the world view's parts is not split. That needs the stage timers on this scene (Rendering's and VFX's code).
- **Found on the way:** on the re-laid city the flash capture's own `collapse` scene brings buildings down only on its first blast (`render/tools/flash_capture.gd`, `_stage_collapse`). The same scene is used by a flash check.

## How it was read

- Three runs of 900 ticks at seed 12345, `tools/frame-bench.mjs --scene collapse --warm-tick 45 --save-rows`, vfx quality 2 (High). The sim is the same in every run.
- All three valid: load 19% at most, no Godot process, no other capture browser.
- Records: `runs/dc7f4253/collapse-burst/` (`table.txt` by `tools/burst-table.mjs`). Site: `tools/make-audit-sites.mjs --only burst` (hook `tools/scratch-hooks/hook-burststage.mjs`).
