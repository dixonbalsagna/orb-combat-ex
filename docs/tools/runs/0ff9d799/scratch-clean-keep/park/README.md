# scratch-clean: every --keep counts (Tools, 2026-12-19)

The EP's brief, from Animation's report: `tools/machine/scratch-clean.mjs` read only the first `--keep`, so with `--keep a --keep b` it deleted `b`.

`git apply docs/tools/pending/scratch-clean-keep/scratch-clean-keep.patch` (checked against main at 0ff9d7998, 0 CR bytes). It changes `tools/machine/scratch-clean.mjs` and `docs/tools/scratch-clean.md`. The self-test is already a CI step.

## Until it lands

Give one `--keep` with a comma list, `--keep a,b,c`, which the current script reads in full. Or put a `<name>.keep` file beside each tree.

## What changes

- Every `--keep` counts: repeated, a comma list, `--keep=name`, a trailing slash.
- The command line is read strictly, because this tool deletes. An unknown argument (a misspelt `--keeps`), a flag with no value, a path given to `--keep` or a repeated other flag stops it, exit 2, before anything is deleted.
- On Windows a `--keep` or `.keep` name matches whatever its case.
- A `--keep` that names nothing in the scratchpad prints a note.

## Checks

Self-test 32 of 32 (4 new rows: the refusals delete nothing; every repeated `--keep` counts; the unnamed tree still goes and the empty name is noted; the parser). With only the first `--keep` counted again, as before, three of the rows fail. check-scripts-table and the Godot launch ratchet pass.
