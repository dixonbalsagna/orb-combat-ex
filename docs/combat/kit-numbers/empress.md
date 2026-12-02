# The Empress's kit number

Combat, 2026-12-01, on the Protagonist's pattern (`docs/combat/protagonist-kit-number.md`, ef0dd1dd). **Paper only, for Game Design.** She isn't in the build, so this page sets the row she enters with, names the one number to move after QA's first read, and names the rows that decide it.

## The row she enters with (`data/fighters/EMPRESS/fighter.json`, Narrative's file when she's made)

| `dmgMul` | `spd` | `maxhp` | `care` |
| :---: | :---: | :---: | :---: |
| **1.02** | 0.95 | 1600 | **0.0** |

- **Damage is the pair's level after window 4** (both at 1.02). She starts level with both, so the first read shows what her kit does, not a stat gap.
- **Speed 0.95:** "she barely moves" (`fighter-onboarding.md` section 4), the Rival's speed. Speed also scales her shots' flight (`sim/core/shots.gd:225`), so a slow fighter's blasts are a touch slower too.
- **Care stays 0, though she's a tyrant.** A care below 0 wakes the launch planner's people term (`-care × livedNear`, `sim/director/launch.gd:292` and `:337`). It's dormant only because both fighters sit at 0, and RL-213 to RL-217 say the computer never reads people. Her cruelty is words and looks, not care.

## The one number: `dmgMul`

**If her first read is outside 45 to 55%, move her `dmgMul`, nothing else first.**

- **About 1.2 points per 0.01** against a fighter of equal damage. That's the race to the brink that matched the Protagonist's 41.0% from the damage gap alone.
- **The band is 0.95 to 1.05** (`fighter-pipeline.md`). Two steps cover a 5-point miss.
- **Not speed first.** Its worth in computer play isn't known yet. **Window 4's re-read measures it:** the Protagonist and the Rival will have equal damage and the Rival keeps 0.95 speed. If the Protagonist then reads about 50%, speed is worth about nothing, and her 1.02 stands. If he reads 50 + *s*, she should start at about 1.02 + *s* / 120. For example, *s* = 3 gives 1.045, rounded to 1.04.
- **Not care,** for the reason above.

## What her first read will show, and how to read it

From QA's split of the window 3 losses (`docs/qa/readings/wave1-window3.md`, "The Protagonist, switches off"):

- **The "kind" rows will name her finisher, not how she won.** An opening records the winner's finisher kind (`sim/director/exchange.gd:1009`). Her finisher is a beam kind (`styles.json` `futureKinds.empress`), so every opening she makes will read "beam", as every one the Protagonist makes does. **Read the cause column and the last decisive exchange instead.**
- **A beam-led fighter fades with level.** The Protagonist's beam share of his wins falls from 59 to 30 to 24% (Easy, Medium, Hard), and his wins fall with it (40.6, 47.9, 34.4). She leads with a beam too. **Expect her lowest cell on Hard,** and read the cells before pulling the pooled number.

**QA's rows, in `fighter-pipeline.md`'s order:**
1. Her mirror, 100 matches: every system row in its band.
2. Against REFERENCE, both slots, 100 each: 45 to 55%.
3. Against the Protagonist and the Rival, both slots, 60 each (200 where outside the band): the row "EMPRESS (either slot; band 45–55)".
4. `qa/wave-read.js`: "EMPRESS lost: how the last decisive exchange went; kind of finisher", "EMPRESS's first opening on him: kind / cause" (the cause, not the kind), and "seconds a match opening the gap, by cause". Slow fighters run less and turn their back less, so this row should be her lowest.

## Before her finisher is authored (not the number, but in the way)

- **The shape `shapes.empress` ("Clean Cut") opens with "cutting beams pin the loser".** No finisher may be staged over a bound fighter, and a cut must never read as a cut through a person (RL-231). Re-cut the shape to her blows and a beam to a free fighter, as the Rival's finisher was (`docs/combat/pending/rival-finisher-words/`).
