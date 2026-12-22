# swing-sweep: the walls' swing no longer freezes the game when players are far apart (Simulation, 2026-12-21)

**The fault (Performance, 2026-12-21):** with the walls on, `SimSwing.clearAngle` tested every candidate building on every step of the turn (up to 720). With the players far apart that is millions of tests: about 1.2 s at 10,000 units apart, 25 s at 40,000 (read on a busy PC). It is off on main with the walls; the walls must not go on without this.

## The fix

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `swing-sweep.patch` | b21449dd | `sim/core/swing.gd`, `sim/core/tools/walls_check.gd`, `docs/architecture/walls.md` | Simulation's |

`_sweepSteps` gives each candidate building only the steps of the turn that can reach it, so **the angle is the whole walk's to the bit**:
- The turn is a rigid turn about the pivot's planet point, so a body keeps its angle from the pivot and moves round it.
- A body can be inside a building only within M of it (the strip test needs |dx| ≤ hd + rx and |dz| ≤ hd + rz, and the sphere's distance is never more than the strip's; a column is added for rounding).
- So a building off the body's ring round the pivot is never tested, and one on it only on the steps whose bearing from the pivot is within the spherical triangle's half angle of its own. Near the pivot, where bearings mean nothing, the ring test alone decides.
- A shorter arena than the planet would alias strip x, so there the old walk runs; every size in `sizes.json` closes the circle.
- No state, no data, no hashed field. With the walls off, `clearAngle` isn't called.

## The rows (walls_check, CI's godot-sim, with its --negative-control)

- **The same angle:** 124 random questions (bodies round a building and its partner 100 to half the line away, a pivot on a body, midway or anywhere, 1 to 180 degrees, both ways, planets 7 and 12, the line turned now and then) against the old walk (`SimSwing.sweepWhole`, kept as the oracle). `--sweep=N` asks for more.
- **The work at the widest:** a duel, Pile-On, the LAN's 2v2 and a big planet, the two half the line apart, both ways from a body and midway, half a turn: at most 40,000 building tests in one call.
- **The juggle rows** now set `S.meetOn` false: with the meet on (as Orb's build may turn it), the send before them takes from the building they stand on, and the second row's body no longer starts inside it. The same kind of fix as `juggle_check`'s.
- **Negative control:** with a building's reach taken away (`SimSwing.sweepBlind`) the random row must differ.

## Gates

All passed. The record is `docs/sim/runs/b47d5bd9/swing-sweep/gates.txt` (scripts beside it). **It applies on main at 6757542b3**, alone or with World's `fall-rubble-r` (the parity run carried both).

- **The same angle:** 0 of 124 random cases differ from the whole walk, 49 of them cut short by a building, in main's data and in Orb's state with the walls and meet rows.
- **Negative control:** with the reach taken away, 49 of 120 cases differ and the row fails, as it must.
- **The work at the widest:** 27 to 1,118 building tests in one call. The longest call read 36 to 174 ms on a loaded PC; before, the same calls took seconds (Performance's counts).
- **Walls on, a playing match:** the hash trace in Orb's state with the rows is the same with and without the patch, 300 of 300 lines (its `pile` case is idle for the players: a computer seat presses nothing in Pile-On; the other four are fights).
- **Parity** 90 ok, golden passed (with World's two patches). `rings_check` and its negative control, `places_check`, `pose_index_check` and its control, the director's `walls_check` (main's data) all pass. The CI data and sim jobs: 46 of 46.

## Found while gating (not this park's)

In Orb's state with the walls and meet rows, the director's `walls_check` fails 9 rows (W7, W9 to W14), with and without this patch, the same values. They expect the meet-off send; Encounter has them. CI's orb-state job 3 runs it (the director checks' `keep` plan).
