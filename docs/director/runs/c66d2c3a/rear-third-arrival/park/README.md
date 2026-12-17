# More weak enemies in waves 2 to 8, and no unwarned blow lands from behind

Encounter, 2026-12-15. Game Design's two calls on QA's rear-third read ([rulings of 13 December, end of section 5](../../../design/rulings-2026-12-13.md), committed as b3aa5d68c), on the EP's brief. QA's read: [docs/qa/runs/5d9e362a/rear-third](../../../qa/runs/5d9e362a/rear-third/README.md).

## What changes

**1. Wave fodder, for everyone** (plain data, not behind the switch). Three more weak enemies in each of waves 2 to 7, and five more in wave 8: `waves[].fodder` from 36, 30, 28, 26, 26, 24, 24, 26 to **36, 33, 31, 29, 29, 27, 27, 31**, 334 bodies alone to 357. It brings wave 8 back over its 60 s line, which the rear-third rule had pushed under.

**2. Judged on arrival** (behind `play.rear.enabled`, with the rest of the rule). On the tick a pack blow lands, suppose the swing wasn't warned, and the body is in its mark's rear third then: within 60° of directly behind the way the player faces on that tick, and within 4 body heights. Then the blow is thrown and misses. It touches nothing (no hit, no guard, no block), and the body hangs open as after any miss. The check at the wind-up stays as it was, and still decides the warning, the 30 ticks and the gap. So the sound means a blow is coming from behind, and silence means none will land there, even after the player turns.

## How it's built

- **The data,** in `data/fight/horde.json`: the eight fodder numbers, and the waves' note (357 bodies alone).
- **The code,** in `DirHorde._strike`, after the out-of-reach and dodge misses and before the guard: an unwarned blow whose body is in the rear third (`inRear`, as the wind-up uses) says `horde_pack` "miss" and stops there. Its cue carries the reason `rear`, so QA and the sound can tell it from other misses.
- **Whether the swing was warned** needs no new state. A warned swing sets its mark's gap from its own blow tick (`ready` = the blow, plus the gap, less the 30 ticks), and no other swing can move it before that blow lands. So at the landing, "warned" is "the mark's gap was set from this blow". With the switch off nothing is read, and main's hashes don't move except for the fodder data.
- **The probe's three flags** (QA's seeds 1012 and 1014 with two) were the probe's own bookkeeping. On the tick a body winds up, it can be felled and carried into a flight slot. Its blow is then spoiled (blow tick 0), and the old probe read that 0 as "short" and "close". The fixed probe follows the body and leaves a spoiled blow out, as `horde_check`'s T28 already does.

## Rows changed in `horde_check` besides T29

The judging and the extra bodies change how Pile-On runs go, and four older rows leaned on the old course:

- **T13 and T16 "hit":** each stages a pack blow from 1 bh straight behind the player, unwarned, to test the kept target. With the rear third on (Orb's state), judged on arrival, that blow rightly misses. The two rows now turn the rear third off for their staged blow, since T29 is that rule's row. On main nothing changes.
- **T28, two players:** "each player warned at least once" was one three-minute run of seed 7. With the 357 bodies, player 2 there is warned 0 times in three minutes and 0 in six, against 2 and 7 before. Over seeds 7 to 11 (six minutes each, main's data, the rule forced on), the warnings are 51 with the change and 53 without, so seed 7 is the run's course, not the rule. With the judging alone, seeds 7 and 8 are tick for tick as before; with the bodies alone, player 2 is warned 5 times. The row now adds up seeds 7 and 8, six minutes each, per player: with the change, player 1 is warned 4 + 4 times and player 2 0 + 6.
- **T30, the rest swing against off:** it judged the ground covered over three seeds (20-degree cells of the globe under the player at least 1.25 times off, biomes no fewer). Over eight seeds that doesn't hold even on today's main without this park: 15 cells to 13, 25 biomes to 27; with it, 13 to 12 and 24 to 27. A run covers 1 to 4 cells and 3 or 4 biomes whatever the swing does, so the three seeds passed by luck. The ground is now printed, not judged. The rest of T30 (one swing per rest, the sizes, the batch's spread, nothing with the switch off, runs no longer) is still judged.

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `rear-third-arrival.patch` | Encounter | `sim/director/horde.gd` (judged on arrival) and `horde_check`'s T29 |
| `grant-horde-data.patch` | `data/fight/horde.json`'s owner | The fodder numbers and the waves' note |
| `grant-tools-trial-row.patch` | Tools | The trial row `rear_third` (play.rear on in Orb's state), now after `rest_swing` |
| `grant-netcode.patch` | Netcode | `net/tools/trial.gd`: `rear_third` among the Pile-On-only switches, its tool force `rearThird`, and its word in the trial line |

The last two replace the held copies in [runs/c8580cc3/rear-third/park](../../runs/c8580cc3/rear-third/park/), which no longer apply now that the rest swing's row sits where they went. Only the order changed. `probes/` has the read's probe (`pile_rear3.gd`, a copy of QA's `pileon_read.gd` that follows a felled body into its flight slot) and its summary script.

## Results

**The read** (Orb's state with the rule on, the speed read's pads, b3aa5d68c, `probes/`):

| | Alone | Two players |
| :--- | :--- | :--- |
| Run length | 7.38 min | 6.56 min |
| Wave 8, mean | 63.5 s (over its 60 s line again) | |
| Body lost | 33% | 14% |
| Blows from behind judged a miss on arrival | 3.8 a minute | 1.4 to 1.5 a minute |
| Unwarned blows that touched from the rear third | 0 | 0 |

**The checks**, on 6c35f401c with all four patches, one Godot job at a time (the patches apply on c66d2c3ab too, untouched by it):

| Check | Main's data (rule off) | Orb's state (rule and rest swing on) |
| :--- | :--- | :--- |
| `horde_check` (Orb's `--trial`) | 354 rows, 0 failed | 355 rows, 0 failed |
| T29 alone | 12 rows, 0 failed | 13 rows, 0 failed |
| T29's faults planted (no judging; a warned blow judged; anywhere past the back; a guard first) | each caught (4, 1, 1 and 1 rows fail) | |
| cross-process replays | Hard 73ea32118c5d533a, Easy 95bcdab8c4e55050, Medium ea377f00d52091ca, as main | |
| rollback (Pile-On) | passed | |
| parity, fights, rollback (trial), desync (on 3acad3ca8) | passed | |
| `horde_draw`, `coop` | | 0 failed |
| determinism | | passed |
| `horde_sound` | | 7 failed, the same lines without this park |
| rollback (trial setup) | | fails: in Orb's state its matches play Pile-On (the horde-default trap), the same without this park |
| `pile_calm` | | gate 1001 at 97.1% in the middle box, against its 98% line (see below) |

**Camera's calm check, gate 1001:** without this park it is in the middle box 98.1% of the time; with the bodies alone, 98.1%; with the judging alone, 97.1%. Never off the picture. The other 65 checks pass, and gates 1000 and 1002 stay at 99.9% and 100%. The judging changes the run's course (a blow from behind now misses, and its body hangs open where it swung), and in this one run the picture spends 1% more of the time outside the middle box. Whether that's a real loss of calm or one run at the edge of its line is Camera's call.

**`horde_check` in full with the rows above:** main's data 354 rows, 0 failed (871 s, 43 s more than before for T28's second seed); Orb's state `--trial` 355 rows, 0 failed (1215 s, 51 s more). Without the row changes, Orb's state failed T13, T16 "hit" (two rows) and T30, and main's data failed T28's two-player row; on today's main without this park all of them pass.
