# Wave 1 re-read after window 3 (QA, 2026-12-01)

**For:** the EP and Game Design. **Before:** `wave1-reread.md` (main 23f4848b). **After:** main 02fc5163 (window 2 and window 3: lure-brink, brink-hunt, blur-loop, L4 at 275, pad-trim). Rows and pre-set levers are Game Design's (`docs/design/wave1-balance-read.md` section 6). Records: `docs/qa/runs/02fc5163/wave1/`.

**How.** The same tools, seeds and arms as the 23f4848b re-read. Computer against computer, 576 matches, 96 a cell (seeds 1001 to 1012, 2001 to 2012, 3001 to 3012, 4001 to 4012, each in both arms), three levels, switches off and the same five on (`beam_trial`, `grab_charge`, `ballistic_shots`, `flee_rules`, `landmark_swing`). Every run read its own switches back and every cell has one data hash. No errors, no match the clock ended. Rows the 23f4848b read did not record (brink to KO, openings, closes, contests) were re-run on the old tree, 48 a cell (blocks 1 and 2), and are read against the same 48 seeds of the new tree. Extra arms: Medium with `beam_segments` (48), the scripted player on Easy (96 a column), and a scripted tapper for the chase chain (96 a column).

## Read first

1. **Matches are shorter, and Medium with the switches off is inside the band.** Median s, off / on: Easy 526 / 632, Medium **436** / 513, Hard 491 / 583 (before 667 / 673, 544 / 602, 627 / 671). The 660 s cap: Easy 4 / **41%**, Medium 0 / 2%, Hard 0 / 7% (before 71 / 84, 12 / 28, 41 / 78). The 300 s floor holds everywhere: lowest p10 is 350 (Medium off).
2. **Five of six cells are still over 480 s, so the L4 lever trips** (below). Easy with the switches on is the problem cell: 41% reach the cap, and 24% of its finishers are the clock's.
3. **Turned-back openings fell a long way and Medium is under 20%.** Switches on, finisher openings from a turned back: Easy 92 to **59%**, Medium 41 to **12%**, Hard 26 to **8%**. `brinkEscape` does not trip.
4. **F6 got worse with the switches on and better with them off.** Medium on 56 to **36.5%**, Medium off 47 to **61.5%**. Part of the old on figures was the clock: a time-cap "KO" counts as a KO at the cap. With the cap's KOs left out the old on cells were still 57 / 89 / 75% (Medium / Easy / Hard, 8 to 35 KOs) and the new ones are 37 / 47 / 51%. So the switches-on brink now lasts longer (below).
5. **`beam_segments` no longer takes destruction away.** Medium, the same 48 matches: buildings fallen a match **95.3** with the stream, 94.4 with only the five (23f4848b: 55 against 121). Beam damage a match 2106 against 2035. Something that landed since (the stream carve) already does what the switch did; not traced to a line.

## The pre-set levers (docs/design/wave1-balance-read.md section 6)

| Lever or row | Reading | Trips? |
| :--- | :--- | :--- |
| L4 to 300: two or more cells over 480 s median and p10 at least 300 | Switches off: Easy 526, Hard 491 (2 cells). On: Easy 632, Medium 513, Hard 583 (3 cells). Lowest p10 350. | **Yes**, both arms. The lone-Hard-on exception does not apply: Hard on is 103 s over, Easy on 152 s |
| `brinkEscape` Medium 0.8 to 0.6: Medium's turned-back share over 20% | 12.4% of finisher openings (first opening of a match 17.7%) | No |
| Medium F6 under 60%: back to Game Design with the brink split by what extended it | Off 61.5% (passes by 1.5 points), **on 36.5%** | **Yes, on**. Split below |
| Protagonist under 45% with switches off: QA splits his losses by how they opened | Easy 40.6, Medium 47.9, **Hard 34.4**, pooled **41.0%** (118 of 288) | **Yes**. Split below; Combat proposes the number |
| Brink to KO median 45 to 90 s at Medium and Hard, both ways (from the loser's first entry) | Medium 58 / 79, Hard **41** / 62 (off / on). From his last entry: 49 / 73, **40** / 61 | Hard off is 4 s under |
| Median 360 to 480 s, p10 at least 300 s | See read first 1 | Lengths over (above) |
| No match with a rival on the brink over 3 minutes without an opening | Off: 0 of 288 (longest 171 s). On: **5 of 288** (Easy 4, Medium 1; longest 231 s) | Fails, on only |
| Destruction by tier (no band at T3, T4) | Below | Reported |

## Before and after (96 a cell; before is the 23f4848b re-read; off / on)

| Measure | Easy | Medium | Hard |
| :--- | :--- | :--- | :--- |
| Length median s | 667 / 673 to **526 / 632** | 544 / 602 to **436 / 513** | 627 / 671 to **491 / 583** |
| p10 / p90 s | 608 / 687 to 462 / 595 (on 504 / 714) | 432 / 665 to 350 / 522 (on 442 / 585) | 539 / 676 to 416 / 565 (on 495 / 644) |
| Reached the 660 s cap | 71 / 84% to **4 / 41%** | 12 / 28% to **0 / 2%** | 41 / 78% to **0 / 7%** |
| Finishers that are the clock's | 47 / 57% to 1 / 24% | 4 / 16% to 0 / 1% | 22 / 72% to 0 / 3% |
| Protagonist's wins | 42 / 48% to 41 / 43% | 46 / 38% to 48 / 55% | 41 / 49% to **34 / 38%** |
| Openings from a turned back (on) | 92% to 59% | 41% to 12% | 26% to 8% |
| First opening of a match a turned back (on) | 49% to 57% | 29% to 18% | 8% to 12% |
| F6: KO within 60 s of the loser's last entry | 60 / 83% to **62 / 33%** | 47 / 56% to **61 / 37%** | 68 / 91% to **70 / 47%** |
| Buildings fallen a match, tiers 3 / 4 (off) | 26.7 / 98.7 to 28.3 / 54.5 | 21.8 / 78.8 to 20.4 / 50.1 | 21.1 / 80.5 to 15.8 / 41.7 |
| ... (on) | 16.9 / 59.0 to 16.8 / 54.6 | 12.1 / 99.9 to 12.9 / 77.2 | 19.1 / 90.2 to 18.4 / 76.2 |
| Buildings fallen a match, all tiers (off / on) | 140.8 / 85.0 to **94.8 / 79.4** | 115.2 / 120.1 to **80.9 / 96.8** | 121.1 / 126.6 to **71.2 / 108.9** |
| Beams fired a match, both (off / on) | 19.3 / 18.4 to 16.4 / 23.1 | 14.7 / 21.6 to 11.8 / 22.1 | 11.5 / 18.2 to 9.6 / 21.9 |

Tiers 1 and 2 are 3 to 8 buildings a match in every cell, tier 3 is 13 to 28, tier 4 is 42 to 77. Tier 4 fell in every cell against 23f4848b: off 99 / 79 / 81 to 55 / 50 / 42, on 59 / 100 / 90 to 55 / 77 / 76 (Easy / Medium / Hard). Tier 4 is still where most of the buildings fall.

## Brink to KO, openings, closes and contests (the same 48 seeds; before 23f4848b to after 02fc5163; off / on)

| Measure | Easy | Medium | Hard |
| :--- | :--- | :--- | :--- |
| Loser's first entry to the KO, median s (before) | 50 / 19 | 70 / 53 | 34 / 16 |
| ... after | 57 / 112 | 59 / 72 | 48 / 69 |
| Share of those inside 45 to 90 s: before; after | 23 / 21%; 35 / 17% | 40 / 25%; 46 / 27% | 23 / 19%; 44 / 46% |
| First opening on the loser after his first entry, median s (before; after, 96 a cell) | 21 / 15; 24 / 35 | 28 / 32; 23 / 43 | 15 / 24; 20 / 31 |
| Matches with a brink stretch of over 180 s with no opening (before; after, 96) | 0 / 0; 0 / 4 | 0 / 1; 0 / 1 | 0 / 0; 0 / 0 |
| Openings a match, both fighters (before, 48; after, 96) | 1.0 / 0.7; 1.8 / 1.4 | 2.0 / 1.6; 2.1 / 1.9 | 1.6 / 0.6; 2.1 / 2.0 |
| ... closed by the brink fighter winning an exchange / surviving a finisher (after) | 77 / 23%; 94 / 6% | 72 / 28%; 86 / 14% | 89 / 11%; 94 / 6% |
| The loser's openings, closes a match (after, 96) | 1.5, 0.5; 0.9, 0.3 | 1.5, 0.5; 1.4, 0.4 | 1.6, 0.6; 1.4, 0.4 |
| Contests a match (a finisher the loser could survive), survived share (after, 96) | 1.15, 13%; 1.02, 2% | 1.13, 11%; 1.07, 7% | 1.04, 4%; 1.05, 5% |
| ... the same, all fighters | 1.20, 17%; 1.04, 4% | 1.31, 24%; 1.14, 12% | 1.13, 11%; 1.06, 6% |

Easy and Hard on moved the most: the loser stays on the brink for 112 and 69 s against 19 and 16 s (the old figures were measured at the clock: 39 of 48 and 40 of 48 of those matches ended on the cap). The "survived" share of closes and contests is small everywhere, and smallest with the switches on (Easy 2%, Hard 5%).

**Medium F6 on, what filled the time.** Of 96 matches, 35 KOs came within 60 s of the loser's last entry and 61 later (median 106 s; 23 over 120 s; 2 on the cap). Per match since his last entry, the slow ones had 1.43 openings against 1.09 in the fast ones, and **0.43 openings closed by the brink fighter winning an exchange, against 0.09**. 1 of the 61 had no opening at all. A finisher the loser survived: 0.02 a match. With the switches off the same split is 37 slow matches (median 83 s; closes won 0.70 against 0.12). The slow brink is made of exchanges the brink fighter wins, not of survived finishers, and with the switches on the first opening on him comes later (43 s against 23 s).

## The Protagonist, switches off

Pooled 118 of 288 wins (41.0%): Easy 39, Medium 46, Hard 33 of 96. He lost 170 and the Rival 118.

| | Protagonist's 170 losses | Rival's 118 losses |
| :--- | :--- | :--- |
| Last decisive exchange | launch, 170 of 170 | beam 59 / 30 / 24% (Easy / Medium / Hard), knockback, barrage, beam clash, launch |
| Kind of finisher | launch, 169 of 170 (1 clock) | beam, 118 of 118 |
| First opening on him | launch, 170 of 170 | beam, 118 of 118 |

The Protagonist is opened and finished by launches; the Rival is opened and finished by beams. Switches on, the same rows with the cause of each opening (escape, dash, no dash, turned back) are in `final-table.md`. That the Protagonist loses to launches and the Rival to beams is a reading of the records; why is not traced, and Combat proposes any number.

## Easy with the scripted player (Game Design asked)

Orb's kit script (`orbs_player.gd --solo --level=easy --combat --mode=kit`, 96 a column; left switches off, right the five on): match length median **299** s (95%: 292 to 306) and **281** s (266 to 288); p10 / p90 257 / 349 and 221 / 351. The scripted player wins 78% and 88%. Under 360 s against 526 and 632 for computer against computer: the human-shaped player ends Easy fights far sooner than two computers do, so Easy's real length sits between the two, and the band should not be read from the computer-only figure for Easy alone. The scripted player wins none of 701 struggles (it never surges), so struggle rows from this script mean nothing.

## Chain length by send kind (Game Design asked)

The chase chain is the tap chain after a send (`chase.tap`; the computer never taps, the rally is off), so it needs a player. A scripted tapper (slot 0: taps X every 18 ticks, a heavy of B held 50 ticks every 150), Medium, 96 matches a column: 48 chains with the switches off, 51 on. Chains by the kind of the send that opened them (all links counted):

| Send kind | Chains (off / on) | Links, median / most | Catches in a chain, mean |
| :--- | :--- | :--- | :--- |
| DRIVE DOWN | 23 / 22 | 2 / 4 | 1.7 / 2.1 |
| UPPERCUT | 10 / 10 | 4 and 1 / 4 | 2.6 / 1.6 |
| SMASH ACROSS | 6 / 9 | 4 / 4 | 2.7 / 3.0 |
| PROP SMASH | 3 / 5 | 4 / 4 | 4.0 / 3.2 |
| CLIFFSIDE | 2 / 4 | 2 and 4 / 2 and 4 | 2.0 / 2.8 |
| All | 48 / 51 | 2 / 4 | 2.25 / 2.31 |

Nothing went past four links. Whether the fifth tap is held back by ki (the price rises 1.5 times a tap) or by something else was not checked. The kinds with three or fewer chains are in `chase-chain.md`. The tapper is a scripted stand-in, not a player: it taps on a clock whether or not a send is flying.

## Row definitions from Game Design's section 7 (2026-12-01; read from the next re-read on)

- **F6 is recast** (Game Design section 7, clarified 2026-12-01): it counts the turn itself, once per brink stretch, from his first turn in it (the collector's `backsBrink`; a second turn inside one opening is not a second run). The bar is not 9 of 10: **a brink stretch with a turned back ends in a KO within 60 s more often than a stretch with no turn, at every level, both ways.** A brink stretch is one fighter's entry to the brink until he leaves it, is KO'd, or the match ends. With a turn, the 60 s run from his first turn; with none, from the entry. The aggregator row (`qa/wave-read.js`, "F6 (Game Design section 7)") reports both shares, the share that ended in the KO at all, and says "TURN COSTS NO MORE" when the shares do not fall the right way. "Both ways" is read as switches off and on: with the switches off the flee rules are off, nobody turns, and the row will say so rather than compare nothing. The old row ("KO within 60 s of the loser's last entry") is kept only to read against earlier reads. These 02fc5163 records do not hold `backsBrink`; the row's first real read is after window 4. It was run on four new Medium matches (seeds 3008 to 3011, the five switches on) to prove it works: 1 stretch with a turn (KO within 60 s of the turn) against 7 without (1 of 7). That is four matches, not a reading. The nearest reading on the 02fc5163 records is the sim's finisher openings that came from a turned back, finished within 60 s of the opening: Easy on 39 of 77 (51%), Medium on 10 of 23 (43%), Hard on 9 of 15 (60%); switches off none. It is not the recast row and is not called a pass or a fail.
- **The 3-minute row** is now: none at Medium and Hard; Easy reported. This read: Medium 1 of 96 (switches on), Hard 0 of 96, off 0 of 288; Easy on 4 of 96.
- **The Medium match** is seed 3010, default arm, the five switches on, 650 s long. PROTAGONIST (slot 0) went on the brink at 446.6 s, and his first opening came at 635.9 s, 189 s later; he turned his back 16 times in the match and ran 24 spells. The Rival went on the brink at 534.8 s and had no opening either. The Rival finished him with a launch at 650.1 s. Sent to Encounter through the EP.
- **The on set becomes six switches** (`beam_segments` joins `landmark_swing`, `beam_trial`, `grab_charge`, `ballistic_shots`, `flee_rules`). The next read's on cells carry all six; this read's on cells carry five, and `beam_segments` was read apart (Medium, 48 matches).

## What was not done

- The collector's "rally" lists stay empty: the rally is off in main.
- Struggle rows A to F were not part of this brief and were not re-read.
- Brink split by what extended it is the reading above (closes, openings, survived finishers); the sim's own cause for each extension was not recorded.
- No human has played any of this. The figures say how two computers, or one scripted player and a computer, behave.

## Files

`docs/qa/runs/02fc5163/wave1/`: `final-table.md` (96 a cell), `before-23f4848b-new-rows.md` and `same-seeds-02fc5163.md` (48 a cell, the new rows), `f6-split.md`, `f6-without-cap.md`, `easy-scripted.md`, `beam-stream-medium.md`, `chase-chain.md`. Tools: `qa/wave-read.js` (new rows, `--chain=`), `qa/godot/wave_read.gd` (closes, contests, chase chains, `--script=chain`).
