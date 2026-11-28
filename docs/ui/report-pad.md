# The report panel on a controller (UI & UX, 2026-11-28; X-21)

**Reached with the pad alone:** the pause menu's "Send feedback", and the match-over card's. (View + RB still saves a report at once, mid-fight.)

**Inside the panel:**
- one choice is lit with a yellow ring set off from it (an outline with a dark edge, so it reads by shape);
- the d-pad or the left stick moves it: left and right walk the choices, up and down go to the row above or below;
- **A** takes it: a tag on or off, SAVE REPORT, COPY REPORT, SEND, CLOSE;
- **B** closes the panel, or goes back from the second page; **Start** closes it;
- after a save or a copy the ring rests on CLOSE.

The text box no longer takes the focus when the panel is opened by controller (it was reading the d-pad as its caret). Typing a note is by keyboard, or by clicking the box; a report saves without one. A key or a click takes the ring away.

**Checks:** `hud_check` (`_report_pad_rules`) and `ui/tools/report_pad_walk.gd`, which walks the real game with controller events and reads the saved file back.
