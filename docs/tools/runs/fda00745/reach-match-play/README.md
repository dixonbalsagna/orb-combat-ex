# reach-match-play: the keyboard check now plays on for 30 seconds (Tools, 2026-12-22; next friend copy only)

Patch: `reach-match-play.patch` (sha1 72a0ce37). Applies on 33f9253e7. `tools/first-run/reach-match.sh` only; the Linux check (both containers) and the Mac check run it.

## Why the picture stood still

Run 51037420297 reached a match and stopped there: the script pressed Escape to close a card, and with no card up Escape opens the pause menu. Every match stood paused at about 150 ticks.

## The change

- Escape is pressed only while the picture stands still.
- After the first report: about 30 seconds of the match (1800 frames) with three held moves and one attack, then a second report.
- It passes only if the second report is at least **900 ticks** later and the picture changed.
- On the Mac the moves are short presses in a row, not holds.

## Checked, and not

A stand-in program that behaves like the menus (no engine): with a card up 1965 ticks, passes; with none 1946, passes; with a match that stays frozen it fails ("0 ticks in about 1800 frames"). The dry run also caught a clash of variable names that would have made it wait for ever. **Not run on a runner.** It adds about 4 minutes per container (software drawing); the Linux job has 75.
