# dev-keys-uid: the missing .uid for render/tools/dev_keys_check.gd

Rendering, 2026-12-07 (the EP's word). `render/tools/dev_keys_check.gd` landed in 23d321197 without its `.uid`, so every import writes one into the working tree, and it shows as an untracked file.

`dev-keys-uid.patch` (7 lines, sha1 56bb60f3) adds `render/tools/dev_keys_check.gd.uid`, one line: `uid://cv7ihdehujn3p`. It applies on HEAD f27e3e6eb, alone or with `tile-fill` and `boot-by-path`. 0 CRLF.

- The value is the one Godot wrote. Three separate imports of fdc0ed4dc (three scratch trees, each imported fresh) wrote the same one, and the trees' later imports kept it.
- No other file in the repository uses it (`git grep` finds none).
- The format is the other `.uid` files': the uid and a newline.
- The check ran with it present in both gate runs of `tile-fill` and `boot-by-path` (`dev_keys_check` exit 0; `docs/rendering/runs/fdc0ed4d/tile-fill-boot/readings.txt`).
- Nothing reads it but Godot's own resource table: no scene refers to this script, which is run with `--script`.
