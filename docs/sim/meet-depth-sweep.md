# A launched body's meet, swept in depth too (for World, not built)

22 December 2026, Simulation. From reading only, on f6804fd24. Nothing was run.

**Today.** `WorldBrunt._checkMeet` sweeps at one depth (the new `f.z`) and takes `vi`/`vp` from x and y only. With meet on, `f.z` moves two ways: the aimed bend (`stepZ`, `aimB >= 0`) and the ease back to the street (not aimed, before any meeting).

**Build**
1. `data/fight/meet.json` `"depthSweep": true`, read by `SimMeet.depthSweep()`. Absent means off. Don't add it as `false` (that moves the data hash). Schema in the same commit.
2. `sim/core/fighter.gd`: read `oz = f.z` before `stepZ`, pass it through `WorldContact.stepFighter` to `checkHit` and `_checkMeet`. No new state.
3. `_checkMeet`, switch on and `oz != f.z`: sweep from `(ox, oy, oz)` to `(f.x, f.y, f.z)`; on a hit set `f.z = hr.z`.
4. Depth speed counts on the aimed bend only: `vz = (f.z - oz) / (dt * trav)`, with the `dt` `stepZ` got. The ease is not a throw (from 450 off it moves about 2,900 a second, over the embed line): if it would carry him into a front or back wall, hold `z = oz`, sweep at that depth, and count no meeting.
5. SimMeet: `decide`, `meet`, `hold` and `onFace` already handle a front or back face. Add one static that splits a velocity on a face, used by the flight and by every prediction (Encounter's `_smashFace`): `dn = vx*nx + vz*nz`, `vi = max(0, -dn)`, `vp` = length of `(vx - dn*nx, vy, vz - dn*nz)`. When `vz == 0` it takes today's expressions word for word.
6. Afterwards a flight has no speed in depth, so only the part along the street survives: off a front wall he slides along it (the one-contact rule), and cannot bounce back toward the camera. That would need a hashed `vz` for flights; not proposed.

**Hashes.** Key absent, or meet off: none move. Key on: today's sends do change. Houses in rows stand off the street, so smashes move in depth while they meet. Even at the aimed end wall the hit comes just before the bend flattens (half a body early, and `z` lags `x` by a tick), leaving a little `vz`: up to a few percent more energy at 45°. Eased flights change too. How often is unknown until measured.

**Proof**
1. Key absent: `hash_trace.gd` equal at every tick to the old code, on main data and in Orb's state; data hash equal; golden parity passes.
2. Key on, a flight that never moves in depth: state equal at every tick to key off (new rows in `meet_flight_check`, square and turned houses).
3. Key on, seeded matches in Orb's state: a throwaway probe computes both answers on every launched tick and logs where they differ. No match's hash may differ before its first logged tick. The log counts how many sends change, and how.
4. Rows that fail on today's code: a neighbour crossed from the street side is met; a front wall gives `vi = |vz|`; the aimed end wall counts `vz`; the ease stops at a wall with no meeting.

## Known limit, for the same job: a tower gone through is not met again

A building a body goes through is left out for the rest of that flight (`jug.passed` until a new send; the `MARK_PASS` entry in `splashed` until a new launch). A house falls, so this only shows on a tower left standing: turned back by a bounce off something behind it, the body passes through the tower. It is how the meet has worked since it was built, not something GB-034 brought. The fix: forget a passed building once the body is wholly clear of its footprint, with a row that sends a body through a tower, turns it back and expects a meeting. It moves hashes, so it goes under the same switch.
