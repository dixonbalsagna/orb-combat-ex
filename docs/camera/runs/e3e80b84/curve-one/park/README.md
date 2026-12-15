# curve-one: one player is placed where he is drawn (Camera, 2026-12-15)

**In a one-player Pile-On the calm camera now places the player where the planet's curve draws him, as calm-panes does for two.** High up it had him well off his box: on the small planet the camera's place missed the drawn player by 7 to 10% of the width at 100 to 150 body heights, and by 19% at worst. One patch on top of `calm-panes` v3b (sha1 `30c25cab`), `pitch-ease` (`2af1a520`), `orb-dials` (`69da5e37`) and `reveal-high` (`012e14df`), on main at `04cfa6272`. The look gate hasn't been taken.

`CamParams.POC_CURVE_ONE` turns it off. It goes through calm-panes' own switch and Rendering's `main.gd` line, so it is off on the old strip ground too. `docs/camera/curve.md` and `docs/camera/high-flight.md` say so.

## What it changes, the same matches a tick at a time

Where the player is drawn with curve-one against the flat sum, at 2560 wide.

| | Apart, typically | Apart, 99 in 100 | In his still box: curve-one | ... the flat sum | From the box's middle: curve-one | ... the flat sum |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ordinary play, under 5 body heights | 20 px | 67 px | 75% | 55% | 0.109 | 0.113 |
| ... 5 to 20 | 27 px | 94 px | 79% | 53% | 0.111 | 0.118 |
| Orb's seed, high flier, 20 to 50 | 69 px | 112 px | 76% | 33% | 0.118 | 0.138 |
| ... 50 to 100 | 153 px | 300 px | 79% | 34% | 0.109 | 0.155 |
| ... 100 to 150 | 225 px | 385 px | 80% | 19% | 0.109 | 0.178 |
| ... over 150 | 268 px | 311 px | 70% | 12% | 0.101 | 0.184 |

Ordinary play is the gates' player in 8 matches on the medium planet; Orb's seed is the high flier on the small one. The worst gaps in ordinary play (238 and 554 px) come where the two cameras' paths part for a while and meet again. **He sits in his box more, or the same, at every height.**

## The rows

- **`one, high up`:** one player at 50, 100 and 150 body heights on the small planet, drifting about his box, a dash each way. The camera's sum is within a pixel of where he's drawn, he is never off the picture, and he is in the middle all but a few ticks. With the flat sum back (`--one-old`) it misses by 82, 157 and 233 px and fails.
- **`two, the ground`:** the curve is in the sum on the globe with two players and with one; the flat sum stands on the strip ground.

## The checks (2026-12-15)

This patch applies on top of calm-panes' third version (v3b, sha1 `30c25cab`) and the layers below it, on main at `04cfa6272`. The whole stack (calm-panes v3b, Rendering's `main.gd` line, pitch-ease, orb-dials, reveal-high, curve-one) was proved by applying it in order to an archive of main and comparing every file with the files under test.

At the top of the stack, on main at `2a3163453`, both data states:

| | Main's data | Orb's state |
| :--- | :--- | :--- |
| `pile_calm_check`, whole | 64 of 64 | 64 of 64 |
| `--angle` (pitch-ease) | passes | passes |
| `--reveal` (reveal-high) | 3 of 3; `--reveal-old` fails, as it should | the same |
| `--one` (curve-one) | passes; `--one-old` fails, as it should | the same |
| `target_frame_check` | 36 of 36 | 36 of 36 |
| `split_vision_check` | 1,303 of 1,303 | 1,303 of 1,303 |
| `horde_view_read --calm`, 12 runs | not run | 72 of 72 |
| One player, every tick, with orb-dials at 0 against pitch-ease's first park | identical | identical |
