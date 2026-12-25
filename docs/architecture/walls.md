# Walls: buildings collide, the core's part (ADR 0015)

Simulation, 2026-12-19. Game Design's `docs/design/rulings-2026-12-19.md`; the EP's brief of 19 December (the first playable cut). Off is today's game, to the bit.

## The switch

- `data/combat/depth.json` `"walls"` (true or false, off on main). A match's setup may set its own (`"walls": true`), as `"depth"` does.
- `SimCore` copies it into `S.wallsOn` at the head of a match, before the world is made, because the buildings' index reads it (below).
- The director reads `S.wallsOn` from the state. Nothing in sim/core names a director class (load_split).
- With it on, depth.json is in a replay's data hash (`SimReplay.dataHash`), so in the LAN handshake's too.
- The state hash takes `S.wallsOn` and a waiting swing's minimum only while it's on, so a match with it off hashes as before.

## The contact at the line (`SimFighter.contactLine`)

depth.md §2's contact, run with depth off at the line's own depth (`f.z`, 0 with depth off), for every body: players, partners, the computer and the pack. It's skipped for:
- a body in a rush (attacks arc over: Encounter's);
- a body in flight (the brunt's power ladder, unchanged);
- a body that's down;
- a juggled body (the pack's juggle, `sim/core/juggle.gd`): the juggle meets buildings by its own contact (`SimJuggle._walls`: a rebound off a face, a plain stop, a landing on a roof), so a juggled send never meets two.

| Case | What happens |
| :--- | :--- |
| A side face (an end, or a turned footprint's side where the line meets it) | The part of his step along the line stops a skin short of it. The part up or down goes on: he slides up or down the wall, and goes over by flying up. His velocity into the face ends |
| A roof | He stands on it. A body that lies down on a roof stays on it (`standingAt`, depth on or off with the walls) |
| The underside | He stays where they met |
| Starting inside a building | It is no wall to him: he walks or flies through it any way, and it is a wall again once he is clear (the way out, below) |
| His own movement | Never breaks a building |

`SimFighter.stepTo`, the director's closing step, stays a plain move with depth off: attacks aren't stopped by a building.

## The way out of a building (`SimFighter.wayOut`; the EP's rule, 2026-12-25)

A body can end up inside one: a knock that leaves it there, a swing, a rush that ends in one. It must get out with no visible jump and no lasting hide.

- **At once:** it may walk or fly out in any direction.
- **The count:** `f.wallIn` is 0 clear of buildings, else 1 and the live ticks it has been inside and able to move: free or charging, not stunned, no swing easing it out. Launched, down and juggled bodies are forgotten, so the count starts again once they recover.
- **After `wayOut.afterTicks` (60, about a second):**
  - while it holds its way out (a side along the line, or up to the roof), it keeps full control, topped up to the walk-out's pace (`bhPerSec` 2);
  - it may turn back `turns` (1) times;
  - otherwise (no stick, a stick down, a turn too many, or a held way that runs into another building or off an edge) it is walked the nearest open way at that pace.
- **Never through a second building, never off an edge** (ground falling more than `dropBh` 1 under a body near the ground). The roof is always a way.
- **A walk-out only moves him:** a charge goes on through it.
- **A walk-out's own stick counts as turns:** the pull records the side it takes, so letting go and pushing back the other way is a turn. That closes "wiggle to stay in".
- **A lunge that starts inside** doesn't arc over the building it starts in (`DirWalls.need`, Encounter's), so it doesn't jump to the roof.
- **The arc's climb** (`DirWalls._over`, Encounter's): `walls.riseBh` a tick at most, the body kept just short of the face until it is high enough, so a house right where a rush begins doesn't stand it on the roof in one tick. Past the rush's end the arc stays at the end's height. A bowed rush or a loop takes the height at once.
- **A placement** (a locked body put inside by an exchange, not already inside) is still put out on the same tick (`DirWalls.tick` with `SimFighter.lineWayOut`, Encounter's).
- The state is three ints on the fighter, hashed only while `wallIn` is above 0; Netcode's `desync.gd` lists them.

Numbers: `data/combat/depth.json` `wayOut`.

## The turn up a wall (`SimFighter.wallTurn`; the EP's rule, 2026-12-25)

A flight or a dash is never stopped dead by a wall: it turns up the face and over. A walk still stops. A switch under the walls': `data/combat/depth.json` `wayOver.enabled` (off on main), or a setup's `"wayOver"`; `S.wayOverOn` needs `S.wallsOn`. Off, the walls are as above.

- **Who:** a body in free flight that a player drives. Not the computer's fighters or the pack (their director's `DirWalls.steer` already climbs, with `clearBh` to spare over the roof), not a rush (attacks already arc over), not a body sent or thrown, not with depth on.
- **A walk** is feet within half a body of the floor with the dash not held. Anything else is flying.
- **The head start:** it begins `leadTicks` of travel before the face and the velocity comes round as the face nears, `ease` a tick. A low house is cleared short of its face; a tower is run up.
- **It never starts early past anyone** who is ahead, nearer than the look-ahead and level with the body, so a dash at someone in front of a wall still reaches them.
- **The stick steers all the time.** Toward the wall, at rest or shallower than 45 degrees below level: up. Steeper than that: down, and at the foot the body stands. That is the one place a flight may end against a wall.
- **Over the edge** it is level again at the speed it came at, less the share kept (`keep`, 0.85). A taller building next in the row takes the climb on.
- **It ends where the body is, with no speed kept,** on a charge, a hit, a stun, a lock (a grab, an exchange), a beam's hold, a stick away from the wall, or the building falling. A launch or a rush keeps its own velocity. A charge begun in the climb holds the body beside the face.
- **One event,** `wall_meet` (`fx-events.md`), for dust and sound, at a real touch only: the body within `touchBh` of the face and still under the roof. A body that clears the roof short of the face sends nothing (the EP, 2026-12-25).
- It only sets the velocity before the step; the contact above stays behind it, so it can't carry a body through a face.
- State: `turnDir`, `turnB`, `turnV`, hashed only while `turnDir` isn't 0; Netcode's `desync.gd` lists them.

## Later: holes as doors, and breaking out (the EP, 2026-12-25; not built)

For after the next copy, with World and Encounter:
- A hole somebody made is a way in. Today the sim has one box per building, so punched floors and holed roofs aren't ways.
- A fighter leaving a building may break out of it. Pack bodies don't: they keep the walk-out.
- What falls is blamed on whoever threw the body in, so the thrower has to be remembered after the flight ends (`launchBy` is cleared there).

## The index: a building a fighter can touch is drawn, struck and met

On a field world with places everywhere, World's index (`WorldStructures.inBand`) leaves out any building whose front face comes nearer the camera than `indexFrontBH` (−2 bh), so such a building is "neither drawn nor struck". Every building across the line is one of these, so with the walls on the band also takes a building whose footprint can reach the fighters' line (its half diagonal within the body's half depth). `SimSwing._poseThese` has the same sums, to the bit.
- **World's line:** `inBand` and `buildIndex`, a grant.
- **Rendering's part:** its rule still lowers a building as its front face passes −150 to −30. With the walls on, a building a fighter touches must stand, and the see-through model answers the view (ADR 0015 §5). Until then a wall can be drawn lowered.

## The swing's stop-short (`SimSwing`)

Only with the walls on. A building stands on the planet and only the line turns, so each test puts a body's place on the line into a turned copy of the frame and poses the buildings near him there, writing nothing.

- **`ask`:**
  - The turn is sampled at about 2 rx of travel for the kept body farthest from the pivot, 720 samples at most.
  - It's cut at the last angle that leaves every player, partner and rival clear of a standing building they weren't already in (`clearAngle`).
  - Below the asker's own minimum (`a.min`, degrees: 45 for a rest, 20 for the landmark swing; the director passes it), or at 0, it isn't taken: `ask` returns false.
  - A swing waiting behind a reversal keeps its minimum (`Swing.nextMin`) for when it starts.
  - **Each building is tested only on the steps that can reach it** (`_sweepSteps`, 2026-12-21). Until then every candidate was tested on every step: with the players far apart that was millions of tests and a freeze of seconds (Performance).
    - The turn is rigid about the pivot's planet point P, so a body keeps its angle from P and moves round it. It can be inside building Q only within M of it: the strip test needs |dx| ≤ hd + rx and |dz| ≤ hd + rz, and the sphere's distance is never more than the strip's (a column is added for rounding).
    - So a building off the body's ring round P is never tested, and one on it only on the steps whose bearing from P is within the spherical triangle's half angle of its own. Near the pivot, where bearings mean nothing, the ring test alone keeps it.
    - The angle is the whole walk's to the bit. A shorter arena than the planet would alias strip x, so there every candidate is walked, as before; every size in `sizes.json` closes the circle.
- **Each tick (`_wouldTrap`):** a backstop. If this tick's step would carry a kept body into a building (the pivot drifts, and bodies move), the swing stops where it is: the last clear angle.
- **Pack bodies (`_packOut`):** a pack body a turn has carried in moves toward its nearest clear way out by 1 / (ticks left) of the way each tick. It's out by the turn's end, and the rest of the way at rest. While a swing turns, the contact leaves a pack body inside to it. A juggled body in the air takes its arc with it.
- **The candidates** (`_nearOn`) come from the swing index's cells (`docs/architecture/swing-pose-index.md`), one reach for all (the largest building's half diagonal), each tested exactly as a walk of every building tests it. The backstop's stop turns the swing tick's standing cache off before it returns.
- **Two rings** (`docs/architecture/rings.md`): each ring's line carries its own buildings' index and poses, so the walls run on each ring's own line. A body carried at a join keeps its true place; one that lands a few units inside a wall (the depth residual set to 0 with depth off) leaves by the nearest way out on its next step. A juggled one keeps its arc, and the juggle's contact meets what's on it.
- **Kept bodies** are every fighter but a pack body, an away seat or a body in flight.

## The check

`sim/core/tools/walls_check.gd` (walls on, depth off, field planet 7): a step into a face stops a skin short with its speed into it gone; a step up a wall slides up past the roof; a step down onto a roof stands on it; a body inside walks or flies out and it is a wall again once clear, is walked out after a second unless it holds its way (one turn back), never through a second building or off an edge, and a rush that starts inside isn't lifted to the roof; a building beside the line isn't met; a swing toward a building is cut at the last clear angle and refused below the asker's minimum; a swing the backstop stops leaves the standing cache off; in Pile-On with the juggle on, a juggled body is moved only by its arc and the juggle's own contact, and one a swing carried into a building leaves with its arc. The sweep's rows: over random bodies, pivots, turns and separations up to the widest, on planets 7 and 12 and after turns, it gives the whole walk's angle to the bit; and at the widest separation (a duel, Pile-On's seats, a 2v2, a medium and a big planet) one call asks for a bounded number of building tests. Its negative control (`SimFighter.wallsBlind`: the contact meets nothing; `SimSwing.sweepBlind`: a building's reach taken away) has to fail the contact's rows and the random row.

## Checked (scratch probes, records in `docs/sim/runs/<base>/walls/`)

- **Rules:**
  - walking into a face stops at it with his speed into it gone;
  - flying up a wall slides up and over;
  - pressing down onto a roof stands him there;
  - a body inside leaves by the nearest way;
  - a building beside the line isn't met;
  - the swing is cut at its clear angle (4° of 40, a building 187 off the line, the pivot 1,500 back) and refused below its minimum.
- **AI play on the default world:** no kept body is ever inside, but no body ever stands at a wall either. The fights don't reach a town in two minutes, and the line meets almost no building unturned.
- **Stress: field planet 7, every body started among its 15 across-the-line buildings, 7,200 ticks in both states:**
  - At a wall: 76 to 4,174 body-ticks a duel, so the walls are met.
  - Stuck (free, at a face, still for 3 s): 0.
  - After a body's own step, he's inside only where a rush ended that tick (attacks arc over: Encounter's).
  - At the tick's end there are three more causes:
    - a down body lying where a knock brought it down (the brunt, World's);
    - a locked body the exchange placed after the step, up to 2,481 body-ticks in one duel (Encounter's);
    - pack bodies inside at rest, 40 to 48 body-ticks, almost all rush ends (Encounter's).
