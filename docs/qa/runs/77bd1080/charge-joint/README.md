# Joint read of the charging stack, `77bd10806`

QA, 2026-12-15, for the EP. Game Design's ask: `docs/design/rulings-2026-12-13.md` §8 (with §1, §3, §4, §6 and §7). Orb's state, the computer at Medium, headless, isolated user data, below normal priority, two Godot processes (a third only for one replayed chunk).

## Verdict: does not pass. Walking in with B still wins 75%

| Line | Read | Result |
| :--- | :--- | :--- |
| Walk in and only charge, **B**: wins 55% or less (the gate) | **75.0%**, 45 of 60 (95%: 63 to 84). Was 83% at `40c31e218` | **Fails** |
| Walk in and only charge, **stick**: 55% or less | 23.3%, 14 of 60. Was 27% | Holds |
| The kit player loses at most 5 points against the same tree without computer-sees | 32 of 100 with it, 29 of 100 without. Same 100 seeds: 3 won only with it, 0 only without | Holds |
| With room, 90 in 100 charges reach full | B 93.4%, stick 96.6% | Holds |
| At arm's length stopped at least twice as often as with room | B 27.1% against 5.8%, stick 9.8% against 3.2% | Holds |
| A hold is never spent on a planned exchange (§7: 31 in 156 before) | **1,123 of 48,931 holds (2.3%)** | Much lower, **not zero** |

The ruling names what comes next if Medium is still over 55: the answer chances go back to 0, 40 and 90 in 100, and then it returns to Game Design.

`grabCharge` is already on in Orb's state, so unless something is held back the next copy for Orb has all of this.

## Why walking in with B is still strong

The computer sees the charges but answers few of them. In a sample of 3 matches an arm, it slipped 11% of the walk-in B player's released charges (22 of 205) and started 12 grabs against 271 charges begun. Its chance is counted by holds in the last 5 s (0, 30 and 60 in 100 for the first, second and third), and this player holds once every 3.8 s on average, so a third hold inside 5 s is rare. That reading of why the rate is low comes from the data and the code; I did not count the draws themselves.

This read doesn't separate computer-sees from the other two changes on the walk-in player: I did not run the charge players without it.

## The holds still spent on a planned exchange

A sample of 18 matches (3 an arm), every spent hold traced (43 of them). **None came through the case §7 was written for**, the wait beside a rival who is dodging or running.

| What the press did | Of 43 |
| :--- | ---: |
| Answered his challenge: both rush in and meet, and the exchange follows | 25 |
| Came from far off (15 to 33 bh) at a rival who was down: he flies in, the exchange starts at the end of the wind-up | 10 |
| Was queued, then started a planned exchange while still held | 7 |
| A stick push at 2.5 bh that became a light lunge | 1 |

Whether the first two count as "spent" is Game Design's call. The queued press and the lunge look like plain misses of the rule, for Encounter. Script: `scripts/spent_probe.diff`, `spent-run.js`, `classify.py`.

## The other triggers

| Ruling | Read |
| :--- | :--- |
| §3, the stick's player over 55% while B's is not | No |
| §3, more than a quarter of flight-strike counters at the top stage | 15.2% over all (29 of 191). By arm: close 25.4% (18 of 71), plain 20.9%, room 2.6% |
| §4, his signature drops more than 1 in 50 released charges | 22 of 31,576 (0.07%) |
| §4, faults | **One "on the way"**: stick, walk-in, seed 38 (slots swapped). For Encounter |
| §6, dodged and out of reach, of those let go | B: 1.0% and 1.1% walking in, 0.0% and 0.4% with room, 0.5% and 1.3% close. Stick: 0.6% and 2.5%, 0.0% and 0.0%, 0.2% and 1.3% |
| §6, caught after a paid leave | **Not measurable:** the computer never paid to leave with a blow already let go. Blows went after him only after a drift, a zip or a flight strike |
| §6, the rival left within 12 ticks of a release | Not measured |

**The dodged share is under-counted.** A slip by the computer mostly reads as "missed" or "nothing seen" in `charge-table.md`, not "missed: dodged". The sim's feed line "SLIPS THE RELEASE" is the true count (236 of 1,566 released in the sample, all arms).

## The kit player

| | With computer-sees | Without | Before hold-is-a-charge (`afd590e97`) |
| :--- | ---: | ---: | ---: |
| Wins | 32% | 29% | 29% |
| Planned exchanges a minute he starts | 3.51 | 3.51 | 3.80 |
| Planned exchanges a minute the computer starts | 0.72 | 0.72 | 0.73 |
| Match length, median, s | 288 | 287 | 296 |

A hold turning into a charge takes about 0.3 planned exchanges a minute from him. The full table is `kit-table.md`.

## How it was run

- **Trees:** scratch copies of `77bd10806` in Orb's state. "Without" differs only in `data/director/ai.json`: `grabCharge.sees.medium` false and `holdOther.medium` back to 0.55, 0.3, 0.15. "Before" is `afd590e97`.
- **Charge players:** `node qa/charge-read.js run --levels=medium --matches=60` (6 arms, 360 matches). Lines per match in `charge-matches.txt`, tables in `charge-table.md`.
- **Kit player:** `qa/godot/orbs_player.gd --solo --combat --mode=kit --level=medium`, seeds 1 to 100 a tree, by `scripts/kit-run.js`.
- **The dodge and grab counts:** `scripts/see_probe.diff`, seeds 11 to 13.
- **One fault of mine:** the match reader (`qa/godot/combat_core.gd`) stopped on a second end for one charge in the same tick, in one "before" chunk. Fixed and the chunk replayed; its results were the same.
- **Reader changes to commit with this record:** `qa/godot/charge_players.gd`, `qa/godot/combat_core.gd`, `qa/godot/orbs_player.gd` (one on one in Orb's state), `qa/combat-base.js`, `qa/charge-read.js`.

Scripted pads only: nobody played or watched a match.
