# Do Pile-On's felled bodies pass through houses? (Rendering, 2026-12-11)

The EP's question, from Game Design's ruling (rulings-2026-12-11.md §1): Orb loved weak enemies hitting buildings, but the sim never sends a pack body into one. Game Design suspected that Orb saw bodies drawn passing through houses, either drawn with no sim house behind them, or at another height or depth.

**Answer: no.** A pack body never passes through a house in Pile-On, in the sim or as drawn. There is no look fault to fix, so there's no park.

## What was measured

The probe (`zz_pass_probe.gd.txt`) runs the game's main scene headless: a Pile-On match on the default planet, with two pads pressing (a light every 8 ticks, a heavy every 50th), for 1,800 ticks a run. Every frame, it tests every pack body in the run against every house within 15 body heights:

- **Inside the sim's house:** the body's middle within the footprint (SimBox.meets), between the base and base + curH.
- **Inside the drawn house:** the body's drawn middle (with the tile lift) within the house as the view places it (b.g, less `_back`), from its footing to its drawn top (PlanetView._top).
- **The least clearance** between a body (75 wide, 150 tall) and a standing house.
- **The drawn top against the sim's top**, for every standing house near a body.
- **On the screen:** frames where a body's middle is drawn over a house, and whether the body is in front of it or behind it.

There were seven runs (`runs.txt`):
- main's data, with the seats set down in the nearest town at street level (Encounter's `--intown` move): seeds 4, 7 and 11;
- main's data, from the game's own start: seed 4;
- with every trial switch on, as in Orb's builds: the game's own start on seeds 4 and 7, and seed 4 in town.

## What it found

| | Every run |
| :--- | :--- |
| Body middle inside a house, sim or drawn | **0** |
| The least clearance to a house | **150 to 194 units** in town; about 2,700 from the game's own start |
| A pack body's depth | always **0**, on the fighter plane (the street), in all 5,984 samples |
| Drawn place against the sim's (b.g against the pose) | **0.0** |
| Drawn top against the sim's | **0.0** |
| Body drawn over a house on the screen | **in front of it every time:** 55 to 170 crossings a run in town, 9 to 35 from the game's own start; never behind or inside |

**Why it can't happen.** World lays the first row of houses back from the street, and their fronts stop at -187 (-2.5 body heights). Pile-On's bodies never leave the fighter plane, so they pass at least 150 units in front of the nearest wall. The view draws every house where the sim has it, at the sim's height.

The tile ground also has its own guard, for when a swing turns the town toward the line (`bend.gdshaderinc` `globe_tower`, `RenderLook.TILE_BAND`). A house comes down as its front face goes from -150 to -30, and past -30 it isn't drawn. So a body on the line can't be drawn inside a standing house, even in a swing. No swing happened in these runs, even with `landmark_swing` on (the largest b.g offset was 0.0).

**What Orb most likely saw.** A felled body flying across in front of the houses. On the screen it crosses a house (dozens of times a run in a town) and lands in the street in front of the row, but it never touches one.

## For the roof send (part 2)

- A roof send has to carry the body back in depth to the house (row 1's centres are at about -415). It is the first time a pack body leaves the plane.
- The tile lift fades from 300 to 600 of depth, so at -415 it is about 0.7 of its value at the street.
- The look gate should therefore check the drawn body against the drawn roof at contact, where the lift is 0 at roof height, and in the street inside the footprint, where it is not.
