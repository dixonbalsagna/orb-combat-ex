# Box-turn: the street-lane sweep after a swing, run records (Simulation, 2026-12-01)

**The finding** (World's BOXTURNWORLD walks): after a swing, a turned building's drawn footprint can lie over a street lane. `SimFighter.contact` made no sweep in a lane (`SimDepth.clearStreet`), so a fighter sliding along a slanted wall into a lane walked through the drawn building.

**The fix:** the lane shortcut holds only while the line is the first frame's (`SimBox.lineTurned`). Once a swing has turned it, the sweep runs in a lane as anywhere else. It's in `box-turn.patch` `6edb6d8f`.

**The tree:** a clean export of 02fc5163 (`sim/` and `data/` unchanged on main since) plus `box-turn.patch`, the grant (`e63e62e3`, unchanged) and World's `box-turn-world.diff` (`e1914e73`). Runs were headless, below normal priority, one Godot job at a time, with a fresh data folder each.

- `box_turn_check.txt`: 0 failed, with the new lane row. 8 walks (4 at 30°, 4 at 45°) start in a street lane at a depth where a turned footprint reaches into it. All 8 are stopped by the drawn wall: 0 ticks inside it, and each meets it.
- `box_turn_check_without_the_lane_fix.txt`: the same check with the lane gate taken back out of `fighter.gd`. The lane row fails: 0 of 8, 965 ticks inside the drawn footprints. So the row catches the fault.
- `box_turn_check_negative.txt`: the negative control fails the 5 corner rows, as it must.
- `box_turn_world_check.txt`: World's BOXTURNWORLD, 0 failed. Its wall rows still stop counting a walk that enters a lane (4 do). With this fix World can count them.
- `swing_check.txt`: 0 failed.
- `golden.txt` and `golden-moves-vs-main.txt`: the full tree moves 7 entries, World's table exactly (sha256 `e3d6e4c1…`):
  - `intro`;
  - swap s1 from 5,880;
  - mirror-villain s1 from 1,800;
  - mirror-hero s1 from 240;
  - default-flip s2 from 15,360;
  - swap-flip s2 from 6,120;
  - mirror-hero-flip s2 from 12,000.
- `golden-moves-lane-fix-alone.txt`: the full tree with and without the lane gate: no entry moves. No golden match has a fighter in a lane beside a turned footprint, so the lane row is the fix's proof.
- `scripts/`: the runners (`bt_lane.sh`, `bt_full.sh`) and the two scratch edits.
