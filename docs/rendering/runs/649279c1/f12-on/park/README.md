# f12-on: F1 and F2 switched on (Orb's crater fix goes live)

Rendering, 2026-12-17. File: `f12-on.patch` (a3861b547240), LF only, applied to HEAD 649279c16 as a check only. It does three things:
- `render/core/look.gd`: `STEADY_LENS` and `PLANET_LINE` become true, and their comment says so.
- `render/core/tile_ground.gd`: `drawn_at`'s twin of the shader (`fore_at`) is now exact (below).
- `render/tools/drawn_check.gd`: the check reads the same way.

With this, the ground in front of the fighters stops quivering with the camera (Orb's playtest of 355e8646, item 3). Its sight line starts from the lens without the shake (F1), and the sight line's points are fixed to the planet (F2, with far-window's distance windows, 1e56ee855). The words `nosteadylens` and `noplanetline` put the old rule back for a comparison.

## The twin (the EP's gate of the first f12-on, 2026-12-17)

**The failure.** With F1 and F2 on, `drawn_check -- --tiles` failed its twin row: worst 389.7 units against 0.05. My switch-word gates hadn't included drawn_check.

**The cause.** Neither side read the shader the way it now reads:
- `drawn_at`'s `fore_at` read only the raw profile row, with no anti-fold window rows, no fore_relief blend, and no 0.95 cap on depth. It did use F2's planet-fixed points.
- drawn_check's own transcription still read 64 points about the camera, on the first row of a texture that with F2 is 128 points by 6 rows.

**The fix: both are exact transcriptions of `tile_fore` now, in either mode.**
- `fore_at` evaluates `RenderTileGround.fore_eval` on the material's own uniforms and `_prof_rows`. That covers F2's `plane_o`, `plane_d` and `plane_k`, the fifth row, and the blended rows.
- drawn_check keeps its own transcription, not a call into RenderTileGround, so the twin stays independent. It reads the material's uniforms and the texture's image.
- The twin row now says which line it read.
- Only drawn_check calls `drawn_at` (Camera's and pane_check's `_drawn_at` are their own functions), so nothing else moves.
- VFX's crack drape reads `GroundField.ground_at`, the unheld ground, not `drawn_at`; this doesn't touch it.

**Proof.** HEAD 2defed397 with this patch, one headless process, below normal:

| drawn_check -- --tiles | twin, worst | the line it read | result |
| :-- | :-- | :-- | :-- |
| F1 + F2 on (the patch's default) | 0.0000 units | 128 points fixed to the planet, 64 apart (F2) | passed |
| `--nosteadylens --noplanetline` | 0.0000 units | 64 points about the camera | passed |
| on, `--negative-control` | 190.0 units | | FAILED, the twin row only, as it should |
| off, `--negative-control` | 190.0 units | | FAILED, the twin row only, as it should |

The EP's gate of the first f12-on already had the other 31 render gates passing, and crater_still with its negative control. Since then only `fore_at`, which drawn_check alone calls, and drawn_check itself have changed.

## The last read before it lands (the EP, 2026-12-16)

Camera's curve-one fade (c7c4f233a) changed `pileon-town-night-1p`, so I read it again with F1 and F2 on over today's HEAD:
- **Builds:** da9afa078, in Orb's state, the same tree exported twice, once as HEAD and once with this patch. crack-planet (2defed397) landed after the read; its switch is off, so it draws nothing different.
- **Load:** a quiet minute, 30 to 38%. The captures ran at 8 to 11 frames a second.

| pileon-town-night-1p | F1 + F2 on | HEAD |
| :-- | :-- | :-- |
| Reduced flashing on (the set's clip; `run-pixels.mjs`, both sizes, 4 readings) | **PASS 2** (960×540: 1.5 and 1.5; 1024×768: 2 and 2) | PASS 2 |
| Reduced flashing off (by hand: the same scene, seed and page words, `capture-web.mjs` without `--reduced`, `analyse-frames.js` at 960×540) | **PASS 1.5** (half scale 1.5) | PASS 2 (half scale 1.5) |

- The set reads Pile-On clips with Reduce flashing on only, "the mode every player gets" (`tools/flash/clips.mjs`), so the off half was read by hand.
- The clip was OVER GATE at 3 before curve-one's fade. Now it passes either way, and no higher with F1 and F2 than without.

## Earlier reads with F1 and F2 on

All in `docs/rendering/pending/far-window/README.md`:
- 8 of 9 flash clips passed in both modes; the ninth was this clip, OVER GATE as on HEAD before curve-one's fade.
- The flight clip passes (2 to 2.5; HEAD 2.5).
- Every render gate passes on main's data with both on: the 15, plus fore_line, tile, ground, drawn_place, shadow_share, pane and crater_still.
- CI's `crater_still_check` sets its own switches either way.
