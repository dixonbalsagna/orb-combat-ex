# Pile-On speed: runs

Encounter, 2026-12-14. These are the rows from Game Design's [rulings-2026-12-14.md](../../../../design/rulings-2026-12-14.md), section 1. They're readings, not gates.

**Setup**
- **The tree:** main at `2a38aa0b0` in Orb's state (`tools/orb-state.mjs`, 26 keys), at Medium, alone.
- **`horde.json` versions:** as it is today; Game Design's `circling.patch` and `arrival.patch` (in `docs/design/pending/pile-on-speed/`) both applied; and both with `play.gapTicks.medium` at 135, not 125.
- **The probe:** QA's Pile-On read (`docs/qa/runs/01005e31a/pileon/scripts/pileon_read.gd`) with readings added: `pile_speed.gd.txt`. The table comes from `spsum.py.txt`.
- **The pads,** both QA's: X only (four presses a second, defends half the blows), and mixed (the same, with its presses 60% X, 20% Y, 20% B).
- **Runs:** 8 to a cell, seeds 1001 to 1007 and Orb's seed 11762653. One Godot at a time, below normal priority, with fresh data each run. A run took 60 to 80 seconds.

## What each column means

- **Pack speed:** a body circling you (in the fight, not winding up, open, reeling, arriving or sent), from one tick to the next, along the ground, up and down, and in depth. In bh a second.
- **Reversal:** a circling body's movement, over 2 bh a second, turning more than a right angle from its last.
- **Coin turn:** the stop-and-hop (`coin_plant`), from a circling body.
- **Arrival in the picture before its wind-up:** from the tick an arriving body is first within 10 bh along and 5.6 bh up or down from the player, to its first wind-up. **The 20 bh picture is my estimate, not Camera's frame.**
- **Fell to the next thing for the eye:** from a pack body's fall to the next of these: a wind-up at the player, an arrival coming into the picture, or a pack blow landing on the player.

## Today against Game Design's two changes

| Data | Pad | Runs | Pack speed mean, bh/s | 90th pct | Reversals /s | Coin turns /s | Pack hits a run | Body lost mean (range) | Run, min mean (range) | Twelve fodder median s (in 8-16) | Arrival in picture before wind-up, median s (10th pct; share under 0.5 s) | Fell to next thing for the eye, median s (10th pct) |
| :-- | :-- | --: | --: | --: | --: | --: | --: | :-- | :-- | :-- | :-- | :-- |
| before | X only | 8 | 19.9 | 39.2 | 4.42 | 3.36 | 233 | 50% (45 to 52) | 8.16 (8.01 to 8.27) | 12.0 (8 of 8) | 1.00 (0.55; 0%) | 0.23 (0.05) |
| before | mixed | 8 | 20.8 | 39.2 | 4.18 | 3.25 | 184 | 39% (37 to 42) | 7.28 (7.02 to 7.44) | 11.5 (8 of 8) | 0.87 (0.55; 0%) | 0.23 (0.07) |
| both | X only | 8 | 8.0 | 14.8 | 0.56 | 0.00 | 210 | 46% (44 to 48) | 7.76 (7.68 to 7.91) | 11.3 (8 of 8) | 0.87 (0.57; 0%) | 0.18 (0.03) |
| both | mixed | 8 | 8.7 | 15.2 | 0.56 | 0.00 | 159 | 35% (33 to 36) | 7.13 (6.92 to 7.23) | 10.4 (8 of 8) | 0.77 (0.57; 0%) | 0.22 (0.03) |
| both-gap135 | X only | 8 | 8.0 | 14.8 | 0.56 | 0.00 | 199 | 43% (41 to 47) | 7.74 (7.63 to 7.93) | 11.5 (8 of 8) | 0.82 (0.57; 0%) | 0.18 (0.05) |
| both-gap135 | mixed | 8 | 8.9 | 15.2 | 0.52 | 0.00 | 153 | 33% (28 to 35) | 7.11 (6.97 to 7.34) | 10.5 (8 of 8) | 0.80 (0.57; 0%) | 0.25 (0.05) |

- before: the X-only pad loses 50% against the mixed pad's 39% (at least as much: yes); its run 8.16 min against 7.28 (no more than 20% faster: yes)
- both: the X-only pad loses 46% against the mixed pad's 35% (at least as much: yes); its run 7.76 min against 7.13 (no more than 20% faster: yes)
- both-gap135: the X-only pad loses 43% against the mixed pad's 33% (at least as much: yes); its run 7.74 min against 7.11 (no more than 20% faster: yes)

**Falls followed by something new,** over all 8 runs of each cell:

| Data | Pad | Within 15 ticks | Within 30 ticks |
| :-- | :-- | --: | --: |
| Today | X only | 91% | 96% |
| Today | mixed | 92% | 97% |
| Both | X only | 61% | 81% |
| Both | mixed | 56% | 83% |
| Both, gap 135 | X only | 60% | 77% |
| Both, gap 135 | mixed | 53% | 83% |

**Orb's seed alone,** mixed pad: today it lost 39% in 7:13, and with both changes 35% in 7:10. X only: today 52% in 8:16, with both 44% in 7:43.

## The follow-up: flat out beyond 8 bh (`play.farFlatOut`)

**Setup**
- **The tree:** main, plus `far.patch` and its two grants (`docs/director/pending/far-flat-out/`), in Orb's state, with Game Design's two changes, the switch on and off.
- **The roaming pad:** the X-only pad, except that every 20 s it flies off flat out for 3 s.
- **Back to two within 8 bh:** after each flight, how long until two pack bodies are within 8 bh of the player again. "Never" means not before the next flight.
- **Within 8 bh:** circling bodies inside `seenBh` only.
- **"Today":** `horde.json` as it is on main, without Game Design's changes.
- **The probe:** `pile_speed2.gd.txt`. The table comes from `sp2sum.py.txt`.

| Far flat out | Pad | Runs | Circling within 8 bh: mean, bh/s (90th) | Reversals /s within 8 bh | All circling: mean (90th) | Coin turns /s | Pack hits a run | Body lost mean (range) | Run, min mean (range) | Twelve fodder median s (in 8-16) | Back to two within 8 bh after a 3 s flight: median s (90th; never) | Arrival in picture before wind-up, median s (10th) | Fell to next thing, median s (10th) |
| :-- | :-- | --: | :-- | --: | :-- | --: | --: | :-- | :-- | :-- | :-- | :-- | :-- |
| today (no change) | roam | 8 | 20.3 (39.2) | 5.04 | 25.0 (40.2) | 2.38 | 232 | 51% (50 to 54) | 9.72 (9.50 to 9.92) | 14.7 (6 of 8) | 0.77 (1.58; 0) | 1.02 (0.55) | 0.23 (0.07) |
| off | roam | 8 | 8.2 (14.8) | 1.32 | 11.7 (17.2) | 0.00 | 211 | 45% (43 to 48) | 9.70 (9.53 to 9.84) | 15.1 (6 of 8) | 1.93 (3.67; 0) | 0.90 (0.57) | 0.20 (0.05) |
| off | mixed | 8 | 8.7 (15.2) | 1.27 | 8.7 (15.2) | 0.00 | 159 | 35% (33 to 36) | 7.13 (6.92 to 7.23) | 10.4 (8 of 8) | - | 0.77 (0.57) | 0.22 (0.03) |
| on | roam | 8 | 8.1 (14.8) | 1.34 | 19.6 (46.8) | 0.00 | 221 | 48% (44 to 50) | 9.16 (8.94 to 9.44) | 14.4 (8 of 8) | 0.37 (2.78; 0) | 0.93 (0.57) | 0.20 (0.05) |
| on | mixed | 8 | 8.7 (15.2) | 1.27 | 8.7 (15.2) | 0.00 | 159 | 35% (33 to 36) | 7.13 (6.92 to 7.23) | 10.4 (8 of 8) | - | 0.77 (0.57) | 0.22 (0.03) |

- **The mixed pad's rows are the same with the switch on and off,** to the number: that pad never gets 8 bh from the pack.
- **"All circling" with the switch on includes the pack flying back to you flat out.** That's travel, not circling. Within 8 bh the switch changes nothing: 8.1 against 8.2 bh a second, 1.34 reversals a second against 1.32, and no coin turns.

## The follow-up at 19 bh, with the eased entrance (2026-12-15)

**Setup**
- **The tree:** main at `2a38aa0b0`, plus `far-flat-out.patch`, `entry-ease.patch` and their four grants, as parked. Orb's state, with Game Design's two changes, `farFlatOut` on, `farBh` 19 and `entryEaseTicks` 8. "Off" is the same tree with Game Design's two changes and both switches off.
- **The probe:** `pile_speed3.gd.txt`. It adds two readings. **Back to two within the lunge's reach** is like the 8 bh one, but within the lunge's reach (15.6 bh here). **Fleeing with nobody in reach** is the share of the roaming pad's flight ticks with no pack body within the lunge's reach. The table comes from `sp3sum.py.txt`.
- **"Today" and "off"** are from the first rerun, on the same tree with their own data. Neither switch was on, so the eased entrance's fault below doesn't touch them.

| Far flat out | Pad | Runs | Circling within 8 bh: mean, bh/s (90th) | Reversals /s within 8 bh | All circling: mean (90th) | Coin turns /s | Pack hits a run | Body lost mean (range) | Run, min mean (range) | Twelve fodder median s (in 8-16) | Back to two within 8 bh after a 3 s flight: median s (90th; never) | Back to two within lunge reach: median s (90th; never) | Fleeing with nobody in reach | Arrival in picture before wind-up, median s (10th) | Fell to next thing, median s (10th) |
| :-- | :-- | --: | :-- | --: | :-- | --: | --: | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- |
| today (no change) | roam | 8 | 20.3 (39.2) | 5.04 | 25.0 (40.2) | 2.38 | 232 | 51% (50 to 54) | 9.72 (9.50 to 9.92) | 14.7 (6 of 8) | 0.77 (1.58; 0) | 0.62 (1.32; 0) | 62% | 1.02 (0.55) | 0.23 (0.07) |
| off | roam | 8 | 8.2 (14.8) | 1.32 | 11.7 (17.2) | 0.00 | 211 | 45% (43 to 48) | 9.70 (9.53 to 9.84) | 15.1 (6 of 8) | 1.93 (3.67; 0) | 1.63 (3.13; 0) | 77% | 0.90 (0.57) | 0.20 (0.05) |
| on at 19 bh, entrance eased 8 | roam | 8 | 8.0 (14.8) | 1.42 | 19.1 (46.8) | 0.00 | 212 | 46% (42 to 50) | 9.10 (8.92 to 9.33) | 15.6 (6 of 8) | 0.47 (2.32; 0) | 0.32 (2.32; 0) | 75% | 0.93 (0.62) | 0.20 (0.05) |
| on at 19 bh, entrance eased 8 | X only | 8 | 8.1 (14.8) | 1.40 | 8.1 (14.8) | 0.00 | 214 | 46% (43 to 48) | 7.77 (7.65 to 7.86) | 12.4 (8 of 8) | - | - | - | 0.88 (0.62) | 0.17 (0.03) |
| on at 19 bh, entrance eased 8 | mixed | 8 | 8.9 (15.2) | 1.27 | 8.9 (15.2) | 0.00 | 160 | 35% (33 to 38) | 7.16 (6.97 to 7.32) | 10.5 (8 of 8) | - | - | - | 0.80 (0.62) | 0.22 (0.03) |

- **After you fly off,** two bodies are back within the lunge's reach in a median 0.32 s. Today it's 0.62 s, and with Game Design's changes alone 1.63 s. The slow end, the 90th percentile, is 2.32 s, against 1.32 today and 3.13 with their changes alone.
- **While you fly off, nobody is in reach** for 75% of the flight, against 62% today, so a turn that needs "nobody in reach" can fire.
- **Close in, the switches change nothing:** circling within 8 bh is 8.0 to 8.9 bh a second, with 1.3 to 1.4 reversals a second and no coin turns, as with Game Design's changes alone.
- **The X-only and mixed pads match Game Design's changes alone** (46% and 7.76 min; 35% and 7.13 min). The mixed pad never gets 19 bh from the pack, and the eased entrance costs 4 ticks an arrival.

### The first rerun found a fault in the eased entrance

**What it did:** in the first rerun, Medium runs on the mixed pad took 10.9 minutes, not 7.2, and every roaming run hit the probe's 12-minute cap. On one seed, `entryEaseTicks` alone made the run 10.9 minutes. `farFlatOut` alone played exactly as Game Design's changes alone.

**What the trace showed** (`pile_ease.gd.txt`, seed 1001): three bodies of one wave stood 4 bh from the player, still arriving, for 13,300 ticks (3.7 minutes). They all came free on tick 30,720, at 512 s. The wave couldn't end while they hung there.

**The cause:**
- **The eased entrance works out its end from the clock each tick.** On its last tick, that end was exactly one tick away.
- **A run's clock adds one rounded tick at a time.** From 256 s to 512 s (and in shorter spans before), "exactly one tick" came out a hair more than the step's tick on every tick.
- **So the rush moved almost all the way but never finished.** With the player drifting a little each tick, it was never quite there.

**The fix:**
- On its last tick the entrance's end is half a tick in the past, so the rush's own end step puts the body on its place, whatever the clock's rounding.
- **New rows in T26.** One puts the last tick on all 41,700 clocks of an 11.6-minute run: the old code missed 16,392 of them, the fixed code none. The other plays 30 whole entrances on clocks built a tick at a time: the old code arrived up to 2 ticks late, the fixed code always on time.

### A race in an older row, T16 runs

The first rerun's `horde_check` in Orb's state failed one tick of T16 runs ("not its own 1"):
- **What happened:** a seat's hold-to-go flight took its step toward its target, then later in the same tick the partner felled that target. The hold ends "fell" on the next tick, as T16 partner says.
- **Is it a game fault?** No. The row counted the target as it stood at the end of the tick, after the step had gone.
- **The fix:** such a tick is now counted as "fell later in the same tick", not "not its own". The change is in `far-flat-out.patch`, so that park passes in Orb's state on its own.

### A control that gave up too soon, T22 seeded

The EP's gate (main's data, with Game Design's two changes) failed one row: "T22 seeded, the negative control: 0 falls kept their place while their seat had a flight slot free" in its 8 seeds.
- **What the control plants:** a fall whose carry is refused (both of its seat's flight slots busy) on the very tick a flier lands, with the retry turned off. It takes seeds until it finds one, then the rule plays the same seeds.
- **What changed:** with Game Design's slower refill (`respawn.ticks` 30) bodies fall together less. Over 17 seeds the case came up 4 times in 763 refused carries (seeds 50, 52 and 57), against about 1 in 90 before. The first 8 seeds had none.
- **The rule still matters there:** on seeds 50, 52 and 57 it missed none and carried more (66 against 59 on seed 50).
- **The fix:** the control goes on to 40 seeds (48, 45, 41 to 47, then 49 to 80) and stops at its first hit. On Game Design's data it stopped at seed 50, the 10th. The change is in `far-flat-out.patch`.

### Gates (fixed code)

| Check | Data | Result |
| :-- | :-- | :-- |
| `horde_check` | Main's (both switches off) | 292 checks, 0 failed (633 s) |
| `horde_check -- --trial` | Orb's state, Game Design's two, both switches on | 293 checks, 0 failed (764 s) |
| T25, T26 alone, `--trial` | Orb's state, both on | 5 rows, 0 failed |
| Today's 7 mixed-pad runs (seeds 1001 to 1007), the new code with both switches off, against main's code | Orb's state, today's `horde.json` | Identical: every run's length, falls and health lost, to the tick |
