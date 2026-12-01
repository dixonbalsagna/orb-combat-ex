# Box-turn: edge with the body's extents, run records (Simulation, 2026-12-01)

**The fix.** Encounter's review found the flaw: a turned footprint read by a bare line at `faceZ`, its extreme depth, touches only a corner, and rounding flips between that corner and the bounding box. `SimBox.edge` and `farEdge` now read the line with the body's extents (SimDepth's). The patch is `box-turn.patch` `e703364a`; the grant, `e63e62e3`, is unchanged. The tree is a clean export of 02fc5163 plus both patches. Runs were headless, below normal priority, one Godot job at a time, with a fresh data folder each.

- `box_turn_check.txt`: 0 failed, with two new rows.
  - edge and farEdge don't jump at a turned footprint's extreme depth: 4,980 reads, worst 0.004 units.
  - edge is where a body's box sampled along the line first meets it: 138 buildings, worst 0.25, the sampling step.
  - It also counts Encounter's finding: a bare line at the extreme depth falls back in 786 of 1,660 reads, a median 174 and up to 680 units from the corner.
- `box_turn_check_negative.txt`: fails the 5 corner rows, as it must.
- `knock_wall_check.txt`, `launch_cone_check.txt`, `arc_check.txt`, `walk_check.txt`, `phrase_check.txt`, `chase_tap_check.txt`, `beam_ai_check.txt`, `swing_check.txt`: 0 failed, each.
- `golden.txt` and `golden-moves-vs-main.txt`: the same 5 planet matches move, from the same ticks (sha256 `fc04a821…`).
- `golden-moves-vs-before-the-edge-change.txt`: against the golden before this change (`e1cf1042`), only mirror-hero-flip s2 moves, from tick 12,000. That's the match whose flight is aimed at a turned footprint (from tick 11,908).
- `scripts/`: the two scratch edits (the module's `edge`, the check's rows).
