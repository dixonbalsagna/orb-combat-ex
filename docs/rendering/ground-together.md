# The ground never opens when it's dug

Rendering, 2026-12-25. Orb, 2026-12-24: a wedge of ground missing beside a crater, "the landscape continued to change even though it was paused the whole time", and "little gaps in the landscape every so often". There were two causes. Both are mended here, in `render/core/tile_field.gd`, `render/core/tile_ground.gd` and the two tile shaders.

## The two causes

The ground is drawn in tiles. Each tile hangs a skirt down from its edges, and that skirt hides the small steps between one tile's ground and the next one's. Where the step is deeper than the skirt, you see through the ground.

1. **A crater's tiles came one at a time.** A crater levels the ground round it, and on a hill that moves it by hundreds of units. The tiles that had the new ground stood beside those that didn't yet. The fill went on in a pause, so the hole closed while the match was held.
2. **Tiles that aren't made yet are drawn from wider ones.** When a view comes somewhere new, a near tile whose own points aren't ready reads a wider tile's. On a hill the two differ by up to a few hundred units along their shared edge, and the skirt was 40 deep. Nothing has to be dug for this one.

## What happens now

| | Before | Now |
| :--- | :--- | :--- |
| A crater's tiles | each shown as it's done | made out of sight, and all shown in one frame (`TILE_TOGETHER`) |
| A crater's level ground | came with the tiles | drawn from the hit's own frame, opening with the bowl over a quarter of a second (`RenderTileField.floors`, `tile_floor` in the shader), and handed to the tiles when they're ready |
| A trench | cut into the tiles in the tick it's dug | the same |
| An old trench under a new crater | gone in each tile as that tile was done | gone in the frame the crater comes, as in the match (`_bowl_takes`), and there again in the frame a rollback takes the crater back (`_bowls_give`), with the lake or river water that stood in it (`_water_back`) |
| A pause | the ground went on changing, and the houses sank with it | nothing of the ground or the houses changes after the pause's first frame (`pause_still`). A bowl that is half open stays half open, and opens the rest of the way when play goes on |
| Skirts | 5% of a tile's width | the same, except while a tile in the picture is drawn from a wider one's points: then every skirt hangs three of those points' spacing (`TILE_SKIRT_STAND`) |

**The wait.** An ordinary crater and the largest special's are both open a quarter of a second after the hit, at 60 frames a second and at 30. The tiles take over later, and that moves nothing you can see: the check allows 12 units and measures 0.

**The longest frame.** A dig is cut into every tile it crosses in the frame it comes, as it always was: 2.7 ms at most for one of a beam's, by the slow work clock the checks use. Everything else stops when the frame's share is used up. The marks that come while a great crater is being made are the next set. On Orb's saved match they asked all their tiles in the frame the first set was shown, and that frame took 90 ms. They now ask a few tiles at a time (`_set_asks`), and everything a done tile needs is made before the frame it's shown in (`_set_pack`).

**Why the old trench can't wait with the rest.** The first version of this mend kept it till the crater's tiles were shown. Somebody thrown back along an earlier throw's trench then had it open under them and ahead of them, 111 units deep, where the match had none. `plough_check --tiers=4 --spots=2 --slow --dip=150` found it. A bowl looks only where the match's own list has a groove under it (`_grooves_under`), so one on whole ground costs nothing. On a busy desktop, taking the trench out was 0.8 ms of the frame for an ordinary crater and 1.4 ms for a great one on 1,800 units of trench.

**What the match reads.** `height_at` has a new crater's level ground whole from its first frame, as the match itself does, so feet, the bystanders and what stands on the ground don't wait for the tiles.

## The switches, for tests only

| Switch | Off, it is |
| :--- | :--- |
| `RenderTileField.together` | each tile shown as soon as it's done |
| `RenderTileField.spread` | every waiting mark asks its tiles in one frame |
| `RenderTileField.floor_now` | the level ground comes with the tiles |
| `RenderTileField.take_now` | an old trench under a new crater stays till the crater's tiles are shown |
| `RenderTileGround.deep_skirts` | every skirt as short as it was |
| `RenderTileGround.pause_still` | the ground goes on changing in a pause |

A tool that pauses the match and then waits for the ground to finish must set `pause_still` false, or let the match run.

## What holds it

`render/tools/ground_gap_check.gd` walks every edge of the drawn tiles after each dig, on every frame, at the slowest fill there is, and counts the places where the step is deeper than the skirt. It has fifteen rows: one crater, a running match, six at once, a second blow on the same place, a camera flying in, a rollback, a trench with a crater on its end, a pause, the wait, a view with nothing dug, the longest frame, a pause one, two and three ticks after a crater beside a house, a crater on an old trench, a rollback that takes that crater back, and what taking a long trench out costs. The pause's row looks at everything the graphics card is given for the ground, the water, the houses, the bodies and the camera, about 680 values, on each of 120 paused frames, to a hundredth of a unit. Five controls must fail:

| Control | Fails |
| :--- | :--- |
| `--as-before` | rows 1, 3, 8 and 12 |
| `--floor-late` | row 9 |
| `--shallow` | row 10 |
| `--at-once` | row 11 |
| `--trench-stays` | row 13 |

## Limits

- At most 12 new level floors are drawn at once, the widest first (`TILE_FLOORS`). A thirteenth waits for its tiles, as all of them did before.
- A skirt hangs at most 1,590 units.
