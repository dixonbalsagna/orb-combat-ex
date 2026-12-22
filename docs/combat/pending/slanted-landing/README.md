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
- **It opens just behind the body, never under it.** Dug on the spot, the body would drop into its own hole. So the bowl opens once the body is 1.3 of the bowl's radii past it, or when it stops. The dust of the landing should cover that short wait.
- **The body's path should not change, but today it does.** See the first fault below.
- **A bounce leaves a bowl too,** by the force the ground took and didn't give back. Today it leaves nothing.
- **In the middle of a crater at least as big** it digs no bowl, only its trench. Otherwise each passing skid would make the old crater grow.
- **Buildings beside a skid** are reached only as far as its trench is wide, so steeper skids reach a little less. The landing itself hurts what it did.

## The patch

`world.patch` (sha1 6cee7cdb0bfd, 6 files, no carriage returns), cut from bf73a7b67 with World's `trench-by-force` applied first. All of it is World's: `contact.gd`, `trench.gd`, `trench.json` `split`, its schema, a new check, and its line in `tools/world-checks.json`. No new state, so nothing changes in the match's hash with it off.

**The 45° rule** (a skid stops dead on anything steeper): the bowl's own side is about 19°, and a newer bowl takes the trench's start out from under it, so the two shouldn't add up. `split_landing_check` measures the steepest step at sixteen angles and tiers, and sends a second body across the marks.

## Gates

**`split_landing_check`, first run: 16 rows fail. Not ready to land.**

| | Result |
| :--- | :--- |
| Bowl and trench share the force by angle | Pass, from 30° up |
| The 45° rule | Pass at all sixteen angles and tiers. The steepest step is 0.75, where 1 would stop a skid |
| A second body crosses the marks | It gets across and ends its journey as usual. The check doesn't yet tell a wall stop from an ordinary one |
| A slam at 80° | Unchanged |
| Two runs, one ground | Pass |
| **The body goes the same way with it on or off** | **Fails at all 12 skids.** Most end within 3 steps of each other, but one lasts 119 steps instead of 38 |
| **A bowl at 15°** | **None is dug, at all four tiers** |

Queued: the negative control.

### The two faults, from reading the code (no fix tried yet)

1. **The trench digs ahead of the body.** A trench piece on the planet has a rounded end that reaches past its last point by half its width. Main's trench is one column wide, so that's hardly anything. World's new trench is up to several bodies wide, so a body rides down into its own trench, and any change in the trench's size changes its slide. **This comes with `trench-by-force` itself,** and it breaks Game Design's "it opens as the body passes, never ahead". *Likely fix, World's:* end each piece half a width behind the body.
2. **The bowl comes second, so it's refused or cut short.** By then the trench is already there, and the game digs only what's missing at that spot. At 15° nothing is missing. At 30° the bowl is probably too shallow, and the check doesn't measure that: it compares force, not depth. The bowl then also wipes out the trench under it. *Likely fix:* measure the ground without the body's own trench, and add a row for depth.

Owed after those: World's own `trench_check` with this on top, the world job, a golden run with it off, Rendering's 15 checks, and the look gate at 30°, 45° and 60°.

**World's park needs a fix before either can land:** the data check refuses its new schema, because `tools/fixtures/cases.json` has no test cases for it. That's there without this patch.
