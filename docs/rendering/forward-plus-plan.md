# A Forward+ high tier: paper plan (Rendering, 2026-12-21)

For the EP, on ADR 0016 item 2: desktop may add a Forward+ high tier as the look's main target, and Compatibility stays the low tier. **No builds yet.** The cost numbers below are estimates; nothing here has been measured with a GPU. The native bench measures them first (Performance's `native-wins-plan-2026-12-21.md`, item 3).

**In short.**
- **First wins, in order:**
  1. sun light and real shadows on fighters, buildings and ground;
  2. the energy lights the world: beams, auras, charges and blasts as real lights;
  3. atmosphere: height fog and dust lit by the energy;
  4. bloom, only if Orb's eye passes it.
- **Cost.** On Orb's PC, the GPU side is small. The city frame is limited by the CPU, and Forward+ doesn't fix that: shadows add CPU work of their own.
- **Two blockers before any of it can pass the look gate:**
  - a way to take pictures of the high tier, which needs a window and so Orb's word;
  - a standing rule that someone looks at the low tier.

## 1. What the game draws today

- **No real light anywhere.** All 22 of the game's spatial shaders are `unshaded`.
  - The bodies, buildings and ground are lit by one fixed fake light, `FLAT_LIGHT` in `render/shaders/color.gdshaderinc`, with one shade amount.
  - The sky's colour of the hour is laid on as a multiply and an add (`wl_mul`, `wl_add`, from the sky drive).
  - The Environment has ambient and reflected light turned off, and a linear tonemap.
- **The energy is drawn, not lit.**
  - Auras, beams and charge orbs are additive back-face meshes (`glow.gdshader`).
  - Sparks and debris are CPU particles drawn through MultiMesh (`particle_view.gd`).
  - Nothing near them gets brighter.
- **The planet's curve is in world space** (`bent_world` in `bend.gdshaderinc`), worked out from the camera's strip place, not from the view matrix. A shadow pass, drawn from the light's view, would therefore see the same bent world as the camera does.
- **The draw is small for a GPU:** about 200 to 360 draw calls and 100,000 to 424,000 triangles (Performance's October and November readings).
- **The CPU is not small.** The view update is about 11 ms in the browser's city frame, and the native city frame is 12 to 14 ms. That is profiled separately, after this plan.

## 2. The first wins, each with its low-tier twin

Low-tier twin: on every item, the low tier shows the same thing with less in it, never a second art direction (the stand-in's rule). Both tiers share the palette, the hard-edged bands and the silhouettes.

| # | High tier | Low tier (Compatibility) | Why first |
|---|---|---|---|
| 1 | **Sun and shadow.** One directional light from the sky drive's sun, drawn in the same hard bands as today. Towers cast hard shadows across streets. A fighter's shadow falls on the ground and on walls, showing height and depth. Shadow distance stops at the near band: the far land and the horizon are not shadowed. | Today's fake light, its direction taken from the same sun (one uniform), plus the flat shadow under the fighter that is there now. | It answers the "nothing over the fighters" rule honestly: a real shadow is how height reads. It lights everything Orb already likes at once. |
| 2 | **The energy lights the world.** Beams, auras, charge orbs and blasts carry real point lights (Forward+ handles dozens cheaply). A beam is a short row of lights along its length. At most one or two cast shadows: a passing beam's moving tower shadows. In a beam struggle each face is lit in the other's colour. | A tint on what is near the energy: a few light positions and colours as shader uniforms, laid onto the same bands. | The stand-in's item 1, and the largest gap between what Orb describes and what the old renderer could do. |
| 3 | **Atmosphere.** Height and depth fog coloured by the sky drive, so the far land, the sky and the haze meet in one colour. Later, volumetric fog for dust in a broken tower and smoke columns, lit by the energy (stand-in items 2 and 6). | Today's distance colour, matched to the same fog colour. Dust that hides a fighter on one tier hides them on both, or on neither. | Cheap, and it makes the planet read as a planet. |
| 4 | **Bloom on the energy only**: a high threshold and a tight halo around beams and auras. Reduce flashing lowers it (reduced is the default look). | Today's additive glow meshes, kept on both tiers. Bloom only adds. | Last of the four: bloom is a screen effect and can read as the haze or blur Orb rejected on 2026-10-18. A pair of stills decides it, not a test. |

**Later, not first.**
- **GPU particles.** Many more debris pieces, for rendering only. A dense debris storm would differ by tier, so the rule "nothing the player needs in one tier only" applies.
- **Ambient occlusion in the cities.**
- **Compute for the ground.** Not first: the low tier keeps the CPU path, so it would be two code paths to keep equal.

**Out.**
- Global illumination (SDFGI, VoxelGI): costly, and its light leaks through a bending planet and see-through buildings.
- Screen-space reflections.
- Depth of field and motion blur: the taste rules.
- TAA: it makes each frame depend on the frames before, so the gate's pictures would stop repeating.

## 3. Cost (estimates, before any measure)

| | Orb's PC (Ryzen 7 9800X3D, RTX 5070 Ti) | The old PC (i5-6600K, GTX 1080) | Integrated (M1, Intel 11th-gen) |
|---|---|---|---|
| Tier | High | High, with shadows and fog lower | **Low, always** |
| Forward+ itself, same picture | Roughly even on the GPU; its draw path is cheaper on the CPU than Compatibility's GL | Roughly even | n/a |
| Sun shadow, 2 to 4 splits | GPU about 0.5 to 1.5 ms. CPU: each split draws the casters again, so 200 to 360 draws become about 600 to 1,400 | GPU about 2 to 4 ms; fewer splits | n/a |
| 20 to 40 unshadowed energy lights | Under 0.5 ms | About 1 ms | n/a |
| 1 or 2 shadowed energy lights | About 0.5 to 1 ms each | About 1.5 to 3 ms each; maybe none | n/a |
| Fog (height and depth) | Near free | Near free | n/a |
| Volumetric fog | About 1 to 2 ms | About 3 to 5 ms; off | n/a |
| Bloom | About 0.3 to 0.6 ms at 1440p | About 1 ms | n/a |
| Split screen | Every pane draws its own shadows and effects: **double** the lines above | Double | n/a |

**What the table means:**
- On Orb's PC the high tier's GPU cost fits easily. The real limit is the CPU's 12 to 14 ms city frame, and a shadow pass adds draw work to it.
- So the city profile (next in my queue) and the shadow casters list belong together. Small things (crowds, trees, debris) should not cast shadows, and far buildings should stop casting past the shadow distance.

**Choosing the tier.**
- At first start, integrated graphics get low (the engine reports the adapter type) and a dedicated GPU gets high.
- A settings row changes it at the next start: the renderer is chosen when the program starts (`--rendering-method`, or an override file written next to the program).
- If Vulkan, D3D12 or Metal fails to start, the engine falls back to Compatibility.

## 4. Two tiers, one look: how the materials stay together

- **One shader file per material, not two.**
  - The tier is picked when the shader compiles, by the engine's own renderer define (`#if CURRENT_RENDERER == RENDERER_COMPATIBILITY`; check the name on 4.7.2 before use).
  - Only the lighting sits inside that branch. Albedo, palette, vertex colours, the bend, the crater bands and the hit flash stay shared and outside it.
- **One band function for both tiers.**
  - `color.gdshaderinc` gains a band ramp used by both tiers. The low tier feeds it `FLAT_LIGHT` (moved to a uniform fed by the sun) and the energy-tint uniforms. The high tier feeds it the real lights in `light()`.
  - The same ramp means the same bands, the same darkest shade and the same palette on both tiers.
- **The bend reaches the light.**
  - Today the bent point goes only to the screen position (`POSITION`).
  - On the high tier the shaders also hand it to the light (`VERTEX`, and the bent normal). That is one change in `bend.gdshaderinc`, so light and shadow fall on the curved planet as drawn.
  - The low tier ignores it.
- **The energy stays unshaded on both tiers:** glow, particles, flash and guard. The high tier adds light around them, not a different energy.
- **Lights are drawing only.** They are placed from sim state each frame and never written back. Two players online on different tiers play the same match.
- **A drift check.** Draw one fixed scene on both tiers with the high tier set to match the low one: one sun from `FLAT_LIGHT`'s side, no shadows, no fog, no bloom. The two pictures must match within a small tolerance. Any shared change that breaks the match shows up there. This needs the native pictures in section 5.

## 5. What the look gate and the captures need

- **The web build can never show the high tier:** WebGL2 runs Compatibility only. The low tier keeps today's web pictures, side-by-side and flash readings until Tools' native path replaces them.
- **The high tier's pictures need a GPU, and a GPU needs a window.**
  - A headless Godot run gets the dummy renderer; Godot 4.7 has no windowless GPU mode.
  - The recipe would be Tools' proven `--write-movie` with `--fixed-fps 60` and the game's `--flashcap` stepping, on a real GPU.
  - **This conflicts with the standing "no Godot windows" rule (2026-10-02), so it needs Orb's word.** The proposal: a capture-only window, started only through `tools/godot-run.sh`, placed off-screen, below normal priority, time-limited, one at a time, after the quiet check. The same one Performance asks for its native bench.
  - Hosted CI runners have no GPU: software Vulkan is slow and may not match. High-tier pictures would come from Orb's PC, low-tier ones from CI as now.
- **Every look gate on a tiered change shows three pictures:** reference, high and low (the stand-in's push 3). The EP checks the low one against the taste page too.
- **Flash safety reads the high tier.** Real light and bloom add brightness and lit area.
  - The flash analyser must read the high tier, in both modes (normal and reduced), before any high-tier change ships.
  - The Legal rows (G4, G21) need to name which tier they read.
- **Repeatable pictures.** In capture: no TAA, volumetric fog's temporal filter off, a fixed time step.

## 6. Order when building is allowed

1. **Orb's word on a capture and bench window**, then Tools' native capture spike and Performance's native bench. Nothing high-tier can pass ADR 0010 before these.
2. **No visible change yet:**
   - the tier branch and the shared band ramp;
   - the bend handed to the light;
   - `FLAT_LIGHT` from the sun.
   
   The low tier must come out unchanged: the web side-by-side proves it, and the drift check sets its baseline.
3. **First slice:** the stand-in's night city. One beam and one aura lit, the sun's shadow on fighters and towers, both tiers. One pair of stills goes to Orb (the stand-in's push 6).
4. Then the energy lights everywhere, fog, and bloom if the stills pass.

## 7. Risks

- **The CPU, not the GPU, is the city's limit.** Forward+ does not fix it, and shadows add to it (section 3).
- **Shader compile stutter.** Forward+ builds more pipeline variants. The boot warm-up (`docs/rendering/boot.md`) must draw the high tier's variants too, or the first beam hitches.
- **Shadows on a moving bend.** The camera's curve changes with zoom and height every frame. Shadows follow it, but a fast zoom may show shadow edges crawling. To be read in the first slice.
- **See-through buildings** (`st_on`) must stop casting where they are cut, or a hidden tower's shadow stays on the street.
- **The low tier decays unseen.** Orb plays on the high tier. The three-picture gate and the drift check are the guard.

## Needs from the EP

- **Orb's word on a capture and bench window**, or another way to take high-tier pictures.
- Tools' native capture spike and Performance's native bench, routed ahead of any high-tier build.
- A Legal row: the flash reading names its tier, and the high tier is read before it ships.
- The stand-in's ranked list. This plan already reads `docs/ep/proposals/going-native-what-orb-would-want.md`:
  - its item 1 (energy lights the world) is row 2 of section 2;
  - its item 5 (sun and shadow) is row 1;
  - its item 4 (auras with a body) gets its light from row 2, and its volume and lifted rocks are VFX's to plan on top of this.
  
  If the list sent through you differs, I'll fold it in.
