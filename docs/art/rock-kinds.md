# The eight kinds of rock

Art, 22 December 2026, for World and Rendering. The kinds are Research's ([planet-history.md](../research/planet-history.md)), in the order of `research/planet-gen/gen/rocks.mjs`. This is the look to build to. **A drawing, not the game:** the same tier 3 full hit (7.3 body heights in radius, 3 deep) in each, from the fight's own camera.

![The eight side by side](../../art/concepts/broken-ground/rock-kinds.png)

The colours and tells are data in [rock-kinds.json](../../art/concepts/broken-ground/rock-kinds.json); the drawing is `rockkinds.mjs` beside it.

| # | Rock | Base, light, dark | The one tell | Painted or built |
| :--- | :--- | :--- | :--- | :--- |
| 0 | Sea floor | teal `#47858c` `#74aaa8` `#2c5860` | Round pillows of mixed sizes under a smooth skin of mud | Painted |
| 1 | Lava field | near black `#38312e` `#5a4c45` `#1f1a19`, glow `#e2662b` | Thin wavy flows, a few glowing cracks; sharp clinker on the rim | Flows painted, spikes built |
| 2 | Rift | plum `#5e3552` `#7c4d6c` `#3c2036`, ash `#a95f4a` | Upright columns, one red band | Painted, stumps built |
| 3 | Folded range | slate blue `#546199` `#97a3cc` `#343c68` | Beds bent into waves; slabs standing round the rim | Waves painted, slabs built |
| 4 | Worn range | bronze `#a8834c` `#cfaa6c` `#6e5330` | Thin sheets all leaning one way | Painted |
| 5 | Old high ground | pink `#d0a39d` `#f1d9d2` `#7d5a5a` | No beds: huge blocks, few cracks, coarse grain, round boulders | Painted, boulders built |
| 6 | Old sea bed | cream `#e9e4bd` `#f6f2d6` `#a49d77` | Flat beds that swell and pinch out, stepping down like stairs; hardly any joints | Steps built, lines painted |
| 7 | River and desert beds | rust red `#ab4122` `#e3a45a` `#62302c` | Two tall red cliffs with a pale band and a dark band | Two big steps built, bands painted |

## How to build it

- **The pattern is a function of height and distance along the wall**, so the far wall and the cut face show the same rock. Nothing is stored per point beyond the kind.
- **These are rock colours, not surface colours.** Soil, turf, sand and snow lie over rock as they do now. The kind shows where rock shows: cliffs, deep craters, bare tops.
- **Flat tones, lit and shaded by the usual rule** (15% toward `#fff4dc`, 30% toward `#0d0f18`, nothing below L 20).
- **If only one thing can be built first,** build the colours and the painted tell. The built pieces help, they don't carry it.

## Telling them apart

- **In colour:** every pair of base tones is at least 19 apart (CIEDE2000; about 2 is the smallest difference seen side by side).
- **Without red, green or blue** (the colour-vision matrices in the style guide): at least 11.8. The closest pair is lava and rift without green; glow and waves against upright columns settle it.
- **With no colour at all:** rift, folded range and river beds are much the same grey. Only the shape tells them apart there.
- I read "the reduced palette" as these colour-vision checks. If it means something else, say so.

## What doesn't work yet

- **Old sea bed** is so pale that its steps are faint.
- **Sea floor** is drawn dry. In the game it's under water, which will tint it toward the other blues.
- The pink and the plum are brighter than real rock, on purpose: grey rock passes for concrete.

## The throw, on a folded range

The still for the first milestone ([week-plan-2026-12-22.md](../ep/week-plan-2026-12-22.md)): the end of a tier 3 skid, 5.1 wide and 1.6 deep ([the-throw.md](../combat/the-throw.md)), thin soil and plants on top. **A drawing, not the game.**

![The end of the skid on a folded range](../../art/concepts/broken-ground/throw-folded-range.png)

- **The fighter is the brightest thing** because the sky is dim, the ground muted and the body warm against cool rock. The orange is a stand-in, not a fighter's colour.
- **The waves in the cut are what says folded range.** Soil and plants hide the rock everywhere else.
- **Torn plates** lie tipped along the far edge, their beds showing.
- **Weak:** the ground in front is a flat green field, the heap where the body stopped reads as odd steps, and the plates are small beside the trench. Nothing yet shows which way the body came.
