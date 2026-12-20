# The juggle look: findings so far (Camera, 2026-12-20, not parked)

The EP's brief: keep a slam's landing and the juggled body in view (Animation's run: with the juggle on, most bodies land below the screen). The EP's ruling after the first read: frame the slam like a launch; for plain landings only lean the picture toward them, with no extra zoom, inside the calm limits.

## What was built (scratch tree on e8f8c2b51, Orb's state; not parked)

The look sits on pile-calm's roof look (`split_rig` `_poc_jug_read`; keep list, still box opened to the keep box):
- A juggled body near a seat (`POC_JUG_FAR` 2400) has its landing point kept in the keep box.
- In the air, from `POC_JUG_LEAD` 0.6 s before its clock's forecast landing.
- In a slam, the ground under it. The slam's crater is held `POC_ROOF_HOLD` after the `horde_slam` cue at the point it was coming down (the director puts the body away the same tick).
- Plain landings don't count toward the zoom. A slam may widen it to `POC_JUG_ROOM` of what the players need, and the picture comes back in only `POC_JUG_DWELL` after the last slam.
- It's inert with `juggle.enabled` off.

## The reads (two seats, horde_check's T41 pad and setup, Reduce flashing on, look on beside look off on the same matches)

| Variant (pad) | Landings drawn | Slam landings drawn | Zoom median | Zoom turns, most in 10 s | Split opens |
| :--- | :--- | :--- | :--- | :--- | :--- |
| off (Animation's pad, 8 seeds) | 16/40 | n/a | 0.85 | 6 | 9 |
| every landing, unbounded | 34/40 | n/a | 0.79 | n/r | 19 |
| every landing, room 0.6 | 30/40 | n/a | 0.77 to 0.79 | 17 to 19 | 9 |
| every landing, room 0.6, 2 s dwell | 31/40 | n/a | 0.51 | 4 to 5 | 9 |
| off (T41, seeds 5 and 6) | 5/12 | 35/123 | 0.85 | 5 | 7 |
| slams only widen, room 0.6 (T41) | 8/12 | 59/123 | 0.67 | 5 | 7 |
| lean only (T41) | 6/12 | 46/123 | 0.75 | 3 | 7 |

Players were never off a picture in any of these.

## What it means

- On the T41 pad, slams come about once a second, and a slam point is held about 64% of the time. A widening slam look then keeps the picture wide most of the match. The EP ruled that the wrong trade (fighters drawn up to 40% smaller).
- Lean only (no widening at all) adds a third more slam landings on screen (35 to 46 of 123). But it still lowers the median zoom (0.85 to 0.75) by a route not yet traced; that has to be found before parking.
- The fight goes high, and the landings are far below. Within the calm and zoom limits, a lean-and-keep look can only see part of them. Seeing them all needs a shot of its own (the launch's way: a peak or launch shot) or a fight that stays lower. That's a design question for Game Design, Combat and Encounter.

## Lean only, traced (2026-12-20, after the EP's go)

The widening in lean-only came from the calm zoom's fit test. The zoom goes out only when a kept body can't fit its box, and a landing far below never fits. So the zoom dropped to the widest the players need, where it normally holds tighter. Fix: the look's points never size the picture; they're left out of the zoom sum and the fit test (`keep_z`).

The lean had a second problem: in the two-player view, the pair's box (0.34 to 0.76 of the height) and its re-centring (`_two_centre`) cancelled the lean. Fix: while a juggle point is held, the pair may sit anywhere in the keep box (0.12 to 0.88), with no re-centring until `POC_JUG_HOLD` (1.5 s) after the last point.

Results on the T41 pad (seeds 5, 6, 9, 10; 3600 ticks each):

| | Lean only | Look off |
| :--- | :--- | :--- |
| Slam landings on screen | 73 of 241 | 42 of 241 |
| Lying bodies on screen | 41% | 24% |
| Zoom | the same | the same |
| Split | the same | the same |
| Seats off a picture | 0 | 0 |
| Up-and-down turns (2% of the height), most in 10 s | 16 to 22 | 7 to 9 |

The picture bobs: each slam, about once a second, lands somewhere new, and the lean steps to it. Holding the box open doesn't change that (16 to 22 with the hold, 18 to 20 without).

## To pick it up

- Scratch: `zz_juggle_read.gd` (the read) and the split_rig hunks, in Camera's scratch tree `jg1`.
- Next step: trace what still widens the picture in lean-only, then park lean-only behind the juggle switch with this read as its row.
