# Flat out beyond the lunge's reach: the pack keeps up, then circles calmly

Encounter, 2026-12-15. Game Design's follow-up to calm circling ([rulings-2026-12-14.md](../../../design/rulings-2026-12-14.md), sections 1 and 4). **Ready to land.** Readings and gates: [runs.md](../../runs/2a38aa0b/pile-on-speed/runs.md).

## What it does

**A pack body circling you that is more than `play.farBh` (19 bh) from you flies flat out. Inside that it flies at its own `speedMul`, as now.**

- **Why:** with Game Design's `speedMul` of 0.35, a player who flies off leaves the pack behind.
- **Why 19:** the lunge reaches 15.6 bh here (Game Design said about 18). A player who flies off is out of every body's reach until the pack closes again, so a turn that needs "nobody in reach" can fire. At the first draft's 8 bh, the pack held about 8 bh behind a fleeing player, inside reach.
- **Behind a switch:** `play.farFlatOut` in `data/fight/horde.json`. It's false on main, so nothing changes until it's turned on. The distance is its own key, `play.farBh`, 19.
- **In the code,** it changes only the push of a circling body (`DirHorde.circlePush`). The step-in to swing, the entrance and being hit are untouched.

## What it did

These are Medium runs in Orb's state, with Game Design's two changes and the eased entrance ([entry-ease](../entry-ease/)). The roaming pad flies off flat out for 3 s every 20 s.

| | Today | Game Design's two changes | With this and the eased entrance |
| :--- | :--- | :--- | :--- |
| Two bodies back within the lunge's reach after you fly off: median (90th) | 0.62 s (1.32) | 1.63 s (3.13) | **0.32 s (2.32)** |
| Nobody in reach while you fly off | 62% of the flight | 77% | **75%** |
| Circling within 8 bh, bh a second | 20.3 | 8.2 | **8.0** |

- **Close in nothing changes:** 1.4 reversals a second and no stop-and-hops, as with Game Design's changes alone.
- **The X-only and mixed pads play as with Game Design's changes alone,** because they never get 19 bh from the pack. Mixed: the body loses 35% in 7.2 minutes. X only: 46% in 7.8.

## Files

- **`far-flat-out.patch`** (mine: `sim/director/horde.gd`, `sim/director/tools/horde_check.gd`): the push, the T25 row, and fixes to two older rows. Neither is a game fault; runs.md has both.
  - **T16 runs** miscounted a tick on which the partner fells your hold's target after your flight's step. It failed once in Orb's state.
  - **T22's negative control** gave up after 8 seeds. With Game Design's slower refill, the case it plants (a carry refused on the very tick a flier lands) is rarer: about one seed in six, the first at seed 50. It now goes on to 40 seeds and stops at its first hit. It failed on main's data with Game Design's two changes (the EP's gate).
- **Tools** (`grant-tools.patch`): `farFlatOut` and `farBh` in `fight-horde.schema.json`. The switch's name hasn't changed, so the trial-switch row for `play.farFlatOut` stands. `farBh` is new and needs no row: 19 is its value everywhere.
- **`data/fight/horde.json`'s owner** (`grant-horde-data.patch`): `farFlatOut` false, `farBh` 19, and the note.
- **Order:** this park's three files apply on main `04cfa6272`. They stack with Game Design's two patches and with entry-ease on top.
- **For Orb's copy the key must be true:** a row in Tools' trial switches.

## Rows

`horde_check` T25: with the switch on, a circling body 25 bh away pushes full and one 12 bh away pushes its `speedMul`. Off, both push their `speedMul`. It also checks that `farBh` is past the lunge's reach. **It passes.** `horde_check`: 292 of 292 on main's data, 293 of 293 in Orb's state with everything on.
