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

They go on top of World's `trench-by-force.patch` and `grant-tools-cases.patch`, as committed in 93d2fdf04. All ten ground patches (World's two, these two, `slam-crater`'s three and `beam-line`'s three) apply one after another on that commit.

| Patch | sha1 | Owner | What |
| :--- | :--- | :--- | :--- |
| `world.patch` | d3d3e38641c7 | World | `contact.gd`, `trench.gd`, `trench.json` `split`, its schema, the check, and its line in `tools/world-checks.json` |
| `encounter.patch` | d555f1623560 | Encounter | One line in `launch.gd`: a body hit again in mid-skid leaves its bowl before the new launch overwrites the old one |

No new state, so nothing changes in the match's hash with it off.

**Not covered:** in Pile-On, a juggle that picks a body up in mid-skid. That path is Simulation's (`SimJuggle.send`), and the bowl is lost there. A body that flies into a tower before it's clear of its bowl may lose it too.

**To settle before crater repeats are switched on** (`craters.json` `globe.repeats` and `brunt.json` `repeatCraters`, both 0 today): a smaller recent crater at the same spot would make the game grow that one instead of digging this bowl. That can move or widen the bowl toward the body. World found it.

**The 45° rule** (a skid stops dead on anything steeper): the bowl's own side is about 19°. `split_landing_check` measures the steepest step at sixteen angles and tiers, and sends a second body across the marks.

## Gates

**This does not prove World's trench.** The path row below compares this switch on and off with the trench on both times. World's own `trench_check` compares the trench on and off, and it fails 3 rows, with or without this on top: 4 of 12 skids differ, by up to 31 steps and 224 units. World looks at that first after the reset, and everything here is then run again.

**`split_landing_check` passes: 123 rows, 0 failed** (22 December, 00:31), at 15°, 30°, 45° and 60° and four tiers.

| | Result |
| :--- | :--- |
| The body's path, this switch on against off | All 12 skids last the same number of steps and end within 0.1 units |
| The bowl's depth | Within 2% of what the same blow digs in untouched ground, at every angle |
| The 45° rule | The steepest step is 0.88, where 1 would stop a skid |
| A second body across the marks | Crosses all sixteen, and never ends on a wall |
| Cut short by the brake, a flip or a new hit | One bowl each, behind the body |
| Ending on the very step it passes its bowl | One bowl. World found that the version before this lost it, and the new row fails on that version |
| A slam at 80° | Unchanged |

The data check (373 files, 0 errors) and `load_split` pass. The negative control fails 63 rows, as it should; it ran before the last row was added.

**What it took.** The first version failed 16 rows. World fixed two causes in `trench-by-force`: a trench piece reached ahead of the body, and a new dig counted the trench it was about to take away as depth already there. The second version failed 12, all on the path, and that cause was here: the bowl opened at 1.3 radii, inside the ground it levels, and it opened at once when the body hopped.

Owed after those: the world job, a golden run with it off, Rendering's 15 checks, and the look gate at 30°, 45° and 60°.
