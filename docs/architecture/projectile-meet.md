# A sent body meets a building: the one call (Simulation, 2026-12-22; as built in the projectiles park)

Game Design's `docs/design/rulings-2026-12-19.md` section 2, as amended 20 December (a5f2c10a and after): a body sent by a hit is a projectile. This note fixes the interface first, so World (the brunt), Encounter (the sends) and Simulation (the decision, the juggle, the cue) can build in parallel. Simulation's park follows the walls park.

## The rule, as the call decides it

For a sent body meeting a standing building's face, with its velocity split into **into** the face (`vi`, toward the building, > 0), **along** it and **up**. **Every speed is the unboosted one** (Combat): a launched flight's `spN` (its horizontal part over the launch's travel factor), never the screen speed; the juggle's arc speeds are already real.
1. **Glance**, at any energy: the angle to the face under `glanceDeg` (40). Into comes back by the body's rebound, along goes on × `along` (0.7).
2. Else **energy against strength:**
   - energy `E = (speed / SimPower.speedUnit)²`, the body's whole speed at the hit;
   - strength `s` = the brunt's mass for the building where it's struck (a house 1, a low tower 5, a tall tower 15, from `data/fight/power.json` `absorb`), less what it has taken (its marks, and the upper floors' share), from World.
3. `E ≥ s`: **through.** The building takes `s`. The body flies on in its own direction at its speed × √(1 − s/E), into the next building on its path or the open air.
4. `E < s`, `E ≥ s × embedFrom` and `vi ≥ embedLine`: **embed.** Held at the face for the lodge's seconds (World's `brunt.json`). The building takes `E`.
5. Otherwise below the strength: **bounce.** Into comes back × the body's `rebound` (0.4 a fighter, 0.6 a broken pack body), along × `along`. The building takes the energy the bounce lost (dented).
6. A bounce or glance whose speed into the face is under the body's `floor` comes back as 0: **stop**, along × `along`. The run of bounces ends there.

**Two readings of the embed, one formula.** Game Design's committed §2 embeds from half the strength up to the strength, at any speed (`embedFrom` 0.5, `embedLine` 0). Combat's numbers note (`docs/combat/pending/ballistic-numbers/`) embeds below the strength at 1,500 or more into the face (`embedFrom` 0, `embedLine` 1,500). The data picks; the code reads both.

The 1,500 line no longer decides a building meeting. Free bodies (walking, flying, dashing, backed against a wall, the burst's shove) never call this: the walls stop them (ADR 0015, `docs/architecture/walls.md`).

## The calls

**`SimMeet.decide(S, f, b, y, vi, vp, by) -> Dictionary`**: pure, writes nothing.
- `f`: the sent body; its kind gives the rebound and the floor. `b`: the building; `y`: the hit's height (the floors it covers).
- `vi`: the speed into the face (> 0). `vp`: the speed in the face's plane (along it and up together). Units a second, unboosted. `by`: the sender, for its tier.
- Returns:
  - `outcome`: "glance", "through", "embed", "bounce" or "stop";
  - how the caller builds the velocity out: `throughMul` (through: the whole velocity times it, its way held), or `away` (the speed back off the face, along its normal: 0 for embed and stop) and `alongMul` (the part in the face's plane times it);
  - `E`, `s`, `ratio` (`E / s`), `k` (speed into the face in), `speedIn`, `speedOut`;
  - `lost`: the energy the building takes;
  - `hold`: an embed's seconds, 0 otherwise.

**`SimMeet.meet(S, f, b, y, vi, vp, by, side, x, z) -> Dictionary`**: the same decision, applied.
- It asks World to take the energy off the building (`WorldBrunt.take`, below), and adds what it took to the building's `taken`.
- It hurts the body by the outcome (Combat): an embed `hurt.embed` (2) × `k` × 0.012; a bounce or glance `hurt.bounce` or `hurt.glance` (1) × `k` × 0.012; a crash through `hurt.throughPerStrength` (2) HP for each unit of strength the building took; a stop 0. 0.012 is the brunt's `FIGHTER_DMG`. A broken pack body takes no hurt from a building.
- It counts the body's run of throughs this flight, sends the `building_hit` event, and returns the decision. A building gone through is on the flight's list (`Fighter.splashed`, the brunt's own), so the next steps of the same flight pass it.
- **A stop dents,** like a bounce that doesn't come back: the building takes all the speed into the face and `along`'s share of the rest, and the body takes no hurt. A knock at 800 head on takes 0.79 of a house's 1, so a house falls to its second knock.
- **One contact is one meeting** (the EP's rule of 22 December, GB-034). A body that met a face and hasn't left it (clear of it by more than 2 units, or past its edges, its top or its foot) slides along it: no new loss, hurt, event, sound or rumble. If it comes away and hits again, is sent or launched again, or meets another face or building, that's a new meeting. Bounces, and the count that ends a run of them, are as before. Where the speed left after a meeting still points into the face and depth can't carry the part in z (depth off on a turned building, or at the depth's limit), the part along the street goes too, and the body goes straight up or down the face. The juggle (`SimJuggle._alongFace`) and the launched flight (`WorldBrunt._checkMeet`) both do it, by `SimMeet.hold` and `onFace`.
- It touches no body. The caller moves it: a flight goes on with the velocity out (through, glance, bounce) or dead along the face (stop). On an embed the caller holds it for `hold`: World's launched flight by `WorldBrunt.holdBody(S, f, hold)` (body-only: stun and the face's depth), the juggle by its own state.

**Callers:**
- **World**, the launched flight (`WorldBrunt.checkHit` / `hit`): at every building on the path (B2 lifted), not only the aimed one.
- **Simulation**, the juggle (`SimJuggle._walls`): its dead stop at the face goes.
- **Encounter**, every other send (`walls-sends`: knocks, recoils, pops, Pile-On's sends) where it meets a face.

## What a building keeps: `taken` (Simulation's park, the core's state)

Each building keeps a running `taken` (Game Design, rulings-2026-12-19 section 2): the energy it has absorbed, in the same units as `E` and the strength, so 2 to 3 embeds or 3 to 4 hard bounces fell a low tower.
- It's a float on `SimState.Building`, a per-tick field like `hp`, `marks` and `wear`: an `S.bTaken` array in the building hold, `Building.taken` reading it when bound, and "taken" in `Building.TICK`, so snapshots and rollback copy it.
- It's hashed only when it isn't 0 (as `marks` is), so a match with the meet off hashes as before. `pristine` counts it.
- `SimMeet.meet` adds to it (what each meeting cost the building). The decision's strength is `WorldBrunt.strength` less it, never below 0. **For World:** on the meet path, `taken` replaces the marks' weakening, so `strength` should leave the marks out with the meet on, or a repeat counts twice. With the meet off, marks stand as today. When it reaches the building's whole mass, World's fall rule fells it.

## What World provides (its grant, on `sim/world/brunt.gd`)

- **`WorldBrunt.strength(S, b, y) -> float`**: the mass to beat at height y (`massOf × _memory × _upperMass` share, the crown floor), as `_outcomePower` reads it today. Pure.
- **`WorldBrunt.take(S, f, b, y, outcome, lost)`**: the building takes `lost`. It runs the floors, punch, pancake, crack, dent and its marks, the fall rule for a holed building, its debris and dust, as the brunt's own hit does today. It doesn't move the body.
- **`WorldBrunt.lodgeSecs(tier) -> float`**: an embed's hold (`brunt.json`).
- **`WorldBrunt.holdBody(S, f, seconds)`**: holds a launched body at the face, always body-only (its stun and the face's depth). The meet path never reads `lodgeHold`, `wallStop` or `wallDepthHold`, so with meet off nothing changes.
- **`WorldBrunt.strengthClass(b) -> int`**: 0 a house, 1 a low tower, 2 a tall tower (`sizeClass`).
- **B2 lifted:** the launched flight meets any standing building its swept body meets on the path.

## The event: `building_hit` (one in `S.out.fx` per meeting)

Audio, Animation, VFX and Camera all read it: an event of type `building_hit`, with `actor` the sent body's slot, `b` the building's index, and these fields:

| Field | What |
| :--- | :--- |
| Field (FxEvent) | What |
| :--- | :--- |
| `text` | the outcome: glance, through, embed, bounce, stop |
| `k` | the speed into the face, coming in, units a second |
| `spd`, `spdOut` | the body's whole speed before and after |
| `amount` | the ratio `E / s` |
| `tier` | the sender's tier (1 to 4; the power model's level as a tier) |
| `side` | the face met: "end" (across the line), "front" or "back" (with depth) |
| `n` | the place in this flight's run of throughs: 1 for the first building gone through, 0 otherwise |
| `cls` | the building's strength class: 0 a house, 1 a low tower, 2 a tall tower |
| `dur` | an embed's hold, seconds (0 otherwise) |
| `x`, `y`, `z` | where on the face |

It's an event for the readers: the sim reads nothing back from it. A body coming down onto a roof lands, as today; it isn't a face meeting.

## The switch and the data (Simulation's park)

- **`data/fight/meet.json`** (new, Simulation's file), with Combat's key names:
  - `enabled` (off on main; a trial row for Orb's build, Tools');
  - `glanceDeg` 40 and `along` 0.7;
  - `rebound` {`fighter` 0.4, `pack` 0.6} and `floor` {`fighter` 900, `pack` 60}, the speed into the face under which it stops;
  - `embedFrom` and `embedLine` (above);
  - `hurt` {`embed` 2, `bounce` 1, `glance` 1, `throughPerStrength` 2, `stop` 0}.

  Combat parks the values; Game Design rules the embed's reading. `maxInRow` 2 stays for pack bodies (the juggle's own, `ricochet.json`).
- **Off, every send meets buildings as today:** the brunt's ladder, the juggle's stop, Encounter's walls-sends. A match is then the same to the bit.
- **Its schema** is Tools' grant, with its cases and fixture.

## As built (Simulation's park)

- **`sim/core/meet.gd`** (`SimMeet`): `decide`, `meet`, the data (`data/fight/meet.json`, Combat's values) and the switch (`S.meetOn`, from the data or the setup's "meet"). `SimMeet.blind` (tests only) makes every building unbreakable, for `meet_check`'s negative control.
- **The juggle** (`SimJuggle._walls`, with the meet on): a face its arc meets goes through `SimMeet.meet`.
  - Through: the arc goes on from the face at the speed left, and passes that building for the rest of the send (`JugState.passed`).
  - Embed: held at the face (`JugState.hold`, ticks), then down.
  - Otherwise: back off the face at its speed and along it at `along`. The juggle's run of rebounds still ends at `ricochet.json` `maxInRow`.
  - A juggled body's sender isn't kept, so its tier reads as 1.
- **The state, hashed only with the meet on:** `Fighter.meetRun`, `JugState.hold` and `JugState.passed`, and, while a face is held, `Fighter.meetB` and `meetFace`. A building's `taken` is hashed when it isn't 0. Off, a match is the same to the bit.
- **`sim/core/tools/meet_check.gd`:**
  - the decision for a fighter and a broken pack body;
  - applied: the hurt, `taken`, a repeat embed going through, the event's fields, the run;
  - a juggled body crashing through a house and stopping under the floor;
  - at a tall tower: past the run's `maxInRow` a bounce sends it no way back, and a body coming down onto the roof lies there with no meeting;
  - no event with the meet off;
  - its negative control (unbreakable buildings).
- **`juggle_check`'s building rows** (the plain stop, the ricochet line, the roof) are the meet-off rule, so they run with `S.meetOn` false whatever the data says. With the meet on, one building would keep what each row took, and the rows would weaken it row by row (Orb's state may turn it on).

## Order

Simulation's park (SimMeet, the data, the juggle, the cue) lands first. It's written against World's four calls, and its check stubs them until World's grant lands with it or right after. World's B2 and Encounter's walls-sends re-cut route their sends through `SimMeet.meet`.

## The meeting without the walls (2026-12-21)

So bodies can crash through, bounce off and stick in buildings before solid walls (ADR 0015), the meet works with the walls off.
- **The index** holds the buildings across the fighters' line when the walls or the meet are on (`WorldStructures.inBand`; the swing's rebuild the same). So `meetOn` is set before the world is made.
- **Sent bodies meet:** the juggle (`SimJuggle`), launched flights (`WorldBrunt`) and point-rush sends (`DirWalls.tick`). A send is marked on its rush (`Rush.send`): `DirWalls.stopShort` marks it, and so do the pack's knock and a shove. A fighter's own rush (a dodge, an approach, a zip) isn't a send and passes as before.
- **The walls' own parts stay off:** the contact, the climb, putting a body out, the stop-short. A fighter still moves through buildings as today.
- **Those buildings take beams, blasts and area damage too,** since they're in the world now. More houses fall.
- **With both on** (walls later): today's walls and meet, unchanged. There every point rush meets, sends or not (`Rush.send` is neither read nor hashed), so a fighter's own dodge into a wall meets it. If that isn't wanted, the same mark restricts it.
