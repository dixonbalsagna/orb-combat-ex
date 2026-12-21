# horde_check: the host's waves off for the older sections (hostwaves-pre-np)

Encounter, 21 December. Last night's chain landed Tools' waves row: `play.hostWaves` is on in Orb's state, so the host sets the run's waves, 6 by default (Game Design's rulings of 20 December, §4). horde_check's sections written before Pile-On's new switches (`PRE_NP`) turn those switches off for their run, but this seventh one wasn't in the list. So in Orb's state their runs had 6 waves, and five rows failed on clean main (a37b0e39f):
- part a: "eight waves, then the run ends cleared (waves 6, over 1 at tick 6931)", "every body of the waves sent and felled alone (269 of the data's 357)", "two seats: 541 bodies (408)", "nothing falls: the backstop ends the run at 12:00";
- part c: T30's batch over the 8 view seeds (40 swings, 15 took an unshown landmark).

CI's Orb-state horde job runs these parts.

## The fix

`_npOff` keeps `play.hostWaves`' own value with the six switches, and for a `PRE_NP` section sets it off in the data, where each match's setup reads it. Those sections run the waves list's eight waves and `cap.seconds`, as they were written for. Pile-On's own sections (T14, T16, T37 to T49) run with the data's value, on in Orb's state. Main's data has it off, so nothing changes there.

## The patch

`hostwaves-pre-np.patch`: `sim/director/tools/horde_check.gd` (6 lines in, 1 out). Applies on 7b04bd709, today's main. Nothing in the game changes.

## Gates

GATES_LINES
