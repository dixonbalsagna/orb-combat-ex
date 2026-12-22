# What a cheaper second pane would give up (Camera, 2026-12-21, on paper)

For the EP. Performance's row 2: a full second pane costs 2.5 to 3.1 ms mean against a limit of 2.0 (docs/perf/speed-rows-1-2.md). Nothing here was run. The split of the cost is an estimate from the code at 2d8cf615f and from two earlier readings of other scenes.

## The answer

**It needn't give up anything Orb would see.** The second pane does work for things that aren't in its picture. Leaving that out is the whole plan. Whether it gets under 2.0 can't be told until the pane is timed by piece, because the parts I can name don't add up to the full cost.

**Two things about the 2.5 to 3.1:**

1. **It probably reads low.** The ground's tile fill gives time back when a frame gets longer: half of every millisecond (`TILE_FILL_ROOM` 0.5, in `_fill_slice`). So a pane that does 1 ms of work lengthens an uncapped frame by about 0.67 ms. Turned round, 2.5 to 3.1 is about **3.8 to 4.7 ms of work** (*arithmetic*, for the fill between its 0.75 and 6 ms limits). On a 60 Hz screen the fill is already at its least, so the pane costs its full work there. Rendering's fill-pace fix will change this reading even if the pane stays the same, so the "before" has to be taken with that fix in or out on both sides.
2. **It compares different moments** of the match, as Performance says. `--nosplit` is the control.

**The partner inset isn't cheap as built.** The budget table hopes for "the cheaper inset in place of a full second pane". The inset is smaller, but it goes through the same `PaneWorld.render`, and nearly all the cost is there, on the main thread. The graphics card takes 0.07 ms of the frame. So on this PC a small strip costs about what a full pane does, and more in a Pile-On, where it also poses all 13 bodies. The cuts below help both.

## Where the work goes

| Part of the second pane | Estimate, plain match | Shown in the pane? |
| :--- | ---: | :--- |
| Both fighters posed and dressed (`FighterView.update`) | 0.4 to 0.7 ms | Usually only its own fighter |
| Buildings visited for its view (`see_more`) | 0.5 to 1.0 ms | The list covers the whole screen. About half of it is behind the divider |
| Ground: tiles chosen, the sight line, bowls, scars, water marks | about 0.45 ms | Partly. The scar strip and the water marks are the same for every pane and are worked out again |
| Effects, particles, beams | about 0.3 ms | Culled by width, not by the divider |
| Cut-aways, lane marks, sky, sending it to the card | not read | Yes |
| **Total named** | **1.7 to 2.5 ms** | against 3.8 to 4.7 of work, so **1.3 to 3.0 ms has no name yet** |

The split's culling (docs/rendering/split-culling.md) used to leave out what's behind the divider. It only runs on the old ground: `PaneWorld.render` calls `cull_to` in the branch the tile ground doesn't take, and the tile ground never reads `vis_plane`.

## The cuts, and what each gives up

| Cut | Saves (estimate) | What Orb would see | Verdict |
| :--- | ---: | :--- | :--- |
| **1. Don't pose a body that's well outside this pane's picture.** The other fights' bodies already work this way (`OTHER_VIEW_MARGIN` 1.5 half-widths and 400 units) | 0.2 to 0.35 ms in a duel, perhaps 1.5 in a Pile-On strip | Nothing, if its eased turn and guard are set straight when it comes back inside the margin, before it reaches the edge | **Do first** |
| **2. Don't visit buildings behind the divider** | 0.2 to 0.5 ms | Nothing, with a margin for the divider's swing. A building must be brought up to date before it can show, or it would pop | **Do second** |
| **3. Work out the scar strip and the water marks once for all panes** | under 0.1 ms | Nothing. Same bytes | Do if the timing says it's worth it |
| **4. Rendering's own item C** (keep the building list while the view hardly moves) | Rendering's figure is for the first pane | Nothing | Theirs, and it helps here too |
| Draw the second pane at a lower resolution | About nothing: the card isn't the limit here | A soft half of the screen | **No** |
| Draw the second pane every other frame | About half | Half the screen at 30 a second beside 60 | **No** |
| Drop effects, crowds or shadows in it | Up to 0.3 ms | Hits without sparks in one player's half | **No** |
| Split later or join sooner | Fewer frames with two panes, but each costs the same | Smaller fighters. Orb and a friend tuned that line | **No** |
| Hold the partner strip as a still | Nearly all of it, while it's still | A frozen picture. It's what Reduce flashing does already | Not as the default |

Cut 1 is only for the second pane and the strip. The HUD, the target line and the flash views read the first pane's bodies, so that one keeps posing everybody.

## Who owns it

The code is Rendering's (`pane_world.gd`, `planet_view.gd`, `tile_ground.gd`) and Animation's (`fighter_view.gd`). Camera already supplies what the cuts need: `SplitFrame.visible_half_plane(i)`, with its margin for shake and the divider. I'd write the cuts as a park with grants, or Rendering takes them with item C, whichever the EP prefers.

## When there's a lane

1. **My own "before"**: the bench as Performance ran it, and the same with `--nosplit` after `--bench`. Three of each, interleaved, a new build's first run thrown away. The end hash must stay `cba568b562a0f2eb` on the commit it was read on, and both arms must match on any other.
2. **Timers on the second pane's pieces**, to name the missing 1.3 to 3.0 ms. Each cut's estimate above gets replaced by a reading before I write it.
3. **Cut 1, then cut 2**, each its own switch, off and on the same build. Stop when the mean is under 2.0 on the work, not only on the elastic frame.
4. **Proof that nothing shows:** the same frames drawn with the cuts on and off, compared pixel for pixel in the split, then a bench. If a frame differs, the cut goes back.
5. **The strip in a Pile-On** needs its own scene. The bench has no Pile-On and the window guard doesn't allow one, so that's a question for Performance.
