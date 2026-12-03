# The mood's impulse ledger: 14 November against window 4 (Simulation, 2026-12-03)

For Game Design's ruling (a) (`docs/design/rulings-2026-12-03.md`) and QA's regression row (c) 4. Mood points by source, a match and a minute, on the 14 November tree (cf909e93) and window 4's (913f3587).

**How it was measured:** QA's own matches, as `qa/godot/records.gd` plays them:
- the computer on both sides at Easy;
- the whole ring, `gen=3;planets=3,7,11,13,17,19,23,25,37,31;touches=0,1,2,3;cols=4800`;
- seeds 1 to 12, up to 900 s.

Each tree was a clean export. On every tick the mood counts, the probe (`scripts/mood_ledger.gd`) reads that tick's events exactly as `SimMood.tick` does, and prices them with the mood's own `_imp` and `_impBlow`. `mood.gd` and `mood.json` are identical in the two trees, so one reading fits both.
- It also takes the casualty term (`S.mood.casGiven`), the ticks with both fighters aggressive (the +1 rate), and the rest as the balance (decay, the guarded rate, the clamps).
- The runs went through the launcher (the 14 November tree predates it, so today's launcher was copied in), at below-normal priority, 3 jobs, each with a fresh data folder.
- **Cross-check against QA's 12-match probe:** act 2 at 96.5 s and 160.7 s here, against QA's 96.5 and 160.6; Frenzied 16.1% and 2.3% here, against QA's 15.2% and 1.7%.

## The answer: the brawl's light blows, not the casualties

| | 14 November | Window 4 |
| :--- | ---: | ---: |
| Light brawl blows landed a minute | **254.6** | **121.0** (-52%) |
| Their mood points a minute (0.5 a blow, the aggressive rate) | 127.2 | 60.5 |
| Blocked brawl blows a minute (worth 0 points) | 54.9 | 16.1 |
| Casualty points | **0** | **0** |
| Casualties a match | 0.00 | 0.00 |
| All mood gains a minute | 260.5 | 188.8 |

- **The light brawl blow is the lost source.** It accounts for -66.8 of the -71.8 points a minute of gains lost. Twice as many landed a minute on 14 November.
- **The casualty impulse was already zero on 14 November:** no deaths in either tree, so it can't explain the change. The population scaling never mattered.
- **The other sources roughly cancel:** heavier blows and heavy strikes gain (+8 points a minute), the both-aggressive rate +7, and a few others lose a little each (clashes, parries, strikes, landmark falls).
- Structure falls (with no mood today) are 9.5 a minute on 14 November and 11.0 now.
- The rest (the decay above the act's floor) takes less now, -181 against -250 points a minute, because the mood sits lower.

The full table: `summary.txt`. Each match's line: `out/`.
