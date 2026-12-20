# The movegen test skips folders (Tools, 2026-12-20)

The EP's note: `node tools/movegen/test/run.mjs` fails on this PC only. It copies `docs/combat/pending/movegen/` and reads every entry as a file; an untracked `__pycache__` folder there (left by Combat's Python reference) gives `EISDIR`. CI has no such folder.

`git -c core.autocrlf=false apply docs/tools/pending/movegen-dirs/movegen-dirs.patch` (one line of `tools/movegen/test/run.mjs`, 0 CR bytes, on 03828966b).

Checked in a scratch clone with a planted `__pycache__`: the test fails before the change and passes 38 of 38 after it; it also passes without the folder.
