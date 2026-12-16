# The horizon probe: where the ground leaves the picture (Camera, 2026-12-15)

This run checks the arithmetic in `docs/camera/height-tilt-plan.md` against the build: main at bc84fe09b, in both main's data and Orb's state, on the small and standard (medium) planets. One player was held still at each height in a one-player Pile-On. The probe finds the highest ground point drawn on screen, using the camera's own frame and Rendering's globe sum (`bend.gdshaderinc` `globe_place`). Output is in `results.txt`; the probe's code is in `horizon_probe_tail.gd.txt`.

## What it found

**The ground lasts about twice as high as the plan's arithmetic said.**

| Planet | Ground leaves the picture, measured | The plan said |
| :--- | :--- | :--- |
| Small (radius 13,038) | about 8.5 body heights (main's data), about 10 (Orb's state) | 4.5 |
| Standard (radius 24,446) | about 14 (main's data), about 15 (Orb's state) | 10 |

**Why the plan was wrong.** The camera stands about 1,170 units in front of the fighter at fight size, and in front is round the planet too. So the camera sits on a slope of the globe that tips its level view up by that distance over the radius: 5 degrees on the small planet, 2.7 on the standard one. The plan worked out the dip as if the camera stood over the fighter.

The exact sum, with the camera where it really stands, matches the drawn horizon:
- standard planet: to 0.001 of the height;
- small planet: within 0.015 from 4 body heights up (0.026 standing), because the ground across the picture isn't quite level there.

**Orb's state lasts a little longer.** There, a climbing player is held at 0.55 of the height instead of 0.70, so the camera's eye is about 1.3 body heights lower.

## What it means for the height tilt

The tilt that would hold the horizon at 0.85 of the height for a level camera (main's data, then Orb's state):

| Height, body heights | 10 | 20 | 30 | 50 |
| :--- | ---: | ---: | ---: | ---: |
| Small planet, degrees | 6.0, 4.9 | 12.7, 11.9 | 17.7, 17.2 | 25.3, 24.9 |
| Standard planet, degrees | 2.4, 1.6 | 7.5, 7.0 | 11.5, 11.0 | 17.5, 17.2 |

- **Where the tilt starts:** at about 4 to 6 body heights on the small planet and about 8 on the standard one. Below that the camera stays level, as today.
- **The camera rises as it tilts.** It swings round the fighter, so the tilt actually needed is a little more than the table above, which reads a level camera. With the swing in the sum (same geometry, one ground height), it's 7.6 degrees at 10 body heights and 15.1 at 20 on the small planet, and 2.9 and 8.6 on the standard one. The build will measure it.
- **Where the ground leaves with a cap** (past the cap the horizon sinks, and the ground leaves once the horizon passes the bottom edge; the swing included):

| Cap | Small planet | Standard planet |
| :--- | :--- | :--- |
| 12 degrees | about 24 body heights | about 42 |
| 15 degrees | about 29 | about 53 |

- **Today without a tilt:** 8.5 to 10 on the small planet, and 14 to 15 on the standard one.

**How fast the tilt has to turn.** From 10 to 20 body heights on the small planet, the tilt needs about 0.7 degrees per body height. At a cruising climb of 20 body heights a second, that's about 14 degrees a second. At the plan's 4 degrees a second, a fast climb outruns the tilt: the ground dips out for a moment and comes back as he levels off. That is the trade-off between the ease and the ground.

## Limits of the read

- It is a sum, not pixels: the camera's frame and Rendering's globe placement, with the ground scanned straight back from three places across the picture. The ground behind takes the height of its own column, as Rendering's far land does. Far ridges could stand a little above it.
- The player was held still. A real climb lags the picture behind him, which the 14 December flight read covers.
