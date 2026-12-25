# The trench a skidding body leaves

World and Environment, 21 December 2026. `sim/world/trench.gd`, `data/biomes/trench.json` (**off**), check `trench_check`. Numbers from Game Design (`docs/design/ground-that-breaks.md` section 1.9). It moves hashes when on, so it is for after Orb's copy.

## Why slides never looked right

Every skid cut the same trench whatever the blow: 64 units wide, narrower than a body (75), and narrower than the ground's mesh. A skid across an older crater cut nothing at all (QA's TR-7 and TR-8).

## What the switch does

| | Off (today) | On |
| :--- | :--- | :--- |
| Width | 64 units | by the force the body landed with: 3.1, 3.7, 4.6, 5.9 body heights at forces 5.9, 12, 23, 45 on soil |
| Depth | by speed, at its limit of 2 body heights from the second form | 0.8, 1.2, 1.6, 2.2 at the same forces; at most 4.5 |
| Along it | one width | a scoop twice as wide where the body touched; narrows to two thirds and halves its depth as it slows |
| A low hop | `stayDown`: a skid whose hop would never rise higher above the ground than the trench is deep there stays down, and the trench runs through; a higher one still leaves the ground |
| Ground | one size | rock narrower, sand wider and half as deep, ice scarcely cut, streets narrower and shallower |
| Across an old crater | nothing | cuts down from the crater's floor. A newer crater takes the grooves under it with it, fading out to its edge |
| Where it stops | a lip on the strip, left behind when the line turns (TR-10) | a heap record on the planet, half as high as the trench is deep where the body touched (on sand, ash, shingle, rubble and snow, as high as on soil) |
| Feet pushed back | a trench as deep as the fighter | a scuff: 0.02, 0.05, 0.1, 0.2 body heights by form on soil, twice on sand, snow and mud, none on rock, ice or paving (the cracks stay) |

**No side reaches 45°** (`maxSide` 0.95). A skid stops dead at ground steeper than 45° over one step, so a trench deeper than its table width allows is made wider, not shallower, and the heap starts at the stopped body, where the trench's end ramp ends. On soil that takes the two hardest landings from 4.6 and 5.9 body heights wide to 5.1 and 7.1; bare rock loses its narrower trench there. **The condition:** until `contact.gd` reads that slope over two body heights (`docs/world/pending/wall-span/`), no ground ships a steep edge or a ledge, and this stays on. After it, `maxSide` can be 0.

Force is (landing speed ÷ 900)², as Combat reads it. It needs no new number in any record: each piece of trench already stores its width and depth.

## It opens behind the body (revision of 21 December, not run)

Combat's first check found two faults, and the first `trench_check` two failing rows.

| Fault | Cause, from reading | Now |
| :--- | :--- | :--- |
| The body rode down into its own trench: all 12 skids changed way, one lasting 119 steps instead of 38 | A piece's ends are round and reach half its width past them; at one column that hardly showed | Each piece ends its own half width behind the body, never before the touch |
| A bowl over a skid's own trench was cut short or refused; a newer crater over a trench stood 17 off in its middle | A dig reads the ground for how deep the spot already is, and counted the trench it is about to take away | With the trench on, a dig is measured without the grooves |
| A fought match showed no trench wider than a column | Not known. The 12 records were probably crater furrows, which are always one column; the row couldn't tell them from skids | The row counts only records made while a body skids, over three matches, and prints what it saw. Thrown bodies are checked beside it |

The last row may still fail: then real play skids on its feet or too lightly, and the sizes are the question.

## A throw and the holes in its way (`plow`, 22 December)

The entrance leaves both fighters standing in the holes they landed in, and a thrown body rode up the side of one and flew: 16 of 96 first throws left their trench (Combat, [the-throw.md](../combat/the-throw.md) section 8). With `plow.enabled` and the trench on, a **player's throw along the ground** meets a crater by Game Design's rule (rulings-2026-12-22.md, "Holes in the way of a throw"). Every other skid is as it was.

| The hole | What the body does |
| :--- | :--- |
| **No deeper than 1.5 times its trench there** (`holeShare`) | Goes through. Its line runs between the ground around and the trench's floor under it: the hole's side is notched and the loose rim goes. It climbs no more than `rise` (0.18) over what the ground around climbs, and doesn't leave the ground |
| **Deeper** | Rides up the side as any skid does, and flies no higher than `liftBH` (3 body heights) |
| **A side over 45°** | The wall rule, as ever |

- **The ground around** is the ground with what the craters moved taken off (bowls, rims, a level floor's cut): `WorldContact.aroundY`.
- **The throw's angle** asks the same table (`WorldContact.throwGround`, called from `DirLaunch.throwDir`): a hole this throw would go through doesn't tip it, a deeper one does.
- **No lip push for a plowing throw.** `leave.rimLift` reads `S.craters` by strip x.
- **Which launch is a throw** is marked on the fighter (`WorldBrunt.MARK_THROWN` in `splashed`, so it is hashed and survives a rollback).
- **The craters are read from the planet's store**, at planet points, so a ring that turns mid-slide changes nothing.
- **A tool's switch:** `WorldContact.PLOW` (static) turns it off without touching the data.
- **Under the drawn ground:** the trench opens behind him, so while he crosses a hole's side he is below the ground as drawn. Over the 96 first throws: 22 of 24 at each of tiers 2 to 4 do it; at the median 0.6, 0.8 and 0.9 body heights for 9, 9 and 8 ticks, at the most 0.7, 0.9 and 1.0 for 16, 13 and 12. Not looked at on screen.
- **Opening the notch a tick ahead of him was tried and left out.** A full-width piece's round end reached past him and he rode down into it (two throws lost their trench); a one-column piece left a wall one step wide that threw him up to 80 body heights at tier 4.

On the 96 first throws from the baked starts with the entrance's holes: 92 as they should (82 on flat ground, 16 before), none over 5 body heights up, none without a trench. `trench_check` holds the rows: the throw from the entrance's holes, full-hit holes from inside and before, holes too deep, the angle, the strip's seam, a turned ring, and a release in the air.

## All the way to the body (`thrown`, 22 December)

On a real throw the trench stopped well short of the stop (16.3 of 24.4 body heights at tier 2, 48.4 of 60 at tier 4), with only a shallow line after it. The cause was a speed: under 600 units a second (`contact.json bands.skidToTumble`) a skid becomes a tumble, only a skid cut the trench, and a tumble had a furrow one column wide.

With `trench.json thrown` on, a thrown body's trench keeps at least Game Design's end size by the thrower's tier (ground-that-breaks.md 1.9, "All the way to the body") through the skid and the tumble, and climbs evenly to level over the last 3 body heights.

- **Behind the body, in the match.** The deeper part is cut 3 body heights behind him, in pieces `pieceBH` long, and the last 3 when he stops. Nothing under or ahead of him changes, so the throw is the same throw: `trench_check` compares every tick with and without it. That is the match's cut. The picture opens at the body's front in every frame (Rendering; ground-that-breaks.md 1.9, "The body ploughs"), and changes nothing in the match.
- **The match itself could plough at the body's leading edge with the same throw.** Measured on 22 December, not built (120 throws, Combat's staging, every tick against today's). If the slide read the ground without its own trench, even a tail of 0 is the same throw (120 of 120): the torn ground starts 0.4 body heights ahead of the body's middle and is near full 0.1 behind it (the worst tenth, 1.1). A choice for after the 26th, when the switches go on in main: it would make the picture's extra step needless, online included.
  - It needs a filter in the store's read and in core's column memo (the probe's own reading is only good with no older trench under the way), something to seat the body on the dug floor 0.5 to 1.2 body heights down, and fewer `steps` at the end. Combat's trench lines were not run on it.
  - As the slide reads the ground today, nearer changes the throw: at `tailBH` 2, 36 of the 120 differ.
  - `WorldContact.journey`, on a copy of the body, foretells the stop to 0.00 body heights from the first tick of every slide (116 of 116) and changes nothing in the state. One call is 3 ms in the middle and 15 ms at worst (1 to 3.5 in the last 3 body heights), on a busy PC. It can't foresee a catch or a new blow.
- **Grooves don't add.** The deepest wins at a spot, so where the skid already cut deeper (the start) it stays.
- **The end** is `steps` pieces over the last `tailBH`. A piece shorter than one ground column is not dug at all, so `dataErrors` refuses a `steps` or `pieceBH` that makes one.
- **Short stretches.** For the first `tailBH` of each stretch a tumble's old furrow is cut as well: down from a long hop with little way left, no full piece fits, and the furrow is the mark. Over a crater it is cut too: the plow takes a landing's slope from 128 units behind him.
- **Hops.** What the body touched is cut and what it flew over is not: the trench is finished up to where it left the ground, with the same even slope, and starts afresh where it comes down (`splashed` keeps how far along each was). A hop of `hopBH` (1 body height) or less is run straight through, or it would leave a bump in the trench.
- **A skip off water first.** A body thrown out of shallow water skips off it before it touches the ground, and the game counts the skip as its first contact, so no landing force was taken where it came down and nothing was dug. A thrown body's slide now starts at its first touch of the ground, and starts once (`WorldBrunt.MARK_LANDED` in `splashed`): a skip after it has begun doesn't start it again. Found and measured by Combat ([water-skip](../combat/pending/water-skip/README.md)).
- **A crater on the way** counts: where it is already deeper than the trench, little more is dug there.
- **Holes** keep the plow's rule: through one, the depth is measured from the ground around it.
- **Other grounds** take their row's share of soil's width and depth (rock has its own widths); ice stays at 0.3 bh at most.
- **Not for feet** (a fighter pushed back standing), and not for a body knocked rather than thrown.
- **Cost:** about one more record for every `pieceBH` thrown, and 8 at the stop.

The measure that would have caught this is the depth 3 body heights short of the body, not at the trench's end. It is a row in `trench_check`.

## A fault found, not mended: the lip rule reads old craters

`leave.rimLift` (3 times the slope's lift at a crater's lip) reads `S.craters` by strip x, and nothing moves that list when the ring turns. After two minutes of a fight, craters it counts as on the line were up to 17 of their own radii to the side (Combat, [the-throw.md](../combat/the-throw.md) section 9). It also triples ordinary uphill ground beside any crater, however shallow. A plowing throw no longer uses it. Every other skid and tumble still does, and so does the `lip` cause on `left_ground`. The cure is to read the planet's store; it changes every match, so it is for after the 26th.

## A send with its own trench size (2026-12-25)

Pile-On's finisher along the ground asks for a trench by the size of the blow (`trenchShare` on the launch plan: 0.5, 0.7, 0.85 or 1 by charge), read when `trench.json` `sized.enabled` is on (the `trench_sized` switch). The trench is the sender's full throw's at their tier, times the share. The body slides to a stop: no roll, no bounce.

Two limits. A trench reaches its depth over a distance, so a slide under about 1,000 units a second stays shallow whatever its share. And a sized slide is shorter than the same plain one, since it neither rolls nor bounces.

## What it does not do

- **One record for the whole trench** (two ends, forces, kind of touch) is Simulation's record design; this still lays the short pieces.
- **The pictures:** slabs thrown forward, the fan past the heap, two separate lines under feet (one narrow scuff here), and drawing a trench the same at every distance (Rendering, TR-7).
- **Rubble:** the groove still cuts into a fallen house's heap (TR-9).
- **The strip-only slide** (`sim/world/slide.gd`, used with ground contact off) is unchanged.
