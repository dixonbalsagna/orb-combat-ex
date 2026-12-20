# A sent body meets a building: the one call (interface, Simulation, 2026-12-22)

Game Design's `docs/design/rulings-2026-12-19.md` section 2, as amended 20 December (a5f2c10a and after): a body sent by a hit is a projectile. This note fixes the interface first, so World (the brunt), Encounter (the sends) and Simulation (the decision, the juggle, the cue) can build in parallel. Simulation's park follows the walls park.

## The rule, as the call decides it

For a sent body meeting a standing building's face, with its velocity split into **into** the face (`vi`, toward the building, > 0), **along** it and **up**:
1. **Glance**, at any energy: the angle to the face under `glanceDeg` (40). Into comes back by the rebound, along goes on × `along` (0.7).
2. Else **energy against strength:**
   - energy `E = (speed / SimPower.speedUnit)²`, the body's whole speed at the hit;
   - strength `s` = the brunt's mass for the building where it's struck (a house 1, a low tower 5, a tall tower 15, from `data/fight/power.json` `absorb`), less what it has taken (its marks, and the upper floors' share), from World.
3. `E ≥ s`: **through.** The building takes `s`. The body flies on in its own direction at its speed × √(1 − s/E), into the next building on its path or the open air.
4. `s × embedFrom ≤ E < s` (`embedFrom` 0.5): **embed.** Held at the face for the lodge's seconds (World's `brunt.json`). The building takes `E`.
5. `E < s × embedFrom`: **bounce**, at any speed. Into comes back × the rebound (0.4 a fighter, 0.6 a broken pack body), along × 0.7. The building takes the energy the bounce lost (dented).
6. A bounce or glance whose speed into the face is under `stopInto` (300 units a second) comes back as 0: **stop**, along × 0.7. The run of bounces ends there.

The 1,500 line no longer decides a building meeting. Free bodies (walking, flying, dashing, backed against a wall, the burst's shove) never call this: the walls stop them (ADR 0015, `docs/architecture/walls.md`).

## The calls

**`SimMeet.decide(S, f, b, y, vi, va, vu, by) -> Dictionary`**: pure, writes nothing.
- `f`: the sent body; its kind gives the rebound. `b`: the building; `y`: the hit's height (the floors it covers).
- `vi, va, vu`: speed into the face (> 0), along it in the strip, and up (units a second). `by`: the sender, for its tier.
- Returns:
  - `outcome`: "glance", "through", "embed", "bounce" or "stop";
  - `vi`, `va`, `vu`: the velocity out, in the same frame (vi < 0 is away from the face; 0 for embed and stop);
  - `E`, `s`, `ratio` (`E / s`), `k` (speed into the face in), `speedIn`, `speedOut`;
  - `lost`: the energy the building takes;
  - `hold`: an embed's seconds, 0 otherwise.

**`SimMeet.meet(S, f, b, y, vi, va, vu, by, side) -> Dictionary`**: the same decision, applied.
- It asks World to take the energy off the building (`WorldBrunt.take`, below).
- It counts the body's run of throughs this flight, sends the `building_hit` cue, and returns the decision.
- The caller moves the body: a flight goes on with the velocity out (through, glance, bounce), held at the face for `hold` (embed), or dead along the face (stop).

**Callers:**
- **World**, the launched flight (`WorldBrunt.checkHit` / `hit`): at every building on the path (B2 lifted), not only the aimed one.
- **Simulation**, the juggle (`SimJuggle._walls`): its dead stop at the face goes.
- **Encounter**, every other send (`walls-sends`: knocks, recoils, pops, Pile-On's sends) where it meets a face.

## What World provides (its grant, on `sim/world/brunt.gd`)

- **`WorldBrunt.strength(S, b, y) -> float`**: the mass to beat at height y (`massOf × _memory × _upperMass` share, the crown floor), as `_outcomePower` reads it today. Pure.
- **`WorldBrunt.take(S, f, b, y, outcome, lost)`**: the building takes `lost`. It runs the floors, punch, pancake, crack, dent and its marks, the fall rule for a holed building, its debris and dust, as the brunt's own hit does today. It doesn't move the body.
- **`WorldBrunt.lodgeSecs() -> float`**: an embed's hold (`brunt.json`).
- **`WorldBrunt.strengthClass(b) -> int`**: 0 a house, 1 a low tower, 2 a tall tower (`sizeClass`).
- **B2 lifted:** the launched flight meets any standing building its swept body meets on the path.

## The cue: `building_hit` (SimFx.cue, one per meeting)

Audio, Animation, VFX and Camera all read it. Kind `building_hit`, with `actor` the sent body and these fields:

| Field | What |
| :--- | :--- |
| `outcome` | glance, through, embed, bounce, stop |
| `k` | speed into the face in, units a second |
| `speedIn`, `speedOut` | the body's whole speed before and after |
| `ratio` | `E / s` |
| `tier` | the sender's tier (1 to 4; the power model's level as a tier) |
| `side` | the face met: "end" (across the line), "front" or "back" (with depth), "top" |
| `n` | the place in this flight's run of throughs: 1 for the first building gone through |
| `class` | the building's strength class: 0 a house, 1 a low tower, 2 a tall tower |
| `hold` | an embed's hold, seconds (0 otherwise) |
| `x`, `y`, `z` | where on the face |

It's a cue: nothing in it is hashed or read back by the sim.

## The switch and the data (Simulation's park)

- **`data/fight/meet.json`** (new, Simulation's file): `enabled` (off on main; a trial row for Orb's build, Tools'), `glanceDeg` 40, `along` 0.7, `rebound` {fighter 0.4, pack 0.6}, `stopInto` 300, `embedFrom` 0.5. These are first values: Combat's to tune, Game Design's to rule.
- **Off, every send meets buildings as today:** the brunt's ladder, the juggle's stop, Encounter's walls-sends. A match is then the same to the bit.
- **Its schema** is Tools' grant, with its cases and fixture.

## Order

Simulation's park (SimMeet, the data, the juggle, the cue) lands first. It's written against World's four calls, and its check stubs them until World's grant lands with it or right after. World's B2 and Encounter's walls-sends re-cut route their sends through `SimMeet.meet`.
