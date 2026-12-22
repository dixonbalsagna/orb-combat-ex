# Forest floor: how it breaks

**1. The rule.** Every tree holds its own patch of the root mat, and the mat behaves like cloth. It sags where the blow takes the soil from under it, tears first along the lines halfway between two trees, and holds longest close to a trunk. A tree whose footing is gone falls and takes its patch with it, so the edge of the hole is a row of bites and tongues set by the trees, never the round line of the blow.

**The raised edge** is the mat itself, pushed up and folded back with its roots showing. Each tree's patch folds as one flap, split from the next along the line between them. Trunks hold their patch highest. Where a tree fell, its root plate stands on edge instead of a flap.
**A skid** rolls the mat up ahead of the body. Trees and saplings on both sides go over forward, so any one of them tells you the way it went.

Pictures: `forest-skid` (whole, each half alone, from above), `forest-pair`, `forest-blows`, `forest-full`, `forest-close` (four close-ups), `forest-wetdry` (the same blows on a dry and a wet floor).

**2. What each blow leaves.** 1 unit is about 2.4 cm; R is the blow's radius.

| Blow | Outline | Wall | Pieces | Tears | What the layers show | Water afterwards |
|---|---|---|---|---|---|---|
| Stomp (R 80) | a dent; the litter is blown off the middle | none, the mat springs back a quarter | almost none | one curved tear on one side, mat deep (20 units) | roots only | none |
| Slam (R 232) | a few big bites, no two alike; torn edge mostly between 0.5 and 1.05 R | a small cliff, usually 20 units, one in ten over 35 | a few plates on edge (2 in the picture), sods at the foot of the wall | a handful of wide ones (5 in the picture), none past 1.9 R | dark topsoil on the wall, pale subsoil on the floor | a small pool if wet |
| Big slam (R 480) | scalloped, torn edge at 0.66 to 1.06 R | cliff mostly 10 to 50 units, then a soft slope | a ring of root plates on edge with the trunks lying outward; 4 in 10 lost trees lie in the hole | a net of tears along the lines between trees, spaced one tree apart (240 units, 6 times the depth of the topsoil) | roots, topsoil streaks, subsoil, first stones | a flat pool in the lowest corner |
| Thrown body | a scraped strip that narrows; the trees nibble its sides | one mat thick, 16 units | the mat rolled up in front like a carpet: 3 rolls, 44, 31 and 18 units high | few | topsoil, subsoil only where it landed | pool where it landed |
| Trench | long and ragged, wider between trees | steep | cut root ends stick out every 9 units like a fringe; two thirds of the trees in its path and a quarter of those just beside it fall in across it | short, at the edge | all layers down to subsoil | pool at the low end |
| Beam | clean edge, no tongues | steepest, black | burnt stumps, no logs | none | ash, then char, then unburnt; five burnt-out root channels round each stump | pool if wet |
| **Skid** (tier 2: R 139, 1,350 long) | a clean scoop, then a trench that narrows from 246 to 156 units | one mat, then soil; cut roots hang in a fringe swept forward | edge flaps thrown out and forward, longer toward the end; up to 5 logs jammed on the roll; a fan of sods past it, thinning out | wedge splits leaning forward every 300 units or so | subsoil and stones at the start, topsoil near the end; straight scrape lines 4 units deep | a small pool past the scoop if wet |
| Full power (R 1,245) | torn edge at 0.82 to 1.05 R, bites are small beside it | cliff of 20 to 42 units | plates and logs out to 1.4 R, blocks of rock on the floor | out to 1.9 R, never more than 1,400 units | all five layers, down to solid rock | pool |

**Raised edges, in units (a fighter is 75):** slam 19, big slam 38 (one place in ten over 52), full power 83. Flaps fold back up to 0.3 R, never more than 120. A stomp, a thrown body, a trench and a beam raise no ground (the rolls in front of a body are loose pieces).
**Skids by tier:** deepest 80, 110, 140, 186; side edges 36, 48, 59, 88; the roll at the end 53, 80, 103, 145. The roll is 0.8 of the depth dug. Game Design's page says about half; I kept it tall because it is what you see from high above (`rollH` in the rules).

Layers follow the surface, so they line up from hole to hole by depth: litter 4, root mat 11 (33 under a trunk), dark topsoil to 40, pale subsoil to 88, broken rock to 210, then solid rock.
Trees going down: 60 in 100 at the lip, 33 at 1.2 R, 5 at 1.4 R. Past that they only lean, less and less, to about 2 R.
**Dry floor:** edges more ragged, more tears, more loose sods, fire runs 2.6 R past the edge with a glowing front. **Wet floor:** the ground outside slides in as up to three steps with the mat still on it, bending round the trees; pits under the plates fill up; fire runs only 0.7 R.

**3. Real numbers used.** I had the first paper's page read to me by a tool, and saw only search summaries of the rest. No text was copied, and no code came from anywhere else.
- "Root-Soil Plate Characteristics of Silver Birch on Wet and Dry Mineral Soils in Latvia", V. Samariks, N. Istenais, A. Seipulis, O. Miezite, O. Krisans, A. Jansons, Forests 12, 2021: plate radius 1.05 m on dry soil, 1.48 m on wet, 0.52 m deep. Ours: 1.4 to 1.9 m and 0.8 m deep, so about 1.3 times wider and 1.5 times deeper. The wet to dry ratio is the real one.
- "Vertical pit-mounds distribution of uprooted Norway spruce: field evidence in the upper mountain belt", Zadrozny, Halecki, Gasiorek, Nicia, Lamorski, iForest 10, 2017: pits 0.95 m deep after one year, 0.52 m after five. Ours: 0.8 m, not exaggerated.
- "Influence of Root Reinforcement on Shallow Landslide Distribution: A Case Study in Garfagnana (Northern Tuscany, Italy)", L. Marzini, E. D'Addario, M. P. Papasidero, F. Chianucci, L. Disperati, Geosciences 13, 2023: roots add 2 to 3 kPa of hold. That is far too little to stop a blow like these. Our mat holds beside a sturdy trunk until the hole under it is 57 units (1.4 m) deep: made up on purpose, because it makes the shape.
- "A review of wildland fire spread modelling, 1990-present 2: Empirical and quasi-empirical models", A. L. Sullivan (name taken from the companion paper's list), arXiv 0706.4128, 2007: fire goes about twice as fast for every 10 degrees of slope. Ours reaches twice as far for 10 degrees, capped at 2.4 times.
- "Soil heating during wildfires and prescribed burns: a global evaluation", S. H. Doerr, A. Girona-Garcia and ten others, International Journal of Wildland Fire 34, 2025: fires rarely heat soil past 300 C below half a centimetre. Ours burns off 14 cm and digs 58 cm root channels: roughly 30 to 100 times too deep, on purpose.
- "Reconstruction of the Tunguska Event of 1908: Neither an Asteroid, Nor a Comet Core", V. Rubtsov, arXiv 1302.6273, 2013: trees lay pointing away from the blast, and those right under it stood stripped like poles. We use the first half. The second is a good idea for a blast high in the air.
- I found no paper on how a root mat changes a crater. The cloth rule, the folded edge and the rolled-up mat are my own reasoning.

**4. Cost per point, counted.** One big slam: 165 hash draws on average, 200 at worst; 12 noise reads, 17 at worst; 8 blow distances at worst; about 1,000 plain sums (estimated). One skid: 161 hashes, 289 at worst, because its jammed logs are drawn there; they are fixed per skid, so work them out once. Four overlapping blows: 222 hashes, 115 noise reads and 32 blow distances at worst, about 3,500 sums. The nine trees are most of the hashes, and they never change: work them out once per ground tile, with each tree's fate per blow, and a point should drop to about 25 hashes (estimated). Nine trees are enough: the wrong second tree was picked 2 times in 100,000.

**5. What failed**
- Tears on every line between trees: the whole floor looked like giraffe skin. Now the chance falls with the square of the distance from the lip.
- Moss in random patches read as army camouflage and hid the tears. It now grows on the firm patches round the trunks, so you can see where the ground will hold.
- Dark soil on the wall as blotches (cow spots), then as streaks to the middle (an eye). Now they stop at 0.8 of the depth.
- Leaning trunks drawn with a lean of nearly 40 degrees became fins as wide as a door. Shorter, thinner, and a small lean read better.
- A torn edge with no step was hard to see without colour. Taking the mat's own thickness off wherever it is gone fixed it.
- Water in every pit, even pits inside a hole, stood up like drums. Only pits outside the hole fill now.
- Folded flaps with dark blotches looked like cow hide, and with pale root lines like cracked lava. Thin brown strands read as roots.
- Trees beside the scoop fell into it and hid the clean start. Now few fall there, and they fall wider.
- So many sods on the heap that the roll vanished. Now 3 in 10 of them.
- Two real rule breaks, found by the harder check: mat that had slumped stopped counting as torn, and a stone below a gap appeared above the old ground. Cure: everything except the hole itself goes into one "at least this deep" number that only grows, and stones can't stand above it. The second pass made one more (a scrape line vanished when a wet edge slid in); same cure. Now 0 of 210,000 dug points rise, on hills and flat, 5 blows of any kind in 3 orders.

**6. Still wrong**
- One height per spot means nothing can overhang. Tongues lie on the wall, logs drape into the trench instead of bridging it, and leaning trunks are solid wedges. These want real models; the rule already says where, which way and how big.
- The mat should fold right at the torn edge. Ours folds at the blow's own lip, usually about 40 units further out, because only undug ground may be raised.
- Trees are drawn cut at about 2 to 3.5 m, logs at 6 m and saplings at 1 m. Full trees would hide the ground.
- At R 8,320 the bites are too small to matter and the outline is nearly round again. It needs something bigger to follow, such as streams or stands of older trees.
- A low pool that cuts into a higher one shares its level only if the two holes sit close; otherwise there is a step in the water.
- Fire stops at a set distance. It does not follow fuel or wind.
- Black walls of the beam show speckles in the slanted picture. That is the picture (the char is a thin skin), not the ground.

**7. Row of numbers** (measured on flat ground, 24 seeds, unless marked)

| Material | Wall after a big slam | Ledge against thickness | Pieces, units | Crack spacing | Steepest slope that holds | Rim factor | Breaks as |
|---|---|---|---|---|---|---|---|
| litter with its root mat | 90 degrees, 22 units high (one in ten over 50) | flap up to 120 long, 16 to 22 thick: 5 to 7 times | sods 22 to 44 across, plates 115 to 160 wide | 240, the tree spacing: 15 times the mat | 90 up to 50 units, while a tree holds it | 1 | tear |
| soil (dark topsoil and pale subsoil) | 23 degrees, over 27 in the steepest tenth | no ledges when dry; wet: steps 0.17 R wide, 0.13 of the depth high | streaks, no lumps | none of its own, it follows the mat's tears | 34 in the middle case, 49 in the steepest tenth (full power); what the bowl gives, not a tested limit | 1 | slump |
| rubble (broken rock in soil, below 88) | same as soil | none | stones 25 to 42, blocks 72 to 120 below 180 | none | as soil | 1 | blocks |

Below 210 units the place's own rock takes over; use its row.
