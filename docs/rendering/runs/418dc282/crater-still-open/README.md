# Park: crater-still-open (Rendering, 2026-12-21)

`crater_still_check` failed 3 rows in Orb's state on main from `ff7ef3276` on: back 5.99 units, still p99 6.12 px against 6.0 (worst frame 54 px), shake 0.0964 units. That commit changes no drawing code. It adds the six Pile-On switches to Orb's state (`tools/trial-switches.json`), and turning them on fails the check. **No crater quivers. The check was measuring two things it shouldn't.**

## What the check measured

- **back and still: craters opening.**
  - On the frames the check counts as quiet (the ground's version, the bowls, the store's records and the swing all unchanged), only the drawn bowls' term moved. The field height didn't, and the points' places moved with the camera as they should.
  - A bowl's depth grows over `RenderLook.TILE_BOWL_OPEN` (0.25 s, 15 frames) from its record's time. The check waited for its own crater to open, not for the craters the play digs.
  - With the juggle on, the Pile-On's landings dig craters near the check's own. Each one's 15 frames of opening counted as quiver: rim up, middle down, in a quarter of a second. That is a crater being made, as designed.
  - The juggle alone off: back and still pass. Any one of the other five off: still failing.
- **shake: something still easing when the sim is held.**
  - The row read its base and then shook the camera, with the sim held. What moved was 0.1 units, far below a pixel.
  - After 30 still frames nothing moves any more (0.00000 units), and the shake then moves nothing.
  - So it was a movement finishing when the sim was held, not the shake. Which ease it was isn't identified; with the juggle off it was 0.0223 units. The steady lens (F1) holds.

**Is it visible?** No. The craters opening are the game's own 0.25 s crater, and the settle is a tenth of a unit. Orb's play page line, "Craters no longer quiver", holds for the copy 790c2477d.

## What changed

`render/tools/crater_still_check.gd` (the check only; nothing in the game changes):
- rows 2 and 6 count a frame as quiet only when every drawn bowl is open (`_all_open`);
- row 4 reads its base after `SETTLE` (30) still frames;
- the header says why.

## Checked

On HEAD `d681c9dcd`:

| State | The check | `--negative-control` (rows 2 to 4) | `--negative-swing` (rows 6 and 7) |
|---|---|---|---|
| Orb's state | 0 failed | exactly 3 (still, pan, shake) | exactly 2 (swing, edges) |
| Main's data | 0 failed | exactly 3 (still, pan, shake) | exactly 2 (swing, edges) |

**Bisect** (Orb's state applied with `tools/orb-state.mjs` from main to a scratch clone at each commit):
- `9b7183f7f` passes;
- `ff7ef3276` (the next commit), `d5e1a42ab`, `a37b0e39f`, `790c2477d` and HEAD fail, with the same three numbers.

The shake row still fails with the lens's F1 off (`--negative-control`), so the settle hides no shake.

`apply.patch`: 1 file, cut on HEAD's copy; applies on HEAD `418dc2825` (check only).
