# The planet's own water (B1 on the planet store)

A hole that water has a way into fills to that water's level, rising as it does, and keeps it when the fight turns. Switch: `data/biomes/water.json` `flood.enabled`: **on in the joined water branch**, off on main. For after the 26th.

No fluid simulation: the level is worked out once, when the hole is dug, and kept in the hole's record. It never changes after that.

## What stopped it going on

1. **Two things would fill one hole.** The old strip water (new sea columns, lake refill, the fill and flow windows) runs beside the store's pools. On these planets the strip water isn't drawn at all, yet the sim reads it, already today: at a lake crater on planet 1 the sim holds 250 where 58 is drawn, on 39 of 59 columns.
2. **Raised rims held water**, 90 deep, on top of them.
3. **A dry hole below sea level was sea** to the sim (drag, the sea's rules), and the water sheet drew it wherever its tile also held sea.
4. **A pool lifted the fighters** standing in it (the floor rose to the water).
5. **The level was wrong.** It took the lowest water found anywhere within reach, through hills and all (a crater by a lake took the far sea's level), had no cap at the hole's lip, and made a dig cost 5 to 20 ms.
6. **The tile ground doesn't draw a crater's pool** (Rendering's; see below).

## The rules when it's on

The level of a new hole, in order:
1. The ground at its middle is already wet: that water's level.
2. It overlaps a hole that holds water: the sea's level if any of them holds the sea, else the highest.
3. Sea, lake or river inside it or at its lip: that level.
4. Otherwise the nearest water it can reach within `flood.reach` (1,150), or ground water (below), the lower.
5. Never above the lowest point of its own lip. Nothing flows out.

**Water never passes an unbroken bank** (Orb: water with a logical source). For any water that isn't in the hole already, the ground from it to the hole is read every `flood.wayStep` (96) units, and may nowhere stand more than `flood.wayTol` (4) over the water; inside the hole that ground is the bowl being dug, and holes and trenches already there count. No way in, no water.

**Ground water** needs no way, but only ground soaked by nature has it: the biomes named in `flood.groundWater`, **wetland and sea ice**, at their `table` depth below the ground. A hole on a beach or in jungle with no way in is dry. (Adding `"beach"`, `"jungle"` to the list gives them back their water from below.) **When the sea reaches a pool of ground water it drains to the sea's level**, falling over the same time a pool takes to rise, so no wall of water stands at the cut.

**Joined water stands at one level** (24 December). Water that a new cut touches and that stands higher drains to the cut's level, and the cut itself settles at the lowest water it breaks into; that takes with it the dry pieces that had borrowed the water (on a beach, say, which has no ground water of its own), so nothing is left standing at the old level. Only water the planet itself holds up, a lake's bed or a river's channel, keeps its own. `water_body_check` throws real bodies into the sea and looks for a step between touching wet columns. Not covered: a hole beside a sloping river still holds one flat level, so it steps against the river and the sea (`--mouths` shows it; rivers are off).

**A dry hole takes water later** when a wet hole or cut touches it, and passes it on to what it touches (down a trench, out of a hole into the next), each no higher than its own lip. So a trench from the sea to a dry hole fills the hole, with no wall of water at the trench's edge. This is worked out from the records in their order, so both PCs and a rollback get the same.

**The water rises.** On the tick of the blow the hole is as it was; the pool then climbs from the hole's floor to its level over the run-in cue's own length, (depth / `fill.rate` + half width in columns / `near.front`) flow steps: about half a second for a crater, longer for a deeper or wider one. A repeat blow into a wet hole rises from the water already there. It is a function of the match clock and the records: nothing is added to the state.

What reads the depth as it rises: everything that asks the sim for water depth at a column (swimming and the drag, wading, a launched body coming up to the surface, what a body landing there meets, the wave a slam throws) sees the level as it stands on that tick. The floor never lifts anyone onto a hole's water, at any level. What is **drawn** reads the final level (`WorldStore.waterLevelAt`) and draws the rise from the cue; `WorldStore.waterNowAt` is there if Rendering would rather ask.

Simulation's `sim/core/field.gd` keeps water depths in a memo: while any pool is rising (`WorldStore.risingNow`) it reads fresh and keeps nothing (a grant on the branch).

- A hole with no source stays dry, however deep, and isn't sea to any rule.
- The old strip water stands down completely (no sea columns, refill, windows).
- A dug pool neither lifts, drags nor slows: the floor is the hole's ground.
- The untouched sea and lakes drag and surface a body as their depth says. **Today they don't, on these planets**: the sim reads strip water that is never filled there. So turning this on also fixes launched bodies ignoring the sea.

Not modelled: water running out over a low side, a lake or river pool draining. A hole beside a river on a slope whose downhill lip is under its floor stays dry (the water would run through it).

With craters.json `globe.cutOnly` off (as on main), a crater's levelled floor raises the low ground inside it and banks the sea out: far fewer holes by the sea are wet than with it on, as in Orb's copies.

**What it costs** (one level search on the development machine, cut-only craters): a crater's hole 1.0 ms in the middle, 2.5 ms at 99 in 100, 3.2 worst (1,024 holes); a trench piece 1.0, 3.1, 6.3 (1,500). With `cutOnly` off: 1.1, 3.2, 5.4 and 1.0, 3.6, 8.0. A hole on a slope above its water stays dry (planet 7, a lake's hillside: the level lies under the hole's floor).

## Numbers (headless, the development machine)

| | off | on |
|---|---|---|
| A crater's dig, ms: median / 90th / worst (120 digs, 3 planets) | 2.0 / 4.2 / 9.0 | 2.3 / 3.4 / 5.1 |
| A trench piece's level search, ms: median / 90th / worst | 0 | 0.8 / 1.4 / 3.0 |
| A tick with 4 holes open by a coast, ms: median / 99th / worst | 0.59 / 1.63 / 2.6 | 0.62 / 1.67 / 2.2 |
| One column's water read, microseconds | 5 to 8 | 10 to 13 |
| AI matches of 7,200 ticks, planets 7, 1, 12: mean / 99.9th, ms | 0.84 to 0.94 / 4.8 to 5.9 | 0.82 to 0.94 / 4.7 to 4.8 |

An AI match makes at most 3 records in one tick. The worst search seen over 360 line holes was 5 ms.

**Proposed limit:** 6 ms for one level search; at most +0.1 ms on the median tick with four pools open.

The search reads the field's bake, which the host finishes at load.

## What Rendering draws

A grant patch (`docs/world/pending/planet-water/grant-rendering.patch`):
- A node in a pool gets the pool's level, as a signed depth (negative: the level is under the ground the bake holds, which has no bowl in it yet).
- A dry hole dug from land gets no sheet.
- A tile with a pool draws its water mesh, land tile or not.

Over 3,253 nodes round craters on planets 7, 1 and 12 (coast, sea floor, lake, dry), drawn water and sim water differ by over 4 units at **0 with the grant** and the switch on. What is drawn today differs from what should be there under these rules at **470** of them.

Not done there: the water appears at its full level at once.

## What VFX draws

The run-in. An impact crater that takes water sends `water_fill`: `x`, `y` the level, `r` the half width, `amount` the depth, `dur`, `cause` "sea" or "water". A trench sends none.

## Checks

`sim/world/tools/flood_check.gd` (`-- --negative-control` must fail).
