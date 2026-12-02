# What should a big crater's floor be? (World, 2026-12-02; the EP's question after Rendering's cover-on-flatten)

**Update, later the same day: all three are built** and parked behind the switch (`docs/world/pending/crater-floor-b/`), picked by one data word. Pictures of the working versions: `img/crater-floor-b/low.png` and `above.png`. **B changed in one way:** as measured below it raised the centre of a crater dug in a hollow, so it now takes the lower of the ring's mean and the centre's ground. The figures below are the offline study's; the built ones are in the park.

## Is today's flatten geometry intended?

As built, yes: inside 1 radius the floor is the ground **at the crater's centre**, and the bowl is cut into that level. So every bowl is the same shape wherever it lands: a special is 440 deep with a 175 rim, **613 from floor to rim top (8 fighter heights)**. What Rendering saw from inside (the wall hides the city) is a crater of that size.

The part I had not drawn out: on a hillside the level floor is made by **filling the low side up** as much as by cutting the high side. At the places measured it piles up to about **990 units (13 fighter heights)** of new ground downhill, under a raised rim. That fill is what takes away the open view Rendering's before-picture had.

## The choices, measured

Five special craters on hilly ground (planets 12, 3 and 7), four lines through each. Offline on the sim's own field heights; nothing is changed in the sim. Pictures: `img/crater-shape/profiles.png` (top row planet 12 x 2,000, Rendering's spot; bottom planet 3 x 134,200): grey no flatten, orange today, blue follow, green follow with the tilt capped.

| Shape | Humps left in the bowls (no flatten: 21) | Most ground filled / cut at one point | Floor | Floor to rim, worst side |
| :--- | :--- | :--- | :--- | :--- |
| **A. Today**: level at the centre's ground | **0** | 990 / 1,340 | level | 613 |
| **B. Follow the slope**: the floor is the plane that best fits the ground on a ring at 1.2 radii | **1** | **540 / 840** | tilts with the land, up to 0.56 (29 degrees) at the steepest spot | 1,660 uphill, lower than 613 downhill |
| I. Follow, tilt capped at 0.12 (7 degrees) | 0 | 790 / 1,100 | nearly level | 850 |
| E. Today, with a wider fade (2 radii) | 0 | as A, over a wider ring | level | 613, gentler slopes outside |
| Rejected: cut only (19 humps), a cap on the lift (16), a partial level (4) | | | | |

## My recommendation: **B, follow the slope**

- It fixes the fault that was reported (humps in the bowl) as well as today's does, 1 against 0.
- It moves about half as much ground and never builds a plateau on a hillside. A crater should read as something **taken out** of the land.
- The downhill side stays open, so a fight in a crater on a hill still sees out that way.

**What it costs.** The floor is no longer level: fighters stand and slide on the land's slope. The uphill wall is **taller** than today's (it is the hill plus the crater), so B does not lower the walls everywhere; it opens one side and closes the other further. On flat ground A and B are the same.

**If a level floor matters more than the hillside** (fighting reads better on level ground), keep A: it is built, checked and parked. I would not take I: it keeps most of A's fill for a little tilt.

## This is Orb's choice

It changes how craters look to the player. Both are read-only in the sim (the store and its hash are the same either way), and the switch is still off, so neither choice moves the golden until the switch goes on in window 5. If B is picked I need about a day: the plane per crater (blended where bowls overlap, as the level floors are), the check's rows restated, and Rendering's gate again (their cover-on-flatten draws whatever the lift is).
