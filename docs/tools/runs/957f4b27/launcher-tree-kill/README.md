# launcher-tree-kill: a stop takes the engine's whole tree on Linux (Tools, 2026-12-21)

`launcher-tree-kill.patch` (sha1 3061fb58), on main at d81369b8c. Fixes main's red CI (from `launcher-limit-all-runs`, 1a6cbb1f3). **Not proved on Linux yet**: see below.

## What was wrong

**The launcher, not only the test.** On Linux and macOS its `kill` reached the engine alone. Godot's own children (`OS.create_process` starts them in sessions of their own) lived on. Real runs do start children: `sim/core/tools/batch.gd`, `fork_check.gd`, `replay_xproc_check.gd`, `net/tools/two_pc_check.gd`, `enet_check.gd`. On Windows, Git Bash's kill already takes the tree, and the test's child was also tied to Node's kill-with-parent job, so it passed there whatever the launcher did.

## The fix

- `tools/godot-run.sh`: the three stops (time limit, TERM to the launcher, compile-failure) find the engine's descendants by parent id before killing, then stop them all. Under Git Bash the list is the engine alone, as before.
- The self-test: its child is now `detached`, as Godot's are; new checks for a TERM on a `--script` run and for the compile-failure stop.
- **Left as is:** the exec path (no `--script`, no limit asked). There the launcher *is* the engine, so a TERM does what it would do to the engine started by hand. The tools that start children are all `--script` runs; on Linux the test now asks only that the engine dies there.

## Checked

Windows: self-test 36 ok. The tree walk on a made process list: right pids. Patch applies.

## The proof on a runner (the EP runs it; directors don't push)

A commit of exactly this patch is ready in Tools' scratch clone (the full path is in the report). Pushing it to a branch runs all of CI there; deploy is gated on main:

```
git -C "<Tools scratchpad>/g1/k83" push https://github.com/dixonbalsagna/orb-combat-ex.git HEAD:refs/heads/proof/launcher-tree
```

Pass: step "A script run cannot hang silently" green in job "Flash analysers and scripts (self-tests)". Delete the branch afterwards.
