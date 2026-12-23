# Smoke of the third copy, 2438f49e5, 2026-12-22 (QA)

The Windows zip, sha256 starting `b1039bb8` (matched), driven headless by `docs/qa/pending/copy-smoke/`. 59 switch rows read from the program's own pack, none wrong. No window was opened, nothing was looked at or heard, and nothing was hosted or joined over a network.

**The first run tested nothing.** The probe had been parse-checked on a different branch's tree and didn't load against this copy, so the program ran by itself to each time limit. `run.sh` now parses the probe on the copy's own commit before any case and stops at a case whose probe didn't load.

**Nothing a player would see was found.**

| Item | Result |
| :--- | :--- |
| Two players in Pile-On | Pass. Player two joins with a pad press, four waves cleared in 6:51, end screen, Play again keeps both, quit asks and closes clean. A second run past 4:00: 25 pack bodies hit houses |
| A duel | Pass. Knockout at 5:20, quit clean |
| End card (on the tree) | Pass. Up 600 frames, no script errors |
| Menu at 960x540, 1280x650, 1280x1024, 1280x720 | Pass. All 10 rows reached by pad and keys, nothing drawn off screen. "Play over a network" opens and backs out; no "Play online" entry. Practice is listed but not in the game yet |
| LAN card and host's setup page | Pass. Opened, the waves row moved, backed out; Start not pressed |
| Charges in Pile-On (120 holds) | Pass. 81 let go, 69 landed. 44 holds took a light hit and went on (43 let go, 35 landed). No single light hit after the first flash spoiled one. Spoiled: 39, of them 29 by a light hit before the first flash, 9 by a heavy, 1 by a second light hit |
| Guide and hints | Pass. One and two players on pads, one on the keyboard: on screen and clear of the map (the list shrinks while a teaching sentence is up, as before). The key names drawn weren't read |
| Thrown bodies slide out | Pass. In the duel, 41 journeys, 21 ended from a slide, none stopped in one tick from over 900 |
| Building pieces' landing sound | The path works, **not heard**: a solo Pile-On run landed one big piece with the sound switched on. Big pieces are rare (none in the other runs that counted them) |
| Fallen houses leave mounds (staged) | Pass, 8 of 8 |
| Planned building smashes | 3 of 3 arrived in one solo run; none planned in the other |

**Two PCs, over the loopback** (`net/tools/lan_check.gd` on a tree in Orb's state; no sockets). Pile-On for two agreed at every checkpoint, on a plain link and at 120 ms. Its 13 "Play again" rows fail in this state because they end the match by a staged knockout, which doesn't end a Pile-On (known since 7 December, `docs/net/runs/b8d8eeba/horde-lan-pick/`), so **Play again after a network Pile-On is checked by nothing**. The check was stopped at its 15 minute limit after the Pile-On rows.

**One small fault:** GB-036, a thrown pack body counted as bouncing off the same house twice on two ticks running (`qa/known-bugs.md`).

**Scripted pilots:** one run a row, its own seed; the figures are single runs, not rates. Player one's health was topped up between holds in the charge run. Frame times weren't judged: the PC was loaded.
