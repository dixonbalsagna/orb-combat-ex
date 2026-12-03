# Mood and light blows at Medium on 913f3587 (QA, 2026-12-03)

**For:** the EP, Game Design, Simulation, Encounter. Game Design's ruling (`rulings-2026-12-03.md`): mood and light-blow rows are read at Medium, because a computer-only Easy fight taps at an idle player's pace.

**Records (no new run).** The first §5c batch of the window 4 read, which played at Medium by mistake: 60 matches, seeds 1 to 60, computer against computer, whole-ring planets, switches as shipped (the trial switches off). Rows: `docs/qa/runs/913f3587/w4-read/5c-rows.md`. Further figures: `docs/qa/runs/913f3587/mood-medium/` (`mood_med.js`). The wave read's Medium records hold no mood events.

## §9's rows

| Row | Band | Reads | |
| :--- | :--- | :--- | :--- |
| Act 2 starts, median | 1:30 to 2:30 | 122 s | **PASS** |
| Act 3 starts, median | 2:30 to 4:00 | 208 s | **PASS** |
| Act 4 starts, median | 4:30 to 5:45 | 303 s | **PASS** |
| Act 4 arrives before the first brink | at least 80% | 46.7% (28 of 60) | **FAIL** |
| Calm share of match time | 20 to 40% | 53.5% | **FAIL** |
| Tense | 40 to 65% | 41.7% | PASS (1.7 points over the floor) |
| Frenzied | 5 to 20% | 4.8% | **FAIL** (0.2 under) |
| Calm share of act 1 | at least 60% | 98.0% | PASS |
| Frenzied share of act 4 | at least 15% | 17.8% | PASS |

Every match reached act 4. Twelve reached it after 345 s.

## The act clock

- **The three act timing rows pass at Medium.**
- **"Act 4 before the brink" fails, and the clock as ruled would not change it.** The first brink comes at a median 311 s. Forcing act 4 by 345 s, with nothing else moved, gives the same 28 of 60: where the brink came first, it also came before 345 s (or act 4 would not have been later than it). A simple count on the records, not a run with the clock in.

## Light blows (no bar is ruled; "recovering" is the wording)

| Medium, computer against computer, seeds 1 to 12 | 14 November (`cf909e93`) | `913f3587` |
| :--- | ---: | ---: |
| Light blows a minute, both fighters | 292.0 | 196.5 (down 33%) |
| Light blows a minute of brawl | 615.8 | 541.0 (down 12%) |
| Brawls a minute | 2.53 | 7.62 |
| Mean brawl length, s | 11.4 | 2.9 |

All 60 seeds on 913f3587: 208.5 light blows a minute, 552.2 a minute of brawl, brawls 7.77 a minute at 2.9 s. So at Medium the loss is mostly the brawl being broken up; the slower tapping inside it is the smaller part. The brawl-exit park is the fix on its way and is not in this tree.

For comparison, §9 at Medium on 14 November (12 seeds): act 2 111 s, act 3 189 s, act 4 272 s, act 4 before the brink 91.7%, Calm 34.3%, Tense 44.9%, Frenzied 20.8%.

## Limits

- One batch of 60, one tree, the trial switches off. The 14 November comparison is 12 matches.
- The scripted human at Easy (`QA_HUMAN=mash`), the ruling's reference, was not run: it needs a new probe.
