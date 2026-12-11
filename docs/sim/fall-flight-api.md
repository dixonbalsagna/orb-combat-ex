# Fall flight: a felled body flies on outside its place (GB-019)

Simulation, 2026-12-11. Game Design's ruling: `docs/design/rulings-2026-12-11.md` section 2, GB-019. The switch is `data/fight/horde.json` `flight.enabled`, off on main. A setup can also turn it on with `"hordeFlight": true`, and only a horde match reads it.

## The choice: flight slots, not a separate flier

A felled body moves into a **flight slot**: a sixth to ninth fighter slot after the five, with `flight.perSeat` (2) per seat. It keeps being the same `Fighter` object. Only its slot number changes.

**Why not a separate flier outside the fighters:**
- About 340 places in `sim/` loop over `S.fighters` or find a body's slot number with `S.fighters.find`. Among them:
  - the launch and landing code;
  - World's building hits;
  - the per-tick passes (brake, flee, flight, kick, collateral);
  - every event's actor.
- Today's launched pack body is in that list, so each of those places already handles it. A flier outside the list would need each one taught by hand, across six owners. Any place that was missed would change the flight quietly.
- A flight slot keeps all of them as they are. That's why the check finds the flight unchanged byte for byte.

**What it costs:**
- A Pile-On with the switch on has 9 fighter slots, not 5. A free flight slot is an away body, parked straight up and not stepped, like a place waiting to refill.
- Code that walks the places as `range(SimHorde.seats, S.fighters.size())` must stop at `SimHorde.placeEnd()` instead (Encounter's wiring, below).
- Views see bodies at slots 5 to 8.

## API (`sim/core/horde.gd`)

| Call | What it does |
| :--- | :--- |
| `SimHorde.carry(S, k, s) -> int` | The sent body (phase 6: a launch, or a medium's 1 bh send) in place `k`, felled by seat `s`, moves to a free flight slot of seat `s`. It returns that slot, or -1 with nothing changed: the switch off, `k` not a place, the body not sent, or both of the seat's slots busy (the body then keeps its place until it lands). Call it on the fall's tick, after `DirHorde._fell`'s own work. It sends cue `horde_carry`: actor = the flight slot, text = the place it left, source = its kind. |
| `SimHorde.placeEnd()` | The slot after the last place (5). Flight slots start here. |
| `SimHorde.isFlight(k)` | True for a flight slot. |
| `SimHorde.flights(S)` | This match's number of flight slots (4 on, 0 off). |
| `S.fallOn` | The match's copy of the switch. |

**What the carry moves with the body:**
- **The marks:** the body's own entry, and a seat fighting it.
- **The shots:** owner, target, spared slot and passed bits.
- **This tick's events:** actor, attacker, victim, target and owner, so the launch and fall events of the fall's tick name the flight slot.

Each slot keeps its key ("p3" is always slot 2). Seat `s`'s flight slots are `placeEnd() + s * perSeat` and the next one.

## Encounter's wiring (on top of this park)

1. In `DirHorde._fell`, for a medium or heavy fall by seat A: call `SimHorde.carry(S, k, S.fighters.find(A))`. If it returns 0 or more, set `S.fighters[k].hd.t = S.tick + respawn.ticks`, so place `k` refills 2 ticks later.
2. **The landing stays the one it had.** In a flight slot, the existing branch of `DirHorde.tick` (a sent body that is no longer launched and has no rush) parks the body away with no refill: no `hd.t`. The slot is then free.
3. Stop the walks over the places at `SimHorde.placeEnd()` (`range(SimHorde.seats, S.fighters.size())` in `_run`, `_markFor`, `_seats`, `_pick` and the rest). The main loop of `DirHorde.tick` keeps walking every slot, so the landing branch runs for flight slots.
4. **Counting is Encounter's call:** whether a body in a flight slot counts toward its mark's pack, the wave's `up`, and so on. Its phase is 6 throughout, as in its place.

## For the views (Rendering, Camera, Animation, UI, Audio, VFX)

- With the switch on, `S.fighters` has 9 entries, and event actors run up to 8. A free flight slot is away (`f.out`), like an away place.
- **Cue `horde_carry`:** the body that was in slot `text` is now in slot `actor`, in the middle of its flight. The picture must stay today's launched body. Hand that slot's view state (pose, spin, trail, the eased position) to the new slot. The place's slot now holds an away body until its refill arrives.

## The check

`sim/core/tools/fall_flight_check.gd`. The plain run is CI's; `--full` is the record run; `--negative-control` is the failure test. Its rows are listed in the file's header.
