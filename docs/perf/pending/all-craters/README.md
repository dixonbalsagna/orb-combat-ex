# Drawing every crater (QA's CR-4): the ways, one picked, a patch for Rendering to judge (2026-12-21)

Performance and Platform, at the EP's request. **Not applied, not run, not parsed by Godot, not looked at on screen.** `git apply --check` passes. Rendering owns the files and the decision. Costs are arithmetic and guesses unless marked measured.

## Today

The tiles carry everything but the craters' bowls. The vertex stage draws the 16 bowls nearest the camera (bodies' first), and each vertex tests all 16 three times (height and two slope points). The rest of the craters are flat ground, and which 16 changes as the camera moves. Things standing are placed against **all** of them, so where one isn't drawn they float or sink.

The work is per vertex, so 720p against any other size changes little: about 200 tiles of 784 vertices, 160,000 a pane (400,000 at the cap).

## The ways

| Way | Every frame, integrated graphics | On the new crater's frame | What a player sees while it catches up | Memory |
| :-- | :-- | :-- | :-- | :-- |
| Bake older craters into the tiles, newest 16 live | as today | re-bakes of every tile the retired crater touches (a whole bake is 26 ms a tile, measured; budgeted): seconds for a wide one | it must stay live until its tiles are done, or it pops; the wall tone and rim colour need the crater's own slope, which a tile doesn't carry: a colour change at hand-over; small craters vanish from coarse tiles | none new |
| A list per tile | every vertex tests all craters over its whole tile; a far tile is 12,800 units wide and holds a whole fight | test up to 800 tiles, 0.5 to 1 ms (guess); each stored tile builds its list | nothing, if the list is written with the tile | about 0.5 MB |
| One table, every vertex reads all | 200 craters: about 100 million tests a frame. No | one upload | nothing | under 0.1 MB |
| A baked crater-height layer per tile | fixed, the cheapest: a few reads a vertex | the processor bakes every node of every tile reached | the same hand-over as baking; the shape changes where the mesh is finer than the stored nodes | about 5 MB |
| **Cells keyed to the planet (picked)** | 1 read; then 3 reads and 3 tests for each crater over that spot | the crater is listed in the cells it reaches, and about 0.5 MB is uploaded | **nothing is ever refilled**: tiles come, go and re-bake under it | about 2.2 MB on the card, 3 MB beside it |

**Why this one.** It does not depend on the camera or the tiles, so nothing can pop when either changes, and it draws each crater with the same formula as today, so the look and the opening are unchanged.

**Cost of the pick.** Against today's 48 tests a vertex (a guess of 0.5 to 1.5 ms on integrated graphics): cheaper where fewer than about 8 craters overlap a spot, which is nearly everywhere; up to about twice today where 16 or more are piled up. On the crater's frame, cells by size: radius 150: about 4 to 7; 600: 24; 1,700: 110; 6,100: 1,160; 8,320: 2,100. A common crater is well under 0.1 ms of script; the widest perhaps 2 to 4 ms (guess).

## The patch (`all-craters.patch`)

- `render/core/bowl_table.gd` (new): the cells (6 faces of 64 by 64), each a chain of the craters that reach it, and the craters' numbers, in two texture arrays. It also drops craters a rollback took back or replaced, and hides one a later record supersedes.
- `tile_read` and `tile_vertex` shaders: the 16-slot arrays give way to the walk of one chain.
- `crater_still_check.gd`, `feet_check.gd`: their copies of the vertex stage now read the table.
- `render/tools/bowl_table_check.gd` (new): 300 craters, 4,000 places with cell edges and cube corners, the walk against the plain sum; `--negative-control` must fail. **Not in CI**: that line is Rendering's or Tools'.

I checked the cell geometry in a Python copy of the listing and lookup: 0 of 300,000 places at craters' edges missed. My first figure for the cell test (the square's root of 2) missed 22, because cells at a cube corner are skewed; the patch uses 1.7.

## What a player would see

- Every crater, from any camera and at any distance, opening over a quarter second as now. None appears or vanishes as the camera moves.
- Where more than 16 were near: more holes, rims and earth colour on screen than before, and things there no longer floating over flat ground.
- No fade, and nothing drawn twice.

## Risks to judge

- **Never compiled.** Two more textures read by the vertex stage (check the unit count on the Compatibility renderer); `tile_field.gd` preloads a script that names `RenderTileField` back; the new files get their `.uid` on import.
- **Far small craters** are now drawn on coarse mesh, where their outline may shift as tiles change level. It happens today for the 16; it could now happen to more. Needs a look and `crater_still_check`.
- **Past 128 craters on one spot** the oldest are not drawn there, with a possible step at a cell's edge. Past about 196,000 cell entries (thousands of craters) the older half is dropped.
- Both panes of a split share one table.

## Found on the way (not fixed here)

The water sheet asks for the bowls (`water.gdshaderinc`), but its material is never given them, so that line has never run: the sheet lies as if no crater were dug. The patch writes it as what it does. It looks like part of QA's CR-1 and CR-2; Rendering's and World's to decide.
