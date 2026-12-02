# Does the exported desktop program record itself? (A-MARKET-03)

Owner: Tools. 2026-12-01. The route is the EP's ruling: no WSL install and no window on Orb's PC; a GitHub Linux runner with a hidden display.

**Run:** GitHub, Actions, **Desktop capture (record only)**, Run workflow (by hand only; `frames` 600 to 3600, `seed`).

It exports the Linux program with Reduce flashing locked, the testers' menu set and the route check passed, packs it, and runs **the Linux reading kit's own script** on it (`tools/first-run/linux-usb-reading.sh`, trial mode, as `linux-reading.yml` does): the program is unchanged and waits at its flashing warning; the script presses "I understand, start" with ordinary keys, only on the hidden screen it made itself, and refuses to press otherwise (RL-302); it then records `frames` frames of a match with player one played by its fixed key pattern. The record prints, whole, the two-line `override.cfg` the kit puts beside its own copy of the program to set the picture's size (RL-326), taken from the kit's record. The record says the warning came before any fight and was pressed by script; a recording where it did not is a finding (G6), said in the record, and the job fails.

**Legal RL-348** allows this on its own row: the press only on the hidden screen the job started, the program unchanged, the press only in this tool, record and checksums only. It meets no gate and is no flash reading. **A clip or still ever kept from it goes to Legal first.**

**Why not nothing pressed:** the first run (46830734776) showed a locked build honours no skip word (`--bench` included, RL-206), so it recorded 2002 frames of the warning. **The movie writer does record in a release export.**

**Not the shot the page asks for:** the menus have no computer-against-computer mode, and the developer key that hands player one to the computer is off in this build.

**What is kept:** `record.json` and `record.md`, 14 days: the number of frames, their size in pixels, their bytes, one checksum over all frames, the program's checksum and size, the commit, the program's headless test hash, and whether the picture moved. **No frame, clip, sound or program is uploaded** (the recording shows fighters). `tools/clips/desktop-record-selftest.mjs` holds the workflow to that.

**What the answer will mean**

| The record says | Meaning |
| :--- | :--- |
| frames recorded, moving | the release export records its own match: a desktop clip can be made where frames may be kept |
| "recorded NO frame" | the movie writer does not record in a release export: that is the finding, and A-MARKET-03 needs another route |
| frames recorded, not moving | it records but the program did not play (a screen was waiting): the job fails and says so |

**Not covered:** no clip is made (no frame leaves the runner), so no flash check of a clip and no archive picture. The frames are at the project's 1152 by 648. The runner draws in software: this says nothing about how it looks on a person's card, nor about the Windows program.

**Already known:** the Linux first-start reading (`linux-reading.yml`) has recorded the same kind of release export with `--write-movie` after pressing past its warning, so recording is expected to work; what this adds is the program's own `--bench` match with nothing pressed, and the record in the form the shot archive can use.
