# Lava flows

**1. The rule.** The ground is a stack of old lava flows. Each one cooled into upright, many-sided stone columns, with loose red rubble on top and a thin pale ash layer under it. When a blow lands, every column breaks once, at a height of its own: where the hole at its middle asks for it, give or take a seeded draw, at its own nearest cross crack. So walls become organ pipes, floors become a honeycomb of uneven column tops, and the rubble and ash wear back into ledges. The columns belong to the place, so they line up from crater to crater.

**2. What each blow leaves.** (units; a fighter is 75. Column faces are upright; "wall" is the slope over the steps, half of all walls fall under the number given.)

| blow | outline | wall | pieces | special mark |
|---|---|---|---|---|
| stomp | a handful of single columns, no bowl | upright | hardly any | keys: columns pressed down 8, 16 or 24, crust still on the shallow ones, red on the deeper |
| slam | bays and spurs | 17 degrees in steps | short stubs and logs | shallow honeycomb, tops uneven, still in the top flow; raised edge about 13, up to 22 |
| big slam | the same | 27 degrees, up to 46 | logs 25 to 190 long | goes through the top flow: stumps standing on pale ash, red rubble, or the next honeycomb; raised edge about 31, up to 43 |
| thrown body | a drop shape | low | a heap past the far end | every top slopes down the way the body went, like roof tiles |
| skid (four sizes) | clean scoop twice as wide, then a narrowing trench | 43 to 61 degrees | snapped columns along both sides, a jammed heap, then a fan | the stumps on the floor are rubbed smooth in straight pale and red lines; the snapped columns lean outward and forward, longer and closer together toward the end |
| trench | long, ragged edge | 59 degrees, one or two columns high | logs along it | floor planed level, scratched lengthwise, packed with red grit |
| beam | long, clean edge | 52 degrees, smooth | very few | a glassy gutter that ignores the columns; the crust pops off beside it and shows them; thin broken orange line at the bottom |
| full power | terraces, one to a flow | 25 degrees, cliffs with red and pale ledges | logs far out | glowing seams between the columns at the very bottom only; raised edge about 106, up to 130 |

- Column width against thickness: columns are 0.4 of the dense heart's thickness, never under 26 or over 72. In the test place the flows are 66 to 179 thick and their columns 26 to 55 wide, so you can tell a thick flow by its fat columns.
- The raised edge (`volcanic-rim.png`): next to the hole whole columns are jacked up, each by its own amount, and slope away from the hole. Behind them the crust lies in broken plates, 0.24 of the radius wide, with the side toward the hole tipped up. A quarter of the plates are gone and red rubble shows. Ground inside an older crater is never raised. Stomps, thrown bodies, trenches and beams raise nothing.
- Which way the skid went (`volcanic-skid.png`): the leaning columns point the way like a feather. The heap at the blunt end is three layers deep, lying mostly along the way the body went, and the pieces get smaller past it. Hide either half and the other still tells you.
- Hollow tubes: half the lanes hold one (one lane each 1,500 units). A blow drops the roof as far out as 2.5 radii: close in it leaves one long sharp-sided pit, further out a string of holes, with dark tube mouths at the ends and big tilted plates on the floor.
- Water afterwards: none stands. It runs away down the gaps between columns. That is a statement, not a system: nothing is simulated.

**3. Real numbers, and what was exaggerated.**
- "Nonequilibrium scale selection mechanism for columnar jointing", L. Goehring, L. Mahadevan, S. W. Morris, Proceedings of the National Academy of Sciences 106(2), 2009: column width goes up as the cooling front slows, and front speed times width over heat spread stays near 0.3 (give or take 0.2). A front slows with depth, so a thicker flow gets wider columns in proportion. My own sum from that gives columns of about 0.1 of the flow's thickness; ours are about 0.3, three times too wide.
- "Relative cooling rates derived from basalt column geometries", D. Woodell, L. Porritt, K. Russell, Geophysical Research Abstracts 17, 2015: the same way round, slower cooling makes wider columns.
- "Disclosing the temperature of columnar jointing in lavas", A. Lamur, Y. Lavallée, F. E. Iddon, A. J. Hornby, J. E. Kendrick, F. W. von Aulock, F. B. Wadsworth, Nature Communications 9, article 1432, 2018: real columns of 30 to 130 cm with gaps of 1.9 to 8.3 mm (0.6% of the width). Ours are 62 to 173 cm by the rules, so near life size, but the gaps are 4.5% at rest and 13.5% beside a blow: 7 to 20 times too wide, so they can be seen.
- "Geology exploration of lava tubes in the Lava Beds National Monuments", A. K. Theinat, A. Modiriasari, A. Bobet, H. J. Melosh, S. J. Dyke, J. Ramirez, J. Choi, A. Maghareh, D. Gomez, 50th Lunar and Planetary Science Conference, 2019: tubes about three times as wide as tall, and four steps of failure: the roof sags, part falls, a skylight opens, it becomes a trench. Ours are 164 wide and 59 tall. How far away a blow can drop a roof (2.5 radii) is invented.
- "Cratering and radioactivity results from a nuclear cratering detonation in basalt", M. D. Nordyke, W. Wray, Journal of Geophysical Research 69(4), 1964: a buried blast left a hole 32.5 m in radius and 19 m deep (0.58). The game asks for 0.22, so our holes are shallow beside it. I read only its summary, which gives no height for the raised edge.
- A US Geological Survey page on the Columbia River lavas gives flows of 10 to over 300 feet (I saw it only as a search result). Ours are 1.6 to 4.3 m, five to twenty times too thin, so that a big slam gets through one.
- The hole ends up deeper than asked: a big slam asks for 106 and leaves about 145, because columns past halfway give way and loose layers are dug up to 64% deeper.
- The height of the raised edge and everything about the skid were judged by eye from the pictures. No paper is behind them.
- No code came from anywhere else. It is all written here, on top of this lab's own `lib`.

**4. Cost at a point.** One column look is seven honeycomb middles: 7 draws, 4 noise reads, about 200 sums. Counted over 40,000 points, ground and raised edge only: on average 21 to 30 draws and 21 to 39 noise reads; at worst 61 draws and 71 noise reads, with five blows on the list. By estimate 1,000 sums on average, 2,500 at worst. Loose columns are the dear part, because a point under one reads the ground twice more: up to 180 draws and 194 noise reads, and a skid with its heap averages 52 and 46. In the game they should be real objects, not ground.

**5. What failed.**
- The test place is a steep ravine, 45 degrees both sides. Craters there were unreadable. Real runny lava fills valleys, so the ground here is the generator's map blurred wide and its slopes cut to 0.4. This is a real change to the land: World would have to flood its lava fields the same way.
- One break height per column with only its own draw: fine up close, plain noise in a full-power crater. Groups of neighbours now break together, and only the top flow is swept clean, so the ledges below stay red and pale and the terraces read from high up.
- A straight line from cut to break height gave a gentle staircase with no cliffs. Clearing half-broken columns early gave cliffs, but shallow slams went flat. Now a column holds on at first, then gives way fast.
- Rule-breaking lifts, all found with a harsher test of my own (90,000 points, blows up to R 8,320, skids too, now clean): gaps that closed when a trench smeared grit over them, tube floors higher than an old broken stump, molten glass filling a gap by more than it melted. The skid's rubbed floor first took the last blow in the list instead of the lowest, so the order of the blows mattered. It now takes the lowest.
- A smooth raised ring looked like a cushion. The plates first tipped so little that they looked like paving, so they now tip by more than the ring is high.
- The first skid heap was one layer of logs and looked like a dropped box of matches. Three layers with the upper ones raised reads as a jam.
- The glow over the whole floor looked like confetti. It is now thin seams in the deepest 8% of a deep blow.

**6. What is still wrong.**
- Real flows are neat columns only at the bottom; two thirds or more above is thin, fanned, messy columns. Ours are neat all the way. Fanned columns would look superb and need a tilted lookup.
- At R 8,320 a column is a dot. Far away the game should draw only the terraces and drop the honeycomb.
- The terraces follow the crater's outline too faithfully, like rings in a quarry.
- Columns that lean are drawn with a black shadow under them, because the lab can only draw heights. They cannot really overhang or topple. In the game they must be real objects.
- A skid that crosses an older crater drops its heap there as usual, but raises no ground under it.
- Tube lanes all run the same way. They should follow the downhill direction from the generator.
- Beam glass always looks fresh. It needs an age to cool with, which is a matter for the renderer.

**7. My row of numbers.** (Sizes in units. "Holds" is the steepest slope: 90 is a broken face. The numbers for loose rubble and ash holding are my guesses, the rest are the rules or middle values measured in the lab.)

| material | wall after a big slam | step or ledge width | piece size | crack spacing | holds | rim | breaks into |
|---|---|---|---|---|---|---|---|
| basalt | 27 over the steps, faces 90 | one column: 0.4 of the dense heart's thickness | logs 25 to 190 long, 25 to 50 wide | 0.4 of the heart's thickness; across a column every 0.36 of its width | 90 | 1.1 | blocks (whole columns) |
| crust | 90 at plate edges | the plate itself | plates 0.24 of the radius, 62 to 190 | the same as the plates | 90 | 1.1 | plates |
| rubble | 15 | about 20, near its own thickness (8 to 36) | lumps of 13 | none | 40 | 1.1 | powder |
| ash | 2 (a flat ledge) | about 46, three to four times its thickness (8 to 17) | none | none | 30 | 1.1 | powder |
