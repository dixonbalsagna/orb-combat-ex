# The re-bake asking at a big crater: a patch for Rendering to read (2026-12-21)

Performance and Platform, at the EP's request. **Not applied, not run, not even parsed by Godot** (no runs tonight). `git apply --check` passes on cec39fd8e. Rendering owns the files and the decision.

## The problem

`RenderTileField._mark_ask` finds the tiles a new record reaches by walking points over its whole footprint at four levels, all in one frame. The points grow with the square of the reach: at medium about 300 for a 600-unit bowl, 1,500 at 1,700, 16,000 at the meteor's 6,100, 30,000 at 8,320. Nothing caps it. The bakes it asks for are budgeted; the asking is not. What a point costs is unmeasured.

## The fix: ask by tiles when that is less work

There are never more than 800 stored tiles (`POOL`). When the point walk would read more points than there are tiles, walk the tiles instead and take each one whose middle is within the mark's reach plus a margin of one tile. Small marks (beam burns, scuffs) keep today's path exactly.

**I did not add the per-frame cap you asked about, on purpose.** With the walk held by the number of tiles there is nothing left worth spreading, and spreading the asks would mean some tiles are not yet marked while their neighbours bake, which is a new way to get a seam.

| | Today | With the patch |
| :-- | :-- | :-- |
| Work to ask, small mark | up to a few hundred points | the same |
| Work to ask, meteor | about 16,000 points | at most 800 tiles (a guess: 2 to 4 ms) |
| Which tiles are asked | those the points land in | every tile with a node in reach, as today. The two can differ by a tile just past the reach: no node there is in reach (`_reached`), so it changes nothing (`_part_into`) |
| When they are due | at once within 400 units of a body, up to 60 frames farther out | the same |
| Order of two tiles due together | finer first, then the order the points found them | finer first, then nearest the crater's middle |

## What the player sees during the wait

**What they see today.** Nothing is deferred that is not deferred now. The crater's shape is drawn by the vertex stage from the bowl list on the crater's own frame (opening over a quarter second, at once under a body's feet), for the 16 bowls nearest the camera. The tiles' stored detail under and around it (the level floor, grooves and rubble) re-bakes over the following frames: ground within 400 units of a body first; farther ground becomes due within 60 frames. How long a very big crater's full set takes to bake is set by the fill's budget (0.75 to 6 ms a frame), not by this patch: with hundreds of tiles it can be many seconds (unmeasured). No fade, no change of shape, and the same order or better. **I have not looked at it on screen.**

## Before landing it

1. `render/tools/rebake_reach_check.gd` as it is, then with `--by-tiles` (the patch adds the word: every mark takes the new path, and every stored node must still equal a whole bake), then `--negative-control --by-tiles`, which must still fail.
2. `render/tools/crater_still_check.gd` and its two controls (CI has all of these).
3. My timing, in the quiet hour, off against on: `node docs/perf/tools/pileon-chase/ground-bench.mjs prepare --dir <new> --on-patch docs/perf/pending/mark-ask/mark-ask.patch`, then `run`.

**Risks.** The margin is one tile's width; if a check row fails, the margin is where to look. Per asked tile the work is unchanged (`_reach_rect`, `_ask_rebake`), and `_rebake_waits` still looks at every waiting tile against every body each frame: with hundreds waiting that may be about a millisecond (a guess). The bench times both.
