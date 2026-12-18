# Ground B, steps 1 and 2: Rendering's plan

Rendering, 18 December 2026. Orb picked ground B on 18 December ([ground-speed-view-2026-12-16.md](../ep/proposals/ground-speed-view-2026-12-16.md), "Your answers").

- **Step 1** is cracks drawn in the ground's own pixels. They're fixed to the planet, patterned by kind of ground, bigger with a harder blow, and they grow out from the centre as the tip advances, never by fading in.
- **Step 2** is depth on healthy ground, built to Art's targets: [docs/art/ground-depth.md](../art/ground-depth.md) and `art/concepts/ground-depth/numbers.json`.

Research's survey is the method: [ground-damage-techniques-2026-12-16.md](../research/ground-damage-techniques-2026-12-16.md), technique 1 with the growth table.

This is a plan, and nothing is built yet.

## The rule every part keeps

What the ground shows depends only on the place and on what was done to it, never on the camera.

- Every pattern is computed from the pixel's planet position and the store's own records.
- The camera decides only how much of the pattern shows, through the octave step and the minimum line width.
- The sim isn't touched. The render reads `S.store` and never writes it, so replays, rollback and two PCs agree.

## The parks, in order

Each park carries its own switch in `RenderLook`, off by default, plus a page word to try it in the web build. Each one ships alone with its gates.

| Park | Switch (page word) | What you'd see | Waits for |
| :--- | :--- | :--- | :--- |
| **G0 Plumbing** | `GROUND_MARKS` (`gmarks`) | Nothing changes. This is the data the shader reads, and a place chart | Nothing; starts now |
| **G1 Cracks** | `GROUND_CRACKS` (`gcracks`) | Cracks in the ground's pixels, by material, growing out from the blow. Today's ribbons and sliding pattern go | G0. The stand-in's toy (the pattern rules) and the World and VFX items below |
| **G1c See-into grooves (H2)** | `GROUND_GROOVES` (`ggrooves`) | A crack wide enough to see into is drawn as a box trench in the ground's own pixels, its walls and floor by closed-form interior mapping, for the nearest 8 segments | G1's crack cells |
| **G1d Broken pieces (H1)** | `GROUND_PIECES` (`gpieces`) | Real slabs for the big marks, built once per mark in planet coordinates, seated behind the fighters' band and sunk 10 to 20 units, popping off when a swing brings the band over them | G1's crack cells |
| **G2a Pattern and slope** | `GROUND_DEPTH` (`gdepth`) | Art's cues 1 and 2: a fixed-size pattern per biome with octaves and jittered corners, and three-step slope shading | G0's chart |
| **G2b Haze, details, land** | the same switch, with sub-dials for the look gate | Cues 3 to 5: five-step haze, sized details with a contact foot under 2,400 units, and strata, ripples and paving | G2a |
| **G2c The near band's colour** | `FORE_TONE_K` 0.55 to about 0.15 on healthy ground | The band in front of the fighters keeps the ground's colour | G2a; flash in both modes |

G1 and G2a can be built side by side once G0 is in. G1c and G1d come after G1's crack cells, each behind its own switch: pieces before the cells read as pasted on. They are Research's C-hybrid ([ground-hybrids-2026-12-18.md](../research/ground-hybrids-2026-12-18.md), the EP's acceptance of 18 December): about +0.4 to 0.5 ms for H2 and +0.1 ms for H1 on the integrated GPU, by Research's estimate. H2's long faults and their index wait for step 3's map, and H3 is held. Performance re-benches in a quiet window before any of them ships. G1's seams at rest (the same pattern, unbroken, as faint joints) come with G2a, so a break never looks pasted on.

### G0: plumbing

**The mark table.**
- The store's marks near the camera go into a float table that the tile ground's shader reads. A row per mark holds:
  - centre, radius, depth, rim;
  - energy, a made clock (the render's, as the bowls use), material, cause, special;
  - a seed hashed from the record's own numbers, so it survives a rollback's re-order;
  - for slide cracks (`KIND_CRACK`), the two ends.
- This replaces the 16 `cb_a`/`cb_b` constants only once it is proven. The corner stage has 256 constants guaranteed, and the bowls use 32 of them.
- Float tables already work in the browser: the heights are one.
- The table is rebuilt when the store's count falls (a rollback), as `_bowls` does today.

**The place chart.**
- Each pixel gets the cube face it falls on, and units across that face measured from a tile origin, not from the planet's centre. That keeps cell-sized patterns from shimmering on the huge planet.
- The rule at face edges: the pattern's cells meet the edge, so no cell straddles it.
- `v_q` (the planet direction, in nodes) is already passed to every ground pixel, so this is arithmetic, not new data.

**The check (`ground_marks_check`):**
- The table matches the store record for record.
- It rebuilds the same after a rollback.
- The chart gives one place the same cell from two cameras and across a swing (drift 0 px).
- G0 costs the sim nothing.

### G1: cracks

- **Styles by material.** They come from `data/biomes/craters.json` `cracks`: paving `slabs_tilted`, rock `star`, ice `radial_rings`, frost `polygons`, litter `roots`, crust `star_glowing`.
  - Orb named dirt and sand, but their rows say `none` today, so the toy's rules decide them (see World below).
  - The material comes from `O_MAT` once World feeds it. Until then, the render reads the ground's look class at the crater's centre itself, once, when the mark arrives.
- **Size by energy.** The reach and the spoke count grow with √E. Low tiers crack near the blow only; long faults come from tier 3 or a special blow.
- **Growth.**
  - A line exists from the centre to its tip, and the tip advances over the opening by the clock the bowls already open by.
  - Behind the tip a line has its full width and tone. There's no alpha and no fade.
  - Reduced flashing shows the same growth. A flash read in both modes confirms it adds nothing.
- **The line.** It has a dark throat and a lit far lip, in Art's crater-look tones.
  - Its width has a floor of about one pixel (by `fwidth`), so an edge-on line widens where it lies and doesn't vanish or slide.
  - Hashes are integer hashes, the same on every GPU.
- **Slides.** A crack segment draws a line along it, and on paving the slabs either side break along it.
- **Retired, behind the same switch:**
  - the paving pattern on the strip's crack column (`v_crack`, F5's `crack_planet`);
  - VFX's crack strips (`crack_mesh.gd`, `crack_view.gd`).
- **Browser.** Same shader. The fallback is the nearest 8 marks and one layer, if the frame cost asks for it.

### G2: depth on healthy ground

Build to Art's five cues in Art's order, every figure from `numbers.json`:
1. **Pattern.** Cell size `s0 × 2^octave`, with octave `max(0, floor(log2(z/600)))`. Corners are jittered up to 26%. A seam shows only where a cell is 7 px or wider.
2. **Slope.** Three steps: above 0.93 lightened 12%, below 0.68 darkened 20%.
3. **Haze.** Five hard steps, at 750, 2,000, 5,000 and 12,000 units.
4. **Details.** Tufts, stones and lamps in octaves 0 and 1 only, each with a dark foot 1.3 times its width.
5. **Land.** Strata every 20 units of height above 40, ripples, paving joints, and the city's road, pavement and kerb.

Then G2c: `FORE_TONE_K` from 0.55 to about 0.15 on healthy ground. The place-fixed hold Art asks for is in: `PLANET_LINE` is on. The higher share stays only where the pattern would sweep, and both flash modes decide that.

**Numbers live in data.** Art's figures go in a new data file, `data/render/ground-depth.json`, read at boot. `data/look/` is VFX's, so this would be a new folder for Rendering, which is your call. Its schema in `tools/schemas/` is Tools' grant.

The haze steps may show as bands on large flat ground. Art says they can drop to three steps if Orb finds them loud.

## The gate, for every park that changes the picture

- The side-by-side against the reference at Orb's three screenshot places, the same ticks either side (`node tools/flash/side-by-side.mjs`), with stills that differ where the rule acts.
- Both flash modes, at both sizes, over a clip with the course swinging.
- The frame cost on desktop and in the web build, the latter through Tools' `bench-web.mjs`, taken at quiet minutes. A read taken on a saturated machine is marked void.
- All 15 render gates, plus the new `ground_marks_check`.

## What I need, through you

**World**
1. Either feed `O_MAT` (it moves the golden: World's call), or agree that the render reads the look class at the centre. I'd start with the render's read, since it is render-only.
2. `craters.json` `cracks` rows for soil and sand (Orb's "dirt" and "sand"), and any style changes the stand-in's rules ask for. These are World's data lines.
3. Confirm the crater record's order (energy, t, special, cause after rim) is stable to read.

**Art**
1. The crack line's tones per material, the throat and the lip, from the crater-look palette.
2. Research's question: may a crack's edge be smoothed over one pixel so thin lines don't crawl? This is edge antialiasing, not blur. It needs an answer before G1's look gate.
3. A look at G2a's first stills against the sheets. Art's targets were drawn from a camera model, so they get tuned by the look gate.

**VFX.** A grant line so their crack sets are skipped while `GROUND_CRACKS` is on, and a word on what `crack_gen`'s spoke rules should carry into the shader, so the two don't differ while both exist.

**Tools.** The schema for `data/render/ground-depth.json`. You decide whether that folder is mine.

**The stand-in.** The ground toy and the rules each pattern follows. G1's patterns wait for them; G0 and G2 don't.

**Orb's places.** Is there a black box of the 15 December play? If there is one, the look gate uses the screenshots' own places. If not, I match them: a crater at a city's edge for screenshots 2 and 3, and the high view over one great circle for screenshot 1.

## Risks

- **Web cost of the per-pixel loop.** Measured per park, with the fallback above ready.
- **Seams at cube-face edges.** The chart's edge rule handles them, and the side-by-side checks them.
- **The flash gate.** A finer pattern under a swing raises the flash read. That's why the near band's colour comes last and only on healthy ground.

## Rough cost

| Park | Size |
| :--- | :--- |
| G0 | Small |
| G1 | Medium, most of it the patterns and their look gate |
| G2a | Small to medium |
| G2b | Medium |
| G2c | Small, but flash-bound |

Each park is one to two sittings of Rendering's time, plus its captures at quiet minutes.
