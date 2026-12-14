# end-from-state: the end of a match or a run, read from the state

**Run on 2026-12-13** (rows and the whole `hud_check`, on main's data). `end-from-state.patch`, sha1 `7ff549f95acc`, applies on `26180fe2f`. UI files only. Lands first; `pile-on-players` applies on top.

## The fault (Netcode, by reading)

Over a network a tick's events are drawn from its first run only (`net/session.gd`). The HUD learnt that a match or a run had ended only from those events (`ko`, the K.O. banner, `horde_over`).

## The fix

`UiSimBridge.result` reads the end from the sim on every patch and `UiEventHub.set_result` makes the HUD say the same, both ways: whether it is over (`SimCore.ended`), the winner, who is knocked out or out in 2v2, and a Pile-On run's end, wave and seats down. A K.O. banner is taken down if the match isn't over, raised if it is over without one, and replaced if an end is corrected to another winner (the winners are copied every time, so the card follows). The match-over card already waits 3 s, so an end taken back inside that never shows it. A card that is already up closes by itself and lets the game go (it holds both PCs, and nothing on it leads back to the fight); anything opened from it is finished first, and a pause card a player opened during the fight is left alone. A paused PC still takes in the other's late input and applies it (`NetHost.idle` syncs the session), so the state does get corrected under the card. The HUD writes nothing to the sim.

Ten rows: a K.O. taken back, a K.O. with no event, an end corrected to the other winner, the card already up (one PC, a network host, a joiner), a fight pause left alone, a card with Settings over it, and a Pile-On run's "cleared" and "down" both ways, made with the sim's own end and a restored snapshot. Each row has its own match.

| Run | Result |
| :--- | :--- |
| The ten rows on main, without the fix (`runs/rows-without-the-fix.txt`) | 9 fail; the tenth (a fight pause left alone) passes, as it should both ways |
| The ten rows with it (`runs/rows-with-it.txt`) | 10 of 10 |
| The whole `hud_check` (`runs/hud-check.txt`) | 9,202 checks, 0 failed |

## Can a late press really change a Pile-On's end? Yes, both ways (by reading)

Nothing settles it early. The last enemy counts the moment the finishing blow lands (a light lands 2 ticks after its press; a sent body counts at once). A player goes down on the tick a pack blow lands, which reads guard, dodge and position then. It needs the friend's input to arrive later than the input delay (2 ticks on a LAN; a PC runs up to 8 ahead), so a network hiccup at the last moment. Not reproduced.

The friend whose press was late sees the truth. On the other PC, today:

| Case | What shows | Way out |
| :--- | :--- | :--- |
| The end is only in the corrected run | No result card. The run is over and the pack stops, so play seems to have stalled. The friend's Play again waits for this player | Pause, then Back to menu (ends the network game) |
| The end is shown, then taken back | The result card opens 3 s later and holds both PCs. It has no Resume, Back and P and Start only move to Play again, and Play again waits for a run that isn't over | Main menu or Quit, on either PC |

## Not covered

- A Play again pressed on a card that then closes is Netcode's (`docs/net/pending/play-again-sure/`).

- A no-contest (the planet giving way, off today) still rests on its cue: the sim's end flag does not include it.
- 2v2's knock-outs are read from the state but have no row.
- Not run over a real link, and no stills: a taken-back end is a rollback's doing, which the rows make with a restored snapshot.
- Not run in Orb's full state.
