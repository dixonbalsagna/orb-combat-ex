# The Big planet's long loading frame: where the time goes (Rendering, 2026-12-21)

For the EP, from QA's smoke of Orb's copy 790c2477 (`docs/qa/runs/790c2477/smoke/`). QA saw one frame of 5.7 s (7.2 s on another run) with the load phase "ring", and one of 1 s in "match".

**In short.**
- **The ring read is not the cause.** It is already stepped: its longest step is 56 ms.
- The long frame is the frame the load ends in. In it, the match's start runs its first piece (`SimCore._mHead`), and that piece builds the whole planet match's world in one go (`WorldPlanetWorld.gen`).
- On a generation 3 planet with `everywhere` on (the game's default world: `data/biomes/world.json` fixed `planetGen` 3, `data/biomes/field.json` plans `everywhere: true`), **every place on the planet** gets its platform and buildings laid in that same frame. A Big planet has 112 places.
- That work is World's code inside Simulation's match-start piece. Rendering's own share is a separate 1.5 s step of the match build (`PlanetView._bs_share`).

## How it was read

- A scratch copy of main `cae0a7229` (not Orb's state) with timers around every piece of the load, the match start and the match build.
- The game's own Start path (`main._on_menu_started`: Pile-On, size big, one player), main not manual, headless, below-normal priority. Fresh run data, so the first match plays the fixed planet 7.
- **Busy machine:** another session had 8 to 10 Godot processes running. The single long frame read 9.6 s and 10.2 s on two runs, against QA's quiet 5.7 s, so the figures below are about 1.8 times a quiet PC's. **The shares are what matter.**

## The long frame (10.2 s, the second run)

| Piece | Owner | Time | Share |
|---|---|---|---|
| The last ring step (blend 10 ms, places 0.3 ms) | World | 45 ms | under 1% |
| `WorldPlanetWorld.gen`: `settle` (the ring's own places) | World | 3,307 ms | 33% |
| `gen`: from `settle` to `WorldLanes.build`. On gen 3 with `everywhere`: `settleFree` for every other place, their lot records, `drainUnder`. The lanes build itself is linear and small. | World | 5,500 ms | 54% |
| `gen`: `WorldWater.init` | World | 1,166 ms | 11% |
| `gen`: the building index, collateral, the rest | World | under 100 ms | 1% |
| The match start's first piece, in all (`SimCore._mHead`, `MatchJob` phase 0) | Simulation (calls World) | 10,079 ms | |

Quiet-PC estimate (÷1.8): about 1.8 s settle, 3.1 s every-place, 0.65 s water: QA's 5.7 s.

## The other frames over 200 ms

| Frame | Piece | Owner | Time (busy) |
|---|---|---|---|
| "match" | `MatchJob` phase 3 (`SimCore._mSetupsA`) | Simulation | 258 ms |
| "match" | the last piece, the host's `_started` (96 ms), the build's first step | Simulation, Rendering | 202 ms |
| build | **`PlanetView._bs_share`: `_find_back` 1,019 ms, `_make_props` 229 ms, the cover's build 201 ms** | **Rendering** | **1,461 ms** |
| build | `_mb_picture` | Rendering | 205 ms |

QA's 1 s "match" frame is most likely `_bs_share`. The build's first steps run in the frame the match start ends, as long as they fit its time budget. On a quiet PC the steps before `_bs_share` are quick enough that it falls into that frame; here, on a busy PC, it fell into the next one.

The rest of the build is stepped already: the tile ground's refresh at about 20 ms a step, the tiles, the fighters.

## What to do

1. **World: step `WorldPlanetWorld.gen` across the match start's pieces.** This is World's owed stepped match start.
   - Split it into pieces: `settle` a place a piece, `settleFree` a place a piece, then the lot records, `drainUnder` and `WorldWater.init` as pieces of their own.
   - Simulation's `MatchJob` gains the phases (`sim/core/sim.gd`), as `WorldTerrain.genStep` already does for the flat world.
   - The same seed must give the same world, stepped or whole: the golden and determinism checks show it.
   - **Or, on the native-only path ADR 0016 now allows, on a worker thread handing over the whole result** (Performance's native-wins plan, item 2; the stand-in's item 3, "the planet is made while you choose your fighter").
   - Either way, the 112-place laying is the target. The stand-in asked that the two be planned as one.
2. **Rendering: `_bs_share` in steps, and `_find_back` cheaper.**
   - The four jobs of `_bs_share` become build steps of their own.
   - `_find_back` (a draw rule that sets apart buildings whose walls would fight) reads every building in the match, the planet's far places included. It should read only the buildings that are drawn on the ring, and its neighbour search should stay linear when many buildings share a place along the line. Mine to park.
3. **Simulation: `_mSetupsA`** (0.26 s busy, about 0.15 s quiet) is the next piece. It is small enough to leave until the rest is done.

Probe and logs: Rendering's scratch, not committed (`qt/rp/`, the tree `rp/`).
