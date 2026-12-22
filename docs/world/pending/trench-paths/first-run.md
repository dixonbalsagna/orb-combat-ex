# The first run, read by code

World, 22 December 2026, after the Executive Producer ran `trench_check` on `trench-by-force` with `trench-paths`. Nothing here has been run or changed.

## A fought match leaves no trench (the important one)

**It is the trench itself, from my change of 21 December, not the switch and not the check.** A piece is only cut once it can end behind the body by its half width and a column. Two things follow:

1. **The end of every skid is never cut.** Nothing finishes the trench when he stops. Because of the second point, a skid shorter than the scoop (twice the half width) leaves nothing at all.
2. **The wide opening scoop can never be cut.** It lasts for twice the ordinary width, and while it lasts a piece needs him to be twice the width plus a column past the touch. That is always further. So no thrown body has ever shown its scoop.

The check's numbers fit: 30 ticks of skidding across three matches, landing force 4.93 at most, no records. On soil at that force the half width is about 110 and the scoop runs for 220 units, so no piece appears before he has slid that far. How far those skids went isn't printed, so that they were all shorter is my reading, not a measurement.

**Smallest mend, no new match state:**

1. **A closing cut when the journey ends** (a stop, a wall, the brake, a flip): from the touch, or from the half width and a column short of him if that is further on, up to where he lies. He has stopped, so his way is unchanged; he comes to rest in the end of his own trench.
2. **The scoop cut once,** on the tick he first gets far enough past it, or with the closing cut if he stops sooner.

**Left over:** a skid that turns into a tumble loses its last stretch, because where the skid ended isn't kept. That needs one more number on the fighter (Simulation's).

**The check should print** each fought skid's length and its width, and ask for a trench on skids longer than a column or two.

## The body reads 1.61 of a groove

**Not explained by reading. Don't loosen the limit.** By the geometry it should be exactly nothing: every piece ends at least a column behind the ground he is read from, as long as he only moves forward. His way is the same as with nothing dug (0 ticks, 0.0 units), so it has not moved him. The row should print the tick, the column and his last two places.

## Also open

Six of the twelve thrown skids leave no trench record. They left none with the trench off either (the night run's control), so the two faults above don't account for all of it. The same printing will show it.

## Measured at 02:00 on 22 December: the reading above was wrong

- **The fought matches have no skid to trench.** In seeds 7 and 3 every "skid" is one touch: the body hits, is held for four ticks, and goes back into the air without sliding a unit, mostly where the ground falls away. The 30 skid ticks are six such touches. So the two fought rows test something those matches never do.
- **The same is why throws leave no record.** A throw that leaves none touches and goes up again. On the test's ground only 3 of 12 throws slide more than three columns (tier 2 at 60 degrees, tier 3 at 15, tier 4 at 15), and all 3 leave a trench.
- **The 1.61 row was the row's fault.** It read the columns past him to the east, which are behind him when he is thrown west. Read the way he is going, it gives 0.00.
- **The closing cut is not needed.** A skid turns into a tumble before it stops, and a piece's round end already tapers to a column behind him.

