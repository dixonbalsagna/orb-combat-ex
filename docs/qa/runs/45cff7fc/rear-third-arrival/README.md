# The rear third with judging on arrival and the fodder, read on `45cff7fc0` (17 December)

QA, for the EP, against Game Design's lines (`docs/design/rulings-2026-12-13.md` section 5 and its addendum). Orb's state with the rule on (`play.rear.enabled`) against the same tree with it off, Medium, my mixed pad: **16 seeds alone** (1001 to 1016) and **8 with two players** (1001 to 1008), matched. Scripted pads only: nobody played or watched a match. Below-normal priority, 3 jobs; all 48 runs exit 0.

## Verdict: every line holds

| Line | Alone (16 seeds) | With two (8 seeds) | Verdict |
| :--- | :--- | :--- | :--- |
| Warned 3 to 7 a minute, each player | **5.0** (4.5 to 5.5) | **4.1** (3.5 to 4.6) and **4.0** (3.9 to 4.4) | Pass, 0 of 32 player-runs outside |
| Body lost alone 20 to 45% | **mean 32.7%, median 33** (29 to 36); none under 20 or over 45 | 12.9% and 15.1% (no line; the switch-off arm read 17.0% and 18.5%) | Pass |
| Wave 8 alone averaging 60 s or more | **mean 63.8 s**, median 63.4 (60.0 to 68.7); **16 of 16 reach 60** | 53.7 s mean (no line; off 53.9) | Pass |
| The run 6 to 9 minutes alone, 6 to 8 with two | **7.41 min** (7.11 to 7.81) | **6.54 min** (6.37 to 6.69) | Pass |
| Unwarned touches from the rear third: 0 | **0** | **0** for both players | Pass |
| The misses it causes, a minute each player (more than 6 alone goes back to GD) | **3.6** (2.5 to 4.9); no run over 6 | **1.4** and **1.4** (1.1 to 3.1) | Pass |

"Unwarned touch" is a blow that hit, was guarded or was blocked while the body was in the rear third of the player it struck (within 60 degrees of directly behind, at most 4 body heights, the way the player faces as it lands) with no warning before it. Two counts agree on 0: Encounter's (`rowBad`, 0 in all 24 switch-on runs) and mine from the blow events (0 unwarned of 81 warned touches alone, 0 of 29 with two). With the switch off the same count is 244 alone and 84 with two, so the counter does see them.

## The rest of the rule

- **Warning to blow:** at least 30 ticks on every one (506 warned blows alone, 204 with two); none under. **Gap:** the closest two warnings at one player are 480 ticks apart, the gap exactly, in both modes.
- **Hanging back:** the longest one body was held without a break is 1.1 s alone and 1.8 s with two; none over 2 s. Held-back time is 1.9 body-seconds a minute alone, 1.2 and 1.3 with two.
- **Blows arriving from the rear third:** 4.8 a minute per player alone, of which 82% had no warning and almost all of those missed (3.6 a minute are the rule's own misses); those that touched fell from 5.7 a minute (switch off) to **0.7** (all warned). With two: 3.3 down to 0.3.
- **Why a blow arrived unwarned at all:** Alone, 122 times the player faced another way than at the wind-up (turned) and 341 the same way with a body having moved (with two, 42 and 117). Neither touched.
- **Unmatched blow events:** 0.

## On against off, matched seed for seed

| Alone | Off | On | Paired on minus off |
| :--- | ---: | ---: | ---: |
| Warned a minute | 23.1 | 5.0 | |
| Body lost, mean | 38.5% | 32.7% | -5.8 points |
| Wave 8, mean | 64.7 s | 63.8 s | -0.9 s |
| Run | 7.51 min | 7.41 min | |
| Wave 8 reaching 60 s | 15 of 16 | 16 of 16 | |

With two: body lost 17.0 / 18.5% off against 12.9 / 15.1% on (-4.1 points player one); wave 8 53.9 against 53.7 s; run 6.61 against 6.54 min.

**Against the earlier read** (`docs/qa/runs/5d9e362a/rear-third/`, 5d9e362a6, 29 seeds): wave 8 alone was a median 59.0 s with 9 of 29 reaching 60, now 63.4 s and 16 of 16 (the 357 bodies); body lost alone 35% (off 37%), now 32.7% (off 38.5%); blows touching from behind with no warning 2.7 a minute alone (1.24 with two), now 0 (judging on arrival). The warned count and the gap rows are as before.

## Seeds and noise

16 seeds alone is a small read on body lost (29 to 36% on 16 seeds, so the 20 and 45 lines are far from it) and on wave 8 (the lowest on-arm run was 60.0 s, so a 17th seed could fall under 60 even though the mean is 63.8). The two-player arm is 8 seeds; its body lost and wave 8 have no line here.

## How it was run

- **Trees:** `45cff7fc0` archived, with `grant-tools-trial-row.patch` and `grant-netcode.patch` of `docs/director/runs/c66d2c3a/rear-third-arrival/park/` applied. They no longer apply as written (the trial list and `trial.gd` had moved): both went on with `git apply -C1`, the same text. Then `tools/orb-state.mjs` (31 keys of 28 rows, 0 wrong; `rear_third` read back on), imported. The "off" copy differs only in `data/fight/horde.json` `play.rear.enabled`.
- **Probe:** Encounter's `probes/pile_rear3.gd` (follows a felled body into its flight slot) with my own checks added by the earlier `mk_probe.py` (rear-third geometry, warning-to-blow time, gaps, arrivals); `scripts/qa_rear.gd` is the result.
- **Runner and tables:** `scripts/rear-run.js` (one seed a process, both arms of a seed before the next, 3 at a time), `scripts/rear_sum.py` (this read adds the rule's misses and Encounter's untouched-from-the-rear count to its lines). Per run in `runs.jsonl`; `python scripts/rear_sum.py runs.jsonl` gives `summary.txt`.
