# Bare, massive rock

## 1. The rule
Solid rock has hardly a crack to break along, so **the blow makes its own cracks**. It throws out a star of a few long ones, and between two neighbours the rock breaks off along one straight edge. Out to that edge whole sheets peel off; only a small pit in the middle is crushed deep. Outside the edge, the plates between the cracks tip up.

This is the opposite of layered rock, where the cracks were there before and belong to the place. The one old thing here is the sheets: cracks that follow the hill's surface, thin at the top and thicker below.

## 2. Blow by blow
Sizes are shares of the blow's radius R. A fighter is 75 units. Heights are the middle value of several seeds.

| Blow | Outline | Walls and raised edge | Slabs and pieces | Cracks | What the inside shows |
|---|---|---|---|---|---|
| Stomp | A small bruise, 0.3 R, with a flake off some sides | Shallow, nothing raised | None | About 5, up to 2.3 R, some fork | White crushed print |
| Slam, big slam, full power | 7, 9, 13 straight edges (27 at the largest); about 0.8 R | Upright steps, then a pit wall in two flights. Outside, two rows of tipped plates, the side toward the hole up; about a third stand far higher | Few and large, near the lip | About 5 long ones, 1.5 to 4.2 R | Stained old faces in the ring, clean grey below, white powder in the pit |
| **Skid** | A scoop twice as wide as the trench, running into it as a funnel; short straight edges | Slabs along both sides, trench side up, front end highest, growing toward the end | Hardly any at the start; blocks on both edges; a heap of big blocks at the blunt end, then a thinning fan | One split down the floor; splits running outward and forward; five cracks ahead of the stop, 3 to 11 R | Scrape lines; blocks pulled out of the floor in arrowheads that point the way it went |
| Thrown body (older mark) | A shell-shaped scallop, then a scar 3 R long | Steep at the back, nothing raised | Small ones | Ribs from where it struck | Clean grey, rubbed white |
| Trench | Long flakes off both lips, 1.5 R each | Steep, stepped | Small, both sides | Slant forward like barbs | Floor pulled out in blocks |
| Beam | A clean slot, 1 R wide in all | Nearly upright, nothing raised | Flakes off the lips | A net of cells 0.4 R across, out to 1.75 R | Black glass, then rock baked red |

- **Skid by tier (depth / edge / heap, units):** 79 / 70 / 78, 118 / 80 / 109, 155 / 89 / 141, 218 / 142 / 191. In every tier the heap is the tallest part on average.
- **Under a tipped plate** the cut-through shows crushed rock wedged in. The sheets below have not moved.
- **Water:** solid rock does not leak. In a wet climate the pit of a slam or bigger keeps a pool, or ice if it is very cold too. This would be days later, so the game should decide when.

## 3. Real numbers, and what was pushed
- **Depth over width.** Real: 0.14 to 0.24, from 15 shots into granite. Ours: 0.23 for a slam, 0.21 for a big slam, 0.18 at the largest. Not exaggerated; the middle goes about 1.5 times deeper than the cut asks. (*Cratering for Impact of Hypervelocity Projectiles into Granite Targets within a Velocity Range of 1.91–3.99 km/s: Experiments and Analysis*; Wang, Liu, Wu, Kong, Huang, Xu, Bao; Applied Sciences 10, 1393, 2020. Read through a page summary.) It also describes an uneven rim, cracks running out from it, ring cracks outside it and broken plates stuck in place.
- **Ring over pit.** Real: about 4 in one granite shot. Ours 2.5, so our pit is about 1.5 times too wide, so that a fighter fits in it. (*Spall Craters in the Solar System*; Holsapple, Housen; arXiv 2206.13557, 2022. Search extracts only.)
- **Plate shape.** Real: thickness about 0.2 of the length when a crater is made, 0.5 when a whole body shatters. Ours: 0.2 for loose plates, 0.5 for blocks. (*Fragment shapes in impact experiments ranging from cratering to catastrophic disruption*; Michikami, Hagermann, Kadokawa, Yoshida, Shimada, Hasegawa, Tsuchiyama; Icarus 264, 2016. Search extract only.)
- **Sheet thickness.** Real: 20 to 30 cm within the top 2 m. Ours: 34 cm for the first, each one below 1.42 times thicker (my choice), up to 4 m. (*Spatial and Temporal Evolution of Rock Dome Exfoliation in Different Climatic, Geomorphic and Geologic Settings*; Moser, Weiserbs, Eppes; Geological Society of America Abstracts with Programs 49(6), 2017. Abstract only.)
- **No source, made for the picture:** everything about the skid; crack width (up to 60 units at full power; real ones are hairlines) and reach; how far plates tip; the beam's cells, glass and baking.
- No code came from anywhere else, and no text was copied.

## 4. Cost for each point
From `cost.mjs`, near four overlapping blows: about 2,500 steps on average, 6,600 at worst (165 and 304 hash rounds, 14 and 49 noise reads). At most 9 cells looked at (heap blocks, beam lips), 9 sheets, 5 cracks ahead of a skid. No trigonometry. The number of edges and the pool level are worked out once, when a blow lands. Each blow's outline is asked for several times at one place and must be kept, or the average goes to about 3,500.

## 5. What failed
- **One shape for every sheet's edge.** The steps looked like lines on a map. Each sheet now has its own.
- **Very uneven edges.** At the largest size the hole became a spiky star. Unevenness now falls as edges are added.
- **A straight funnel for the pit** looked machined. Two flights and a bench fixed it.
- **Even rings in the scallop, even chips in the scar.** A fossil, then a screw thread.
- **Raising the whole column under a plate.** The cut-through showed every deep sheet shifted, like a fault. Only the top sheet tips now.
- **A split behind every skid slab, run far out.** It looked like a centipede. Now two in five run on.
- **The skid's round scoop with a straight trench** looked like a keyhole from above. The funnel cured it.
- **Slabs that slope to nothing.** From outside they read as a smooth bank. They now have a thick outer edge.

## 6. What's still wrong
- At R 8,320 loose blocks stop at about 285 units and look like gravel, and the sheets run out below about 690 units.
- Two pits that overlap keep separate pools, and a later blow doesn't drain the older one.
- Cracks from two blows cross where real ones would stop.
- A plate that meets another crater is cut off sharply, not broken.
- From low down in front, the heap hides the trench.
- The healthy ground is plain. Art owns the colours; the stained ring is strong so the pictures read.

## 7. Row of numbers

| Material | Wall after a big slam | Ledge over layer | Slab or piece, units | Crack spacing | Steepest slope that holds | Rim | How it breaks |
|---|---|---|---|---|---|---|---|
| granite | 24° lip to floor; pit wall 33°; steps upright | 2.3 times the step below it (half lie between 1 and 4) | raised plates about 270 by 100; loose 30 to 145 | 1.1 R at the lip, against the blow's size, not the layer | no limit in the rule: single sheets stand upright, up to 170 | 0.6 (big slam: 35 units, up to 100) | plates, then blocks; powder in the pit |

Pictures: `rock-skid.png`, `rock-clay.png` (no colours, beside layered rock), `rock-shells.png` (a dome cut open), `rock-scales.png` (smallest to largest, then close-ups), and the usual three.
