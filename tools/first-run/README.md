# The Windows program reading's driver, and what it assumes

`runner-program-read.ps1`, only in `.github/workflows/friend-read-windows.yml`. It starts the friend's program with the movie writer on, presses the keys of `key-pattern.json`, saves the match with F9, and the workflow reads the pictures and replays the saved match.

A wrong assumption here cost a 20,000-frame run on 2026-12-21: the driver waited for the picture to hold still during a live match, which never happens.

| It assumes | If false | Held by |
| :--- | :--- | :--- |
| The first screen holds still | the run stops with "no screen ever held still" | the run's time limit |
| A menu changes only when a key arrives | a lost key is counted as arrived | **not held** |
| A live match never holds still | waits after choosing the mode could run for ever | those waits are capped (900 or 600 of the game's frames) |
| "Moving" (5 of the last 7 pictures differ) means a match | an animated menu would pass for one | the saved match's events (`tools/flash/span_events.gd`) |
| Time is the movie's frames, 60 a second, however slow the runner | the pattern drifts | the movie writer's fixed frame rate |
| The game reads a key's place, not its meaning | the match takes no key | scan codes are sent with every key |
| Every seed starts in the same place, the town to the left | the pattern hits no buildings | the span's building lines, read per run |
| The pattern reaches each moment the reading is for | a PASS says nothing about that moment | the span names what was not reached |
| A long run fits the disk and the job | the run dies part way | the disk line at the start; time limit `1500 + frames / 2.2` seconds, at most 15,000 |

**The analyser's PASS alone is not a reading.** A still match passes. Read it only with the span beside it.
