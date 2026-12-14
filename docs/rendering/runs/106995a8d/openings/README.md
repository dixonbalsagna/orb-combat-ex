# The openings in front of a fighter are aimed by the flat sum, and it never shows (Rendering, 2026-12-13)

**No fix is needed for the game as it is.** When a building stands between the camera and a player, a round hole is cut in it so the player can be seen. That hole is placed as if the world were flat, so high up and near the edge of the screen it would sit beside the player. But in nine ordinary runs no building ever came between the camera and a player, so there was nothing to cut.

I had reported this as a fault that could show by up to about 80 pixels. I'd read that off the code, without checking whether a hole is ever needed.

## What was measured

`opening_probe.gd.txt`, through the real game scene with its split screen, on main `106995a8d` in Orb's full state, 25 s a run:

| Run | Pictures checked | A player behind a building |
| :--- | ---: | ---: |
| Two players, parting: planets 7, 3 and 5 | 7,830 | 0 |
| Two players together: planets 3 and 12 | 3,000 | 0 |
| One player: planet 7, two fights | 3,000 | 0 |
| One on one, computer against computer: planets 7 and 3 | 3,406 | 0 |
| **The control:** a building held in front of the player, clockwork scene | 2,559 | **2,653** (both players count in one view) |

In the control the hole misses the player by 41 px at the middle value, and by its whole radius of 70 on 476 of those 2,653. In the messy scene, higher up, the middle value is 90 px. So the fault is real, and the probe does see it.

**Why it doesn't show.** The round ground takes a building down as its front face comes to the line of the fight (`RenderLook.TILE_BAND`, `bend.gdshaderinc` `globe_tower`), and small things go with it. Enemies do get behind buildings now and then, for 8 and 10 ticks in two of these runs, but only the players have holes.

## When it would matter

**If fights in depth are switched on** (`S.depthOn`), where a wider opening runs and players stand among the rows of buildings. Then both the holes and that opening need the drawn place: `PaneWorld._occlusion`, `_row0_patch`, `_clear_region` and `clear_at`. The probe's control is the row that fails today.

None of the checks of the openings could have found it: `patch_check`, `open_check` and `sweep_check` all run on the old strip ground, which is flat.
