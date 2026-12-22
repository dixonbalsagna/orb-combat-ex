# Planet and Ground Toy

Made with AI assistance (Claude). A prototype for the team; not for a public page.

It stays a file. It is never hosted and never linked from a public page.

The planet toy and the ground toy, joined: make a planet, pick a spot on the globe, drop to it, hit it, fly back up and see the damage still there. It is for trying, by eye, how a made planet should break where you hit it, before the game builds it. It is not the game's code. The plan it serves is `docs/ep/proposals/planet-and-ground.md` (Orb, 21 December: "getting the terrain destruction and planet generation to coexist with a high level of detail, quality, and refinement").

Open `index.html` by double-click in Chrome, Edge or Firefox, in a wide window. It loads nothing, keeps nothing and sends nothing. Both original toys are untouched.

## What you do

1. **It opens on the ground,** standing in a fresh crater on soil, so the first thing to do is hit it again. Point and click to hit there. Drag along the ground to throw a body along it. `1` to `5` pick the blow, `A` and `D` walk along, `Z` and `X` move closer and further.
2. **The same spot in another age.** The three buttons right under the picture (Ice age, As rolled, Warm age) are the first thing to try.
3. **Go straight to a kind of ground** with the seven buttons under "Where you are", or press "Fly back up" to see the planet, click a spot on the globe and press "Drop to this spot". Every spot you hit has a dark mark on the globe. Drop to one again and the damage is as you left it.
4. **Kind of rock.** Nine buttons: plain gray, and Art's eight kinds of rock. Pressing one takes you to bare rock with no soil over it and keeps your blows there. Then drag along it to throw a body. The same rock lies under the soil, sand and streets you go to next.
5. **Another planet.** Open "The planet: its seed and settings" to type a seed, roll a planet, or set four of the planet toy's settings (mountains, temperature, polar ice, rain); the rest come from the seed.

## What is built: bare rock, sand, ice, soil and a street

**Built so far: bare rock, sand, ice, ordinary soil and a street.** Trees, marshes and buildings are not, and the page says so where it matters. Next comes a slope that lets go.

- **Beds.** Under the ground lie beds of rock, about 0.8 of a fighter thick on average, some thicker, some thin. They tilt and bend along the strip. They belong to the place, not to a crater, so two craters side by side show the same beds. One bed is rust-coloured so you can follow it from wall to wall.
- **How rock breaks (Research's rule).** A blow is only a smooth depth, and the cuts of all blows add up. The ground decides what that does. A soft bed wears back to the cut. A hard bed is cut into blocks by its own joints, and a block holds, flat along the bed's top, until the cut at the block's middle is past the middle of the bed. Then the whole block goes. So walls stand in steps with square corners.
- **Sizes (Game Design's, 21 December).** A full-power hit straight down on bare rock, tiers 1 to 4: 9.6 fighters wide by 0.9 deep, 13.6 by 1.3, 18.8 by 1.8, 26.4 by 2.6. A stomp opens cracks and never makes a hole. Soil, sand and ice have their own hole sizes from section 1.4, radius by depth: soil 3.5 by 1.2, 4.9 by 1.7, 6.8 by 2.3, 9.5 by 3.2; sand 3.5 by 1.1, 4.9 by 1.5, 6.8 by 2.1, 9.5 by 2.9; ice 3.5 by 0.9, 4.9 by 1.3, 6.8 by 1.8, 9.5 by 2.6. Frozen soil is 4.0 by 1.7 at tier 1 and 11 by 4.5 at tier 4, with the two between in proportion. The shape switch changes rock and streets only.
- **Two shapes.** "Wide and shallow" is those sizes. "Narrower and deeper" removes the same rock in a crater 78 parts in a hundred as wide and 1.63 times as deep. Switching makes the spot's craters again from their records. From the side, the deeper one reads far better.
- **Rims, and old craters.** A fresh crater on rock or soil has a raised rim of thrown-up ground, taller for a harder hit (Orb, 29 September; Game Design's heights: 0.3 to 0.8 of a fighter on rock, 0.5 to 1.3 on soil). Inside an old crater a new blow raises no rim: the old floor is the base for the new hole (Orb, 18 December). The rule that digs only ever takes ground away; the rim is kept apart from it, as thrown-up ground lying on top, and only where no other blow has cut. Sand and ice raise no rim here yet.
- **Cracks.** A blow opens the joints of hard blocks still standing near it, out to about two radii. Those are where the rock breaks next.
- **Loose slabs** are thrown out, fewer and smaller further away, from the deep beds near the lip and the top bed further out. A blow that a hard bed shrugged off throws nothing. A later blow on top of slabs breaks them up.
- **Sand** (deserts and beaches) is loose sand lying over the same bedded rock. A blow digs a steep pit and its walls slide at once to rest, so the hole is a soft cone with no edge, about as wide as Game Design sizes it, and its walls are uneven because the slope sand can hold varies along the ground. It throws no slabs. Behind the cut the sand slides to rest the same way. Sand next to a cut cannot stand steeper than about 31 degrees: where a cut would leave it steeper it slumps, only ever downward. So blows piled on one spot make a wider crater, not a steeper one. A deep enough blow reaches the rock underneath, which breaks as rock does.
- **Ice** (ice caps and sea ice) is a sheet in flat beds, every bed hard, cut into plates much longer than they are thick. A crater in it goes down in wide flat steps, it cracks further out than rock, and it throws pale slabs. On land the sheet lies on bedded rock. On the sea it floats: break right through and there is open water, at one level in every hole. Nothing solid is left there until the sea bed.
- **Ordinary soil** (plains, forest floor, savanna, tundra) lies over the same bedded rock, and the planet says whether it is frozen. This is Research's rule. Thawed, the hole is Game Design's size, dug by a blow 1.32 times narrower. Its edge is torn steep under the turf, three eighths of the hole's depth, and below that fallen soil eases to the floor. A tall edge breaks in two, with a strip of slipped turf between. Frozen, the soil breaks in whole plates about two fighters long: a plate stands, tips toward the hole, or goes clean down to the rock. A deep hole in wet soil holds water, up to the water table or the lowest point of its own lip, whichever is lower; in frozen ground that water is ice.
- **A street** (any town, city or megacity on the planet) is a road seen along its length, on Research's layers in a simpler rule for a side view. Its crust, asphalt on a base, is cut into plates that belong to the road: a plate stands, tips toward the hole, or goes whole. Under it lie fill with a water main and a thinner gas pipe, then clay that stands in small steps, then the same bedded rock. A shallow hole lays the main bare; a hole past its underside snaps it and holds a little water. A stomp cracks the road. Buildings, kerbs and lamp posts are not built.
- **A river** crosses some spots, in a shallow valley, at Research's sizes. The planet toy's generator marks very few rivers of its own (none on three of four seeds tried), so this toy puts one on marshes and on some wet, low ground; that gap is the generator's to close. Its water stands at its own level. A hole beside it stays dry while ground or a rim stands between them above that level. Cut through, and the river runs in and fills the hole to its own level. In the ice age the river is ice and stays where it is. A river leaving its bed for a new course is not built: that needs the view from above.
- **The cut and the far wall.** What you stand on is the cut: the ground sliced along the line of the fight. Behind the fighter is the far wall: the back half of every hole, worked out by the same rule row by row going away from you, with the eye a little above the feet. Ledges step back, the far wall shows the same beds as the cut, water lies level to the far side, and the far rim stands against the land behind. Nothing is drawn in front of the fighter. On the far wall rock is two tones (a lit top and a face) with the rust bed kept, and thawed soil is told apart by height: turf, the torn edge under it, fallen soil below. The Lighter ground box turns the far wall off.
- **A thrown body.** Drag along the ground and a body is thrown along it from where the drag began. It leaves the trench of Game Design's section 1.9, at Combat's sizes for a full-power throw (`docs/combat/the-throw.md`, section 3; tier 3 is 5.1 wide by 1.6 deep where the body touches and 3.0 by 0.9 where the trench ends on rock, 3.4 by 0.9 on soil): an open scoop twice as wide where it touched, a trench that narrows and shallows as the body slows, a thin furrow for the last 4 fighters on rock and 3 on soil, raised edges along both sides (you see them on the far wall), and a heap half as high as the trench is deep where it touched (Game Design's ruling: 0.4, 0.6, 0.8 and 1.1 fighters by tier, with no side as steep as 45 degrees). It is kept as one record and made of the round cuts the toy already has, laid in a row, so every rule here still holds. So that one look says which way the body went (Art's picture of the throw on a folded range): torn plates stand along the trench's far edge about every four fighters, all rising the way the body went, big near the touch and small near the stop, each with a rising edge torn in two or three steps and the ground's own layers showing along it as bold bands; and the heap is wider than a crater's rim, comes in three folds and has its own look, soil with turf on its crest where there is soil, and loose, darker and without stripes on bare rock. The plates are loose pieces worked out from the record; a later crater over one clears it. Not built: loose pieces pushed along and scrape lines.
- **Kind of rock.** Art's eight kinds (`art/concepts/broken-ground/rock-kinds.json`), in Art's colours, each with the one thing that tells it apart said in this toy's terms: sea floor, round pillows packed together; lava field, thin wavy flows with a few glowing cracks; rift, upright columns and one red band of ash; folded range, beds bent into waves; worn range, thin sheets all leaning the same way; old high ground, no beds at all, only huge blocks; old sea bed, flat beds stepping down like stairs; river and desert beds, tall red cliffs with one pale band. Only the rock changes: how thick its beds are, how many are hard, how they lean and bend, how long its blocks are, and a painted pattern. The rule that breaks it is the same one, so the same blow leaves eight different holes. The chosen rock also lies under soil, sand, ice on land and streets; floating ice has none. The toy cannot read a file, so the colours are copied in and the check compares them with Art's table. Round a hole in the bare folded range (not where soil, sand or a street lies over it), slabs stand on edge along the rim and lean outward, because its beds were already bent upright; they are loose pieces, behind the fighter, and another blow over one clears it. Each has a top edge that steps down from one high corner to a low one in two or three steps, never up again, and the rock's own bands run across it, so it reads as torn from that ground and not sawn or placed. The planet does not choose the rock yet. Not built: old sea bed's beds that swell and pinch out, big boulders on old high ground, clinker on lava.
- **The fighter** is a pale figure with a dark edge, so it is the brightest thing in the picture on every kind of ground.
- **The same spot in another age.** Three buttons make the same planet as cold or as warm as its settings go and put you back on the same spot with the same blows. The beds of rock are the same ones. What lies on them changes, and so does the break.
- **The planet remembers.** Nothing is kept for a spot but its list of blows. The ground is made from the place and that list, and the same blows in any order leave the same ground.

## The seven tests, and where the toy stands

| Test from the plan | In the toy |
| :--- | :--- |
| 1. It breaks like the place | Bare rock: steps, square corners, ledges, slabs. Sand: a wide bowl that slumps, with rock under it. Ice: wide plates, long cracks, open water under sea ice. Soil: a torn edge and fallen soil when thawed, whole plates when frozen. A street: tipped plates of road, pipes, clay |
| 2. The planet explains the damage | Beds belong to the place and line up between craters; a hit on a ridge notches it |
| 3. Water joins in | Under sea ice, a hole shows the sea at one level. In wet soil, a deep hole holds groundwater. A broken water main wets a street hole. A river floods any hole opened into it. Lakes, coasts and a river leaving its bed are not built |
| 4. It holds at every scale and tier | A stomp and tiers 1 to 4 on one rule; five steps of nearness, all drawn from the same ground |
| 5. The planet remembers | A spot is made again from its list of blows; hit spots are marked on the globe |
| 6. The same on every PC | No clock and no chance; the same blows in any order give the same ground |
| 7. It runs well | Times are printed by the check; "Lighter ground" draws half the slabs and no cracks without changing the ground |

## What it leaves out

- The planet choosing the kind of rock from its own plates. Marshes and volcanic ground. Lakes, coasts, and a river leaving its bed. Trees, buildings, kerbs and lamp posts.
- Kinds of blow other than a hit straight down: a thrown body's trench, a beam's cut.
- Depth into the screen. The ground is one strip seen from the side.
- Anything that moves. A blow's result is drawn at once: no dust, no falling pieces.
- The planet toy's other twenty settings (they are rolled from the seed).

## Where things come from

- The planet is the planet toy's generator, copied in unchanged. The check compares the two letter for letter.
- The rule for layered rock and its numbers (joints, slabs) are Research's (`research/planet-ground/`).
- The crater sizes are Game Design's.
- The rock's colours are the ground toy's. The rust bed's colour is a placeholder.
- The strip's hills, the beds' thicknesses and the marks on the globe are the toy's own first guesses.

## Checking it

    node prototype/planet-ground-toy/check.mjs

It runs the page's own sums with no browser and prints how long a blow, a spot made again and a picture take on this machine.
