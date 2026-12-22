# Two-player Pile-On: one player down, the other's pad drops out (QA, 2026-12-21)

Game Design read in the code that the run then carries on with nobody in it until the time limit. **True.** Run once headless through the real menus at `8f7bffde2` (same game code as `6757542b3`), Orb's state (57 keys, 0 wrong), with scripted pads. Log: [run.log.txt](run.log.txt); case: [case.gd.txt](case.gd.txt).

Set up: two players join a Pile-On; player one is put down by the sim's own call; player two's pad is reported gone by the same call the engine makes.

| Step | What the run shows |
| :--- | :--- |
| Pad drops | The game pauses with "Player 2's controller disconnected, reconnect to carry on". Rows: Resume, How to play, Settings, Feedback, About, Menu, New, Quit |
| Resume, without the pad | Allowed. Player two is taken off the field, player one stays down. No card, no notice |
| 20 s later | Still going: wave 1, nobody felled, neither player in, the clock running |
| The time limit (18:00) | The run ends as out of time and the end card comes up. The clock was moved forward to the limit, not waited out |

So a person who presses Resume sees a fight with no one to play it: their friend's fighter gone and their own lying down, for up to 18 minutes. The ways out are reconnecting and pressing a button to join (from the code, not run), or Start and then Menu, New or Quit. Not seen: the picture (headless), and whether the "press any button to join" line shows.

From the code, not run: "Hand player two back" while player one is down takes the same path, and so does the mirror case (player two down, player one's pad gone).

## A second fault found on the way: the Pile-On end card errors every frame

While the end card is up (both endings tried: all down, and out of time), `SplitFrame.screen_pos` and `shows` (`render/camera/split_frame.gd:130`, `:179`) throw "index out of bounds" every frame (8,895 errors in my first try). The arrays hold two panes; `ui/hud/ui_hud.gd` `_over_place` asks for an anchor for **every body** in `hub.models`, enemies included, and `render/core/main.gd` `_hud_anchor` passes the body number on as the pane number. It happens with one player too. A released program prints nothing for it, which is why my earlier smoke runs read 0 script errors; what it does to where the card stands there has not been looked at.
