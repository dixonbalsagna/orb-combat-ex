# crater-bands (Rendering, 2026-12-19): dug ground drawn as the ground's layers

From Orb's playtest of 19 Dec, items 11 and 14 ("make a crater look like its actually blasted out layers of the terrain"; road dashes zig-zag into a crater), to Art's `docs/art/crater-wall-bands.md`. Off on main; trial row `crater_bands`. It applies after the rubble colour, which applies after World's heap records and Netcode's grant:

    git -c core.autocrlf=false apply docs/rendering/pending/crater-bands/crater-bands.patch
    git -c core.autocrlf=false apply docs/rendering/pending/crater-bands/grant-tools.patch
    git -c core.autocrlf=false apply docs/rendering/pending/crater-bands/grant-netcode.patch

## The change

1. **The one rule** (`render/shaders/terrain.gdshaderinc`). Any ground more than 8 units below its old surface (`dugMin`) is drawn as its layers and nothing else: a crater's bowl, walls and floor, and a trench or groove baked into the tiles.
   - **Nothing else drawn on it:** no ground pattern (G2a), paving, street paint or lane dashes, cracks (G1's, the scars', the slides'), rock lines or snow.
   - **Road markings** stop at that 8-unit edge, pixel by pixel. That's what cures the zig-zag: the dashes were laid in plan and followed the wall's jagged edge.
   - **Heaped more than 8 units above it**, ground is flat loose earth (topsoil, then subsoil).
   - **Unchanged:** a flat scar (a burn that dug nothing), and a bowl shallower than 8 units, which keeps Art's crater look.
   - **No near-ground ramps:** dug ground also skips the near ground's one tone and floor lift, both of which ramp in by depth behind the fighters' plane: that smooth fade is what Art saw (Art's look check).
2. **The layers** (`render/shaders/crater_bands.gdshaderinc`, `render/core/crater_bands.gd`, `data/render/crater-bands.json`).
   - **Bands:** topsoil (or paving) to 24 units deep, subsoil to 90, both following the old surface. Then rock, level by height above the sea, its tones A and B alternating every 60 units, so two craters on one hill line up. Mountains have thin soil: 10 and 30.
   - **Tones:** Art's table, four per biome for 15 biomes plus paved (a city's and a village's ground), in a texture by palette column, as the palette's own numbers. That's what the ground works in; the first cut stored linear light and drew every band far too dark.
   - **Edges:** each band's edge steps up or down by up to 6 units, in 3-unit steps, on 72-unit planet cells: straight pieces, keyed to the planet so they never move with the camera. No gradient, no blur.
   - **Light:** one step per wall facet against the sun (eight sides, as Art's crater): toward it mixed 15% toward `#fff4dc`, away from it 30% toward `#0d0f18`. The floor is mixed 20% toward `#0d0f18`, with crater-look's flat stripes.
   - **Floor:** nothing darker than L* 20 on the screen. That's clamped after the world's light (night darkens it) and before the haze, its hue kept (Art's look check, 2026-12-19).
3. **How deep the ground was dug, everywhere** (`render/core/tile_field.gd`, `render/shaders/tile_vertex.gdshaderinc`).
   - **The bowls:** the vertex stage knows them (`v_dent`).
   - **Trenches and grooves:** they're baked into the tile heights. A tile node now stores how far the marks dug it in the ids texture's fourth channel. That channel is shared with the rubble colour: 128 to 255 is rubble in 3-unit steps (up to 381), 0 to 127 is dug depth in 4-unit steps (4 to 512); one or the other, dug first.
   - **Result:** `v_dug` = the bowls' depth plus the marks'.
4. **The switch.**
   - `data/render/crater-bands.json` `enabled` (off), page words `cbands` and `nocbands`.
   - Trial row `crater_bands` (Tools' `tools/trial-switches.json`, a grant), listed in Netcode's `NOT_SIM` (`net/tools/trial.gd`, a grant).
   - The schema `tools/schemas/render-crater-bands.schema.json` (new), its line in `tools/schemas/map.json` and three cases in `tools/fixtures/cases.json` are in Tools' grant.

## Checked

Scratch trees: HEAD (no file of this park has changed on main since bdefca363), plus World's heap records, Netcode's grant and the rubble colour; main's data and Orb's state (`tools/orb-state.mjs`: `crater_bands` on).

- **`ground_marks_check`'s new rows:** they pass.
  - Art's four tones for the table's 15 rows (the paved in the city's and the village's columns).
  - Plains' bands 24 and 90, mountains' 10 and 30.
  - The layer rule: 7 under is the ground, 20 topsoil, 60 subsoil, 120 rock A at 30 high and B at 90; mountains' 20 subsoil and 40 rock; an edge stepped up 6 keeps 88 in the subsoil.
  - A node's byte reads back rubble and dug depth within a step, dug over rubble, and both ends held.
- **Every render gate (23) in both states,** plus World's `heap_records_check` and `drawn_check --tiles`:
  - main's data: all pass;
  - Orb's state: all pass except `crater_still`'s edges row, 14.44 px a frame against 12, the same as main's own (item 4, untouched). 0 script errors.
- **CI's data job:** 41 of 41, after the schema's description named its policy. The schema takes `_` notes in its nested objects too (Tools).
- **Flash, both modes:** PASS at 1024×768, scale 1 and 2 (0.5 / 0 / 0.5, 0 of 1, in both modes), after Art's fixes. That's the city duel with craters dug in view and the bands on, 320 frames.
- **Look** (stills in scratch; they show fighters):
  - A deep city crater (the city duel, Pile-On's opening, craters dug at the camera's ground in turn, 1 to 9 energy) and a plains crater (x 83,250), each without and with the page word `cbands`.
  - Without: Art's two-ring walls, the lane dashes and G1's cracks running down the walls.
  - With: paving, road base, then rock, stepped and hard edged. The dashes stop at the rim and the walls carry no cracks.
  - After Art's look check: the city's shaded far wall reads #383b48 (L* about 24; it was near black), and the plains wall reads in flat steps (no fade).
  - For Art: the two pairs, full frames (each still alone, and the pair stacked without over with), are in Rendering's scratch folder `art-bands2` (after the look check; `art-bands` before it), city-deep and plains, frame 8 of each run (tick 320). The EP has the full paths.

## Files

- Rendering's: data/render/crater-bands.json (new), render/core/crater_bands.gd (new) and .uid, render/shaders/crater_bands.gdshaderinc (new), render/core/tile_field.gd, render/shaders/tile_vertex.gdshaderinc, render/shaders/terrain.gdshaderinc, render/core/tile_ground.gd, render/core/main.gd, render/tools/ground_marks_check.gd
- Tools' (grant-tools.patch): tools/trial-switches.json, tools/schemas/render-crater-bands.schema.json (new), tools/schemas/map.json, tools/fixtures/cases.json
- Netcode's (grant-netcode.patch): net/tools/trial.gd
