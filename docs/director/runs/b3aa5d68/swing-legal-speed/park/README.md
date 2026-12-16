# The swing's Legal check builds each world once

Encounter, 2026-12-15, on the EP's ask. CI on 5d9e362a6 stopped `swing_legal_check` at its 300 s limit in Orb's state (orb-state-c, the director checks step). Its times over the last four pushes were 201, 202, 256, then over 308 s.

## Why it grew

**Not the game.** The check names its matches one on one (`horde: false`), so the Pile-On trap isn't it. Run alone in Orb's state, one Godot run at a time, it takes 137 s on 77bd10806 and 141 s on 5d9e362a6. Each world plays to the same tick with the same number of asks on both (113, 107, 87 and 47), so neither the lunge cue nor the rear-third code costs it anything.

**The step around it changed.** 43fac56bf put `own_ending_check` (Orb's state, a limit of its own of 600 s) into the same step, which runs three checks at a time. It went out in the same push as c8580cc31, the first slow time. The check itself was already the slowest in that step: it built each of its four worlds three times (planet 7 four times), at 5 to 7 s a build, and played a full 18,000-tick computer match on each.

## The fix

One match on each world, built once:
- the excluded places are read on it at tick 60;
- the blind reads at tick 1800;
- every ask of the whole match is read as before.

Everything the blind reads change is put back, and the ask counts show the match plays on as if nothing had looked. A match over before tick 1800 gets the blind reads on one of its own, as before.

| | Before | After |
| :--- | ---: | ---: |
| Orb's state, alone | 141 s | **99 s** |
| Main's data, alone | 101 s | **81 s** |
| The rows | | the same, word for word, in both states |
| Asks read (Orb's state; main's data) | 113, 107, 87, 47; 76, 90, 71, 55 | the same |

On CI's runner that should come to about 150 s on its own, going by 137 s here against 201 s there. With the own-ending check beside it in the step, I can't measure that here.

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `swing-legal-speed.patch` | Encounter | `sim/director/tools/swing_legal_check.gd` |

It applies on main (b3aa5d68c). Check only: nothing in the game changes.

If CI still needs room, two levers, both Encounter's:
- give the check a limit of its own in `docs/director/tools/director-checks.json`;
- or cut each match to 12,000 ticks, which reads about two thirds of the asks.

Neither is done here.
