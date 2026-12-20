# The hash trace in the Mac check (Tools, 2026-12-20)

The EP's brief: run Simulation's `sim/core/tools/hash_trace.gd` in `mac-check.yml` and compare it with x86, in both states.

`git -c core.autocrlf=false apply docs/tools/pending/mac-trace/mac-trace.patch` (0 CR bytes; `mac-check.yml` and `docs/tools/macos-package-plan.md`). **Lands with or after `docs/sim/pending/hash-trace/`.**

## What the run does

| Job | Steps |
| :--- | :--- |
| x86 | the trace on main's data, then in the friend's state; the lines go to the Mac job as job outputs (about 10 KB each) |
| Mac | the same two traces, each compared with x86's lines |

A difference prints the first differing lines (match and tick), marks the step summary, and **fails the run at its end**, so the export, the app and the draw probe are still read. A trace that didn't run fails it too.

The dispatch stays by hand. It adds about 2 to 4 minutes to a 22-minute Mac job.

## Checked

The new steps' own shell text, run here: on main's data and in the friend's state the lines compare as the same (digests 1e2e33a07ad2305e and d0e80ece62e043ed, 305 lines, 5 matches, about 50 s a run); an x86 trace with one altered line reads DIFFERENT and shows it; the last step passes on two "same" and fails on a difference or a trace that never ran. Workflow checks pass with `hash-trace` applied.

**Not run on GitHub or on a Mac:** dispatch `mac-check` after it lands.
