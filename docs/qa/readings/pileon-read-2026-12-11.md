# The Pile-On read (QA, 2026-12-11)

**For:** the EP, Game Design, Encounter. **Tree:** main `01005e31a`; the same runs repeat exactly on `b1da24fd3` (12 of 12 checked). **Records:** `docs/qa/runs/01005e31a/pileon/`. This is a reading, not a gate. No human played.

**Two data sets.** "Build" is Orb's two-PC build's data: every trial switch, the planet dials and Pile-On on. "Main" is the commit as it is.

**Players (scripted).**
- **Medium pad:** light presses only, 4 a second, defends half the blows. Game Design's targets are read by this one.
- **Mixed pad:** the same, with presses 60% light, 20% medium, 20% heavy.
- **Mash pad:** light presses only, 6 a second, never defends.

160 whole runs: 10 a cell on the build data (6 for the mash pad with two), 6 a cell on main. Two Godot jobs below normal. No script errors, no stalls: **every run cleared wave 8, and nobody ever went down**.

## Build data, all levels

| | Run alone | Body lost alone | Run with two | Body lost each, two |
| :--- | :--- | :--- | :--- | :--- |
| Easy, Medium pad / mixed | 7:38 / 7:21 | 19% / 11% | 6:18 / 7:35 | 10% / 5% |
| **Medium**, Medium pad / mixed | **8:27** / 7:45 | **46%** / 29% | 6:36 / 7:24 | 21% / **9%** |
| Hard, Medium pad / mixed | 9:15 / 8:41 | 80% / 59% | 6:44 / 7:33 | 26% / 10% |
| Medium, mash pad | 5:14 | 31% | 4:38 | 12% |

Wave times at Medium, alone, Medium pad (s): 38, 43, 46, 53, 56, 60, 65, 76.

## Against Game Design's targets (`docs/design/pile-on-tuning.md`, Medium, build data)

| # | Target | Medium pad | Mixed pad | Verdict |
| ---: | :--- | :--- | :--- | :--- |
| 1 | Twelve fodder 8 to 16 s alone | median 12.6 s (11.2 to 14.1) | 12.3 s | IN |
| 1 | A grunt takes one heavy, or 3 or more presses | bruiser 6 lights, speedster 4 | **5 to 7% of speedsters fell to 2 presses** (two mediums) | miss, GB-022 |
| 2 | Half of falls by medium or heavy, a third by heavy | none (light only) | 61 to 65%, 39% | IN |
| 2 | Heavy falls that hit a building (reported) | | **0%** | see below |
| 3 | Body lost 20 to 45% alone | **46%** (42 to 49) | 29% | **OUT** by 1 point for the Medium pad, GB-021 |
| 3 | At least 30 wind-ups a minute | 72 | 61 | IN |
| 3 | Mashing loses at least as much, clears at most 20% faster | mash loses **31%** against 46% and is **38% faster** | | **OUT** on both, GB-020 |
| 4 | Run 6 to 9 minutes alone; waves as listed | 8:27 (aim 7:30 to 8:00); wave 7 65 s (about 60) | 7:45, in | IN, slow end |
| 4 | Two or more in the fight 60% of each wave, none at most 10% | 93% or better, 1% | **31 of 80 waves under 60%; worst wave 34% empty** | **OUT with heavies**, GB-019 |
| 5 | Two: each loses 10 to 35% | 21% (18 to 24) | **9%** (5 to 12) | **OUT with heavies** |
| 5 | Two: nobody in reach at most 35% of a wave | 5% | **48%** | **OUT with heavies**, GB-019 |
| 5 | Two: run 6 to 8 minutes | 6:36 | 7:24 (one run 8:10) | IN |

## What is behind them

- **A launched enemy keeps its place until it lands** (GB-019). A replacement comes 2 ticks after that. A heavy's flight lasts 3.8 s at the median alone, 1.9 s with two (a medium's, 0.1 s). With two players using heavies, two or more enemies are in the fight only 39% of the time. Section 3 rule 6 of the tuning page expects the place to refill in 2 ticks.
- **The kept target costs health** (GB-021). Same seeds, Medium pad: main 37%, main plus the kept target 45%, the build without it 39%, the build 46%. The pad flies to the nearest enemy and not to its target, so a person may do better.
- **Heavy falls hit no house**, with or without the roof send's switch: World's half landed (`bf5b72756`) and nothing in the director calls it yet. With `data/biomes/roof.json` on, 0 of 1,959 heavy falls touched a building and every run was unchanged. Switching it on for Orb's build would change nothing today.
- **The ring never swung** (0 swing ticks in all 160 runs). That meets "no swing by a non-target" and "no launch swing", and misses section 3's totals (6 to 12 big, 12 to 30 small).

## Against the last read

QA had no earlier Pile-On read; the last one is Encounter's cut 2 (`docs/director/runs/fdbc83d9/horde-tougher-2/`). On main data this read repeats it: alone 7:47 and 37% (theirs 7:47, 37%), mixed 6:56 and 24% (6:56, 24%); two 6:11 and 15% (6:09, 14%), mixed 7:02 and 3% (6:53, 3%). **No regression** from the landings since (the body setup, the flee swing, the felling thud, the building scan). What differs is the build's data (above).

## Hard rules

0 blows closer together than the spacing, 0 wind-ups over the lane limit, 0 pushes against a held stick. Presses the probe first counted as unanswered (up to 65 a cell with the mash pad) were all held behind a blow in flight and thrown after it (13 of 13 traced). The only warning line is the probe's own leak notice at exit.

## Limits

The pads chase the nearest body, in height too, and climb far above the town (as high as 21,000 units), which a person may not. Camera's calm fix had not landed; nothing here reads the picture. The hitch fix was not timed.
