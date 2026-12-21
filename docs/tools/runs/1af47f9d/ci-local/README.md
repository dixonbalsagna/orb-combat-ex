# tools/ci-local.mjs: the CI steps that need no Godot, run locally (Tools, 2026-12-20)

For the EP, after CI went red on 17e5eeb55 for the launch lint, which the `data` job does not hold. One patch, `ci-local.patch` (new `tools/ci-local.mjs` and `tools/ci-local-selftest.mjs`, one data-job step in `ci.yml`; applies on eb386f02a). Frozen until you commit it.

`node tools/ci-local.mjs [--jobs data,flash-selftests,qa,sim] [--timeout 600] [--list]` reads `.github/workflows/ci.yml` and runs, one after another, every step of those jobs whose `run:` is one line starting `node ` (quoted or not). It skips what cannot run on a PC: a Godot or `$variable` line, a browser (`--require-browser`), the network, and the tools that refuse a working checkout (orb-state, webrtc unpack, the director checks). It prints only the steps that failed, with the lines that look like the cause, and exits 1 if any did. Run it in a **clean clone of main with the park applied**.

**First run, on a clean clone of eb386f02a:** 89 of 89 steps ok in 22 minutes on a busy PC (5 skipped). So main has no hidden red in those four jobs. It includes the launch lint (`Game launches`, in `flash-selftests`), which is the one that was missed. `--list` prints what it would run (88 steps) without running.

`ci-local-selftest.mjs` (4 checks, a data-job step): the default jobs give dozens of node-only steps; the launch lint is among them and is in `flash-selftests`, not `data`; what needs Godot, a browser, a variable or the network is skipped; a made-up workflow shows only the named jobs and single-line node steps are taken.

From now on my parks run it before they are reported. Not covered: the jobs that need Godot (the horde, parity, net and flash jobs themselves) and anything on a variable; the browser self-tests. `check-scripts-table` and the launch lint are green with the new files.
