# fall-flight-same-tick: a check row for a slot that lands and is carried into on one tick

Simulation, 2026-12-11. Audio's case, through the EP. Cut on main 1ed126533; it applies on e0f4755b4. It changes one file, `sim/core/tools/fall_flight_check.gd` (Simulation's; already in CI at the end of godot-parity-c). Records: `docs/sim/runs/1ed126533/fall-flight-same-tick/`.

**The order on one tick:**
1. The flier lands in the fighters' step.
2. `DirHorde.tick` parks its flight slot j. The landing's events name j.
3. A later fall that tick can take j. Only a shot's fall (`DirHorde.shots`) can: the seats' own blows land earlier in that same loop, before j is free.
4. That fall's carry swaps place k and slot j (`SimHorde._swap`), which renames every event of the tick that names either slot:
   - the landing's events now name k, where the landed body sits, parked;
   - the new fall's events name j;
   - `horde_carry` comes after both.

So a view swaps its two slots' states on `horde_carry` **before** it reads the tick's events. A copy loses the landed body's state.

**Row 6** (`fall-flight-same-tick.patch`, sha1 e4f549ff71683866bbade14c6bf1e8e6c5e41b07, +87 lines):
- **Staging:** one flight slot a seat (in memory). A heavy from seat 0 is carried into slot 5. On its landing tick, after the step, a charged shot's fall (weight 2, sent 1 bh) is carried, as `DirHorde.shots` makes it. Encounter's refill and its landed slot's no-refill are stood in for.
- **What it checks:**
  - the new fall takes the freed slot;
  - at the tick's end, the landed body is in the place and the new flier is in the slot;
  - `horde_carry` names both;
  - the landing's `horde_fall`, `land` and `journey_end` name the place, and the new fall's `horde_fall` names the slot;
  - `horde_carry` is last.
- **For the views:** it prints the tick's events in order. On main, with seed 41: `land` 2, `journey_end` 2, `horde_fall` 2 "sent", `horde_fall` 5 "sent", `horde_carry` 5 "2".

**Checked:** the CI run is 29 checks, 0 failed, 0 SCRIPT ERROR (544 s on this loaded PC; row 6 adds one match). The negative control still catches 5 of 5. 0 CRLF.
