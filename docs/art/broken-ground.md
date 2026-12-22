# Broken ground: how each kind should look (Art, 2026-12-21)

Brief: the EP's, stream 5 of `docs/ep/proposals/planet-and-ground.md`. For Orb first, then Rendering and VFX. It builds on `cel-shading-look.md`, `ground-depth.md`, `crater-wall-bands.md` and `crack-tones.md`. **Drawn by script, not yet seen in the engine.**

Sheets: `art/concepts/broken-ground/<kind>.png` and `.svg`. Rebuild in that folder with `node build.mjs <kind>` (add `first`, `trench` or `wide` for those pictures) and `node beam.mjs <kind>`. Every sheet shows healthy, scuffed, broken and wrecked side by side; a cut-away with a big and a small crater; a colour test; and one wrecked spot close, at fight distance and from high above.

## The kinds, and how each breaks

| Kind (`<kind>` in file names) | Its own way of breaking | The seam that lines up | Also drawn |
|---|---|---|---|
| layered rock (`rock`) | many-cornered hole, a ledge on each hard bed, rim slabs tipped out | rust iron seam `#a2591f` | first, trench, beam, wide |
| city paving (`paving`) | straight breaks: road plates tipped up with their paint on, kerbs out in lengths, lines stopping at the drop | tan gravel `#b29c72` | first |
| desert sand (`sand`) | soft slumped cone, slid sand on the walls, no cracks, ripples shaken flat | iron seam in the sandstone, deep down | first, trench, beam |
| ice and snow (`ice`) | ice: nine straight sides, thin plates, spoke and ring cracks, dark water. Snow: a deep soft hole and a ring of powder | blue-grey dust band | first, trench, beam |
| forest floor (`forest`) | ragged tear in dark loam, litter flung in rays, roots in the wall, trunks down like spokes | ochre clay `#a8842e` | first |
| wet lowland (`wetland`) | slack flooded holes, sagging lips, the river falling in; mud never cracks | blue-grey clay | first |
| volcanic (`volcanic`) | six-sided crust plates, basalt columns in the wall, a few thin still orange lines | rust scoria `#8d5540` | |
| layered cliff (`cliff`) | the face chips, notches, then bites to the foot; **the slope that let go** is here | iron seam, as rock | the slide, big (`slope.png`, `node slope.mjs`) |
| plains soil (`soil`) | round bowl with a torn collar of turf | none: soil has no beds to line up, the rock under it does | trench, beam |

## One style (every kind)

A fighter is 75 units tall (one body height).

- **Flat tones only.** Hard edges; no gradient, blur, fade or dissolve. A surface is one base tone with up to three patch tones; a dug layer is one tone, turned lighter (15% toward `#fff4dc`) or darker (30% toward `#0d0f18`) by the way it faces.
- **Bands per layer: one.** Beds are level by height, so two craters on one hill line up.
- **Never black.** Dug walls and floor: L\* 20 or more. Crack throats: L\* 22 or more, a clear step above a fighter's outline.
- **The rim stands on both sides:** a lit line along its top, and on the near side a shadow line at its foot.
- **A fresh crater has a raised rim** of thrown-up ground, taller for a harder hit (the `rim` value in `data/biomes/craters.json`). **Inside an older crater the old floor is the base:** a new blow digs down, raises no rim in the old bowl and never fills the low side of a slope.
- **Each kind breaks in its own shape,** not the same bowl recoloured (the table above).
- **Lines are for loose things.** Pieces get a thin line in their own darkest tone (2 px when the piece is over 60 px across, then 1.4, 0.8, none under 9 px). Flat ground has no lines. Only fighters get the thick near-black line.
- **Three sizes of piece,** 1 : 0.6 : 0.35, few large and many small. Nothing under 0.15 of a body height.

| State | Largest piece (body heights) | Crack width (units) | Depth |
|---|---|---|---|
| Healthy | ground cover only | none | none |
| Scuffed | 0.2 | 3 | none: paint only |
| Broken | 0.7 | 8 | a shallow bowl |
| Wrecked | 1.2 | 16 | deep bowls, the newest cutting the old |

**Crack width against distance.** A crack keeps its real width and is measured on screen: 2 px or more, drawn as a throat with a lit lip; 1 to 2 px, one line in the half-way seam tone; under 1 px, not drawn.

**What changes with distance.** Nothing changes shape. Ground cells double in size when they would fall under 10 px; cracks and small pieces drop out by the rules above; haze comes in flat steps.

## Material colours

One tone for each of World's 24 materials (`planet-with-bones.md` 1.3) is in `art/concepts/broken-ground/materials.json`, for the `colour` keys. Lit is 15% toward `#fff4dc`, shade 30% toward `#0d0f18`. Where a biome has its own ground or subsoil, it wins for turf, soil and water.

**Beds tell apart by light and dark and stay close in hue; one seam is the only strong colour.** Uneven beds: one thick, two thin, never the same order twice in one hole. No near-white ledges: a ledge top is its bed 17% lighter, and stays below pale skin.

| Bed rock | Tone | L\* |
|---|---|---|
| limestone | `#a79d88` | 65 |
| granite | `#a39a8b` | 64 |
| sandstone | `#94836d` | 56 |
| tuff | `#8b8269` | 54 |
| schist | `#6c7266` | 47 |
| shale | `#655d55` | 40 |
| basalt | `#453f42` | 27 |
| **iron seam** (the signature, in sandstone country) | `#a2591f` | 46 |

**Ledges sit on hard beds** (limestone, sandstone, granite) at the same depth in every crater.

## The trench a skidding body leaves

A body comes in low and stops. It must read which way it went, from any distance.

| Part | Rule |
|---|---|
| start | a flat scrape, no depth |
| cut | deepens and widens over the first half of the path |
| edges | raised, lit along the top; rock tips flat slabs outward, turf rolls back clods, both trailing the way it went |
| walls | the same beds at the same heights as any crater there |
| floor | long streaks along the path |
| end | blunt: a heap taller than the edges, biggest pieces half buried, then a fan ahead, smaller the farther it flew |
| rock | stepped walls (a ledge along each side), broken outline |
| turf | a smooth furrow, dug no deeper than the soil |

## The game's own crater shape

At the top form the game digs 13 body heights in radius by 2.6 deep ([picture](../../art/concepts/broken-ground/rock-wide.png)). **The beds and ledges still read**, so it need not be dug deeper for them. But ledge tops take most of what is seen, as three even pale rings that look built, like a quarry: in that shape the ledges should be broken by slumps of rubble, not run right round.

## The fighters against it

Each sheet tests four plain stand-ins in the fighters' colours against every large wrecked tone, as CIEDE2000; 15 or more passes, the rule `data/art/biomes.json` already uses for bodies. A stand-in's number is the better of its two colours at the worst tone. Skin and pale hair are tested against the same tones. The stand-ins are not the fighters' designs.

| Kind | teal | violet | olive | plum | pale skin | olive skin | warm skin | deep skin | pale hair |
|---|---|---|---|---|---|---|---|---|---|
| rock | 27 | 35 | 25 | 17 | 13 | 10 | 13 | 9 | 10 |
| paving | 29 | 27 | 27 | 16 | 13 | 8 | 14 | 10 | 17 |
| sand | 28 | 33 | 26 | 20 | 12 | 7 | 10 | 9 | 14 |
| ice and snow | 24 | 29 | 35 | 24 | 19 | 25 | 31 | 27 | 7 |
| forest | 34 | 34 | 29 | 25 | 21 | 13 | 16 | 8 | 27 |
| wet lowland | 26 | 34 | 23 | 18 | 16 | 11 | 16 | 14 | 18 |
| volcanic | 33 | 26 | 34 | 16 | 27 | 22 | 17 | 3 | 30 |
| cliff | 27 | 35 | 25 | 17 | 13 | 10 | 13 | 9 | 10 |
| soil | 29 | 35 | 28 | 19 | 24 | 17 | 20 | 10 | 25 |

- **All four colours pass on every kind.** Plum and olive often pass on one of their two colours only, so those trims must stay large.
- **Skin and pale hair often do not pass.** A head or bare arm is carried by the dark outline, not by colour, so **the outline must never be thinned away.** The weakest: deep skin on volcanic ground, pale hair on snow, olive skin on sand.

## For Rendering and VFX

- Tones per layer are on each sheet; where a biome has its own, the formula wins over the hex.
- Pieces that settle must match the ones the sheet leaves lying: same shape, tone and three sizes.
- **The picture to aim at first** is `rock-first.png`: a big crater in layered rock beside an older one, close and from high above, with a rust seam at the same height in both. Ledges sit on the hard beds at the same depth in every crater, so they line up.

## Not done

No kind has been drawn by the game's shader, checked for flashing or judged in motion. Paving, forest, wet lowland, volcanic and cliff have no skid trench or beam cut yet.

**The slope that lets go:** the slid ground drops to under half its height, so the rock behind shows where it was; a turf lip marks the break; the spoil lies forward in a low tongue with rafts of turf and their trees, blocks in three sizes, one tree flat. Trees above the break are gone; those beside it lean.
