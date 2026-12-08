# horde-tail: the horde read's rows over the 15-tick out-of-picture line

Built on main fdc0ed4dc. Two files, both Camera's own: `render/camera/split_rig.gd` and `render/camera/camera_params.gd`. Horde matches only (`_horde`); a plain match runs exactly as before.
Apply from the repo root with `git -c core.autocrlf=false apply docs/camera/pending/horde-tail/horde-tail.patch`.
It stacks with rush-closing in either order and gives the same file. Their conditions don't overlap: rush-closing acts only while a split opens or closes, horde-tail's cap only in one view.

## The six rows (window 9's 1,000-run read, docs/camera/runs/0fee9b54/horde-camera/)

Traced on fdc0ed4dc with `horde_view_read --trace`:

- **Pack rows (270, 366, 787, 887, 966).** A pack body comes into reach, often diving in fast, and its weight in the framing set climbs at MANY_RATE, 0.025 a tick. That is 40 ticks to full weight, so the frame widens for him too late.
- **Seat row (715).** It happens in the opening seconds, when no split comes. The soft catch matches a rush's speed (68 units a tick). The rush stops dead at tick 52 when its target is knocked away, but the catch brakes at its own rate. It coasts 280 units past the pair while they walk apart, and a seat is out for 19 ticks.

## The fix

1. **Faster join for in-reach bodies.** A pack body in reach gains weight at MANY_REACH_RATE, 0.1 a tick (10 ticks), in the one view's set and in a pane's. Leaving still eases at MANY_RATE.
2. **A cap on the soft catch in one view.** In a horde match's one view, the soft catch may carry the picture from its aim only as far as keeps both seats OPEN_KEEP inside its edges (`_seat_room`). The catch's own law then brakes in time.

## Proof (scratch: rj = fdc0ed4dc, hf1 = rj + the patch)

| horde_view_read, runs 0-1000 | window 9 (0fee9b54) | fix |
|---|---|---|
| over 15 ticks out | 6 (5 pack, 1 seat) | 1 (run 787, 17 ticks) |
| pack seen | 99.73% | 99.93% |
| seat out, max | 19 | 12 |
| largest step (limit 0.5) | 0.399 | 0.376 |
| largest seam step | 0.042 | 0.038 |
| parked ticks / sim finds | 0 / 0 | 0 / 0 |

Run 787 stays at 17 ticks, and it is not this tail. Its body's weight is full by tick 2864 with the fix, and the soft catch isn't the limit (a vertical cap was tried and changed nothing, so it was dropped).

What holds him out is the one view's own height rule. One seat flies 500 units above the other while the pack body dives 40 units a tick below them both. The target height (the fighter plane at 0.7 of the screen) and the zoom's ease leave his chest under the frame's bottom edge until the zoom has gone out. Changing that rule would touch every match, so it's left as is.

On hf1, the camera suite passes all 20 checks (launch_shots 1081, swing_read 14420, chase_rush 254, split_sweep passed). Rendering's 25 gates plus horde_draw_check all pass, and the two-fighter ratchet is ok. Records are in `docs/camera/runs/fdc0ed4d/horde-tail/` (results.txt, read-1000.txt).

## Look gate

The web page can't start a horde match on its own, so both sides used the scratch page word `horde`. It comes from window 9's horde look gate: three lines in `render/tools/flash_capture.gd`, not parked. Seat 0 is present but idle and seat 1 is away, so this is an "alone" match. The two web exports were lgh_m (main) and lgh_f (main + this patch). Captured with run-pixels: ai-39, the first 240 ticks, both modes.

The flash read passes on both sides and is the same: 0.5 / 0.5 / 0.5 in each mode.

The halves differ from frame 35, when the first pack body comes into reach (the faster join engages), and identically in both modes. The seat room can't engage on this page, because it needs two seats.

Side-by-sides (main left, fix right) are in `docs/camera/img/default-view-stack/horde-tail/` (git-ignored): stills at 30, 38, 44, 53 and 67 plus a GIF, normal and reduced.

What to look for:

- **From frame 35.** The fix leans toward the attacking pack body about 25 px sooner, at the same size.
- **Frame 53.** A knocked-down body at main's left edge, already half cut there, is out of the fix's picture a moment sooner. It isn't in reach, so it isn't framed.
- **Frame 67.** Main shows three edge pointers and the fix one: the in-reach bodies are in the picture.
