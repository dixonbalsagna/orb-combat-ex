# Parked, off: a slanted landing is part bowl, part trench

Combat, 21 December 2026, on the Executive Producer's ruling. The why is in `docs/combat/blows-on-ground.md` §4. For after Orb's copy. **It goes on top of World's `docs/world/pending/trench-by-force/`,** and does nothing unless that is on too.

**Today** a thrown body that lands at 69° leaves only a scrape, and at 71° only a round bowl. **With this on** every landing under 70° leaves both. The part of its force going into the ground makes a bowl where it touched, and the part going along makes the trench:

| Landing angle | Into the bowl | Along the trench |
| ---: | ---: | ---: |
| 15° | 7% | 93% |
| 30° | 25% | 75% |
| 45° | 50% | 50% |
| 60° | 75% | 25% |
| 70° and up | A slam, as today | None |

- **The bowl has no raised rim.** It's a clean scoop, as Game Design's §1.9 asks.
- **It opens just behind the body, never under it.** Dug on the spot, the body would drop into its own hole. A bowl also levels the ground around it, out to 1.45 of its radius, so it opens once the body is past that, sliding or in the air. The dust of the landing should cover that short wait.
- **If the journey ends sooner, the bowl opens then,** moved back until its edge is where the body is. The touch is always inside it. This covers a stop, a wall, the player's brake, a recoil flip and a new hit.
- **The body goes the same way to the same place** with this switch on or off, with World's trench on both times.
- **A bounce leaves a bowl too,** by the force the ground took and didn't give back. Today it leaves nothing.
- **In the middle of a crater at least as big** it digs no bowl, only its trench. Otherwise each passing skid would make the old crater grow.
- **Buildings beside a skid** are reached only as far as its trench is wide, so steeper skids reach a little less. The landing itself hurts what it did.

## The patches

**Run on World's current stack, 22 December 2026, f4c7cc53a.** Apply in this order: World's `trench-by-force`, its `grant-tools-cases`, `trench-paths`, `trench-nose`, `stay-down`, `slide-out` with its two grants, the throw (`ground-throw.patch`, then `ground-throw-2.patch`), then these two. The throw isn't needed. It was there because it lands first and touches `launch.gd` too.

**With World's stay-down on, the trench is dug by the slide's share of the force,** not all of it. The check runs its older rows with stay-down off, and 8 with it on.

| Patch | sha1 | Owner | What |
| :--- | :--- | :--- | :--- |
| `world.patch` | 022f8636f497 | World | `contact.gd`, `trench.gd`, `trench.json` `split`, its schema, the check, and its line in `tools/world-checks.json` |
| `encounter.patch` | d555f1623560 | Encounter | One line in `launch.gd`: a body hit again in mid-skid leaves its bowl before the new launch overwrites the old one |

No new state, so nothing changes in the match's hash with it off.

**Not covered:** in Pile-On, a juggle that picks a body up in mid-skid. That path is Simulation's (`SimJuggle.send`), and the bowl is lost there. A body that flies into a tower before it's clear of its bowl may lose it too.

**To settle before crater repeats are switched on** (`craters.json` `globe.repeats` and `brunt.json` `repeatCraters`, both 0 today): a smaller recent crater at the same spot would make the game grow that one instead of digging this bowl. That can move or widen the bowl toward the body. World found it.

**The 45° rule** (a skid stops dead on anything steeper): the bowl's own side is about 19°. `split_landing_check` measures the steepest step at sixteen angles and tiers, and sends a second body across the marks.

## Gates

| What ran | Result |
| :--- | :--- |
| `split_landing_check`, main's data: 15°, 30°, 45° and 60°, four tiers | 131 rows, 0 failed. Its negative control fails 72, as it should |
| The same with World's slide-out at 900, as in Orb's copy | 0 failed |
| World's `trench_check`, `field_trench_check` and `slide_out_check`, this in and off | 0 failed. (`trench_check` failed 3 rows before World's mend) |
| The 24 throws along the ground at Orb's settings, this on against off | Every slide the same length to the body height |
| Switch off, against the same tree without these patches, 18,000 ticks: on main's data, and at Orb's settings with World's trench on | The same to the bit, both |
| Director load, data check | Pass. (The data check needs Tools' schema patch for the throw's switch) |

What the check's rows say:

| | |
| :--- | :--- |
| The body's path, this switch on against off | Every skid lasts the same number of steps and ends in the same place |
| The bowl's depth | Within 2% of what the same blow digs in untouched ground, at every angle |
| The 45° rule | The steepest step is 0.73, where 1 would stop a skid |
| A second body across the marks | Crosses all sixteen, and never ends on a wall |
| Cut short by the brake, a flip or a new hit | One bowl each, behind the body |
| Ending on the very step it passes its bowl | One bowl |
| A slam at 80° | Unchanged |

**What it took.** The first version failed 16 rows. World fixed two causes in `trench-by-force`: a trench piece reached ahead of the body, and a new dig counted the trench it was about to take away as depth already there. The second version failed 12, all on the path, and that cause was here: the bowl opened at 1.3 radii, inside the ground it levels, and it opened at once when the body hopped.

Owed when it lands: the world job, a golden run with it off, Rendering's 15 checks, and the look gate at 30°, 45° and 60°.
