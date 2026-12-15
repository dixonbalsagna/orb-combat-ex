# Where a fighter is drawn: the planet's curve (Camera, 2026-12-13)

**The higher a fighter is, the further from the middle of the screen he's drawn.** Rendering draws on a true globe (`render/shaders/bend.gdshaderinc`, `globe_place`). The camera placed him as if the world were flat, so high up it believed he was on the screen when he was off it. Rendering found it at the look gate of `calm-panes`.

For a fighter `dx` along from the camera at height `y`, on a planet of radius `r` (24,446 units):

| | Flat sum | As drawn |
| :--- | :--- | :--- |
| Across | `dx` | `(r + y) sin(dx / r)` |
| Up | `y` | `(r + y) cos(dx / r) - r` |

Near the middle of the screen that's `1 + y / r` times further out:

| Height, body heights | 10 | 25 | 50 | 100 | 150 |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Further out by | 3% | 8% | 15% | 31% | 46% |

## Where the curve is in the sum now

**Only in a Pile-On, with two players in it or one (curve-one, 2026-12-14; `CamParams.POC_CURVE_ONE`),** whatever the picture is doing. There the rig, its frame (`SplitFrame.globe`) and everything that asks the frame for a place use the true one, the interface's anchor (`hud_anchor`) and the marks for fighters off the screen included. `CamParams.POC_CURVE` turns it off.

**Everywhere else the flat sum stands:** a duel and two against two. Their pictures would move, so each needs its own look gate. What it costs them is in `docs/camera/pending/calm-panes/README.md`.

## For a check or a tool

- `SplitFrame.screen_pos(...)` is the camera's own sum.
- `SplitFrame.drawn_pos(pane, x, y, z, SimField.R)` is where he's drawn, whatever the camera's sum is. `y` is the height of the point itself (add `CamParams.CHEST` for his chest). **Read "off the picture" with this one.** Every check that used the first said a player was on the screen when he wasn't.
- Not in either: the few units the drawn ground lifts a body that stands on it.
