# Stick read on HEAD `bfe74ff1a` (stick-chances, 17 December)

Game Design's two-arm read (`docs/design/rulings-2026-12-13.md`, "QA's gate read: B on its floor, the stick far under it"): the walk-in stick and the kit player, Medium, Orb's state, 60 matches an arm (kit: 100 a tree). B is not read again, since nothing of B's moves. Scripted pads only: nobody played or watched a match. Below-normal priority, 3 jobs (one charge, two kit). Reader as in `docs/qa/pending/charge-reader-apart/` (two cases counted apart).

## Verdict

| Line | Read | Verdict |
| :--- | :--- | :--- |
| Walking in with the stick, 12% to 55% (7 of 60 or more) | **8.3%** (5 of 60) | **Under the 12% line.** Goes back to Game Design by its own rule. Was 1.7% on c66d2c3ab (1 of 60) and 23.3% before the count (14 of 60) |
| Kit player within 5 points | 31 of 100 with, 32 of 100 without the count and the stick's own chances | **Pass** (1 point under) |

The arm is 60 matches, so 5 of 60 has a 95% interval of about 3 to 18%; 7 of 60 would have passed. It is a near miss on a noisy read, not a clear one. I can play 60 more seeds on the same tree if Game Design wants the line settled by a bigger arm; I have not, since the brief was 60 an arm.

## What moved, against c66d2c3ab (the stick's chances 0 / 30 / 60 then, 0 / 15 / 30 now)

| Walk-in stick | c66d2c3ab | HEAD |
| :--- | ---: | ---: |
| Matches won | 1 of 60 (1.7%) | 5 of 60 (8.3%) |
| Holds tried / charges begun | 9,773 / 6,428 | 11,841 / 7,560 |
| Reached full | 90.1% | 88.7% |
| Stopped before the let-go | 12.0% | 10.1% |
| Stopped by a grab | 125 | 88 |
| Stopped by a beam / launch | 379 / 173 | 364 / 174 |
| Let go: hit | 2,775 | 4,189 |
| Met a flight strike | 22 (3 at the top stage) | 26 (4, 15.4%) |

The grab stops fell by a third and the blows that hit rose by half, so the stick's own chances do what they were set to do. The stick's other stops are the computer's beams and launches, which the count and the chances do not touch (538 of 765 stops), and that is the ceiling the 23.3% read already had.

## The rest of the stick arm

- **Spent holds:** 9 of 11,841 (0.1%; was 61 of 45,170 across the six arms): flying in at a downed rival 3, queued press with nothing earlier 2, answering his taunt 2, meeting a returner 1, lunge 1. Kinds not 0 here: the fly-in, taunt, queued and returner kinds, one to three each, from one arm only.
- **Apart, not spent:** a snap he slipped with a dodge 11, a full charge that went by itself at its limit 1. Exchanges of an earlier press, not counted: 19.
- **§4:** 9 of 6,769 released charges dropped by his signature (0.1%), none "let go" or "on the way". **§3:** top-stage share of flight-strike meetings 15.4% (line 25%); no trigger met.
- **Dodged / out of reach:** 0.8% / 2.6% of the released. 79 charges (1.0%) lost with no word from the sim (it was 43 of 6,428 on c66d2c3ab, 0.7%).
- **Kit player** (`kit-table.md`): numbers identical to the c66d2c3ab read on both trees (31 and 32 wins, 3.60 and 3.61 planned exchanges a minute, 286 and 287 s median). I did not trace why; the stick's own chances and the other commits since appear not to reach the one-on-one kit player.

## How it was run

- `bfe74ff1a` archived, put in Orb's state with `tools/orb-state.mjs` (30 keys of 27 rows, read back 0 wrong), imported. The reader's two files copied in from the working tree.
- "Without" tree: the same with `data/director/ai.json` `grabCharge.holdOther.medium` `[1, 0, 0]`, `grabCharge.holdCount.medium` `"window"`, and `byCountStick` removed from `levels.medium.brawl.holdAnswer` (so the stick uses `byCount`). Only that file differs.
- Stick arm: `node qa/charge-read.js run --root=<tree> --out=<dir> --procs=1 --hands=stick --places=plain --levels=medium --matches=60`; table by `node qa/charge-read.js table <dir>`. Kit: `scripts/kit-run.js` (seeds 1 to 100 a tree), table by `node qa/combat-base.js F=<dir> N=<dir>`. Runs ended 12:43 (kit) and 12:48 (stick).

## The stick's own "without the count" arm (added later the same day, at Game Design's ruling at the end of section 8)

One more arm: walk-in, plain, Medium, 60 matches, on the "without" tree of this read (the count off and the stick on `byCount`; only `ai.json` differs from HEAD). Pass if it wins 10 or fewer of 60 (the 5 of 60 above is then at least half of it). No kit or spent-hold re-read.

| Walk-in stick, 60 matches | Won | Holds tried | Charges begun | Reached full | Stopped before the let-go | Stopped by a grab |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| HEAD (the count and the stick's own chances) | 5 (8.3%) | 11,841 | 7,560 | 88.7% | 10.1% | 88 |
| Count off ("without") | **10 (16.7%)** | 11,337 | 7,151 | 87.7% | 10.2% | 64 |

**Verdict: the stick passes, on the line.** 10 of 60 is the most the ruling allows, and 5 of 60 is exactly half of it. The count-off arm read 14 of 60 (23.3%) in the 77bd10806 joint read and 10 of 60 here, so the arm's own noise is about 4 matches; half of 10 and half of 14 are 5 and 7, and the HEAD read sits at the lower of the two. Table: `stick-without-table.md`, lines: `stick-without-matches.txt`.

Not in this arm: spent holds were 5 of 11,337 (taunt 3, fly-in 1, returner 1), with 8 slipped snaps and 1 full charge by itself apart; none of it was asked and none is a gate here.
