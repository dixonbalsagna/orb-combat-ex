# Does a trial beam's carry-on end in frame? (2026-12-01, main f35baaa5, read only)
The EP's ask, after Game Design's wave-1 balance read, section 6 item 6. With the beam trial on (`beamPlays.space.enabled`), a trial beam whose front stopped (at the ground or its reach) carves on along its line to the old beam's length, over 0.22 s (`DirBeam._carveOn`). VFX will draw it. At the usual framing, does its end land in frame?

**How it was read** (`carry_on_frame.gd.txt`):
- 24 AI matches (seeds 1 to 24, both slots the computer, up to 7,200 ticks), through the rig with chase_rush_check's flags, normal and Reduce flashing.
- On the tick the carry-on reaches its end, the probe tests whether the end point is drawn, and whether the stopped front was: on the screen, and in a split on its own pane's side of the divider.

| | Normal and reduced (identical) |
| :--- | :--- |
| Trial beams | 75; 24 stopped on a body, so none of those carries on |
| Carry-ons | 28; 19 after meeting the ground |
| End in frame | **0 of 28** |
| Misses after the ground, by edge | right 12, left 6, bottom 1 |
| How far past the edge (widths) | median 3.97, 90th percentile 4.70 |
| Front already off the screen where it stopped (ground) | 16 of 19 |
| End under the ground (ground) | 16 of 19 |
| Carry-on length (widths at the drawn zoom) | 0.8 to 5.3, median 3.25 |
| Layout at the end | merged 18, split 6, opening 1, closing 1, swing 1, slam 1 |

**Read:**
- The carry-on is almost never seen at the usual framing.
- The front that meets the ground has usually already left the picture: the stick beam flies past the frame before it hits the ground.
- The carry-on then runs on another 3 widths or so, mostly into the ground, ending some 4 widths past the edge.
- Falls credited to it happen off the screen, as Game Design's note feared ("buildings falling with no beam reaching them").

**Not proven:**
- The rig flags are chase_rush_check's, not the game scene's full set.
- The level is the default AI, not Encounter's easy, medium and hard.
- Nothing was captured.
