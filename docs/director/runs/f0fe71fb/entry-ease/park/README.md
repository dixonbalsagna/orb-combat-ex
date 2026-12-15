# The pack's entrance eases to its stop

Encounter, 2026-12-15. Game Design's ruling ([rulings-2026-12-14.md](../../../design/rulings-2026-12-14.md), section 4) and the EP's go. **Ready to land, on top of [far-flat-out](../far-flat-out/).** Readings and gates: [runs.md](../../runs/2a38aa0b/pile-on-speed/runs.md).

## What it does

**An arriving pack body streaks in at full speed as now, then slows evenly over its last 8 ticks to its stop 4 bh out.** Today it stops dead from full speed.

- **What you see:** the steps go 104, 91, 78, 65, 52, 39, 26, 13 units a tick, from 117 at full speed, and the arrival takes 4 ticks longer.
- **Only the entrance eases,** not a sent body or anything else that flies.
- **Behind a switch:** `play.entryEaseTicks` in `data/fight/horde.json`. 0 on main is the straight rush as before. Orb's copy wants 8, through a trial-switch row like the others.
- **How:**
  - While the body arrives, the game fixes its arrival tick 8 ticks ahead, once what's left fits an even slowdown.
  - Each tick after that it moves its share of what's left. If you move meanwhile, it still slows evenly to where you are.
  - On the last tick it lands on its place, whatever the clock reads.
  - The arrival tick lives in the body's `hd.t`, which an arriving body doesn't otherwise use. It goes back to 0 when the body arrives.

## A fault found and fixed before parking

**The first version could hang an arrival for minutes.** Its last tick missed its place by a rounding hair on every clock from 256 s to 512 s into a run. With the player drifting, the body stood 4 bh out, "still arriving". In one Medium run, three bodies hung for 3.7 minutes and the run took 10.9 minutes, not 7.2.

**The fix:** the last tick's end now lies in the past, so the rush always finishes. Two new rows in T26 hold it to that (below). The old code misses 16,392 of 41,700 clocks; the fixed code misses none. runs.md has the trace.

## What it did

These are Medium runs in Orb's state, with Game Design's two changes and far-flat-out. The mixed pad loses 35% in 7.2 minutes (Game Design's changes alone: 35% in 7.1). X only loses 46% in 7.8 (alone: 46% in 7.8). An arrival comes into the picture a median 0.80 s before its first wind-up (alone: 0.77 s). The first readings are in far-flat-out's table.

## Files

- **`entry-ease.patch`** (mine: `sim/director/horde.gd`, `sim/director/tools/horde_check.gd`): the ease and the T26 rows. It goes after `far-flat-out.patch`, because both touch the same lines of `horde_check`.
- **Tools** (`grant-tools.patch`): `entryEaseTicks` in `fight-horde.schema.json`, 0 to 60. It goes after far-flat-out's grant.
- **`data/fight/horde.json`'s owner** (`grant-horde-data.patch`): the key, 0, and its note. It goes after far-flat-out's grant.
- **Order:** all six files of both parks, with Game Design's two patches, apply in order on main `04cfa6272`.
- **A trial-switch row** setting it to 8 for Orb's copy (Tools).

## Rows, `horde_check` T26

- **At 8,** an entrance from 40 bh flies at full speed, then its last 8 steps fall evenly, the last at most an eighth of full speed. It arrives 2 to 6 ticks later than at 0, at the same 4 bh, with `hd.t` back to 0. At 0, every step is full but the last.
- **The last tick,** on all 41,700 clocks of an 11.6-minute run, built a tick at a time as the game builds them: with 0.37 units left and one tick to go, the body lands on its place and the rush is over.
- **The late clock:** 30 whole entrances on those clocks, from 5 s to 11.6 minutes, each arrive on time.

**All three pass**, and `horde_check` passes whole: 292 of 292 on main's data, 293 of 293 in Orb's state with everything on.
