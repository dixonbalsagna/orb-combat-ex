# Parked, off, not run: why a skid's way differs with the trench on

World, 22 December 2026, by reading; nothing was run. It goes on `trench-by-force`, and Combat's slanted-landing patches still apply on top of it.

## What the night run showed

`trench_check` threw a body at 15°, 30°, 45° and 60° and four tiers, always the same way along the line, from one stretch of flat dry ground the check picks (it doesn't print which ground). Four of the twelve skids differed, trench on against off:

| Throw | Ticks, on | Ticks, off |
| :--- | ---: | ---: |
| Tier 2 at 60° | 44 | 32 |
| Tier 3 at 15° | 134 | 103 |
| Tier 3 at 60° | 48 | 57 |
| Tier 4 at 15° | 136 | 131 |

**Not known without a run:** the tick at which each parts from its twin, and what the body reads there. The revised check prints both.

## The cause

**The "off" side is not clean ground.** Today, with the trench off, each skid piece is one column wide, runs right up to the body and has a round end reaching 32 units past it. So the body stands in its own groove, and reads it under him and a column ahead. Its slope reading, and so its braking, comes partly from that groove. It can lengthen a skid or shorten it.

With the trench on, pieces end behind the body, so it mostly doesn't. The two runs differ for that reason. Combat found no difference because both of their runs had the trench on.

## Is a body meant to read the ground as it was before its own trench?

Yes, and it is done by where the pieces end, not by remembering the old ground. Read closely, it leaks in two places:

1. **The column behind him.** The ground under a body is read between the two columns either side of it. A piece's end reached up to the body, so the column just behind could be inside it. It matters most for a narrow trench.
2. **A tumble's furrow** was never given the touch point, so it still reaches under and ahead of him, trench on or off.

A body that turns back over its own trench reads it. By then it is ground.

## The smallest mend (`trench-paths.patch`)

1. A piece ends one column further back (`crater.gd`). The trench opens 32 units later behind the body.
2. With the trench on, a tumble's furrow gets the touch point, as a skid's piece does (`contact.gd`). With the trench off, nothing changes.
3. **The check now measures the right thing.** It compares against a run where the slide digs nothing, not against today. It asks that grooves take nothing from the columns the body is read from; the old row also counted a crater dug mid-journey (608 units, the same in both runs). It prints today's run beside them, and the first tick at which it parts.

## What this means for the milestone

**With the trench on, a skid goes as if nothing had been dug. Today's skids don't.** So switching it on changes how far a thrown body slides: in the four throws above, from 16% shorter to 38% longer in ticks. A slide Orb likes should be judged with the trench on, and Combat's braking numbers may want a pass afterwards. Keeping today's way exactly would mean keeping the groove under the body, which I don't recommend.
