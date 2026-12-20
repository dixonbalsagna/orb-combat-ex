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
- **A slide:** the trench a knocked-back body ploughs along the ground, with what each ground does beside it.
- **A power-up:** cracks spreading in pulses where a fighter stands and charges.
- **Rocks thrown up by the cracks:** the rim bursts as the bowl opens, and each crack throws pieces up as its tip passes. They fall and stay where they land.
- **A look at a broken outline**, as a switch: the same pieces really lifted and tipped, as carved ground would show them.

## What to try

1. Click each ground with "Strong" chosen and watch the same blow break five ways.
2. Tick "Slow motion" and press "Play it again" to watch the tips run. "How fast the cracks run" has three speeds, "As before", "Harder" and "Hardest"; the toy starts on "Harder". "As before" is the speed Orb played on 19 December.
3. Press "Three strengths side by side", then "A chase: four in a line", then "Two close together".
4. Untick "Depth on healthy ground" to see the flat ground the game has today.
5. Tick "Broken outline" at "Fight height" on pavement or rock.
7. Choose "A slide" and click the ground, then press "A blow, then the body slides". Try it on each ground.
8. Press "A power-up" with "Slow motion" ticked and watch the web go out in pulses.
6. Move the Turn slider: the cracks stay where they are and some now run toward you.
9. Untick "Rocks thrown up by the cracks" and play a blow again, then tick it: the same blow with and without its debris.

## What is real and what is a guess

- **From the game's data** (`data/biomes/craters.json`, and checked against it): the crater's radius (160 x the root of the energy), each ground's own radius, depth, rim and wall factors, the name of each ground's crack style, and the energies of tiers 1, 3 and 4.
- **From Art's crater look** (`docs/art/crater-look.md`): walls in rings by depth, each ring lit or shaded by which way it faces, a floor in flat stripes, earth tones.
- **From Research's survey** (`docs/research/ground-damage-techniques-2026-12-16.md`): spokes as cells in angle, rings between spokes, networks as the edges between cells, whole-number hashes, a least width that grows in place, faults walked from the rim along the grain of the land, a rift between craters.
- **My guesses, for Art, VFX and Rendering to correct:** every width, count, chance, length and speed below; every colour; the bowl's depth (22% of the radius) and rim (7%); the size of a paving slab; how a fault is walked.
- **Soil and sand:** when the toy was first built the data gave them no crack style. It now names what the toy drew (`turned_earth` and `smoothed_ripples`): turned earth, thrown earth and clods on soil, with the dry-earth polygons opening only from a strong blow; on sand, ripples wiped smooth, a slumped wall and thrown sand, never a crack. The numbers behind them are still the toy's guesses.
- **The slide** takes its half-width from the game's own rule and its spur spacing, spur angles, chances and end fan from VFX's rules for today's cracks (`docs/vfx/crack-rules-handover.md`). Its length, depth and time are the toy's guesses: in the game they come from how hard the body was sent. What soil and sand do beside a slide (thrown wedges, no cracks) is mine.
- **Orb's notes of 19 December,** after playing the toy: one crack ran off much longer than the rest, and the fastest setting still looked slow; Orb wants cracks that hit hard, with rocks and debris popping up from them. Three changes answer that. A strong blow used to throw one fault three to five radii long, far past its spokes; it now throws two short ones on opposite sides of the bowl, ending about where its longest spokes end, and the biggest blow's three are shorter and nearer each other in length. The three speeds went from 1.9, 2.8 and 3.8 radii a second to 2.8, 4.5 and 7, the bowl opens sooner and the waits before a crack starts are shorter. And the cracks throw rocks.
- **The rocks** are a look for VFX and Rendering to aim at, and every number in them is mine: how many, how big, how hard they are thrown, that the rim bursts first, that a landed rock stays. In the game I'd expect VFX's pieces to do the flying and Rendering to decide whether a landed rock is kept, since kept rocks cost something for every crater. The toy's rocks are flat two-tone shapes with a hard shadow; they never fade, in keeping with Orb's rule.
- **The power-up** differs from a blow in five ways, all mine: almost no hole, growth in pulses for as long as the fighter charges, rings on every ground that cracks, no faults or links, and a further reach for its size. In the toy it always runs to its full reach; in the game it would stop when the charge stops.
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
- A blow that lands in an older crater digs down from that crater's surface: the two depths add. Only ground standing higher than the place the blow landed is cut down level with it, and nothing is ever lifted. The new crater's wall rings are counted from the ground it landed on.
- Growth: a tip runs outward at 4.5 radii a second, each line 30% faster or slower and up to 0.09 s late, so no two tips keep pace. Behind the tip a line widens to its full width over 0.28 radii. Nothing fades in.
- On screen a line is never thinner than 1 pixel, widened in place. A line under 5% of a pixel (a healthy seam under 30%) is left out whole.
- Faults: 0 / 2 / 3 from a blow, 0.7 to 1.2 radii long for the strong blow and 1.6 to 2.4 for the biggest. A fault leaves the rim along the grain of the land and is walked in 90-unit steps, turning up to 17 degrees a step and easing back toward the grain. Every 5 steps it may fork (chance 0.25) at 40 degrees.
- A slide (the trench a knocked-back body ploughs): half-width 80 / 105.8 / 128 units (56 + 24 x root of energy, the game's own rule), length 700 / 1200 / 1800, depth 24 / 42 / 60. The body covers the length in 0.7 / 1 / 1.3 s, fast at first and slowing to a stop, and every mark beside the trench starts as the body passes it.
- The trench has a raised edge 25% of its depth high and a heap at the far end 55.00000000000001% high. Its walls take one flat tone for each 0.6 half-widths of its length.
- A power-up (cracks spreading where a fighter stands): the same radius as a blow, but only a dish 12% as deep with a rim 25% as high, so the fighter is not left in a hole. No faults and no links.
- A power-up grows in pulses for as long as the fighter charges: every 0.28 s the web runs 0.4 radii further in 0.07 s, then waits. It stops at 1.3 / 1.7 / 2.1 radii.
- Rocks thrown up by the cracks: 3 / 5 / 8 from each spoke and one for every 90 units of fault, link or spur. Each starts on its crack at the moment the tip passes, goes up at 320 to 760 units a second (a quarter harder for each step of strength) and sideways at 40 to 190, falls at 1400 units a second squared, and stays where it lands. Sizes 8 to 16 / 12 to 26 / 16 to 36 units. The rim bursts first: 8 / 14 / 24 pieces 1.5 times that size, thrown as the bowl opens (a power-up has no rim burst). Two flat tones: a lit top and a shaded foot, with a hard shadow on the ground under a piece in the air. Nothing fades.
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
- Beside a slide on this ground: two splits along the trench's edges, 0.95 to 1.25 half-widths out, in pieces 4 half-widths long with gaps up to 35% of a piece.
- A herringbone of spurs: a pair every 320 units, each spur there 85% of the time, angled 20 to 46 degrees forward and outward, 0.7 to 1.8 half-widths long, kinked once, run out in 0.12 s.
- A fan of 3 / 5 / 8 cracks where the body stopped, spread 57 degrees each side of its heading, 1.2 to 2.8 half-widths long.
- Slabs beside a slide tip, and their joints open, out to 2.4 half-widths: the damage is 1 at the trench's edge and 0 there. A tipped slab tilts 70% as far as beside a blow of the same strength.
- A power-up's web on this ground: the spokes of a blow, starting 0.3 radii out, and rings of straight pieces between them at 0.6, 1 / 0.6, 1, 1.4 / 0.6, 1, 1.4, 1.8 radii, each piece there 90% of the time. Slabs tip half as far as beside a blow and none shatter.

### Dirt and soil

- Crater radius: 160 / 331.8 / 480 units (160 x root of energy x 1 for this ground). A fighter is 75 units tall.
- Bowl: depth 22% of the radius, rim crest 7%, wall rings 2 / 3 / 4.
- Healthy: faint dry-earth polygons about 110 units across, patches of a second tone, grass tufts 5 to 10 units.
- Break (the data row says turned_earth, and soil never cracks from a light blow): turned earth out to 1.12 radii with a ragged edge of 9 / 12 / 15 lobes, each 0.16 radii in or out. Two fields join into one shape where their edges come within about 0.6 radii: past its edge a field counts for 1 - distance / 0.6, and the ground is turned where the fields add up to 1.
- Thrown earth: 8 / 10 / 12 wedges (6 + 2 x root of energy) from 0.95 to between 1.3 and 2.2 radii, each ending in a point. Clods 4 to 9 units lie from 0.98 to 1.9 radii, thinning outward.
- From the strong blow up, the polygons between 0.92 radii and the reach (1.25 / 1.5 / 1.8) open as cracks at half width.
- A fault is a kept line: it stays however many blows land after it. One side is drawn a step down: a shaded band 12 units wide beside the lit lip.
- Beside a slide on this ground there are no cracks. The spurs and the fan are wedges of thrown earth instead: a pair every 320 units, each there 70% of the time, 0.9 to 2.2 half-widths long and 0.44 half-widths wide at the root, ending in a point; and 3 / 5 / 8 at the far end.
- The earth is turned out to 1.45 half-widths from the trench's middle, with an edge that wanders 0.2 half-widths in and out, and it joins other turned earth as blows do.
- A power-up on soil: turned earth only out to 0.45 radii, and the dry-earth polygons open beyond it at any strength, out to where the pulses have reached. No thrown earth and no clods.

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
- Beside a slide on this ground: two splits along the trench's edges, 0.95 to 1.25 half-widths out, in pieces 4 half-widths long with gaps up to 35% of a piece.
- A herringbone of spurs: a pair every 320 units, each spur there 55.00000000000001% of the time, angled 20 to 46 degrees forward and outward, 0.9 to 2.2 half-widths long, kinked once, run out in 0.12 s.
- A fan of 3 / 5 / 8 cracks where the body stopped, spread 57 degrees each side of its heading, 1.2 to 2.8 half-widths long.
- A power-up's web on this ground: the spokes of a blow, starting 0.3 radii out, and rings of straight pieces between them at 0.6, 1 / 0.6, 1, 1.4 / 0.6, 1, 1.4, 1.8 radii, each piece there 90% of the time.

### Sand

- Crater radius: 208 / 431.3 / 624 units (160 x root of energy x 1.3 for this ground). A fighter is 75 units tall.
- Bowl: depth 15.4% of the radius, rim crest 5.6%, wall rings 2 / 3 / 4.
- Healthy: ripples 46 units apart across the wind, a lit crest (22% of the spacing) and a shaded lee, wandering by 14 units. Far off they give way to patches.
- Break (the data row says smoothed_ripples): sand never cracks. The ripples are wiped smooth out to 1.08 radii with a scalloped edge of 10 / 13 / 16 lobes, and the wall slumps in 2 / 3 / 4 steps. Smooth patches near each other join as turned earth does on soil.
- Round the rim, out to 1.55 radii, the ripples are pushed outward by up to 0.25 radii, so they bend round the crater.
- Thrown sand: 14 / 18 / 22 pale wedges (10 + 4 x root of energy) from 1 to between 1.4 and 2.6 radii.
- A fault is a kept line: it stays however many blows land after it. One side is drawn a step down: a shaded band 12 units wide beside the lit lip. On sand a fault is only that step, with no dark crack.
- Beside a slide on this ground there are no cracks. The spurs and the fan are wedges of thrown sand instead: a pair every 320 units, each there 60% of the time, 1.1 to 2.6 half-widths long and 0.44 half-widths wide at the root, ending in a point; and 3 / 5 / 8 at the far end.
- The ripples are wiped smooth out to 1.45 half-widths from the trench's middle and pushed outward, by up to 0.5 half-widths, from there to 2.2.
- A power-up on sand: smooth out to 0.35 radii, and beyond that the ripples are pressed into rings round the fighter, out to where the pulses have reached. No thrown sand.

### Ice

- Crater radius: 160 / 331.8 / 480 units (160 x root of energy x 1 for this ground). A fighter is 75 units tall.
- Bowl: depth 13.2% of the radius, rim crest 2.8%, wall rings 2 / 3 / 4.
- Healthy: long straight pressure lines (the edges of cells about 700 units across) and patches of a second tone.
- Break (the data row says radial_rings): 10 / 14 / 18 spokes (6 + 4 x root of energy), nearly straight, from 0.3 to between 1.2 and 2.6 radii.
- Rings: 0.6 / 0.55, 0.95 / 0.5, 0.85, 1.2 radii, each a straight piece from spoke to spoke, there 80% of the time, so the web has gaps.
- A crack is white. From 6 units wide it shows dark water down its middle. The biggest blow breaks through: the floor is open water.
- Floes: the pieces between spokes and rings from 0.45 to 1.25 radii tip by up to 3 / 8 / 14 units.
- A fault is a kept line: it stays however many blows land after it. One side is drawn a step down: a shaded band 12 units wide beside the lit lip.
- Beside a slide on this ground: two splits along the trench's edges, 0.95 to 1.25 half-widths out, in pieces 4 half-widths long with gaps up to 35% of a piece.
- A herringbone of spurs: a pair every 320 units, each spur there 70% of the time, angled 20 to 46 degrees forward and outward, 1.2 to 2.9 half-widths long, kinked once, run out in 0.12 s.
- A fan of 3 / 5 / 8 cracks where the body stopped, spread 57 degrees each side of its heading, 1.2 to 2.8 half-widths long.
- A power-up's web on this ground: the spokes of a blow, starting 0.3 radii out, and rings of straight pieces between them at 0.6, 1 / 0.6, 1, 1.4 / 0.6, 1, 1.4, 1.8 radii, each piece there 90% of the time.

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
| `stills/` | Sixteen pictures of the page (11 to 15 are slides and power-ups, 16 is two light blows inside an older crater), taken in headless Chrome through the team's guarded launcher: three strengths on pavement and sand, rock, ice, two fields joined on soil, a chase linked on rock, pavement at fight height painted and with the broken outline, rock with depth off, and rock part-grown from above |

    node prototype/ground-toy/check.mjs

Run it after any change to the toy. It reads the rules above out of this page, so a number changed in the toy must be changed here too.

## Checked

- `check.mjs`: 899 rows pass. It reads the ground about 444,000 times over the growth of fifteen blows (five grounds, three strengths), about 294,000 times beside fifteen slides and about 1,175,000 times over fifteen power-ups as they grow, and compares places between the ground itself and pictures of it from two cameras.
- What the rows hold: a crack outside the bowl never goes away once it is there; part-way through, the cracks reach different distances in different directions; the widest crack grows with the blow; sand never cracks and a light blow never cracks soil; a picture holds a short list of flat tones at every moment; healthy ground is one tone with depth off; a light blow throws no fault, and a fault keeps every piece after twenty more blows; two fields of turned earth join and two craters near each other are linked; the ground factors and style names equal the game's data; every rule on this page is the toy's own wording; the page loads nothing, keeps nothing and reads no clock.
- For a blow inside an older crater (Orb's note of 18 December): its middle is the old crater's depth there plus its own, and no place inside it is ever lifted, before or after the bowl forms. Twenty pairs, four on each ground.
- For the rocks and the stray crack (Orb's notes of 19 December): no rock is in the air before its crack reaches it; every rock rises, none goes under the ground or higher than the rule allows; each stays exactly where it lands, and landed rocks are still drawn; a harder blow throws more rock; a power-up has no rim burst; a fault stops by the rule's length, a strong blow's two leave the rim on opposite sides and end no more than a quarter past its longest spoke, and no one of the biggest blow's three can be much longer than another. 1,372 rocks from fifteen blows are each followed from crack to landing.
- For a slide the rows hold: the trench has the rule's half-width, length and depth; half-way through it is half ploughed, and once dug it never fills back; no crack runs ahead of the body or goes away; soil and sand throw wedges and never crack; a slide throws no fault and no link; pavement slabs beside it tip.
- For a power-up: the dish is the rule's share of a blow's bowl and never deeper than a quarter of a fighter's height; the web never draws back; it goes out in pulses with waits between; every ring is met in most directions; sand shows rings and no cracks; a power-up throws no fault and is never linked to a blow.
- Thirty-four deliberate breaks of the toy were each caught by a failing row (nine of them for the rocks, the fault lengths and the speeds): the sixteen of the first build (a ring wiping outward, marks that follow the camera, a crack that goes away, a gradient and the rest), one for a crater that resets the ground under it, and eight for slides and power-ups (a trench that is there at once, one that fills back, sand that cracks beside a slide, a slide with no spurs, a power-up that digs a bowl, runs out in one go, throws faults, or has no rings).
- Seen in headless Chrome only, at 1400 by 900.
