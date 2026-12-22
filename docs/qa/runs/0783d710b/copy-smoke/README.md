# Smoke of the second copy, 0783d710b, 2026-12-22 (QA)

The Windows zip, sha256 `7979a32ba8c1cd06be0bb9d0921afd6c438a9bf58467f126c787f211007046f0` (matched), unzipped fresh into separate folders and driven by `docs/qa/pending/copy-smoke/` headless. No window was opened, no network screen, nothing looked at or heard. Script errors are only countable on the tree run (the end card); the built program prints none, so "no errors" rests on exit codes.

**No failure.** Every case ran to its end and exited cleanly.

## The four page items

| Item | Result |
| :--- | :--- |
| A house stays solid until it hides a body | Yes, 6 of 6 houses in front of the fight: solid with nobody behind, see-through with a body behind, solid again (`walls.txt`). 6 far behind stayed solid. **"Its front half opens" can't happen in this copy:** no house stands across the fighting line in the match run (the walls switch is off) |
| Two beams that meet stay lit | Yes, 6 meetings: drawn at 0.41 before, 0.41 at the meet, rising to 0.82 (`beams-meeting.txt`). Its summary line says `went_darker=6` because it compared with the view's noted 0.50, not with what was drawn; the probe is fixed. Meetings fired from 2,500 units apart; from 4,500 none met |
| The planet map on Auto never blinks off | Yes. It isn't drawn for the first 0.8 s of a match (no data yet), then stays, over a whole 6:57 two-player match too (`map.txt`) |
| Every guide line beside the map (pad, 1280x720, hints Always) | Strike, Energy, Power, Dodge and the others: yes, all, nothing off screen or over the map. **There is no Specials line:** `specials_live` is off. While a teaching sentence is up the list shrinks to that sentence (`guide.txt`) |

`walls.txt` and `beams-meeting.txt` are staged: the probe writes both players' places into the match each frame.

## The usual list

| Case | Result |
| :--- | :--- |
| Two players, full match | Four waves cleared in 6:57, 33 building hits, none by a player's body, quit from the pause list closes the game |
| Alone, Slower / Normal, 4:30 | 23 / 19 building hits; health lost 190 / 277 |
| Planned building smashes | All arrived: 2 of 2, 1 of 1, 2 of 2 |
| One contact, one meeting | No body met the same face on two ticks running, three runs |
| Held beam after an exchange | Fired, 8 of 8 |
| Fallen house leaves a mound | 8 of 8 |
| End card (GB-033), on the tree | Up 600 frames, no script errors |
| Switches | 56 rows read from the program's pack, none wrong |

## Not looked at

The pictures, sound, a real controller, a network match, frame rate.
