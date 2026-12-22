# meet-without-walls: bodies crash through, bounce off and stick in buildings before solid walls (Simulation, 2026-12-21)

The EP's brief: Orb's next copy gets the crash-through (the meet) even if solid walls (ADR 0015) slip.

**Today, with the meet on and the walls off, sent bodies meet nothing at the line:** the building index leaves out buildings that cross the fighters' line (the front limit), so juggled and launched bodies pass into them, and point-rush knocks meet only through the walls' director code. Only flights at a back building's depth met.

**Orb will see more houses fall:** the buildings across the line are part of the world with the meet on, so beams, blasts and area damage hit them too.

## The patches (all land together; with the meet off every match is the same to the bit)

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `meet-without-walls.patch` | e285c418 | `sim/core/` `state.gd` (Rush.send), `hash.gd`, `sim.gd` (meetOn set before the world), `swing.gd`; `sim/core/tools/meet_check.gd`; `docs/architecture/projectile-meet.md` | Simulation's |
| `grant-world-inband.patch` | af84ce40 | `sim/world/structures.gd`: `inBand` takes a crossing building under the walls **or the meet** | **World's (a grant; approved)** |
| `grant-encounter-sends.patch` | 88d5d45f | `sim/director/walls.gd` (with walls off, a send still meets; `stopShort` marks sends), `horde.gd` (the pack's knock is a send), `beamplay.gd` (a shove is) | **Encounter's (a grant)** |

- **What meets:** the juggle and launched flights (they ask only for `S.meetOn`), and every send's point rush. A fighter's own rush (a dodge, an approach, a zip) is not a send and passes as before.
- **State:** `Rush.send`, hashed only with the meet on and the walls off, where it's read.
- **The walls' own parts stay off** (the contact, the climb, putting a body out, the stop-short).

## With both rows on later (walls follow)

It's today's walls and meet, unchanged: the index is the same, `Rush.send` is neither read nor hashed, and every point rush meets, sends or not. So a fighter's own dodge into a wall meets it there (today's behaviour). If that isn't wanted, restrict it with the same mark: one condition in `DirWalls.tick`.

## What stands across the line, and where the rows test it

- **At Orb's start (touch-down 3) no building stands across the line** when a match begins (VFX's measurement); they come across as the line turns. World is measuring mid-fight at touch-downs 1 to 3.
- **`meet_check`'s planet rows are all planet 7, touch-down 1** (15 buildings across the line at the start): the juggled send with the walls on, the four walls-off rows, the swing's index and the reused state. The decision, pack and applied rows use the default hand-made world. So 30 of 30 says the code meets what's there, not how much Orb will see.
- **A straight send goes through as many houses as it has energy for** (1 each, of (launch speed ÷ 900)²; a base send has 4.9). That's the rule as written (rulings-2026-12-19.md section 2), and the old chain cap isn't read.

## Gates (base e108b9ec; records in `docs/sim/runs/e108b9ec/meet-without-walls/`)

The patches apply on 408d289fb; sim, net and data hadn't moved from the base then.

| Gate | What | Result |
| :--- | :--- | :--- |
| (a) meet off is identical | `hash_trace` on main's data and in Orb's state without the meet row | 300 of 300 lines the same, both |
| | golden (`parity.gd`) | passed, 90 rows |
| (b) walls off, meet on | `meet_check` | 30 of 30 |
| | its negative control (unbreakable buildings; the crossing buildings out of the index, no send mark) | caught: 8 rows and 4 |
| | the reused-state row against a copy with `meetOn` set late, as main does | fails, as it should (6 rows) |
| (c) | `walls_check` and `juggle_check`, each with its negative control; the director's `walls_check` on main's data | all pass |
| (d) Orb's state with the meet row, walls off | every Orb's-state CI job, and the director's `walls_check` | 97 jobs; 4 red, all explained (below) |
| (e) sim time a tick in a Pile-On, bigger index | same seeds, today against the park | **not answered:** the timings are void (PC 88 to 100% busy) |

**The four red jobs in (d):**

- The director's batch: two of its checks were killed by the runner's time limit while waiting in line. Both pass on their own (`arrive_check`, `driver_check`). Its third red is the walls check below.
- `mode_test`: the engine crashed when the PC ran short of memory. Run again: 55 checks, 0 failed.
- The director's `walls_check`: today's game has 9 red rows in Orb's state, the park the same 9 and 2 more (W11's "walls off" controls, which leave the meet on). Encounter's `docs/director/pending/walls-check-meet/walls-check-meet.patch` sets the meet in every row and **lands with this park**; Encounter reports 0 of 48 failed with it and these patches (their run).

**(e):** building hits and houses down are the same today and with the park on all four seeds. The park ends a match with 36 to 55 more buildings in the index (the ones across the line). What that costs per tick still needs one reading on a quiet PC.

**For Netcode:** `NetTrial.pileOnSetup` turns the walls on, so a walls-off rollback run must set `"walls": false` in its setup.
