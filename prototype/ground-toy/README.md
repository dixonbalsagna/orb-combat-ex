# Ground Toy

A prototype of how broken ground could look in the game, kept outside the game like the character toy and the campaign toy. Made with AI assistance (Claude). The Executive Producer asked for it on 18 December 2026, after Orb chose "paint first, real pieces for the biggest blows later" for the ground (`docs/ep/proposals/ground-speed-view-2026-12-16.md`).

**Open `index.html` by double-click.** Nothing to install, nothing from the internet, and it keeps nothing when it is closed. It is for the team and Orb's friends by file; it is not for a public page.

It is the look target for Rendering: the rules each pattern follows are written below as numbers, and the same numbers draw the toy.

## What it shows

- **Cracks drawn by the ground itself** (step 1 of the plan). Every mark is worked out from the place on the ground, the blows that landed and the time since each. Move the view and nothing slides, stretches or floats.
- **Five kinds of ground** that break differently: pavement, dirt and soil, rock, sand, ice.
- **Three strengths of blow:** light (tier 1), strong (tier 3), biggest (tier 4).
- **Growth by the tip advancing.** A crack runs outward from the blow, each line at its own pace, and widens behind its tip. Nothing fades in.
- **Wreckage that merges, and long faults that are kept.** Blows near each other are linked by a rift, turned earth joins into one field, and a fault stays however many blows land after it.
- **Depth on healthy ground** (step 2), as a switch: seams and a pattern of a fixed real size. The seams are where the ground breaks.
- **A look at a broken outline**, as a switch: the same pieces really lifted and tipped, as carved ground would show them.

## What to try

1. Click each ground with "Strong" chosen and watch the same blow break five ways.
2. Tick "Slow motion" and press "Play it again" to watch the tips run.
3. Press "Three strengths side by side", then "A chase: four in a line", then "Two close together".
4. Untick "Depth on healthy ground" to see the flat ground the game has today.
5. Tick "Broken outline" at "Fight height" on pavement or rock.
6. Move the Turn slider: the cracks stay where they are and some now run toward you.

## What is real and what is a guess

- **From the game's data** (`data/biomes/craters.json`, and checked against it): the crater's radius (160 x the root of the energy), each ground's own radius, depth, rim and wall factors, the name of each ground's crack style, and the energies of tiers 1, 3 and 4.
- **From Art's crater look** (`docs/art/crater-look.md`): walls in rings by depth, each ring lit or shaded by which way it faces, a floor in flat stripes, earth tones.
- **From Research's survey** (`docs/research/ground-damage-techniques-2026-12-16.md`): spokes as cells in angle, rings between spokes, networks as the edges between cells, whole-number hashes, a least width that grows in place, faults walked from the rim along the grain of the land, a rift between craters.
- **My guesses, for Art, VFX and Rendering to correct:** every width, count, chance, length and speed below; every colour; the bowl's depth (22% of the radius) and rim (7%); the size of a paving slab; how a fault is walked.
- **Soil and sand have no crack style in the data** ("none"). The toy draws what I think they should show: turned earth, thrown earth and clods on soil, with the dry-earth polygons opening only from a strong blow; on sand, ripples wiped smooth, a slumped wall and thrown sand, never a crack. That is a proposal, not the data.
- **Not the game:** the ground here is a flat plane, not the globe; the camera is not the game's; there are no fighters, buildings or water; and the picture is worked out on the processor, a band at a time, so it is slow. The game would do the same sums on the graphics card.

## The rules every ground shares

- **Fixed to the ground.** A mark's place is worked out in the frame of the blow that made it, or in the ground's own frame for seams and joints. The camera is never an input, with one exception: the least width below. The toy's `sample` function answers "what is at this place at this time" with no camera at all, and the check compares it with pictures from two cameras.
- **Seams are where it breaks.** Paving joints, rock joints, dry-earth polygons and ice pressure lines are drawn faint on healthy ground (with depth on) and are the lines a blow opens. A blow also adds lines of its own, centred on itself: spokes and rings.
- **Damage** at a distance from a blow is 1 inside 0.4 radii and falls in a straight line to 0 at the blow's reach. A joint or a piece has its own fixed number from 0 to 1, and breaks when that number is under the damage there, so the same joints break every time.
- **A crack is three flat tones:** a dark throat; and, on the side whose wall faces the sun, a pale lip 40% of the crack's width. The sun is fixed to the world, so a lip does not swap sides when the view turns.
- **Pieces take the tone of their tilt.** A broken slab, a plate of rock between two spokes or a floe of ice is given one flat tone: the tone a flat piece tilted that way would have under the sun, in five hard steps. With "Broken outline" on, the same tilt is real shape.
- **The bowl is faceted.** Its slope is read once for each slice of the wall and rim (12, 16 or 20 slices by blow), or once for each paving slab, so every face is one flat tone.
- **Whole-number hashes only.** Every "own number" is a hash of the blow's seed and the line's or piece's number. No random numbers, no clock.

- Blows shown: Light (tier 1, energy 1) / Strong (tier 3, energy 4.3) / Biggest (tier 4, energy 9). Every figure below is in that order.
- Crack width at the root: 5.6 / 8.4 / 10.8 units (3 + 2.6 x root of energy). It narrows to 35% at the far end. A branch is 60% of its parent.
- Growth: a tip runs outward at 1.9 radii a second, each line 30% faster or slower and up to 0.14 s late, so no two tips keep pace. Behind the tip a line widens to its full width over 0.28 radii. Nothing fades in.
- On screen a line is never thinner than 1 pixel, widened in place. A line under 5% of a pixel (a healthy seam under 30%) is left out whole.
- Faults: 0 / 1 / 3 from a blow, 3 to 5 radii long for the strong blow and 5 to 8 for the biggest. A fault leaves the rim along the grain of the land and is walked in 90-unit steps, turning up to 17 degrees a step and easing back toward the grain. Every 5 steps it may fork (chance 0.25) at 40 degrees.
- Links: a blow whose rim is within 1.6 times the two radii of an earlier crater is joined to it by a rift, to at most 2 earlier craters.

## The rules of each ground

### Pavement

- Crater radius: 160 / 331.8 / 480 units (160 x root of energy x 1 for this ground). A fighter is 75 units tall.
- Bowl: depth 22% of the radius, rim crest 7%, wall rings 2 / 3 / 4.
- Healthy: slabs 120 by 80 units in a running bond, joints 2.2 units, one slab in 5 a second tone.
- Break (the data row says slabs_tilted): joints open out to 1.25 / 1.5 / 1.8 radii. A joint opens if its own number is under the damage there (1 at 0.4 radii, 0 at the reach); its width is the root width x (0.35 + 0.65 x damage).
- Tipped slabs: a slab tips when its own number is under the damage at its middle. Its tone is the tone of a flat slab tilted by up to 6 / 14 / 22 units across its half-length, less far out.
- Shards: a slab within 1.05 / 1.2 / 1.35 radii breaks across into pieces along up to 1 / 2 / 3 straight lines, each 0.06 s after the last. Each piece tips by itself.
- A fault is a kept line: it stays however many blows land after it. One side is drawn a step down: a shaded band 12 units wide beside the lit lip.

### Dirt and soil

- Crater radius: 160 / 331.8 / 480 units (160 x root of energy x 1 for this ground). A fighter is 75 units tall.
- Bowl: depth 22% of the radius, rim crest 7%, wall rings 2 / 3 / 4.
- Healthy: faint dry-earth polygons about 110 units across, patches of a second tone, grass tufts 5 to 10 units.
- Break (the data row says no cracks): turned earth out to 1.12 radii with a ragged edge of 9 / 12 / 15 lobes, each 0.16 radii in or out. Two fields join into one shape where their edges come within about 0.6 radii: past its edge a field counts for 1 - distance / 0.6, and the ground is turned where the fields add up to 1.
- Thrown earth: 8 / 10 / 12 wedges (6 + 2 x root of energy) from 0.95 to between 1.3 and 2.2 radii, each ending in a point. Clods 4 to 9 units lie from 0.98 to 1.9 radii, thinning outward.
- From the strong blow up, the polygons between 0.92 radii and the reach (1.25 / 1.5 / 1.8) open as cracks at half width.
- A fault is a kept line: it stays however many blows land after it. One side is drawn a step down: a shaded band 12 units wide beside the lit lip.

### Rock

- Crater radius: 144 / 298.6 / 432 units (160 x root of energy x 0.9 for this ground). A fighter is 75 units tall.
- Bowl: depth 17.6% of the radius, rim crest 4.2%, wall rings 2 / 3 / 4.
- Healthy: joints along the grain (18 degrees) about 260 units apart in runs of 700, short cross joints about 520 apart; patches of a second tone and stones 4 to 10 units.
- Break (the data row says star): 8 / 11 / 14 spokes (5 + 3 x root of energy), one in each equal slice of the circle, placed within 70% of its slice. They run from 0.35 to between 0.9 and 2 radii.
- A spoke is jagged: it steps sideways by up to 5% of the radius every 0.22 radii, in straight runs.
- Branches: a spoke forks with chance 0.35 / 0.6 / 0.85, between 45% and 75% of its length, at 20 to 35 degrees. The biggest blow forks a branch again half the time.
- A ring of straight pieces between spokes at 1.12 radii from the strong blow up, each piece there 55.00000000000001% of the time. Joints inside the reach (1.25 / 1.5 / 1.8 radii) open at 60% width.
- Heaved plates: the ground between two spokes from 0.8 to 1.45 radii takes the tone of a plate lifted by up to 6 / 16 / 28 units at its inner edge.
- A fault is a kept line: it stays however many blows land after it. One side is drawn a step down: a shaded band 12 units wide beside the lit lip.

### Sand

- Crater radius: 208 / 431.3 / 624 units (160 x root of energy x 1.3 for this ground). A fighter is 75 units tall.
- Bowl: depth 15.4% of the radius, rim crest 5.6%, wall rings 2 / 3 / 4.
- Healthy: ripples 46 units apart across the wind, a lit crest (22% of the spacing) and a shaded lee, wandering by 14 units. Far off they give way to patches.
- Break (the data row says no cracks): sand never cracks. The ripples are wiped smooth out to 1.08 radii with a scalloped edge of 10 / 13 / 16 lobes, and the wall slumps in 2 / 3 / 4 steps. Smooth patches near each other join as turned earth does on soil.
- Round the rim, out to 1.55 radii, the ripples are pushed outward by up to 0.25 radii, so they bend round the crater.
- Thrown sand: 14 / 18 / 22 pale wedges (10 + 4 x root of energy) from 1 to between 1.4 and 2.6 radii.
- A fault is a kept line: it stays however many blows land after it. One side is drawn a step down: a shaded band 12 units wide beside the lit lip. On sand a fault is only that step, with no dark crack.

### Ice

- Crater radius: 160 / 331.8 / 480 units (160 x root of energy x 1 for this ground). A fighter is 75 units tall.
- Bowl: depth 13.2% of the radius, rim crest 2.8%, wall rings 2 / 3 / 4.
- Healthy: long straight pressure lines (the edges of cells about 700 units across) and patches of a second tone.
- Break (the data row says radial_rings): 10 / 14 / 18 spokes (6 + 4 x root of energy), nearly straight, from 0.3 to between 1.2 and 2.6 radii.
- Rings: 0.6 / 0.55, 0.95 / 0.5, 0.85, 1.2 radii, each a straight piece from spoke to spoke, there 80% of the time, so the web has gaps.
- A crack is white. From 6 units wide it shows dark water down its middle. The biggest blow breaks through: the floor is open water.
- Floes: the pieces between spokes and rings from 0.45 to 1.25 radii tip by up to 3 / 8 / 14 units.
- A fault is a kept line: it stays however many blows land after it. One side is drawn a step down: a shaded band 12 units wide beside the lit lip.

## For Rendering: where each rule lives in the toy

All of it is in the `engine` block of `index.html`, in plain functions with no page in them.

| In the toy | What it is |
| :--- | :--- |
| `RULES`, `K` | Every number above, and each ground's colours and factors |
| `shade` | One point of ground to a colour: the fragment's work |
| `line` | A line's cover of a pixel: least width, the drop-out, the lip |
| `starLines` | Spokes as cells in angle, their branches, and the ring pieces between spokes |
| `voro` | Cells: the nearest point and the distance to the nearest edge |
| `plateAt` | Which broken piece a point belongs to, and its tilt |
| `frontOf`, `tipTime` | How far a line has run, and when a piece breaks |
| `walkFaults`, `walkLinks`, `nearSeg` | The kept lines: walked once on the processor when a blow lands, then looked up by place. This is the part that belongs in the damage map |
| `bowls` | The crater's shape, which the game already draws as real shape |
| `height` with carve | The "broken outline" look only |
| `sample` | The ground with no camera: what the check reads |

What a blow has to hand the drawing: its centre, radius, energy, a seed, the kind of ground and the time it landed. The kept lines and the turned-earth field are the only things that outlive the list of nearest blows.

## Rough edges and open questions

- **Hard edges crawl.** With no softening, thin lines far away flicker as the view moves. "Soften line edges by one pixel" shows the other choice. Research asked Art this question; the toy lets Art see both.
- **Cracks that run toward you.** Fixed to the ground, some cracks point at the camera after the view turns. Research asked Art and VFX whether that is acceptable; the Turn slider shows it.
- **The lip follows the sun, not the camera.** A lip lit by the camera's side would swap sides as the view turns. This is my choice for Art to rule on.
- **The broken outline is a look, not a way to build it.** It is drawn by marching each ray over the ground, which the game cannot afford. How to get it cheaply is the question Orb asked on 18 December, and it is Research's and Rendering's to answer. My guess is solid pieces placed by these same rules, standing clear of the line the fighters are on.
- **A paving slab is 120 by 80 units,** wider than a fighter is tall. Real paving is smaller; smaller slabs vanished at the game's distances.
- **The damage map is not a texture here.** Merging is worked out from the list of blows each time.
- **Not tried:** Firefox, Safari, a touch screen, a controller.

## Files

| Path | What |
| :--- | :--- |
| `index.html` | The whole toy: the rules, the drawing and the page, in one file |
| `check.mjs` | Checks the toy with no browser. `--shots <folder>` also writes pictures of each ground |
| `stills/` | Ten pictures of the page, taken in headless Chrome through the team's guarded launcher: three strengths on pavement and sand, rock, ice, two fields joined on soil, a chase linked on rock, pavement at fight height painted and with the broken outline, rock with depth off, and rock part-grown from above |

    node prototype/ground-toy/check.mjs

Run it after any change to the toy. It reads the rules above out of this page, so a number changed in the toy must be changed here too.

## Checked

- `check.mjs`: 325 rows pass. It reads the ground about 444,000 times over the growth of fifteen blows (five grounds, three strengths) and compares 4,680 places between the ground itself and two pictures of it from different cameras.
- What the rows hold: a crack outside the bowl never goes away once it is there; part-way through, the cracks reach different distances in different directions; the widest crack grows with the blow; sand never cracks and a light blow never cracks soil; a picture holds a short list of flat tones at every moment; healthy ground is one tone with depth off; a light blow throws no fault, and a fault keeps every piece after twenty more blows; two fields of turned earth join and two craters near each other are linked; the ground factors and style names equal the game's data; every rule on this page is the toy's own wording; the page loads nothing, keeps nothing and reads no clock.
- Sixteen deliberate breaks of the toy were each caught by a failing row (a ring wiping outward, marks that follow the camera, a crack that goes away, one width for every blow, a gradient, and eleven more).
- Seen in headless Chrome only, at 1400 by 900.
