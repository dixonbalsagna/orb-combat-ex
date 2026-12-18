## Cells (matches, KO, mean length, wins)

| Level | Variant | n | KO | length s, mean (sd) | median | Protagonist wins of KOs | Rival wins of KOs | Protag as slot 0 | as slot 1 | Rival under-quarter? |
| :--- | :--- | ---: | ---: | :--- | ---: | :--- | :--- | :--- | :--- | :--- |
| medium | off | 60 | 60 | 348.9 (62.8) | 338.3 | 32 (53%, CI 41-65) | 28 (47%) | 15/30 | 17/30 | no |
| medium | on | 60 | 60 | 325.0 (54.5) | 315.8 | 28 (47%, CI 35-59) | 32 (53%) | 12/30 | 16/30 | no |
| medium | on_half | 60 | 60 | 323.8 (52.9) | 314.0 | 29 (48%, CI 36-61) | 31 (52%) | 12/30 | 17/30 | no |
| medium | on_double | 60 | 60 | 328.5 (57.2) | 319.9 | 29 (48%, CI 36-61) | 31 (52%) | 14/30 | 15/30 | no |
| hard | off | 60 | 60 | 483.2 (58.8) | 482.1 | 31 (52%, CI 39-64) | 29 (48%) | 13/30 | 18/30 | no |
| hard | on | 60 | 60 | 402.5 (56.6) | 393.1 | 34 (57%, CI 44-68) | 26 (43%) | 16/30 | 18/30 | no |
| hard | on_half | 60 | 60 | 404.2 (57.7) | 394.4 | 34 (57%, CI 44-68) | 26 (43%) | 16/30 | 18/30 | no |
| hard | on_double | 60 | 60 | 404.7 (58.6) | 397.5 | 33 (55%, CI 42-67) | 27 (45%) | 17/30 | 16/30 | no |

## Length, on against off (Welch z on the match length, sim seconds)

| Level | off mean | on mean | difference | z | within noise (|z| < 2) |
| :--- | ---: | ---: | ---: | ---: | :--- |
| medium | 348.9 | 325.0 | -23.9 | -2.21 | NO |
| hard | 483.2 | 402.5 | -80.7 | -7.59 | NO |

## Destruction: building sends, structures lost, craters (per match)

| Level | Variant | building sends | all launches | structures lost | craters | civilians lost |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| medium | off | 0.73 | 9.5 | 61.1 | 12.3 | 0.0 |
| medium | on | 0.58 | 8.9 | 64.8 | 13.0 | 0.0 |
| medium | on_half | 0.63 | 8.8 | 65.1 | 12.9 | 0.0 |
| medium | on_double | 0.67 | 9.0 | 62.8 | 13.4 | 0.0 |
| hard | off | 1.42 | 24.3 | 98.8 | 26.6 | 0.0 |
| hard | on | 1.20 | 19.6 | 99.8 | 25.7 | 0.0 |
| hard | on_half | 1.23 | 19.6 | 101.4 | 25.8 | 0.0 |
| hard | on_double | 1.25 | 19.7 | 100.2 | 25.9 | 0.0 |

Building sends, on against off (the line: at least half of off):
- medium: off 0.73, on 0.58: ratio 0.80 (CI of each mean +-0.20 / +-0.19)
- hard: off 1.42, on 1.20: ratio 0.85 (CI of each mean +-0.28 / +-0.30)

## Craters and falls by the higher tier at the time (total over the cell, per match in brackets)

- medium off: craters T1 178 (3.0), T2 158 (2.6), T3 177 (3.0), T4 226 (3.8); structure falls T1 52 (0.9), T2 254 (4.2), T3 895 (14.9), T4 2468 (41.1)
- medium on: craters T1 165 (2.8), T2 176 (2.9), T3 179 (3.0), T4 262 (4.4); structure falls T1 55 (0.9), T2 313 (5.2), T3 867 (14.4), T4 2655 (44.2)
- hard off: craters T1 495 (8.2), T2 312 (5.2), T3 345 (5.8), T4 441 (7.3); structure falls T1 269 (4.5), T2 566 (9.4), T3 1331 (22.2), T4 3765 (62.8)
- hard on: craters T1 426 (7.1), T2 312 (5.2), T3 357 (6.0), T4 448 (7.5); structure falls T1 169 (2.8), T2 456 (7.6), T3 1328 (22.1), T4 4036 (67.3)

## Witness share of the branch picks (Protagonist, steps II and IV)

| Level | Variant | picks | Witness | Trial | Witness share | 95% CI | matches with a pick |
| :--- | :--- | ---: | ---: | ---: | ---: | :--- | ---: |
| medium | off | 120 | 21 | 99 | 17.5% | 12-25 | 60 |
| medium | on | 120 | 50 | 70 | 41.7% | 33-51 | 60 |
| medium | on_half | 120 | 45 | 75 | 37.5% | 29-46 | 60 |
| medium | on_double | 120 | 59 | 61 | 49.2% | 40-58 | 60 |
| hard | off | 120 | 40 | 80 | 33.3% | 26-42 | 60 |
| hard | on | 120 | 49 | 71 | 40.8% | 32-50 | 60 |
| hard | on_half | 120 | 47 | 73 | 39.2% | 31-48 | 60 |
| hard | on_double | 120 | 56 | 64 | 46.7% | 38-56 | 60 |

Witness share with the rate halved or doubled, against the data's 0.002 (the line: under 10 points):
- medium on_half: 37.5% against 41.7%: -4.2 points
- medium on_double: 49.2% against 41.7%: +7.5 points
- hard on_half: 39.2% against 40.8%: -1.7 points
- hard on_double: 46.7% against 40.8%: +5.8 points
- both levels pooled, off: 25.4% of 240
- both levels pooled, on: 41.2% of 240
- both levels pooled, on_half: 38.3% of 240
- both levels pooled, on_double: 47.9% of 240

Matches that ended without a K.O. (cap or time): 0 of 480
