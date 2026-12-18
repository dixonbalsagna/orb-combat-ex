# Ground B, G0: the marks' table and the place chart (off)

Rendering, 18 December 2026. This is the plumbing park of [ground-b-plan.md](../../ground-b-plan.md) (801da15ed). Nothing on screen changes, switch on or off: G1 (cracks) and G2 (depth) will draw from it. The EP's answers of 18 December apply: the render reads the ground's kind at a mark's centre itself (no golden move), the table holds 64 marks (the browser's 16 to 32), and the stand-in's toy rules were approved for G1 with six simplifications.

## What it adds

- **The marks' table** (`render/core/ground_marks.gd`, `RenderGroundMarks`).
  - A float texture the tile ground's pixels read, a row per mark, four texels:
    - centre and radius;
    - depth, rim, energy and the made clock;
    - kind, the ground's palette id at the centre, cause, special;
    - a seed, the repeat count and the store index.
  - A crack (a slide on paving) carries its two ends and its half width.
  - It holds craters, merged marks and cracks, and leaves out a crater another supersedes. It keeps the nearest 64 to the camera's ground point (32 in the browser), with a mark under a body first, as the bowls do, and chooses again when a record arrives and every `TILE_BOWL_FRAMES`.
  - **The made clock** is the render's clock that the bowls open by, so G1's cracks will grow by it.
  - **The seed** is a hash of the record's own numbers, never its index. A record made again after a rollback is the same mark, and it keeps its made clock.
  - **Read only.** World's records are never written, so replays, rollback and two PCs agree.
- **The palette at a point** (`RenderTileField.palette_at`): the palette id the tiles draw at a planet direction. Inside a place's band that's its city or village; elsewhere it's the field's fine biome.
- **The place chart and hashes** (`render/shaders/ground_marks.gdshaderinc`).
  - `gm_place(d)` gives a planet direction's cube face and its place on that face in units, as an equal-angle chart. It reads no camera, frame or clock, so a pattern keyed to it can't crawl.
  - A cell is its size at a face's middle and up to about two fifths longer one way near a face's corners. That spread runs over tens of thousands of units, so nearby cells always match. Cells are cut at a face's edge.
  - `gm_hash` and `gm_u01` are whole-number hashes on Rendering's own mix (`own_hash.gdshaderinc`, RL-292). Research's survey suggested a published GPU hash, but our own is the rule since RL-289.
- **The switch.** `RenderLook.GROUND_MARKS` is off by default. Page words: `gmarks`, `nogmarks`, and the developer's look `gmarkview=1` (the chart's cells) or `=2` (the marks' reach). All three are local only, so none reaches Orb's builds.
- **The check** (`render/tools/ground_marks_check.gd`):
  1. off: there's no table and the shader reads none;
  2. every row holds its record's numbers (as 32-bit floats), kind, seed and made clock, with palette ids in range;
  3. with more marks than rows, the rows are the nearest;
  4. a superseded crater is left out;
  5. the store cut back as a rollback leaves it, and the same records made again, give the same rows;
  6. read only: the store's hash and count are unchanged by the table;
  7. the chart's twin: a 60-unit step within 45% (the equal-angle spread), no jump inside a face, the face's edge cuts, and the shader's chart reads no camera.

  `--negative-control` spoils a row and forgets the made clocks, and must fail exactly 2 rows.

## Files

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `ground-marks.patch` | Rendering | `render/core/ground_marks.gd` (new), `render/shaders/ground_marks.gdshaderinc` (new), `render/tools/ground_marks_check.gd` (new), their `.uid` files, `render/core/tile_ground.gd`, `render/core/tile_field.gd`, `render/core/look.gd`, `render/core/main.gd`, `render/shaders/terrain.gdshaderinc` |
| `grant-ci.patch` | the workflow's owner | `.github/workflows/ci.yml`: the check and its negative control after crater-still's, in the same job. Without it `check-scripts-table --check` fails: a new check must be named in CI |

Both are re-cut on d1b6d0da8, after swing-line landed (14f1264bc): G0's lines sit beside swing-line's in `main.gd`'s page words and `tile_ground.gd`'s switches, and its CI steps follow crater-still's swing negative control. They apply on d1b6d0da8 (checked on a clean copy of HEAD's files). On the re-cut tree: ground_marks_check 0 failed, its negative control exactly 2, crater_still and the tile check 0 failed (with `--gmarks`), no SCRIPT ERROR.

## Checks

Built on 269c5cab2 (a scratch copy). One Godot job at a time, below normal priority.

- **ground_marks_check:** main's data passes 8 of 8. The negative control fails exactly 2 rows, the table and the rollback, and its verdict line matches the CI grant's grep. Orb's state with `--gmarks` passes 8 of 8.
- **The render gates on main's data, switch off** (the default): all 23 pass, with 0 SCRIPT ERROR. They are after, cue (spaced), depth, flash, flash_reg, flight, ground, hud_words, lane, open, pane, patch, shape, sky, stage, fore_line, tile, drawn_place, ground_link, shadow_share, crater_still, drawn `--tiles` and ground_marks.
- **The tile ground's checks with `--gmarks` on main's data:** tile, drawn `--tiles`, crater_still, fore_line, ground and ground_link all pass.
- **All 23 in Orb's state with `--gmarks`:** 22 pass. crater_still fails its "still" row, 25.7 px at 99 in 100 (limit 6), and that failure isn't this park's:
  - HEAD in Orb's state without the park gives the same numbers to the decimal: 0.75 median, 25.66 at 99 in 100, 53.8 worst.
  - On main's data it passes.
  - Something on in Orb's copy moves the near ground during the run, a camera move or the course's swing. Rendering looks into it separately (the report's NEEDS).
- **CI's data job** (its 39 node steps, run in the tree): all pass. Three of them list files with git, so they were run with a throwaway scratch repo in the tree:
  - check-scripts-table passes only with the CI grant (0 unreviewed);
  - lint-horde-default and lint-city-ai are at their baselines;
  - Tools' new narration lint: the park has no `tts_speak` or `accessibility_`.

## What it costs

With the switch off: one more uniform branch per ground pixel (`gm_view > 0`, false), and nothing else.

With it on, the processor reads each new record once (a hash and the palette at its centre), and the table is chosen again with the bowls' cadence. The table is 64 × 4 texels.

The frame cost is measured with G1, when the shader first reads the table. A cost here would be noise.

## Not done here

- G1's cracks and G2's depth: their own parks.
- A CI line for the new check: see the note in the report.
