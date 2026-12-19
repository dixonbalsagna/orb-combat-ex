# Healthy ground that reads as depth: Art's targets (Art, 2026-12-18)

Brief: the EP's, step 2 of `docs/ep/proposals/ground-speed-view-2026-12-16.md` ("Depth on healthy ground"), ground B. Orb, 15 December: "the flat, grey texture of the ground... it just looks flat and depthless even in motion." These are the look targets Rendering builds to. Sheets and numbers are in `art/concepts/ground-depth/` (six biomes, each in three views; `gen.mjs` rebuilds them; `numbers.json` holds every figure below). Rendered and read through the guarded launcher. Landscape only, no fighters; all flat colour and hard edges, fixed to the planet. Within the Compatibility renderer: flat polygons, no gradients, no blur, no texture sampling beyond what a tile shader already does.

## What the three views are

A 640 x 360 picture reaches 15 degrees below level (a lens of F = 672 pixels). **Low:** a camera 2 body heights up (150 units), no tilt. **Mid:** 8 body heights up (600), tilted 8 degrees. **High:** 32 body heights up (2,400), tilted 22 degrees (Camera's top cap). One scene per biome, drawn from all three, with the pattern the same real size in each, so only distance and angle change how it looks. Per biome, three sheets in one: `plains.svg` and the rest, with a `.png` beside each.

## The five cues, and what each does (in order of how much it carries)

1. **A pattern of one fixed real size.** Patches, tiles or ripples of a known size shrink and squash with distance, and their joints converge. This is the biggest cue. Size and tones per biome are in the table.
2. **Slope shading.** The ground's facing, against a light from the left and above (direction -0.50, 0.80, -0.30), in three flat steps: facing score above **0.93** lightens the cell 12% toward `#fff4dc`; below **0.68** darkens it 20% toward `#171a30`; between, unchanged. Flat ground scores 0.81, so only slopes change colour.
3. **Haze, in flat steps.** The ground mixes toward the sky's horizon colour by distance, in five steps with hard edges, not a ramp: ground distance under **750** units 0%, **750** to 2,000 12%, **2,000** to 5,000 28%, **5,000** to 12,000 48%, beyond **12,000** 70%. This also gives "value falloff": near is darkest, far lightest (the L* of each biome's base rises by 9 to 37 from near to far; see the ramps).
4. **Things of a known size, with a hard contact shadow.** Tufts, ferns, stones, boulders, lamps: drawn only in the nearest two octaves. Each gets a dark foot: a quad on the ground, 1.3 times its width and half its width deep, on the right, in `mix(base, #171a30, 0.45)`.
5. **Ground detail by kind of land:** ripples, strata, joints, patches (the table).

## The rule for scale by distance

The pattern's real size is fixed to the planet. For a ground distance z (units), the **octave** is `max(0, floor(log2(z / 600)))`, and the cell size is `s0 x 2^octave`. A cell is then **1 to 0.5 of its near size on screen** (67 px at the start of an octave, falling to 34 px at its end, then back to 67 for a plain 60-unit cell), so it never turns to dust and never balloons. Rules that go with it:
- **Seams** (joints, a faint line 10% darker) only where a cell is 7 px or wider on screen.
- **Details** only while the octave is 0 or 1 (ground distance under 2,400 units).
- **No texture crawls:** everything is in planet coordinates; the camera changes only how much of it shows.
- Jitter each shared cell corner sideways by up to 26% of the cell (the same value for both neighbours), so the cells read as dry-earth polygons, not a checkerboard. Rows stay level so their edges converge cleanly. A city street keeps straight edges.

## The six biomes

All colours are from `data/art/biomes.json` (ground, vegetation, rock, sky_noon) except the city's own greys. The haze ramp is the base tone through the five steps, toward the sky's horizon colour.

| Biome | Base · lit · shade | Pattern (units) | Patches (share of cells) | Details (width x height, per cell) | Haze ramp, near to far |
|---|---|---|---|---|---|
| **Plains** | `#70a246` `#8abd50` `#4e7c36` | 60 | lit 22%, shade 18%, bright 8% (`#86b04c`) | tuft `#3b7634` 14x18, 38%; stone `#7e7a6e` 16x9, 5% | `#70a246` `#7aa95a` `#88b375` `#98c097` `#abcdbc` |
| **Desert** | `#d8b868` `#ecd28c` `#a88a44` | 44 deep x 123 wide | ripples: three tones in rotation by row (`#d8b868`, `#ecd28c`, `#c4a456`) | rock `#b87a44` 20x11, 6% | `#d8b868` `#dbbd73` `#dfc481` `#e4cd92` `#e9d7a6` |
| **Forest floor** | `#487a38` `#5e9446` `#335a2a` | 54 | shade 30%, soil `#4e3a28` 14%, moss 12% | fern `#327c3a` 20x22, 30%; stone 14x8, 4% | `#487a38` `#56864d` `#6a9569` `#82a98c` `#9cbfb3` |
| **Mountains** | `#7e786c` `#aea28a` `#524e46` | 64 | lit 20%, shade 18% | boulder `#524e46` 36x26, 22%; strata by height | `#7e786c` `#86847b` `#92938f` `#a0a7a8` `#afbdc4` |
| **Tundra** | `#738868` `#7a9a59` `#53664c` | 58 | snow `#e4ecf0` 32%, soil `#5a5448` 10%, lichen 10% | tussock `#5f7248` 16x14, 30%; stone 18x10, 7% | `#738868` `#7d9277` `#8ba08c` `#9db0a5` `#b0c3c2` |
| **City street** | road `#4b4f5c`, pavement `#767a88`, plot `#3a3d48` | 90 | road patches `#454957`, `#51556a`; pavement `#6c7080`, `#80849a` | lamp 110 tall every 360; kerb `#9a9eab` 18 wide; dashes `#d8cfae` 14 wide, 50 long every 120 | `#4b4f5c` `#5a606d` `#6d7684` `#8592a0` `#a0b0bf` |

**What carries depth in each**
- **Plains:** the patch pattern and the tufts; its joints converge, and the hill shows lit and shaded sides.
- **Desert:** rows of ripples (long, shallow), which read as a plane tilted away; dune slopes take the light.
- **Forest floor:** the darkest ground (L* 46); the soil patches and ferns give scale. Keep trunks and canopy to the cover, not the ground.
- **Mountains:** **strata**: a tone change every 20 units of height above 40, so bands trace the slope like contour lines. This is the pattern the ground breaks along.
- **Tundra:** large snow patches that shrink and merge with distance; the strongest value pattern, so it needs the least else.
- **City:** three related greys in large shapes (road, pavement, kerb), paving tiles 84 to 90 wide with joints, a dashed centre line and lamps. A street's lines converge hardest of all six, so it reads even in the high view.

## Ruling (18 December): haze counts distance along the ground, not along the line of sight

> **Changed the same day (see "G2b haze" below): the count starts at the fighters' plane, not under the camera.** The reasons for ground distance over line of sight stand.

Asked by the stand-in's view preview (`prototype/view-toy/`, which chose ground distance and asked me to rule). **Ground distance, measured along the planet's surface from the point under the camera** (as first ruled). Reasons:
- **Line of sight washes the view.** At 30 body heights up (2,250 units) the ground straight below is already 2,250 away along the sight line, so it takes the 12% step before any distance has built up; at 50 body heights (3,750) it takes 28%, and the whole high view goes pale together. Then near and far ground differ by too little to read as depth, which is what haze is for.
- **The sheets were drawn this way.** All three views of the six sheets, the high one (2,400 up, 22 degrees) included, use ground distance. The ruling confirms them.
- **It matches the other rules,** which are all by ground distance: the pattern's octaves, the detail cut at 2,400 units and the seam cut. One distance, one table.
- **A landmark takes the haze of its foot's ground distance** (`docs/art/skylines.md`), so a tall tower is one tone from foot to top, not paler near the top.
- **The picture's own high-view limit:** none needed. From 2,400 up, the nearest ground is crisp and the far ground reaches the 28% and 48% steps near the top of the ground, as the high-view sheets show.
- **Exception, only if Orb asks for it:** a thicker haze that rises with camera height (for a dramatic high view) is a separate look, to be taken from the camera's height and shown on a sheet first. Not proposed.

**Flat ground, a limit of these sheets.** They are drawn on a flat plane. On the planet the curve takes the far ground below the horizon sooner (World's measurement, `docs/world/skyline-heights.md`). The steps keep their meaning (ground distance is arc length along the surface); what changes is how much of the far ground is visible to be hazed, so the 12,000-unit step may never show on a small planet. Rendering's stills decide this; nothing in the table changes.

## Rulings on Rendering's first G2a stills (18 December)

Read in place (they show fighters, so not copied here): the hill behind a village, the same hill with distance-picked octaves, a coastal town at night. Three rulings.

**1. The octave is picked by on-screen size: `octaveBy: "pixels"`.** The aim of the rule was always a cell 34 to 68 px across; ground distance only stood in for that on a flat plane. A steep camera-facing hill has a ground distance far larger than the size it shows on screen, which is why distance drew cells 3 to 4 times too big. Exact rule:
- Measure the finest cell's **local pixel width** where it is drawn (the surface's own screen footprint, not the distance).
- Pick the smallest octave **k >= 0** whose cell is at least **34 px** wide. Never go below k = 0: the nearest cells keep their real size (s0 units), and may be wider than 68 px close up. That is the fixed-real-size rule.
- Doubling nests: each coarser cell's edges are the finer cell's edges, so a change of octave adds no new line, it only drops some.
- Details (tufts, ferns, stones): only where the finest cell is **at least 17 px** wide (the same as "under 2,400 units" on flat ground). Seams: only where the drawn cell is at least 7 px wide. Unchanged.
- Octave steps are hard edges in planet space, no blend and no dither.

**2. The light's z.** My z points **away from the camera, into the scene**; the vector (-0.51, 0.81, -0.30) is the direction **toward the light**. So the light is to the left, above, and slightly on the **viewer's side** (behind the camera), and the sheet lights faces that look a little toward the camera. Rendering's +0.30 with z toward the viewer is the same direction. Confirmed. (The same vector is the crack lip's sun, `docs/art/crack-tones.md`.)

**3. Patch contrast: lower it.** On the hill it reads as a checkerboard laid over the slope shading, which also steps; the two stack. Numbers:
- **Patch tone = base mixed 55% toward the sheet's patch tone** (so the base-to-patch step falls from about 10 to 14 L* to about 6 to 8 L*). Share of cells unchanged.
- **Where a slope step is lit or shade, scale the patch step to 35%** (about 4 L*), so slope plus patch together stay under about 14 L* from the plain base.
- **No two touching cells differ by more than 8 L*.**
- On healthy flat ground the 55% still carries the depth; the pattern's convergence and the haze do the rest.
- **Also: the hill's cells in the first still are clean parallelograms.** The 26% sideways corner jitter of the sheets (same value for both neighbours, rows kept level) seems not to be applied in that still, and it is what takes the checkerboard look away; the distance-octave still, with its irregular polygons, shows it works. Turn it on there.

**The coastal town at night** reads right: the low-contrast flat cells, the haze and the lit windows. No change.

### Second round (18 December, later): jitter, and what still reads as a checkerboard

Read in place: the hill with the four rulings, the jitter proof and the town at night.
- **Rows stay level; do not let the row lines wander.** The converging rows are the strongest depth cue, and wandering rows turn into wobbly lines that read as water or cloth, not ground.
- **Raise `jitter` from 0.26 to 0.34** (data). Safe: two neighbouring corners on one row edge can each move 0.34 of a cell, so the least width left along the edge is 0.32 of a cell, so no cell folds. In my sheets the vertical sides are already slanted because each row boundary takes its own sideways shift (hash of column and row); keep that, it is what makes the sides lean differently row to row, not just the corners.
- **Add a per-row sideways shift of the whole row, 0 to 1 cell by hash of the row** (data `rowShift`, on, not 0). Joints then do not line up from row to row, which is what makes the diamond lattice on the hill; a brick arrangement does not read as a chessboard. Rows stay level.
- **The tone share is the other cause.** On the hill nearly every cell is a different tone from its neighbours, which reads as a chessboard however irregular the shapes. The sheets patch only about half the cells: plains 22% lit, 18% shade, 8% bright, 52% plain base. Keep each biome's shares from the table. Plain base cells in a row should outnumber patched ones.
- **Match to the sheets:** the hill now has the slope steps, the haze and the lowered patch contrast of the rulings, and reads closer to the sheets, but the cells there are bigger and more even than the sheets' and the diamond lattice is still visible at the upper right; the two changes above should finish it. The town at night matches in spirit (flat, low-contrast cells, haze, lit windows); I have no night sheet to compare it with.

## G2b haze: three rulings (18 December)

Read in place: Rendering's hill-over-a-town stills, off and on (1, 3 and 4; 2 not opened; they show fighters, so not copied).

1. **Count from the fighters' plane, not from under the camera.** In Orb's Pile-On the camera is 2,780 up and 1,874 in front of the fighters, so counting from under it puts 12% on the nearest ground and the 28% edge about 126 units behind the fighters, moving with the camera: a band edge through the fight. **Haze distance = ground distance behind the fighters' plane, 0 for everything in front of it** (measured into the screen only, so the band does not tilt left or right). The steps stay at 750, 2,000, 5,000 and 12,000, so the first edge sits 750 units behind the fight and the near ground and the fighters are crisp. **Fighters take no haze ever.** A landmark takes the same count for its foot, which matches `docs/art/skylines.md` (3,000 to 6,000 is behind the fight). My sheets were drawn with the camera a short way back, so they look the same either way.
2. **The haze colour: the old target, horizon at 0.6 of its value and 0.7 of its saturation, with one floor: the target's value never falls below the near ground's base value** (so it cannot darken the far ground at noon). The raw horizon colour my sheets used is right for a noon sky and wrong here: at this hour it washes the whole hill peach and flattens the patch contrast (stills 3 and 4). Data: `hazeValue 0.6`, `hazeSat 0.7`. Step mixes (12, 28, 48, 70%) unchanged.
3. **No forced strata still on this hill.** Strata are the mountains' cue; a still on another biome would approve a look that will not ship there. When a mountain is posed, send one day still of it with strata on.

## Beyond the six

- Beach and savanna follow desert and plains (sand ripples, tufts); taiga and highland follow tundra and mountains; wetland follows forest with water patches (`water.shallow`); jungle follows forest, darker; ice sheet and sea ice follow tundra with a pale base; volcanic follows mountains with dark rock and a faint ember tone in the shade patches. All pull their colours from the same fields in `biomes.json`.

## For Rendering

1. **The band in front of the fighters keeps its own colour.** The greying toward one tone is the largest part of the flat look in Orb's first screenshot. Once the ground is held by the rule fixed to the place, take the fore-tone share (`FORE_TONE_K`, 0.55) down to about 0.15 on healthy ground, and keep it for the flash gate only where the pattern would sweep.
2. **Healthy ground gets all five cues.** Damaged ground keeps Art's crater and scar looks; their tones come from the same palette, so a crater floor stands out of this pattern.
3. **Both looks.** The pattern and the haze steps are static, so they are the same in the reduced look. Details (tufts, ferns) never move.
4. **Cost.** All of this is flat polygons per cell; the hard part is the per-cell hash and the octave step, not the colour. The jitter, the slope step and the haze step are each one comparison.

## Notes on the files, and what I have not seen

- **The uncommitted biome sheets:** the changes under `art/concepts/biomes/` (`spec.mjs` and the regenerated sheets) are mine and ready. They are the tundra rock change of 28 November (`data/art/biomes.json` is already committed with it), nothing else.
- Seen: all six sheets rendered through the guarded launcher. Not seen: any of this drawn by the game's own shader; the haze steps in these pictures show as horizontal bands on large flat areas (the city and tundra), which is deliberate here and could be reduced to three steps if Orb finds them loud.
- These are drawn from a model (a pitched camera over a plane with a hill), not captured from the game. The lens and the tilt caps come from `ground-speed-view-2026-12-16.md`.
