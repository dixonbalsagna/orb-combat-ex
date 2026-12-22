# open-ahead: houses that will be in the way open before they are in the picture

Rendering, 2026-12-22. Two readings held the copy: a body sent fast through a row of houses, and two beams meeting 40 body heights apart. Both failed for the same reason, and it is not the crashes or the beams.

**Apply:** `apply.patch` on main (cut on 696cf29c7, sha256 648bbeb28495). Five files, all Rendering's: render/core/look.gd, planet_view.gd, pane_world.gd, render/shaders/building.gdshader, render/tools/open_check.gd. No grants, no data, no switch: it changes only what see-through does. Walls-cut-open is cut to go on top of it.

## What flashed

- **The fast row.** The lens flies along with the body, 300 to 700 units behind the houses' fronts. A see-through house kept its bottom 40 units solid, so doors and wall in turn filled the foot of the picture and swept past. And each next house came into the picture solid, was asked to open there, and took 0.15 s to do it.
- **Two beams at 40.** When the beams meet, the lens pulls back and across in both halves to show it. The towers it backs past came in solid, hid the beams, and then opened.

## The change

1. **A see-through house near the lens has no solid footing.** From 700 units off the lens it is solid, as today; from 450 it is as see-through as the walls above it, with no doors or windows. One distance for the whole house, so it never changes along a wall.
2. **Houses a fast body is about to pass behind open while they are still outside the picture.** Only for a body faster than 2,000 units a second, as far ahead as he flies in 0.3 s. A house already in the picture is left alone: it opens when he is behind it, as today.
3. **While two beams meet, the whole stretch between the two fighters is kept clear, in both halves.** So the beams stay in sight from the first tick to the last.

A pack's bodies open nothing ahead. An aimed building still stays whole until the hit.

## The look (today above, the change below)

- `beams.png`: two beams meeting 40 body heights apart. Today towers come in solid over the beams; with the change you see the beams from end to end.
- `fast-row.png`: a body sent through a row of houses. Today walls, doors and footings fill the right half in turn; with the change you see the body, the rubble and the street.
- `house-looked-through.png` (open it at full size) and `house-turning.png`: the see-through house in an ordinary village fight, close up, and as it opens. **Approved by the EP by eye, 2026-12-22, as it is:** it still reads as a house you're looking through, and what's gone is the pale slab that hid where the fighters stood.
- `village.png`: **an ordinary fight in a village** (AI against AI, seed 21). **The same houses open as today, but this is a change you will see:** a see-through house close to the lens loses its solid footing as well, so you see the ground and the fighters' feet where there was a slab of wall and door. Its edges stay drawn. A see-through house further off keeps its footing (tick 390, on the left), and a house nobody is behind stays solid (ticks 100 to 220, on the left).

A second village fight (seed 4) looks the same in both, but for the ground's fine detail in its first two seconds. Today's code captured twice differs there in the same way, so that is the ground still arriving, not this change. The fighters' idle poses differ by a few pixels in the first 80 ticks of seed 21; today's own two captures show both.

## Do houses open for nobody?

**No.** Read over four AI duels in planet 7's town (seeds 4, 12345, 7 and 21; 2,700 ticks each; walls off, meet on), every house, every tick, both halves. A house counts as opened for somebody when it stands between the lens and a fighter, the stretch between the two, or two beams that meet.

| | today | the change |
| :-- | --: | --: |
| houses opened in the picture | 37 | 38 |
| of those, opened for nobody | 0 | 0 |
| ticks a house in the picture was open before anyone was behind it, all told | 0 | 11 |
| ticks a fighter was hidden, all told | 138 | 123 |

The 11 ticks are the change doing its job: a house coming into the picture already open for a body about to pass behind it.

## Flash (both modes, the hidden window's own frames, 960x540, every proof HOLDS; the limits are 2.5 for the main count and 3 for the 15% area)

| scene | mode | today: main, area, two-second | the change |
| :-- | :-- | :-- | :-- |
| a body sent fast through a row | normal | **3.5, 5.5**, 0.5 | 0.5, 0.5, 0.5 |
| a body sent fast through a row | reduced | 2, 2, 0.5 | 1, 1, 0.5 |
| two beams meeting at 40 body heights | both | **3, 3.5**, 0.5 | 1, 1.5, 0.5 |
| two beams meeting at 20 | both | 2, 2, 0.5 | 1, 1, 0.5 |
| village fight, seed 21 | normal | 1, 1, 1 | **1.5**, 1, 1 |
| village fight, seed 21 | reduced | 1, 1, 1 | 1, 1, 1 |
| village fight, seed 4 | normal | 1, 2, 1 | 1, 2, 1 |
| village fight, seed 4 | reduced | 1, 1, 0.5 | 1, 1, 0.5 |
| sent through a row of houses at an angle | normal | 2.5, 2, 1 | 2, 2.5, 1 |
| sent through a row of houses at an angle | reduced | 2, 2, 1.5 | 2, 2.5, 1.5 |
| into a tall tower and held | normal | 1, 1, 0.5 | 1, 1, 0.5 |
| into a tall tower and held | reduced | 1, 1, 0.5 | 1, 1, 0.5 |
| sent through five towers | normal | 2, 2, 2 | 2, 2, 2 |
| sent through five towers | reduced | 2, 2, 1 | 2, 2, 1 |
| sent through two, knocked back off the third | normal | 0.5, 0.5, 0.5 | 0.5, 0.5, 0.5 |
| sent through two, knocked back off the third | reduced | 0.5, 0.5, 0.5 | 0.5, 0.5, 0.5 |
| glancing off one face, then another | normal | 1.5, 1.5, 0.5 | 1.5, 1.5, 0.5 |
| glancing off one face, then another | reduced | 9.5, 9.5, 0.5 | 9.5, 9.5, 0.5 |
| sent straight through houses, hard | normal | 0.5, 0.5, 0.5 | 0.5, 0.5, 0.5 |
| sent straight through houses, hard | reduced | 0.5, 0.5, 0.5 | 0.5, 0.5, 0.5 |
| sent straight through houses, soft | normal | 2.5, 2.5, 0 | 2.5, 2.5, 0 |
| sent straight through houses, soft | reduced | 1.5, 1.5, 0 | 1.5, 1.5, 0 |

Red is 0 everywhere. **What rises:** the first village fight's main count in normal mode, 1 to 1.5, and the angled send through a row of houses, its area count 2 to 2.5 in both modes. All stay under the limits.

**The 9.5 at the glance is the same today.** It is player 1's button card blinking, ticks 61 to 123, not the houses. UI's fix is on main (2f1e5b326); these trees are older.

The fast row was read twice, the second time with both versions started from empty settings, with the same numbers.

The frames were deleted by the reader; the numbers and the guard's proof are what count (RL-469 (c)).

## Gates

**The tree:** the copy's-setting checks, the readings and the captures ran on main f3cb4adfe with Orb's state and the meet without walls. The five files this patch touches are the same there as on main today; other files have moved on since.

**The control:** the same check with the change's code switched out fails on exactly its four new rows (a house ahead of a thrown body, only one not yet in the picture, the stretch between two beams, the footing's distances).

**The copy's setting** (Orb's state, walls off, meet on, see-through on): 27 of Rendering's checks and determinism pass, each by its own last line and a real exit code: open, sweep, back, pane, tile, shape, depth, flash, flash_reg, after, cue, drawn_place, ground_link, ground, stage, patch, sky, fore_line, crater_still, ground_marks, shadow_share, hud_words, lane, flight, dev_keys, horde_draw, drawn (`--tiles`), and determinism with its intro run. CI's data job passes on main (696cf29c7) with the patch: 46 steps, 0 failed.

**Main's setting:** not run with this patch when it was parked (the EP's order, to save time). **CI covers only part of it:** crater_still, drawn_place, fore_line, ground_marks, shadow_share, sweep, tile and determinism, on every push. open, pane, back, stage, patch, flash and flash_reg run on it next; their result is added here when it is in. The other thirteen have not been run on main's setting with this patch.

## Cost

One more test of the nearby houses on ticks when a body flies faster than 2,000 a second, and up to 11 more points in the usual one while two beams meet. In the shader, one value a building worked out in the vertex stage. No timing taken yet (the quiet-window rule).

## After it was parked (2026-12-22)

Main's setting (696cf29c7 with this patch): open, pane, back, stage, patch, flash and flash_reg pass.

On the copy's candidate (03c08c13e in Orb's state): the fast row reads 1.5 / 2.5 in normal and 0.5 / 1 in reduced; the beams at 40 read 1 / 1.5 in both modes; red 0; every proof holds. The fast row in normal is higher than on the older tree (0.5 / 0.5), around ticks 34 to 39, as the body passes trees close to the lens. What raised it hasn't been traced.
