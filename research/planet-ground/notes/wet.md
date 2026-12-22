# Wet ground: mud, marsh, river shore

## 1. The rule
A bank of soft clay can only stand so high: its strength divided by its weight. If a blow digs deeper than that, the bank slides in as slices, one behind the other, and the number of slices is the hole's depth over the height that can stand. Each slice is a crescent that turns as it slides, so it lies tilted back toward the wall with its turf still on, and in a marsh the water then rises over the lower ones.

Three smaller ideas do the rest. Slices go further back on the weak side of the rim, so a crater is lopsided. Mud finds its level, so the floor is flat even on a slope. Holes that meet share the lower water level, so a new blow can breach an old pond and drain it.

**The raised edge** is low (0.2 of soil's) and soft: a roll of ooze at the lip, with the turf peeled back over it, roots up, in flaps with splits between them. It is taller and wider on some sides than others. It sits on the last scarp, wherever the bank broke, never on a slumped bench.

**The skid** is a smear. It starts as a wide clean scoop with a puddle. The flaps along both sides lean forward, and grow longer, wider and taller toward the end. The end is a crescent-shaped bow wave of folded mud with rafts of turf, wider than the trench, with splats and turf lumps thrown past it. I flooded the floor on purpose in a test picture, and the two ends still read.

`climate.wet` runs from 0.5 (firm damp soil, no pond, dry crescents of turf) to 0.95 (marsh, a pond with a stepped shore). Pictures: `wet-dampness.png` (best for the idea), `wet-size.png`, `wet-pair.png`, `wet-blows.png`, `wet-full.png`, `wet-skid.png`.

## 2. Each blow
Measured on six seeds. "Rim" is where the hole ends, against the blow's own radius R.

| Blow | Outline | Walls | Slices or pieces | Cracks | Layers | Water after | Raised edge, units |
|---|---|---|---|---|---|---|---|
| Stomp (R 80) | a sucked-in footprint, 0.74 R | steep all round, no slices | a lip of ooze 6 units high, splats | none | turf and peat in the wall | a puddle in marsh | none (ooze lip) |
| Slam (232) | a few overlapping bites, rim 1.3 R | 1 slice firm, 2 in marsh | benches 55 to 70 wide | arc cracks behind the rim | peat, brown soil, some grey clay | pond in marsh | 6, at most 9 |
| Big slam (480) | lopsided, rim 1.3 R, at most 1.7 | 2 slices firm, 3 in marsh | benches 80 to 85 wide | arcs one slice behind the rim | grey clay in the lower scarps | pond, lower benches drowned | 13, at most 21 |
| Body | a long shallow smear, 1.25 times longer | low | drag lines, ooze pushed to the far end | none | peat only | a puddle where it landed | none (ooze pushed ahead) |
| Trench | a wavy ditch, rim 1.6 to 1.8 R | both sides slide in | 1 or 2 slices a side | short arcs | peat and brown soil | slumps dam it into 3 pools | none |
| Beam | a straight slot | baked and steep, no slices | curled plates of dry mud | plates 4.4 times as wide as the crust is thick | black, brick red, pale crust, burst bubbles | dry: the only dry hole in a marsh | none |
| Full (1,245) | rim 1.2 to 1.3 R | 3 slices firm, 4 in marsh | benches 160 wide | arcs, 2.6 times wider | clay all round | a lake | 33, at most 51 |
| Skid (skid2, R 139) | scoop 3.6 R wide, trench 1.6 R, end 1.3 R | rounded | scrape lines, flaps leaning forward, splats past the end | splits between flaps | peat and brown soil | a puddle at the start | sides 25 at first, 34 near the end, bow wave 88 |

A skid digs 34 units of the 90 asked for in marsh, 45 in firm soil, and shoals to 20 and 27. The bow wave is as tall as the depth asked for.

Scarps average about 70 degrees in firm soil and 55 in marsh (82 and 78 at their steepest, over 4 units, on a typical line). Benches lean back about 13 degrees. The largest blow (R 8,320) gets 5 slices.

## 3. Real numbers, and what was exaggerated
I read these in search results and extracts, not in full. No code came from anywhere else, and no text was copied.
- **How high a bank stands.** "An Overview of Slope Stability", Hee Yang Ng, STRUCTURE magazine, July 2021: a number of about 0.18 for slopes up to 55 degrees, rising to 0.26 for a vertical bank. We use 0.26. With strengths of 10 kPa (firm) and 5 kPa (marsh), my own typical values, a real bank stands about 100 and 50 units. **Ours is 3.2 times weaker**, 31 and 16 units, or most of our craters would never slump.
- **Deeper soil is stronger.** "New Design Procedure for Stability of Soft Clays", Ladd and Foott, Journal of the Geotechnical Engineering Division, 1974: one of the methods a review ties to a strength of 0.22 times the load above. We use 0.2 in the same spirit, so the slices level off at 5.
- **How far slices lean.** "Coastal landslide morphology at Røsnæs, Denmark", Prior and Eve, Geografisk Tidsskrift 74, 1975: 7 to 27 degrees in one extract, which a second search could not confirm. Ours is 13: not exaggerated.
- **How much wider the hole gets.** "The Influence of a Shallow Water Table on Cratering", Ben L. Carnes, U.S. Army Engineer Waterways Experiment Station, Technical Report SL-81-6, 1981: 10 to 15 percent in soft clay, from one extract. **Ours is 20 to 35 percent**, about twice real.
- **Dry mud plates.** "Evolving fracture patterns: columnar joints, mud cracks, and polygonal terrain", Goehring, arXiv 1211.6762, 2012: a spacing of about 3 times the thickness. **Ours is 4.4**, and the crust is 22 cm thick, far more than a real one.
- **Not from a paper:** how much mud flows back (22 percent firm, 38 in marsh), the slice width (2.5 to 4.2 times its step), the curl, the brick colour rings, and everything about the rolled lip, the flaps and the bow wave. Measured: the bow wave holds 17 to 42 percent of the mud the skid dug out, the side edges 14 to 20.

## 4. Cost
For one blow, everything (height, colour, water, pieces): at worst 21 noise reads and 74 hash draws (measured, the lab's own not counted), plus a hand estimate of 800 plain arithmetic steps. On average 5 to 12 noise reads and 6 to 47 draws. A skid: 15 and 25 at worst. Four big slams on top of each other: 44 and 168 at worst. Never more than 5 slices, 2 splat grids and 9 plates (beam only). There is no sine, cosine or power per point. The pond's level is worked out once a blow, from 12 heights round the rim, plus a check against the other blows. A pixel shader needs those levels handed to it.

## 5. What failed
- **Even bites all round the rim.** It looked like a flower or a cabbage. Fixed three ways: slides of very uneven length, a wide slide bites deeper than a narrow one, and the far slices go only on the rim's weak side.
- **A floor that followed the ground.** On a gentle hill the pond vanished, because the floor bulged above the water. The floor is now level.
- **A soft S-shaped scarp.** It is not safe: on paper, deepening the hole could lift a point on the scarp (I changed it before a test showed it). The curve used now only ever deepens.
- **Overlapping blows as the root of the sum of squares.** One crater's benches showed as ghost arcs in the other's floor. The fourth root of the sum of fourth powers nearly hides them. The price: hitting the same mud twice deepens it by only 19 percent. That suits mud, but it is a game choice.
- **Splats with a tail on each** looked like tadpoles. Now pancakes, drawn-out drops and broken strings.
- **Firm soil that spread wider than marsh.** The slice width now depends on the wetness.
- **A bow wave no wider than the trench** vanished from above. **Folds along the whole trench** looked like garden terraces. The crescent with swept-back horns is what reads. **Side flaps of one size** looked like a comb.
- **Straight dams across the ditch** looked like walls. They now wander, but see below.

## 6. Still wrong
- On a slope the lowest point of the rim sets the water, so some marsh craters are half mudflat. Where two big craters overlap, a fold in the mud runs across the shared floor.
- When a new blow drains an old pond, water and floor drop at once. It needs a moment of flow.
- The slices do not know about older holes beside them: a bank between two craters should slide both ways.
- The beam's slot stays dry for good. It should slowly fill.
- The dams in a trench are the weakest shape here.
- From high up, a drowned full-power crater reads as a lake. The slices show best in firm soil.
- At R 8,320 the healthy ground runs out of site data, so the last crater in `wet-size.png` shows faint bands outside it.
- The bow wave's horns are smooth and a little like claws. Seen low from one side they could be more broken.

## 7. Row of numbers
| Material | Wall after a big slam | Ledge width | Piece size, units | Crack spacing | Steepest that holds | Rim | Breaks as |
|---|---|---|---|---|---|---|---|
| soil (firm, damp) | 70 degrees, 82 at the steepest | 2.5 to 4.2 times its step, about 86 units; not tied to a layer | clods 9 to 34 across | arcs one ledge behind the rim | 70 degrees, only up to 31 units high | 0.2 | slump |
| mud (marsh, and the clay below) | 55 degrees, 78 at the steepest | same rule, about 81 units | splats about 27 long, most 9 to 69 | baked by a beam: plates 40 wide, 4.4 times the crust | 55 degrees, only up to 16 units high; the floor lies flat | 0.2 | ooze |
| turf (4 thick, on 17 of peat) | hangs on the mud's wall | rides the ledges whole | rolled flaps about 22 wide, most 6 to 80 | splits about every 1.1 ledges round the rim | the slope under it | 0.2 | tear |
