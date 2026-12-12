# Pile-On with the flurry rule counting between presses (2026-12-12)

QA & Balance, for the EP and Game Design. Commit `20d3911e8` (Encounter: the flurry rule counts between the two presses). Orb's full build state, Medium, scripted pads, 52 runs. Records: `docs/qa/runs/20d3911e8/pileon-flurry/` (tables, scripts, switches read-back, the control read).

## Verdict

| Judged | Reads | |
| :--- | :--- | :--- |
| 1. Halves per run, mixed and light-only | **0 and 0**, in every run (mixed alone 10 runs, mixed two 6, light-only 6; heavy 6 also 0) | **Pass** |
| 2. Mixed alone averages 7:00 or more | **7:18** (7:00 to 7:31, ten seeds) | **Pass** |
| 2. Wave 8 averages 60 s or more | **61.3 s** (55 to 69; 4 of 10 runs under 60) | **Pass, thinly:** the margin is 1.3 s and a seed moves it by 1.5 s or more |
| 3. Masher within 20% of the mixed pad, and loses more | **11% faster alone** (13% with two); loses **55% against 39%** (two: 30% against 24%); still halved 856 lights a run alone | **Pass** |
| 4. Field, downs, clears | two or more in the fight 83% or more on every wave except the heavy pad alone (worst wave 65%, none under 60%); none in the fight 5% or less except heavy alone (9%, none over 10%); **0 downs, every run cleared** | Pass |
| 4. Houses in roof reach at each wave's start | table below; end of wave 2 at least 75% in every cell | Pass (the rule), but the town wears faster than before |

Nothing goes back to Game Design under their own rule (neither line is under). The thin margin on wave 8 is reported below.

## What moved, against the same read one commit earlier

The control is the same state and seeds on `164972240`, the rule counting landings. Its mixed-alone cell matches the earlier `e3e708949` read at gap 125 to the second (7:27, 436 halves, 41%), so the commits between did not move this pad.

| Mixed alone, ten seeds | Rule on landings (control) | Between presses (new) |
| :--- | ---: | ---: |
| Halves in all runs | 436 (36 to 50 a run) | **0** |
| Run mean (range) | 7:27 (7:14 to 7:40) | **7:18** (7:00 to 7:31) |
| Wave 8, s (range) | 65.4 (56 to 70) | **61.3** (55 to 69) |
| Body lost % mean (range) | 41 (40 to 43) | **39** (37 to 43) |
| Wave times 1 to 8, s | 33 38 40 44 49 53 55 65 | 33 38 39 43 48 50 55 61 |

The rule gave back 9 s of run and 4 s of wave 8 and took 2 points off the body lost. Game Design's own six seeds read 7:16 and 39%; these ten read 7:18 and 39%. Per run (seeds 1001 to 1010): 7:24 7:07 7:22 7:00 7:16 7:26 7:20 7:15 7:31 7:14; wave 8: 59 56 57 55 62 69 64 65 62 64 s.

| Other cells | Control | New |
| :--- | :--- | :--- |
| Mixed two (6 seeds) | 6:17, 25% each, 464 halves | **6:13**, 24% each, **0 halves** |
| Light-only alone (6) | 8:42, 55% lost, 733 halves | **8:07**, 50% lost, **0 halves** |
| Heavy alone (6) | 6:20, 21 halves | 6:20, 29% lost, 0 halves |
| Mash alone (6) | 6:20, 52% lost | 6:29, 55% lost, 5,136 halves (856 a run) |
| Mash two (6) | 5:23, 29% | 5:25, 30%, 6,569 halves |

The light-only pad is the one the rule was written for: it was halved 733 times and now never is. It is faster by 35 s and loses 5 points less, under the 57% Game Design had accepted. Against it, the masher is 20% faster (the limit's own number), and loses more (55% against 50%); the limit is judged on the mixed pad, where it is 11%.

## The field and the town

| Cell | two or more in the fight, worst wave / mean | none in the fight, worst / mean | downs | cleared |
| :--- | ---: | ---: | ---: | ---: |
| mixed alone | 89 / 95 | 2 / 1 | 0 | 10 of 10 |
| mixed two | 83 / 91 | 5 / 1 | 0 | 6 of 6 |
| light-only alone | 92 / 96 | 1 / 1 | 0 | 6 of 6 |
| mash alone, two | 91 / 96, 83 / 93 | 1 / 1, 2 / 1 | 0 | 12 of 12 |
| heavy alone | 65 / 81 | 9 / 3 | 0 | 6 of 6 |

Hard rows over the 52 runs: no seat held more than 2 in flight; a body held in its place with a slot free 0; a light spoiling a winding grunt's wind-up 0; a grunt felled by fewer presses than its row 0; no script errors.

**Houses in roof reach of the start spot (12 of them), standing at the start of waves 1 to 8, %, mean:**

| Cell | Wave 1 to 8 start | At the end (lowest) | Runs that lose half | First house lost, s | Half gone, s |
| :--- | :--- | :--- | :--- | ---: | ---: |
| mixed alone, ten | 100 98 98 95 88 78 70 61 | 58% (6 of 12) | **6 of 10** (control 4) | 116 (control 148) | 308 (353) |
| mixed two, six | 100 89 75 67 60 57 56 56 | 56% (6 of 12) | 4 of 6 (control 6) | 14 | 162 (200) |
| heavy alone, six | 100 92 85 79 68 60 57 54 | 54% (6 of 12) | 4 of 6 | 18 | 223 |
| light-only, mash alone, mash two | 100 all run | 100% | 0 | - | - |

The end of wave 2 holds at least half in every cell (the wave 3 start: mixed alone 98%, mixed two 75%, heavy alone 85%). It never goes below 6 of 12. The mixed pad alone now wears the start town faster: it ends at 58% against 69%, and half of it is gone in 6 runs of 10 against 4. This comes with the shorter, harder-hitting run (more structures lost a run: 7.2 against 6.6). Not a rule failure; it is the cost of steady play counting whole.

## Not comparable with the earlier reads

- The earlier read (`e3e708949`, `docs/qa/readings/pileon-newest-build-2026-12-11.md`) set 20 trial rows and read the original setup; this one sets Orb's full state (23 rows, the three more being `--lan`'s) and reads every cell with `--lan`. That earlier read found the LAN setup identical, run for run, so the numbers compare. The control's mixed-alone cell matching the earlier gap-125 cell exactly is the check that they do.
- The earlier gap-125 cells were a scratch tree (gap changed by hand). Now 125 is in the commit's own data.
- Seeds: ten for mixed alone, six for the rest here; the earlier reads used ten for mixed two, mash alone and heavy. Mixed two and mash two compare on the first six seeds only in spirit (the control row, same six seeds, is the exact comparison).
- Not read: Easy and Hard, flight off, and the roof, start-town cause and "by row" counts (see the 2026-12-12 correction in the earlier reading).

## Thin and open

- Wave 8's 61.3 s is a pass on this seed set with 1.3 s to spare; 4 of 10 runs are under 60. A different ten seeds could land either side. If Game Design wants a margin, their named lever (three more weak enemies in each of waves 2 to 8, about 19 s) is theirs; I'm not recommending it.
- GB-020: both halves hold with the rule on. The masher still mashes (856 halves a run alone), so the rule is firing where it should.
