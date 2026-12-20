# The hand-run Mac check (Tools, 2026-12-20)

The EP's brief: an Apple silicon CI job, by hand only, text only, nothing kept (checklist row M3), with a probe for whether a runner can draw the program (G21, RL-429).

`git -c core.autocrlf=false apply docs/tools/pending/mac-check/mac-check.patch` **after** `friend-preset` part 1 (0 CR bytes). Adds `.github/workflows/mac-check.yml` and `tools/friend-state.mjs`, and a paragraph in `docs/tools/macos-package-plan.md`.

Run it: Actions, "Mac check (Apple silicon, numbers only)", Run workflow.

## What it answers

1. Does the GDScript sim give its golden vectors bit for bit on ARM.
2. Do ARM and x86 give the same match hash and the same two-processor report, in the friend's state.
3. Does the exported app start on Apple silicon (the ad-hoc signature) and play the same match.
4. Do the switches, the lock and the no-music read back from the Mac package.
5. Can the runner draw it at all (the movie writer on its first screen; frames counted, then deleted).

## G21 is not done by this

G21 needs the Mac program's drawn frames through a match, read for flashes. If step 5 draws, the next step is to press past the warning by script (RL-302's conditions; on macOS that is synthetic key presses, which may need a permission the runner has or has not), record a match, run the analyser on the runner and print numbers only. A saved report for row M4 can come from the same run. If step 5 draws nothing, the EP takes it back to Legal.

## Checked

check-workflows (21 files), workflow paths, workflow shell; the data job 41 of 41; `friend-state.mjs apply` on a plain copy of the tree (40 switches, music excluded, routes check ok).

**Not run:** the workflow itself (it runs only on GitHub), and `friend-state.mjs read` (it needs an exported pack).
