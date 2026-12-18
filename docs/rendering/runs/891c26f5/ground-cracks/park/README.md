# Ground B, G1: cracks in the ground's own pixels (off)

Rendering, 18 December 2026. This is step 1 of [ground-b-plan.md](../../ground-b-plan.md): cracks fixed to the planet, patterned by the kind of ground, bigger with a harder blow, and growing out from the centre as each tip advances, never fading in.

- **The rules** are the stand-in's ground toy's (`prototype/ground-toy`), as the EP approved them with six simplifications.
- **The tones** follow Art's rulings (`docs/art/crack-tones.md`).
- **The seed and floor** are what VFX asked to keep (`docs/vfx/crack-rules-handover.md`).

**It stacks on G0** (landed) **and on G2a** (`docs/rendering/pending/ground-depth`): the joints that open are the healthy ground's own cells. Its switch, `RenderLook.GROUND_CRACKS`, is off: the page word `gcracks` turns it on (it turns G0's table on with it), and `nogcracks` turns it off.

## What you'd see

- **Rock, crust and ice:** spokes from the bowl outward. Their number grows with the root of the blow's energy; each is jagged in straight runs, and some fork (more often for a harder blow). On rock, ring pieces run between spokes from the strong blow up; ice gets its pressure rings.
- **Paving, frost and forest floor:** the healthy ground's own joints open where the blow's damage reaches (all of them near it, fewer out to its reach). On paving, slabs tip into five flat tones by their tilt against the light.
- **Soil (turned earth):** a ragged patch of turned earth that joins a neighbour's into one shape, and thrown earth in wedges. From the strong blow up, the dry-earth joints open too.
- **Sand (smoothed ripples):** a smoothed patch and pale thrown sand, never a crack.
- **Growth:** every line runs out from the centre at its own pace, by the clock the bowls open by, and widens behind its tip. A light blow (energy under 0.5, VFX's floor) cracks nothing.
- **The line:**
  - at least 2 px wide it's drawn in the throat tone, the material's shade mixed 55% toward the ink, never below L* 14;
  - thinner, it's a 1 px line in the seam tone;
  - its edge is drawn by coverage over one pixel;
  - a lit lip sits on the wall that faces the planet-fixed light, and there's no lip along the light or in the fighters' band.

## How

- **`data/render/ground-cracks.json`** (Rendering's, the EP's grant) holds the toy's numbers, Art's tone formula and switches (`lipBySun`, `aaCoverage`), VFX's `eMin`, and `byPalette`, the style each ground cracks in.
- **`RenderGroundCracks`** (`render/core/ground_cracks.gd`) packs a 12 by 9 float table, a row of styles per palette column and a row per style, and gives the shader its uniforms.
- **`ground_cracks.gdshaderinc`**, per pixel, over G0's table of the store's nearest marks:
  - the mark's own planet-fixed frame;
  - its spokes in the pixel's angle cell and its two neighbours, with their branches and ring pieces;
  - soft ground's fields and wedges;
  - G2a's cell at the pixel, opened by the greatest damage any mark brings;
  - a tipped slab's tone.
  - Every hash is Rendering's own (`own_hash`).
- **The seed:** each mark's seed is G0's, a hash of the store record's own numbers, stable through events, rollback and late join.
  - VFX's `crater_key` hashes a strip x the planet store doesn't hold.
  - VFX's strips are off whenever ground cracks are on, through VFX's `ground-crack-gate`, so the two never need to agree.

### Not in this park

- **Slide cracks** (the store's `KIND_CRACK`).
- **Faults and rifts:** they need step 3's damage map, as the EP ruled.
- **VFX's strips:** they're handled in this park. VFX's `ground-crack-gate` landed (a08d31a82), and `main.gd` sets `host.vfx.ground_cracks = RenderGroundCracks.on` beside the switch, so the page words count too.
- **G1c and G1d.**

## Files

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `ground-cracks.patch` | Rendering | `render/core/ground_cracks.gd` (new), `render/shaders/ground_cracks.gdshaderinc` (new), `render/tools/ground_cracks_check.gd` (new), their `.uid` files, `render/shaders/terrain.gdshaderinc`, `render/core/tile_ground.gd`, `render/core/look.gd`, `render/core/main.gd`, `data/render/ground-cracks.json` (new) |
| `grant-tools.patch` | Tools | `tools/schemas/render-ground-cracks.schema.json` (new), its `map.json` entry, 3 invalid cases in `tools/fixtures/cases.json` |
| `grant-ci.patch` | the workflow's owner | `.github/workflows/ci.yml`: the check and its negative control, after the ground marks steps |

All three apply on 891c26f56, checked on a clean copy of HEAD's files. `grant-tools.patch` adds to `map.json` and `cases.json` by their own context, so VFX's newer entries there stay. The checks below ran on fb86105df (main, with G2a and its trial row) with the three patches applied; none of the park's files changed on main since, except those two additive tool files.

## Checks

One Godot job at a time, below normal priority.

- **ground_cracks_check:** 0 failed; its negative control fails exactly 1 row (the table). Its six rows:
  1. off;
  2. on, with the crack table, the cell table and G0's table made;
  3. the table holds the data's styles and numbers;
  4. the uniforms are the data's;
  5. the lint against built-in constants;
  6. place, not camera.
- **All 23 of Rendering's gates with the switch off:** they pass with 0 SCRIPT ERROR. They are after, cue (spaced), depth, flash, flash_reg, flight, ground, hud_words, lane, open, pane, patch, shape, sky, stage, fore_line, tile, drawn_place, ground_link, shadow_share, crater_still, drawn `--tiles` and ground_marks.
- **The tile ground's checks with `--gcracks`:** they all pass. They are tile, crater_still, fore_line, ground, ground_link, ground_marks, ground_cracks, drawn_place, shadow_share and drawn `--tiles`.
  - Headless runs compile no shader, so the drawing is proved by the web build: its console showed no shader error, plus the stills and the flash read.
- **CI's data job** (41 node steps) passes.
  - validate and its self-test pass with the new schema and cases.
  - check-scripts-table passes with the CI grant (0 unreviewed).
  - The git-listing steps ran with a throwaway scratch repo.

## Flash

- **The stretch:** pileon1, seed 12345, ticks 1 to 400, Orb's state.
- **The fixture:** a scratch hook on the capture page (never for landing) digs a crater at the camera's ground point every 90 ticks, its energy in turn 1, 4.3 and 9. That's crater_still's own way of digging. It means the stretch has new cracks growing in view in both modes.
- **The pairing:** with `gcracks` against the same build without it, at 960x540 and 1024x768, in both modes. That's 8 captures, one at a time, 4.6 to 6.0 frames a second, all valid (RL-131). They were read at scale 1 and 2.

| Size | Mode | gcracks on | gcracks off |
| :--- | :--- | :--- | :--- |
| 960x540 | reduced | PASS (2.5/3/0.5; half 1.5/2/0.5) | PASS (the same) |
| 960x540 | normal | PASS (2.5/3/0.5; half 1.5/2/0.5) | PASS (the same) |
| 1024x768 | reduced | PASS (1.5/1.5/0.5; half 1/1/0.5) | PASS (the same) |
| 1024x768 | normal | PASS (1/1.5/0.5; half 1/1/0.5) | PASS (1/1.5/0.5; half 1/2/0.5) |

Each cell gives general / area / 2 s memory. The readings are the fixture's own new craters opening, the same with the cracks off. The cracks add nothing: they grow by their tips, so no line fades in and none flashes.

## The look gate

Pairs of stills, cracks off against on, with G2a on in both (as Orb's copy now has it), in Orb's state with the fixture. They show fighters, so they stay in Rendering's scratch:

- **The town at night** (planet 3, seed 1; Orb's screenshots 2 and 3 were a crater at a city's edge at night): at ticks 160, 200 and 262, plus a GIF of ticks 40 to 262.
  - The biggest blow's bowl lies in the street.
  - Around it the paving's own joints stand open, with lit lips on the walls facing the light.
  - Slabs tip into flat tones.
  - The lines reach out as their tips advance.
- **The hill behind the village** (pileon1, seed 12345): the fixture's craters fall just below the frame here, so only the outer joints show.
- **Earlier builds** showed a rock crater's spokes, branches and plates, and a village edge's joints on planet 7.

Art hasn't read these yet. That's the EP's to route, and the numbers are all in `data/render/ground-cracks.json`.

## A trap found on the way

Godot's shading language has built-in constants (`PI`, `TAU`, `E`). A parameter named `E` is a redefinition. The web build's tile ground shader then fails to compile, and the ground silently isn't drawn at all, with no error in a headless run.
- Found by hooking the page's console through `tools/machine/capture.mjs --init-js`.
- `ground_cracks_check` row 5 now lints the ground's shader includes for it.
