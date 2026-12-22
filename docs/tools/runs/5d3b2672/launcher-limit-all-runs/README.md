# launcher-limit-all-runs (Tools, 2026-12-21)

The EP's brief (Rendering's finding: a scene run asked to stop at 360 s ran 1 h 42 min): `tools/godot-run.sh` guarded only `--script` runs, yet read `--time-limit` and `ORB_RUN_TIMEOUT` on every run and ignored them.

## What changes (3 files)
1. `tools/godot-run.sh`: a limit that is ASKED FOR (`--time-limit N`, or `ORB_RUN_TIMEOUT` set non-empty) is kept on every run: scene run, import, export, `--program`. It is the clock only (no log watch), exit 124 and the same STOPPED message. No limit asked for: the exec path with no clock, as before (the 7200 s default stays for `--script` runs). `0` or `none` is no limit. A limit that is not a number is refused (exit 2) on any run; `limit_secs` sets a variable rather than being a `$( )`, since a `refuse` inside a substitution would only end the substitution. `guarded_run` takes the log-watch flag as an argument (1 for `--script` runs as before, 0 for the rest). The header says so.
2. `tools/godot-run-guard-selftest.mjs` (25 to 34 checks): 9 rows for (1) and (3): scene run stopped by the flag, by the variable; import and `--program` stopped; a scene run's compile lines do not stop it; a scene run inside its limit passes untouched; no limit asked: no clock; `--time-limit 0`; a non-number refused on a scene run; and the tree rows below. Shown: the 6 stop/refuse rows fail on the old launcher (6 of 34 failed) and all 34 pass on the new.
3. `docs/tools/godot-launcher.md`: the rule, and the one trap (a shell that exports `ORB_RUN_TIMEOUT` now also ends a long export or import at that time: unset it or pass `--time-limit 0`).

## (2) Does killing the stub reach the engine after exec, on Windows, the whole tree?
Measured on this PC (no Godot; a stand-in of three native processes below the launcher: a `.bat` starting a node that starts a node, as the console build's wrapper starts the engine):
- the exec path (a scene run, no limit): a TERM to the launcher ended the engine AND its child. Yes.
- the guarded path: the time limit on a `--script` run and on a scene run ended the engine AND its child. Yes.
- Before the change the same scene run with `--time-limit 4` was still alive after 8 s, both processes (the finding itself, reproduced).
Self-test rows hold all three. NOT measured: the real Godot console wrapper (a real engine run waits for the machine after Orb's LAN session, about 19:00); the self-test's `ORB_GUARD_REAL_ENGINE` rows can be run then. A KILL of the launcher alone still cannot reach the engine (documented before; unchanged).

## Checked
Self-test 34 ok; lint-godot-launch selftest 28 ok; content screen 0 failing; the patch applies on the HEAD of 2026-12-21. No Godot, no CI change. Callers that pass `--time-limit` to a scene run (docs/director/tools/run-checks.mjs passes it only with `--script`; others were not searched beyond the repo's scripts) now get the stop they asked for.
