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
| `plates-side.mjs`, `check-game.mjs` | Today beside the plates, drawn and counted; the port against World's maps |
| `gen/index.mjs` | The approaches as `init(seed)` and `sample(x, y, z)` |
| `lib/render.mjs`, `lib/img.mjs`, `lib/biomes.mjs` | Maps, globes, the ring strip, the picker, the stats, the PNG writer and 5x7 font, the biome palette |
| `run.mjs`, `sheets.mjs`, `tables.mjs`, `costs.mjs` | The runs |
| `img/` | Per approach (`base`, `A`, `B`, `C`, `Cb`) and per seed: `-map.png` (equirect), `-globe.png` (centred on the fight ring's touch-down) and `-ring.png` (the 4,800 columns side on). Also `compare-s<seed>.png`, `sheet-<approach>.png`, `rings-s<seed>.png` and `legend.png` |
| `stats/` | Each approach's numbers, per seed: shares, the fight read, costs and its parameters |

The GDScript side of the speed ratio is a scratch script run once, from the Research session's scratchpad. It ran `WorldPlanet.surfAt` over the same 4,800 points as `bench-js.mjs`, best of 3. Results: 10.4 µs a column for seed 7 and 11.4 for seed 11, with checksums 2450021.215 and 25877850.853, the same as JS.
