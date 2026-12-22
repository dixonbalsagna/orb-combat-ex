# walls-cut-open: a solid wall you can see, and a body in it you can see too

Rendering, 2026-12-21. The answer Tools' walls row (docs/tools/pending/walls-row/) was waiting for, and the fix that came out of it. ADR 0015, item 1: a wall is "a real, visible wall, not an invisible one".

**Apply:** `apply.patch` on main (cut on 03c08c13e, which carries open-ahead; sha256 7d8eb39b2ed8). Five files, all Rendering's: render/core/look.gd, planet_view.gd, pane_world.gd, render/shaders/building.gdshader, render/tools/open_check.gd. No grants, no data, no switch: it changes only what see-through does.

## The question: does see-through hold up with solid walls on?

**For the fighter, yes.** Read on main + the walls row + Orb's state, planet 7's town, every tick of two AI duels (seeds 4 and 12345):
- inside a building or flying through one: 18 readings, 0 hidden;
- a player's own body in their own picture is covered for at most 11 ticks (0.18 s), while a building turns see-through. Most of those are in a match's first moments.

**For the wall, no.** See-through opened any building within 110 units of a body's sight line, and any standing between the two fighters. With walls off that is right: such a building is in front. With walls on, it is the wall itself:
- a fighter leaning on a house saw all of it go to a faint veil, on 292 of 320 readings, though the house hid nobody;
- a body knocked through a house flew through what looked like nothing.

**In split screen**, a half opened houses for its own player only. The rival could stand behind one in your half; the longest run read was 67 ticks (seed 7).

## The change

1. **A building the fighters' line runs through opens only for a body it covers** (within `RenderLook.GHOST_ON_LINE`, 25 units, of the body's sight line), and never for the gap between two fighters. A building wholly in front of the line opens as before.
2. **Only what stands in front of the line turns see-through** (`RenderLook.GHOST_CUT`: 45 units behind the line and nearer). The far half stays solid with its floors showing, so the house reads as cut open, like a doll's house. The body is inside something.
3. **In split screen, a half opens for every player in its view.** A Pile-On pack's bodies stay as they were.

An aimed building still stays whole until the hit, as before.

## The look (today on the left or above, the fix on the right or below)

- `lean.png`: leaning on a house in the open.
- `through.png`: a body knocked through a house (seed 21).
- `slam.png`: a body slammed into a house and held there. The burst drawn over the body is the same in both.
- `still-behind-a-house-1.png`, `still-behind-a-house-2.png`: fighters inside and behind a house of the start town, on the copy's own setting.
- `still-beam-by-a-wall.png`, `still-beam-open-ground.png`: a level 3 beam being charged inside a house with another next door, then fired over open ground.

`lean.png`, `through.png` and `slam.png` were taken with the walls on, before open-ahead was in main.

## With the walls off and the meet on (how Orb's copy is set)

**Where the fighters are.** Four AI duels in planet 7's town (seeds 4, 12345, 7 and 21), 10,800 match ticks, read headless on open-ahead's code without and with this park:

| | today | with the fix |
| :-- | :-- | :-- |
| ticks a body in the picture stood behind a solid building | 123 | 88 |
| ... the longest in one go | 35 ticks (0.58 s) | 7 ticks (0.12 s, in a match's first moments) |
| buildings opening in the picture | 38 | 34 |
| building-ticks open in the picture | 11,338 | 7,629 |

So buildings are open a third less of the time, and the fighters are hidden less, not more.

**VFX's hit scenes** (`walls-off.png`). A house being flown through or passed keeps its walls, roof and windows, with a hole where the body is; today it goes to a veil.

## Flash (both modes, the hidden window's own frames, 960x540, every proof HOLDS; the limits are 2.5 for the main count and 3 for the 15% area; red 0 everywhere)

"Today" is main 03c08c13e in Orb's state; "the fix" is the same with this park and lit-beams on it, as they are meant to land together.

| scene | mode | today | the fix |
| :-- | :-- | :-- | :-- |
| thrown at a house | normal | 2.5, 2.5, 1.5 | 1.5, 1.5, 0.5 |
| thrown at a house | reduced | 1.5, 1.5, 0.5 | 1.5, 2.5, 0.5 |
| thrown at a tower | normal | 0.5, 0.5, 0.5 | 0.5, 0.5, 0.5 |
| thrown at a tower | reduced | 0.5, 0.5, 0.5 | 0.5, 0.5, 0.5 |
| sent through a chain of buildings | normal | 2.5, 3, 2 | 2, 2, 1 |
| sent through a chain of buildings | reduced | 2.5, 3, 2 | 2, 2, 1 |
| sent, bounces off | normal | 0.5, 0.5, 0.5 | 0.5, 0.5, 0.5 |
| sent, bounces off | reduced | 0.5, 0.5, 0 | 0.5, 0.5, 0 |
| sent, glances past | normal | 1.5, 1.5, 0.5 | 1.5, 1.5, 0.5 |
| sent, glances past | reduced | 1, 1, 0.5 | 1, 1, 0.5 |
| sent along a row | normal | 0.5, 0.5, 0.5 | 0.5, 0.5, 0.5 |
| sent along a row | reduced | 0.5, 1, 0.5 | 0.5, 1, 0.5 |
| sent, knocked down | normal | 1.5, 1.5, 0 | 1.5, 1.5, 0 |
| sent, knocked down | reduced | 1.5, 1.5, 0 | 1.5, 1.5, 0 |
| sent along a row, fast | normal | 1.5, 2.5, 0.5 | 0.5, 1.5, 0.5 |
| sent along a row, fast | reduced | 0.5, 1, 0.5 | 0.5, 1, 0.5 |
| a brawl in the start town, seed 21 | normal | 1.5, 1, 1 | 1, 1, 1 |
| a brawl in the start town, seed 21 | reduced | 1, 1, 1 | 1, 1, 1 |
| a brawl in the start town, seed 4 | normal | 1, 2, 1 | 1, 1, 0.5 |
| a brawl in the start town, seed 4 | reduced | 1, 1, 0.5 | 1, 1, 0.5 |

Main, area, two-second. One reading is higher with the fix: the area of a body thrown at a house, with reduced flashing (2.5 against 1.5). The main count is the same on both sides (1.5), and it reads the same at full and half size. The extra area counts fall in the stretch where the body hits the house; which part of the picture makes them isn't traced. The highest reading today, the chain (2.5, 3, 2), comes down.

The button cards beside a fighter differ between the two sides: the game's saved data remembers which teaching cards it has shown, and each side had its own.

**The one reading that rose, thrown at a house (reduced, 1.5 to 2.5), traced from the saved frames.** Only the area count with its threshold 15% lower (21.25% of a window, not 25%) moves; the main count is the same on both sides. It comes from one frame, 73: the camera follows the thrown body, and houses near the lens, solid now, slide across the picture, their dark windows and roof edges over lit walls. That darkens 21.6% of a window; today those houses are see-through and the figure is 13.7%. The one darkening splits a brightening in two, which adds a whole flash to the count. Nothing in the picture blinks. Expect the same wherever solid houses pass close to the lens.

## Gates

- **`open_check`, in Orb's state:** passes with the change. The same check run on today's drawing code fails exactly one row, the new one (a building on the fighters' line), as it must.
- **CI, on the side branch proof/copy2:** Rendering's twenty checks from `../ci-rows/` pass in Orb's full state, and eight of them on main's data too (run 51070115497, commit 8d3afa937, with other sessions' patches on the branch). The run main was taken from is 51097159873, commit 0783d710b: 28 of 28 of Rendering's checks passed, in 9.1, 15.7 and 15.0 minutes, and the whole run is green.
- **CI's data job, run here** on main + both parks: 46 steps, 0 failed.
- **The patch itself:** it applies to a fresh clone of 03c08c13e, and the clone's render code is the same as in the tree the readings came from.

## Risks

- A body wholly behind a house on the line (its far side) opens the near half only. The far half is behind the body there, so it hides nothing; no such case came up hidden in the runs.
- The cut face has no drawn section: you see the far walls' inner sides and the floor bands. It reads well at fight distance. A drawn cut edge would be Art's call later.
- With the camera close, the opened near side is still a fine dot screen over a big part of the picture (`still-behind-a-house-1.png`). The EP asked for a look at this afterwards: the near wall gone inside a round opening and solid outside it, as the house next door already is.
- Buildings on the flat backdrop strip (not the tile ground) go see-through whole, as before.
