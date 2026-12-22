# Co-op on two rings: what comes next, and how big (Simulation, 2026-12-21)

A sizing from reading the code. **Nothing here was run or built, and every size is a rough guess** (tokens; any of them could be double). Nothing starts until the next copy is out and Orb has said yes to the plan. What exists: `sim/core/rings.gd` for a match of two fights (`rings.md`), behind a switch that's off.

**Decided by Orb:** a locked player's ring keeps following their partner when the partner breaks away; the partner's ring is their own.

## One shared ring can't do it

- **"Up turns the shared ring toward my partner" does nothing.** Every body is on that one line, so exactly one ring runs through both players. The partner is always already ahead or behind. Which way, and how far, is a camera or arrow job.
- **"A depth of my own off the line" isn't worth building.** Physical depth is off and has never run in a Pile-On. Every hit test would read it, it gives a few body heights rather than another part of the planet, and two rings would throw it away.
- **Following needs two rings,** so one ring can't carry it either.

## The order

1. **Rings in the LAN 2v2-together match.** It's already two fights on one line with crossing, which is what `SimRings` was built for. Each player fights their own opponent; hold Up to unlock and fly apart; tap Up to swing back. It tests the feel of the control, not Pile-On. Nothing in it is thrown away.
2. **Two-player Pile-On on two rings,** after a spike. No size below is trusted until the spike.

Parting only in the rests between waves was looked at and dropped: a rest is 10 s, the rings part only 3,800 units apart, and a parted ring shows nothing until something turns it.

## Sizes (rough guesses, tokens)

| | LAN 2v2 rings | Pile-On on two rings |
| :--- | :--- | :--- |
| Simulation | 100k to 250k | 500k to 800k |
| Encounter | 50k to 100k (the director's stored places at a join) | 600k to 1M (the pack's tick split into shared and per ring, arrivals and re-marks, tips, picks) |
| Netcode | 100k to 250k | 200k to 400k |
| Camera, Rendering, Controls, UI | not sized (the picture isn't built; nothing produces Up) | not sized |

**The follow adds little:** it's built (`SimRings.tick`) and `rings_check` covers it for two fights. A follower's ring turns often while the partner moves, which is Camera's to make comfortable, and each turn costs a swing.

## A shape to try in the spike (not proven)

Each ring keeps the **full-length roster**, with the other ring's bodies as blank "out" slots, so marks and places keep their numbers and most loops skip them. The wave count, the rests, who's still up and the run's end stay one, **read over the whole roster** (a blank slot must never read as a fallen player). Each ring ticks its own bodies; the shared state ticks once.

## Requirement: the phantom-hit test

**The biggest risk.** Two bodies on different rings can have the same position number while half a planet apart. One check that compares numbers without asking which ring lands a blow, a blast or a crowding push across the world. It's deterministic, so no desync check ever sees it.

**Two rings don't go on in a mode until this test passes for it:**

- **Set-up:** split rings at a wide angle. Put a body of each ring **on the same position number and height**, where the two places are truly far apart (away from where the lines cross).
- **Drive every way one body or its attack can reach another** or the world: blows and target picks, shots, beams, mines, blasts and area damage, crowding and spacing, the pack's marks, flee and lock-on, collateral and craters.
- **Nothing may touch:** no damage, knock, push, target or shared event, and no damage to anything that stands only at that number on the other ring.
- **Show the test can see:** the same set-up at a crossing, where they're truly close, does interact (by the friend rule); and a version that ignores the ring makes the test fail.

## Not measured

The world's per-tick work runs twice while the rings are split, and a rollback carries two strips.
