# boot-by-path: the boot's line comes up about 10 s sooner (headless)

Rendering, 2026-12-07, after window 9 (main fdc0ed4dc). The EP's brief, from Performance's finding (`docs/perf/boot-split.md`): loading `render/core/boot_entry.gd` pulled in the render and VFX code through `boot.gd` → `warmup.gd` → `VfxLookProfile` and `RenderTileGround`, before the boot's line could draw.

`boot-by-path.patch` (47 lines, sha1 4f655763) applies on fdc0ed4dc and on HEAD f27e3e6eb, alone or with `tile-fill`. It touches:
- `render/core/warmup.gd`;
- `render/core/boot_entry.gd`.

## What it does

1. **`warmup.gd` reads the two switches by path** (`TILE_GROUND`, `LOOK_PROFILE`): `load(TILE_GROUND).get("on")` for `RenderTileGround.on`, `load(LOOK_PROFILE).call("on")` for `VfxLookProfile.on()`. The same pattern as other by-path reads in the project (`load("res://sim/director/ai.gd").get("level")`).
   - Named as classes, they made loading `warmup.gd`, and so the boot's entry, compile both scripts' whole graphs.
   - By the time the warm-up runs, they're loaded (step 2, or main's own load), so `load()` only finds them.
2. **Both scripts are steps of their own** in `boot_entry.gd`'s `STEPS`, each loaded in its own drawn frame, as Performance proposed:
   - `render/vfx/look/look_profile.gd` just before VFX's hub;
   - `render/core/tile_ground.gd` just before the planet.

## Checks

On scratch trees of fdc0ed4dc (base) and fdc0ed4dc with this patch, headless, one Godot at a time, at below-normal priority, a fresh data folder for each run. The record is `docs/rendering/runs/fdc0ed4d/tile-fill-boot/readings.txt`.

**The boot's entry, loaded in a fresh process** (a probe that names no class itself, so nothing is loaded before its clock starts; three runs each, alternating):

| | Run 1 | Run 2 | Run 3 |
| :--- | ---: | ---: | ---: |
| Base: `boot_entry.gd` | 12,766 ms | 12,700 ms | 11,702 ms |
| This patch: `boot_entry.gd` | 2,811 ms | 2,734 ms | 2,645 ms |
| Base: the entry, every step, then `main.tscn` | 13,927 ms | 13,755 ms | 12,720 ms |
| This patch: the same | 14,588 ms | 13,910 ms | 13,846 ms |

- The boot's line can come up about 9.9 s sooner headless (12.4 s against 2.7 s, the means). The total stays the same within the runs' spread: main pays the same compile, a step a frame, behind the line.
- With this patch the longest step is the sim's director (`exchange.gd`, 3.1 to 3.4 s), a step already. The two new steps take 2.0 s (`look_profile.gd`) and 1.1 s (`tile_ground.gd`). With the base, every step costs nothing, because the entry had loaded it all.
- The 2.7 s left in the entry is `look.gd` → `SimConst` → `sim/core/constants.gd` (Simulation's, as Performance found).
- These are headless numbers. The windowed and web timings are Performance's, in Orb's one-click run.

**The warm-up covers the same shaders.** `RenderWarmup.start`'s `drawn` list, read headless with each switch state (tile ground off and on, VFX's look off and on): 25, 27, 26 and 28 shaders, the same lists on base and patch, name for name. The boot's own compile list (`RenderBoot.compile`) reads `RenderWarmup.SHADERS` and the panes' materials, which this patch doesn't touch.

**The pictures don't change.** Tools' mash scene, match seed 12345, 240 ticks at 960x540, web exports of base and patch:
- Reduce flashing: 0 of 240 frames differ.
- Normal: 2 of 240 frames differ by 3 pixels in all. A second capture of the base build differs from the first in the same 3 pixels and is identical to the patch's, so that's the capture, not the patch.
- No stills: the halves are the same. The capture hook skips the staged boot (`boot_entry.gd` `DIRECT`), so it shows the match, which is what could change. The boot line itself isn't drawn differently, only sooner.

**The render gates:** the EP's set (`docs/ep/gate/render-gates.sh`'s list) on fdc0ed4dc + `boot-by-path` + `tile-fill`, two lanes: every gate exits 0 (the set's 25 Godot runs and `validate.js`), `horde_draw_check` included (it reads `RenderWarmup.SHADERS`). determinism's finals: 1a203befc6297267 (seed 12345) and 28cd6c063403176c (seed 4).

## Not done

- No windowed or web timing (Performance measures it in Orb's one-click run).
- Tools' first-draw probe wasn't re-run. The warm-up's own list is the same in all four switch states, which is what that probe's list depends on.
