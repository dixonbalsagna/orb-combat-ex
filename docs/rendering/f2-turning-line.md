# F2 on a turning line (plan, paper)

Rendering, 2026-12-16. F2 (`RenderTileGround.planet_line`, park `docs/rendering/pending/crater-still/`) keeps a still crater still while the camera moves. It does so by fixing the sight line's points to the planet. Game Design's in-wave turns (ruling of 2026-12-15, 83059c300) will make swings common, and in a swing F2 falls back to today's line. This page says why, and how F2 can follow a turning line.

## Today, in a swing

- The line's points go back to 64 points about the camera. They are read again every 4 frames (`TILE_PROFILE_FRAMES`) or after 128 units of travel (`TILE_PROFILE_MOVE`).
- Between reads, the shader reads a line taken at another place and another heading.
- So during a turn the held ground in front jumps every few frames: the crater quiver returns for as long as the line turns.

## Why F2 can't simply hold

- F2's points lie on one great circle, the kept line (`RenderLineMarks`), at whole spacings along it.
- In a turn the circle itself moves across the planet. A fixed set of planet points is no longer on it, and the kept line is laid again each time its axis moves past `AXIS_TOL`.

## Plan A: points from the pivot, two reads blended (recommended)

1. **Fix the points to the pivot.** A swing turns the line about the fight, the pivot. Put the points at fixed distances from the pivot along the line as it is now, with the spacing from F2's ladder. A point near the pivot hardly moves in a turn; a far one sweeps with it. Every point moves smoothly and none re-snaps, so the line changes continuously while the line turns.
2. **Keep the previous read.** Read every 4 frames as today, but keep the read before as well (a second 128 × 6 texture). The shader moves from one to the other over the 4 frames, by the frame's fraction of the interval.
   - This is the held ground's shape easing, not a fade: what the eye sees is the ground settling, not a picture dissolving.
3. **Cost.**
   - The reads ask the store directly during a turn, because the kept columns lie along a fixed axis.
   - Today that is 64 points every 4 frames, 1 to 1.8 ms a read inside a crater (`docs/perf/crater-floor-reads-2026-12-02.md`). At 128 points it is about twice that: on average roughly 0.5 to 0.9 ms a frame, only while turning.
   - Keeping 64 points during a turn costs what today does; the line is then coarser for the turn's length.
   - In the shader: one more texture and 4 more texel reads a vertex in front of the plane.
4. **Size.** About 80 to 100 lines in `tile_ground.gd`, `tile_read.gdshaderinc` and the check's twin. Add a swing row to `crater_still_check`: a turn staged with `RenderTileGround.shown`, as `fore_line_check` does, in which a still crater's front moves smoothly. Then the look gate on a real swing clip once Game Design's turns are built. About half a day, plus one gate run.

## Plan B: the planet's own ground, no line (later, if ever)

- Read the held ground's line from the tile field itself: the height at the projected point straight from the planet's arrays and the bowls.
- That is fixed to the planet in any turn, and needs no reads at all.
- But a vertex would have to look up another place's tile (a new index texture, planet cell to layer). And the anti-fold window takes up to 33 taps a vertex.
- That is too much for today's vertex stage. It is worth it only if the window can be built into the field, or the near ground moves to a coarser mesh.

## Order

Plan A after F1 and F2 are on and Game Design's turns are built, so there is a real swing to gate on. Until then the quiver comes back only during a turn, at today's level, never worse.
