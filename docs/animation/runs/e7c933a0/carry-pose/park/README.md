# carry-pose (Animation, 2026-12-11): a felled enemy carried to a flight slot keeps its pose and its fall

The two slots' states **swap**, before anything of the tick is read, so a landing and a carry into the same flight slot on one tick are covered (the EP's addition from Audio's find; 3 rows).

One patch, `carry-pose.patch` (Animation's paths only; no schema or data change). The account is `docs/animation/carry-pose.md` (in the patch). Acts only on the cue `horde_carry` or with fall flight on, so with the switch off nothing changes.

## Gate (on main e7c933a0d; re-cut on Encounter's GB-019 wiring)

| Gate | Result |
|---|---|
| `anim_check` | 12,031 checks, pass |
| `horde_draw_check` | 0 failed (69,946 checks) |
| joint, held and lead scans, strict; determinism | pass |
| golden | identical to main |
| data validate, content screen | 0 errors, 0 hits |

The 8 "horde carry" rows pass; with the handover removed, 4 to 5 of them fail.

## What the capture showed (a heavy knock-out, carried against left in place)

Animation's part holds: same pose, bones within 0.005 rad. Two things on screen go by slot and are **not** mine:

1. **Rendering (needed before the switch goes on):** the view's eased turn and tilt (`FighterView._turn`, `_pose`) stay with the slot, so the flyer is visibly turned the wrong way for some ticks. On `horde_carry`, **swap** them between the two slots' views, in every pane, before the tick's events are read. Tried in a scratch copy (flight slot only): the flyer then matches tick for tick. The same swap is needed for the host's captured positions (`SimHost._cur`, `_prev`): on a same-tick landing, the fallen picture is read from the place's slot, which held the other body last tick (read, not run).
2. **VFX:** the three pale dots that trail the flyer are not drawn for the carried one.

The side marker and the slightly different camera framing come from the refilled enemy arriving, which is what the switch is for.

## The checks read the real carry

Encounter's wiring is in (`DirHorde._fell` carries a sent body into the seat's flight slot), so the rows fell a body and read where it went; the left-in-place run uses `DirHorde.noCarryForTests`, as `fall_flight_check` does. Nothing calls `SimHorde.carry` by hand any more.

## Waits on

Rendering's view swap (above), before the fall-flight switch goes on. This patch is ready on its own.
