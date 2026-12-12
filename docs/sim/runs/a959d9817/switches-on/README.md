# The rows that fail with flight, roof and pack landing on (Simulation, 2026-12-12)

The EP asked for every failing row to be explained before Orb's next build. The tree was `a959d9817` with the 125 gap and the three `enabled` values flipped in the data, as the trial build flips them. The trial build flips 17 other rows of `tools/trial-switches.json` as well (the kept target and the landmark swing among them), so this tree was not Orb's whole build. No Godot was run for this: it comes from the logs of the gap-125 gate ([gates.txt](../gap-125/gates.txt)) and the code. Line numbers are main's at `c67f2e4cd`.

**Result: no row I read shows a fault in the game.** Of my 14 rows, 10 are class a and 4 are class b. Of `horde_check`'s 16, which Encounter now has, I read 6 as a and 10 as b, and the T16 row seen once at 113 as b. One pair of those (T8a) I could not close completely by reading; one short run settles it.

- **a**: the row takes its "off" side from the data, so it must fail when the data is on.
- **b**: the row looks in the old slot, counts the old slots, or stages its scene where the old start put it. The game is right and the row needs restaging.
- **c**: a fault a player could meet.

`$H` is `sim/director/tools/horde_check.gd`, `$D` is `sim/director/horde.gd`.

| Check | Row | Class | The line that decides it | Owner |
|---|---|---|---|---|
| fall_flight_check | the data's switch is off | a | `fall_flight_check.gd:252` says so | Simulation |
| fall_flight_check | off: five slots (9) | a | `:253`: the match takes the data's "on" | Simulation |
| fall_flight_check | seed 31: the same hash every tick | a | `:272` and `:281`: the "without" match has flight slots too, and the check cuts them out of one side only. The two matches have no differing field | Simulation |
| roof_send_check | off in the data | a | `roof_send_check.gd:164` says so | World |
| roof_send_check | off: no candidate and no plan | a | `:168` runs before the check turns the roof on itself | World |
| roof_send_check | on: the data's hash carries roof.json | a | `:170` compares with a hash taken while it was already on | World |
| pack_land_check | off in the data | a | `pack_land_check.gd:170` says so | World |
| pack_land_check | on: the data's hash carries packland.json | a | `:173`, as the roof's | World |
| horde_build_check | the roof send off: seat 0 begins where it did | a | `horde_build_check.gd:220` puts back the data's value, which is "on", then expects the old start | Simulation |
| pile_calm_check | idle: the same picture with the slots made and nothing carried | a | `pile_calm_check.gd:231` and `:760`: the "with none" run takes the data's "on" and really carries. The carry rows after it pass | Camera |
| horde_sound_check | every flight start is heard once (0 for 0) | b | `horde_sound_check.gd:1605` wants one flight start or more. 6 takes and 0 starts means all 6 bodies were already in the lunge's reach (`$D:1186`: past it he flies, inside it he lunges). The sound itself passes when staged | Audio |
| anim_check | a launched pack body stays limp (0 ticks) | b | `anim_check.gd:7037` reads slot 2; the body is in slot 5. "horde carry" shows the same fall in a flight slot, 0.004 rad off at most over 50 ticks | Animation |
| anim_check | a sent pack body is down by its last tick (0 ticks) | b | `:7061`, the same | Animation |
| anim_check | a change to a body at the same pitch | b | **fixed** in `c67f2e4cd` (`:6665`) | Animation |

## Handed to Encounter: horde_check

The EP gave `horde_check`'s 16 rows and the T16 row to Encounter on 2026-12-12. This is what I had traced by then, for Encounter to check; Encounter's own reading replaces it.

| Check | Row | Class | The line that decides it | Owner |
|---|---|---|---|---|
| horde_check | T1: the run and five slots (9) | b | `$H:75` wants `size() == 5`; there are 5 places and 4 flight slots | Encounter |
| horde_check | reading 4: the list always 5 | b | `$H:169` wants 5. Its other half held: 3 places at most | Encounter |
| horde_check | reading 15: the second pad's fighter is in the list | b | `$H:400` ends in `size() == 5`, so it can't pass. The row doesn't print its other conditions; the next row shows the fighter in and moving under its own stick | Encounter |
| horde_check | T8a: no step of the flight is longer than the lunge's (0.0) | b, **one run to settle** | see below | Encounter |
| horde_check | T8a: the flight stops, the blow is spent as a whiff | b, **the same run** | see below | Encounter |
| horde_check | T15: switch off, never sizes to the target's block (718) | a | `$D:877`: with the roof on the block is `T_RN`, 14. 704 + 14 = 718 | Encounter |
| horde_check | T15: on, a press sizes to the target's block (718) | a | the same: `$H:2211` wants 704 + 4 | Encounter |
| horde_check | T16 state: 14 with the hold off, 14 with it on | a | the same: `$H:3988` wants 4 and 9 | Encounter |
| horde_check | T18 offer: no ROOF SMASH offered | b | `$H:3056` looks for the plan under slot 2. The carry moves the body to slot 5 and renames the tick's events (`sim/core/horde.gd:246`). Roofs are offered: 7 of 33 sends in T18's own seeded run on this tree | Encounter |
| horde_check | T18 ration | b | reads what T18 offer found, which was nothing | Encounter |
| horde_check | T18 fight | b | the same | Encounter |
| horde_check | T20 counting (0 and 0) | a | `$H:3416`: the "off" arm passes `{}`, so it takes the data's "on" | Encounter |
| horde_check | T20 off: five slots, the body flies on in its place | a | `$H:3427` passes no setup; the body is carried, as it should be | Encounter |
| horde_check | T20 seeded: 1.69 on against 1.69 off | a | `$H:3438`: both arms are the same match, so the numbers are equal | Encounter |
| horde_check | T21 staged: the allowance lets it in | b | `$H:3513` looks under slot 2, as T18 offer does. The seeded rows pass: 11 roof sends, none past a bound | Encounter |
| horde_check | T21 staged, the allowance off | b | reads what the row above found, which was nothing | Encounter |
| horde_check, seen once at 113 | T16 runs: target changes unexplained | b | see below | Encounter |

## T8a: what the run would settle

The row has a body streak away during the lunge's wind-up and wants to see the lunge start, then stop when the body passes its reach. It rides on a thin margin. At the end of the wind-up the path is about 1,217 units on the level, against a reach of 1,333. One tick later it is past it. With the switches off that is what happened: one step, stopped on tick 42.

With them on the lunge never started and the blow was a whiff. The rule allows that: a body past the reach ends the lunge at once (`$D:664`). So the path must have been 1,333 or more when the wind-up ended. The roof's start puts the scene by a town, where the ground can lift a fast body, and about 544 units of height would do it. I did not measure it. T8b, T9 and T7d, the same lunge at bodies that don't streak, pass on the same tree.

**The run:** T8a alone with each tick printed, plus reading 15's conditions one by one. One Godot, under a minute. The script is written, not yet run.
- It stays **b** if the whiff is on tick 41 with a path over 1,333.
- It becomes **c** if the path was inside the reach, or the whiff came on tick 44: a lunge that should have flown didn't.

## T16 at 113: why the row is wrong

On one tick the leash let the target go, and the held button took the same body back and flew at it. That is the rule as written (`$D:1129`: a hold never goes nowhere). The row counts a leash as explained only if the body is still further off after the tick than before it, less 1 unit (`$H:1919`). But the flight's first step, made on that same tick after the leash, had already brought the player about 10 units closer (`$D:1194`). The fighters step before the leash is read, so that step is the only move after it in the tick.

It can happen with the switches off too. It is chance, and the 125 gap only hid it. It needs "hold to go" on (`interrupts.json` `target.hold`), which is off on main and is not a row of `tools/trial-switches.json`, so nobody meets it in Orb's next build. If hold to go is ever turned on, a player would hear the soft let-go, the knock and the whoosh on one tick, for a target that didn't change.

## Not read on this tree

- T18 force did not run: it needs what T18 offer finds. So the roof send's force lever was not checked with flight on.
- From T18 on, `horde_check` turns the roof on and off itself (T19 and T20 run with it off), so its later rows are not "all three on". Netcode's `lan_check` and `rollback_check --setup=pileon` do play all three on together, and pass.
