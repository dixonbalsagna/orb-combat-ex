# Parked: the launch planner's cost when a blow fells a pack body

Encounter, 2026-12-13. Built and tested on `0e145c767`; it applies to `e6109a2bc`, where `sim/`, `data/` and `net/` are the same. Performance's finding is [sim-spikes](../../../perf/runs/813f2cfa6/sim-spikes/): one planner call was most of a Pile-On step's spikes.

**The same choice every time, at a fifth of the reads.** Over 504 calls from four full Pile-On fights a call read the world 2,412 times, and now reads it 465 times.

    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/planner-cost/planner-cost.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/planner-cost/grant-world.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/planner-cost/grant-simulation.patch

**All three land in one commit.** My part calls functions the other two add.

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `planner-cost.patch` | Encounter | `sim/director/launch.gd`, the new `planner_reads_check`, one word in `launch_cost_check`, the new check's row in `director-checks.json` and the README's counts |
| `grant-world.patch` | **World** | `sim/world/brunt.gd`, `contact.gd`, `structures.gd` |
| `grant-simulation.patch` | **Simulation** | `sim/core/field.gd` |

## Whose time it was

**About three quarters was World's functions, called from my loops.** Timed on the old planner over those 504 calls, which took 9.2 ms each:

| Part | Share | Whose |
| :--- | ---: | :--- |
| Flying the arcs to each building (`WorldBrunt.aim`) | 45% | World's flight and reads |
| Listing the buildings, and the roof send | 13% | World's |
| Flying each prop's force (`_propFlight`) | 14% | World's `moveAir`, `groundPhase` and `stepContact` 11%, mine 3% |
| The lived-in mass round each landing | 4% | World's |
| The rest: each candidate's own flight, cliffs, slopes, scores | 24% | Mine, and the ground it reads |

## What was wasted

| Waste | Before, a call | Now |
| :--- | ---: | ---: |
| **Practice flights to buildings that never arrive.** Each building gets up to four arcs, and each was flown with the water and the ground read at every step. Nearly all of them miss | 543 steps, every one read | 13 steps read |
| **Practice flights to a prop, high over the ground.** The water and the ground were read at every step, far above both | 75 steps read | 17 |
| **The same house's ground read again at every step** of the send down into a roof | 57 | 5 |
| **Buildings behind him.** Both sides were listed, and the cone then drops the side he can't be sent to | 34 scored | 18 |
| **The same building's lived-in mass read by each candidate** | 173 | 69 |
| **Each biome point sampled twice,** once for the biome and once for its ground | 26 samples | 14 |

Nothing was a candidate that could be skipped. The debug line prints every candidate with its score, so each is still worked out in full.

## How it's cheaper

- **A flight to a building is flown first and checked after.** Every "no" is the same "no", so only a flight that meets the face is checked against the water and the ground. Most don't need flying: two sums say he's over the roof or under the foot when he gets there.
- **A flight to a prop runs in one go while he's high.** `WorldContact.glide` takes `moveAir`'s own steps while he's above all the ground and water on the next stretch. It stops before a prop's reach.
- **Each thing is read once a call:** a building's ground and mass, the sea's top, and the bounds on a stretch of ground.
- **Nothing is kept between ticks.** The plan's lists are emptied as each call begins. One thing outlives a call: the last biome point asked, in `SimField`. It's kept the way `SimField` keeps its other reads, for that exact ground and line, so a rollback reads the same.

## The proof

**4,419 planner calls, the old planner against the new, not one different.** Two copies of the game played the same matches. Every call's whole answer was compared as text with every number in full: each candidate, its score, its aim, its landing, the pick, and what the planner remembers for the next one. So were the launch events with their printed line, every feed line, and the match's hash every 10 seconds.

| Matches, in Orb's full state | Calls | Different |
| :--- | ---: | ---: |
| Pile-On, one player: 6 fights of 3 minutes on planets 7 and 12 | 582 | 0 |
| Pile-On, two players: 6 fights of 3 minutes on planets 7 and 12 | 969 | 0 |
| Pile-On with a second bot, one and two players, planets 7 and 2 | 622 | 0 |
| One-on-one: 6 matches of 3 minutes, computer against computer | 2,246 | 0 |

- **In one-on-one most of those calls are asked for by the test,** one every half second from the fight as it stands. A real one-on-one fight launches only a few times a minute.
- Also the same, on the version before the last tidy-up: depth on, the hand-made world, and main's data in both modes.
- **Golden unchanged and `parity.gd` clean.**
- `launch_cost_check` plays 3,600 ticks on each of two planets with the savings on and off: the same hash on every tick.

**Time, as a guide only** (my PC, other sessions running; two runs each, 504 calls):

| A planner call, ms | Before | Now |
| :--- | ---: | ---: |
| Mean | 9.6 | 3.5 |
| One in ten is over | 16.7 | 5.3 |
| Worst | 28 | 13 |

## The check

`planner_reads_check` is in `director-checks.json` as `keep`, so the CI steps that are already there run it on main's data and in Orb's full state. It takes about 30 s.

- **Reads a call,** with one seat and with two: a mean of at most 750 and at most 2,600 for any one call. It reads 317 to 544, and 1,744 at worst.
- **The same plan twice,** as shipped and with every read whole.
- **World's flight against a plain one** that reads at every step, kept in the check, and `glide` against `moveAir`.

**Nine faults put back, eight noticed:**

| Fault | Noticed by |
| :--- | :--- |
| Flights to buildings read at every step again | reads: 2,117 and 2,716 |
| A house's ground read at each step of the roof send | reads: 3,653 at worst |
| Prop flights read at every step again | reads: 893, 3,592 at worst |
| The kept ground forgotten | reads: 1,257 and 1,131 |
| `glide` falls too slowly after a bounce | `glide`, and 3 plans |
| The sums say no too eagerly | 181 flights |
| The bound on the ground two body heights too low | 14 plans |
| The kept masses forget their reach | 60 plans |
| **The bounds read again for each flight** | **Not noticed:** 618 reads, under the bar. It's a small waste, and a tighter bar would go red whenever a fight changes |

## Gates

On main's data unless it says otherwise. All clean:

- **Core:** `parity` and the golden, `field_static`, `memo` and `ceil` (with their controls), `two_states`, `power`, `frame`, `fork`, `launch_tier`, `fall_flight`, `horde_body`, `box_turn`, `places`, `load_split`.
- **Director:** `horde_check` (288 rows), `horde_lone`, `launch_cone`, `launch_cost` (with its control), `launch_cuts`, `swing_landmark`, `aim_throw`, `sigafter`.
- **World:** `brunt`, `roof_send`, `pack_land`, `interior`, `upper_floor`, `bystanders`, `box_turn_world`, `power_world`, `field_water`, `water_read`, `probe`.
- **Rollback:** the field, the default and the trial setups, and **Pile-On in Orb's full state** (2 sessions, 120 hash comparisons).
- **Render:** `determinism`, `props_check`.
- **Orb's full state:** `horde_check --trial` (289 rows), `horde_lone`, the horde's jump row, `horde_build`, `fall_flight`, `field_static`, `roof_send`, `pack_land`.
- **My 30 checks for CI,** on main's data and in Orb's full state: 60 of 60.

`launch_cost_check` is the one check I'd broken: it calls a function that now takes the match. One word, in my patch.

**Red, and the same on the old code:** `memo_check` in Orb's full state (2 rows). It names no mode, so it plays a Pile-On where nothing digs. CI doesn't run it there.

The runs are in [runs.md](../../runs/0e145c76/planner-cost/runs.md).

## The lines, for the grants

**World:**

- `brunt.gd`: `_flightToRead` (the flight first, then `_flightClear`; `_late` and `_wide` are the two sums), `candidates` and `_candidatesRead` (an optional side, and the side asked first), `_roofCandidatesRead` (the reach asked before the ground), `_flightRoof` (the other houses read once, before the loop).
- `contact.gd`: `glide`, new. Nothing in the game's own flight calls it.
- `structures.gd`: `livedNear` takes an optional list of masses already read.

Every other caller gets the same answer as before, and `flightTo` is cheaper for all of them.

**Simulation, `field.gd`:**

- `hold` and `letGo`, new: the memo's keys are compared once for a plan, not at every read. `bindStep` lets go each tick, as it does for `far`.
- `asks`, a counter for checks. It's one addition a read.
- `groundCeilAt` takes an optional shorter stretch.
- `biomeAt` and `fineAt` share one sample at the same point.

## For Performance

Time the step again on the same ticks. If a call is still too long, what's left is spread out: each candidate's own flight and the prop flights' slides are the largest, at about a tenth each.
