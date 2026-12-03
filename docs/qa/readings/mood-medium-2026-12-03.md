# Mood and light blows at Medium on 913f3587 (QA, 2026-12-03)

**For:** the EP, Game Design, Simulation, Encounter. Game Design's ruling (`rulings-2026-12-03.md`): mood and light-blow rows are read at Medium, because a computer-only Easy fight taps at an idle player's pace.

**Records (no new run).** The first §5c batch of the window 4 read, which played at Medium by mistake: 60 matches, seeds 1 to 60, computer against computer, whole-ring planets, switches as shipped (the trial switches off). Rows: `docs/qa/runs/913f3587/w4-read/5c-rows.md`. Further figures: `docs/qa/runs/913f3587/mood-medium/` (`mood_med.js`). The wave read's Medium records hold no mood events.

**Corrected the same day: the brink did play in act 4.** The row "act 4 arrives before the first brink" counts only act 4 reached strictly before the brink's tick. Of the 32 matches it failed, all 32 reached act 4 **on the brink's own tick** (the region break that puts him on the brink is also the act beat). So act 4 was on at the first brink in **60 of 60**; I reported 46.7% without that split. Game Design's new row (the brink plays in act 4, `mood.brinkAct4`) passes on this tree as it is: 60 of 60 here, 60 of 60 in the Easy batch, 12 of 12 on 14 November (Medium) and 12 of 12 with the scripted masher.

## §9's rows

| Row | Band | Reads | |
| :--- | :--- | :--- | :--- |
| Act 2 starts, median | 1:30 to 2:30 | 122 s | **PASS** |
| Act 3 starts, median | 2:30 to 4:00 | 208 s | **PASS** |
| Act 4 starts, median | 4:30 to 5:45 | 303 s | **PASS** |
| Act 4 arrives before the first brink (the old row) | at least 80% | 46.7% before it, 53.3% on its own tick: 60 of 60 by it | **FAIL** as worded; see the correction above |
| Calm share of match time | 20 to 40% | 53.5% | **FAIL** |
| Tense | 40 to 65% | 41.7% | PASS (1.7 points over the floor) |
| Frenzied | 5 to 20% | 4.8% | **FAIL** (0.2 under) |
| Calm share of act 1 | at least 60% | 98.0% | PASS |
| Frenzied share of act 4 | at least 15% | 17.8% | PASS |

Every match reached act 4. Twelve reached it after 345 s.

## The act clock

- **The three act timing rows pass at Medium.**
- **"Act 4 before the brink"** needs no clock: where it was not before the brink it came on the same tick (above). The earlier wording here, that the brink came first in those matches, was wrong.

## Light blows (no bar is ruled; "recovering" is the wording)

| Medium, computer against computer, seeds 1 to 12 | 14 November (`cf909e93`) | `913f3587` |
| :--- | ---: | ---: |
| Light blows a minute, both fighters | 292.0 | 196.5 (down 33%) |
| Light blows a minute of brawl | 615.8 | 541.0 (down 12%) |
| Brawls a minute | 2.53 | 7.62 |
| Mean brawl length, s | 11.4 | 2.9 |

All 60 seeds on 913f3587: 208.5 light blows a minute, 552.2 a minute of brawl, brawls 7.77 a minute at 2.9 s. So at Medium the loss is mostly the brawl being broken up; the slower tapping inside it is the smaller part. The brawl-exit park is the fix on its way and is not in this tree.

For comparison, §9 at Medium on 14 November (12 seeds): act 2 111 s, act 3 189 s, act 4 272 s, act 4 before the brink 91.7%, Calm 34.3%, Tense 44.9%, Frenzied 20.8%.

## The Easy reference: a scripted masher against the Easy computer

12 matches, seeds 1 to 12, the same tree and planets. Slot 0 is the scripted human (`QA_HUMAN=mash`: X every 8 ticks, the stick toward the foe), so the Easy computer follows a real presser. Figures: `runs/913f3587/mood-medium/easy-mash.txt`.

| Row | Band | Medium (60) | Easy, masher (12) |
| :--- | :--- | ---: | ---: |
| Match length median | (reference) | 373 s | 175 s |
| Act 2 / 3 / 4 starts, median | 90-150 / 150-240 / 270-345 s | 122 / 208 / 303 s | **73 / 99 / 133 s** |
| Act 4 before the first brink | at least 80% | 46.7% | 8.3% (1 of 12) |
| Calm | 20 to 40% | 53.5% | 7.2% |
| Tense | 40 to 65% | 41.7% | 10.4% |
| Frenzied | 5 to 20% | 4.8% | 82.4% |
| Calm share of act 1 | at least 60% | 98.0% | 17.2% |
| Light blows a minute, both | none ruled | 208.5 | 549.0 |
| Brawls a minute; mean length | | 7.77; 2.9 s | 7.31; 5.4 s |

The masher is not a stand-in for a player: it presses without pause, so the fight is Frenzied almost throughout and every act comes at about half its time. It shows how far a player's pressing can move these rows, with the computer-only Medium fight at the quiet end. The masher won 3 of 12.

## Limits

- One batch of 60, one tree, the trial switches off. The 14 November comparison is 12 matches.
- No human has played any of this.
