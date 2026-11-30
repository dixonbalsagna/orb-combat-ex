# signaturedummy-RIVAL-REFERENCE-normal on main 23aa0098: the camera's share of the worst second

Camera, 2026-11-30, the EP's item (b). Scratch tools only, no Godot.

## The capture

One guarded capture (`s23_job.sh`, `gc_cap.sh`: Tools' run-pixels, below normal, 2275 s), worst of 4 readings at 960x540: **3.5 / 4.5 / 3, FAIL** (`capture-reading.txt`). The worst second is ticks 4959 to 5013.

## The method (`turn_share.js`)

1. **The analyser's own detector and pooling.** `tools/flash/wcag.js`'s detector, with its pooling and second count copied, runs on the kept frames at the analyser's scale (480x270) from tick 4840. Its memory is bounded, so from 4900 on its turns are the full clip's. It reproduces the full clip's worst second exactly: 3.5 from 4959, with the same eight changes.
2. **Each pane's camera motion.** On each tick the split's divider is found. Each pane's picture motion against the last tick (a zoom and a shift) is estimated from the frames, then refined by up to 2 px per 16x16 block for depth.
3. **Classifying each turned pixel.**
   - **Camera:** the motion-compensated last frame has the pixel's value (within 0.05 linear luminance) and the plain last frame doesn't, or the picture was brought in from outside the last frame.
   - **Rest:** everything else: the beam, sparks, fighters, pointers, the HUD.
4. **The re-count.** The pooling and the second count are re-run on three mask sets: all turns, camera turns only, and the rest only.

## The result

| Mask set | Worst second | Changes |
| :--- | ---: | :--- |
| All | 3.5 (from 4959) | 4959u 4987u 4997d 4999u 5001d 5007u 5012d 5013u |
| Camera only | 1 | 4996d 5009d 5014u |
| Rest only | 1.5 | 4987u 4999u 5002d 5008u |

- The same at tolerance 0.03, 0.05 and 0.07 (`turn-share-tol*.json`).
- **Share of turned pixels explained by the camera:**
  - 43% over the eight counted ticks;
  - 52 to 53% over 4959 to 5018.
- **Per counted tick:** 4959 23%, 4987 8%, 4997 59%, 4999 45%, 5001 44%, 5007 61%, 5012 68%, 5013 64%.

## What happens (`turn-table-tol0.05.txt`)

- **4959 and 4987, camera still.**
  - 4987 is the beam's brightening: 31,700 px up in one tick, 8% camera.
  - 4959 is a smaller beam change.
- **4989 to 5004, the one view pans** 2 to 12 px a tick at 960 wide. That's at most 1.3% of the width, calm, well under the travel budget. About 40 to 65% of each tick's turns are that pan across the tower and the glowing crater.
- **5005, the split opens.** The divider sweeps from x 242 to 145 (480 scale) by 5020.
  - Pane 1 chases the hit fighter at 22 to 40 px a tick (2.3 to 4.2% of the width) and zooms out 2 to 4% a tick.
  - Pane 0 pans 6 to 12 px a tick, then holds.
  - 60 to 70% of these ticks' turns are camera.

## Reading it

- Neither part alone reaches the gate:
  - the camera's turns alone count 1;
  - the rest alone counts 1.5;
  - together they count 3.5.
- The fail is the two together:
  - the beam's brightening (4987) starts a run;
  - the pans over high-contrast scenery (the one view from 4989, then pane 1's opening chase from 5005) give the alternating changes that follow.
- Without the camera's turns, the second would read 1.5, which is under the 2.5 gate.

## Limits

- **A frames-only estimate.** Anything that moves with the scenery counts as camera, including a beam fixed in the world while the camera pans across it. Parallax beyond 2 px is counted as rest.
- **"Rest only" is the turns with the camera's taken out,** not a re-render with a still camera. A still camera would also not bring new scenery into view.
