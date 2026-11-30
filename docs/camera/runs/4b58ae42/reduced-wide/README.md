# reduced-wide: lever (c) tried and stopped, not parked (main 4b58ae42)

Camera, 2026-11-30, the EP's brief: with Reduce flashing on, widen the frame so scenery is smaller on the screen and a pan turns fewer pixels a tick. The brief said to stop and say so if it didn't move the readings. It didn't, so this is a record, not a park. Nothing here changes main. The game code is unchanged from 4b58ae42 to eac8b4d4.

## The try (`reduced-wide.try.patch`)

- **One widening:** with Reduce flashing on, every size target the rig sets (the one view, the panes, the read sizes and the shots) is multiplied by 0.8929. That gives 12% more field.
- **Readability:** the pixel floor for a small fighter is not scaled, so the widening gives way where the floor binds.

## Fighters stay readable (clip_digest, drawn body height at 1280x720, Reduce flashing on)

| Clip | Median, main → wide | 10th percentile | Under 40 px | Launched body median |
| :--- | :--- | :--- | :--- | :--- |
| signaturedummy RIVAL | 117 → 106 px | 69 → 62 px | 0% → 0% | 66 → 59 px |
| ai-104 | 93 → 86 px | 66 → 62 px | 0% → 0% | 71 → 64 px |
| ring, four RIVALs | 117 → 106 px | 72 → 65 px | 0% → 0.3% | 72 → 67 px |

- Fighter-ticks outside the picture went down on all three: 185 → 165, 245 → 202 and 14 → 11.

## Camera suite

All 18 camera checks and split_sweep at standard pass on the wide build.

## Flash (`flash-readings.txt`)

Worst of 4 readings, Reduce flashing on, one guarded capture at a time, below normal priority:

| Clip | Main (primary / area -15% / 2 s memory) | Wide | Verdict |
| :--- | :--- | :--- | :--- |
| signaturedummy-RIVAL-REFERENCE-reduced | 3.5 / 4.5 / 3.5 | 3.5 / 4 / 3.5 | FAIL → FAIL |
| ai-104-reduced | 4.5 / 4.5 / 3.5 | 3.5 / 4 / 3.5 | FAIL → FAIL |
| ring-PROTAGONIST-RIVAL-RIVAL-RIVAL-RIVAL-reduced | 2.5 / 3 / 2 | 2.5 / 3.5 / 2.5 | PASS → FAIL |

- **No failing clip passes,** and ring goes from PASS to FAIL.
- **The worst seconds:**
  - signaturedummy's is the same one, from 4987: the beam's brightening, then the pans.
  - ai-104's moved from 3457 to 3556.
  - ring's moved from 978 to 1752.
- **Likely why (not measured):** a wider field brings more bright and dark scenery into each pane. The smaller pixel turn per tick is paid back in more of the screen changing at once.
- **One difference between the captures:** main's signaturedummy reading was worst at scale 2 and the wide build's at scale 1. The other two clips were both worst at scale 1.

## Still

The labelled BEFORE | AFTER stills (ai-104 at 3470 and signaturedummy at 4995) show fighters, so they are kept out of the repo, in the Camera session's scratch folder.
