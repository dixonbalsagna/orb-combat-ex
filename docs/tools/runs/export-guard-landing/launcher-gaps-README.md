# launcher-gaps: the engines the launcher does not start, listed with the smallest route to it

Tools, 2026-12-09. The EP's item after run-time-limit was accepted: the node-started engines (`userdataEnv`, QA's `runEnv`) are not covered by the new guard. **Doc only. No build, no tool or game change.**

One patch, `launcher-gaps.patch`, to `docs/tools/godot-launcher.md` only. It adds the section "Known gaps: engines the launcher does not start" (a table of who starts the engine, whether it runs a `--script`, its own limit today, and the smallest way to route it) and makes the guard section's "Not covered" bullet point to it.

**Apply it after** `export-guard.patch` and `run-time-limit-after-export-guard.patch` (it edits the section run-time-limit adds). It was applied to a clean archive of main b2f45a591 with both of those applied first, and the result checked. It does not apply to main alone.

## What the table says

Read from the spawn lines on b2f45a591, not by running anything.

| Gap | Today | Smallest route |
| :--- | :--- | :--- |
| CI steps that run `node tools/gate.mjs -- "$GODOT" ... --script` (about 190 lines) and `node tools/world-checks.mjs --run` | no limit of their own; the job's `timeout-minutes` (15 to 60) ends a hang | **No code:** in the job's environment, `ORB_GODOT_EXE` = the real engine, `GODOT` = `tools/godot-run.sh` (what the EP gate already does). Linux runners only. **Not tried in CI.** Or a time limit and first-error stop in `tools/gate.mjs` |
| QA's runners (`qa/godot/*`, `qa/timing-edge.js`) | `guard()`: 100 minutes by PID (`pending-tests.js`: 5 minutes) | one spawn line each, through a `launcherCommand(args)` helper in `qa/lib/userdata.js`; QA's, so a grant |
| `qa/godot/run-chunks.js` | **no limit at all** | the same line; it gains the most |
| `trial-web`, `bisect`, `mode-smoke`, `stage-run`, `swing-bench/gdrun` | their own limits (25 min, 40 min, set seconds, 1500 s) | the same helper in `tools/lib/userdata.mjs` |
| `tools/feel/lib.mjs` | 15 minutes and a stop at the first error line | nothing; it already does what the guard does |
| Exports, imports and built programs from node | their own limits | nothing to gain: the guard watches `--script` runs only |
| The 24 older scripts in the launch baseline | their own | route one when it is next touched |

## Notes

- `tools/godot-export-check.mjs` already goes through the launcher.
- The `GODOT` = launcher route needs `ORB_GODOT_EXE` set, because the launcher takes its engine from `ORB_GODOT_EXE` first and refuses a `GODOT` that names itself (qa/lib/userdata.js's `engineFromEnv` also skips it).
- The helper is a few lines: find bash (as `tools/godot-export-check.mjs` does) and return `[bash, [launcher, ...args]]`. Not built.
- Not checked: whether the 190 CI gate lines would pass unchanged with exit codes 3 and 124 added (none tolerates a `Parse Error` line today). A branch run would say.
