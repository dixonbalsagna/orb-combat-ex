# Smoke of the built copy of 03c08c13e, 2026-12-22 (QA)

The Windows zip, sha256 `1d8b57f6caafbd932796cc1a321bf35bd001d9226840a42e3959b7b56805c774` (matched), unzipped fresh into separate folders, driven by `docs/qa/pending/copy-smoke/` headless. No window was opened and no network screen. The built program prints no script errors, so "no errors" rests on exit codes and the two runs on the tree (end card, rehearsals).

**No crash, no failed exit.** A fresh unzip reaches a two-player Pile-On; a full match ends on its card (wave 4 cleared) and quits from the pause list; Play again keeps both players. Buildings are met in town, none by a player's body.

## Orb's page, line by line

`page-lines.txt`. Six true, one not.

| Line | Result |
| :--- | :--- |
| Enemy attacks, Normal and Slower | True. 69 and 40 wind-ups a minute, one run each |
| Four waves by default, about five minutes, host can change it | True as to the waves. Length: my two scripted players took 6:42 and 6:53 |
| A held beam fires as a beam after an exchange ends | True, 8 of 8 |
| One loading bar; B late in it keeps the match | True |
| The map stays on screen | **Not true on the default setting** |
| A fallen building leaves a mound | True, 8 of 8 houses brought down by the probe on whole ground, about half a body height |
| Quitting from the pause menu after a match | True |

## The map

The **Planet map** setting's default, Auto, gives way to the control list under it (`ui/core/ui_layout.gd`, `compute`). In a two-player match it blinked in the first 14 s only (`map-off-two-players.txt`, frames at 60 a second): the longest 1.75 s, four of them under 0.2 s. None after that in the 6:53. With **Medium** picked, the same opening never dropped it (`mapmed-verdict.txt`); its one stretch is the first instant, before there is anything to draw. Orb has reported the map vanishing before. UI's fix is tested against this.

## Also

- GB-035: one body met the same face of one building on two ticks running (`double-hit-gb035.txt`). Once in 40 hits.
- Not looked at: anything seen or heard, a real controller, a network match, frame rate.
