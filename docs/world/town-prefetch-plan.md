# Plan: lay the far towns while the player is on the menu (World, 2026-11-30; not built)

**Why.** A match start at a spot whose far towns are not kept takes about 5.1 s against 3.8 s warm (Medium, headless); about 2.4 s of it is laying those towns. The planet is already made ahead on the menu (`SimHost.prefetch`); the towns can be too.

**How.** A stepped World job builds the chosen spot's ground records with the same code the match start uses, lays the far towns a piece at a time, and keeps them under the same ground digest (memory first, then the disk blob). The match start does not change: it takes them if the digest matches and lays them itself if not. So a late, dropped or missing prefetch costs time and nothing else, and the town is the same by construction.

## World's part (my files)

- `planet_world.gd`: pull the head of `gen` (ring, platforms, lakes) into one function that both the match and the job call.
- New `town_ahead.gd`: `begin(setup)`, `step(units) -> bool`, `drop()`.
- `plan.gd`: laying a place resumable by building. **This is the bulk of the work:** a place is about 55 ms today, far over a menu frame; the pieces need to be about 5 ms.
- Checks: `town_cache_key_check` gains "after a prefetch = fresh"; a row that a stepping match's hash is the same with and without a prefetch running beside it.

## Lines needed from others (as main reads today)

| Owner | File and place | Change |
| :--- | :--- | :--- |
| Simulation | `sim/core/planet_load.gd`, beside `beginFor` (line 66) | `townsFor(setup)`: returns World's job, or null (no planet, gen under 3, towns already kept). **Not** part of `Job.done` or `mayStart`: a start never waits on it |
| Rendering | `render/core/sim_host.gd` `prefetch` (167 to 177) | it returns at line 173 when the planet is already made: start the towns job in that case too, and after the planet job when it is not |
| Rendering | same file, `prefetch_step` (180) | step it, within the frame's load budget |
| Rendering | same file, `new_match` (100 to 102) and `cancel_load` (186 to 192) | drop it |
| Nobody | `render/core/main.gd` | nothing: `_on_menu_changed` already passes the chosen spot, and a quick match's draw comes from the menu's own seed |

## Risks

- **The menu has a demo match stepping behind it.** The job must set the planet's statics (size, arena, climate generation, biome columns) for each slice and put them back, as `MatchJob` does. If it does not, the demo reads the wrong planet. The new check row is what proves it.
- Start pressed early: finish the rest under the loading screen, or drop it. Same town either way; finishing saves more.
- Browser times and the disk write there are unmeasured.
- It does not help the first ever match's planet bake, and does nothing for the rest of the 3.8 s warm start.

**Rough size:** World a full piece of work (the resumable laying); Simulation and Rendering about 15 lines each.
