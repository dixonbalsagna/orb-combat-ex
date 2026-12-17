# Pile-On flash marks, re-made from Rendering's record (Tools, 2026-12-17)

The EP's brief: use Rendering's numbers (docs/rendering/runs/3a3f3094c/lead-recut/README.md; HEAD 3a3f3094c, Orb's state, 960x540 and 1024x768, full and half scale, both modes) to correct `tools/flash/sources.json` `pileonClips`. No new reads. One file; apply `pile-on-marks.patch` (checked on 500033ae5, 0 CR bytes). Frozen until the EP commits it.

| clip, reduced mode | was | now | from the record |
|---|---|---|---|
| town-night-2p | fail (read 5) | **pass** | 1 / 2 (area 2) |
| town-noon-2p | fail (3.5) | **pass** | 2 |
| towers-night-2p | fail (4) | **pass** | 1 |
| town2-night-2p | fail (4) | **pass** | 1 / 1.5 |
| scatter-night-2p | pass | **fail, Camera** (read 3) | 2.5 at 960 full; 3 at 1024 half, OVER GATE |
| apart-night-2p | fail (read 4) | fail, Camera, **read 3** | 3 at 960 full OVER GATE; FAIL at 1024 half (area 4) |

The normal-mode marks stay as they are: scatter fail (read 5; the record reads 4 / 5), apart fail (read 3; the record reads 3 at 1024), the other five pass (the record agrees). The `why` of each clip says what changed and where it came from. The one-player clips are not in the record; `pileon-flight-1p`'s reduced fail (read 3) and the other two stay as marked. `_pileonClips` says which marks are from which read.

`known-fails.mjs --check` ok: 20 clips, 5 expected to fail (scatter and apart in both modes, flight-1p reduced), each with its owner and `read`. known-fails, held-camera and release-pass self-tests and `validate.js` pass. Not run: any pixel read.

Note for Camera: scatter's reduced mode failing at 1024 half is the new fail to chase (Rendering calls the old pass "a slip").
