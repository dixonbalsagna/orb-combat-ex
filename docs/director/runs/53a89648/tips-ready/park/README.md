# Pile-On's tips, ready for Orb's copy

Encounter, 17 December. Game Design's ruling on Rendering's look gate ([rulings-2026-12-15.md](../../../design/rulings-2026-12-15.md) section 7; Rendering's read: [docs/rendering/runs/ccd57f9d/lens-tips](../../../rendering/runs/ccd57f9d/lens-tips/README.md)), and the EP's ask to ease the tip's start. Three changes, then the tips' trial row.

## 7.1: no landmark in reach, no tip

Rendering's seed took 18 tips: 16 were the direction-score fallback, and the course turned 300° in 115 s. The fallback is now off.

- **The change:** `horde.json` `tip.fallback` is `"none"`, the switch the tips were built with. A tip aims only at an unshown town or city within 60° of straight behind and inside the cap, or at a building off the ring the send is aimed at.
- **To bring the fallback back:** set the key to `"direction"`.

## 7.2: a place the fight stands at is shown

- **The change:** the shown list measures `nudge.closeD` (3,000) to a town's or city's **edge**, its distance less its radius. A city whose edge the fight stands on was on screen, so it counts as shown.
- **Peaks** are still measured to their point.
- **The 6,000 cap** is still measured to the point: a seat inside a city's edge but more than 6,000 from its point doesn't reach it while the cap is on.

This also changes what the rest swing's lens counts as unshown, so it follows the lens into Orb's copy.

### What 7.1 and 7.2 leave the tips while the cap is on

A tip needs a town or city that's unshown and inside the cap. With the cap measured to the point (6,000) and `closeD` to the edge (3,000), that's a place whose radius is under 3,000, and only while the fight is between its radius plus 3,000 and 6,000 from its point:

- **A city** (radius 6,500) is never one. Any city inside the cap has the fight inside its edge, so it's already shown.
- **A town** (radius 2,437.5) is one only while the fight is 5,437.5 to 6,000 units from its point, a band about 560 units wide.
- **A building off the ring** is unchanged.

Measured in Orb's state with the lens and the tips on: 8 seeds, about 6.5 minutes each, the computer playing. There were 55 tips, about 1 a minute (4 to 13 a run). Rendering's seed had 18 in 115 s before 7.1.

Game Design expects this (section 7.1): more tips come when World's sight fix lets the cap come off (park 2, the lens on World's sight).

## The tip eases in

Rendering's read: a tip started at full speed on the blow (0.96° the first tick of 8°), then eased out. Over a wave, that read as hold, lurch, hold. Orb's rule is that camera moves ease, and Game Design names an ease-in as the lever.

- **The change:** a tip now asks the turntable for its smooth curve (`SimSwing`'s SMOOTH, the smootherstep that small turns with no blow already use), not the blow's.
- **`horde.json` `tip.easeTicks`** (8): the rate rises over at least this many ticks and falls over as many. 0 brings back the blow's start; it's the one key to flip back.
- **`DirSwing.tipAsk`** turns it into the ask: a rate of `smoothShape × degrees ÷ (2 × easeTicks)` a tick. The rate only lowers the peak, so the flash governor (60° a second) and the size ceiling still hold. A turn they slow eases in for longer, never shorter.
- **Unchanged:** a duel's jolt, the rest swing and everything in `sim/core`.

Degrees turned each tick, as planned. The check measures the same from the running sim.

| Tip | Before: the blow | Now: eased over 8 ticks |
| :--- | :--- | :--- |
| 8° | 24 ticks: 0.96, 0.88, 0.80, 0.73 … falling to 0 | 16 ticks: 0.02, 0.11, 0.26, 0.44, 0.61, 0.76, 0.87, 0.93, 0.93, 0.87 … 0.02 |
| 5° | 15 ticks; 0.94 the first | 16 ticks; 0.01 the first, 0.58 at most |
| 3° | 9 ticks; 0.89 the first | 16 ticks; 0.01 the first, 0.35 at most |

**No tick turns more than the blow's first tick did** (0.93 against 0.96, for 8°). An 8° tip now takes 0.27 s instead of 0.4 s: the same turn, eased at both ends, with a slightly lower top speed.

**Rendering's read:** Rendering read the tips at 1 at most (2 in one column at half scale) with the blow's start. That start was the fastest motion in any tip. The eased tip never turns faster in a tick, and its total turn is the same. Rendering re-reads the tips and tip-back stretches on this park's build (the EP briefs them once this park is reported).

## The rows (`horde_check` T31)

- **7.1:** at a spot with an unshown town in reach, every unshown town and city in sight is marked shown and there's no building send: no tip. The same spot with the fallback set to `"direction"` would have tipped.
- **7.2:** the fight stands inside a town's or city's edge, past `closeD` of its point (the spot nearest 500 units inside the edge): one sample marks it shown.
- **The spot finder** `_t31spot` now asks for a place more than `closeD` and 50 units from its edge (it was 500 units past `closeD` of its point).
- **T31 stages its spots with the cap off** (`tip.sightD` 0 while it runs, then put back). T31 tests where a tip aims; T33 tests the cap. With the cap on, seed 7's small planet has no town in the band above at 35° to 45° behind, so the aim rows had nothing to stage.
- **Ease, `easeTicks` 8:** a tip run to rest turns at most a tenth of its peak in the first tick, rises at least 7 ticks to its peak, stays under the flash governor (1° a tick), and turns its whole size. With 0, the first tick is the peak (the blow's start). The fallback is set to `"direction"` while measuring, because any tip will do.

## The trial row (`trial-row/`)

The tips' half of the held row, re-cut alone, after the lens row as the EP asked. Game Design: the tips go to Orb's copy once 7.1 is in.

| Patch | Owner | What |
| :--- | :--- | :--- |
| `grant-tools-pile-on-tips.patch` | Tools | the `pile_on_tips` row in `tools/trial-switches.json`, after `rest_lens`. Its text now says the turn eases in, may aim at a building, and doesn't happen with nothing in reach |
| `grant-netcode-pile-on-tips.patch` | Netcode | `net/tools/trial.gd`: `pile_on_tips` is Pile-On only, its switch, and the trial line's "tips" |

They apply on 53a896488 after [trial-split](../trial-split/)'s lens row, which is their context. The tips keep the shown list too, so they needed the shown list's own slots, now on main (53a896488).

## Files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `tips-ready.patch` | Encounter | `swing.gd` (`tipAsk`, the tip's ask through it, `_showSample`'s edge, the notes); `horde_check.gd` (T31's rows, `_t31ease`, `_t31stand`, `_t31spot`'s edge) |
| `grant-horde-data.patch` | Encounter's grant on `data/fight/horde.json` | `tip.fallback` `"none"` with its note; `tip.easeTicks` 8 with its note |
| `grant-tools.patch` | Tools | `tools/schemas/fight-horde.schema.json`: `easeTicks`, an integer 0 to 60 |

It applies on 53a896488, today's main, before or after trial-split. Park 2 (the lens on World's sight, still being checked) will be re-cut on top of both.

## Results

On 53a896488 (scratch trees on 454c53c0c + the shown list's slots, the same director code as 53a896488), with this park and the tips row. Main's data, and the same in Orb's state (`tools/orb-state.mjs`: 34 keys of 31 rows, the lens and the tips on). One Godot job at a time, below normal priority.

| Check | Main's data | Orb's state |
| :--- | :--- | :--- |
| `horde_check` T31 to T33 | 26 checks, 0 failed | 27 checks, 0 failed |
| `horde_check`, the whole | | 368 checks, 2 failed: T31's spot (fixed since by staging with the cap off: the row above) and **T6** (below) |
| `rollback_check --setup=trial` | 120 comparisons, 0 failures; the trial line lists `pile_on_tips` as Pile-On only | |
| `desync_check --setup=trial` | 5 runs, 11 checkpoints, 0 failures | |
| `determinism.gd` | | pass |
| A duel with the tips and lens on (T31's last row) | the duel with them off, tick for tick | the same |
| CI's data job (37 node steps) | 37, 0 failed, on 53a896488 with trial-split, this park and the tips row | |

The rows' readings: the 8° tip turns 0.018° the first tick, rises 7 ticks to 0.928, and turns 8.00° in 16 ticks; with `easeTicks` 0, 0.959° the first tick (the blow's start). 7.2: the fight 36 units inside a city's edge, 6,464 from its point (radius 6,500): shown at one sample. 7.1: the unshown towns in reach marked shown, no tip; with the fallback `"direction"`, a direction tip.

### T6: a body knocked at a building misses it with the tips on

T6 (a felled body sent at a building goes through it) in Orb's state, T6 alone:

| Tips | Building sends | Struck |
| :--- | :--- | :--- |
| On, eased (this park) | 1 | 0 |
| On, `easeTicks` 0 (the blow's start) | 1 | 0 |
| Off | 3 | 3 |

- **Not from this park:** the blow's start misses too. The miss came with the building tip (section 2.1, in the lens-tips park). This is the first whole check in Orb's state with the tips on.
- **The likely cause:** a send at a building off the ring tips the course toward it, up to 8°, while the body is in flight. On every turning tick the buildings' places on the course are recomputed from their points on the planet (`SimSwing._poses`), so the building moves off the line the flight was aimed along.
- **The tips' trial row should wait for a fix.** This park changes nothing while the tips are off, on main and in Orb's copy.
