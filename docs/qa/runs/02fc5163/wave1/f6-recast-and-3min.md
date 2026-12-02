# Game Design section 7's recast rows, read on the 02fc5163 records (96 a cell; QA 2026-12-01)

F6 (recast): a fighter who turns his back on the brink is finished within 60 s in 9 of 10. These records do not hold the moment he turns his back on the brink (the collector gained `backsBrink` after them), so the nearest reading is: the sim's finisher openings that came from a turned back, and whether that fighter was KO'd within 60 s of the opening. Switches off: none (the flee rules are off). The 3-minute row: matches with a rival on the brink over 180 s without an opening, by seed, arm and the longest stretch.

```
easy off: 96 matches; openings from a turned back 0 (in 0 matches), finished within 60 s: 0 (-%); first such opening of a match: 0 of 0 (-%); matches over 180 s without an opening: 0
easy on: 96 matches; openings from a turned back 77 (in 66 matches), finished within 60 s: 39 (51%); first such opening of a match: 36 of 66 (55%); matches over 180 s without an opening: 4 seeds 1002/swap/gap 231s, 2008/default/gap 186s, 3002/swap/gap 201s, 4009/swap/gap 210s
medium off: 96 matches; openings from a turned back 0 (in 0 matches), finished within 60 s: 0 (-%); first such opening of a match: 0 of 0 (-%); matches over 180 s without an opening: 0
medium on: 96 matches; openings from a turned back 23 (in 23 matches), finished within 60 s: 10 (43%); first such opening of a match: 10 of 23 (43%); matches over 180 s without an opening: 1 seeds 3010/default/gap 189s
hard off: 96 matches; openings from a turned back 0 (in 0 matches), finished within 60 s: 0 (-%); first such opening of a match: 0 of 0 (-%); matches over 180 s without an opening: 0
hard on: 96 matches; openings from a turned back 15 (in 14 matches), finished within 60 s: 9 (60%); first such opening of a match: 9 of 14 (64%); matches over 180 s without an opening: 0
```
