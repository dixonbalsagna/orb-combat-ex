# tick-cuts: two exact cuts in the dense-city Pile-On tick (Simulation, 2026-12-22)

The profile and the reasons are in `docs/sim/pileon-tick-profile.md`. These are its two parked cuts. **They are exact: every hash, trace and match is the same as main's.** They were gated on main 87d913a1b and apply on 99156ece8 (the only change since in these paths is Encounter's T44 fix to `horde_check.gd`); gates are in `docs/sim/runs/87d913a1b/tick-cuts/gates.txt`.

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `grant-encounter-bases.patch` | 0511fa83 | 25 files in `sim/director/` | **Encounter's (a grant)** |
| `tick-hold.patch` | 1931f6b8 | `sim/core/fighter.gd` | Simulation's |

Both apply with `git apply`; 0 CR bytes.

- **grant-encounter-bases:** 28 slot bases of the director's chain (`return DirX._b() + DirX.N`, up to 25 calls deep on every read) keep their value once. It's the form 8 bases already use (`DirChase._base`: "a constant: the chain is walked once"). The values are the same constants. It cuts about 16% of the tick and nearly all of what an away body costs (about 70 µs a tick each).
- **tick-hold:** a free body's step reads `SimDir.holdMove` once and hands it to `SimFighter.flightSpeed`, which takes it as an optional `held`; its other callers are unchanged. Before, it was read in `flightSpeed` and again for the kick's steer, on the same tick, with nothing between.

## Gates

All passed; the record is `docs/sim/runs/87d913a1b/tick-cuts/gates.txt`.

- **The same to the bit:**
  - the hash trace (301 gameplay lines) and the city swings (241), in main's data and in Orb's state;
  - 13 AI matches;
  - parity 90 ok with golden passed;
  - determinism, plain and `--intro`;
  - replay_xproc in both states, and its negative control;
  - load_split and its negative control.
- **CI's godot-sim and godot-horde jobs:**
  - every step, plus the 54 input tests;
  - horde_check in Orb's state with `--trial` (all rows, which CI splits across three jobs): all pass but T44's two-seat run, which fails the same way on main at that base (`bo_t44`) and which Encounter has since fixed (bfa6a8af5, CI green).
- **The clean timing** (no timers, Orb's state, run alone) is owed. The first reading was void: the machine was saturated by other sessions. A rerun waits for a quiet window.

## Not parked: the beam trial's switches (Encounter's design)

`DirBeamSpace.on()` and `planted()` cost 14 and 20 µs a call because they re-read nested data every time. Every free body's step asks twice through `holdMove`, once with this park. Reading them once in scratch cut about 12% more. An exact cache must key on:
- the data `DirInterrupt.data()` and `DirData` hold;
- `DirData.templatesProfile`;
- the five tool overrides (beam space, move and aim; the front; the stick);
- the grab-charge override;
- the player's right-stick setting.

That's the keyed form `DirData.perfectBlock` uses. Encounter's to cut.
