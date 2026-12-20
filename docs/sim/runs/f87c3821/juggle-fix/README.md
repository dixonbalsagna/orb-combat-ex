# juggle-fix: a juggled body that never landed (Simulation, 2026-12-21)

Encounter's slice B found it, in horde_check T40's ground case in Orb's state. After a light pop and two hops of 37.5, a body hit both its rebounds off a near-cliff hillside. It then flew out over ground falling faster than its paced arc, 1 to 2 units above it, and didn't land for hundreds of ticks. It stayed in state `"juggled"` with no rush, its forecast landing long past (`left` 0, `k` 0.25).

The cause: a hop's short forecast set its hang to the floor pace (0.25). The rebounds kept that pace on a new and much longer path. So the body fell on at a quarter of real speed, and the arc never quite met the falling ground.

Cut on f87c38216 (the juggle's landing); applies on ad972c359. Gates: `docs/sim/runs/f87c38216/juggle-fix/gates.txt`.

## The patch

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `juggle-fix.patch` | 76a8c22f | `sim/core/juggle.gd`, `sim/core/fighter.gd` (one line in `stepFighter`), `sim/core/tools/juggle_check.gd` (four rows), `docs/architecture/juggle.md` | Simulation's |

It applies with `git apply`; 0 CR bytes. No data, schema or CI change.

## What changes (only with the juggle on)

1. **The spent hang.** Once a body's forecast landing has passed (`left` 0) and it's still in the air, it falls on at real pace. The path is the same, only the clock changes. So the slowed float never outlasts the forecast it was set for.
2. **The landing's backstop.** A descending arc within 2 units (`LAND_EPS`) of its surface lands. An arc grazing a falling slope lands at most a tick early.
3. **A juggle another system ends.** A body whose state is no longer `"juggled"` has its juggle closed when it's next stepped: `phase` becomes `SimJuggle.NONE` (0) and `left` 0. So `f.jug.phase` is never stale. Encounter still reads `f.state` first.
4. **No rush.** A rush set on a juggled body is dropped by its step. Its arc is its motion.

For Encounter: one new constant, `SimJuggle.NONE`. A slam, a send and a hop are unchanged.

## Gates

All passed:
- **juggle_check** in main's data and in Orb's state: 0 failed. Its negative control (no hang) is caught.
- **The new rows**, on a steady slope falling about 0.9 a unit along:
  - a graze with the hang still on lies after 1 tick (the backstop);
  - Encounter's state (`left` 0, `k` 0.25, rebounds spent) lies after 1 tick;
  - a spent hang falls 400 units in 99 ticks against a bound of 124 (the forecast plus the real fall); before the fix, at the floor pace, it took 4 times the real fall;
  - a body taken out of the juggle has its phase closed;
  - a rush on a juggled body is dropped.
- On HEAD the new rows don't compile, since `SimJuggle.NONE` is new.
- **With the juggle off**, 16 AI matches' gameplay hashes, every 1,200 ticks, are HEAD's.
- **The rest:** parity with golden, determinism, replay_xproc and load_split (see the record). The data job on ad972c359 with the patch: 43 of 43.
