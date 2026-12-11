# fall-flight: a felled body flies on outside its place (GB-019)

Simulation, 2026-12-11. EP brief from Game Design's ruling (`docs/design/rulings-2026-12-11.md` section 2, GB-019). Cut on main 2328eccf1; both patches apply on 625fe3b6e. The switch is `data/fight/horde.json` `flight.enabled`, **off on main**. Encounter wires the refill on top. The API and the wiring are in `docs/sim/fall-flight-api.md` (in the patch). Records: `docs/sim/runs/2328eccf1/fall-flight/`.

## The choice: flight slots past the five, two a seat

A felled body moves to a **flight slot**: slots 5 to 8, two for each seat, for the bodies that seat's blows fell. It stays the same `Fighter` object, stepped by the same code. Only its slot number changes.

**Why not a separate flier:**
- About 340 places in `sim/` loop over `S.fighters` or find a body's slot number. Among them:
  - the launch, the ground contact, the slide and the crater;
  - World's building hits;
  - the per-tick passes (brake, flee, flight, kick, collateral);
  - every event's actor;
  - the swing's wall slam.
- Each of them already handles today's launched pack body, because it's in that list. A flier outside the list would need each one taught by hand, across six owners, and any one missed would change the flight quietly.
- A flight slot keeps them all as they are. The check below finds the flight byte for byte the same.

**What it costs:**
- With the switch on, a Pile-On has 9 fighter slots, not 5. A free flight slot is an away body, parked and not stepped, like a place waiting to refill.
- Encounter's place loops must stop at `SimHorde.placeEnd()`.
- The views see slots up to 8, plus a carry cue.

## The parts

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `fall-flight.patch` | Simulation | `sim/core/horde.gd` (`carry`, `_swap`, the flight slots, `placeEnd`, `isFlight`, `flights`, `flightsFor`); `sim/core/state.gd` (`S.fallOn`); `sim/core/sim.gd` (the slots and the switch); `sim/core/roster.gd` (`slotsOk`'s room for them); `data/fight/horde.json` (`flight` {enabled false, perSeat 2}, by `energyOnFall`); `docs/sim/fall-flight-api.md`; NEW `sim/core/tools/fall_flight_check.gd` (+ .uid uid://c6d3m16py4oyr) | 375c52e308b565eaa26c05397abfbd2e650a12ef |
| `grant-tools-fall-flight.patch` | **Tools** | `tools/schemas/fight-horde.schema.json`: a `flight` block, closed and not required (the self-test's virtual horde.json has none). `.github/workflows/ci.yml`: the check and its negative control, after the horde body step | fc60403572bb9ea7a7a2e62358d5c2e9d26cc799 |

**Landing order:**
- **With Encounter's roof-send-horde:** both orders apply. Mine sits by `energyOnFall` in the data and the schema, clear of their `roof` block by `respawn`.
- **With my roof-start-setup:** both orders apply.

All of these were checked with `git apply`.

## The check (`sim/core/tools/fall_flight_check.gd`)

| Row | What it proves | Full run (ff3) |
| :--- | :--- | :--- |
| 1 off | The data's switch off: 5 slots, and carry refuses. On: 4 flight slots, away, parked, each with its own key. A match that isn't a horde gets none | ok |
| 2 idle | A run with idle flight slots, its slots taken out, hashes as the same run without them every tick, with the same events | 2 seeds, 2,400 ticks, 36 heavy falls each: the same every tick |
| 3 the flight | The same match twice, one carrying a felled body at its fall and one leaving it in place. From the fall to the landing, every tick: the flier field for field, the ground with its craters, the buildings and trees, and the flight's events (the flier's slot read as its place). The whole match is read too | 27 heavies (3 openings × 3 falls × main's data, Orb's trial switches with the kept target, and World's roof send from its town start) plus a medium: all the same. The whole match byte for byte to the landing in 26 of 27 (below) |
| 4 a seat's two | Three heavies from seat 0 at once take its two slots (5, 6), and the third keeps its place. Seat 1's slots stay free. A landed flier's slot is away again and takes the next fall. Refusals: a seat, a flight slot, a body not sent, a slot that isn't a seat | ok |
| 5 determinism | A carried run played twice hashes the same every tick (1,800 ticks: 36 falls, 19 refused a slot) | ok |
| negative control | Row 3 with the flier nudged at the carry: every flight differs | 5 of 5 caught |

**On the combined tree** (with Encounter's roof-send-horde and my roof-start-setup): the full run passes, and two ROOF SMASH flights were carried byte for byte, one through a house. Encounter's horde_check reads 237 of 237 there.

**The one whole-match parting:**
- At touch 0, a carried UPPERCUT's crater (radius 245) is read by the pack bodies in places 3 and 4 one tick later than in place.
- The flier now steps last, in slot 5. In its place it stepped in slot 2, before them.
- Slot order already decides this today: a flier from place 4 would leave places 2 and 3 a tick behind its crater.
- The flight, the crater and its events are identical.

**Row 3 holds the refills** in both matches once the carry is made: the carried match's free place would otherwise refill while the body flies.

**Run time on this loaded PC:**
- CI run: 460 s.
- Negative control: 111 s.
- `--full`: 1,780 s (the record run, not for CI).

## Gates on the fall-flight tree (switch off on main)

- **Horde checks:**
  - Encounter's horde_check: 229 of 229;
  - horde_lone_check, horde_body_check, horde_build_check (+ negative control), the jump row (+ negative control): all pass;
  - horde_sound_check: passes.
- **load_split:** ok; its negative control catches 3 of 3 breaks.
- **Parity:** passed.
- **Tools' checks:** check-workflows, -paths, -shell, ci-budgets, lint-determinism, lint-godot-launch and the fighter-specific ratchet are ok. The two-fighter ratchet reads 334, as on main.
- **validate:** 0 errors; its self-test passes 10,535 of 10,535.
- **No SCRIPT ERROR in any run.**

## Golden

The fight golden doesn't move: the cold run on the fall-flight tree is main's file byte for byte, sha256 ad8cf006c21b0573608e8da25e6afe4ebbb32a7994b8c583f243d69323b4554c.

There's no horde golden on main to certify; horde_check reads its runs' determinism instead. With the switch on, a horde match's hash differs from today's by construction, because four more bodies are hashed.

## For the other owners (NEEDS FROM EP)

- **Encounter:** the wiring in `docs/sim/fall-flight-api.md`. Until it lands the switch stays off: on without it, a landed flight slot would refill as a place.
  1. In `_fell`, call `carry` for a medium or heavy fall, and set the place's refill (`hd.t`, respawn.ticks).
  2. A landed flight slot parks with no refill.
  3. The place loops stop at `placeEnd()`.
  4. Decide whether a flier counts toward its mark's pack.
- **Rendering, Animation, Camera, VFX, UI, Audio:** with the switch on, a match has 9 slots and event actors up to 8.
  - Cue `horde_carry` (actor = the new slot, text = the old one) moves a body mid-flight. Its view must go with it (pose, spin, trail, eased position), so the picture is today's launched body.
  - Camera's pack framing and pile-on-calm walk the places: stop at `placeEnd()`, or treat a flight slot as the launched body it is.
- **Tools:** the grant above. The two steps add about 4 minutes to godot-sim-b on CI (measured 460 + 111 s here under load). Tools may want them in another job.
- **Performance:** read the cost on the Pile-On drops with the switch on: 4 more `Fighter` records in every snapshot and hash, and loops over 9 slots.
