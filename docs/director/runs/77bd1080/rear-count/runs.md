# The rear-third count, 2026-12-15

Encounter. Game Design's [rulings of 13 December, section 5](../../../../design/rulings-2026-12-13.md), step 1: count only, no build. Every run was headless, one Godot run at a time, through `tools/godot-run.sh` with a fresh data folder each time.

## How it was counted

- **The runs:** Medium, QA's mixed pad (X 60%, Y 20%, B 20%, 4 presses a second, defends half the blows due), whole Pile-On runs. Orb's state on 8 seeds (1001 to 1008), alone and with two. Main's data on 4 seeds, the same two ways.
- **The copies:** main 77bd10806. Orb's state is `node tools/orb-state.mjs <tree>` on it (28 keys). Both copies also carry the lunge cue ([pending/pile-lunge-rumble](../../../pending/pile-lunge-rumble/)), which changes no state.
- **The probe:** QA's Pile-On read with a count added, [pile_rear.gd.txt](pile_rear.gd.txt), summed by [rear_sum.py.txt](rear_sum.py.txt).
- **A swing** is a pack wind-up at a player, read on the tick it starts (the tick today's warning plays).
- **The rear third:** within 60° of directly behind the way the player faces, in the side view. Above and below count as in front. "Within 4 bh" is the distance between the two bodies.
- **What's left with a gap:** go through the rear-third swings within 4 bh in order, and keep one only if the last one kept at that player was at least 5, 8 or 10 s before. This is what the rule would let through if the pack swung where it does today.
- **A stay:** a pack body that's after that player, in its wind-up or swing, without a break in the rear third within 4 bh. "Share of time" is the share of ticks that player has at least one there.

All figures are a minute of run time, the median of the runs, with the range of the runs in brackets.

## Orb's state

| | Alone | With two: player 1 | With two: player 2 |
| :--- | ---: | ---: | ---: |
| Pack swings | 63.2 | 45.2 | 44.9 |
| Today's warning | 22.2 | 14.5 | 13.8 |
| of them above, below or beside, so no longer warned | 6.5 | 4.4 | 4.0 |
| In the rear third | 15.5 | 10.1 | 9.6 |
| ... within 4 bh | 14.8 (14.4 to 17.1) | 9.7 (8.0 to 12.1) | 9.0 (7.9 to 12.8) |
| **Left with an 8 s gap** | **4.9 (4.6 to 5.2)** | **4.1 (3.5 to 4.3)** | **4.0 (3.5 to 4.6)** |
| Left with a 5 s gap (Hard's) | 6.3 | 5.0 | 5.2 |
| Left with a 10 s gap (Easy's) | 4.2 | 3.5 | 3.6 |
| Share of time with a body there | 35% | 14% | 14% |

| | Alone | With two |
| :--- | ---: | ---: |
| A run | 7.26 min (7.16 to 7.42) | 6.24 min (6.11 to 6.38) |
| Body lost | 38% | 17% each |
| A stay, ticks: median, 75%, 90%, longest | 13, 22, 38, 103 | 13, 19, 29, 90 |
| A rear-third swing's distance, bh: median, 75%, 90% | 2.7, 3.1, 3.5 | 2.5, 3.0, 3.3 |

All 16 runs reached wave 8.

## Main's data

| | Alone | With two: player 1 | With two: player 2 |
| :--- | ---: | ---: | ---: |
| Pack swings | 50.6 | 13.5 | 9.9 |
| Today's warning | 10.9 | 1.7 | 1.4 |
| In the rear third within 4 bh | 8.0 (6.0 to 10.0) | 1.0 (0.8 to 1.3) | 1.1 (0.7 to 2.3) |
| **Left with an 8 s gap** | **3.6 (3.1 to 3.9)** | **0.9 (0.8 to 1.1)** | **1.1 (0.7 to 1.7)** |
| Share of time with a body there | 19% | 2% | 3% |
| Body lost | 26% | 3% | 2% |

With two on main's data the pack hardly gets at anyone (10 to 14 swings a minute each), so the gap barely matters there. The rule would be off on main anyway.

## What it says

- **Within the band.** With the 8 s gap, Orb's state leaves 4.9 a minute alone and 4.0 to 4.1 for each of two. Game Design's band is 3 to 7, and its estimate was about 5 alone and the same each with two. By step 2 of the ruling that means building it behind its own switch.
- **The warning goes from 22 a minute to about 5,** alone. Of today's 22, 6.5 are above, below or beside, and the ruling stops warning those.
- **What waits:** about 10 rear-third swings a minute alone, 15 to 16% of all swings. Game Design expected one in ten.
- **A body doesn't linger behind.** Half of the stays are over in under a quarter of a second, 90% in under two thirds, and the longest is 1.7 s. Alone there's a body in the rear third 35% of the time, made of many short passes.
- **The count assumes the pack swings where it does today.** A body that's held back circles on and swings from elsewhere, so the real count could move a little either way. The build's own read (step 4) checks the rate and whether any body hangs back waiting, which is the ruling's other reason to send it back to Game Design.
