# The scatter clip's 3 at 1024x768 half scale (A ready to land; B is in lead-room's park)

**The reading.** pileon-scatter-night-2p (two players in a Pile-On at night, reduced flashing, Orb's state) reads 3 at 1024x768 half scale on main. That's over the gate. At full scale it reads 2, and at 960x540 2.5 and 2. Tools' bisect put it on the calm panes.

**What makes it.** The calm picture's pace limit (`CamParams.POC_TWO_PACE`, 1.0 widths a second): how fast the one view takes up the pace both players share.
- In this clip the pair flies together across the lit town at night, and the picture follows at the full 1.0. The town's lights cross the frame fast enough to read 3.
- One part at a time (results.txt, round 1):
  - the panes off: 2.5;
  - the panes' own pace: 2.5;
  - the open hold off: still 3;
  - the pace limit at 0.7: **2**, with the panes on.
- Round 2: 0.8 and 0.85 also read 2. So the line sits between 0.85 and 1.0 in this clip.

**Lead-room meets the same line.** Lead-room (parked) lowers the pace to 0.7, but lifts the limit to the pair's whole shared pace while their middle is outside its box. Here the lift brings the 3 back: its own results read 1024x768 half scale 3. With the lift capped at 0.85 widths a second the clip reads 2, and lead-room keeps most of its gain:
- 16 matches: the pair's middle is in an outer third 2.1% of the time (worst seed 4.1%);
- uncapped: 1.5%;
- main today: 5.0% (worst seed 10.5%).

**Two pieces, which fit together.**
- **A, for main now: `scatter-pace.patch`.** POC_TWO_PACE goes from 1.0 to 0.85, with the reason in the comment.
  - Rows: pile_calm_check 66 of 66 in both states.
  - Cost: the pair's middle in an outer third on the row's two seeds goes from 6.9% to 7.4% on main's data (limit 8%). Orb's state: 0.8%.
- **B, for lead-room's re-cut.** Cap the lift at a new `POC_TWO_LEAD_MAX` 0.85 widths a second (one constant and one `minf` in `_two_pace_cap`). Lead-room's own pace of 0.7 stays.
  - If A lands first, lead-room's patch is re-based onto it: one line, its 0.7 over A's 0.85.
  - Rows: pile_calm_check 66 of 66 in both states.

**My recommendation.** A now, B folded into lead-room. Both make the follow a little slower when the pair flies together. B keeps lead-room's lift for the pair drifting off-centre, up to the same limit.

**The EP's pick (2026-12-17): both.** A lands first; B is folded into lead-room's re-base (`docs/camera/pending/lead-room/`, applied after A).

**A's gates (results.txt, end).** A applies to HEAD c348cfbc9 (the tilt in); the gates ran on 148aa9816 in Orb's state.
- target_frame_check 36 of 36 in both states; pile_calm_check 66 of 66 in both.
- The look gate passes. On the scatter clip's pair flying together, the frame trails them by a few pixels for about a second (ticks 60 to 110), and nothing is worse. The stills stay in scratch because they show the fighters.
- Flash: the seven two-player clips, both modes, both sizes, full and half scale.
  - **scatter, reduced:** passes everywhere now: 960 2.5/2, 1024 2/2 (HEAD 2.5/2, 2/3 over the gate).
  - **scatter, normal:** still fails, lower than HEAD: 960 2.5/4, 1024 3.5/4 (HEAD 4/5, 4/4).
  - **apart:** as HEAD in both modes (reduced 960 3/2, 1024 2/3 with area 4; normal 960 2.5/2.5, 1024 3/1.5).
  - **sky, noon, towers, town2:** 1.5 or under, as HEAD.
  - **town:** at 1024 full scale, area 3 against HEAD's 2 in both modes, and primary 2 against HEAD's 1 in normal mode (HEAD captured the same way on 148aa9816). Still a pass: 2.5 or under, and no sensitivity reading over 3. Every other town reading is as HEAD's.
- Still failing on HEAD and on A: scatter normal, and apart (reduced at both sizes, normal at 1024). That's Camera's chase for after.
