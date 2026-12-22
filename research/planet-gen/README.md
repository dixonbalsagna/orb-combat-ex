# Planet generation prototypes

Research & Prototyping, 2026-10-23. Fast JS prototypes that compare planet-generation and biome techniques as pictures, for World. The study is [docs/research/planet-gen.md](../../docs/research/planet-gen.md), and its tables are [planet-gen-tables.md](../../docs/research/planet-gen-tables.md). Throwaway spike code: nothing outside `research/` imports it.

## Run it (Node 18 or later, no dependencies)

```
node research/planet-gen/check-base.mjs         # the toolkit reads WorldPlanet's bits: 128 of 128 golden points
node research/planet-gen/check-pure.mjs         # every approach reads the same cold, warm and fresh (300 points each)
node research/planet-gen/check-lean.mjs         # the climate's lean path gives the full path's height and biome
node research/planet-gen/bench-ring.mjs A       # per-column cost against today (median of 7 alternating pairs) and ring fingerprints
node research/planet-gen/bench-js.mjs           # today's surface in JS (the checksums match gdbench/surf_bench.gd)
node research/planet-gen/run.mjs base           # then A, B, C, Cb: pictures and stats for the six seeds (about 15 s each)
node research/planet-gen/sheets.mjs             # comparison sheets, approach sheets, ring stacks, the legend
node research/planet-gen/tables.mjs > docs/research/planet-gen-tables.md
node research/planet-gen/costs.mjs 7            # approach C's grid cost against its size
node research/planet-gen/history.mjs            # what rock follows from the plates, counted on six planets (docs/research/planet-history.md)
node research/planet-gen/history-picture.mjs    # one planet from orbit, from the air and in six craters: img/history.png
node research/planet-gen/plates-side.mjs        # today's planet beside the planet with a history, seeds 1 to 4: img/plates-side*.png (under a minute)
node research/planet-gen/plates-side.mjs numbers   # the same comparison counted on seeds 1 to 12
node research/planet-gen/plates-side.mjs all ranges     # the four again with the new ranges: img/plates-ranges*.png
node research/planet-gen/plates-side.mjs front ranges   # square on to a range, before and after: img/plates-ranges-front.png
node research/planet-gen/ranges-count.mjs       # the new ranges counted (also: parts, start, breaks)
node research/planet-gen/check-game.mjs         # gen/game.mjs against World's own maps
```

## Today's planet beside the planet with a history (22 December 2026)

**For Orb's call on switching the plates on.** Left is today's planet, right is the same seed with the plates on: from orbit, front and back, then the skyline over 15,000 units, my choice for one fight's length (about a tenth of the way round). The seeds are 1 to 4, the first four, not picked by look. The front of each globe is the side the fight starts on, and the start follows one rule on both sides.

![Seeds 1 to 4, today on the left, the plates on the right](img/plates-side.png)

Larger: [seed 1](img/plates-side-1.png), [seed 2](img/plates-side-2.png), [seed 3](img/plates-side-3.png), [seed 4](img/plates-side-4.png).

**Seed 3 looks worse with the plates on.** Its starting side is mostly empty sea, and its skyline is one lone spike. Seed 1 looks better. Seed 2 is better from orbit, but its skyline is a lone spike too. Seed 4 is close to even. That's one person's eye; the counts below are on twelve seeds.

| Mean of seeds 1 to 12 | Today | Plates on |
| :--- | ---: | ---: |
| Land | 75% | 53% |
| Sea on the side a fight starts on | 27% | 47% |
| Kinds of country on a planet (over 3% of the land) | 10 | 8 |
| Kinds of country in one fight's length | 2.9 | 2.7 |
| Fights' lengths that are over a third sea | 11% | 19% |
| Fights' lengths that are flat (under 300 units of relief) | 9% | 1% |
| Middle relief in a fight's length | 1,383 | 1,834 |
| Fights' lengths with over 4,000 units of relief | 6% | 11% |
| Of those, a lone spike (under 2,000 units wide at half its height) | 5% | 25% |

- **What gets worse:** more sea, fewer kinds of country, fewer islands and plainer coasts, and lone spikes. Spikes are about 3 in 100 fights' lengths, so two in four pictures is more than the usual share.
- **What gets better:** hardly any flat stretches, ranges that read as ranges from orbit, and no contour-like terraces across the land.
- **Dry country** is about the same on average (24% and 26% of the land), but it swings by seed. Both planets have climate belts that run too straight; seed 2 shows it.

**What the picture is.** `gen/game.mjs` is the game's ground, poles and climate in plain JavaScript. Its biomes agree with World's own maps at 91 to 93% of places, the same on both sides. Colours, bare rock, snow and the sea's steps follow the game's data and rules. On the right, rock takes Art's colours for its kind, so the purple ranges and black lava are the rock step of the plan, not the plates. The light, the haze and the cut face under the skyline are mine. There are no towns, trees, rivers, clouds or small ground detail on either side. The plates are at the settings in the data today, before World's water and climate fixes, so draw it again after those.

## A range that is a range (22 December 2026)

**A trial for World, off unless asked for.** It answers the lone spikes above, in two versions: `planet(seed, true, RANGES)` has rounded peaks and `planet(seed, true, JAGGED)` has jagged ones, in `gen/game.mjs`. With the switch off, `plates.mjs` gives the same height as before at all 240,000 places checked.

![Three ways to raise the same range](img/ranges-three.png)

Seeds 1 to 4, one to a row, square on to each planet's strongest range. **1:** the plates as they are, jagged and tall. **2:** wide with passes, rounded peaks. **3:** the same wide foot and passes with jagged peaks, and about half of the lost height back. [The rounded version from the first set's spots](img/plates-ranges.png), beside today's planet ([1](img/plates-ranges-1.png), [2](img/plates-ranges-2.png), [3](img/plates-ranges-3.png), [4](img/plates-ranges-4.png)).

| Seeds 1 to 12, 300 fights' lengths each | Today | 1: plates now | 2: rounded | 3: jagged |
| :--- | ---: | ---: | ---: | ---: |
| Over 4,000 units of relief | 6.2% | 10.7% | 5.8% | 10.0% |
| Of those, lone spikes | 4.1% | 21.9% | 5.7% | 5.3% |
| Off the top of the fight's picture, of 3,600 | 22 | 72 | 1 | 1 |
| Flat (under 300 units of relief) | 8.8% | 1.2% | 1.1% | 1.1% |
| Kinds of country in a fight's length | 2.94 | 2.69 | 2.72 | 2.74 |
| Kinds of country on a planet | 10.0 | 7.9 | 8.8 | 9.2 |
| A range's middle peak | 3,742 | 4,964 | 4,085 | 4,566 |
| Its middle width at half height | 6,000 | 3,000 | 5,550 | 5,700 |
| Ranges with a way over, within 5,000 units, that never passes 45° | 84% | 51% | 65% | 58% |

These pool all twelve seeds. The table further up averages the seeds, which is why its spike figure is 25% and this one is 21.9%.

**What it doesn't fix.** Kinds of country in a fight hardly move. A third of the rounded ranges, and four in ten of the jagged ones, still have no easy way over on foot. The one peak that leaves the picture is on seed 9, where an old range, an island arc and a new range meet. Seed 3 still starts beside an empty sea. The ground costs about 7 to 10% more to read here in JavaScript with rounded peaks and about 12% more with jagged ones; the engine's cost isn't measured.

**Corrected after the first version (43071f41b).** I said the ground had no breaks. It had steps of up to 11 units wherever one peak's stretch handed over to the next, and a few at a range's outer limit. My check only looked at steep places and missed them. Both causes are mended (steps 1 and 3 below), and `check-seams.mjs` now measures every such place: no step over a hundredth of a unit at 117,000 to 129,000 of them for each version. Mending it moved the rounded version's heights by up to 133 units at 15% of places, so its counts shifted by a hair and its pictures are redrawn. The first version also left one peak in 3,600 off the top, not none.

### 3b: separate peaks

![Option 3 on the left, 3b on the right, seeds 1 to 4](img/ranges-3b.png)

**A trial beside option 3, which is unchanged:** `planet(seed, true, JAGGED_B)`. Option 3's tops can read as a fringe of small spikes on a flat block (seeds 1 and 3). Two things cause it: nearly the whole crest is pushed up against the height limit, and the noise then nicks that flat top. 3b has fewer, larger summits standing apart on a lower ridge, and the noise stays on their sides.

| Square on to each planet's strongest range, seeds 1 to 12 | 1: plates now | 2: rounded | 3: jagged | 3b: separate |
| :--- | ---: | ---: | ---: | ---: |
| Peaks (500 units or more above the gaps beside them) | 71 | 36 | 51 | 54 |
| Small teeth (40 to 500 units) | 163 | 72 | 182 | 72 |
| Middle drop beside a peak | 1,261 | 1,368 | 1,090 | 1,668 |
| Middle spacing between peaks | 1,806 | 3,698 | 2,630 | 2,907 |

| The same counts as above | 3: jagged | 3b: separate |
| :--- | ---: | ---: |
| Over 4,000 units of relief | 10.0% | 12.6% |
| Of those, lone spikes | 5.3% | 5.5% |
| Off the top of the fight's picture, of 3,600 | 1 | 1 |
| A range's middle peak | 4,566 | 4,441 |
| Its middle width at half height | 5,700 | 5,400 |
| Ranges with a way over that never passes 45° | 58% | 55% |
| Folded range rock, of the land | 5.3% | 7.4% |

- **Better on seeds 1 and 3.** Seed 2 reads as a longer chain. On seed 4 the range is lower than option 3's, and option 3 may be the stronger picture there.
- **The spacing is wider than option 1's on seed 2** (about 3,070 units there, against 1,930). Peaks set closer than this were steeper, with fewer easy ways over and more lone spikes.
- **It is smoother.** The peaks have broad faces with few ribs. A deeper cut gave more ribs, but it ate the peaks' shoulders and left needles.
- **The ground costs about as much to read as option 3's**, some 12% more than the plates do now, in JavaScript.

The numbers are in `JAGGED_B`. What the code does that option 3 doesn't, at each `rg.peakW` in `plates.mjs`:

1. A summit is one cone with an oval foot (`cone`), as long as its stretch of the range and `peakW` of the range's width across, on a ridge `pass` high.
2. `even` raises the weaker ranges, in place of pushing everything against the limit.
3. The noise cuts a summit's sides and fades out towards its top (`tip`).
4. The height limit is worked out from the tallest the mountain could stand there (`crestEnv`) and scales the whole mountain, so it never presses a top flat. **`crestEnv` must fade to nothing at the range's outer edge** (`bump(xs / 1.2)`). Without that the ground stepped by up to 794 units, which `check-seams.mjs` caught.

### 4: separate peaks with ribs

![Options 1, 2, 3 and 4, seeds 1 to 4](img/ranges-four.png)

**3b with crags:** `planet(seed, true, RIBBED)`. 3b's summits read as smooth cones, a bit like hats in a row. Option 4 has gullies running down the faces, tall and short peaks beside each other, and a shoulder on about half of them. Options 1, 2, 3 and 3b keep their heights at all 480,000 places checked.

| Square on to each planet's strongest range, seeds 1 to 12 | 1: plates now | 2: rounded | 3: jagged | 3b: separate | 4: ribbed |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Peaks | 62 | 33 | 47 | 54 | 53 |
| Small teeth | 99 | 62 | 160 | 70 | 82 |
| Middle drop beside a peak | 1,219 | 1,197 | 1,090 | 1,668 | 1,603 |
| Middle spacing between peaks | 2,523 | 4,008 | 2,918 | 2,907 | 2,865 |

| 3,000 fights' lengths a seed | Today | 1: plates now | 2: rounded | 3: jagged | 3b: separate | 4: ribbed |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Over 4,000 units of relief | 6.0% | 9.5% | 4.5% | 8.7% | 11.7% | 11.3% |
| Of those, lone spikes | 3.6% | 23.3% | 6.6% | 5.9% | 4.5% | 5.0% |
| Off the top of the fight's picture | 0.7% | 1.6% | 0.0% | 0.0% | 0.0% | 0.0% |
| A range's middle peak | 3,605 | 4,907 | 3,996 | 4,589 | 4,363 | 4,301 |
| Its middle width at half height | 5,850 | 3,000 | 5,250 | 5,100 | 5,100 | 5,250 |
| Ranges with a way over that never passes 45° | 84% | 51% | 67% | 56% | 58% | 57% |
| Folded range rock, of the land | | 4.3% | 6.2% | 5.3% | 7.4% | 7.7% |

**Both tables replace the ones further up for comparing versions.** Two things in my earlier counts were too coarse:

- **The outline** was drawn in steps of about 30 units, which cut small false notches into steep edges. It is now stepped five times finer there. That changes options 1, 2 and 3 most (option 3's teeth go from 182 to 160) and 3b hardly (72 to 70).
- **Lone spikes** are rare, so 300 lengths a seed gave only about 25 of them, and a change of one or two points in a hundred was chance. `ranges-count.mjs more` counts ten times as many.

What the counts say, and what they don't:

- **The ribs don't make lone spikes.** Without them the same trial had 6.1%, with them 6.3%. Making the short peaks smaller all round did it, so they shrink by 15% at most.
- **Seed 4 is lifted.** Its range tops out about 2,890 units up in the picture, against 2,350 in 3b and 3,140 in option 3. Three plates meet there, and 3b averaged the ranges where they overlap, so one range's low pass pulled down the other's summit. Now the higher mountain stands.
- **On sunlit faces the ribs show less than on shaded ones.** The picture has only three tones of light. How they look in the game depends on Rendering's light.
- **The ground costs about as much to read as in options 3 and 3b:** 5 to 12% more than the plates do now, in JavaScript, and it varies that much between runs.

The numbers are in `RIBBED`. What the code does that 3b doesn't, in `plates.mjs`:

1. **Tall and short take turns** (`turn`, in the `rg.peakW` part): every other stretch of a range gets a head start in height, and the draw does the rest. A shorter peak is also a little smaller all round (`shrink`).
2. **The higher mountain stands** (`best`): where ranges overlap, the crest is a smooth maximum (fourth powers), not an average.
3. **Shoulders and gullies** (`crag`): a smaller cone part way down one side, and a noise read by direction from the top. **The gullies only cut, and never at the top or on the ridge line.** When ribs could also add height, those beside the ridge rose above it and put 106 teeth on the outline.

### What to change in `plateb.gd`

**Rounded peaks.** New numbers, for ranges between two continents only: `wide 2.6, short 0.75, seg 0.17, pass 0.35, low 0.6, stray 0.4`, and a new draw stream, 4010. Changed numbers: `rangeH` 8000 to 6400, `apron` 0.3 to 0.25, `crestLo` 0.25 to 0.7, `peakScale` 1300 to 1800, `knee` 4500 to 4000, `upCap` 9000 to 6200. `coreW` is no longer read. In `climate.json`, block `b`: `mountainAbove` 4200 to 3200 and `highlandH` 3000 to 2300, which are today's own lines.

**Jagged peaks.** The same, except: `rangeH` 11000, `crestLo` 0.15, `peakScale` 1700, `knee` 4600, `upCap` 5400, `seg` 0.16, `pass` 0.18, `low` 0.45. Four more numbers: `peakOct` 3 for these peaks, `jag` 0.45, `jagLo` 0.15, `jagW` 0.75. It also needs step 5.

The shape, in the order the code runs. The JavaScript is in `plates.mjs`, at each `rg`:

1. **Width.** For each pair, `W = 1 + (wide - 1) * tA * tB`, so `tA` and `tB` are worked out before the distance test. `xw = x / W` replaces `x` in three places: the 1.2 test, `gsum`'s bump, and the rounded end at a junction (`capRound * wr * W * xw * xw`). Arcs, trenches and rifts still use `x`. **The 1.2 test becomes 1.28**, because a peak that strays off the line reaches that far.
2. **The inland side.** The plate with the larger bias is inland and keeps the full width. On the other side, divide by `short`: `xs = xw / short`.
3. **The chain.** `t = sAlong / seg`, with one draw for each whole number of `t`. That draw gives each peak its height (`low` to 1), its place along its stretch, and how far it strays off the line. Between two peaks the crest drops to `pass`. **Use `flank(1.0771 * (2u - 1))` for the shape along the line**: `flank` reaches 0 at 1.0771, not at 1, and without the factor the ground steps at every pass.
4. **The side of a mountain.** `flank(t)` replaces `bump` for the crest: pointed at the top, easing out into the foot. The apron keeps `bump`.
5. **The teeth (jagged only).** The noise cuts the crest near its top and leaves the foot and the passes smooth. How deep it cuts follows how high the place is on its own range (`crestHi / crest`), and is whole from `jag` upward. The noise is stretched in a straight line (`jagLo`, `jagW`) instead of eased, so a crest comes to an edge. The height limit goes on the uncut mountain, and the cut comes after it, so the limit can't shave the points off.

What each part does, from taking it out (`ranges-count.mjs parts`): without the width, spikes go back to 12.9%. Without the chain, tall fights' lengths go from 5.8% to 11.4%. With the old noise cut, ranges with an easy way over fall from 65% to 47%. In the jagged version, cutting the whole crest and not only its top takes them from 58% to 49%.

**Two places to watch.** The parked `bones` patch reads a range's strength as `(apr + crest) / Pm.rangeH` (`S.rangeS`), so it follows by itself, but its check on tilted beds should be run again. `tools/schemas/biomes-plates-b.schema.json` refuses unknown keys, so the new numbers need adding there. Folded range rock then covers 6.2% of the land with rounded peaks and 5.3% with jagged ones, against 4.3% now.

### The side a fight starts on

Sea covers 46% of that side with the plates on, against 27% today. Game Design's rule (sea on a third or less of 150 body heights each way) brings it to 37%. A rule on the whole side, a third or less, brings it to 28%, and 11 of the 12 seeds have such a start. On seed 4 I found none in 400 tries, so that one waits for World's water fix.

### How much land: numbers for the water setting

With the plates on, the planet's water setting does nothing to the ground (fix B in `docs/world/planet-with-bones.md`), and `landShare` in `plates-b.json` stays at 0.6. `gen/game.mjs` now reads that file, so a change there shows here. This is what other values give, with jagged ranges, seeds 1 to 12:

| `landShare` | 0.6 (now) | 0.7 | 0.8 | 0.85 | 0.9 | Today's planet |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Land | 53% | 64% | 76% | 81% | 86% | 75% |
| Sea on the starting side, as picked now | 46% | 43% | 31% | 25% | 19% | 27% |
| The same with a third or less asked of the whole side | 27% | 22% | 15% | 17% | 16% | |
| Seeds that have such a start | 11 | 12 | 12 | 12 | 12 | |
| Fights' lengths over a third sea | 19% | 15% | 9% | 7% | 6% | 11% |
| Kinds of country in a fight's length | 2.74 | 2.83 | 2.88 | 2.90 | 2.90 | 2.94 |
| Desert and savanna, of the land | 24% | 28% | 32% | 34% | 34% | 25% |
| Lone spikes, of the tall lengths | 5.3% | 2.9% | 3.7% | 3.0% | 4.0% | 4.1% |

About 0.8 matches today's planet. More land also makes it drier, so the climate numbers want setting after this one.

## Files

| Path | What |
| :--- | :--- |
| `lib/det.mjs` | The deterministic toolkit: WorldPlanet's hash (`_fm`), value noise and fbm (the same expressions), keyed draws, the series atan, sphere helpers. It uses `sim/core/detmath.js` for sin, cos and pow |
| `gen/base.mjs` | Today's planet, ported line for line (`ground`, `_plainBiome`, `surfAt` with the ice). It is bit-identical (`check-base.mjs`) |
| `gen/climate.mjs` | **A.** The temperature and moisture table, with winds, a rain shadow and a moisture lattice |
| `gen/plates.mjs` | **B.** Plate-lite: a warped Voronoi of plates, landforms decided by relative motion, hotspot chains |
| `gen/erosion.mjs` | **C.** Erosion-lite on a cube-sphere grid: priority flood, routing, flow, implicit stream power, talus |
| `gen/poles.mjs` | The polar design as a noisy bias on the ground, in place of today's straight-edged blend; the far north always ends in sea |
| `gen/floes.mjs` | Today's floes, leads and bergs on the climate's sea ice (round 2) |
| `gen/rocks.mjs` | What rock lies at a place, from why the ground is there (`S.why`, which `plates.mjs` now keeps; its heights are unchanged) |
| `gen/game.mjs` | The game's planet as it is now (today's ground, poles and climate), and the same with the plates on: `planet(seed, plates).sample(x, y, z)` |
| `ranges-count.mjs` | The new ranges (2, 3, 3b and 4) against the plates as they are and today, on twelve seeds |
| `check-seams.mjs` | Whether the ground steps where one landform hands over to the next, for the plates as they are and all four new ranges |
| `check-walk.mjs` | Whether the ground steps anywhere along 480 walks on each of three planets, for the plates as they are and the two shapes the engine has, with planted steps it has to find |
| `plates-side.mjs`, `check-game.mjs` | Today beside the plates, drawn and counted; the port against World's maps |
| `gen/index.mjs` | The approaches as `init(seed)` and `sample(x, y, z)` |
| `lib/render.mjs`, `lib/img.mjs`, `lib/biomes.mjs` | Maps, globes, the ring strip, the picker, the stats, the PNG writer and 5x7 font, the biome palette |
| `run.mjs`, `sheets.mjs`, `tables.mjs`, `costs.mjs` | The runs |
| `img/` | Per approach (`base`, `A`, `B`, `C`, `Cb`) and per seed: `-map.png` (equirect), `-globe.png` (centred on the fight ring's touch-down) and `-ring.png` (the 4,800 columns side on). Also `compare-s<seed>.png`, `sheet-<approach>.png`, `rings-s<seed>.png` and `legend.png` |
| `stats/` | Each approach's numbers, per seed: shares, the fight read, costs and its parameters |

The GDScript side of the speed ratio is a scratch script run once, from the Research session's scratchpad. It ran `WorldPlanet.surfAt` over the same 4,800 points as `bench-js.mjs`, best of 3. Results: 10.4 µs a column for seed 7 and 11.4 for seed 11, with checksums 2450021.215 and 25877850.853, the same as JS.
