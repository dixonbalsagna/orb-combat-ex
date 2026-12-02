# The Cyborg's kit number

Combat, 2026-12-01, on the Protagonist's pattern (`docs/combat/protagonist-kit-number.md`, ef0dd1dd). **Paper only, for Game Design.** Bolus isn't in the build, so this page sets the row he enters with, names the one number to move after QA's first read, and names the rows that decide it.

## The row he enters with (`data/fighters/CYBORG/fighter.json`, Narrative's file when he's made)

| `dmgMul` | `spd` | `maxhp` | `care` |
| :---: | :---: | :---: | :---: |
| **1.02** | 1.05 | 1600 | **0.0** |

- **Damage is the pair's level after window 4** (both at 1.02), so the first read shows his kit, not a stat gap.
- **Speed 1.05,** the top of the band: "the fastest: short, exact, machine-like" (`fighter-onboarding.md` section 4).
  - **His speed is worth more than a body's speed.** It also scales his shots' flight (`sim/core/shots.gd:225`) and his travel (`sim/core/power.gd:250`), so his blasts arrive sooner and are harder to dodge.
  - `fighter-pipeline.md`'s rule is "a fighter who is quicker hits a little softer". That rule is why damage, below, is the number that pays for it.
- **Care stays 0.** A care below 0 wakes the launch planner's people term (`sim/director/launch.gd:292` and `:337`), dormant only at 0 (RL-213 to RL-217). His appetite is his Hunger meter, fed by wreckage and metal by mass, never people (`docs/design/bystanders.md`, `background-stats.md`).

## The one number: `dmgMul`

**If his first read is outside 45 to 55%, move his `dmgMul` first.**

- **About 1.2 points per 0.01** against a fighter of equal damage (the race to the brink that matched the Protagonist's 41.0%). The band is 0.95 to 1.05.
- **His likely miss is high, not low.** Every tilt he has points the same way: the fastest body, the fastest shots, and a melee-led kit. If he reads over 55, the first step is down: 1.02 → 1.00 is about −2.4 points.
- **Window 4's re-read sets his starting damage before any match of his.** It measures what 5% of speed is worth in computer play: the Protagonist at 1.0 speed against the Rival at 0.95, with equal damage. If the Protagonist reads 50 + *s*, start the Cyborg at about 1.02 − *s* / 120. For example, *s* = 3 gives 0.995, rounded to 1.00. If speed reads as worth nothing, 1.02 stands. His shots' extra speed makes *s* a floor for him, not the whole of it.
- **Not speed first:** it's his identity. **Not care:** the people term.

## What his first read will show, and how to read it

From QA's split of the window 3 losses (`docs/qa/readings/wave1-window3.md`, "The Protagonist, switches off"):

- **The "kind" rows will name his finisher, not how he won.** An opening records the winner's finisher kind (`sim/director/exchange.gd:1009`). His finisher is a melee kind (`styles.json` `futureKinds.cyborg`), so every opening he makes reads "melee". Read the cause column and the last decisive exchange instead. If his finisher carries a launch beat, as the Rival's does, "last decisive exchange" will also read his own finisher; check the beat list first.
- **A guess, not a measured cause: a hand-led fighter's wins may hold up with level.** The Rival's kit leads by hand (`futureKinds.rival` melee). He won 59% pooled, and his best cell was Hard (65.6%). Meanwhile the beam share of the Protagonist's finishing wins fell from 59 to 24% across the levels. QA's rows can't show how the Rival won, for the label reason above. **Watch the Cyborg's Hard cell first,** the reverse of the Empress.

**QA's rows, in `fighter-pipeline.md`'s order:**
1. His mirror, 100 matches: every system row in its band. His mirror is the fastest match in the game, so read match length (L4's rows) there.
2. Against REFERENCE, both slots, 100 each: 45 to 55%.
3. Against the Protagonist, the Rival and the Empress, both slots, 60 each (200 where outside the band): the row "CYBORG (either slot; band 45–55)".
4. `qa/wave-read.js`: "CYBORG lost: how the last decisive exchange went; kind of finisher", "CYBORG's first opening on him: kind / cause" (the cause), and "seconds a match opening the gap, by cause". A fast fighter opens the gap more, so the flee rules' turned-back openings may show here first.

## Before his finisher is authored (not the number, but in the way)

- **The shape `shapes.cyborg` ("Last Orders") lands on "the devour finisher (graphic, Mature rating)".** Nothing may open, eat or read as a maw, bystanders are never consumed (RL-257, `bystanders.md`'s recast), and the rating plan is Teen or PEGI 12 (c09). Re-cut the shape to a blitz and a blow to a free fighter before anyone authors it. The portals spew wreckage, not people.
