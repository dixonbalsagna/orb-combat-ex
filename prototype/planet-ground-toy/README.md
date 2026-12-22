# Planet and Ground Toy

Made with AI assistance (Claude). A prototype for the team; not for a public page.

It stays a file. It is never hosted and never linked from a public page.

The planet toy and the ground toy, joined: make a planet, pick a spot on the globe, drop to it, hit it, fly back up and see the damage still there. It is for trying, by eye, how a made planet should break where you hit it, before the game builds it. It is not the game's code. The plan it serves is `docs/ep/proposals/planet-and-ground.md` (Orb, 21 December: "getting the terrain destruction and planet generation to coexist with a high level of detail, quality, and refinement").

Open `index.html` by double-click in Chrome, Edge or Firefox, in a wide window. It loads nothing, keeps nothing and sends nothing. Both original toys are untouched.

## What you do

1. **The planet.** Type a seed or press "Roll a planet". Four of the planet toy's settings are here (mountains, temperature, polar ice, rain); the rest come from the seed. Drag the globe to turn it.
2. **Pick a spot** by clicking the globe, then press "Drop to this spot".
3. **Hit the ground.** You see the spot from the side, as the game does. Point and click to hit there. `1` to `5` pick the blow, `A` and `D` walk along, `Z` and `X` move closer and further.
4. **Fly back up.** Every spot you hit has a dark mark on the globe. Drop to one again and the damage is as you left it.

## What is built: bare rock, and sand

**Only bare rock and sand are built** so far. Any other ground you drop to is shown as bare rock, and the page says so. Ice, a street and wet ground by a river come next, each only when the one before is right.

- **Beds.** Under the ground lie beds of rock, about 0.8 of a fighter thick on average, some thicker, some thin. They tilt and bend along the strip. They belong to the place, not to a crater, so two craters side by side show the same beds. One bed is rust-coloured so you can follow it from wall to wall.
- **How rock breaks (Research's rule).** A blow is only a smooth depth, and the cuts of all blows add up. The ground decides what that does. A soft bed wears back to the cut. A hard bed is cut into blocks by its own joints, and a block holds, flat along the bed's top, until the cut at the block's middle is past the middle of the bed. Then the whole block goes. So walls stand in steps with square corners.
- **Sizes (Game Design's, 21 December, first values).** A full-power hit straight down on bare rock, tiers 1 to 4: 9.6 fighters wide by 0.9 deep, 13.6 by 1.3, 18.8 by 1.8, 26.4 by 2.6. A stomp opens cracks and never makes a hole.
- **Two shapes.** "Wide and shallow" is those sizes. "Narrower and deeper" removes the same rock in a crater 78 parts in a hundred as wide and 1.63 times as deep. Switching makes the spot's craters again from their records. From the side, the deeper one reads far better.
- **Nothing is lifted.** A blow only takes ground away (Orb, 18 December). There is no raised rim. What lies at the lip is loose slabs, which are pieces and not ground. An old crater is the base for a new one.
- **Cracks.** A blow opens the joints of hard blocks still standing near it, out to about two radii. Those are where the rock breaks next.
- **Loose slabs** are thrown out, fewer and smaller further away, from the deep beds near the lip and the top bed further out. A blow that a hard bed shrugged off throws nothing. A later blow on top of slabs breaks them up.
- **Sand** (deserts and beaches) is loose sand lying over the same bedded rock. A crater in it is wider and shallower than in rock, by the ground toy's shares, and throws no slabs. Sand next to a cut cannot stand steeper than about 31 degrees: where a cut would leave it steeper it slumps, only ever downward. So blows piled on one spot make a wider crater, not a steeper one. A deep enough blow reaches the rock underneath, which breaks as rock does.
- **The planet remembers.** Nothing is kept for a spot but its list of blows. The ground is made from the place and that list, and the same blows in any order leave the same ground.

## The seven tests, and where the toy stands

| Test from the plan | In the toy |
| :--- | :--- |
| 1. It breaks like the place | Bare rock: steps, square corners, ledges, slabs. Sand: a wide bowl that slumps, with rock under it |
| 2. The planet explains the damage | Beds belong to the place and line up between craters; a hit on a ridge notches it |
| 3. Water joins in | Not built |
| 4. It holds at every scale and tier | A stomp and tiers 1 to 4 on one rule; five steps of nearness, all drawn from the same ground |
| 5. The planet remembers | A spot is made again from its list of blows; hit spots are marked on the globe |
| 6. The same on every PC | No clock and no chance; the same blows in any order give the same ground |
| 7. It runs well | Times are printed by the check; "Lighter ground" draws half the slabs and no cracks without changing the ground |

## What it leaves out

- Every ground but bare rock and sand. Water. Trees, roads and buildings.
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
