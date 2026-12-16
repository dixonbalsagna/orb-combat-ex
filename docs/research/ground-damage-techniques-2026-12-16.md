# Ground damage: techniques that fit our limits

Research & Prototyping, for Orb's playtest of 15 December, items 4 and 5 (`docs/ep/reviews/orb-playtest-2026-12-15.md`). The stand-in leads the spec. This is paper only: I read the ground and crack code at HEAD and the engine's documentation, and ran nothing.

**Orb's two questions, answered:**

- **"Can dynamic texturing create the illusion of cracks, fault lines, damaged ground?"** Yes, and it should be the core. If cracks, faults, char and exposed earth are drawn by the ground's own shader, keyed to the planet and to the sim's crater records, they can't stretch, slide or float, because they are the ground's own pixels. It is also the cheapest option and the one that works on the web.
- **"Would some form of tessellation be effective, efficient and emergent?"** Not as such. Godot has no tessellation stage in any renderer, and the Compatibility renderer and WebGL 2 have none either. The equivalent is more triangles where they're needed, which our tile ground already does near the camera and could also do near damage. That's worth it for big features at tiers 3 and 4 (rifts, fault steps, tilted slabs), not for cracks. A store crack is 48 units wide, and the finest tile cell is already 32 units.

## Our limits, in numbers

- **Renderer.** Compatibility is the only renderer for the web (Godot 4.7, "Overview of renderers"). It has no Decal node, no compute shaders, and no tessellation or geometry stage. Vertex-stage texture reads, texture arrays and instancing all work: the tile ground uses all three today.
- **The ground.** Tiles of 25 by 25 cells on a cube sphere (`tile_field.gd`). The finest mesh cell is 32 units, data nodes are 128 units near the pivot, and a fighter is 75 units tall.
- **Craters.** Radius is 160 units times √E: up to 600 for an ordinary blow and 8,320 at most (`sim/world/crater.gd`). With `craters.json`'s tier table on, tiers 1 to 4 multiply E by 1, 2.1, 4.3 and 9, so the radius by 1, 1.45, 2.07 and 3.
- **The sim's marks.** These are `S.store`, records at planet points: craters (centre, radius, depth, rim, energy, time, special, cause, material, repeat), crack segments from slides on paving, scorch, trenches, scars and heaps. The store is hashed, append-only, and part of every snapshot.
  - The tile ground already passes the 16 nearest craters to its shader and shapes their bowls vertex by vertex (`tile_read.gdshaderinc`, `tile_bowls`).
- **Crack styles exist as data.** `data/biomes/craters.json` names one per material ("cracks": star, radial_rings, polygons, slabs_tilted, roots, star_glowing, none), marked as "Rendering's decal". No renderer reads them yet.
- **The look.** Flat colour, hard edges, no blur or fades (ADR 0010; `docs/art/crater-look.md`).

## Why today's cracks stretch: leads for item 3 (Rendering's to confirm)

1. **The crater crack webs are separate strips.** `crack_mesh.gd` drapes them on the CPU copy of the ground and lifts them 6 units, then `crack.gdshader` widens them on screen to a minimum thickness. The tile ground under them is drawn differently:
   - its mesh morphs between levels by distance from the pivot (`tile_node`);
   - its foreground rule pulls the near ground down below the line of sight (`tile_fore`).

   So the strips and the drawn ground disagree by an amount that changes as the camera moves, and the on-screen widening changes with the camera too.
2. **The paving cracks on the tile ground are keyed to the strip's frame, not the planet.** The pattern is `v_px / 70` in `terrain.gdshaderinc`, so it slides when the line moves. The rubble stones beside it are already keyed to the planet (`v_q`).
3. **The 16 bowls are re-chosen every 15 frames** by distance from the pivot (`tile_ground.gd`, `_bowls`). With more than 16 nearby, one can drop out as the fight moves.

**The lesson for every technique below:** draw damage in the ground's own shader, from planet-keyed records, in each record's own frame. Nothing may hover above the ground, and nothing may depend on the camera except a minimum width that grows in place.

## The techniques

| # | Technique | Looks like | Cost | In the browser | Input | Verdict |
| --: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | Procedural crack masks in the ground shader | Spokes, rings, polygons, tilted slabs, roots, by material | Per-pixel arithmetic only, no memory | Same shader | Store records and the match seed | **The core** |
| 2 | Decals and projected damage | Painted cards | | **Not supported** | | **No** |
| 3 | Damage map written at impact | Lasting, merging wreckage: char, subsoil, crack density | A small texture near the fight, CPU writes per new record | Same, coarser | Rebuilt from records | **Next** |
| 4 | Slope and depth materials (triplanar) | Walls read as walls: strata, rock faces, no smearing | A few operations per pixel | Same | Depth below the old surface | **Yes, with 1** |
| 5 | More triangles near damage | Real rifts, fault steps, slabs, terraces | 4 times the tiles per extra level, locally | Cap the levels; paint the shapes instead | Records; the level drawn depends on the camera | **Later, desktop first, tiers 3 and 4** |
| 6 | Fault lines from stress proxies | Rifts linking craters, terraces, faults along the land | Cheap in the shader; one CPU walk per big record | Same | Records | **Yes, in parts** |
| 7 | Parallax occlusion (depth inside cracks) | Cracks with depth | Many reads per pixel at a grazing angle | Works, but slow | | **No** |

### 1. Procedural crack masks in the ground shader

- **Looks like:** star spokes from the centre, concentric rings near the rim, polygon networks (frost, dried mud), tilted slabs on paving (each cell its own flat tone, as if tipped), and roots along curves. Each line can keep crack_gen's dark throat, broken edges and lit far lip.
- **How:**
  - For each nearby record, work out the pixel's place in the record's own frame: its distance over the radius and its angle.
  - Spokes are cells in angle, rings are cells in radius, and polygons and slabs are the edges between cells (Worley's cellular basis, 1996).
  - A line seen edge-on widens in place, to at least about one pixel, by the pixel's own size on the ground (`fwidth`; the antialiasing chapters of Ebert et al., "Texturing and Modeling"). That keeps it visible without sliding off its spot.
  - Use integer hashes of the record's numbers, which give the same pattern on every GPU (Jarzynski and Olano, "Hash Functions for GPU Rendering", 2020). Today's `fract(sin(...))` hash is not exact across GPUs.
- **Cost:**
  - Per ground pixel: one distance check per nearby bowl (16 today).
  - Inside damage: about 9 cell hashes per layer, with one to three layers.
  - No textures, no CPU work. The one addition is a third uniform row per bowl (energy, material and a seed), alongside `cb_a` and `cb_b`.
  - I expect it to be small beside the ground's present work, but Performance measures it.
- **In the browser:** the same shader works, since GLSL ES 3.00 has integer operations and derivatives. The fallback is one layer and the nearest 8 bowls.
- **Determinism:** it is a pure function of the store's records and the match seed. Only the minimum width depends on the camera.

### 2. Decals and projected damage

- **The Decal node is out.** It is "only supported in the Forward+ and Mobile renderers, not the Compatibility renderer" (Godot 4.7, "Using decals"), so it is never in the web build.
- **The documented substitute doesn't fit.** The docs suggest a Sprite3D, a flat card, which floats over a bowl.
- **Draped mesh decals are today's strips,** with today's stretching.
- **Use:** flat cards only, for loose debris lying on the ground.

### 3. A damage map written at impact

- **Looks like:** damage that lasts and merges. Two blasts' wreckage joins into one wrecked field, with char, exposed subsoil, crack density, rubble and wet ground.
- **How:**
  - A planet-keyed texture around the fight, in two or three rings of 256 by 256 texels at 16, 64 and 256 units a texel. That is 4,096, 16,384 and 65,536 units across.
  - It's written on the CPU from records as they arrive, as `GroundField` does for its rows and the tile ground for its scar table.
  - It holds where and how much. Technique 1 draws the lines on top.
  - The other way, painting on the GPU into a SubViewport, also works on Compatibility. It adds a render pass, though, and must be redrawn from records after a seek.
- **Cost:**
  - 0.25 MB a ring at four bytes a texel.
  - A CPU write per new record, in proportion to its area in texels.
  - A ring is rebuilt from records when the fight moves far. A record that is too large for a ring goes to the coarser one: a 16,640-unit crater is 260 texels across at 64 units a texel.
- **In the browser:** it uses ImageTexture updates, which we already do. The fallback is one ring.
- **Determinism:** rebuilt from records after a seek or restore, and updated incrementally while the list only grows (`GroundField`'s rule).

### 4. Slope and depth materials (triplanar)

- **Looks like:** a crater wall shows layered strata, steep faces show rock and flats show soil. A pattern on a steep wall doesn't smear.
- **How:**
  - Key every pattern to the planet's 3D position, as the rubble stones are.
  - On a steep wall, take the pattern from the one axis the surface faces most, with a hard switch, rather than blending three. That's triplanar texturing (Geiss, GPU Gems 3, chapter 1), cut to one read to suit the flat look.
  - Strata: the depth below the original ground, divided into bands, picks the biome's subsoil tones.
- **Cost:** a few operations per pixel.
- **In the browser:** the same.
- **Determinism:** it reads the depth of the dig (`v_dent`, the store's `heightDelta`), which is sim state.

### 5. More triangles near damage

- **What we already have.** The tile ground is a quadtree of 25 by 25 patches that are subdivided in advance. They morph toward the parent's lattice by distance, which is the CDLOD scheme (Strugar, "Continuous Distance-Dependent Level of Detail", 2009), and the bowls displace their vertices.
- **The option:** split tiles one or two levels finer (16 or 8 units a cell) where a big mark near the camera needs it: a rift, a fault step, tilted slabs, terraces, a sharp rim.
  - Each extra level is 4 times the tiles in that area, under `MAX_TILES` 512.
  - Rebuilding meshes on the CPU per damaged patch (SurfaceTool or ArrayMesh) is the alternative. I advise against it: GDScript is single-threaded, slowest on the web, and every change is a re-upload.
- **Two conditions:**
  - **Displacement that is only drawn moves the ground under the feet.** It either goes into the sim's crater profile (World's; the golden moves), or the CPU copy that feet and props follow (`GroundField.ground_at`) must carry it too. Otherwise the early clipping bugs come back.
  - **A finer mesh shows morphing more,** so fix item 3 first. Every level must give the same shape: work the records out exactly at each vertex, as `tile_bowls` does.
- **In the browser:** keep today's levels, and have technique 1 paint the same features, for example a fault step as a lit band and a shaded band.

### 6. Fault lines from stress proxies

Simulating real stress (Iben and O'Brien, "Generating Surface Crack Patterns", 2006: a stress field evolved over a mesh) is too costly at runtime, and we need only its look. Cracks meet at right angles, run across the stretch, and come in main and secondary sets. Proxies from data we already have:

- **(a) Between craters.** Draw a seam where two bowls' reaches meet, weighted by radius: the edge between the two nearest records. A chase that leaves a line of craters leaves a rift linking them. This is in the shader.
- **(b) Rings and terraces on big craters.** Concentric faults step down the wall, as large real craters collapse into terraces, with a central rise only at the top (Melosh, "Impact Cratering", 1989). This matches Art's "a deeper crater adds a ring". It's in the shader as tone, or in geometry under technique 5's conditions.
- **(c) Along the land.** From a big crater's rim, a fault follows the base terrain's grain. A CPU walk seeded by the record, as crack_gen walks its spokes, produces segments stored in the damage map.
- **(d) Slides on paving.** These are already segments (`KIND_CRACK`). Draw them as ground-anchored lines with slabs breaking along the path: cracks following a drawn path, as in Mould's "Image-guided Fracture" (2005).

### 7. Parallax occlusion

Parallax occlusion (Tatarchuk, 2006) draws real depth inside cracks. Our camera looks at the ground at a grazing angle, where it needs the most reads and shows its worst artefacts. Fake the depth instead with the dark throat and the lit far lip.

## How it grows from the crater data

| Record field | Drives |
| :--- | :--- |
| Centre and radius | The frame every pattern is drawn in, and its reach |
| Energy E (tier) | Spoke count by √E (as crack_gen today); reach; ring and terrace count; faults only from tier 3 or a special blow; geometry (technique 5) only at tier 4 or a special blow. Low tiers never crack the land far (P3's exit: "no fight destroys the planet at low tiers") |
| Depth and rim | Strata bands on the wall, terraces, the lit lip |
| Material (`O_MAT`) | The crack style from `craters.json`. **Nothing writes `O_MAT` yet** (0 "until craters-by-material feeds it"). Either World feeds it (a hashed field, so the golden moves), or the render reads the ground's look class at the crater's centre itself |
| Cause | Impact: along the ground. Power-up: all the way round. Beam: the scar look that already exists |
| Special | Fissures and the central rise |
| Repeat and supersede (`O_REP`, `O_SUP`) | Deeper damage on the same spot; wreckage merging in the damage map |
| Time | Growth from the centre over the opening (by the clock the bowls already open by), and a cooling glow on glowing crust |
| Water (`O_WATER`) | No cracks under standing water |

## The flat, grey, depthless ground (item 5)

- **Why it reads flat.** On level ground the colour is one tone, because the facet light only changes on slopes. Nothing in it shrinks or squashes with distance, so the eye has no texture gradient from which to read the slope or the camera's angle. Texture gradients are a classic cue for the slant of a surface (Gibson, "The Perception of the Visual World", 1950). Later work finds the squashing of texture the stronger cue (Todd and colleagues).
- **The cheapest fix.** A planet-keyed pattern at a fixed world size, in hard flat steps, per biome: patches of a second tone, stones, tufts, field lines. It shrinks and squashes with distance, so height and angle become readable. The rubble stones already use this method. Far away it needs to drop out in steps, or it will crawl as the camera moves.
- **With it:**
  - strata on walls (technique 4);
  - stepped shading in hollows from the heightfield (horizon mapping, Max, 1988);
  - the stepped haze that already exists.
- **SSAO** is listed as supported on Compatibility in 4.7's table, but our ground is drawn unshaded and its soft gradients don't suit the flat look.
- **Whose call:** Art's and Rendering's, through the look gate.

## Recommendation

1. **Now: cracks in the ground's own shader.** This fixes the stretching and gives the biggest look for the cost, on the web too.
   - Draw procedural, ground-anchored cracks in the tile ground's shader from the store's records, styled by material and scaled by E.
   - Retire the draped strips and the strip-keyed paving pattern near the camera. Use integer hashes, and a minimum width that grows in place.
   - Owners: Rendering (the shader, and a third row of bowl data), VFX (crack_gen's rules as data), Art (styles and tones) and World (whether `O_MAT` is fed; see the table above).
2. **With it: depth.** Strata and dominant-axis patterns on walls, plus a planet-keyed ground pattern for depth (item 5). Art leads the tones.
3. **Next: the damage map** near the fight, once marks are many. It merges wreckage, takes the CPU-walked faults and covers craters beyond the nearest 16.
4. **Later, desktop first: finer tiles near tier 3 and 4 marks,** for real rifts, fault steps and slabs. Only after item 3's quiver is fixed, and with the CPU copy updated so feet follow.

**Not:** Decal nodes, hardware tessellation, compute, parallax occlusion or a physical stress simulation.

## Questions for the spec

- **Art:** Under "hard edges", may a crack's edge be antialiased over one pixel? Without it, thin lines crawl as the camera moves.
- **Performance:** What does the per-pixel bowl loop cost on the Deck and in the browser?
- **World:** Do terraces and central rises go into the sim's profile (the golden moves), or stay drawn only, carried by the CPU copy?
- **Art and VFX:** Cracks anchored to the planet will sometimes run toward the camera after the fight's bearing turns. The minimum width keeps them visible, but crack_gen's bias toward lines along the strip is lost. Is that acceptable?

## Sources

Godot 4.7 documentation, "Using decals" and "Overview of renderers"; Worley, "A Cellular Texture Basis Function" (SIGGRAPH 1996); Ebert, Musgrave, Peachey, Perlin and Worley, "Texturing and Modeling: A Procedural Approach"; Jarzynski and Olano, "Hash Functions for GPU Rendering" (JCGT, 2020); Geiss, "Generating Complex Procedural Terrains Using the GPU" (GPU Gems 3); Strugar, "Continuous Distance-Dependent Level of Detail for Rendering Heightmaps" (2009); Iben and O'Brien, "Generating Surface Crack Patterns" (SCA 2006); Mould, "Image-guided Fracture" (Graphics Interface 2005); Melosh, "Impact Cratering: A Geologic Process" (1989), and Melosh and Ivanov (1999) on the simple-to-complex transition; Tatarchuk, "Dynamic Parallax Occlusion Mapping with Approximate Soft Shadows" (I3D 2006); Max, "Horizon Mapping: Shadows for Bump-Mapped Surfaces" (1988); Gibson, "The Perception of the Visual World" (1950); Todd and colleagues on shape from texture.
