# run-time-limit: a `--script` run started through the launcher cannot hang silently

Tools, 2026-12-09. The EP's brief, from Rendering's finding: a feet_check whose script did not compile sat idle for 7.7 hours.

**Park against main b2f45a591. Nothing is applied. No shipped game code.** Two patches, because `export-guard` also edits the end of `tools/godot-run.sh` and the two hunks touch:

| File | Applies to |
| :--- | :--- |
| `run-time-limit.patch` | main b2f45a591 alone |
| `run-time-limit-after-export-guard.patch` | main with `docs/tools/pending/export-guard/export-guard.patch` already applied (it keeps export-guard's temp-folder block and adds this on top) |

Apply one of them, not both. Each was applied to a clean archive of main (and, for the second, after export-guard) with `git apply`, and the launcher self-tests pass on the result. Both change: `tools/godot-run.sh`, `tools/godot-run-guard-selftest.mjs` (new), `docs/tools/godot-launcher.md`, and one CI line in `.github/workflows/ci.yml`.

## What it does

A `--script` run (also `-s`) is now watched. Imports, exports, `--program` runs and runs with no `--script` still `exec` the engine, unchanged.

| | Stops the run | Exit code |
| :--- | :--- | :--- |
| A script that did not compile | a log line that starts with `Parse Error:` (with or without `SCRIPT ERROR: `), `Compile Error:`, `ERROR: Failed to load script`, or `ERROR: ... Compilation failed`. The engine is stopped at once; the launcher prints `godot-run: STOPPED: ...` after the log | **3** |
| The time limit | `--time-limit <s>` (first arguments, beside `--fresh`), else `ORB_RUN_TIMEOUT`, else **7200 s**. `0` or `none` turns it off | **124** |

- Output passes through line by line, stdout and stderr each on its own descriptor, as before. `ORB_RUN_LOGWATCH=0` turns the log watch off (no known check needs it).
- A TERM, INT or HUP to the launcher (a `timeout` around it, a TaskStop) stops the engine too.

## The default, and the longest steps measured (acceptance 1)

7200 s. Four times the longest single step, so a run starved by other sessions still fits; a hang now costs two hours at most, not 7.7.

| Longest single steps | Time | Source |
| :--- | :--- | :--- |
| p120 half of the net-7 row | 30.8 min | CI run 47067731910 (ci.yml comment) |
| Bark reads | 26.4 min | CI run 45069273235 |
| Fight and camera log of 42 clips (one Godot process) | about 25 min | my run on 86d0af0cb, 8 December, on this PC |
| GDScript parity | 13.2 min | CI run 45053322332 |
| Desync pair 9.4 min, camera checks 8.8 min, two states 7.2 min | under 10 min each | the same ci.yml comments |

These are the recorded measurements, not re-timed today: re-timing the gate would break the quiet window. If a step runs longer, `--time-limit N` on that call.

## CI steps that would hit the new default (acceptance 4)

None. Most CI steps run `$GODOT` directly and are not affected at all. The ones through the launcher are `restart_check` (two phases) and `text_size_check` (seconds each, ci.yml lines 718 to 721) and `stretch_causes` in linux-reading.yml (already under `timeout 3600`, which fires first). The EP's gate (`docs/ep/gate/run-gate.sh`, `render-gates.sh`) runs every step through the launcher; its longest recorded step, parity, is 13 minutes in CI, and `flash_worst` plays clips of 28 to 55 s each there (its own total is not in a ci.yml comment). No CI step tolerates a `Parse Error` line on purpose (`tools/gate-allow.json` does not exist and no step passes `--max`).

The patch adds one CI step beside "Game launches": `node tools/godot-run-guard-selftest.mjs`, stand-in engines, no Godot, about 80 s on this PC.

## Proof (acceptance 2 and 3)

`node tools/godot-run-guard-selftest.mjs`: 22 checks with stand-in engines (shell scripts that print what Godot prints), 26 with `ORB_GUARD_REAL_ENGINE=<console exe>` (four more against the real engine in a scratch project of one idle scene and five scripts). All pass. Run against the old launcher, 14 of the 22 stand-in checks fail (every compile, time-limit and leftover-child check; a hung stand-in is cut off by the test's own 60 s timeout) and the 8 negative controls still pass, so the test discriminates.

| Case | Before | Now |
| :--- | :--- | :--- |
| Negative control: a good script | exit 0, its output | **exit 0, its output intact** (real engine and stand-in) |
| A script with a parse error (real engine) | exit 1 | **exit 3**, error in the log, in about 1 s |
| A script whose `preload` does not compile (real engine) | **prints errors, runs on, exit 0** | **exit 3** |
| A script that is not a main loop (real engine): the main scene idles and the log has no line at all | hangs for ever | **exit 124** at the limit (7 s with a 6 s limit) |
| Stand-in: compile errors in the log, then the engine sleeps | hangs | exit 3 in under 30 s, engine process gone |
| Stand-in: silent hang, limit by flag, by `ORB_RUN_TIMEOUT`, flag beats variable (`0` = none) | hangs | 124, 124, and a slow good run passes |
| The words "Parse Error" inside a sentence, a warning that says "Compilation failed" | n/a | not stopped |
| An import that prints compile lines | n/a | not watched (its own exit code) |
| TERM sent to the launcher | n/a | engine gone, exit 143 |
| A child the engine leaves holding its output open | n/a | launcher returns about 5 s after the engine exits |

## What I could not reproduce

Rendering's exact hang, the main scene running after a compile failure, did not happen on a toy project: a plain parse error exits 1 in about 1.4 s there. The two failures I could make silent are above (the dependency that runs on with exit 0, and the script that is not a main loop). The guard covers the main-scene case by either route: the log lines when there are any, the time limit when there are not.

## Costs and risks

- **A KILL of the launcher alone leaves the engine** (it ends at its own time limit). Stop a launcher's run by TERM or by its tree (`taskkill /PID <pid> /T`). The new section of `docs/tools/godot-launcher.md` says so. The old launcher `exec`ed, so a KILL of its PID did reach the engine.
- A fast script can finish before the stop lands (a script with a bad `preload` printed its own line, then exited 3). The exit code is what counts.
- The log goes through two `awk` filters: about 2 s more per 400,000 lines.
- Not covered: tools that start the engine themselves from node (`userdataEnv`, QA's `runEnv()`) and the CI steps that run `$GODOT` directly. They keep their own limits.
- If `mkfifo` is not available the run keeps its time limit and loses the log watch (it says so).

## Not done

No change to shipped game code. The self-test was not run in CI (no CI here); the workflow lints (`check-workflows`, `check-workflow-shell`) pass on the patched ci.yml.
