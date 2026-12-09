# w11-target-frame: the flash re-read with the frame on, after the ground rebake

Camera, 2026-12-09. Main 5bbc5529c (cuts 1 and 2 landed, switch off; Rendering's rebake landed).

**Why.** Cut 1's look gate had one more over-line stretch in the after clip (ticks 620 to 674, both modes). It looked like the tile ground filling at another moment after the camera's path changed, but that wasn't proven, so a re-read with the frame on was owed before switch-on.

**How.**
- Two scratch copies of 5bbc5529c, both with the kept target on (`data/director/interrupts.json` `target.enabled`):
  - `rr_b`/`rs_b`: frame off;
  - `rr_a`/`rs_a`: `pieces.hordeTargetFrame` on.
- The diffs are in `scratch-switches.diff.txt`.
- The Pile-On clip is seed 39, 1200 ticks, both modes, through `tools/flash/run-pixels.mjs`. Captures ran one at a time, at below-normal priority, alongside Tools' single capture.
- The scratch page word `horde` plays seat 0 and sends seat 1 away. It is scratch only, not parked (`scratch-page-word.diff.txt`, `scratch-page-word-staged.diff.txt`).
- Three shapes:
  - **idle:** seat 0 presses nothing. This is the clip that showed cut 1's extra stretch.
  - **pointing:** page word `hpt`. Every 150 ticks, seat 0 points at the farthest body within 17 bh for 30 ticks, then presses.
  - **staged:** cut 2's S9 shape. A body is held 15 bh in front from tick 60, the stick points at it, and X is pressed at 100.
- Scripts: `rr_all.sh.txt`, `rrx.sh.txt`, `rrc.sh.txt`, `rrcmp.sh.txt`, and the `rs*` copies. Full output: `results.txt`.

**Starvation.** None. The slowest reading of the six captures ran at 11.04 frames a second (the void line is 1).

## Result

| Shape | Frames, off against on (normal / reduced) | Verdict off | Verdict on | Over-line stretches |
| :-- | :-- | :-- | :-- | :-- |
| idle | 1200 of 1200 identical / 1200 of 1200 identical | over the gate, 3 | over the gate, 3 | The same in both: 127-174 (126-211 at half scale), both modes |
| pointing | 1200 of 1200 identical / 1200 of 1200 identical | FAIL 4 | FAIL 4 | The same in both: 276-381 (239-381 normal, 276-473 reduced, at half scale) and 681-737 |
| staged | 176 frames beyond noise / 178 | FAIL 3.5 | FAIL 3.5 | The same in both: 488-544 and 1006-1065; at half scale also 304-365 (304-386 reduced), and 808-851 in reduced |

- **Cut 1's extra stretch (620 to 674) is gone.** It doesn't appear with the frame on in any shape. Cut 2's pick dwell had already made the idle clip identical on and off before the rebake. On main it is identical again.
- **Where the frame does move the picture (staged, frames 61 on), it adds no stretch and raises no count.** The same stretches over the line appear, with the same counts, in both modes.
- **Every stretch here is in main's own Pile-On clip with the kept target on.** They are there with the frame off too, so they aren't the frame's to fix.
- **The rebake's effect:** the idle clip's reduced 755-808 stretch, present in both builds before the rebake (cut 2's lt_b and lt_a2), is gone. The idle reduced clip now has only its opening stretch.

## Limits

- **The idle and pointing clips never move the picture with the frame on.** The idle seat's would-be picks don't last the 10-tick dwell. The pointing script picks bodies within 17 bh, inside the press's reach, which are framed the same with the frame off. So only the staged clip tests the frame in a picture; it is one seed and one shape.
- **No stills were taken.** These are flash reads, not a look pair. The clean look pair with the inputs drawn is still owed before switch-on.
