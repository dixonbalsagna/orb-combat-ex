# cel-window-read2: the capture row's note names the script as read the second time (Tools, 2026-12-22)

Patch: `cel-window-read2.patch` (sha1 6a5fe7fb), only the note in `tools/machine/window-allow.json`. Applies on 0783d710b, and on main once the row is there.

Read: `cel_test.gd` sha1 66cbd344c20c (625 lines). No process, network, window of its own or `user://` path; it writes only in the folder given (PNGs, `check.json`, `.rgb` clips); it quits on every path it takes (a script error would leave it to the guard's time limit); the new read is `data/art/sky.json`, read only.

Also checked, the rest of what runs: of 1142 code files in the test's tree, only four are not versions git has: `cel_test.gd`, `cel_bake.gd` (mesh arithmetic only), `fighter_cel.gdshader` and `fighter_body.gdshaderinc`.

The guard does not compare the sha1. Whoever runs the window checks it first.
