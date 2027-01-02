# The pack's juggle, the core's side

Simulation, 2026-12-20. Game Design's `docs/design/rulings-2026-12-20.md` section 2 (and section 6's owners). Code: `sim/core/juggle.gd` (SimJuggle), with hooks in `state.gd`, `fighter.gd`, `horde.gd`, `hash.gd`, `sim.gd` and `replay.gd`. Data: `data/fight/horde.json` `juggle` and `flight.perSeatJuggle`. Check: `sim/core/tools/juggle_check.gd`.

The director (Encounter's DirHorde) decides every send, catch, bounce, slam and when a body is down. The core flies the body. Nothing here starts a juggle by itself, draws from `S.rng` or names a director class.

## The switch

`horde.json` `juggle.enabled` (off), or a horde match's setup `"juggle"`, gives `S.jugOn`. Off: send and slam refuse, no body is ever `"juggled"`, nothing more is hashed, the flight slots stay at `flight.perSeat`, and a match is the same to the bit.

## The calls

| Call | What it does |
| :--- | :--- |
| `SimJuggle.send(S, f, vx, vy, vz = 0, o = {})` | A send or a catch: f flies an arc from where it is, and the hang starts again. `o.bounce` (units) makes its first landing hop that far along its way, once. False for a seat, a body that's out, or with the switch off |
| `SimJuggle.catch(S, f, vx, vy, vz = 0)` | The same call, by its other name |
| `SimJuggle.hop(S, f, units, way = 0)` | The send for a 45-degree hop of that length on level ground along `way` (1 or -1; 0: the way it last flew). GD's ground window bounces it 0.5 bh |
| `SimJuggle.slam(S, f, by)` | Straight down at `slam.speed` to the ground or a roof, however high. On the ground it digs a crater by `by`'s tier (`by` is the crater's cause), then lies there |

The director applies its own rules before calling: the 0.85 of the last send, no rise after a rise, the cap, the ground window, and the 20-degree cone (`vz` is its depth part, read with depth on).

## The body

A juggled body is in state `"juggled"`, stepped by `SimJuggle.step` from `SimFighter.stepFighter`. Its record `f.jug` (`SimState.JugState`) is null until its first send. Phases (and `NONE`, 0: never juggled, or taken out of it):

- **AIR.** An arc with no drag, under `hangGrav` (0.6) of the launched step's gravity (1,000). Position and speed are a closed form of the arc's start and its own clock `tau`.
- **GROUND.** It lies still where it landed, on the ground or roof under it, live and hittable. It stays there until the director sends it again or puts it down (its `_away`, as today).
- **SLAM.** Driven straight down.
- **SLAMMED.** It lies in its crater until the director puts it down.

Readable fields:
- `phase`;
- `sends` (sends and catches);
- `lands` (every landing since its first send, a bounce's and a slam's included);
- `landT` (the tick of the last);
- `rebounds` (in a row since the last send);
- `left` (live ticks to the arc's landing, read at the send);
- `k` (the pace);
- the arc's start and velocity;
- `way` (the way it last flew).

The view gets cues: `juggle_send`, `juggle_rebound` (`face`, `slope` or `stop`), `juggle_land` (`bounce`, `lie` or `slam`) and `juggle_slam`.

## The tumble

rot and spin are Animation's. Nothing in gameplay reads them, and they aren't in the gameplay hash.

- Each send sets `f.spin`: the way the body flies times `SPIN_LO` (8) to `SPIN_HI` (16) radians a second, by its speed up to `SPIN_AT` (400, about the top of the juggle's sends: Combat's 150 to 400). That's a launch's 8 to 16, by speed instead of a draw.
- In the air and in a slam, rot turns by spin (`SimFighter.spin`, `SPIN_AIR`). With World's contact model on, spin also halves every `K_HALF`.
- A rebound turns the tumble back at `reboundKeep`.
- A plain stop, a landing and the slam's impact end it.
- A lying body eases upright (`SPIN_FREE`), so rot never jumps.

Animation keeps 0.35 of rot for the pose in the air.

## The hang

At a send the core reads the arc's landing once: real ticks until it meets the ground, a roof under it or the water, at most 600. If that's under `hangTicks` (40), the arc's clock runs slower, at n / 40 of real pace, so it takes 40 ticks; but never below `paceFloor` (0.25) of real pace. So a send that would land in 20 ticks hangs 40, one that would land in 6 hangs 24, and one with 40 or more keeps real pace. The pace changes time, never the path: it lands where its arc lands. A rebound or a plain stop keeps the send's pace; a bounce's hop is a fresh hang.

**A fast send is never slowed, with the body hit on** (Game Design, 27 December: `rulings-2026-12-20.md` section 2, "Into the pack"). A send whose own speed is `fullPaceFrom` (900) or more flies at its real pace, onto a roof or anywhere else: it's a projectile, so the speed you see is the speed that bowls. The row is beside `hangTicks` and is read only when `S.bodyHitOn`; with the body hit off, a match is as before to the bit. A juggle's own blows send at under 400 and are slowed as ever. A body hit redraws an arc at the pace it already had.

That reading walks the arc a tick at a time. The roofs each step is tested against come from a short list, rebuilt every 32 steps (`_under`): the standing buildings the arc can be over in those steps. The height test is `standingAt`'s own, so the answer is the one testing every building near gives, to the bit (`juggle_check`, the forecast rows). Testing every building near at every step cost up to 17 ms a send in a town.

## When the hang is spent, and the landing's backstop

Encounter's slice B found these (2026-12-20). After two hops and both rebounds, a body flew out over ground falling faster than its paced arc and didn't land for hundreds of ticks.

- **The spent hang.** The hang's pace is set at a send, for the arc's forecast landing. A rebound or a plain stop keeps that pace on a new path, which may be much longer: off a cliff's edge, say. Once the forecast landing has passed (`left` is 0) and the body is still in the air, it falls on at real pace. The path is the same, only the clock changes. So the slowed float never outlasts its forecast.
- **The backstop.** A descending arc within `LAND_EPS` (2 units) of its surface lands. An arc that grazes a falling slope lands at most a tick early.
- **A juggle another system ends.** A body whose state is no longer `"juggled"` (a planner's launch, a drop, a reset) has its juggle closed when it's next stepped: `phase` becomes `NONE` (0) and `left` 0, so `f.jug.phase` is never stale.
- **No rush.** A rush set on a juggled body is dropped by its step. Its arc is its motion.

## Off the walls

The line, the row and the least slope are `ricochet.json`'s: `line` 1,500, `maxInRow` 2, `minSlope` 30°. They're read whatever its glance switch says, and the file joins the replay's data hash with the juggle on.

- **A face.** Each tick sweeps the body's path against the standing buildings near it (`WorldStructures.sweep`, the body's box from `WorldLanes.body()`).
  - Below the line, with the row not full, it rebounds: mirrored about the face's normal at `reboundKeep` (0.6).
  - Otherwise it's a plain stop: dead at the face, then down along it.
  - The line is the arc's real speed, not its paced speed.
  - A barred landmark (RL-243) is passed, as a launch passes it.
- **A roof.** A body coming down onto a roof lands on it.
- **The ground before a face.** A tick's path that dips under the ground just as it reaches a face lands at the face's foot, on the ground there. It never ends a tick under its floor (Animation's find, 2026-12-21).
- **A slope.** Ground sloped `minSlope` or more under a body coming down below the line rebounds it, mirrored about the ground's normal at `reboundKeep`. Flatter ground, a roof or the water is a landing.

A rebound isn't a blow. A send starts the row again.

## The flight slots

With the juggle on, a seat has `flight.perSeatJuggle` (4) flight slots, so two seats make 13 bodies in all. Without it, a seat has `flight.perSeat` (2), as before. `SimHorde.perSeatOf(S)` is the match's number, and `carry` reads it.

## The state and the other steps

A juggled body's state is `"juggled"` in every phase, so the free branch's movement and floor never run on it. The director's lunges and picks accept it.

With depth on, the core's depth contact (`SimFighter.contact`) skips a juggled body, as it skips a launched one: its own sweep meets the buildings. Its depth is clamped to the band as a launched body's is (`stepDepth`).

`SimDamage.hit` doesn't change a juggled body's state, so a hit doesn't end a juggle. The director's catch is the send after it.

## Hash and snapshots

With `S.jugOn`, each body's `f.jug` fields are hashed (`SimJuggle.HASHED`), or -1 for none, and the switch is added to the run's values. Off, nothing is added. A JugState is copied by the snapshot like any record.

## Not here

- The director's side (Encounter):
  - the break, the window, the decay, the cap;
  - the no-rise-after-rise rule, the ground window and down;
  - carrying a broken body into a flight slot.
- At or above the line, a juggled body meeting a face is a plain stop. The glance and the ladder are a launched body's (Game Design's question).
- No crater for a slam onto a roof in the first cut.
- Bodies hitting bodies (rulings 2026-12-19 section 9.7, its own piece).
