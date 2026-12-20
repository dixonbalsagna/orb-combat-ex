# juggle-look: the calm picture leans to keep a juggle's landings in view (Camera, 2026-12-20)

The EP's brief: with the juggle on, most knocked bodies landed below the screen (Animation's run). The EP's ruling: lean the picture toward the landings, never widen it, inside the calm limits; Game Design's juggle ceiling (rulings-2026-12-20 §2, landed 3ce1cd569) keeps the bodies lower. It's inert with `juggle.enabled` off, which is main and Orb's state today.

## The change (`juggle-look.patch`, against f0bf8c35b; applies, 0 CR)

`render/camera/split_rig.gd`, pile-calm's one view (one player or two):
- `_poc_jug_read` adds a point for each juggled pack body near a seat (`POC_JUG_FAR` 2400), at where it comes down:
  - in the air, from `POC_JUG_LEAD` 0.6 s before its clock's forecast landing (read off its arc as SimJuggle reads it; past the forecast, a march of at most `POC_JUG_MARCH` ticks);
  - in a slam, the ground or roof under it, held `POC_ROOF_HOLD` after the slam's `horde_slam` landing cue (the director puts the body away that tick, so the point is the one the slam came down on);
  - a body lying after a plain landing, until `POC_ROOF_HOLD` after it.
- The points go in the keep list beside the roof look's, so the picture leans to hold them in the keep box. They never size it: they're left out of the zoom's sum and its fit test (`keep_z`).
- Two players: while a point is held, and until `POC_JUG_HOLD` 1.5 s after the last one, the pair may sit anywhere in the keep box (0.12 to 0.88 of the height) with no re-centring. The goal then leans up or down at most `POC_JUG_LEAN_V` 0.15 of the height a second, so a run of slams is a slow drift, not a bob.
- The look stands aside while the split opens or is open (a seat was drawn across the divider for a tick without that).

Also:
- `render/camera/camera_params.gd`: the six `POC_JUG_*` numbers.
- `render/camera/tests/juggle_look_read.gd` (new): the reading this park's numbers come from (horde_check's T41 setup and `_t41pad`, the juggle on, look on beside look off on the same match). It isn't a CI check.

## The numbers

On f0bf8c35b's base (3ce1cd569, the ceiling landed) in Orb's state, juggle on, seeds 5, 6, 9 and 10, 3600 ticks each, Reduce flashing on; see `results.txt`.

| | Look on | Look off |
| :--- | :--- | :--- |
| Slam landings drawn the tick they land | 84 of 237 | 60 of 237 |
| Seats off a picture | 0 | 0 |
| Zoom median | 0.853 | 0.853 |
| Split openings | same | same |
| Zoom turns, most in any 10 s | 4 and 3 | 9 and 8 |
| Up-and-down turns (2% each way), most in any 10 s | 12 and 11 | 9 and 14 |

What changed on the way, each by a read:
- Every landing, widening the picture: 34 of 40 landings drawn, but the split opened 14 times against 5.
- Capped at 0.6 of the zoom: it pumped, 17 to 19 zoom turns in 10 s.
- Held wide: fighters were drawn about 40% smaller.
- Lean only, uncapped: it bobbed, 16 to 22 up-and-down turns in 10 s.

Full history: docs/camera/juggle-look-findings.md.

## Not covered

- Most slam landings are still below the picture (84 of 237 seen). The ceiling lowers the pinball, not where a slam drives to. Seeing them all would need a shot of the slam's own.
- No pixel flash read: the look is off wherever the juggle is off, and no flash clip turns the juggle on.
