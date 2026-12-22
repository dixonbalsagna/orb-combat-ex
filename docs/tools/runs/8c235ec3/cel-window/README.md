# cel-window: Research's drawn-look test may open its one window (Tools, 2026-12-22)

Patch: `cel-window.patch` (sha1 e7beef25). One row in `tools/machine/window-allow.json`.

The script is not in the repo: it is in Research's scratch copy. Read in full (554 lines, sha1 5000937c7e3c): no window of its own beyond Godot's one (it draws into a sub-viewport), no process, network or `user://`, writes only into the folder it is given, and quits on every path. A script error would leave it running; the guard's time limit ends that. The guard itself demands a scratch data folder, so Orb's game data is out of reach.

The list names a path, not a content, so a later edit of the script is not re-checked. Hence "take this row out after its capture".

Checked: window guard self-test 47 of 47. No window opened.
