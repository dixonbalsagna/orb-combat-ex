# see-through (Rendering, 2026-12-19): buildings stand, and one in the way is a see-through model

From Orb's playtest of 19 Dec, items 3, 6 and 17 (docs/ep/reviews/orb-playtest-2026-12-19.md). The EP's go: it takes over the tile ground's band, behind `data/render/see-through.json` and the trial row `see_through`, on in Orb's state, and always with walls on. It applies after the crater bands (shared lines in main.gd and in Tools' and Netcode's files):

    git -c core.autocrlf=false apply docs/rendering/pending/see-through/see-through.patch
    git -c core.autocrlf=false apply docs/rendering/pending/see-through/grant-tools.patch
    git -c core.autocrlf=false apply docs/rendering/pending/see-through/grant-netcode.patch

## What Orb saw

The tile ground's building rule (`globe_tower` in `render/shaders/bend.gdshaderinc`, near mode 3; `RenderLook.TILE_BAND` -150, -30, 150) runs in every tile-ground match.
- A building whose front face comes into the band between the camera and the fight comes down whole, its near side leading.
- Behind the fight it keeps a base of up to 90 units; past -30 it's gone.
- A swing re-poses the buildings into the turned frame, so after a camera change whole rows come into the band and go down: 6's tower is the kept base with its roof folded over it, 17's row went, 3's roofs lead.

Separately, a felled building's implode (0.5 s straight into the ground) is why the skyscraper's fall didn't read. That's item 2's collapse, its own park.

## The change

1. **Every building stands** (`render/shaders/bend.gdshaderinc` `globe_tower`). With the switch on, the band brings nothing down. A building whose front face is nearer the lens than 300 units (`lensClear`) isn't drawn, in the way or not, so the lens never stands inside its walls (Camera's caution).
2. **One in the way is a see-through model** (`render/core/pane_world.gd`, `render/core/planet_view.gd` `occluders_bent`, `render/core/tile_ground.gd` `bent_place`).
   - **The test.** Each frame, the buildings between the lens and every fighter in view, and the gaps between neighbours on the screen, are found where the ground draws them. That's bent, and turned in a swing: a copy of the shader's `globe_dir` with the same radius and turn, from each building's laid place (`b.g`), which is where the tile ground draws it from. The sim's pose is stale past a swing's pose reach.
   - **Candidates** come from an index of laid places made once a match (`_laid_near`); the sim's own index is by pose. The box test is `occluders`' own, with the footprint turned with the view; an aimed building stays whole.
3. **The see-through model** (`render/shaders/building.gdshader`, `render/core/planet_view.gd` `set_stubs`).
   - **What it's drawn as.** The footing stays solid (40 units, `STUB_H`: the stub as it was). Above it the building stands at its full height: a quarter of its walls' pixels in a fixed 4 by 4 screen order, so nothing crawls; plain, with no windows or marks; its edges (corners, tops, the footing's line) whole, 1.5 px wide, at 0.55 of its tone; and its far walls drawn too.
   - **It changes in 0.15 s each way**, with Camera's hold, so it doesn't flicker. The encoding is `stub_tex`'s r from 1e7 (`GHOST_BASE`) to 1e7 + 1000.
4. **With depth on** (no play mode today) the same model replaces the big patch's sink and Camera's near-clip stub, for buildings in the way only. Nearer than 300 to the lens a building still goes under its footing.
5. **Two shapes inside the walls' margin** (`render/core/shapes.gd`; World's `docs/world/shape-boxes.md`, ADR 0015). The ledger hall's top tier and the Crown Tower's top chamfer go from 0.86 to 0.89 of the width, the crown's corner stubs moving with the chamfer's top. Both now stand within 37.5 units of their collision box (they fell 47 short).
6. **The switch.**
   - `data/render/see-through.json` `enabled` (off on main; `lensClear` 300). `RenderSeeThrough.acts(S)`: the switch, or `S.wallsOn` once Simulation's walls land. It's read guarded, so this lands before or after them.
   - Page words `seethrough` and `noseethrough`.
   - Trial row `see_through` (Tools' file, a grant), listed in Netcode's `NOT_SIM` (a grant).
   - The schema `tools/schemas/render-see-through.schema.json`, its line in `tools/schemas/map.json` and three cases are in Tools' grant.

## Checked

Scratch trees: HEAD with World's heap records, Netcode's grant, the rubble colour and the crater bands; main's data and Orb's state (`tools/orb-state.mjs`: `see_through` on). The patch is cut on the crater bands.

- **`open_check`'s rows:** pass in both states.
  - The near-clip row, to the new rule: a low building in the way 450 units from the lens is see-through, never sunk; 150 units from it, it is under its footing, in the way or not; at 450 off to the side it stands whole.
  - The new row: in a view turned 60 degrees, the low building on the line from the lens is found in the way and beside it not, and `globe_tower` stands every building and clears only within 300 of the lens.
- **`shape_check`'s new row:** the ledger hall's top and the crown tower's chamfer are 37.1 units inside their box (main: 47.3; the row fails on main). Passes in both states.
- **Every render gate (23) in both states:** pass, except Orb's `crater_still` edges row at 14.44, the same as main's (item 4). The building gates again after the shape change (shape, open, pane, patch, depth, after, stage, flash, flash_reg, cull) pass in both. 0 script errors.
- **The combined tree** (rubble, crater bands, see-through): drawn --tiles, tile, ground, ground_marks, open, shape, pane, patch, depth, crater_still, fore_line and flash_reg all pass. CI's data job: 41 of 41.
- **Flash, both modes:** PASS at 1024×768, scale 1 and 2 (1.5 / 0 / 1.5, 0 of 3). That's the city duel through a 60-degree turn at tick 150, with the see-through on, 320 frames.
- **Look** (stills in scratch; they show fighters):
  - **Pile-On through the turn:** main lowers two foreground houses (one gone, one with its near side down); here both stand. They're not in a fighter's line of sight, so they're solid.
  - **The city duel through the turn:** a tower stands in front of the camera. Main sinks it whole; here it's the see-through model, edges and a quarter of its walls, with the fight seen through it (a scratch readout counted 2 to 6 buildings see-through after the turn).
  - **The ledger hall's top tier** is visibly wider. The crown's chamfer, 3,900 units up, is out of the fight's view, so its row above measures it.
- **Frame cost in a dense city:** not measured validly yet. Two frame-bench runs of Tools' city scene (`mashcity`, 1280×720, 600 ticks), main against this, were both marked invalid: the machine was at 100% before and after, so they're upper bounds only and not compared. Both sites are built and kept in Rendering's scratch (`fb-M19T`, `fb-CUT7`, each with the `play/` folder frame-bench serves) for a quiet-window run by Performance. The CPU this adds is one line-of-sight test a frame over the buildings within 4,000 units of the camera (about 100 to 200 in a city), each a few multiplies per fighter.

## Files

- Rendering's: data/render/see-through.json (new), render/core/see_through.gd (new) and .uid, render/core/look.gd, render/core/pane_world.gd, render/core/planet_view.gd, render/core/tile_ground.gd, render/core/main.gd, render/core/shapes.gd, render/shaders/bend.gdshaderinc, render/shaders/building.gdshader, render/tools/open_check.gd, render/tools/shape_check.gd
- Tools' (grant-tools.patch): tools/trial-switches.json, tools/schemas/render-see-through.schema.json (new), tools/schemas/map.json, tools/fixtures/cases.json
- Netcode's (grant-netcode.patch): net/tools/trial.gd
