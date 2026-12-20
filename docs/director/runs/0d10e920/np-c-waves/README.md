# NP slice C, part 1: the host sets the waves (Pile-On)

Encounter, 20 December, the lead build for milestone NP items 3 to 7: Game Design's `docs/design/rulings-2026-12-20.md` §4, and §5's slam bonus in the data. It applies on today's main, 0d10e920d, where slice B has landed. The one switch is `horde.json` `play.hostWaves`, off on main and in Orb's state today. With it off, nothing changes. Part 2 (§5's charge ladder and beams) follows as its own park.

## What it does

- **The count.** With `play.hostWaves` on, the match's setup key `"waves"` sets the run's waves, 1 to 12 (clamped). A setup with no count plays `play.hostWavesDefault`, 6 (Game Design). The core keeps it (`S.horde.count`, set in `SimHorde.setup`) and hashes it while the switch is on. With it off the setup's key isn't read, and the run plays the data's own list, as today.
- **A short run keeps the climb.** A run no longer than the data's list (8 rows) takes rows spread evenly from the first to the last, rounding halves up (`DirHorde.waveRow`), so its last wave is always row 8's mix: 1 wave plays row 8; 3 waves play rows 1, 5 and 8; 6 waves play 1, 2, 4, 5, 7 and 8.
- **A long run goes on climbing.** Past the eighth, each wave adds `play.climb` to the last row: 2 fodder fewer, 2 more bruisers and 1 more speedster (fodder never below none). Toughness rises by §1 (`toughByWave`, by the wave's number).
- **The run ends** when its last wave is cleared (`_cleared` reads `DirHorde.runCount`).
- **The backstop** is `play.capPerWave` (180 s) a wave of the count. `cap.seconds` (720) isn't read while the switch is on.
- **The slam's energy.** `energyOnFall.slamBonus` (2) is in the data; slice B's down already pays it on a slam's knock-out. `energyOnFall.enabled` stays off on main, and goes on with the other switches in Orb's next pre-alpha build (§6).

## The patches

Apply in this order:

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `grant-sim-core-waves.patch` | `sim/core/state.gd` (`HordeRun.count`), `sim/core/horde.gd` (`SimHorde.hostWaves()`; `setup` reads `"waves"`, its parameter now `setup_` in the core's style), `sim/core/hash.gd` (the count, only while on) | **Simulation's (a grant)** |
| `np-c-waves.patch` | `sim/director/horde.gd` (`hostWavesOn`, `runCount`, `waveRow`, `capTicksOf`); `sim/director/tools/horde_check.gd` (T42) | Encounter's |
| `grant-horde-data.patch` | `data/fight/horde.json`: `play.hostWaves`, `hostWavesDefault`, `climb`, `capPerWave`, and `energyOnFall.slamBonus` | Encounter's file in practice; the numbers are Game Design's |
| `grant-tools-horde-schema.patch` | `tools/schemas/fight-horde.schema.json`: those keys | **Tools' (a grant)** |

Netcode's `"waves"` in the hello and the match key is parked apart (`docs/net/pending/waves-hello/`), as are UI's Waves row and result card (waves-row, waves-join-check).

## The rows (horde_check T42)

- **Off (the control):** a setup's `"waves": 3` isn't read. 8 waves, each its own row; the backstop is `cap.seconds`; a setup of 3 and one of 5 hash alike.
- **On, the setup:** none gives 6 (the default), 3 gives 3, 0 gives 1, 40 gives 12, 12.0 gives 12. A setup of 3 and one of 5 hash apart.
- **On, each count from 1 to 12:** its rows, the last the last row's mix up to 8, climbing past it (12 waves end on 23 fodder, 23 bruisers, 15 speedsters); the run ends after that many waves and not before; the backstop is 180 s a wave.

The row turns the data's switch on for its own length and back.

## Gates

On 0d10e920d (today's main, slice B landed) with these four:
- `git apply`: clean, in the order above. 0 CR bytes. No leaked paths.
- **The switches off change nothing.** 12 AI matches: a duel on the default world (with no key and with `"walls": false`), gen 2 and field planet 7; Pile-On on the default world and on field planet 7; seeds 4 and 12345; 3,600 ticks each. Every gameplay hash at 1,200, 2,400 and 3,600 ticks matches clean main, line for line, on main's data and in Orb's state, with no script errors.
- Simulation's `load_split.gd`: ok (the core names no director class; `SimHorde.hostWaves()` is the core's own).
- horde_check `--only=t42`: 3 checks, 0 failed on main's data; 4, 0 failed in Orb's state (`--trial`).
- The full horde_check, main's data: 432 checks, 0 failed.
- The full horde_check in Orb's state (`--trial`): 434 checks, 0 failed.
- The data job: 43 steps, 0 failed.
