# City: a street with its paving

## 1. The rule
The road is a stiff plate on soft ground, so it breaks by bending. Cracks run out from the blow like a star, other cracks cross them, and every piece between them stays flat: it takes the depth of the cut at its two ends, so it tips down toward the hole. It goes when the cut under its middle passes what it can bridge (31 units, give or take a quarter).

**Paint belongs to the plate.** To colour a point on a plate, we ask where that point lay before the blow, and read the paint there. So a line is straight on its plate, breaks exactly at the plate's edge, and is gone where the plate is gone. Tested on 71,248 sets of three points inside one plate (17,191 of them on the raised edge, half the streets with a skid): bend 0 (to 12 decimal places), stretch under 0.4% (only where two blows overlap). See `img/city-markings.png`.

**The raised edge is slabs.** Past the lip each road plate, paving stone and kerb length is lifted as one flat piece, its side toward the hole highest, with its own height, lean and roll. Grass comes up as sods. Where any other blow has dug, nothing is lifted.

Paving stones, kerbs, the old concrete road underneath and the pipes belong to the place. Only the star belongs to the blow. Drops add up and every crack is kept, so dug ground never rises and order can't matter.

## 2. What each blow leaves (1 unit is about 2.4 cm)
| Blow | Outline and raised edge | Slope | Plates and stones | What shows | Afterwards |
|---|---|---|---|---|---|
| stomp | a 7-ray star, no hole, no edge | plates tip 12 degrees | about 15 plates, 47 long | nothing under the road | dry |
| slam | a many-sided hole; slabs up 7, the highest 14 | plates 16, soil 25 | about 18 left standing, 71 long; fallen ones lie in the hole with their paint | base, soil, both road pipes bare but whole | dry |
| big slam | stones leave one by one; slabs up 16, the highest 30 | plates 21 to 31, soil 27 | plates 111 long; stones tip up and their joints open to about 2 R | pipes snapped, ends torn open | the main fills the bottom |
| thrown body | a small hole, a run of broken road, a pile | plates 14 to 26, tipped forward | about 50 short plates, upturned ones where it stops | a little soil | dry |
| **skid** | a scoop, a strip 0.85 as wide as in soil, a blunt end. Sides up 10, the highest 38, more toward the end; the heap reaches 72 | plates 38, some to 68; soil 60 | plates lean outward and forward and are shoved up to 26 units the way it went; kerb lengths knocked out of their bed; slabs jammed in a stack, then a fan | scrape lines on the floor, pipes hooked and cut | a trickle in the scoop |
| trench | two rows of plates leaning in, no edge | plates 28 to 38, soil 52 | about 48 plates, 53 long | pipes hooked and cut | dry |
| beam | a smooth slot with a wavy black lip, no edge | soil 69 | no plates: asphalt melts and drips | glass and a few hot spots | dry; paint gone only where it touched |
| full power | jagged by slabs; edge up 45, the highest 75 | plates 28 to 39, soil 28 | never past 150 long, so there are more, not bigger ones | the brick sewer (`img/city-depth.png`) | a pool |

Skid pictures: `img/city-skid.png`, one along the road and one across it. Which way it went shows from the wide scoop, the narrowing strip, the paving stones with their front ends swung outward, the stack and the fan.

## 3. Real numbers, and what we exaggerated
I read search summaries of these, not the full papers. No code came from anywhere else; all of it was written here.
- *Star shaped crack pattern of broken windows*, Vandenberghe, Vermorel and Villermaux, Physical Review Letters, 2013: a 1 mm plastic sheet gets 3 cracks at 15 m/s and 11 at 120 m/s, about with the square root of speed. Ours: 7 for a stomp, 13 slam, 17 big slam, 32 full power.
- *Comprehensive evaluation of transverse joint spacing in jointed plain concrete pavement*, Kaya, Revista de la Construcción, 2022: a slab longer than about 5 times its "stiffness length" cracks across. A textbook example gives 0.7 m for an 18 cm slab, so about 3.5 m. Our longest plate is 150 units, 3.6 m.
- *Investigation of transverse crack spacing in an asphalt pavement with a semi-rigid base*, Chen, Li, Zhao, Hou, Luo, Xie, Liu, Ren and Huang, Scientific Reports, 2022: a road left alone cracks only every 33 to 67 m. So a healthy road shows no cracks.
- *The Narrow Free Infinite Wedge on an Elastic Foundation*, report AD0277538, author and year not found: once rays have cut a plate into wedges, each wedge breaks across. That is our cross crack.
- *Predicting crater formation from failure of pressurised water mains through analogy with buried explosive events*, Barr and others, Journal of Pipeline Systems Engineering and Practice, 2020: a burst main can dig a crater by itself. We only let it fill the hole.
- *Numerical Assessment and Repair Method of Runway Pavement Damage Due to CBU Penetration and Blast Loading*, Applied Sciences 12(6), 2022, authors not seen: a hole 68 cm wide with pavement heaved up 12 cm, about a third of its radius. That charge was under the slab. Our big slam is far lower (a sixteenth), so `rim` has room to grow.
- A US runway test report (title not confirmed) saw pavement lifted for good out to 2.7 crater radii. Ours ends at about 2.
- Bigger than life: asphalt 29 cm thick (real 10 to 20), pipes twice as fat, lines 24 cm wide (real 10 to 15), paving stones 1.4 m (real 0.4 to 0.6). These real figures are common knowledge, not from the papers.

## 4. Cost per point (noise and hash counted, arithmetic estimated from the counted calls)
- One big slam: at worst about 1,830 steps, 40 noise reads, 102 hash draws; middling 945. One skid: 1,740, 32 and 104; middling 885.
- Four overlapping blows: at worst about 6,700 steps, 248 noise reads, 250 hash draws; middling 2,460.
- About 4 millionths of a second a point in node with one blow, 13 to 14 with four: 1.5 to 2.2 times the layered rock. The raised edge added about 40%.
- Cheapest saving, not tried yet: drop the noise from the cut's outline. The plates should hide it.
- Only + - * / sqrt floor and the hash.

## 5. What failed
- **Paint on the stacked slabs lined up** into a wavy line, the very thing the owner hates. Now each slab comes from its own place in the strip and half of them are turned a quarter.
- **Sods everywhere.** Cutting all the raised grass into squares looked like roof tiles. Now fewer come loose the farther out.
- **A pool over the start of the skid** hid the scoop and ended in a wall of water. It now lies at the deepest point as a trickle.
- **Plate middles that moved with the point** bent the paint by 0.06 units. The numbers found it, not the eye.
- **Adding up small turns the quick way** stretched the paint by 2.3%. **Taking the road's thickness off the floor all the way down** left the ghost of every missing stone.

## 6. What's still wrong
- `slide.turn` is now 0.045 (was 0.1) and lines read calmer from far off, but beside a skid the pieces are still out of line by up to 26 units. If that is too much, turn down `skid.push`.
- A skid across the road leaves thin cracks like hairs past its plates, and the strip's plates are smaller than the paving slabs around them.
- A height map can't show the space under a tipped slab, so stacked slabs stand on dark walls.
- Loose plates are shrunk to 70% so they never cross into the next cell. Two pools can stand at different levels. One straight street: no crossings, bends or footings.

## 7. Numbers for the game (wall after a big slam; step or lump width against layer thickness; piece size in units; crack spacing; steepest slope that holds; rim; how it breaks)
| Material | Wall | Step | Piece | Cracks | Holds | Rim | Word |
|---|---|---|---|---|---|---|---|
| paving (road) | 21 to 31 | 4 to 12 | 46 to 150 | 4 to 12 thicknesses | 68 | 1 | plates |
| paving (stones, yard) | 14 to 27 | 5 and 8 | 60 and 112 | at their joints only | 55 | 1 | slabs |
| concrete | 27 | 7 | 118 | 7 thicknesses | not measured | 1 | blocks |
| fill, soil | 27 | 1.3 | 105 | none, lumps | 64 | 1 | slump |
| turf | 27 (its soil) | no layer of its own | 62 (sods) | 62 apart | sods lean 5 to 40 | 1 | tear |
