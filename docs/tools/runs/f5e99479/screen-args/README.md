# screen-args: the content screen refuses a file name (Tools, 2026-12-21)

Apply `screen-args.patch`. `node tools/content-screen.mjs some/file` now says it takes no file names and exits 2; it used to ignore the name and scan the whole tree. No script or workflow passes one. Self-test 37 ok.
