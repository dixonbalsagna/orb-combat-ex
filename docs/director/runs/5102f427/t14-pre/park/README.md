# Ready for main: T14 reads a press's choice where the bodies stood

Encounter, 2026-12-15. **Check only:** one file, `sim/director/tools/horde_check.gd`, all mine, no grants. The game doesn't change. It applies on `5102f4273`. Land it with Game Design's `refill-12`, because with that patch main's data turns this row red.

## What failed

`horde_check` on main + `refill-12.patch`, main's data: 292 checks, 1 failed.

> T14: 0 target changes from any other cause than pointing, a fall, the leash, escape, or a press that takes a target

Seat 1 at tick 1660 (seed 7, two players, wave 5) had its target, pressed with the stick held left, and the game moved the target to another body with the cue "press".

## Why it's the check

That is the game's own rule (`DirHorde._choose`). When the target is past the lunge's reach, an enemy on you (within 150 units) takes the press.

The row judged it with the distances after the tick's moves. A replay of that tick:

| | Before the tick | After it |
| :--- | ---: | ---: |
| To the target (reach 1,333) | 1,381: past reach | 1,258: inside |
| To the new body (on you: 150) | 128: on you | 154: not |

The target flew 118 units nearer inside the tick, and the new body 20 away. The game chose on the "before" distances.

The same kind of race as T16's "its target fell later in the same tick" (far-flat-out).

## The fix

- The row keeps a copy of where every body stood before the step.
- A press that moved the target is fine if the rule held either before the step or after it, as it was before.
- `_preDist` is `DirBands.dist` on those stored places, depth included when a fighter has a home depth.
- Nothing else in T14 changes. The switch-off control is untouched.

## Runs

On `0bc50e869` + `refill-12.patch` + this patch, one Godot at a time. Record: [runs.md](../../runs/0bc50e86/refill-12/runs.md).

| Run | Verdict |
| :--- | :--- |
| `horde_check`, main's data | 292 checks, 0 failed (835 s). T14 now counts that tick as "the enemy on you with the target past reach 1" |
| `horde_check -- --trial`, Orb's state (28 keys) | 293 checks, 0 failed (978 s) |
| T14 alone, with a planted fault: a press never keeps a target that is in reach | 2 rows fail, as they should (the first at tick 260) |
