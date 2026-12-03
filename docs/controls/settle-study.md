# Settle 0 for the right-stick strike: the study fails the gate

Controls, 2026-12-02, from the EP's brief and Game Design's gate (`docs/design/rule-of-cool-map.md`, "The stick's speed"). Main dcdc6785. Records: `runs/dcdc6785/`. **Nothing is parked or changed.**

## Result: plain settle 0 fails

The same flicks played at settle 1 and settle 0 through the real pad layout, at the shipped line, 8,000 a cell. The gate: settle 0 within 0.5 points of settle 1 for every thumb model. **16 of 30 cells are over; the worst is 15.3 points.** Settle 1 reads 99.96 to 100% everywhere.

Points settle 0 loses, by thumb and how far off the aim is:

| Thumb | aim ±35, bias 50 | ±40, 90 | ±45, 120 |
|---|---|---|---|
| The 11-01 ramp (2 to 6 ticks) | 0.08 | **1.61** | **3.95** |
| Straight, line crossed on tick 2 | 0 | 0 | 0.14 |
| Straight, tick 3 | 0 | 0 | **0.67** |
| Straight, tick 4 | 0 | 0 | **0.86** |
| Curved, tick 2 | 0 | 0 | **0.63** |
| Curved, tick 3 | 0 | **0.76** | **3.91** |
| Curved, tick 4 | 0 | **1.71** | **5.94** |
| Corrected late, tick 2 | 0 | 0.45 | **1.88** |
| Corrected late, tick 3 | **0.60** | **5.30** | **10.24** |
| Corrected late, tick 4 | **1.61** | **8.67** | **15.31** |

- **Why:** at settle 0 the direction is read on the very tick the push passes the line. A slow or curving thumb is still turning toward its aim; one tick later it is further out and nearer.
- **A correction.** `responsiveness.md` and my `strike-latency.md` said the 11-01 study found no cost. It could not have: at that time settle 0 still read on the next tick, the same as settle 1, and its table shows them as one column.

## Orb's own thumb (counts only)

From the raw right stick in 5 of Orb's black-box files (an Xbox 360 pad; `runs/dcdc6785/orb-crossing-counts.txt`; the files stay private):

- **232 pushes** passed the line.
- **103 (44%) were already full** on that tick; 118 (51%) were at 0.94 or more.
- **The direction on that tick differed from the next tick's once in 232** (0.4%), and never among the full ones.

So for this one thumb plain settle 0 would have changed one direction in 232, which is inside the gate's 0.5 points. That is one player on one pad, and "differs" is not "wrong": it says only that settle 0 and settle 1 would have read it differently. The synthetic gate is what was ruled, and it fails.

## Game Design's fallback: an adaptive settle (sketch, not built)

The rule must use only what the reader has on the crossing tick. Fifteen rules were scored on the same flicks (`runs/dcdc6785/settle-rules.txt`). **Settle 0 only when the push is already at full on the crossing tick** (the reader's deflection 1.0, raw 0.98 or more) is the simplest that passes: **0.00 points worse on every model.** Looser lines (0.94, 0.88) and "how far it jumped" lines under 0.75 fail (1.9 points and more).

| Rule | Gate | Share taking settle 0: instant push | Orb-like thumb | 11-01 ramp | Slow thumbs |
|---|---|---|---|---|---|
| Full on the crossing tick (r = 1.0) | passes | 10% | 100% | 4% | 0% |
| Jumped 0.75 or more in one tick | passes | 84% | 0% | 0% | 0% |

- **The shares are the synthetic thumbs', not people's.** "Orb-like" is a straight ramp of 2 to 3 ticks to full, so its crossing sample is full by construction. The instant model and the ramp peak anywhere from 0.75 to 1.0, so most of them never reach full. What a real thumb gets depends on whether its sample is already full when it passes the line: Orb's was on 44% of pushes, so under the passing rule 44% would answer a tick sooner.
- **A push that never reaches full** (a worn or short-throw pad, a deliberate 80% push) always reads at settle 1, as today. No one gets worse.
- **The change, if ruled:** one branch in `strike_read.gd` (`_try_start` on the crossing tick when the deflection is at or over a data value, else the settle as today), two data keys (`strike.fastAt` 1.0; `settleQuick` stays 1), behind `switches.quickRead`. The input-timing schema is closed, so the new key needs Tools' schema line in the same change. The same for the brace's flick if wanted. Golden-neutral (no golden run goes through the reader).
- **The mirrors (R32):** the D-pad, the arrows and the strike key are full the moment they are down, so they would read on the crossing tick, the same tick as a stick pushed to full, and one sooner than a stick that creeps. Game Design's call whether that still meets "same tick".

## Built (Game Design's ruling (a), 2026-12-02)

- **Behind `switches.fastSettle`, off on main** and on in Orb's trial build (trial switch `fast_settle`).
- **The rule:** with it and the quick read, a push whose raw length is `strike.fastAt` (**0.98**) or more on the tick it passes the line, or any strike key, is read on that tick; any other waits `strike.settleQuick` (1), as before. `sim/input/strike_read.gd` (`_full`, `_settle_now`).
- **Off, every push is read exactly as before** (the switch off, the quick read off, or no `strike.fastAt`).
- **R32b, as re-worded:** the D-pad, the arrows, the shared keyboard's strike key and a pad's strike button answer on the same tick as a stick snapped to full.
- **The pose's early lean** leads a push that arrives full by one tick instead of two when the switch is on, because the strike itself starts a tick sooner.
- **The brace is unchanged** (its own settle, `left_hand.gd`).
