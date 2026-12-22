# Loose dry sand and dunes

## 1. The rule
A blow only sets how deep the floor goes. Every wall then lies at the one angle sand can hold (32 degrees), and the ground left is the lowest of all those cones. The lowest of several slopes is never steeper than the steepest of them, so nothing has to be repeated until it settles.

The uneven lip comes from the same rule. Each hole is one big cone and 5 to 14 smaller ones set off centre with their floors hung part of the way up. Each leaves a curved bench with a fresh arc of wall above it: a slip scar across the slope.

Raised sand is the tallest of several soft heaps, all gentler than sand can hold. It starts from nothing at the lip of any other hole and rises slowly from there, so dug ground is never raised again.

## 2. Each blow

| Blow | Outline | Wall, degrees | Raised edge | Pieces and thrown sand | After |
|---|---|---|---|---|---|
| Stomp | soft round dish, 10 deep, with a shallow ring outside it where the sand shook down | up to 22 | none | none; ripples wiped flat | dry |
| Slam | one hollow, lip at 0.94 R, a few curved benches | 32 | smooth bank, 15 high | 15 pale fans, 1.2 to 3.4 R long | dry |
| Big slam | the same with 9 slips; dark damp floor with pale streaks running down | 32 | 31 high | fans, and a few damp clods 10 to 36 long | water in a wet climate |
| Full power | 13 slips | 32 | 81 high | the same, clods larger | reaches ground water even in a desert and leaves a pool |
| Body | it bounces: one hole, then three dishes, each about two thirds as deep as the last | 32 | none | fans lean forward | as slam |
| Trench | shallow V, about 60 deep and 200 wide, lips bitten by slips | 29 | none | short fans, slanted forward | as slam |
| Beam | a slot lined with glass | 79 in glass, 29 in the sand above | none | broken glass plates 19 to 42 long; red baked sand | the glass stands |
| Skid | gentle ramp in, clean scoop 1.6 times as wide as the trench, then a groove that narrows and shoals | 27 | 3 at the start, 28 at the end, with long wedges leaning out and forward | no blocks; one soft bank 52 high where it stopped, low tongues and pale fans past it | as slam |

Skid numbers are for skid2: 44 deep and 612 wide at the scoop, 38 and 375 halfway, 29 and 306 near the end. Straight furrows about 26 apart run along the floor.
No cracks and no slabs in sand. The only cracks are in the glass, one every 52 units or so.
Layers: old dunes stacked on each other, thin beds that lean one way and flatten at the foot. Only the cut-through shows them well, because dry sand runs down over the wall.
Water: below the water level a hole keeps half its depth, so the slope there is halved too. Holes that run into each other share one flat level.

## 3. Real numbers
- Sand starts to run at about 34 degrees and stops at 32 (quoted there from earlier work): "Dynamics of sediment storage and release on aeolian dune slip faces: A field study in Jericoacoara, Brazil", Pelletier, Sherman, Ellis, Farrell, Jackson, Li, Nordstrom, Maia, Omidyeganeh, Journal of Geophysical Research: Earth Surface, 2015. Ours stops at 32.
- Slides shape the last form of a crater, and its wall ends a little under the resting angle: "Crater formation during raindrop impact on sand", de Jong, Zhao, van der Meer, Physical Review E, 2017.
- Beach sand can rest as steep as 38 degrees: "Low-speed impact craters in loose granular media", Uehara, Ambroso, Ojha, Durian, Physical Review Letters, 2003.
- A body that comes in low can bounce off sand or roll out of its hole: "Ricochets on Asteroids: Experimental study of low velocity grazing impacts into granular media", Wright, Quillen, South, Nelson, Sanchez, Siu, Askari, Nakajima, Schwartz, Icarus, 2020. Three bounces is our choice.
- Water seeping out makes a slope fail well below its usual angle: "Threshold phenomena in erosion driven by subsurface flow", Lobkovsky, Jensen, Kudrolli, Rothman, Journal of Geophysical Research, 2004. The half is ours.
- Lightning glass: one tube had walls 0.9 to 1.6 mm thick: "A Fossilized Energy Distribution of Lightning", Pasek, Hurst, Scientific Reports, 2016.

Read as abstracts and search summaries, not in full. No paper was found for the skid's shape or the height of the bank: those follow the game's own design page (ground-that-breaks 1.9) and the lab's rim numbers.
Exaggerated on purpose: ripples about 8 times real size (our own estimate, no paper); a slam digs 1.3 times the volume asked, a body 1.6, a stomp 3.1; glass walls about 7 units (17 cm), over 100 times real. All code was written here; none came from anywhere else.

## 4. Cost
Counted by cost.mjs, a point near four overlapping blows, mean and worst: 100 and 183 hash rounds, 13 and 18 noise reads, 14 blow distances, about 2,000 and 2,900 steps. Far from any blow: about 900. That count leaves out plain arithmetic, which I put by hand at 100 to 180 steps a blow.
Timed in node: 0.4 microseconds a point with no blow, 1.1 with a big slam, 1.6 with a skid, 4.8 with four skids. Slips, fans, bank height on slopes and water level are set once when a blow lands.

## 5. What failed
- Gullies down the wall made a paper star. Off-centre cones at one fixed slope replaced them.
- Raised cones of sand on the floor looked like eggs, and so did loose lumps along the skid. Both are gone.
- Thin ridges past the skid's end made a starfish. Now one broad bank, low tongues and flat pale fans.
- A pale ring all round a crater looked drawn with a compass. The bank keeps the colour of the sand and only the fans are pale.

## 6. What is still wrong
- Walls are not under 32 everywhere. On flat ground the worst dug point was 34 in the skid tests and 36 where trenches cross old holes. On the desert site 99 in 100 dug points are at or under 32.4 and raised ones 31.1, but the worst were 40 and 39, where the land was already steep. The untouched dunes there reach 42.
- The skid's slips are small and look alike. The bank meets the ripples in a toothed line close up.
- The body blow and the trench have no bank yet, because the lab raises none for them.
- The fans are the dearest part. Drop the ripple wipe first if the cost must fall.

## 7. Row of numbers
| Material | Wall after a big slam | Step width against layer | Piece size, units | Crack spacing | Steepest that holds | Rim factor | Breaks as |
|---|---|---|---|---|---|---|---|
| sand | 32 | slip benches 37 wide (up to 78), not tied to layers | none dry; damp clods 10 to 36 | none (glass from a beam: 52) | 32 | 0.8 | slump |
