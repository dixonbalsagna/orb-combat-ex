# Each player's own opening

Rendering, 2026-12-25. Orb's playtest of 2026-12-24, rows 4 and 5. The switch is `ownOpening` in `data/render/see-through.json`, off on main (trial row `own_opening`, which needs `see_through`). It was judged with the walls solid (`wallsOn`), as Orb plays it.

## What was wrong

- **A house behind the fighter stood open.** The old rule opened every house near the stretch between two neighbouring bodies, whether or not it hid anyone.
- **In a tower, a solid wall hid the fighters.** One opening served the whole fight. It was cut only as deep as 30 units in front of a fighter's chest, so a wall they stood close behind stayed, and the opening could be at the other player's end.

## The rule

One question decides every opening: **does this house, as it is drawn, stand between the camera and this body?** (`PlanetView.covers`)

- **As drawn** means bent with the planet, turned with the fight's line, up to the ridge of its roof (the match's own height for a house ends at its walls), part by part (its eaves are wider than its walls, and there is nothing between a house and its wing), and with its falling tiers.
- **This body** is five points: the middle, the head, the feet and the two sides. A sixth is where the side a moving body goes toward will be 0.12 s from now, so the house is open as they reach it.
- **Whose body:** the two players and, in a Pile-On, the one each of them is fighting. Never the rest of the pack.
- **Each player has their own hole,** and it cuts only the houses that are open for them, to 30 units behind their middle. In split view each half does this for itself.
- **It eases.** A house opens over 0.12 s, stays open for 0.3 s after it was last asked for, and closes over 0.25 s. While it is open the margin is a little wider for 0.6 s, so a body at a wall's edge doesn't make it flicker.
- **Beams and throws:** while two beams meet, the houses along the whole stretch between the fighters open. A house a thrown body is about to pass behind opens before it comes into the picture. It's asked as the camera will see him there, because the camera flies along with him.

`PlanetView.in_way` first makes a short list of the houses that can be in the way. It turns the stretch in front of the camera back onto the plan the houses are kept by, and looks there. An earlier draft looked round the camera's own place on the plan: after the line had turned and the fight had moved along it, the houses in the way weren't on the list.

## What holds it

`render/tools/house_seen_check.gd`, through the game's own main, every tick, in both views. It fails if:

- a solid wall hides any part of a player in view;
- a house that hides nobody is open. A house too near the lens to be drawn doesn't count. The tiers of a falling house open together, while a player is behind the space they span;
- the short list has left out a house that a walk over every house finds;
- the ground kept for a house isn't the match's own.

The scenes are walking behind houses, standing inside them, standing either side of one, a house coming down in front of a player, a turned line, a crater at a house's foot, a tier 4 throw down a street, and two players far enough apart to split the picture, each behind a house.

When the check itself moves a player further in a tick than their speed takes them (or the solid walls push them from one side of a house to the other), the looks in the 0.12 s a house takes to open are set aside. The first row says how many.

`--as-before` is the old rule and must fail. `--bases-stuck` never reads a house's ground again, and the last row must fail.
