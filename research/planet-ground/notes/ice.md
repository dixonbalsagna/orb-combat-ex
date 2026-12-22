# Ice: a sheet floating on water

**The rule.** A floating sheet breaks by bending. So each blow draws spokes from where it lands, and straight cracks across them, one "bending length" apart. That length comes from how thick the sheet is, not from how hard the blow is, so a bigger blow makes more rings of plates and never bigger plates. Each plate looks at how hard all the blows push at its own middle: a little and it stays, more and it floats loose, more still and it is gone and there is open water.

Every blow has its own web of cracks. A place is water if any web says so, else a loose plate if any says so, else sheet. So the order never matters and nothing ever comes back up.

**The skid has two faces.** Where the sheet is thicker than **a third of the skid's depth** the body only gouges it. Where it is thinner, the sheet opens and the body ploughs a lane of water. That is 20, 30, 40 and 55 units for tiers 1 to 4 (0.5, 0.7, 1.0 and 1.3 m). Measured over 40 places each, half the lane is open at about 29, 39 and 54 units for tiers 2 to 4. The change is not a switch: a lane can open where it lands, crack into loose plates, then close to a gouge as the body slows or the ice thickens (`ice-skid`, middle column).

**Which way did it go?** I covered each half in turn, seen from above (tiers 1 to 3, one of them running the other way). Either half alone told me. That is my own eye, not a player's.

Pictures: `ice-skid` first. Then `ice-thick` (full power on an old floe), `ice-fight` (seven blows on one floe), `ice-sheets` (one blow, three thicknesses), `ice-stomps` (1, 3, 6, 12 on one spot), and the usual `pair`, `blows`, `full`.

## What each blow leaves (sheet 40 units thick, plates 124 units)

| Blow | Outline and edge | Pieces | Cracks | Afterwards |
|---|---|---|---|---|
| Stomp | a white dent, 7 deep; not through | none | a star of 5 | the next stomps there work a plate loose (by the second in 121 of 200 tries, by the third in 187) |
| Slam | uneven, about six sides, like a circle of radius 135; upright edge | one ring of plates | spokes run on past the hole | cold: dark new ice, a small pool still open |
| Big slam | many sides, about 285 | 1 to 2 rings, some tipped, a few on edge; flat slabs lie round it | 8 spokes, forked | skins over from the edges in |
| Full power | about 715 | 3 to 5 rings | 11 long spokes | wide open pool |
| Trench | a ship's track | a row of plates each side, leaning forward | across, and one ahead of each end | open down its middle |
| Beam | a smooth slot with round ends, melted lip | none | a few short ones straight out | skins from its sides |
| **Skid, thick ice** | crushed white scoop, twice as wide, then a polished groove full of straight scratches; at most 20 deep | few thin flakes at the sides, more and bigger toward the end; flat plates tipped forward round the stop | one jagged line behind the body, its branches pointing forward; a burst fanning ahead | the groove stays |
| **Skid, thin ice** | clean wide pool, then a lane with ragged straight sides and a blunt end | whole plates shoved up both sides; a jam stacked at the end, about 75, 95 and 135 units high for tiers 2 to 4, near twice the sides; a fan past it | the same burst, longer | the lane skins over |

- **No raised edge (`rim` is not exported, so 0).** Ice has nothing to heap. What stands up is plates, and plates are loose pieces, not ground. That is also why nothing here can break the "never raise dug ground" rule.
- **Where to stand.** The hole is water: `h` is the bed (-300), `wet` is 0. On a plate `h` is its underside, so the floor is `h + piece`. The jam and the bits in the water work the same way.
- **Layers** show best on an old floe (`W.climate.ice` sets the thickness): at 150 the plates are 334 across, and a slam opens a hole less than a third as wide.
- **Cold and warm.** Cold: sheet 40, sharp plates, dark new ice in the gaps. Warm: sheet 26, fewer plates, rounded corners, a pale ledge under water.
- **Ridges** where floes met are thicker below, so holes and lanes tend to stop at them, or leave them standing as a bridge.

## Real numbers, and what was pushed

| Real | Source (I read search summaries and abstracts, not full papers) | Ours |
|---|---|---|
| Bending length 1.75 m for ice 0.1 m thick, growing with thickness to the power 0.75: about 9.5 m for our 0.96 m (my sum) | On Thin Ice: The Mechanics of Failure in Sea Ice, D. Vella, Woods Hole fluid dynamics programme, 2007 | same power, 0.31 of the length, so several rings fit in a crater |
| A star of cracks about 60 degrees apart; cracks across start when it is about 2 bending lengths long | Size Effect in Penetration of Sea Ice Plate with Part-Through Cracks. I: Theory, Bazant and Kim, Journal of Engineering Mechanics, 1998 | 5 to 11 spokes, cracks across from the first ring |
| 3 cracks at 15 m/s, 11 at 120 m/s, in thin glass and plastic plates | Star shaped crack pattern of broken windows, Vandenberghe and others, Physical Review Letters, 2013 | same top end |
| What ice carries grows with thickness squared, a rule fitted to vehicles and horses that broke through | Gold, 1971, as told by later reviews; I did not see the paper | the skid's line is straight (a third of its depth), simpler to tell |
| Curved cracks under a sliding load show which way it went, but some kinds point the other way | Studies on Crescentic Fractures and Crescentic Gouges with the Help of Close-Range Photogrammetry, T. Wintges, Journal of Glaciology, 1985 (rock under glaciers) | so the skid uses branches and a burst, not curved cracks |
| A lead freezes over within 48 hours | A Model of Sea Ice Formation in Leads and Polynyas, Heorton, Radia and Feltham, Journal of Physical Oceanography, 2017 | at once |
| A ridge 4 m above the water, 13 m below | Structure of a Multi-Year Pressure Ridge, Kovacs, Weeks, Ackley and Hibler, Arctic, 1973 | about 1 m, and far less below |

Also pushed: the sheet stands a third out of the water (real, about a tenth). The 0.31 and the third are my choices by eye; I found no measured ratio for either. **No code came from anywhere else.**

**Cost** (`cost.mjs`, four blows overlapping): 1,826 steps on average, 2,794 at worst, 543 far from any blow. A skid alone: at worst 136 hash rounds and 18 noise reads. No sine, cosine or power in the ice rule itself.

## What failed

- **Perfect hexagons,** when all rings ended at one distance. Each spoke now has its own length, less uneven at every fork, or a huge crater turns to needles.
- **A new web for every hit:** twelve stomps made a hairball. Hits on one spot now share a web, and a web draws at most twice its own blows' push from the others.
- **A plate that drifts freely** could cover open water. Each side now only steps inward.
- **Skid pieces with cut corners** looked like boulders. Plates need straight sides and must be flat: never thicker than 0.3 of their half length.
- **A jam as tall as the plates could tip** stood 160 to 270 units, a wall. One plate may now lift at most 0.36 of the skid's depth.
- **A full pile on thick ice** hid the burst, the one thing that shows the stop. Thick ice now gets a few tipped plates.
- **Ridges measured by the noise's value** went wide and looked like brick walls. Measuring the distance to the line gives an even band.

## Still wrong

- 3 of 200 single stomps still loosen a plate. A spot on a grid line can use four webs and look messy. Two holes that meet cut each other into shards.
- Plates on the near side of a skid can stand high enough to hide a fighter's feet. The rule can't know the camera.
- The jam's stack repeats evenly, a bit like a layer cake. Nothing bobs or drifts; that is for effects.

## Row of numbers

| Material | Wall after a big slam | Ledge | Piece size | Crack spacing | Steepest that holds | Rim | How it breaks |
|---|---|---|---|---|---|---|---|
| ice | 90 degrees (straight to the water) | none | 124 on a 40 sheet, 90 on 26, 334 on 150; skid flakes 40 to 150 | 3.1 thicknesses at 40, 2.2 at 150 (7.8 x thickness^0.75 units) | 90 as an edge; loose plates tip to about 40 | 0 | plates (skid: flakes on thick, plates on thin) |
| snow | not worked out: only a 3 unit skin of drift lies on the ice here | | | | | 0 | powder |
