# Wave 1 re-read after the balance landed (QA, 2026-11-30)

**For:** the EP. **Before:** `wave1-balance.md` (main b359275d). **After:** main 23f4848b (struggle start and holds, flee winds the computer, brink escapes fewer, finisher contest tilts from 6:00, seeker sidestep, clash sparks). Rows are Game Design's (`docs/design/wave1-balance-read.md`).

**How.** The same tools and seeds as the baseline. Computer against computer: 576 matches, 96 a cell, three levels, switches off and the same five on (`beam_trial`, `grab_charge`, `ballistic_shots`, `flee_rules`, `landmark_swing`). Struggle rows: 168 scripted matches against Hard, plus two scripted pads for row D. `beam_segments`, a newer trial switch, got its own Medium arm. No errors, no match cut off by the clock. Records: `docs/qa/runs/23f4848b/wave1/`.

## Read first

1. **The beam stream takes destruction away again.** Medium, the same 48 matches (seeds 1001 to 1012 and 2001 to 2012, both arms): buildings fallen a match 121 with everything off, 121 with the five switches on, **55 with `beam_segments` added** (47 to 64). Orb's trial build turns on every switch in the list unless told otherwise, this one included. `sim/core/beam_seg.gd` names no carve (read, not tested).
2. **Hard and Medium run longer with the switches on:** Hard reaches the 660 s time cap in 78% of matches (before 60%, off 41%), and 72% of its finishers are the cap's. Medium on: 602 s median (before 555), cap 28% (before 14%).
3. **Wind: it happens, but not at the brink.** 20 to 26% of matches have a winded fighter (before none), but 1 of 82 windings came while the fighter was on the brink.

## Struggle rows

| Row | Before | After | Target | Read |
| :--- | :--- | :--- | :--- | :--- |
| A: computer, from a level start: slot 0 / Protagonist wins | too few level starts | Easy 46 / 50%, Medium 54 / 50%, Hard 44 / 51% (n 172 to 338) | neither over 60% | pass |
| B: human timing against Hard, starting behind up to 0.10 | 19.9% (16 to 25) | **61.9%** (57 to 66) | 30 to 60% | just over |
| C: hold only on both sides, equal beams | 78% one way | 349 of 349 drawn (detonate) | neither over 60% | pass |
| D: charged beam against small, starts ahead | 5.5% | **100%** | always | pass |
| D: and wins | 22.4% | 53.7% (45 to 62) | 55% or more | within noise of target |
| E: sharp on every beat, from behind | 96.5% | 98.6% (97 to 99) | 90% or more | pass |
| E: doing nothing | 0.0% | 0.0% | about 0 | pass |
| F: old struggle (trial off): sharp / nothing | 99.9 / 0.0% | 99.9 / 0.0% | unchanged | pass |

## Brink, wind and flag 5 (switches on)

| | Easy | Medium | Hard | Target |
| :--- | :--- | :--- | :--- | :--- |
| Finisher openings from a turned back, before -> after | 88 -> **92%** | 77 -> **41%** | 51 -> **26%** | Game Design's guess: 30 / 20 / 10% |
| Matches whose first brink opening was one | 46 -> 49% | 74 -> 29% | 34 -> 8% | |
| KO within 60 s of the loser's last entry to the brink (F6), on (off) | 83% (60) | **56%** (47) | 91% (68) | 90% or more |
| Matches with a winded fighter | 20% | 26% | 20% | more than 0: pass |
| Share of match time winded, worst single fighter-match | 15.8% | 16.6% | 9.5% | 15% at most (5 of 576 fighter-matches over) |
| Shots reaching a fighter that he dodges (seeker sidestep) | 4 -> 11% | 4 -> 21% | 4 -> 26% | |

**Easy's openings did not fall:** nearly all still come from a turned back (there are fewer of them: 72 against 93).

**The Protagonist's turned-back openings, by cause (a match):**

| | Easy | Medium | Hard |
| :--- | :--- | :--- | :--- |
| Before | 0.50 (escape 100%) | 1.13 (escape 83%) | 0.42 (escape 90%) |
| After | 0.50 (escape 77%, dash 23%) | 0.55 (escape 64%, dash 36%) | 0.10 (escape 30%, dash 70%) |
| Rival, after | 0.19 (escape) | 0.09 (escape) | 0.03 (escape) |

Fewer escape openings, as intended; the lure's share of what is left has grown. The Protagonist still spends 5 to 8 s a match with his back turned from dashing (the Rival about 0).

**Fighter and slot.** Slot 0 wins 44 to 52%. Protagonist, switches on: Easy 48%, Medium 38%, Hard 49%; pooled **44.8%** (39 to 51), up from 37.8%. Switches off, pooled **42.7%** (37 to 48), 43.8% before. Game Design's ruling asks for a fighter lever if he is still under 45% with the switches off: he reads under, by less than the interval.

## Destruction (buildings fallen a match; target: on within 20% of off at each level and tier)

| | Easy | Medium | Hard |
| :--- | :--- | :--- | :--- |
| Before: on / off | 30 / 141 (21%) | 51 / 121 (42%) | 89 / 122 (73%) |
| After: on / off | 85 / 141 (**60%**, fails) | 120 / 115 (104%) | 127 / 121 (105%) |
| After, by tier 1 / 2 / 3 / 4 (on as a share of off) | 77 / 45 / 63 / 60% | 63 / 46 / 56 / 127% | 90 / 86 / 91 / 112% |

By tier, tiers 1 to 3 are below off at every level and under the 80% line on Easy and Medium; Medium and Hard make the total up at tier 4. The collateral ceilings were not read (they are casualty shares, and bystanders no longer die).

## Length (median s, band 360 to 480)

| | Easy | Medium | Hard |
| :--- | :--- | :--- | :--- |
| Switches off, before -> after | 667 -> 667 | 559 -> 544 | 646 -> 627 |
| Switches on, before -> after | 671 -> 673 | 555 -> 602 | 665 -> 671 |

Out of band everywhere. The earlier tilt shortened the switches-off game a little; with the switches on, Medium got longer.

## Limits

Computer against computer is not a person's play. Row B's human is a rule (3 beats in 4, within 4 ticks), not a person. Row D's two pads push with that same rule. Easy's length is two weak computers; Game Design reads it with a scripted player, which this re-read did not include. The by-tier destruction counts use the higher fighter's tier at each fall.
