# Aiming a charged blow at a house: the "before", 03c08c13e (QA, 2026-12-22)

One player in a Pile-On on a headless tree in Orb's state, driven through the pad: walk up to an enemy with a standing house within 15 bh ahead and beyond them, hold the blow to level 2, let go. Four ways of pointing: the left stick held at the house all the way (`held`), not at all (`still`), flicked there at the end (`late`), and the right stick (`rs`). Tier 1, one seat, one seed a run. `why.js` adds printing only to a scratch copy of `sim/director/launch.gd`; `mix.js` makes `before.txt` from the two logs.

| Way | Blows thrown | Flew past the enemy during the hold | Sent | Building smash offered | Arrived | The house aimed at was hit, by any send |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Stick held at the house | 43 | 28 | 20 | **0** | 0 | 4 |
| Stick still | 19 | 5 | 5 | 0 | 0 | 0 |
| Stick flicked at the end | 19 | 8 | 8 | 0 | 0 | 0 |
| Right stick | 18 | 4 | 11 | 1 | 1 | 2 |

**Today a player can hardly aim a house:** 1 smash in 99 charged blows. With the stick held at it, the fighter flies through the enemy while charging two times in three, and no smash is offered.

Limits: the scripted player never guards; it is not a person's timing; no picture was looked at; tier 2 and up not run.
