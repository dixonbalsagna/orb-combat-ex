# swing-warm-key: World's landmark work once a world, not once a state

Encounter, 2026-12-11. Built on main 0a495cc1b; applies to 9ac13a3b1. Records: `docs/director/runs/0a495cc1/swing-warm-key/`.

**The brief (the EP, from Netcode's find).** `DirSwing._warm` keyed World's one-off landmark work (`WorldLandmarks.warm`) by the state's instance id, so any check stepping two or three states in turn redid it on every step: about 80 ms a step, against 1.3 to 1.6 ms for every other trial switch (`docs/net/runs/3477d874/lan-pileon-trial/each-switch-probe.txt`).

The game never pays it, since there's one state per PC. But every net check with the landmark swing on does: about 9 to 10 minutes of Network checks 4.

Asked:
- the warm work keyed by the world, with the same results;
- the golden unchanged;
- swing_landmark_check passing;
- the timing before and after on a two-state step.

## The change (`swing-warm-key.patch`, Encounter's own file, sha1 6b7512c130a96a91aeda87bcab1ab54865b75179)

`sim/director/swing.gd`, `_warm`:
- **The state's instance id stays the fast path:** the same state as the last call costs nothing, as before.
- **A new state** is checked against the world the work was done for: the planet's seed and generation, the buildings' count, and the hash of their directions (`S.bDir`). The same world: nothing redone.
- **Marked done only once World's own condition holds** (the field world's buildings placed: `S.frame` and `S.bDir` sized). A state read before that warms later, rather than never.

`WorldLandmarks.warm` only fills World's caches (the peaks by field, the building lists by the world's records, each building's flat), and it changes no answer and no state. So results can't move. World's own lists are still rebuilt where they must be: the first `inView` from another match's records, on a landmark offer.

## Timing (`zz_warmprobe.gd.txt`; two Pile-On states of one world, seed 1001, stepped in turn, the landmark swing forced on; then one state alone; the probe's own clock)

| | Two states in turn, 400 steps | One state alone, 200 steps |
| :--- | :--- | :--- |
| Main | **mean 59.82 ms**, median 59.24, 95th 74.07, max 79.38 | mean 1.19 ms, median 0.86, max 51.66 (the first step) |
| This park | **mean 1.19 ms**, median 1.27, 95th 1.45, max 2.08 | mean 1.03 ms, median 1.10, max 1.66 |

**The same answers:** both states' gameplay hashes at the end are equal on main and with the park (A `66140459a384471a`, B `dd0d1335a091969e`).

## Checks

All on main plus this patch (records: `gates.txt`):
- **The golden doesn't move:** regenerated, it's byte-equal to main's. Parity: golden check passed.
- Validate: 354 files, 0 errors. Determinism lint ok (self-test ok). Ratchet 334.
- **swing_landmark_check: 0 failed.**
- swing_check, swing_legal_check, and World's landmarks_check: 0 failed.

## Limits

- **lan_check wasn't run here**, before or after: about 30 minutes in CI. The saving shows in Netcode's own rows on the next CI run.
- **The world key's hash reads `S.bDir`** (three floats a building) once when a new state appears: microseconds, never in the game's single-state steps.
