# Permafrost: frozen ground with a thawed skin

Pictures: `img/permafrost-cold-warm.png` (the one asked for), `-wall.png` (close up), `-pair.png`, `-skid.png`, `-blows.png`, `-full.png`. Rule: `kinds/permafrost.mjs`. Numbers: `rules/permafrost.json`.

## 1. The rule
Tundra is already cut into many-sided plates, with a wedge of clear ice down every edge. A whole plate goes when the blow's cut at the plate's own middle is deep enough. So the hole's outline is made of plate edges, and ice shows in the wall.
Then the climate decides. In real cold the walls stay upright and sharp. In a mild climate the same blow leaves a wider, shallower mud slump with a rounded, bitten edge and a dark pond.
The raised edge, cold, is whole plates tipped up like broken paving, the side toward the hole up, their layers bending with them. Only ground nobody has dug is raised. Mild, it is a low roll of thawed turf.
The plates belong to the place, not to the blow, so they line up from one crater to the next.

## 2. What each blow does (cold first, then mild)
| Blow | Outline | Wall | Plates and blocks | What the layers show | Water afterwards |
|---|---|---|---|---|---|
| Stomp | A footprint, slightly uneven | A soft step of 14 units | None go. The thin skin gives way and the frozen floor stops the foot | Turf, dark peat, frozen floor, and the ice lines crossing it | Cold: dry. Mild: a puddle |
| Slam | 2 to 5 small plates, a rough star | Upright, about 70 units, a fighter's height | Small plates (150 across) go; about one in four beside the hole leans in, the rest tip up | Peat over brown frozen soil, thin pale ice lines, pale ice at the corners | Cold: thin ice sheet. Mild: pond |
| Big slam | Big plates (430 across) go as one | Upright, 55 to 80 units | The floor is whole plates broken off at different depths | The ice pattern carries on across the floor | Same, larger |
| Thrown body | 1 or 2 plates out where it lands, then a scraped tail | Upright, then a shallow scrape | Turf rolled up in a ridge round the far end | Peat bared along the slide | Cold: dry. Mild: a pool at the landing |
| Trench | A zigzag of plate edges | Upright | It cuts through any plate in its way | As the slam | Pools in the low stretches |
| Beam | A smooth slot, the only straight edge here | 60 to 70 degrees | No plates go. The ice melts back up to 2.8 radii along each wedge, so side notches run out | Scorched black rim | Cold: a ribbon of new ice. Mild: a long pond |
| Full power | Large plate corners, up to 430 units long | A 70 unit cliff, then ledges of 20 to 60 | Whole big plates dropped as ledges down to the floor | Ice and lens lines near the top only; plain frozen soil below 190 | A frozen lake or a dark lake |
| Skid, cold | A scoop of whole plates, then a trench that narrows | Tipped plates, then plates lapped like tiles, leaning out and forward, bigger toward the end | A pile of broken plates in rows at the blunt end, each riding up on the next, then a fan of loose blocks | Straight scrape lines across the ice pattern; turf, soil and ice lens on every tile's edge | Dry |
| Skid, mild | One long smooth smear, half as deep | A rolled lip of turf along both sides | A bow wave of mud with turf on its front, then two low ripples ahead of it | Scrape lines in wet mud | A long thin pool |

Raised edge at its highest point (middle of six tries), in units, cold then mild: slam 53, 16. Big slam 110, 31. Full power 245, 31. Skid pile, smallest to largest: 117, 153, 199, 259 cold; 68, 93, 124, 181 mild.

Cracks: they follow the wedges, so they are 150 units apart in a plate about 70 thick, or 2 thicknesses. They stand open and show ice near the lip and fade to dark lines at 2.3 radii.
Mild climate, measured over six seeds: a big slam's hole covers 1.35 times the cold hole's area and is 0.66 times as deep on average (62 against 94 units). The slump's back wall is about 38 units high.

## 3. Real numbers, and what was changed on purpose
- Plates are 10 to 30 m across (Abolt, Young, Atchley and Harp, "Microtopographic control on the ground thermal regime in ice wedge polygons", The Cryosphere, 2018). 20 m is about 830 units. Our big plates are 430 (half size) and our small ones 150 (5.5 times smaller), so that a slam takes several.
- Ice wedges are commonly over 3 m wide at the top (Kokelj and others, "Distribution and activity of ice wedges across the forest-tundra transition", Journal of Geophysical Research, 2014). That is 125 units. Ours are 34 and 14, scaled down with the plates. They run 150 and 92 deep.
- Frozen silt pulled apart faster than about 1 part in 100 a second snaps instead of stretching (Zhu and Carbee, "Tensile Strength of Frozen Silt", CRREL Report 87-15, 1987). A blow is far faster, so clean blocks are right.
- Holes blown in frozen silt come out much SMALLER than in thawed silt ("High-Explosive Cratering in Frozen and Unfrozen Soils in Alaska", CRREL Report 80-9, 1980; I did not see the authors). We do the opposite: a slam that asks for 51 units leaves about 75, because whole plates go. This is the largest exaggeration.
- Raised edges: real simple craters raise about 0.07 to 0.08 of their radius (the lab's own figure). Our big slam raises plate corners 110 units on a radius of 265, about 5 times that, so it can be read from the air.
- Slump walls with lasting ice and under 4 m of soil on top retreat more than twice as fast as others (Hayes and others, "The Role of Massive Ice and Exposed Headwall Properties on Retrogressive Thaw Slump Activity", Journal of Geophysical Research: Earth Surface, 2022). Real ones take summers. Ours is finished at once.
- When wedges melt, the plates' hearts are left as mounds up to 15 m across and 5 m high (Walter Anthony and others, "Upland Yedoma taliks are an unpredicted source of atmospheric methane", Nature Communications, 2024). Ours are 130 units across and up to 27 high: 5 times narrower and 8 times lower.
- The summer thaw is about 30 cm at one Alaskan site (a state fact sheet, not a paper). Ours is 14 units, 34 cm: true size.
I read these through search summaries, not the full papers. I did not look for a paper on the skid: its shape is reasoned, not measured. No code came from anywhere else, apart from this lab's own shared files.

## 4. Cost at one point
- The plates: 9 cells looked at, then 4 for each of two big plates. About 330 arithmetic steps and 44 hash draws, no noise. The mild shape looks at 9 big cells more (18 draws).
- Each blow: looked at 8 times on average in the cold and 7 when mild (measured with a skid, a slam and a big slam together). Each look is about 25 steps and one noise read. Those reads happen at only 3 to 5 different places, so a port should keep them and pay 3 to 5.
- Thrown blocks: 3 cells, up to 30 draws, plus a plate search under a block (rare). Colour: 2 to 4 noise reads. A physics step can skip colour and blocks.
- Raised edge: one more look at every blow, at the plate's middle, so a port can store it per plate. Skid tiles: 2 to 4 tiles looked at near a skid, up to 16 draws, nothing elsewhere.
- Pond height is worked out once for each blow and again when a new blow lands near it, not at each point.

## 5. What failed
- Wearing the skin away with the smooth cut drew a perfect brown ring round every hole. Now a plate loses its skin whole.
- One size of plate: big craters looked round again, because each plate was tiny beside them. Two sizes fixed it.
- A smooth bowl below the plates looked like a pudding basin at full power. The floor is now 60 percent whole plates at their own depth.
- Letting every edge plate lean sank the cliff nearly to the floor. About one in four now leans, and none sinks past 75 percent of its thickness.
- Mud tongues made from plain noise came out as spikes pointing at the middle. Each is now one round-ended strip. One bite size for all slumps swallowed trenches and beams. Bites now shrink with the blow. Thrown blocks used to straddle cliffs and stand like towers. They now shrink to fit on one plate. Ice filling a cold footprint hid the best part, the ice lines in the floor. It stays dry.
- A skid through the plate rule looked like a crooked crater chain. It now ploughs a smooth floor and only its edges and pile are plates.

## 6. What's still wrong
- About 0.6 percent (mild) to 0.8 percent (cold) of pond points stand beside lower ground with nothing holding the water back, mostly where holes overlap. It needs a real "where would it spill" answer.
- Between cold 0.78 and 0.42 the two shapes are blended, so 0.6 shows both at once. Good enough for a border, poor as a place.
- The cold hole is deeper than the blow asks for (see 3). If depth matters in play, lower `plate.Z`.
- At a radius of 8,320 the rules hold, but plates are specks against the hole. It would need a third, larger size.
- Walls show comb marks in the pictures. That is the lab's square grid, not the rule. In a mild climate a trench and a beam look alike, apart from the scorch.
- The tiles and loose blocks sit on top of the ground. To stand on the pile, the game must count them as ground.
- The mild edge uses its own low roll, not the shared raised height (`W.H0`), which stays at the cold factor of 1.6. In a mild place, trust this rule's own height.

## 7. Row of numbers
| Material | Wall after a big slam | Ledge width against thickness | Piece size | Crack spacing | Steepest that holds | Rim | Breaks as |
|---|---|---|---|---|---|---|---|
| Frozen ground | 85 to 90 degrees | 2 to 6 times (one whole plate) | plates 150 and 430 across, 70 thick; loose 20 to 150 | 150, twice the thickness | 90, up to 75 units high | 1.6 | plates |
| Ice (the wedges) | 85 to 90 | none | 14 and 34 wide, 92 and 150 deep | 150 to 430, one to a plate edge | 90 | none of its own | shards |
| Mud (mild) | 50 to 65 at the back wall | none | tongues 125 wide, 330 apart | none | about 40 | 0.3 | slump |
| Turf | rolls over | none | skin 4 thick, roll 78 wide, 26 high | none | follows the soil | 0.3 | tear |
