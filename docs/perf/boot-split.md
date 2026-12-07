# Where the launch time goes (notes only)

Performance and Platform, 2026-12-07, for the EP. A scratch copy of 231957c03, run headless from the project with time stamps, at below-normal priority while the window 9 gate ran. **All milliseconds are indicative. Read the shares, not the totals.** Nothing in the game was changed.

## The finding

**About half of the launch is spent before the first frame can be drawn, compiling scripts the boot screen does not need.**

`render/core/boot_entry.gd` is meant to be small, so the "Preparing" line is up at once and the heavy scripts load one a frame after it. Today loading it pulls in most of the render and VFX code first:

`boot_entry.gd` → `boot.gd` → `warmup.gd` → `VfxLookProfile` and `RenderTileGround`.

| Loaded alone, in this order | ms (indicative) |
| :--- | ---: |
| `render/core/look.gd` (through `SimConst`) | 2,000 |
| `render/vfx/look/look_profile.gd` | 5,100 |
| `render/core/tile_ground.gd` | 4,100 |
| `render/core/warmup.gd`, then `boot.gd` | 20 |

- `RenderTileGround` appeared in `warmup.gd` on 2026-11-06 (3c9005ac4) and `VfxLookProfile` on 2026-11-30 (23aa0098d). The staged boot dates from 2026-10-27.
- In a window this should read as a blank or frozen window before the boot line appears. **I have not seen it: no windows here.**

## Proof of the fix, on the scratch copy

Two lines of `warmup.gd` changed to load those two scripts by path when the warm-up runs (`load("res://render/core/tile_ground.gd").on` and `load("res://render/vfx/look/look_profile.gd").on()`):

| Loading `boot_entry.gd` | ms (indicative) |
| :--- | ---: |
| As on main | 10,860 |
| With the two lines changed | 2,000 |

- The boot line can appear about 9 s sooner here (indicative; it should be less on a quiet exported build). The **total** launch does not shrink by this: main pays the same compile later.
- To keep that later part off one long frame, add both scripts to `STEPS` in `boot_entry.gd`, so each loads in its own drawn frame.
- The remaining 2 s is `look.gd` → `SimConst` → `sim/core/constants.gd`, which refers to `SimField` and `SimMathx`.
- Not checked: the picture, the warm-up's behaviour after the change, or any render gate.

## The whole launch, headless

One later start, 22.5 s to the point my bench calls "menu" (match loaded), stamps from engine start. The quiet exported reading of the same point was 10.9 s later start, 14.8 s first start.

| Part | ms (indicative) | Share | Note |
| :--- | ---: | ---: | :--- |
| Engine start, before any game script | 1,300 | 6% | not ours |
| The boot entry's script graph | 9,700 | 43% | the finding above |
| `main.gd`'s own scripts | 960 | 4% | |
| `main._ready` and the first frame | 4,600 | 20% | about 2,700 of it is every sound rendered in one block, **headless only** |
| Planet ring generation (loading phase "ring") | 1,700 | 7% | |
| Last match piece: the view and tile ground built | 3,700 | 16% | in one frame headless; in steps on a screen |
| Other frames | 500 | 2% | |

## What this changes about the quiet-window figure

The 10.9 and 14.8 s are **not** what a player waits for. Headless takes a different path: no staged boot, the sound warm-up blocks instead of spreading over frames, and the bench opens the menu itself once the match is loaded. The windowed number needs Orb's one-click run.

## Owners (proposed)

- **Rendering:** the two references in `warmup.gd`, and the `STEPS` list. Small change, large effect.
- **VFX:** why `look_profile.gd` alone pulls about 5 s of scripts.
- **Simulation:** whether `constants.gd` needs `SimField` at load.
- **Tools, optional:** a check that fails if loading `boot_entry.gd` pulls in more than a short list of scripts, so this does not come back.
