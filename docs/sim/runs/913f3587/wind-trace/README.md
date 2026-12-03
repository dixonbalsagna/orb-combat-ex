# Where the wind went: Easy seed 4009, after the Protagonist's run (Simulation, 2026-12-03)

For Game Design's ruling (`docs/design/rulings-2026-12-03.md`, "Winded for 3 minutes after one run"), and QA's `docs/qa/runs/913f3587/w4-read/winded-by-role.md`.

**The match:** QA's `wave_read` match as it plays it. The input hub's setup, the computer on both sides at Easy, the default seating, seed 4009, on 913f3587 with QA's six trial switches on: landmark_swing, beam_trial, grab_charge, ballistic_shots, flee_rules, beam_segments.

**How:** every tick of his flee rules (`SimFlee.tick`) is read back from his state after the step and sorted by what it did with the wind (`scripts/wind_trace.gd`). Only that seed was replayed.

## The answer: he isn't resting, and it isn't R2

One winded spell, from 260.9 s to 420.1 s (159 s). QA counted 175 s by its own measure.

| Where his winded ticks went | Time | Wind |
| :--- | ---: | ---: |
| In an exchange, no spend, past the wait: rest x `restInExchange` (0). 101 s of it in brawls | **106.3 s** | +0.4 |
| The 1.5 s wait after a spend (R3) | 35.4 s | 0 |
| Spending: his own flat-out flight within 4,500 of the rival (F1), not opening the gap | 21.7 s | -8.1 |
| Spending: the same, opening the gap | 4.5 s | -8.5 |
| Spending: R2's open-the-gap rate | **0.3 s** (all free, none in a brawl) | 0 |
| Resting outside an exchange | **4.3 s** | +31.3 |

- **R2 isn't firing on brawl footwork.** It can't: inside an exchange he isn't under his own control by the flee rules' test (`SimFlee.own`), so nothing there opens the gap or spends.
- **He simply doesn't rest.** Two thirds of the spell is in exchanges, where the wind rests at `restInExchange` 0. Most free stretches end inside the 1.5 s wait after a short flat-out dash near the rival. He rests outside an exchange for 4.3 s in all.

## The lever, measured on the same spell

Each variant was applied only from the tick he first became winded, so the match up to the spell is the same (`out/wt_4009_s_*.txt`).

| Variant | The spell | Spells after it |
| :--- | ---: | :--- |
| As shipped | 159.2 s | none |
| `regenPerSec` 12 to 24 (the rest rate doubled) | 126.5 s | one of 35.7 s |
| `restInExchange` 0 to 0.25 (row 4's pre-set lever) | **9.9 s** | two, of 30.6 and 9.9 s |
| `restInExchange` 0 to 0.5 | **5.7 s** | none |

- **The rest rate alone barely helps:** he gets almost no rest outside an exchange to scale.
- **Resting inside an exchange is the lever.**
- With either value applied from the start of the match (`out/wt_4009_inex_*.txt`, and `regen_24`), he is never winded at all, and the match ends by KO at 399.4 s.
