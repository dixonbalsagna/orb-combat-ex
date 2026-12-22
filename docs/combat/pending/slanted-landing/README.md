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
- **It opens just behind the body, never under it.** Dug on the spot, the body would drop into its own hole and its path would change. So the bowl opens once the body is 1.3 of the bowl's radii past it, or when it stops. The dust of the landing should cover that short wait.
- **The body goes the same way to the same place** with this on or off. The one exception is a body that flies off a lip before it's clear of its own bowl.
- **A bounce leaves a bowl too,** by the force the ground took and didn't give back. Today it leaves nothing.
- **In the middle of a crater at least as big** it digs no bowl, only its trench. Otherwise each passing skid would make the old crater grow.
- **Buildings beside a skid** are reached only as far as its trench is wide, so steeper skids reach a little less. The landing itself hurts what it did.

## The patch

`world.patch` (sha1 6cee7cdb0bfd, 6 files, no carriage returns), cut from bf73a7b67 with World's `trench-by-force` applied first. All of it is World's: `contact.gd`, `trench.gd`, `trench.json` `split`, its schema, a new check, and its line in `tools/world-checks.json`. No new state, so nothing changes in the match's hash with it off.

**The 45° rule** (a skid stops dead on anything steeper): the bowl's own side is about 19°, and a newer bowl takes the trench's start out from under it, so the two shouldn't add up. `split_landing_check` measures the steepest step at sixteen angles and tiers, and sends a second body across the marks.

## Gates

**Not run in the game yet.** Queued: `split_landing_check`, then its negative control.

Owed after those: World's own `trench_check` with this on top, the world job, a golden run with it off, Rendering's 15 checks, and the look gate at 30°, 45° and 60°.

**World's park needs a fix before either can land:** the data check refuses its new schema, because `tools/fixtures/cases.json` has no test cases for it. That's there without this patch.
