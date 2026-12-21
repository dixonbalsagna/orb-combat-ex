# Park: turn-snap (Rendering, 2026-12-20)

`crater_still` failed in Orb's state on main: its edges row read 14.44 px against 12. Orb sees it as the crater's front quivering on a turn.

## The cause

- **World's `crater_cut_only`** (`8c12fde3a`, ON in Orb's state) is the switch that tips it. With only that row off, the edges row reads 9.34 px, as it did when swing-ease landed (`fbcfcd174`). Height tilt, the place mask, pile-on calm and calm sweep change nothing.
- **What moves.** While the course turns, swing-line reads the sight line every frame from 64 points about the camera. As the camera moves, those points slide over the ground. A cut crater has a steeper wall and no rim, so a point sliding across the wall changes height sharply, and the ground drawn in front of the fighters jumped up to 14 px in a frame.
- A trace of every big frame: the worst is mid-turn (frame 10 of a tip, the line's ease already over), not the ease's swap.
- A longer ease makes it worse: 16 frames overlaps the next tip (jumps of 30 to 60 px).

## The fix

- While the course turns, the line's 64 points are a whole spacing apart along the strip, counted from where the turn began (`RenderTileGround._turn_u`, the camera's x unwrapped since then). The strip's x is the sim's place on the line, which the turn swings about its pivot (`SimSwing._applyTurn`). So a point stays where it is on the ground while the camera moves, and only the turn itself moves it.
- It uses F2's own machinery: `plane_o`, `plane_d` and `plane_k`, with six window rows. The shader reads any number of points, so it is unchanged.
- The spacing (`_turn_step`) is a power of two that keeps the 64 points over 1.4 widths either side, held while a zoom needs more than `PLANET_LINE_KEEP` of it, as F2's is. It stays at 64 points, so a turning frame reads the store no more often than before.
- A change between the still line and the turning one eases as a change of spacing always has (`_line_turn`).
- **Switch:** `RenderLook.LINE_TURN_SNAP`, on. It only acts under swing-line (ON in Orb's state, off on main) with F2. On main nothing changes. `--noturnsnap` / `?noturnsnap=1` on a local page turns it off to compare.

| File | Change |
|---|---|
| `render/core/tile_ground.gd` | `turn_snap`, `_turn`, `_turn_u`, `_turn_x`, `_line_turn`; the turning branch in `apply`; `_profile` reads 64 points on the grid, and the marks it keeps by column are read at the camera's place on the line (not the grid's strip x) when `RenderLineMarks` still places it mid-turn; `_turn_step` |
| `render/core/look.gd` | `LINE_TURN_SNAP` |
| `render/core/main.gd` | `RenderTileGround.turn_snap` from it, the word `noturnsnap` in both page-word lists |

`apply.patch` (3 files) is cut on HEAD `ee2653345` with World's heap-records and my unlanded parks through the stepped build (rubble-colour, crater-bands and see-through also touch `tile_ground.gd`; host-hooks and the stepped build touch `main.gd`). The swing park's sight-line changes apply after it.

## Measured (crater_still, Orb's state)

| Row | Before | After |
|---|---|---|
| edges: worst frame at a swing's start or end (at most 12) | 14.44 px | 7.47 px |
| swing: mean a frame (at most 6), 95 in 100 (at most 12) | 4.66, 8.50 | 3.20, 6.54 |
| still: median, 99 in 100 (at most 1.5, 6): no turn, unchanged | 0.46, 4.74 | 0.46, 4.74 |

## Gates

On HEAD `ee2653345` with World's heap-records, my unlanded parks and this park, in Orb's state and in main's data:
- Every render gate passes in both states, crater_still included: Orb's state now passes its own crater_still. In main's data, where swing-line is off in play, crater_still forces it on and reads edges 4.78 px and swing 2.06 / 4.78.
- `fore_line`'s exact row: the line against the store at 34,944 points, worst 0.004 units. The first cut read 80.7 here: a small tip, where the line still places the camera, read its kept marks at the grid's strip x. That is fixed (the table above).
- drawn, dev_keys, horde_draw, and determinism (default and `--intro`) pass in both states.
- crater_still's negative controls fail exactly as written: `--negative-swing` rows 6 and 7 (exactly 2), `--negative-control` rows 2, 3 and 4 (exactly 3).
- CI's data job: 44 of 44. Content screen: exit 0.

## Look

Orb's state, `pileon1` (seed 12345), one web build with a scratch scene (page word `tcrater`, never landed): craters dug into the store in front of the fighters' plane, as crater_still digs them, then a 60 degree turn at tick 150 and tips of 8 degrees at 300, 380 and 460. The fix on, against `?noturnsnap=1`. Ticks 61 to 540, 960x540, one capture at a time.

| Mode | Off (today) | On |
|---|---|---|
| Normal | 2 / 0 / 2 / 1.5 | 2 / 0 / 2 / 1.5 |
| Reduce flashing | 2 / 0 / 2 / 1.5 | 2 / 0 / 2 / 1.5 |

All PASS, the same on and off at scale 1 and 2.
- The clips are the same picture: 8 of 480 frames differ at all, by a few pixels, around the 60 degree turn.
- In this view (a town on a hill, from above) the craters in front sit under the camera and out of frame. So the quiver isn't seen in it, and the fix changes nothing visible.
- The quiver is the one crater_still measures, at its worst point and frame.
- The side-by-sides and GIFs (today left) are in my scratch, because they show fighters.
