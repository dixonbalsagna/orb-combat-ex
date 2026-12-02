# The Protagonist's kit number (Game Design §6 item 5)

Combat, 2026-12-01, on the EP's brief. **Paper only, for Game Design to rule.** Source: QA's `docs/qa/readings/wave1-window3.md` and `docs/qa/runs/02fc5163/wave1/final-table.md`. With the switches off, the Protagonist wins 41.0% (Easy 40.6, Medium 47.9, Hard 34.4).

## What the launch rows show

**They name the Rival as the winner. They don't show a weakness to launches.**

- **First opening on him: launch, 170 of 170.** An opening records the *winner's* finisher kind (`exchange.gd:1009`, `DirData.finisherKind(W)`). The Rival's finisher is kind `launch` and the Protagonist's is `beam` (`data/combat/finishers.json`). So every opening on the Protagonist reads "launch" and every opening on the Rival reads "beam", whatever opened them.
- **Kind of finisher: launch, 169 of 170.** For the same reason, this is the Rival's own finisher.
- **Last decisive exchange: launch, 170 of 170.** This is probably the launch inside the Rival's finisher (`fixedLaunch` at tick 66). I haven't traced it. The Protagonist's finisher has no launch, which is why the Rival's losses show a spread (beam, knock-back, beam clash, barrage).

A number aimed at launches would treat the label, not the loss. And launches are shared code, not his data.

## Where the lean is

With the switches off, one number in the two fighters' data favours the Rival: **damage.**

| | `dmgMul` | `spd` | `maxhp` |
| :--- | :---: | :---: | :---: |
| Protagonist | **0.95** | 1.0 | 1600 |
| Rival | **1.02** | 0.95 | 1600 |

- **The Rival hits 7.4% harder for the same health.** The pair is the placeholder re-centring lever. QA set it when the hero read 57 to 59% (`docs/design/balance-targets.md` lines 833, 882 and 912). The range is 0.95 to 1.05 (`fighter-pipeline.md`), and `launch-pair-plan.md` says the pair goes when QA re-centres.
- **A race to the brink with even exchanges and only this gap gives him 39 to 43%,** for 10 to 30 winning hits to the brink. His reading is 41.0, so the gap alone covers it. Equal damage gives 50%. At 1.00 he gets 47 to 48%.
- **His finisher can't help.** Once a fighter is open, the finisher lands 87 to 98% of the time, so the finisher's numbers matter only after he has already won.

## The proposal

**`data/fighters/PROTAGONIST/fighter.json` `stats.dmgMul` 0.95 → 1.02,** equal to the Rival.

- **Expected:** QA's row "PROTAGONIST (either slot; band 45–55)", switches off, pooled from 41.0 to about 50. If the lift spreads evenly: Easy about 50, Medium about 57, Hard about 43.
- **Side effects:**
  - About 3.5% more damage a match, so matches run a little shorter. That helps the L4 length lever.
  - With the switches on, Medium (55.2) could pass row A's 60. QA should read it.
- **The half step:** 1.00, if Game Design wants the hero to keep hitting a little lighter. The model gives 47 to 48%, at the bottom of the band.

## For the park

- `data/fighters/` is Narrative's (DIRECTORS.md). The park is one grant line against Narrative's file. Nothing changes in `data/combat`.
- `dmgMul` is a hashed fighter field (`sim/core/hash.gd`). **The golden moves.** Simulation re-certifies the target on the landing commit.
- QA re-reads the same 576 matches on the parked tree before the commit.
