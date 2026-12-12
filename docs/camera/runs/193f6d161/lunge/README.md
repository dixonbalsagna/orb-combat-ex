# How the picture should follow a lunge (Camera, 2026-12-12)

**Recommended: the player may travel further before the picture moves, and when it does move it starts early and gently, toward the place the lunge will land.** Orb picks. Nothing is built into the game: every version here was a scratch camera.

The clips are in `docs/camera/img/lunge-clips/` (git-ignored, as they show fighters): `compare.html` plays both in step, with a quarter-speed button; `clip-today.webp` and `clip-new.webp` are the same two alone.

## The numbers (Orb's build state with windup-nod and focus-ease, one player, every camera on the same matches)

A minute. *Violent start*: the picture gains or loses half a screen-width a second, or more, in one tick. *Snap*: the picture is yanked to keep the player inside its edge.

| | Old camera | Today | **Recommended** |
| :--- | ---: | ---: | ---: |
| **The player did this** | | | |
| Violent starts (all of them) | 2.9 | 28.2 | **1.0** |
| Hard starts, past the camera's own limit | 5.1 | 65.2 | 50.0 |
| Snaps at the edge | 0 | 2.0 | **1.3** |
| Direction changes | 102 | 12.2 | **8.1** |
| Picture travel, screen-widths | 30.4 | 12.7 | **9.7** |
| **The player did nothing** (21% of the time) | | | |
| Hard starts | 0.9 | 0.9 | 0.9 |
| Direction changes | 7.8 | 0 | 0.05 |
| Picture travel, screen-widths | 1.8 | 0.2 | 0.15 |
| **Either** | | | |
| Picture perfectly still | 11% | 24% | **31%** |
| Target in the picture | 99.9% | 98.5% | 98.5% |
| Player outside the middle 70% of the picture | 0.5% | 1.0% | 1.5% |
| Enemy blows from an enemy never in the picture | 0 of 554 | 0 of 888 | **0 of 888** |

Today and Recommended: 20 runs of 60 s. The old camera: the first 12 of them.

- **When the player does nothing, today's calm camera is already calm.** The old one turned 7.8 times a minute and drifted nine times as far.
- **What is left is the player's own lunges.** They cross 2 to 5 screen-widths a second, and today the picture reaches their speed in about a tenth of a second.
- The old camera started gently but never stopped moving: over twice the travel and eight times the changes of direction.

## What was tried (12 runs)

| | Violent | Snaps | Direction changes | Travel | Still | Target |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Today | 27.8 | 1.6 | 12.8 | 12.6 | 24% | 98.8% |
| (a) more room before it moves | 21.8 | 1.9 | 8.8 | 10.6 | 30% | 98.5% |
| (a) a lot more room | 18.7 | 2.1 | 6.7 | 8.7 | 38% | 98.1% |
| (b) an early start | 8.6 | 0.4 | 14.1 | 11.6 | 24% | 99.2% |
| (c) both | 6.8 | 0.7 | 8.0 | 9.6 | 32% | 98.9% |
| Hold still until a string of lunges settles | 14.0 | **4.5** | 5.2 | 7.7 | 41% | 96.6% |
| **(c) with a gentle start (16)** | **0.6** | **0.7** | 8.2 | 9.5 | 32% | 98.9% |
| (c) gentler still (10) | 1.4 | 2.0 | 8.5 | 9.3 | 33% | 98.6% |
| (b) with a gentle start (10) | 0.8 | 1.3 | 14.3 | 11.2 | 25% | 99.0% |

- **Holding still for a whole string is the worst idea here.** The player reaches the edge and gets snapped back, and the picture then moves after they have stopped.
- **Too gentle is worse than gentle:** below 16 the picture falls behind and snaps. One blow in 554 then came from an unseen enemy.

The recommended values: the player's box 0.30 to 0.70 across and 0.47 to 0.85 down (today 0.38 to 0.62 and 0.55 to 0.82); the start at most 16 screen-widths a second, each second; the aim on the lunge's landing place from its first tick.

## What to know before choosing

- **What you give up:** the player sits less in the middle. They spend 74% of the time outside today's box, against 14%.
- **The clip is livelier than usual,** so the difference shows: 15 violent frames in its 8 seconds with today's camera, where a typical 8 seconds has 4. It is match 1004, on Medium, the first lunge at 0.1 s.
- The pad is scripted (the gates' pad), not a person.

`results.txt` has every version's full figures.
