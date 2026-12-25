# One height a body

Rendering, 2026-12-25. `render/core/tile_ground.gd` (`surface_here`, `_bowls_round`), `render/core/pane_world.gd`.

A body's feet stand on the ground its pane draws, and its shadow lies on the same ground. Both ask the tile ground how high that is (`surface_at`): it finds the triangle under the body, and works out the three corners as the shader does, with every crater near the camera tried at each of them.

That was done twice a body in each view, and in a fight among craters most of the work was craters that don't reach the place. Now:

- **Once a body.** `surface_here` keeps the last place asked and its height for the frame, so the shadow takes what the feet got. Each view has its own: another pane draws other triangles.
- **Only the craters that can reach it.** `_bowls_round` lists those within a crater's own rim of the place, with room for the triangle's corners. They are added up in the list's own order, so the sum is the same number to the last bit.
- **The near ground's settings are read once** for the three corners instead of three times.
- **A body off the screen isn't asked for.** It takes the shared lift, as a body high in the air does, and its shadow too. "Off the screen" is the rule `_draw_others` already has, with its margin.

`body_height_check` holds the picture: at every place it looks, the height must be the same number, bit for bit, as with everything worked out the old way, in two views, with more than thirty craters round the two players. `--as-before` and `--few-craters` are its controls.
