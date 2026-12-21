# T44's two-seat run: a fixed sample, not a fixed seed (t44-sample)

Encounter, 20 December. CI was red on 06dcf0d0b in "Orb's full state 1c" (horde_check part c): "T44 a two-seat run (seed 5, 40 s, charge and juggle on): start 9, release 9, spoiled 0; open at the end 0".

## Why it failed

The row checks that every charge hold is released or spoiled, and it wanted more than 10 holds to check. Seed 5 gave only 9 in Orb's state as it is on main: the six Pile-On switches are off there, and the row forces on the charge and the juggle. The tally itself balanced (9 started, 9 released). Only the sample was short.

The count a seed gives moves with any change to how the pack plays. The trial fixes (eb386f02a: a broken body stays the target until it's down) moved this one. My gates for them ran the whole check on main's data and with the six on, but not the whole check in Orb's state with the six off, as CI's job does. That's how it got through. Reproduced on fb9713990 with CI's own command: 1 failed.

## The fix

`sim/director/tools/horde_check.gd`, T44 only. The run takes seeds from 5 (5, 6, 7, 8) until more than 10 holds have started, and checks the rule over all of them: started = released + spoiled + still open at the ends. The row names the seeds it used. Nothing in the game changes.

## The patch

`t44-sample.patch`, on fb9713990 (today's main).

## Gates

On fb9713990 (today's main) with the patch:
- **CI's own job, in Orb's state as CI builds it** (`node tools/orb-state.mjs`, then `--check`: 45 keys of 42 rows, 0 not on, the six Pile-On switches off), then `horde_check --trial "--only=$(node tools/horde-split.mjs c)"`: 185 checks, 0 failed, 1,177 s. T44 took seeds 5 and 6: 21 holds started, 21 released, 0 spoiled, 0 open.
- **Before the patch, on the same commit in the same state** (`--trial --only=t44`): T44 failed as on CI (seed 5: 9 started, 9 released).
- **Main's data**, T44: 0 failed (seed 5 alone: 13 started, 13 released).
- **The six on** (Orb's state with the six flipped on in the data), T44: 0 failed (seed 5 alone: 13 started, 12 released, 1 spoiled).
- The data job: 47 steps, 0 failed. `git apply --check` clean on main; 0 CR bytes; content screen clean.
