# Where the switches-on arm's extra time before the brink goes, at Hard: the paper (Simulation, 2026-12-01)

Game Design's ruling, `docs/design/wave1-balance-read.md` section 7 item 1:
- Hard with the switches on stays about 50 s over the band after L4 300.
- The lever comes from a split, off against on, by source of wear and by time spent: struggles, the flee rules, grab charges and beams.

This is the paper: what QA's window-3 records already say, and the probe that would split the rest. Its run is for a later window.

## What QA's records say (`docs/qa/runs/02fc5163/wave1/final-table.md`, main 02fc5163, 96 matches a cell)

Hard, switches off against on:

| Measure | off | on | On, against off |
| :--- | ---: | ---: | :--- |
| match length, median s | 491 | 583 | +92 |
| loser's first brink entry to the KO, median s | 41 | 62 | +21 |
| **so, before the brink (roughly; medians don't subtract)** | about 450 | about 520 | **about +70** |
| beams fired a match (both) | 9.6 | 21.9 | more than twice as many |
| ... left the beam (dodge or part) a match | 0.1 | 9.6 | most new beams are left |
| ... beam outcomes | CLASH 60%, HIT 21%, GUARD 11%, DEFLECT 7% | PART 47%, DODGE 22%, MISS 13%, HIT 7%, PASS 7%, GUARD 4% | off, beams meet (clashes); on, 82% part, dodge or miss, and 7% hit |
| ... beam damage a match (both) | 1,524 | 1,798 | +18%, from 2.3 times the beams |
| struggles a match | 8.00 | 4.25 | half as many |
| ... ended by a detonation | 44% | 32% | fewer detonations |
| grab tries a minute (both) | 3.02 | 1.72 | -43% |
| shots fired a match (both); hit a fighter, per shot | 172; 31% | 213; 29% | more shots, a little less sure |
| share of match time a fighter is running (beyond 12.5 BH) | 7.4% | 10.0% | +2.6 points, about +15 s a match |
| running spells of 1 s or more, a match | 16.4 | 23.1 | +6.7 |
| back turned / winded a match (flee rules) | 0 / 0 | 11.2 / 0.5 | new |
| world swings a match; from a launch | 50.9; 4.8 | 29.1; 12.5 | fewer swings, more from launches |

**What that suggests (to test, not ruled):**
1. **The beam trial spends time and lands less.** Twice the beams; 82% are parted, dodged or missed, 7% hit, and the clashes are gone (60% of beams off). A trial beam is a long play (front speed, part, clash), so the first suspect is the extra time in and around beams that ends without wear.
2. **Fewer struggles and fewer grabs** take sources of heavy wear away (a detonation, a throw). Less wear a minute means the brink comes later.
3. **The flee rules** add running time, about +15 s a match by QA's running share, and turned backs that end in nothing.
4. **Shots** are more, a little less sure: small, probably a wash.

QA's table can't split the time before the brink. Its rows are whole-match, with no clock to the first brink and no wear by source. So the probe.

## The probe (a scratch copy; no change to main)

**Where:** a scratch copy of `qa/godot/wave_read.gd`, as the L4 brink probe was (`docs/sim/runs/87b429e8/length-l4/at-275/probe/`). Same matches as QA's Hard cells: QA's seeds, 96 a cell, off and on, `tools/trial-switches.mjs` for the on copy. It writes nothing to the state, so every match is the same length to the tick as QA's plain read. The probe checks that, as the L4 probe did.

**Two ledgers per fighter, from the start to each fighter's first brink entry (and to the loser's):**

1. **Wear, by source.**
   - Hook: `SimDamage.hurt` (`sim/core/damage.gd`), and the guard wear it routes to `SimWounds.addGuardWear`.
   - It records the wear each call adds (`f.wear` before and after) under its `kind` and `fam`.
   - The tally's sources: melee (light, medium, heavy), launch impact (ground, building), beam (hit, part, detonation), shot, grab and throw, knockback, guard (block) wear.
   - Overtime's ramp is in `wearK`, so the same damage is worth more late. The ledger keeps damage and wear both, so a source that only comes late doesn't look bigger than it is.
2. **Time, by what's happening each tick**, one bucket a tick, the first that applies:
   - **in a beam struggle:** a beam with its struggle running;
   - **a beam in play:** either fighter's beam in flight, or being parted or dodged;
   - **in a grab:** a grab charge, a clinch or a throw (`DirInterrupt`'s grab state);
   - **fleeing:** his back turned, or winded (`SimFlee`);
   - **running:** QA's definition, flying away beyond 12.5 BH;
   - **in an exchange:** `S.dirS.ex` running (melee, launches, knockbacks);
   - **apart:** none of those.

   The buckets come from the state the sim already keeps, read each tick, so the probe can't change a match. Their exact fields are named when the probe is cut.

**What it returns**, off against on, Hard, all 96 pairs:
- Time to the first brink, median and mean, and its parts by bucket. The extra time on, bucket by bucket, adds up to the whole difference.
- Wear a minute by source, in each bucket: where wear is lost or comes slower.
- The same for Medium, as a cross-check: Medium on is over by about 30 s.

**The question it answers:** whether the extra time is the beam trial's, the flee rules', or the missing struggles and grabs. Encounter's or Game Design's lever follows from the biggest bucket.

**Cost:** about 192 matches at Hard and 192 at Medium, as QA's batches, at `--jobs=3` below normal: roughly QA's own read. The probe itself is about 150 lines of scratch GDScript.
