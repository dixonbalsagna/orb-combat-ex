# The ground: cheap hybrids that bring C's look forward

Research & Prototyping, 2026-12-18, for Orb's answer of 18 December:

> go with your recommendation, if there is an effective and reliable hybrid that can bring some of the qualities from C over while minimizing the extra costs that's better

The stand-in's page (`docs/ep/proposals/ground-speed-view-2026-12-16.md`) names C's two qualities: **ground whose outline is really broken** and **grooves you can see into from the side**. Approach B gives them only at step 4, with the feet work. This page asks which can come earlier and cheaper.

A browser sketch shows all three candidates on one patch of ground: `research/ground-hybrids/index.html`. Open it, tick the boxes, and sweep the camera. The stills below come from it, and so do the timings, run on Orb's PC through Tools' launcher (`research/ground-hybrids/bench.mjs`). It's a sketch, not the game: plain hills, two bowls in the sim's crater shape, flat facet tones, and two boxes as fighters.

**In short: both qualities can come with step 1, without touching the ground the fighters stand on.**

| | Brings | Rides with | Cost, Orb's PC (sketch) | Verdict |
| :--- | :--- | :--- | :--- | :--- |
| **H1. Broken pieces** | The outline: slabs and blocks heaved up behind the fight | Step 1 | About 0.05 ms on the weak chip, even at 1,401 pieces | **Yes** |
| **H2. See-into grooves, in the ground's own pixels** | Grooves you can see into, seamless round bends | Step 1 (wide cracks), step 3 (long faults) | About 0.45 ms on the weak chip for 8 groove segments; it grows with the number of grooves until step 3's index | **Yes, few grooves until step 3** |
| **H3. Cut and wall** | The same grooves as real geometry, and a notch where a groove crosses a ridge | Step 3, or as the cheap form of step 4's grooves | As H2 per frame, plus a second copy of the ground's programs at boot | **Only if H2 fails Orb's eye** |

"The weak chip" is the Radeon built into Orb's processor, through the web build's own path, at 1280 by 720. On the RTX all three are below what can be measured.

What still needs step 4 is ground that rises or drops as a whole: a fault step where one side sinks, or a heaved region bigger than a slab. Those are what the feet stand on.

## What Orb would see

| | Paint only (step 1) | With the hybrid |
| :--- | :--- | :--- |
| The game's view | ![](img/ground-hybrids/1-game-paint.png) | ![](img/ground-hybrids/2-game-pieces-grooves.png) H1 and H2: slabs thrown up round the back rim and along the rift; nothing in the fighters' band |
| Low, side-on | ![](img/ground-hybrids/3-low-paint.png) The rift is behind the hill's crest, so paint can't be seen at all | ![](img/ground-hybrids/4-low-pieces.png) H1: the heaved slabs along the rift stand above the crest. **This is "an outline that is really broken"** |
| Close, above the rift | ![](img/ground-hybrids/5-close-paint.png) Paint only: the spokes, no rift | ![](img/ground-hybrids/6-close-grooves-pixels.png) H2: the far wall and the lower steps, darker with depth, seamless at both bends |
| The same, as real geometry | | ![](img/ground-hybrids/7-close-grooves-cut-and-wall.png) H3: the same rift as walls under a hole, with a 3-unit lit lip. H2 and H3 agree almost pixel for pixel |

## H1. Broken pieces

- **What Orb sees.** After a big blow, slabs of the ground stand up behind the fight:
  - round a crater's back rim, tipped outward;
  - along a fault, heaved toward the crack;
  - as tilted paving along a slide.

  Each slab's top wears the ground's own colours, because it was the ground, and its broken faces wear the subsoil. Seen low, they break the line of the land behind the fight, which paint can't do.
- **How.**
  - When a mark's record arrives, its pieces are built once from the record's numbers with an integer hash: count, place, size, tilt. That's the same place the crack sets are kept today (`VfxCrackView`'s hub).
  - Each piece is a handful of corners fixed in planet coordinates. It's seated on the sim's own ground at its anchor (the field plus `WorldStore.heightDelta`), then sunk 10 to 20 units, so the drawn mesh's small error never shows a gap.
  - It's drawn as one instanced draw (a MultiMesh) per kind of piece.
  - A slab should be one of step 1's crack cells under it, so it reads as the piece that broke out. That is the stand-in's "the pattern on healthy ground is the pattern it breaks along".
- **The feet and the fight.**
  - Pieces are never placed in the fighters' band, and never on the camera's side of the line, where the foreground hold works and nothing may hide the fight. Behind the band the ground isn't held down, so the sim's height there is the drawn height.
  - When the course swings, any piece the new band or the camera's side now covers tips flat or pops off. This is keyed to the line, which is sim state, not to the camera. Swings come in the rests, a good moment for it.
  - Pieces are props. Bodies pass through them, as through today's rubble cards.
- **The quiver.** A piece's corners are never sampled again after it's built. The only thing that moves under it is the ground's own level-of-detail morph, which the sink absorbs. Near the fight the ground is at its finest level.
- **In the browser.** The same pieces, capped lower (about 200), and only from tier 4 or a special blow.
- **Risks.**
  - Pieces read as pasted on if the paint under them doesn't match. Ship H1 with step 1, never before it.
  - A cap is needed when marks are many: nearest first, as the bowls are chosen.
  - The pop on a swing is a visible change. It's allowed under "things break, tip, pop off", but Orb should see it once.

## H2. See-into grooves in the ground's own pixels

- **What Orb sees.** A wide crack or a rift has depth. From the side you see its far wall and floor, its near edge hides what's below it, and the inside shifts as the camera moves, as a real trench's would. The bends are seamless.
- **How.** This is in the ground's fragment shader, for a pixel inside a groove's footprint. The footprint is a polyline in planet coordinates with mitred joints, so neighbouring segments meet exactly.
  - The view ray is carried on below the surface and meets, in closed form:
    - the trench's two walls (upright planes at the half-width either side);
    - its floor (a fixed depth below the surface's tangent plane);
    - the mitre lines. Crossing a mitre line into the next segment carries on there, at most four times.
  - The face it meets is shaded in Art's stepped tones, by which way it faces and how deep it is.
  - It is the idea of interior mapping (van Dongen, 2008: rooms seen through windows, from a ray against a box), applied to a trench.
  - There is no sampling loop, so neither the cost nor the grazing-angle faults of parallax occlusion, which my survey ruled out.
- **The data.** Each segment is three numbers of four: its ends, its half-width and depth, its neighbours, and its two mitre lines. They go in a small float table read with `texelFetch`: sampling float tables is guaranteed on WebGL 2, and drawing into them is what isn't. Uniforms won't do, because of Rendering's limit of 256 vertex-stage constants.
  - **Before step 3:** the nearest 8 segments, each with a one-test bound. That is about 0.45 ms on the weak chip (see "Costs").
  - **With step 3:** a groove index in the damage map, so no pixel loops at all.
- **The feet.** Painted depth inside the fighters' band would look like a hole under their feet. In the band, a groove shows depth only where the sim cut it (a slide's trench, a beam's groove), and otherwise it is step 1's paint.
- **The quiver.** The groove is fixed to the planet. Only the view ray changes with the camera, which is what any real hole does. The pixel's own place comes from the drawn ground, so far off, where the ground morphs between levels, the inside could shift by the morph's error. Use it on the near levels only, with paint beyond.
- **In the browser.** The same shader, needing no extension. The fallback is step 1's dark throat and lit lip.
- **Risks.**
  - **The outline isn't broken:** a groove crossing a crest leaves the crest whole. H1 covers that.
  - **The floor follows the tangent plane,** so it drifts on strongly curved ground such as a bowl's wall. Keep grooves off bowl walls, or shallow there.
  - **Nothing can stand inside a painted groove.** That's fine outside the band.
  - **Shader size:** H2 adds about 40 lines to the ground's fragment stage. That's small beside its present 96,000 to 128,000 characters, but those programs set the web build's cold link time, so Rendering's warm-up should be timed with it in.

## H3. Cut and wall

- **What Orb sees.** The same grooves as real geometry: real walls and a floor seen through a hole in the ground. Where a groove crosses a ridge or a rim, the outline is notched.
- **How.**
  - The ground's shader discards its pixels over the groove's footprint, the same mitred footprint as H2.
  - A wall-and-floor mesh, built once per groove, stands below. Its top sits on the sim's ground at the lip, plus a 3-unit lit lip, so the drawn mesh's error shows no gap.
  - The sketch's first try, without mitres and without the lip, showed both faults: sky through the corner at a bend, and a light seam along the lips.
- **Not stencil.** Stencil would remove the lip seam outright, but Godot 4.7's stencil is marked experimental, can be read only in the transparent pass, and isn't documented for the Compatibility renderer. It isn't a foundation.
- **The feet and the quiver.**
  - **Feet:** the same rule as H2.
  - **Quiver:** the hole is fixed to the planet pixel by pixel, and the walls are fixed meshes. Far off, the morphing ground moves its own edge against the walls, so use it on the near levels only.
- **Cost.**
  - **The walls are tiny:** 820 triangles for this rift.
  - **The footprint test is the same as H2's,** and per frame it measured the same.
  - **The open question is `discard` in the ground's shader.** On most graphics chips a shader that can discard loses its early depth test, so ground hidden behind hills is shaded in full. That didn't show in the sketch, which has little hidden ground. The cure, if it shows in the game, is a second tile material, only on tiles that touch a groove.
- **In the browser.** As H2: its paint fallback.
- **Risks.**
  - **The discard cost** and **the seam at the lip.**
  - **A second tile material:** a second copy of the ground's largest programs. The web build's cold start already spends most of its program-link wait on the tile ground's programs (`docs/perf/page-load-2026-10-31.md`: 27.6 to 29.0 s of link wait cold), so this would add seconds there and on every boot's warm-up.
  - **All of it buys a notch in a crest,** which H1 does more cheaply and more visibly.

## Costs

The added frame time at 1280 by 720, in the browser on Orb's PC (Chrome, ANGLE, Direct3D 11: the web build's own path), on the Radeon built into the processor. Performance uses that chip as the weak graphics card (Chrome's low-power switch).

It's measured on the sketch, which carries the same added work as the game would:

- the same number of pieces (86, and 1,401 in a stress case);
- the same groove segments (8);
- the same wall triangles (820);
- over 98,304 ground triangles at the finest tile spacing.

Each figure is the median of interleaved rounds over the game's view and the low view. The heavier-ground column adds a stand-in for the real ground shader's own work (96 hash rounds a pixel), which takes the sketch's frame from about 1.7 ms to about 8.7.

| Added ms a frame, Radeon, web path, 1280 by 720 | Light ground | Heavier-ground stand-in |
| :--- | ---: | ---: |
| H1, 86 pieces | +0.03 to 0.05 | +0.03 to 0.10 |
| H1, 1,401 pieces (stress) | +0.05 to 0.07 | +0.03 to 0.07 |
| H2, 8 segments, a one-test bound per segment | **+0.45 to 0.50** | **+0.36 to 0.43** |
| H2, the same without the bound | +0.68 to 0.88 | +0.57 to 0.75 |
| H3, with the bound | +0.43 to 0.55 | +0.19 to 0.47 |
| H1 and H2 together | +0.50 to 0.56 | +0.46 to 0.56 |

- **The raw results** are in `research/ground-hybrids/runs/`:
  - `bench-igpu.json`, the first Radeon run, before the bound existed;
  - `bench-igpu-bound.json` and `bench-igpu-nobound.json`, the pair above;
  - `bench-card.json`, the noise.

  The bound leaves the picture identical, byte for byte.
- **These runs are invalid by the load rule.** The machine stood at 81 to 100% load throughout: other sessions' night runs, with no quiet window in two half-hour waits.
- **The Radeon's figures can still be read.** That chip is the limit there, not the processor:
  - the bare frame repeated within 2% across four runs;
  - each hybrid's increase held its size across both views, both ground weights and the stress case.
- **The RTX's figures are noise and aren't shown.** There, the starved processor is the limit. Performance should repeat both in a quiet window before anything ships.
- **Against the game's frame.** Performance measured the web build on this Radeon at a median of 6.8 to 8.8 ms (`docs/perf/ground-by-band-and-heat-2026-10-23.md`). H1 and H2 together, about 0.5 ms, are 6 to 7% of that on the weakest chip here.
- **The other machines, by arithmetic throughput only (not measured):**
  - the RTX does the same work in about a hundredth of the time;
  - the Steam Deck in about a third (its chip is about three times the Radeon's).
- **H2's cost is the footprint test, not the trench.** Every ground pixel asks each groove segment "am I inside you?": about 0.05 ms a segment on this chip, even with the bound. So, until step 3:
  - keep H2 to the nearest 8 segments, and only behind the band;
  - from step 3, one read of the damage map's groove index answers that question for every pixel at once, and the cost falls to the pixels actually inside a groove.
- **H3's `discard` added nothing measurable over H2 here,** because little of the sketch's ground hides other ground. The game's hills may differ. Its certain cost is at boot.

- **Boot:**
  - **H1:** one small new program.
  - **H2:** a little more code in the ground's existing programs.
  - **H3:** a second copy of the ground's programs, which is its biggest cost.
- **CPU per frame: none for any of the three.** H1 is built once per record, with a buffer write when a swing pops pieces. H2 and H3 write their tables when a record arrives. The ground's CPU side (4.6 ms a frame in the web page, `docs/rendering/crater-quiver.md`) doesn't change.
- **The desktop build** draws the same work through OpenGL and should cost the same or less. I haven't timed it: Godot runs here are headless, and headless runs time only the CPU (Performance's limit).
- **These are the sketch's figures, not the game's.** Performance's frame bench on the real build is the check before any of it ships, as for step 1.

## Recommendation

1. **With step 1: H1 and H2.**
   - **H1:** pieces at tiers 3 and 4 and special blows.
   - **H2:** see-into depth on cracks wide enough to matter (about half a body height and more) and on rifts. It's held to the nearest 8 segments until step 3's index, so it stays near 0.5 ms on the weakest chip. Both fixed to the planet, both kept out of the fighters' band, both with paint as the browser's fallback where the cap is reached. Owners:
   - Rendering for the shader and the table;
   - VFX for the pieces, beside the crack sets;
   - Art for the tones and the slab shapes;
   - World only to confirm the seat height.
2. **With step 3:** long faults go through the damage map, and so does the groove index that stops H2 looping.
3. **H3 waits.** It is worth trying only if Orb, having seen H2 move, finds it reads as painted. It then becomes the cheap form of step 4's grooves.
4. **Step 4 shrinks** to ground that rises or drops as a whole, the part that truly needs the feet work. Orb may find H1 and H2 enough, and step 4 can be judged after seeing them.

**Reliability.** Nothing in these reads the camera except the view ray in H2 and H3, which a real hole reads too. Nothing writes the sim. Nothing copies anything: the sketch is new code, and the idea of interior mapping is a published technique.

## Sources

Godot 4.7 documentation, "Spatial shaders" (stencil modes) and "Overview of renderers"; van Dongen, "Interior Mapping: A New Technique for Rendering Realistic Buildings" (Computer Graphics International, 2008); my survey, `docs/research/ground-damage-techniques-2026-12-16.md`; Performance's frame-bench method (`docs/perf/tools/frame-bench.mjs`, the integrated GPU via Chrome's low-power switch); Rendering's notes on the ground's cost (`docs/rendering/crater-quiver.md`).
