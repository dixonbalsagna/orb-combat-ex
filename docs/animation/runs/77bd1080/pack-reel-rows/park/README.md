# pack-reel-rows (Animation, 2026-12-15)

Park for the EP's whole anim_check in Orb's state (14 failed, all "pack reel" and "flurry half"). Test-only: one file, `render/anim/tools/anim_check.gd`. No picture changes, so no look gate.

## Not from the charging stack

On 271c6f60e in Orb's state the two sections gave the same 14 failures, number for number, with and without charge-chase, computer-sees and hold-is-a-charge. They are not in the CI push set, so nothing had run them on HEAD.

## Causes (all in the rows)

| Fails | Cause |
|---|---|
| 10 pack reel | The rows turned the head's reading by the body's facing, but the sockets are already the body's own space. It passed while the struck body happened to face +1; it now faces -1, so every reading was mirrored ("head -19.2 behind"). The drawn reel is right: thrown back, then doubled over |
| 2 pack reel (lights 8 ticks apart) | The generic hit reaction under the reel is drawn with variety; which blows came before picks it, and the pack's pace moved that. 7.5 lower against 8 wanted |
| 1 flurry half | The half's move was measured from where the body settles 13 ticks on. A struck body is held and settles a few units further forward than it stood, which counted as the half's move (15 of 32 units). From the stance the blow found it is about 9 of 29 |
| 1 flurry half | "The third whole light throws back like the first" wanted its hands within 8 units of the first's; they are 11 (54 and 65), the folded pose is at 34. It starts from a different stance |

## Changes

- `_pr_run`, `_fh_run`: no turn by the facing.
- `_fh_move`: measured from the stance before the blow.
- `_test_pack_reel`, `_test_flurry_half`: hit-reaction variety off while they run, restored after.
- The third-light row: nearer the first's hands than the second's, and still 14 or more above the second's.

## Checked

- The two sections: 0 failed in Orb's state on 271c6f60e with and without the stack, on main's data, and in Orb's state on 77bd10806 (stack and own-ending landed).
- Fault put back (a half's weight 0.3 to 0.9): the half row fails (25.9 of 27.7).

## Not checked

The whole anim_check, a person's play.
