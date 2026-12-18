# "If your friend is down at the end, you both still win." (Legal RL-413, line 7 of the Pile-On page)

QA, 2026-12-18, for the EP. **It is so.** One run, two players, wave 8: player one up and player two down when the last pack body fell. The run ended as cleared, and the result card said so for both.

## The run

Orb's copy 454c53c0 (same unpacked copy as the smoke), fresh data, headless, simulated pads, below normal priority, one run (exit 0, 416 s). Pile-On with one player; player two joined by a press; both played by the probe's bots. Wave 8 began at tick 18,939. **300 ticks (5 s) into wave 8 player two was put down by the sim's own down call** (`DirHorde._down`, the call a landed pack blow makes: phase 7, downs 1, the `horde_down` cue), the one thing the probe wrote to the sim; a blow landing at that moment is not needed for the rule, only the state. Player two stayed down for the rest of wave 8 (3,252 ticks, 54 s), as the rule says (a downed partner gets up only at a wave's end, and the last wave ends the run).

| At the end (tick 22,491) | Read |
| :--- | :--- |
| Run state | `over = 1` (cleared), wave 8, 497 felled |
| Player one | up (phase 2), never down, 1,438 of 1,600 |
| Player two | down (phase 7), downs 1, **still down after the run**, 1,488 |
| Result card | headline **Wave 8 cleared**; line **"Loupe was down, and shares the win."** (`prompt.horde_cleared_partner`) |

So the run ends as a win, not as "down" (`over = 2` needs every player down), and the card shares the win with the downed partner by name. The line says "you both still win" in the page's words; the card's words are the game's own.

## The rule, in the code

`DirHorde._cleared`: the last wave ends the run as cleared (`_end(S, 1)`) before any partner is got up; `DirHorde._down` ends the run as down only when no pad's seat is still up; `UiEventHub.horde_line`: a cleared run with two seats and a down one reads `horde_cleared_partner`. These lines and the Pile-On data (`down`, `waves`) are unchanged from 454c53c0 to HEAD (checked by `git diff`), so the run holds for today's main.

## Not covered

One run, one seed, with the down put on by the sim's call rather than a natural blow; no picture seen. A natural down in wave 8 and a partner down for only part of the wave were not run. The first attempt (`exit=124`) was a parse error in my own probe (the wrong class name for the down call), fixed and rerun; it ran nothing.

Files: `scripts/partner_case.gd.txt` (the case), `logs/partner.txt` (the run's `Q` lines).
