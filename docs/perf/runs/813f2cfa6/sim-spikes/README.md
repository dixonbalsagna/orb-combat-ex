# What makes the sim step's spikes in Pile-On brawls (2026-12-12)

Question (EP brief): split the sim step, rank by each part's share of the step on the spike ticks, name the part, the ticks and what happens then. Both modes. No fix.

## Answer

- **First cause: the launch planner, run when a player's blow fells a pack body and sends it flying.** `DirHorde._land` -> `_fell` -> `_send` -> `DirLaunch.chooseLaunch`, all in `sim/director/` (Encounter Systems).
- **Second, much smaller: a launched body hitting the ground** (crater, debris, dust, ring), inside the fighter step (`SimFighter.stepFighter`, its movement block).
- Waves arriving and houses coming down are **not** the cause. Field reads were not timed on their own. These runs have no rollback copies (two players is the LAN's setup on one machine, no network).

| on the spike ticks | one player | two players |
|---|---|---|
| spike ticks (step over 5 ms in both quiet runs) | 92 | 134 |
| median step on them / on a usual tick, ms | 8.9 / 1.2 | 9.3 / 1.3 |
| launch-planner ticks | 75 | 117 |
| ground-impact ticks | 16 | 13 |
| other ticks (shots in flight, mostly) | 1 | 4 |
| horde's per-fighter loop, share of the time above usual | 79% | 84% |
| fighter step's movement block, the same | 18% | 10% |

- Never more than one launch plan a tick. On the ticks compared: 92 planner ticks in a three-minute fight for one player and 132 for two; 75 and 117 of them take the step over 5 ms.
- **One big thing, not many small ones:** on every spike tick one block holds half or more of the time above usual (median 97%). It is one planner call, not several on one tick.

## Inside the planner

`chooseLaunch` is mostly three loops over candidate landings, each testing several. Share of the time above usual on all spike ticks, one player / two players:

| part of `chooseLaunch` | 1p | 2p |
|---|---|---|
| aiming a flight at each nearby building (`for bi in cands`) | 37% | 34% |
| the candidates that use the ground (`_biomeCands`) | 16% | 25% |
| scoring every candidate (`for k in c`) | 12% | 12% |
| the roof offer (`_roofOffer`) | 5% | 4% |
| listing the buildings (`WorldBrunt.candidates`) | 4% | 4% |

So the planner's cost is spread across its candidates: no single one of these is it. **Not split:** how much of each loop is director code and how much is World's flight and building reads that it calls (`sim/world/brunt.gd` and others).

## Which ticks

The dearest, quiet step in ms. All are planner ticks unless marked.

- One player: 4458 (15.1), 4032 (14.1), 947 (14.1), 2237 (14.0), 3317 (13.9), 3195 (13.7), 712 (13.4). Ground impact, e.g. 10120 (10.9, a structure lost).
- Two players: 6478 (15.8), 414 (14.5), 335 (14.1), 1748 (14.0), 2484, 2510, 3307, 1000 (13.8). Shots: 9257 to 9260 (12.7), 9003 to 9006 (11.8).

Every spike tick with what the tick did: `spikes-top.txt`. On a planner tick the events are a launch with its plan line, a damage, a shake and cues.

## Method, and what to trust

- Build B3's commit (813f2cfa6, Orb's full state), with a scratch hook that times each top-level statement or block of the step's main functions (`hook-sim.mjs`); run headless at 1280 by 720, below-normal priority, other sessions' Godot programs running.
- **Spike ticks come from the quiet runs** (`../re-time/`, B3, no extra timers): a tick counts if its step is over 5 ms in both. The split runs only give each part's **share** on those ticks, so the machine's load cannot make a spike.
- **The fight is the same, checked:** every split run used here agrees with the quiet run on camera position and live bodies at every shared tick. Top level: all four runs (two a mode). Inside the planner: one run a mode, at every shared tick (10,755 and 10,358).
- Three attempts at the inner split were thrown away. Under load the warm-up could run one tick long, moving the bot's presses (the hook now pins the first press to tick 128); and timers that wrapped whole functions changed the fight partway (cause not found, so they are gone).
- The timers add their own cost, so no milliseconds from the split runs are quoted. A block left by an early return is counted in its function's remainder.

## Files

`spikes-top.txt`, `spikes-planner.txt`, `runs-top.txt`, `runs-planner.txt`. Tools: `docs/perf/tools/pileon-chase/` (`hook-sim.mjs`, `sim-split.mjs`; `prepare.mjs --sim`, `run-scenes.mjs --below-normal`). Raw rows are kept outside the repo.
