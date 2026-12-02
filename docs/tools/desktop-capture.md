# Does the exported desktop program record itself? (A-MARKET-03)

Owner: Tools. 2026-12-01. The route is the EP's ruling: no WSL install and no window on Orb's PC; a GitHub Linux runner with a hidden display.

**Run:** GitHub, Actions, **Desktop capture (record only)**, Run workflow (by hand only; `frames` 600 to 3600, `seed`).

It exports the Linux program with Reduce flashing locked and the route check passed, as a package is made, then starts it on a hidden screen with `--write-movie` (a PNG per frame, `--fixed-fps 60`) and `-- --seed=N --frames=N --bench`: the program's own computer-against-computer match, with nothing pressed.

**What is kept:** `record.json` and `record.md`, 14 days: the number of frames, their size in pixels, their bytes, one checksum over all frames, the program's checksum and size, the commit, the program's headless test hash, and whether the picture moved. **No frame, clip, sound or program is uploaded** (the recording shows fighters). `tools/clips/desktop-record-selftest.mjs` holds the workflow to that.

**What the answer will mean**

| The record says | Meaning |
| :--- | :--- |
| frames recorded, moving | the release export records its own match: a desktop clip can be made where frames may be kept |
| "recorded NO frame" | the movie writer does not record in a release export: that is the finding, and A-MARKET-03 needs another route |
| frames recorded, not moving | it records but the program did not play (a screen was waiting): the job fails and says so |

**Not covered:** no clip is made (no frame leaves the runner), so no flash check of a clip and no archive picture. The frames are at the project's 1152 by 648. The runner draws in software: this says nothing about how it looks on a person's card, nor about the Windows program.

**Already known:** the Linux first-start reading (`linux-reading.yml`) has recorded the same kind of release export with `--write-movie` after pressing past its warning, so recording is expected to work; what this adds is the program's own `--bench` match with nothing pressed, and the record in the form the shot archive can use.
