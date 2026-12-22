# How each kind of ground breaks: findings

Research, 21 December 2026. Stream 2 of `docs/ep/proposals/planet-and-ground.md`. Everything here runs on patches cut from our own generated planet (seed 7). Nothing is in the game.

**See first:** `img/skid.png` (one skid, eleven grounds), `img/all-kinds.png`, `img/climate.png`, then `img/fight.png` (rock and soil from the fight's own level camera).

## In short

- **Every ground can break its own way from one small rule each.** The shapes still tell apart with the colour removed (`img/all-kinds-grey.png`).
- **The trench a skidding body leaves says which way it went,** on every ground, from either half of it. That is by Research's eye; nobody else has tried yet.
- **Layers line up** from crater to crater and with the bands on untouched cliffs, because beds belong to the place and not to the blow (`img/layered-pair.png`, `img/ridge.png`).
- **Climate shows in the break.** The same spot, seed and blows give tipped frozen plates on a cold planet and turfed slumps on a warm one, over the same beds.
- **The same blows give the same ground in any order.** When that holds, and when it doesn't: `ORDER.md`.
- **It should be worked out once, when a blow lands, and kept.** Working it out for every pixel of every frame would be too much for a small graphics chip.

## The idea every kind shares

A blow is only a smooth depth. A kind of ground is a rule that takes the healthy ground and the total depth at a place, and says what is left.

The best rules are one small fact about the real material. For bedded rock it is this: **a block goes when the blow reaches past the block's middle; then ask the bed below.** Ledges, squared outlines, stepped walls and layers that line up all come out of that. None of them is drawn on purpose.

**Raised edges.** A fresh crater throws its edge up, taller for a harder hit. Ground that has been dug is never raised again. The edge is always made of the ground's own stuff: tipped slabs, plates, clods, a soft bank.

## The rules that stand

| Ground | The one rule | What you see | Its skid |
| :--- | :--- | :--- | :--- |
| **Bedded rock** (`layered`) | a block goes when the blow passes its middle | ledges, a squared outline, tipped slabs round the edge | stepped walls, slabs at both sides, a heap of blocks |
| **Bare rock** (`rock`) | the blow makes its own star of a few long cracks; shells peel off between them | a many-cornered hole with curved sheets, a small crushed pit | a split groove, big slabs tipped out, long cracks ahead of the stop |
| **Soil** (`column`, warm) | one torn edge under the turf, then fallen soil at 25° | a steep brown bank, a strip of slipped turf half way down the tall ones, clods at the edge, rock below if the blow gets that far | a furrow with torn banks and clods |
| **Frozen soil** (`column`, cold) | whole plates stand, tip or go | paving-like plates with ice in their sides | a groove through broken plates |
| **Permafrost** (`permafrost`) | ice-edged plates 150 units wide belong to the place; a plate goes at 0.42 of its thickness | upright walls with pale ice; in a mild climate a wide mud slump instead | plates lapped like tiles into a pile |
| **Forest floor** (`forest`) | each tree holds its patch of root mat; it tears halfway between trees | a torn mat, trees leaning, root plates on edge | trees pushed over forward, the mat rolled up at the end |
| **Mud** (`wet`) | a bank stands only as high as its strength allows, then slides in crescents tilted back | crescent slices with turf on, a pond | a smear with a bow wave and splats |
| **Sand** (`sand`) | never steeper than it can stand, 32° | soft hollow, curved benches, pale fans | a wide shallow groove, thrown wedges, one soft bank |
| **Lava** (`volcanic`) | upright columns, each snapped once | organ-pipe walls, honeycomb floor, fallen tube roofs | columns leaning forward, a jam of them at the end |
| **Sea ice** (`ice`) | plates one bending length across, in rings round the hole | a hole to dark water, plates tipped in | gouged when thick, open water when thin |
| **Street** (`city`) | flat plates between cracks; a plate goes when the cut under it is too deep to bridge | slabs with their paint on, then road base, pipes, soil | paving torn up in a strip, slabs tilted like dropped cards |

### Bedded rock, measured

`node research/planet-ground/measure.mjs`, on flat ground, ten seeds. Beds average 60 units, as World and Game Design ask.

| Blow | Radius x depth | Ledge width against bed thickness | Whole wall | Raised edge | Edge slabs lean out |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Big slam | 336 x 140 | 1.6 | 41° | 35 | 12°, steepest tenth 23° |
| Full power | 872 x 364 | 2.0 | 36° | 89 | 17°, steepest tenth 31° |

**How many ledges you cross** on a straight line up the wall, at Game Design's sizes for a full hit:

| Beds | Tier 1 (1.6 deep) | Tier 2 (2.2) | Tier 3 (3.0) | Tier 4 (4.3) |
| :--- | :--- | :--- | :--- | :--- |
| 60 units | 1.3 | 2.0 | 2.7 | 3.7 |
| 38 units | 2.3 | 2.8 | 4.5 | 6.1 |

You can count more beds than that by their colour: about 2, 3, 4 and 5 at 60 units.

- **What matters more than thickness is that two soft beds never lie together.** Before, about half the beds were hard, and a tier 1 hit could land wholly in soft ones and leave a smooth bowl. Now four in five are hard, and a soft one always has hard ones above and below. 60 units stands.

- **Force widens the ledges:** 1.6 beds for a big slam, 2.0 at full power.
- **Outline:** the hole reaches about 10% farther toward the corners of the rock's cracks than toward its sides, and it steps along the cracks. It is never a round bowl.
- **Cracks** sit 1.7 and 2.3 beds apart in their two directions, and reach 2.1 radii. So it doesn't look like brickwork, they wander, each row is cut at its own slant, two blocks in five are joined to a neighbour, nearly half never open, and the open ones are 1 to 2 units wide.
- **The hole is narrower and deeper than soil's** (0.7 and 1.33 times), as Game Design asks. In the old wide, shallow hole 60-unit beds looked thin.

### The skid's trench

One record: where it starts, which way, how long, how wide, how deep. Sizes by tier are Game Design's.

| Part | Rule |
| :--- | :--- |
| Start | a clean scoop 1.9 times as wide as the trench, hardly any loose stuff |
| Floor | deepest just past the scoop, up to 42% of that at the end, two thirds as wide; straight scrape lines |
| Sides | raised in wedges about 4 body heights long, leaning outward and forward, each lifting toward its front, with a split between |
| End | blunt: a heap 0.8 times the depth, then a fan of pieces that thins and shrinks |
| Loose pieces | 1 in 10 places at the start, 7 in 10 at the end, and bigger |

On ice there is no heap, so cracks show the stop: a burst of them fans out ahead. A sheet opens to water when it is thinner than about a third of the skid's depth.

### Ordinary ground: soil over bedded rock

The rock below is the rule above. It only feels what is left of the blow once it is through the soil. So a small hit shows soil, a second in the same place shows slabs and a third opens the beds (`img/ridge.png`, bottom row).
- **Warm:** one steep torn edge, three eighths of the hole's depth and at most 112 units (1.5 body heights), standing at about 70°. Over 60 units it breaks in two, with a strip of slipped turf about 75 wide between. Below it, fallen soil at 25° easing to the floor. Sizes are Game Design's (1.4), the idea is Art's: from the level camera a smooth soil slope reads as stripes, not as a hole.
- **Cold:** many-sided plates 1.25 times as wide as the soil is deep. They stand, tip or go.

### Water

- A hole holds water up to the water table or its lowest lip, whichever is lower. Holes that run into each other share the lowest level.
- **A river leaves its bed** (`lib/river.mjs`, `img/river.png`) when a blow opens it and the lowest lip is below the river. The old bed runs dry but for pools. Of 576 trenches tried across one river, 123 let it out.
- No raised edge forms in a river bed.

### Later: a hillside letting go

`lib/slide.mjs`, `img/slide.png`. Built before the plan said Orb meant the skid. It works and passes the checks, so it is kept for later.

## What it costs

**How to make it fit a fight is in [BUDGET.md](BUDGET.md):** work out a few hundred flat pieces on the smooth bowl, not every point. The numbers below are the full cost, point by point.

`node research/planet-ground/cost.mjs`. Simple steps for one point of ground, over a patch with four overlapping blows:

| Ground | Average | Worst point |
| :--- | ---: | ---: |
| Bedded rock | 1,800 | 9,300 |
| Sea ice | 1,800 | 2,800 |
| Sand | 2,000 | 2,900 |
| Permafrost | 2,300 | 4,600 |
| Mud | 2,500 | 4,600 |
| Bare rock | 2,500 | 6,600 |
| Forest floor | 2,600 | 5,900 |
| Street | 3,500 | 20,100 |
| Soil over bedded rock | 3,900 | 24,000 |
| Lava | 4,300 | 20,700 |

- **Raised edges and skids roughly doubled the cost** of the street and the soil, and added half again to bedded rock. The worst points are where many edges overlap. Nearly all of it is smooth noise, at about 90 steps a read, so cheaper noise is the first saving.

- **Keep the answer** in a tile of heights and materials. A big slam's patch, 2,400 units across, read every 4 units, is 360,000 points.
- In plain JavaScript, on one core of a shared machine, that patch took 0.5 to 1.1 seconds by kind (`precision.mjs`). A rough figure, and too slow for the moment of a hit: it has to be spread over time or done on the graphics chip.
- **Rounding hardly matters.** Reading a place 0.01 units off, as a graphics chip might, changed the ground by more than 1 unit at no more than 3 points in 10,000.
- **The fight needs only a few points:** the ground under each foot, and World's ring of fixed points for each blow.
- **Mesh** (`img/mesh.png`): 8-unit cells keep nearly everything and 16 is fine. At 32, today's finest, ledges soften but slabs still read, if the colour comes from the rule and not from the mesh's corners.
- Nobody has measured any of this on the game's own renderer.

## What failed

- **"Which blow is nearest?" as a question.** A later blow changes the answer. Use the sum, or the most any blow asks for.
- **Cracks deeper than their own block.** When a later blow took the block, the ground left was higher than the crack had been. Cure: no crack or pit goes below the bottom of its own piece.
- **A smooth raised ring.** It read as a doughnut. Blocks that tip one by one read as broken ground.
- **Soil's raised edge as flat tiles.** It looked like crazy paving. Small domed clods in tongues, with whole turf farther out, fixed it.
- **Raised edges on ground that had slid, or in a river's bed.** They lifted dug ground by up to 41 units until both were ruled out.
- **Half the beds soft.** A small hit left a smooth bowl in rock. Four in five hard, never two soft together, fixed it.
- **Neighbouring beds in nearly the same colour.** From the fight's camera they ran together into one block. Neighbours now never share a tone.
- **Beds bent all the way down under a raised edge.** The cut face showed a hump at every depth, and flattening them lower down still left one. The raised edge is thrown stone lying on the old ground, so the beds under it now never move. Soil, forest, mud and the street follow the same rule.
- **Thrown stone drawn in rows.** It read as a brick wall. Uneven slabs leaning outward, with no lines between, read as rubble.
- **Soil as a bowl with turfed steps.** Fine from above, only stripes from the level camera. The torn edge replaced it.
- **Thin beds in a shallow hole.** 25-unit beds looked like contour lines on a map.
- **Water with one level per hole.** It stood above its own lip on a slope and ended in a straight wall where two holes met.
- **Turf left in square patches,** because it was drawn cell by cell. Smooth noise fixed it.
- Each kind's own failures are in `notes/`.

## The ten rules to port first

1. A blow is a depth, blows add up, and the ground is worked out from the total.
2. In bedded rock a block goes when the blow passes its middle; then ask the bed below.
3. Beds belong to the place: height plus a gentle warp, about 60 units on average, never two soft ones together, one thin strongly coloured seam.
4. A skid is one record with two different ends.
5. A fresh crater throws its edge up in broken pieces, lying on the old ground. The layers under it run straight through, and dug ground is never raised.
6. No crack or pit goes below the bottom of its own piece.
7. Rock feels only what is left of the blow once it is through the soil.
8. Warm soil gets one torn edge and then a slope; frozen soil goes in whole plates.
9. A hole holds water up to its lowest lip; joined holes share a level.
10. Paint belongs to the slab it is on, and sand is never steeper than it can stand.

## Where this meets other pages

- **Numbers for World's 24 materials** are in `rules/materials.json`.
- **Between World's lattice points:** its contract says nothing reads the noise between the 128-unit nodes. A block is about 100 units wide, so the shape of the break has to. What that means for what the match reads is below.
- **What you see against what the match reads** (`node research/planet-ground/reads.mjs`; the EP's limit is a quarter of a body, 19 units). Shares of the hole in bedded rock that differ by more than that:

| The match reads | Full hit, tier 1 | Full hit, tier 4 |
| :--- | :--- | :--- |
| plain ledges: same beds and cut, no blocks | 30% of the hole, usually by one whole bed (60 to 70 units) | 28%, the same |
| the block rule itself, without cracks, sag or tipping | 3% | 5% |

  - So plain ledges can't meet the limit, because a block stands or goes whole. A block's edge sits up to about 42 units sideways from where the plain ledge has it, in nine places out of ten.
  - **Ruled by the EP:** the match reads the block rule through one small grid, made from the blow's record, and the picture reads the same grid. Sizes and costs are in [BUDGET.md](BUDGET.md); the rule is `read` in `kinds/layered.mjs`. What stays different is cracks (9 units deep, under the limit) and, at a few edges, sagging blocks.
  - **Loose and tipped slabs, a picture rule** (`W.stand` in `lib/world.mjs`). On the fighters' line and in front of it, nothing stands more than a quarter of a body above what the match reads. Behind it, the limit grows by 0.6 units for each unit back. Each slab gets one answer, from its nearest corner, so it sinks as a whole when the line turns toward it. `reads.mjs` checks this in bedded rock: 259,200 places, none over. Soil asks the same limit. Other kinds are only trimmed point by point, which is not yet checked.
  - Without a line set there is no limit: tipped slabs in the raised edge then stand up to 56 units above the match's height at tier 4, and two loose slabs in three are over 19 units tall.
- **Fields the contract lacks** are listed at the top of `rules/materials.json`.
- **Real sizes against ours** (`node research/planet-ground/sizes.mjs`) for a full hit at tier 4:

| Ground | The lab digs, radius x depth | Game Design wants | To get there, multiply by |
| :--- | :--- | :--- | :--- |
| Bedded rock | 636 x 316 | 765 x 323 | 1.2 x 1.0 |
| Bare rock | 753 x 308 | 765 x 323 | as it is |
| Soil | 979 x 284 | 990 x 293 | as it is |
| Forest floor | 972 x 255 | 990 x 293 | 1.0 x 1.15 |
| Sand | 951 x 135 | 1,260 x 180 | 1.3 x 1.35 |
| Mud (marsh) | 1,458 x 135 | 878 x 113 | 0.6 x 0.85 |
| Permafrost, cold | 1,054 x 267 | 825 x 338 | 0.8 x 1.25 |
| Lava | 1,006 x 265 | 825 x 315 | 0.8 x 1.2 |
| Street | 965 x 240 | 930 x 330 | 0.95 x 1.4 |
| Sea ice | 842, opens to water | 1,095 x 143 | 1.3 wide |

The radius is measured where the wall reaches an eighth of the depth, so it reads a little short of the outermost lip. The factors are one line per kind (`hole`, read by `lib/world.mjs`). Only bedded rock's and soil's are switched on, because Game Design's sizes are a proposal until Orb has seen the toy.

## Papers

Read as search summaries and abstracts, not in full, unless a note says otherwise. Each kind's own list is in `notes/`. No text, figure or code was copied.

- C. A. Tang and others, *Fracture Spacing in Layered Materials: A New Explanation Based on Two-Dimensional Failure Process Modeling*, American Journal of Science, 2008. New cracks stop forming once their spacing reaches a certain share of the layer's thickness.
- E. M. Shoemaker, *Impact Mechanics at Meteor Crater, Arizona*, US Geological Survey Open-File Report 59-108, 1959; and A. L. Gullikson, T. A. Gaither and J. J. Hagerty, *Characterizing Meteor Crater Impact Melts Through Geochemistry and Textural Analysis*, US Geological Survey Open-File Report 2024-1062. The crater is squarish because two sets of upright cracks cross under it. Ours is about twice as square.
- N. C. Prieur, T. Rolf, K. Wünnemann and S. C. Werner, *Formation of Simple Impact Craters in Layered Targets: Implications for Lunar Crater Morphology and Regolith Thickness*, Journal of Geophysical Research: Planets, 2018. Loose ground over something stronger gives a hole within a hole.
- J. Corominas, *The angle of reach as a mobility index for small and large landslides*, Canadian Geotechnical Journal, 1996. Bigger slides run farther for their height.
- R. Slingerland and N. D. Smith, *River Avulsions and Their Deposits*, Annual Review of Earth and Planetary Sciences, 2004. What makes a river switch course is still not settled. Ours needs a lip 6 units lower.

**Not from a paper:** the raised edge's height (Game Design's numbers), the skid's sides and heap (Game Design's and Art's pages), and every exaggeration.
