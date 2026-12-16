# Pile-On's rear-third rule, step 4 read (`5d9e362a6`)

QA, 2026-12-15 evening, for the EP. Game Design's `docs/design/rulings-2026-12-13.md` §5, with the rule **on** in Orb's state against the same tree with it off. Medium, QA's mixed pad, whole runs, headless, isolated user data, below normal priority, two Godot processes. Scripted pads only: nobody played or watched.

**29 seeds alone (1001 to 1029) and 16 with two (1001 to 1016), every seed both on and off.** The batch was paused at 91 of 96 runs when Orb started playing; the one run with no partner is left out.

## Verdict

| Ask | Read, rule on | Result |
| :--- | :--- | :--- |
| Warned swings, 3 to 7 a minute for each player | Alone 5.0 (4.5 to 5.5). Two: 3.8 and 4.0 (3.3 to 4.6). Off: 22.4, and 14 | **Holds**, in every run |
| Body lost alone, 20 to 45% | Median 35% (30 to 39). Off: 37% | **Holds** |
| Body lost with two, as is | 15% and 15%. Off: 17% | Down about 2 points |
| Wave 8's 60 s line, alone | **Median 59.0 s, 9 of 29 runs reach 60.** Off: 61.0 s, 16 of 29 | **Fails** |
| Nobody hangs back | Held 1.7 body-seconds a minute alone, 1.2 with two. Longest single hold 1.6 s | **Holds** |
| No warned swing under 30 ticks | Shortest warning to blow: 30 | **Holds** |
| No two warnings at one player closer than the gap | Closest: 480 ticks, the gap. Blows too: 480 | **Holds** |
| §5's other hard row: no blow lands from the rear third without its warning | At the start of the swing: none. **On arrival: 82% of the blows that touched from behind had no warning** | **Depends how it's read; see below** |

## Blows from behind with no warning

The rule decides at the start of the swing: warned if the body is in the rear third then. That part has no exceptions. But the blow arrives later, and by then the player has turned or one of the two has moved.

**Blows that hit, were guarded or were blocked, arriving from the rear third, a minute for each player:**

| | Off: warned | Off: not warned | On: warned | On: **not warned** |
| :--- | ---: | ---: | ---: | ---: |
| Alone | 4.31 | 1.63 | 0.59 | **2.75** |
| Two players | 2.00 | 0.64 | 0.31 | **1.24** |

- **The rule does cut blows from behind:** 5.9 to 3.3 a minute alone, 2.6 to 1.5 with two.
- **But the unwarned ones go up,** by about 70% alone and 90% with two. With the rule off, a swing that started anywhere past your back was warned. With it on, one that starts just outside the rear third and ends inside it is silent.
- **Why they arrive unwarned** (rule on, alone, every outcome, 788): the player faced another way than at the start of the swing 214 times; same facing, one of them had moved 574.

**Read with care:** "from the rear third" here is where the body is on the tick the blow resolves (both sides of that tick agree). I did not record how close it was by then, and at very close range a side is hard to see. The same measure is used for off and on. A scripted pad turns to swings it has seen, so a person's share of turns will differ.

## Wave 8

Encounter's 8 seeds reproduce exactly (median 60.0, mean 61.2; off 63.6 and 61.9). They were kinder than the rest:

| Seeds, alone | On: median, mean, 60 s or more | Off |
| :--- | :--- | :--- |
| 1001 to 1008 | 60.0, 61.2, 4 of 8 | 63.6, 61.9, 5 of 8 |
| 1009 to 1029 | 57.8, 57.8, 5 of 21 | 60.6, 60.2, 11 of 21 |
| All 29 | 59.0, 58.7, 9 of 29 | 61.0, 60.7, 16 of 29 |

Seed for seed the rule takes 2.0 s off wave 8 (median 2.9). §5 names the lever for this: 3 more fodder in each of waves 2 to 8. With two players wave 8 is about 50 s and never reaches 60, on or off.

## Three flags that look like bookkeeping

Encounter's probe counts a warned swing as too short and too close three times with two players (seeds 1012 and 1014). In those runs no warned blow landed under 30 ticks and no two warnings were closer than 480. This looks like the case Encounter fixed in `horde_check` T28: a body that starts a swing and is sent flying on the same tick is read under its flight slot. **I haven't confirmed it with a run.** For Encounter.

## How it was run

- **Trees:** `5d9e362a6` with `grant-tools-trial-row.patch` and `grant-netcode.patch`, then `tools/orb-state.mjs`. The "off" copy differs only in `data/fight/horde.json` `play.rear.enabled`.
- **Probe:** Encounter's `pile_rear2.gd.txt` with my own checks added by `scripts/mk_probe.py` (my geometry for the rear third, warning-to-blow time, gaps, arrivals).
- **Runner and tables:** `scripts/rear-run.js`, `scripts/rear_sum.py`. Figures per run in `runs.jsonl`; `python scripts/rear_sum.py runs.jsonl` gives `summary.txt`. The table by seed range is from the same file.
