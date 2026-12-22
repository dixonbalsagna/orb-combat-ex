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

## Under soil, plants and snow

How players will mostly meet the rock: the same tier 3 hit on three of the eight, with cover over it.

![Three rocks under cover](../../art/concepts/broken-ground/rock-covered.png)

- **The rock still reads at once,** because the cover is thin beside a hole 3 body heights deep.
- **The cover is bands by depth below the old surface,** a little uneven, painted over the rock's own pattern. Loose pieces and shrubs keep a cap of snow.
- **Weak:** the river beds' hole looks built from blocks, its two big steps being too straight. Scrub hardly shows from here.

## The throw, on a folded range

The target for the first milestone ([week-plan-2026-12-22.md](../ep/week-plan-2026-12-22.md)): a tier 3 skid 39 long ([the-throw.md](../combat/the-throw.md)). **A drawing, not the game.** He came from the left.

![The end of the skid](../../art/concepts/broken-ground/throw-folded-range.png)

![The whole skid, zoomed out](../../art/concepts/broken-ground/throw-folded-range-whole.png)

**What tells the direction,** in order of what carries it:

1. **The trench:** 6.8 wide and 2.4 deep where he touched, 3.6 and 1.1 where he stopped. Combat's sheet has one size, 5.1 by 1.6, which is the average here. Combat's and World's to agree.
2. **The heap** ahead of the stop: ground rucked up in three folds, turf on the crests, rock dragged into it.
3. **Torn plates** along the far edge, all rising the way he went, big near the touch and small near the stop.
4. **Grit** still falling behind him: solid chips, long in the way they fly.
5. **Cracks, clods and fallen plates** painted on the near ground, duller than the fighter.

**For Rendering:**

- **The waves in the cut are what says folded range.** Soil and plants hide the rock almost everywhere else.
- **A heap on the fighters' line is solid down to the old ground level,** and the near ground is laid out from that level. Laid out from the top of the heap, it breaks into steps.
- **The near ground the eye sees lies well out toward the camera** and is magnified about two and a half times, so things painted there must be small and dull.
- **The fighter stays the brightest thing:** dim sky, muted ground, warm body on cool rock. The orange is a stand-in, not a fighter's colour.

**Still weak:** at the usual size the touch point is off the picture, so direction rests on the plates, grit and heap. The near ground on the left is thin of detail when zoomed out. The plates are smooth curves and want torn ends.
