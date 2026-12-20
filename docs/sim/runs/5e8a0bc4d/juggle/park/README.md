# juggle: the pack's juggle, the core's side (Simulation, 2026-12-20)

EP's brief of 20 December; Game Design's `docs/design/rulings-2026-12-20.md` section 2 (and the 1,500-line answer committed the same day). The design is in `docs/architecture/juggle.md` (in the patch). Cut on 5e8a0bc4d. The gates ran on f7982a64e, where sim/core is the same code (only mathx.gd's jlerp came in between), with a last read on 5e8a0bc4d. Gates: `docs/sim/runs/5e8a0bc4d/juggle/gates.txt`. The draft Encounter built against (71a1b92e) has the same code; only the data file's and the schema's context moved, for Encounter's slice A.

## The patches

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `juggle.patch` | 9b7900d5 | `sim/core/juggle.gd` (new); `sim/core/tools/juggle_check.gd` (new); `sim/core/` `state.gd`, `sim.gd`, `fighter.gd`, `horde.gd`, `hash.gd`, `replay.gd`; `data/fight/horde.json` (`juggle`, `flight.perSeatJuggle`); `docs/architecture/juggle.md` (new) | Simulation's |
| `grant-tools.patch` | 645729eb | `tools/schemas/fight-horde.schema.json`: the `juggle` block's core keys and `flight.perSeatJuggle`; `.github/workflows/ci.yml`: the juggle check and its negative control after fall flight (godot-parity-c), and the check in Orb's state (orb-state-b) | **Tools' (a grant).** The schema is closed. Encounter's own juggle keys join the block with their own grant |

Both apply with `git apply` on 5e8a0bc4d. 0 CR bytes.

## The API, for Encounter

**The switch.** `S.jugOn`, from `horde.json` `juggle.enabled` or a horde match's setup `"juggle"`. The core and the director read this one value. Off: `send` and `slam` refuse, nothing more is hashed, and a match is the same to the bit.

**The calls.**
- `SimJuggle.send(S, f, vx, vy, vz = 0.0, o = {}) -> bool`: a send or a catch.
  - f flies an arc from where it is, at (vx, vy) real units a second; vz is the 20° cone's depth part, used with depth on. The hang starts again.
  - `o.bounce` (units) makes the first landing hop that far along its way, once: Encounter's 1.5 bh is 112.5.
  - False for a seat, a body that's out, or with the switch off.
  - Encounter applies its own rules before calling: the 0.85 of the last send, no rise after a rise, the cap, the ground window.
- `SimJuggle.catch(S, f, vx, vy, vz = 0.0)`: the same call.
- `SimJuggle.hop(S, f, units, way = 0.0) -> bool`: the send for a 45-degree hop of that length on level ground. Way is 1 or -1; 0 means the way it last flew. GD's ground window bounces it 0.5 bh, which is 37.5.
- `SimJuggle.slam(S, f, by) -> bool`: straight down at 2,000 a second to the ground or a roof, however high. On the ground it digs a crater by `by`'s tier, with `by` as the crater's cause; on a roof, none in the first cut. Then it lies there. False for a body that isn't juggled.

**The phases** (`f.jug.phase`, constants on SimJuggle):
- `AIR` 1: flying its arc.
- `GROUND` 2: lying still where it landed, live and hittable.
- `SLAM` 3: being driven down.
- `SLAMMED` 4: lying in its crater.

`f.jug` is null until a body's first send.

**Readable fields.**
- `sends`: sends and catches.
- `lands`: every landing since the first send, a bounce's and a slam's included.
- `landT`: the tick of the last landing.
- `rebounds`: in a row since the last send.
- `left`: live ticks to the arc's landing, read at the send.
- `k`: the pace.
- `way`.
- The arc: `x0`, `y0`, `z0`, `vx`, `vy`, `vz`, `tau`, `g`.

**Encounter's three asks** (EP, 20 December):
1. **Constants.** As above: `SimJuggle.AIR`, `GROUND`, `SLAM`, `SLAMMED`.
2. **State.** A juggled body is in state `"juggled"` in every phase, not `"free"`. The free branch would run its own movement and floor on it, against the arc.
   - Lunges and `_choose` accept `"juggled"`. Skip `SLAM` and `SLAMMED` if a slam is to stay final.
   - `SimDamage.hit` doesn't change a juggled body's state (it only frees a charging one), so a hit doesn't end the juggle. Encounter's catch is the send after the hit.
   - Don't give a juggled body a rush of its own. A send clears one, but a rush set later moves it against its arc.
3. **Walls.** The core's depth contact skips a juggled body, as it skips a launched one. Its own sweep meets the buildings: faces and roofs. It never ends a tick inside one.
   - DirWalls.tick should skip it while `f.state == "juggled"`, in every phase.
   - The walls park's `contactLine` (not landed) moves nothing for a body outside buildings; the same skip goes in when walls lands.

**Landings are polled, not hooked.** A landing happens only in `stepFighter`, before `dirUpdate`, so Encounter sees it on its own tick. A beam or shot after `dirUpdate` can cause a send, but never a landing.

**Down** is Encounter's `_away`, as today. The body goes away, and the pane's fallen picture lies where it landed, with no lying-body slot. The picture must keep the landing's planet point (Rendering's fix).

**The rebound** (`ricochet.json` `line` 1,500, `maxInRow` 2, `minSlope` 30°; `horde.json` `juggle.reboundKeep` 0.6).
- **Below the line** (the arc's real speed, not its paced speed), a body that meets a standing building's face, or ground sloped 30° or more, rebounds mirrored at 0.6. At most 2 come in a row, and a send starts the count again. The next contact is a plain stop: dead at a face and down along it, or a landing on a slope.
- **At or above the line**, a face is a plain stop (GD's answer for juggle sends).
- **A roof.** A body coming down onto a roof lands on it.
- A rebound isn't a blow and costs none of the cap.
- A barred landmark (RL-243) is passed.

**The tumble** (for Animation; nothing in gameplay reads rot or spin).
- Each send sets `f.spin`: the way it flies times 8 to 16 radians a second, by its speed up to 1,800. It's a launch's own 8 to 16, without a draw.
- In the air and in a slam, rot turns by spin. With World's contact model on, spin also halves every `K_HALF`.
- A rebound turns it back at 0.6.
- A plain stop, a landing and the slam's impact end it, and a lying body eases upright, so rot never jumps.
- Animation keeps 0.35 of rot for the pose in the air.

**The hang** (`hangGrav` 0.6, `hangTicks` 40, `paceFloor` 0.25).
- At a send the core reads the arc's landing once.
- Under 40 ticks of real flight, its clock slows so the arc takes 40 ticks, but never below 0.25 of real pace. So 20 real ticks hang 40, and 6 hang 24.
- 40 or more keep real pace.
- It lands where its arc lands.

**The flight slots.** Four a seat with the juggle on (`flight.perSeatJuggle`), so two seats make 13 bodies. Two without, as before. `SimHorde.perSeatOf(S)` is the match's number.

**The hash.** With `S.jugOn`, each body's `f.jug` fields (`SimJuggle.HASHED`), or -1 for none, and the switch itself. Off, nothing.

## Gates

All passed. The record is `docs/sim/runs/5e8a0bc4d/juggle/gates.txt`.

**juggle_check, on the final code** (the two late juggle-only edits, the depth contact's skip and the tumble, made after the other lanes started):
- 0 failed in main's data and in Orb's state, and again on 5e8a0bc4d with Encounter's slice A in.
- Its negative control (no hang) is caught in both states.
- It reads the slots (13 bodies and 9), the hang (40 ticks for a 20-tick arc, landing where the arc lands), the floor, real pace for long sends, the bounce and the hop, the face rebound at 0.6, the plain stops (past the row, at the line), roof landings, the slope rebound, the slam from 900 up with its crater, refusals, two runs of a juggling match to one hash, a rollback mid-juggle and no shared arrays.

**With the juggle off, the hashes are HEAD's:**
- 16 AI matches (duel, planet 7, 2v2 with and without hits across, 2v2 on planet 7, Pile-On with and without the flight slots, Pile-On on planet 7; seeds 4 and 12345), every gameplay hash every 1,200 ticks.
- The same in main's data (no key, and `"juggle": false`) and in Orb's state.
- The same again on 5e8a0bc4d against plain HEAD.

**The rest:**
- parity 90 ok, golden passed;
- determinism, plain and `--intro`;
- replay_xproc (main's data and Orb's state) and its negative control;
- load_split and its negative control (3 of 3);
- fall_flight_check (both states) and its negative control;
- horde_body_check (both states), horde_build_check, Encounter's horde_check (399 checks), horde_sound_check;
- all 32 render gates;
- all 36 of CI's rollback and desync runs.

**The data job** on 5e8a0bc4d with both patches: 43 steps, 0 failed.

## For the landing

- Encounter's slice B reads this API, and lands after or with this park.
- When the walls park lands, `SimFighter.contactLine` gets the same skip for `"juggled"` as `contact` (a line; Simulation's).
