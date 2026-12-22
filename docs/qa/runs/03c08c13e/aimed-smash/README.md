# Aiming a charged blow at a house: the "before", 03c08c13e (QA, 2026-12-22)

One player in a Pile-On on a headless tree in Orb's state, driven through the pad: get near an enemy with a standing house within 15 bh ahead and beyond them, hold the blow to level 2, let go. Four ways of pointing: the left stick held at the house all the way (`held`), not at all (`still`), flicked there at the end (`late`), and the right stick (`rs`). Tier 1, one seat. Two runs with fixed match seeds (6773231 mixed, 1017191 held only) and a fixed frame step, so the "after" starts on the same planets:

`QFIXED=1 QSEED=<seed> bash docs/qa/pending/copy-smoke/run.sh 03c08c13e <work> - mix1` (then `staged1`), after `node why.js <work>/copysmoke-03c08c13e/tree` on a scratch tree. `why.js` adds printing only; `node mix.js <logs>` makes `before.txt`.

| Way | Blows thrown | Flew past the enemy during the hold | Sent | Building smash offered | Arrived | The house aimed at was hit, by any send |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Stick held at the house | 46 | 33 | 23 | 1 (another house, not picked) | 0 | 0 |
| Stick still | 22 | 10 | 10 | 0 | 0 | 1 |
| Stick flicked at the end | 22 | 9 | 13 | 0 | 0 | 4 |
| Right stick | 22 | 5 | 17 | 1 | 1 | 3 |

**Today a player can hardly aim a house:** 1 smash in 112 charged blows. With the stick held at it, 23 blows landed with a house ahead and none went into it: in most, the planner never had the house among its choices (`not-listed`), in the rest it was outside the blow's cone.

**Flying past the enemy:** almost all of these enemies were in the air (178 of 211 releases had them more than 3 bh up). With a marked enemy on the ground (within 1 bh), the held stick has only 4 releases, 3 of them flown past: too few to judge Game Design §10 part 4 from this setup.

The first run of this "before" (random seeds, no height logged) gave 1 in 99 and 28 of 43 flown past.

Limits: the scripted player never guards; it is not a person's timing; no picture was looked at; tier 2 and up not run.
