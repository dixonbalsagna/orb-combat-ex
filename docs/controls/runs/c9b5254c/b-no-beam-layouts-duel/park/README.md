# b_no_beam_layouts_test in Orb's state (2026-12-15)

**Status: ready to land.** Run and passing in Orb's state and on main's data.

`b-no-beam-layouts-duel.patch` (sha1 7dfef40d550efdbe112de2fdb80ab89cc1d45a1e, 1 line, 0 CR, `git apply --check` passes on 615891976). Test only.

## Cause

The test's match setup named no `horde`, so in Orb's state it was a Pile-On match (`sim/core/sim.gd`, `newMatch`). Pile-On refuses every beam from B (`horde_sig`, `sim/director/horde.gd`). So the "interim" row failed, the "off" control could not pass, and the two "no beam" rows passed while proving nothing.

It was not RT + B being turned off by stray-beams-trial (7fd9c3444, tests only). The fix is the line the other duel tests carry: `su["horde"] = false`.

## Runs

Scratch copies of c9b5254ca with the patch, one Godot at a time, below normal priority, through `tools/godot-run.sh --fresh --time-limit 3600`.

| Row (504 runs each) | Orb's state (28 keys set, 0 wrong) | Main's data |
|---|---|---|
| on: beams from B | 0 | 0 |
| interim (bNoBeamKeepRt): beams from B, all with RT held | 150 | 150 |
| interim, B 30 ticks after the stance | 0 | 0 |
| off (the control): beams from B | 198 | 198 |
| Result | 4 checks, 0 failed, exit 0 | 4 checks, 0 failed, exit 0 |
| Time | 30 min 24 s | 29 min 19 s |

About 7.5 minutes a scan. `.github/workflows/ci.yml` leaves this test out of the per-push jobs and notes it at 245 s; on this PC it now takes about seven times that, so a 1500 s limit cannot pass it. Why it grew has not been looked into.
