# The crater that quivers (Orb's playtest of 355e8646, item 3)

Rendering, 2026-12-15. Orb's words are in `docs/ep/reviews/orb-playtest-2026-12-15.md`, and their two screenshots of the same crater are in `homework/Files/playtest-2026-12-15/`. Those screenshots are git-ignored and must never be committed. Between the two shots nothing new was dug, yet the ground's shape changed: it "shakes and quivers" as the fighter and the camera move, and the pale strips stretch and morph.

This read is from the code only. No Godot runs were allowed while Orb might still be playing, so the probe below is still owed and confirms the order of the causes.

**Measured, the same night.** The park is `docs/rendering/pending/crater-still/`. The probe and its numbers are in its README. What it changed in this read:
- Cause 2, the sight line sampled at points that travel with the camera, is the quiver. Fixing the points to the planet (F2) cuts a still crater's movement in front of the fighters from 3.1 px a frame at the median (18 px at 99 in 100) to 0.6 px (2.9 px).
- Cause 1, the shake, is small near the fighters: 0.5 px.
- Cause 4, the bowl list, never happened.
- The pale strips are not the ground's own colour. VFX's crack strips stand off the ground in front of the fighters because of how they are draped (`render/vfx/crack_mesh.gd:46-50`). Holding them under the sight line changed nothing visible, so F3 is not in the park.
- **Correction:** Art's crater look is **on** in Orb's build, not off as the F3 row below said. `main.gd:300` sets it on unless the word `nocraterlook` is given, and Orb's build is started with no words.

**2026-12-23: cause 4 does happen, in long Pile-Ons.** `crater_still_check` failed in Orb's state: with the match held and the camera panned, a crater nobody touched moved 9.2 units in one step. The place had 20 craters and only the nearest 16 are drawn, so one shut and its neighbour's floor came up. Played for three minutes with a smash every five seconds, a Pile-On had 27 craters in the picture at once. From the 79th second on, 62% of all frames had one in the picture that wasn't drawn, and 54 opened or shut on their own, 19 of them 30 pixels deep or more. Two one-on-one matches of two and a half minutes had none (4 and 10 craters in all).

The cure: up to **48** are drawn (`RenderLook.TILE_BOWLS`). Past the nearest 16, only those that can be in the picture are listed (`TILE_BOWL_REACH`), so a match with few craters costs what it did. Performance's table of cells (`docs/perf/pending/all-craters`), which has no limit and costs less in a crowded spot, is still the lasting one. Row 8 of `crater_still_check` watches this; `--few` puts the 16 back and must fail.

## The cause

Orb's build draws the ground with the tile globe (`main.gd:271`: on unless `--notiles`). A dug crater on that ground is fixed to the planet: its bowl is worked out from where it lies (`tile_read.gdshaderinc` `tile_bowls`), and the strip's rows are keyed to world columns. Behind the fighter plane, nothing in the crater moves when the camera moves.

**In front of the fighter plane it does move, and the crater in Orb's shots is in front.** The foreground rule (`tile_fore`, `tile_read.gdshaderinc:143`) holds every point there at or under the sight line from the lens to the fighter plane's own ground, so nothing in front hides the fight. So the front half of a crater, rim included, is drawn at "the lower of its own ground and a line drawn from the camera". Three things make that line jump about:

1. **The camera shake moves the ground.** `camera_rig.gd:41` adds the screen shake (`jitter`) to the lens position. `pane_world.gd:249` passes that position to the ground as `fore_cam`, the lens the sight line starts from. Every shake, which comes with every heavy blow in a Pile-On, moves every held point in front of the plane up and down with it. This is the "shake".
   - The tile choice reads the same shaken position (`tile_ground.gd:235`: a 5% change in height or 2% in distance picks the tiles again).
2. **The sight line is sampled at points that travel with the camera.** `_profile` (`tile_ground.gd:794`) reads the fighter plane's ground at 64 points placed about the camera (`along = lerpf(-half, half, k / 63)`, line 807).
   - The points are 4.4% of the view's width apart: about 57 px on a 1280-px screen at any zoom.
   - The line is read again every 8 units the camera travels or every 0.5% it zooms (`look.gd:620`, `622`), so on most moving frames.
   - Each new read samples a still crater's dip at different points. The near rows then take the lowest point over windows of 1, 2, 4 and 8 samples either side (up to about 450 px), so the held ground's dip changes depth and width from read to read.

   This is the "quiver".
3. **The colours don't follow the held ground.**
   - The pale strips are most likely the rim colour: `EJECTA` #9a8a70 laid in two hard steps (`terrain.gdshaderinc:292`). It is chosen from the crater's own unheld dent (`v_dent`, `tile_vertex.gdshaderinc:104`), with the vertices 32 units apart, so its edges follow the triangles in zig-zags.
   - When the held line moves, the rim colour stays on the same vertices while their faces are pressed down and pulled flat, so the strip stretches and bends with the line.
   - The light moves too: held ground is lit flatter the more it is held (`fore_flat_span`, line 119).
   - Lit slivers where the held line folds may add to the strips. The probe tells the two apart.

A fourth, smaller cause:

4. **A bowl can drop out.** Only the 16 store craters nearest the camera's ground point are dug, and that list is re-picked every 15 frames (`TILE_BOWLS`, `TILE_BOWL_FRAMES`; `tile_ground.gd:322` to `336`). Craters under a body go first. In a Pile-On with more than 16 craters near, a camera move or a body stepping into another bowl can drop a crater's bowl for a moment. That shows as a pop rather than a quiver. The probe counts these.

**Ruled out from the code:**
- **Tile level changes.** A tile's vertices slide to the coarser grid only from about 1,800 units from the camera's ground point, so a crater near the fighters isn't moving.
- **Today's two-mound ridges and the strip rows.** These are keyed to world columns, not to the camera.
- **A rebake.** The tile data changes only on an edit.

All of these only move when the front-of-plane rule above moves them.

## The fix plan (all Rendering's files; no grant needed)

| | Change | Where | Size | Risk |
| :-- | :-- | :-- | :-- | :-- |
| F1 | Give the ground, and the tile choice, the lens without the shake: the shake moves the picture, not the land. | `pane_world.gd` (the shake offset is known there), `tile_ground.gd` | about 10 lines | A big shake could bring the held ground a few pixels nearer the bottom of the frame. `fore_line_check` and `tile_check` decide. |
| F2 | Fix the sight line's samples to the planet. The spacing comes from a power-of-two ladder chosen by the view's width, held so a small zoom doesn't change it. The first sample is snapped to a whole spacing along the line's own coordinate (`field.line.place` exists). The shader reads by the vertex's place on the line. A still crater then gives the same line at any camera position, and the line is read again only when the window moves a whole sample. Today a re-read costs 1 to 1.8 ms inside a crater and happens on most moving frames, so this is also a saving. | `tile_ground.gd` `_profile` and its reader, `tile_read.gdshaderinc` `tile_fore`, the CPU copy `fore_at` | about 60 lines | The steps of the ladder need an eased hand-over between two lines: a change of shape, not a fade. |
| F3 | Colour by the ground as drawn: a held rim is not painted as a rim, and the rim band is drawn round, from the bowl's own distance from its centre, not cut along the triangles' edges. | `tile_vertex.gdshaderinc`, `terrain.gdshaderinc` | about 25 lines | It changes the look, so the look gate applies, and Art sees it (Art's own crater look, `--craterlook`, is a separate switch and stays off). |
| F4 | Only if the probe finds bowls dropping out: a bowl that is drawn stays drawn until it is well out of reach (hysteresis). | `tile_ground.gd` `_bowls` | about 15 lines | None to the sim. |

What stays by design: the held line still follows the sight line as the camera's height and angle change. That change is smooth, because the camera's moves ease. If Orb still sees it after F1 to F3, the next step is a gentler rule that lowers only what would cover a fighter. That would be a design call with Camera, not part of this fix.

Each fix sits behind its own switch, off by default, so the change can be compared side by side and Orb can switch it off again.

## The probe (once the EP says the PC is free)

The probe is headless, on a scratch copy of HEAD, through `tools/godot-run.sh` with fresh run data, 1280×720, in Orb's state, one process.

1. Dig one crater at a known place, then hold the sim still.
2. Drive the lens three ways: pan 200 units in 2-unit steps, a run of shake events, and a 10% zoom.
3. On a 9×9 grid of planet points over the bowl, read the drawn height from the CPU twin of the ground (`drawn_at` plus the bowl) at every step.
4. Report the largest change, front half against back half. Count the bowl-list changes.
5. Run it again with each of F1 to F4 switched on.

Today I expect the front half to move under all three ways of driving the lens and the back half not to move at all. With the fixes, only the smooth sight-line change should be left.

Then come the look gate's side-by-side (Orb's two camera angles, before and after) and both flash modes.

## While the picture turns, the line eases (2026-12-25)

The ground in front of the fighters is held under a line to the ground at their feet. While the picture turns, that line sweeps across the land. Its points stay put along the strip (`LINE_TURN_SNAP`), but the ground under each one changes on every frame. Over torn ground a point rose and fell by 30 units and more in a frame, and the near ground heaved with it: at seed 4 of `crater_still_check`, in Orb's state, by +17, -16, -34, +10 and +22 pixels on successive frames.

So a turning line's points take a share of the way to their new ground, 0.3 in a sixtieth of a second whatever the frame rate (`RenderLook.LINE_TURN_SHARE`, `RenderTileGround._soften`).

- **Only while it turns.** A line that holds still is read as before, bit for bit. The first frame of a turn starts from the ground as it is.
- **A new crater counts at once.** The points inside it take the ground on the hit's own frame, so the earth in front of a new hole isn't left standing.
- **Nobody's feet are covered.** The points a fighter's feet hang on, or a beaten body's (`_feet`), take the ground at once wherever it is the lower. Only a rise eases there.
- **Row 9 of the check, "feet".** It looks for ground that covers a body with the eased line and wouldn't with the line at once: his feet, hips and chest, with the ground as it lies and as if a hill stood in front of him. It allows none. With the line raised by 60 units it must find some, so a row that can't see a cover fails.
- `--as-before` in the check takes the ground at once, as it was.

## The ground today (for the stand-in, items 4 and 5)

**The mesh.**
- A globe of tiles: six cube faces split by distance into levels from 12,800 down to 800 units across, at the medium planet. Each tile has 25 × 25 cells and a skirt. Up to 512 tiles are drawn as one batch, about 400,000 vertices at that cap.
- The finest cell is 32 units, so anything narrower than about 64 units can't be shape, only colour.
- Heights come from a texture array (28 × 28 nodes a layer, a pool of 800 layers), with data from 512 units down to 32 units near the camera. Finer tiles fill in a slice a frame.
- Damage is not stored in the mesh. The vertex stage adds two things:
  - the 16 nearest store craters, as round bowls with a rim (the sim's own crater shape);
  - the strip's data rows, one column per 32 units: furrows, grooves, slide trenches, rubble heaps, scorch, heat and pavement cracks.

**The material.**
- One unshaded shader, with all of its light made by hand.
- Colour comes from Art's biome palette tones, with flat faceted light from a fixed sun.
- The ground's value falls in three hard steps by depth. On top of that: strata lines on rock, a snow line, and haze by distance.
- Damage colours:
  - a crater's inside takes the subsoil tone;
  - a rim takes the dusty ejecta colour in two hard steps;
  - burns go scorch, then char, then a heat glow;
  - cracks are a dark tiled pattern 70 units a cell, by column;
  - rubble is stones fixed to the planet, in three value steps.
- There are no image textures and no normal maps: the flat look is by design.
- In front of the fighter plane, the ground is held under the sight line, lit flatter the more it is held, and pulled 55% of the way toward one tone (`FORE_TONE_K`). That band is most of the flat grey in Orb's screenshots. The other reasons it reads depthless:
  - a nearly even grey city tone;
  - no shading where things meet the ground, beyond the fighters' shadows;
  - no detail finer than a 32-unit facet.

**What the Compatibility renderer and the browser (WebGL 2) allow.**
- Not available: tessellation and geometry shaders, compute shaders, and storage buffers. A "tessellated" ground means one of these:
  - meshes made denser in advance. We have the 25 × 25 tiles and can split tiles finer around damage as well as by distance.
  - meshes rebuilt on the CPU at each edit and uploaded again.
- Available, and already used:
  - textures read in the vertex stage;
  - instancing;
  - float data textures, which we filter ourselves: smooth filtering of float textures needs an extension, so they are read point by point.
  - screen-space derivatives, used for antialiased lines.
- Possible, not yet used: drawing into a texture. A damage or crack map could be painted on the GPU in a pass of its own. Float render targets in the browser need `EXT_color_buffer_float`, which is common but not guaranteed.
- Not in Compatibility: SSAO, SSR, global illumination and volumetric fog. I haven't checked the engine's own decal node in 4.7. Decals drawn by our own ground shader from a damage texture work everywhere.
- WebGL 2 guarantees only these:
  - 2,048-texel textures (our data is laid out to fit);
  - 16 texture units a stage;
  - 256 `vec4` uniforms in the vertex stage.

  The ground already spends many uniforms (the bowls alone take 32), so more bowls or decals kept in uniforms run into that limit. Kept in a texture, they don't.

**Costs measured so far.**
- The tile ground's steady CPU cost is 4.6 ms a frame in the page (3.0 to 4.9 at events). In Performance's overnight batch, 7 of 71 slow frames were the tile ground at over 10 ms (`docs/perf/impact-stutter.md`).
- The sight line's re-read costs 1 to 1.8 ms a view inside a crater, twice that with the split screen. It is 53 to 66% of the ground-read cost (`docs/perf/crater-floor-reads-2026-12-02.md`). F2 makes it rarer.
- Each vertex runs the bowl sum three times (the height and two slope taps) over up to 16 bowls, plus the strip rows' six-crater sum. That GPU cost hasn't been measured on its own: I have no number for it.

**What fits these limits, for cracks and fault lines.**
- Cracks, fault lines and damage drawn in the fragment stage from a damage field fixed to the planet, so they never travel with the camera. That is today's 70-unit pattern done properly, with no new geometry.
- Real shape where it matters: split tiles finer around fresh damage, down to the 32-unit data or below, and dig with it. This adds vertices only near the fight.
- Breaking the crust into pieces is better as meshes of its own (VFX's crack meshes already exist), not as ground geometry.
