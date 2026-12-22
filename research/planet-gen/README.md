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

**A trial for World, off unless asked for.** It answers the lone spikes above: `planet(seed, true, RANGES)` in `gen/game.mjs`. With the switch off, `plates.mjs` gives the same height as the committed version at all 60,000 places checked.

![Square on to each planet's strongest range: the plates as they are, then the new ranges](img/plates-ranges-front.png)

Seeds 1 to 4, square on to each planet's strongest range: the plates as they are on the left, the new ranges on the right. [The four planets again](img/plates-ranges.png), today's on the left and the new ranges on the right, from the same spots as the first set ([1](img/plates-ranges-1.png), [2](img/plates-ranges-2.png), [3](img/plates-ranges-3.png), [4](img/plates-ranges-4.png)).

| Seeds 1 to 12, 300 fights' lengths each | Today | Plates now | New ranges |
| :--- | ---: | ---: | ---: |
| Over 4,000 units of relief | 6.2% | 10.7% | 5.9% |
| Of those, lone spikes | 4.1% | 21.9% | 5.6% |
| Off the top of the fight's picture | 0.6% | 2.0% | 0% |
| Flat (under 300 units of relief) | 8.8% | 1.2% | 1.1% |
| Kinds of country in a fight's length | 2.94 | 2.69 | 2.72 |
| Kinds of country on a planet | 10.0 | 7.9 | 8.8 |
| A range's middle peak | 3,742 | 4,964 | 4,104 |
| Its middle width at half height | 6,000 | 3,000 | 5,550 |
| Ranges with a way over, within 5,000 units, that never passes 45° | 84% | 51% | 66% |

These pool all twelve seeds. The table further up averages the seeds, which is why its spike figure is 25% and this one is 21.9%.

**What it doesn't fix.** Kinds of country in a fight hardly move. A third of ranges still have no easy way over on foot. Seed 4's range is short and still looks blunt. Seed 3 still starts beside an empty sea. The ground costs about 8% more to read here in JavaScript; the engine's cost isn't measured.

### What to change in `plateb.gd`

New numbers, for ranges between two continents only: `wide 2.6, short 0.75, seg 0.17, pass 0.35, low 0.6, stray 0.4`, and a new draw stream, 4010. Changed numbers: `rangeH` 8000 to 6400, `apron` 0.3 to 0.25, `crestLo` 0.25 to 0.7, `peakScale` 1300 to 1800, `knee` 4500 to 4000, `upCap` 9000 to 6200. `coreW` is no longer read. In `climate.json`, block `b`: `mountainAbove` 4200 to 3200 and `highlandH` 3000 to 2300, which are today's own lines.

The shape, in the order the code runs. The JavaScript is in `plates.mjs`, at each `rg`:

1. **Width.** For each pair, `W = 1 + (wide - 1) * tA * tB`, so `tA` and `tB` are worked out before the distance test. `xw = x / W` replaces `x` in three places: the 1.2 test, `gsum`'s bump, and the rounded end at a junction (`capRound * wr * W * xw * xw`). Arcs, trenches and rifts still use `x`.
2. **The inland side.** The plate with the larger bias is inland and keeps the full width. On the other side, divide by `short`: `xs = xw / short`.
3. **The chain.** `t = sAlong / seg`, with one draw for each whole number of `t`. That draw gives each peak its height (`low` to 1), its place along its stretch, and how far it strays off the line. Between two peaks the crest drops to `pass`.
4. **The side of a mountain.** `flank(t)` replaces `bump` for the crest: pointed at the top, easing out into the foot. The apron keeps `bump`.

What each part does, from taking it out (`ranges-count.mjs parts`): without the width, spikes go back to 13.9%. Without the chain, tall fights' lengths go from 5.9% to 11.4%. With the old noise cut, ranges with an easy way over fall from 66% to 46%.

**Two places to watch.** The parked `bones` patch reads a range's strength as `(apr + crest) / Pm.rangeH` (`S.rangeS`), so it follows by itself, but its check on tilted beds should be run again. `tools/schemas/biomes-plates-b.schema.json` refuses unknown keys, so the new numbers need adding there. Folded range rock then covers 6.3% of the land, against 4.3% now.

### The side a fight starts on

Sea covers 46% of that side with the plates on, against 27% today. Game Design's rule (sea on a third or less of 150 body heights each way) brings it to 37%. A rule on the whole side, a third or less, brings it to 28%, and 11 of the 12 seeds have such a start. On seed 4 I found none in 400 tries, so that one waits for World's water fix.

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
| `ranges-count.mjs` | The new ranges against the plates as they are and today, on twelve seeds |
| `plates-side.mjs`, `check-game.mjs` | Today beside the plates, drawn and counted; the port against World's maps |
| `gen/index.mjs` | The approaches as `init(seed)` and `sample(x, y, z)` |
| `lib/render.mjs`, `lib/img.mjs`, `lib/biomes.mjs` | Maps, globes, the ring strip, the picker, the stats, the PNG writer and 5x7 font, the biome palette |
| `run.mjs`, `sheets.mjs`, `tables.mjs`, `costs.mjs` | The runs |
| `img/` | Per approach (`base`, `A`, `B`, `C`, `Cb`) and per seed: `-map.png` (equirect), `-globe.png` (centred on the fight ring's touch-down) and `-ring.png` (the 4,800 columns side on). Also `compare-s<seed>.png`, `sheet-<approach>.png`, `rings-s<seed>.png` and `legend.png` |
| `stats/` | Each approach's numbers, per seed: shares, the fight read, costs and its parameters |

The GDScript side of the speed ratio is a scratch script run once, from the Research session's scratchpad. It ran `WorldPlanet.surfAt` over the same 4,800 points as `bench-js.mjs`, best of 3. Results: 10.4 µs a column for seed 7 and 11.4 for seed 11, with checksums 2450021.215 and 25877850.853, the same as JS.
