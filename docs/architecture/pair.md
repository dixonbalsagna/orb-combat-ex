The pair: two bodies held together and flying as one (the grab, step 1). Simulation's half of docs/director/open-hand-build.md; numbers from Game Design's docs/design/the-open-hand.md section 2.

Code: `sim/core/pair.gd`. Data: `data/fight/pair.json`. Check: `sim/core/tools/pair_check.gd`. Off: `enabled` false, or a match's setup `"pair"`. Off, nothing runs and nothing new is hashed.

## What the director calls

| Call | What it does |
| :--- | :--- |
| `SimPair.take(S, holder, held, vx, vy)` | Both must be "free", with no rush and no pair. The pair sets off at (vx, vy), which the director works out. False: nothing happened |
| `SimPair.end(S, holder, stop)` | Lets go. Both keep the pair's velocity, standing clear of the ground and walls. `stop` leaves the holder at rest |
| `SimPair.holding(f)`, `held(f)`, `partner(S, f)` | Who is in a pair, and with whom |
| `SimPair.met(holder)`, `metVelocity(holder)` | What this tick's flight met at 900 or more straight into it: `MET_GROUND`, `MET_WALL` or `MET_HOUSE`, and the velocity |

The step runs after the fighters move and before the director's, so what the pair met is read on the same tick.

## What a tick of the pair does

1. The holder's stick pushes 44 (at rest, the way they face) up to the drive, 430, or 1,750 with LT. A faster pair keeps its speed. No more than 3 bh a tick.
2. Both are placed about one point. The gap closes to 34, and the two come level, in 6 ticks, each moving half.
3. **The ground.** Caught on the ground, or come down on it, the pair skims 0.3 bh over it and follows it. A stick pushed up takes it off. Ground that falls away faster than one and a half times the pair's own run lets it fly on level.
4. **Walls** on the line, as a free fighter meets them.
5. **The front row.** For the held body, `WorldBrunt.reachHit` is asked what it is asked for a sent one, since the towns stand behind the line. It answers only where the data's reach is on (`brunt.json` `reachBH`, 0 on main).

## Reporting a hit

At 900 or more straight into the ground, a wall or a house, the pair does not move that tick. The director lets go and sends the held body on with `metVelocity`. If it holds on, the next tick slides along the surface, losing the speed into it, or passes the house (once a house; after a house, that tick passes whatever stands there, so two cannot hold the pair between them).

The 900 is the speed into the surface as the ground lies. A skimming pair with LT meets a slope of about 31 degrees or steeper that way: a hillside or a crater's far wall is told as a hit.

## When the core ends a pair by itself

Either body leaving "free" (launched, down, dropped, juggled), starting a rush, leaving the field, the KO, or the Pile-On's run being over. It looks before the fighters move, so a body left behind flies its own way on that same tick, and again before the pairs fly. The director asks `holding(f)` each tick and tidies what goes with the hold.

## While held

- The holder's state stays "free". Their own flight, turning to face, charging and wall contact are skipped, as are the held body's.
- The flee rules do not count the holder as flying on their own, so a carry costs no wind.
- A slot swap (the pack's carry) moves the partner's slot number with the body.

## New state

`SimState.pairOn`; `FighterState.pr` (null, or a `PairState`). The snapshot copies it from the property list; the hash adds it only with `pairOn`; the replay header hashes `pair.json` only for a match with it on.

## Not here yet

- The 90-tick limit, the release's send, damage at a wall and the toll: the director's.
- The held fighter's own stick (half push): it comes with the grab one on one.
- Bowling others at 900 while holding, and weighing two bodies (design section 5).
