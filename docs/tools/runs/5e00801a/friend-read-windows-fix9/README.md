# Probe round 9: the sim is alive; who is still? (Tools, 2026-12-21)

Diagnosis run 50737359534 (commit c108f888f, `diag` true, 1,800 frames, 31 minutes, free). The prints worked and **answered the first question**:

- **The sim ran the whole match, 2,100 ticks (35 seconds of game time), live the whole way:** no set-piece pause (`pause=0` at every sample), no intro (`intro=0`), **Pile-On wave 1, running (`over0`) at every sample, `ended=false`**, and **no `pause_start`, `pause_end`, `ko`, `match_end` or `clock_start` event at all.** So it is not a pause that does not end, and not a match that ended into a held scene (UI's second and the EP's idea). The tick count matches the frames after the card closed (3,593 frames, 1,499 of them before the match), so the sim and the recording keep pace.
- That leaves **a live match in which the picture hardly changes**: a rival (and the enemy wave) not moving, or the player not moving, or both, or something drawn still.

**fix9** (patch `friend-read-windows-fix9.patch`, sha1 above; applies on today's tree; 0 CR bytes by node count) adds to the diagnosis prints, once a second of game time: **both fighters' place, speed, state and health; how many ticks in the last 60 player one's keys moved the stick and how many pressed an attack; and the Pile-On run's bodies still up, sent, felled, the breather left and its live ticks.** (The counters are two `set_meta` counters named `dg_mv` and `dg_at`; the self-test lets `set_meta` through only for those two names, and still refuses a pause, quit, setter on the sim or write.) With those the next run says whether **the player's keys reach the sim** (move and attack counts above zero while the pattern flies and strikes), **whether the fighters move**, and **what the wave is doing**. The patched file parses (`godot --headless --check-only` after a clean import: exit 0). Self-test 37 checks; data job ok.

Not run on a runner. Diagnosis only: it can never be the reading.
