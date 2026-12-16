# A Pile-On lunge should rumble like a Versus one

Controls. **Ready for main** (2026-12-15). Encounter's half landed in c8580cc31; this is the pad's half.

## What the player feels

A Pile-On lunge across 3 body heights or more now gives the same short surge a Versus close does, on the press. Not tried on a real pad.

## The patches (land together; both apply on c8580cc31)

| Patch | Owner | What |
| :--- | :--- | :--- |
| `pile-lunge-surge.patch` | Controls | `sim/input/haptics.gd` maps `horde_lunge` to `close_surge`; `data/input/timing.json` `haptics.hordeLunge.minBh` 3; `haptics_test` rows; two doc rows |
| `grant-tools.patch` | Tools | 6 lines in `tools/schemas/input-timing.schema.json`: the `haptics` block is closed, so the new key needs naming |

No host change: `render/core/main.gd` already hands every cue to `SimHaptics.requests`.

## One thing beyond the mapping: the surge now waits out the pad's gap

Mapped alone, about two surges in three never reached the pad in a hard mash with two players. A buffered press throws the lunge on the tick after the last blow landed, 17 ms later, inside the pad's 80 ms gap between pulses, so the surge was dropped.

`close_surge` now waits for the gap to end (63 ms at most in a mash, 80 ms at most ever) instead of being dropped, as the beam struggle's pulses do. It ends long before the lunge's blow (150 ms at the soonest). Its own 200 ms gap is unchanged.

| Surges that reach the pad | Before the wait | With it |
| :--- | ---: | ---: |
| Pile-On, two players, Orb's state, 103 to 107 asked a minute, 3 seeds | 31 to 36 | all |
| Versus, two computer fighters, 90 s, 3 seeds (asked 4, 14, 30) | 4, 12, 26 | 4, 13, 29 |

**This also changes Versus a little:** a close asked just after another pulse now plays up to 80 ms late instead of not at all. The one still missing in two of the Versus runs is the kind's own 200 ms gap.

## How often one player will feel it

One seat hammering X for a minute, Orb's state, 3 seeds, at two press rates:

| Second seat | Lunges of 3 bh or more a minute |
| :--- | ---: |
| An idle player | 19 to 30 |
| A computer partner | 2 to 7 |

With a computer partner the pack stays close, so most lunges are under 3 bh. If that feels too quiet on Orb's pad, the floor is one number in data.

## Not mapped

Hold to go (`target.hold`) is off, in Orb's state too, and its `horde_hold` `go` cue still rumbles nothing. It gets the same surge when hold to go is switched on.

## Checks

Records: `docs/controls/runs/c8580cc3/pile-lunge-surge/`. One headless Godot at a time, below normal priority, on a scratch copy of c8580cc31 with both patches.

- `haptics_test`: 97 checks, 0 failed, on main's data and in Orb's state (81 before). The new rows include a real two-seat Pile-On minute: every lunge of 3 bh or more is exactly one surge on its own seat's pad, and it gets through the gaps.
- Planted faults all fail rows: no mapping (5), no floor (4), the wrong seat (3), no wait (2).
- 12 other rumble tests (impact, target tap, beam trial, stages, full send, grab and charge, horde refusals, charge lost, brake, inert knock, refusal cue, struggle): 0 failed in both states. The rest of the input suite was not re-run: the change is inside the rumble mapper.
- `tools/validate.js`: 355 files, 0 errors. Determinism lint ok. Nothing in the sim or its state changes.

## The spec Encounter built from

`SimFx.cue(S, A, "horde_lunge", str(int(d / DirBands.BH)), "")` in `sim/director/horde.gd` `_throwAt`, at the throw, for a lunge with a wind-up. Not a `rush` event, which starts views and sounds. The probe that found the gap (0 surges in 26 Pile-On presses): `docs/controls/runs/5df4d468/pile-lunge-rumble/`.
