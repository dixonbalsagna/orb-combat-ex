# Ground B, G2a: a fixed-size pattern and slope steps on healthy ground (off)

Rendering, 18 December 2026. This is step 2's first park in [ground-b-plan.md](../../ground-b-plan.md). It covers Art's cues 1 and 2 ([docs/art/ground-depth.md](../../../art/ground-depth.md)), built to Art's rulings on the first G2a stills (the same page, "Rulings on Rendering's first G2a stills").

Orb's 15 December words: "the flat, grey texture of the ground ... it just looks flat and depthless even in motion."

**It needs G0** (`docs/rendering/pending/ground-marks`), whose place chart and hashes it draws with. Its switch, `RenderLook.GROUND_DEPTH`, is off: the page word `gdepth` turns it on, and `nogdepth` turns it off.

## What you'd see

- **Every kind of land has a pattern of one fixed real size, keyed to the planet.**
  - The cells shrink and squash with distance, and their edges converge, which tells the eye the ground's angle. On the hill behind the village, the hill reads as a slope for the first time.
  - A cell takes one of its biome's patch tones by its own hash, at about 6 to 8 L* from the ground, and about 4 on a lit or shaded slope step.
  - Two cells that share an edge never differ by more than 8 L*.
  - The desert's cells are long ripples in turn by row.
- **The seams:** the cells' edges as a line about one pixel wide. Its edge is drawn by coverage only (Art, crack-tones.md section 2), and only where a cell is 7 px or wider.
- **The slope in three flat steps** against one planet-fixed light (-0.51, 0.81, +0.30). Above 0.93 of facing it takes the lit tone, below 0.68 the shade, otherwise the mid; flat ground scores 0.81.

All of it is flat colour and hard edges, fixed to the planet: the camera decides only how much shows, through the octave.

## How

**Data:** `data/render/ground-depth.json` (Rendering's, the EP's grant of 18 December).
- Per biome: cell size, row stretch, base and patches. It covers Art's six, and the rest map to them (`byPalette`).
- The octave rule, jitter, seams, patch mixes, the neighbour cap and the light.

**`RenderGroundDepth`** (`render/core/ground_depth.gd`) builds a 6 by 17 float table from it, a row per palette column:
- the cell;
- each patch's colour over its base, and its share;
- the base;
- each patch's L* over the base.

It also gives the shader its uniforms.

**`ground_depth.gdshaderinc`:**
- **The octave.** The smallest k ≥ 0 whose cell is at least `cellMinPx` (34) wide on screen, by the place chart's own footprint (`octaveBy` "pixels", Art's ruling 1). Octaves are a cell's size times 2 to the k, with hard edges. "distance", Art's first rule, is kept as the other setting.
- **The cells.** Rows are level on the place chart. Each shared corner moves along its row by up to `jitter` (26%) of a cell, the same for both cells beside it.
- **The tone.** A cell's patch is chosen by its own whole-number hash against the shares, then mixed `patchMix` (0.55) toward the patch, or `patchMixSlope` (0.35) on a lit or shaded step.
- **The neighbour cap.** Of two cells that share an edge and would differ by more than `neighbourMaxL` (8) L*, the one with the higher hash keeps the base.
- **The brightness cap.** A patch is never drawn brighter than its own colour or the ground's lit tone there. Without it, a lit patch on a lit rock face clipped to white.
- **In `terrain.gdshaderinc`:**
  - the slope's tone is chosen by Art's thresholds when the switch is on;
  - the pattern goes on after the rock and strata, before the depth steps;
  - it isn't drawn on the far land (`v_s`).

**A developer's look,** page word `gdepthdbg` (local only): 1 draws each corner's jitter, 2 draws each jittered cell in its own grey. It proved the jitter is on (Art's ruling 4: it was; the cells kink at every row line, and keep level rows by Art's own rule).

## Files

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `ground-depth.patch` | Rendering | `render/core/ground_depth.gd` (new) and its `.uid`, `render/shaders/ground_depth.gdshaderinc` (new) and its `.uid`, `render/shaders/terrain.gdshaderinc`, `render/core/tile_ground.gd`, `render/core/look.gd`, `render/core/main.gd`, `data/render/ground-depth.json` (new) |
| `grant-tools.patch` | Tools | `tools/schemas/render-ground-depth.schema.json` (new), its `map.json` entry, and 3 invalid cases in `tools/fixtures/cases.json` |

Both apply on 798254b76 (main with G0), checked on a clean copy of HEAD's files.

## Checks

Run on main's data (798254b76, with G0) plus this park, one Godot job at a time, below normal priority.

- **All 23 of Rendering's gates with the switch off:** they pass with 0 SCRIPT ERROR. They are after, cue (spaced), depth, flash, flash_reg, flight, ground, hud_words, lane, open, pane, patch, shape, sky, stage, fore_line, tile, drawn_place, ground_link, shadow_share, crater_still, drawn `--tiles` and ground_marks.
- **The tile ground's checks with `--gdepth`:** they all pass. They are tile, crater_still, fore_line, ground, ground_link, ground_marks, drawn_place, shadow_share and drawn `--tiles`.
  - Headless runs don't compile the shader, so the pattern itself is proved by the web build's stills and the flash read.
- **CI's data job** (41 node steps) passes on the tree.
  - validate and its self-test pass with the new schema and cases.
  - check-scripts-table, lint-horde-default, lint-city-ai and the narration lint ran with a throwaway scratch repo, since they list files with git.
- **The look gate:** stills of gdepth off against on, at the hill behind the village (pileon1, seed 12345, tick 302) and the coastal town at night (planet 3, seed 1).
  - Art read them in two rounds (docs/art/ground-depth.md), and this park carries both rounds' rulings.
  - They show fighters, so they stay in Rendering's scratch.

## Flash

- **The stretch:** pileon1, seed 12345, ticks 1951 to 2250, across the course's rest swing. It's the hardest case for a fixed pattern, because the swing sweeps it across the screen.
- **The build:** Art's second round, in Orb's state.
- **The pairing:** each capture with `gdepth` against the same build without it, at 960x540 and 1024x768, in both modes. That's 8 captures, one at a time at quiet minutes (06:26 to 06:51), 2.6 to 3.8 frames a second, all valid (RL-131).
- **Read at scale 1 and 2:** every reading is 0 on and off (general, red, area, 2 s memory, dips), so all 8 pass.
- **Does the view turn in the stretch?** Yes. The capture's first and last frames differ by 24.7 grey levels on average, and frame-to-frame change peaks around frames 38 to 43.
- **Earlier builds:** Art's first-round build read at most 0.5 (area) over the same stretch, against 0 off. Its louder patches were what moved.

## Cost

frame-bench (Performance's), pileon1, seed 12345, at 1280x720, over the hill, ticks 300 to 700, in Orb's state. Both runs are valid by the load rule.

| | p50 | p95 | p99 |
| :--- | :--- | :--- | :--- |
| gdepth on | 1.9 ms | 2.2 | 2.6 |
| gdepth off | 2.2 ms | 7.2 | 14.9 |

- **Within the noise:** the off run's long tail is the machine, not the ground. The pattern is arithmetic per pixel: one cell lookup, five hashes for the neighbour rule and three texel reads. Its cost doesn't show on this PC.
- **Not measured:** the old laptop, or `--igpu`. That's Performance's, in a quiet window, if wanted before it goes on.

## Not done here

- G2b (Art's cues 3 to 5: the haze steps by ground distance, details with a contact foot, land detail) and G2c (`FORE_TONE_K` on healthy ground): their own parks.
- Art may still tune the jitter (data) and the patch mixes against the sheets.
