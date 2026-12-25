# Starting the game without touching anyone's data (Tools, 2026-11-28)

**Every game run by a session or a script goes through the launcher.**

    bash tools/godot-run.sh --path . --script res://render/tools/sky_check.gd      # any Godot arguments; --headless is added
    G="$PWD/tools/godot-run.sh"; "$G" --path . --import                           # where a script keeps the engine in a variable
    bash tools/godot-run.sh --program <built program> -- --seed=4 --bench          # a built program
    eval "$(bash tools/godot-run.sh --print-env)"                                 # before tools that start the engine themselves
    bash tools/godot-run.sh --where                                               # this session's data folder
    bash tools/godot-run.sh --fresh --path . --script res://...                   # a new, empty data folder for this run
    bash tools/godot-run.sh --drop                                                # free this session's template links
    bash tools/godot-run.sh --time-limit 600 --path . --script res://...          # this run's time limit in seconds (0 or none: no limit)

- **A `--script` run cannot hang silently** (the section below). Imports, exports, `--program` runs and runs with no `--script` are unchanged: the engine replaces the shell.
- It moves `APPDATA`, `LOCALAPPDATA`, `HOME`, `USERPROFILE` and the XDG folders into `<temp>/orb-run-data/<session id>` (`ORB_RUN_DATA` overrides), then the engine replaces the shell: a `timeout` or a stop reaches it.
- `ORB_GODOT_EXE` (or `GODOT`) names the engine.
- **Exports work isolated.** The installed export templates are hard-linked into the run's data folder (read there, never written; nothing else of the real folder is touched; see the link limit below), also from a shell whose environment was moved already (`--print-env`, a gate, a hand isolation). They are found through `ORB_TEMPLATES`, then the environment, then the operating system's own answer. Check: `node tools/godot-export-check.mjs` (a tiny Web export through the launcher; also in the web parity workflow).
- Node tools use `userdataEnv(dir)` from `tools/lib/userdata.mjs` as the environment of what they start.
- `userdataEnv(dir)` places the templates too, so a node tool's export under it works.
- From PowerShell: `& "C:\Program Files\Git\bin\bash.exe" tools/godot-run.sh ...`.

**A run with a window** (Orb's decision of 2026-12-21; capture and bench tools only) is not made by hand: `tools/machine/window-guard.mjs` holds the lock, checks the PC is idle and runs it on a hidden desktop (`docs/tools/window-launcher.md`). `godot-run.sh --window` refuses anyone else.

## A script run cannot hang silently (2026-12-09)

Found by Rendering: a feet_check whose script did not compile sat idle for 7.7 hours. Godot ran the main scene instead and never exited. A `--script` run now has a watcher and a time limit. The engine is a child of the launcher, and its output passes through line by line (stdout and stderr each on their own descriptor, as before).

| | What stops the run | Exit code |
| :--- | :--- | :--- |
| A script that did not compile | a log line that starts with `Parse Error:` (with or without `SCRIPT ERROR: ` before it), `Compile Error:`, `ERROR: Failed to load script`, or `ERROR: ... Compilation failed`. The engine is stopped at once and the launcher prints `godot-run: STOPPED: ...` after the log | **3** |
| The time limit | `--time-limit <seconds>` (first arguments, with `--fresh`), else `ORB_RUN_TIMEOUT`, else **7200 s**. `0` or `none`: no limit | **124**, as `timeout` gives |

- **Why 7200.** The longest single steps measured are 31 minutes (the p120 half of the net-7 row, CI run 47067731910), 26 minutes (the bark reads, 45069273235) and 13 minutes (GDScript parity). The longest local run of mine was about 25 minutes (the fight and camera log of 42 clips, one process). 7200 s is four times the longest, so a run starved by other sessions' work still fits, and a hang costs two hours at most. A run that needs more says so: `--time-limit 14400`.
- **A limit you ask for is kept on every kind of run (2026-12-21).** Until then `--time-limit` and `ORB_RUN_TIMEOUT` were read and silently ignored on a scene run (no `--script`), an import, an export and `--program`: Rendering asked a scene run for 360 s and it ran 1 h 42 min. Now, on those runs, a limit that is asked for (the flag, or the variable in the environment) is the clock only, with the same exit 124 and message; they are still not watched for compile errors, and with no limit asked for they keep the exec path with no clock (the 7200 s default is for `--script` runs only). A limit that is not a number is refused on any run. If a shell exports `ORB_RUN_TIMEOUT`, it now also ends a long export or import at that time: unset it, or pass `--time-limit 0`.
- **The whole tree.** Measured 2026-12-21 with a stand-in of three native processes (a `.bat` that starts a node that starts a node, as the console build's wrapper starts the engine): the time limit on a `--script` run and on a scene run, and a TERM to the launcher on the exec path, each end ALL of them on this PC (self-test rows). Not yet measured with the real console wrapper: that waits for a free machine.
- `ORB_RUN_LOGWATCH=0` turns the log watch off (the time limit stays). No known check needs it.
- A stop of the launcher (TERM, INT or HUP: a `timeout` around it, a TaskStop) stops the engine too. **A KILL of the launcher alone cannot**: it leaves the engine, which then ends at its own time limit. Stop a launcher's run by its tree (`taskkill /PID <pid> /T`) or with TERM.
- A fast script can finish before the stop lands: a script whose `preload` does not compile printed its own line and then exited 3. The exit code is what counts.
- A child the engine leaves holding its output open does not keep the launcher waiting more than about 5 seconds after the engine exits.
- Cost: reading the log through the filter adds about 2 seconds per 400,000 lines.
- Not covered: the engines the launcher does not start, listed with the smallest way to route each (the section "Known gaps" below).
- Check: `node tools/godot-run-guard-selftest.mjs` (stand-in engines, no Godot, in CI). With `ORB_GUARD_REAL_ENGINE=<the Godot console exe>` four more checks run against the real engine in a scratch project.

## Known gaps: engines the launcher does not start (2026-12-09)

The guard above covers a `--script` run only when it goes through `tools/godot-run.sh`. These do not. Each has its own time limit or none, and **none watches the log for a script that did not compile** (`tools/feel/lib.mjs` does: it stops the child at the first error line). Checked by reading the spawn lines on main b2f45a591, not by running them.

| Who starts the engine | Runs a `--script`? | Its own limit today | Smallest way to route it through the launcher |
| :--- | :--- | :--- | :--- |
| **CI steps** that run `node tools/gate.mjs -- "$GODOT" ... --script` (about 190 gate lines in `ci.yml`), and `node tools/world-checks.mjs --run` (plain `godot` or `$GODOT`, through gate.mjs) | yes | none of their own: the job's `timeout-minutes` (15 to 60) ends a hang | **No code change:** in the job's environment set `ORB_GODOT_EXE` to the real engine and `GODOT` to the launcher's path (what `docs/ep/gate/run-gate.sh` does with `G`). Every tool that spawns `$GODOT` then gets the guard and the moved data folder. Linux runners only (a node `spawn` of a `.sh` fails on Windows); the file is mode 755. **Not tried in CI:** try it on a branch first, as exit codes 3 and 124 are new to those steps. The alternative with no environment change is a `--time-limit` and a first-error stop in `tools/gate.mjs` itself, which already reads every line and counts the same patterns |
| **QA's runners**: `qa/godot/godot.js` (records, through `guard()`), `feel.js`, `inframe.js`, `masher.js`, `qa/timing-edge.js` (all through `guard()`), and `pending-tests.js` (`spawnSync`) | yes | `guard()`: `QA_PROC_MS`, 100 minutes, by PID; `pending-tests.js`: 5 minutes; and the scripts' own `--capsec`, `--wall`, `--budget` | In each, one line: `spawn(g.exe, args, { env: runEnv() })` becomes a spawn of `bash`, `[launcher, ...args]`. QA keeps `runEnv()` (the launcher moves the same folders), so only the spawn line changes. One helper does it for all: `launcherCommand(args)` in `qa/lib/userdata.js`, returning the bash path and the argument list. `qa/` is QA's: a grant |
| `qa/godot/run-chunks.js` | yes | **none** (no `guard()`) | The same one line. This one has no limit at all today, so it gains the most |
| Tools with a limit but no log watch: `tools/clips/trial-web.mjs` (25 min), `tools/preview/bisect.mjs` (40 min by default), `tools/smoke/mode-smoke.mjs` (`limitS`) (these three take a turnstile place), `docs/perf/tools/stage-run.mjs` (1500 s), `docs/perf/tools/swing-bench/gdrun.mjs` | yes | as listed | The same helper, as `launcherCommand(args)` in `tools/lib/userdata.mjs` (mine); each tool's spawn line changes. Their kill by PID (`taskkill /PID <pid> /T`) still reaches the engine, because it takes the tree |
| `tools/feel/lib.mjs` | yes | 15 minutes, **and** a stop at the first `SCRIPT ERROR`, `Parse Error:` or `Failed to load script` line | Nothing to gain: it already does what the guard does. Leave it |
| Exports, imports and built programs from node: `tools/desktop-local-build.mjs`, `qa/smoke/modes.mjs`, `qa/soak/soak.mjs`, `qa/soak/real-memory.mjs`, `tools/crash/crash-check.mjs`, `tools/restart/restart-program-check.mjs` (its one `--script` call has its own `limitMs`) | no (a program or an import) | each has one (10 minutes, a set number of seconds, or by PID) | Nothing to gain from the guard: it only watches `--script` runs. Their data folders are already moved by `userdataEnv(dir)` |
| `tools/godot-export-check.mjs` | no (an export) | 10 minutes | Already goes through the launcher |
| The 24 older scripts in `tools/godot-launch-baseline.json` (docs/perf, docs/research, tools/preview, tools/first-run, tools/setup.ps1 and others) | some | their own, where they have one | Not routed; the ratchet only lets the list get shorter. Route one when it is next touched |

**The one environment change** (first row) is the cheapest: it needs no edit to any tool. **The one helper** (`launcherCommand`) is the smallest code route for the node tools, and it is a few lines: find bash (the way `tools/godot-export-check.mjs` does), return `[bash, [launcher, ...args]]`. Neither is built.

## A crash is said, named and written down (2026-12-21)

A Windows crash box (0xC06D007F) reached Orb's screen and no log could be matched to a run. Now, on a person's PC, a crashed engine gets this from the launcher, on every kind of run:

    godot-run: CRASH: the engine ended with exit 139 after 81 s: a segmentation fault (Windows 0xC0000005). The run: flash_worst.gd, session 60bff52c-...

and a line in `<home>/.orb-turnstile/crashes.log` (time, code, seconds, run, session, folder, arguments). `--status` shows the past day's. **Exit 127 is not proof of a crash** (2026-12-22). Windows gives a process stopped by PowerShell's `Stop-Process` the code -1, and Git Bash reads that as 127, the same as a crash code it cannot hold. All 13 first entries in the log were runs a session had stopped itself. The launcher says `STOPPED OR CRASHED` for 127. To stop a run so that it does not look like this, use `taskkill /PID <pid> /F` (shows 1) or stop the task that started it.

**The box.** Windows shows none when the process has `SEM_FAILCRITICALERRORS` and `SEM_NOGPFAULTERRORBOX` set, and a child inherits them. Measured on 2026-12-21:

| Started from | Error mode the program gets | Both set |
|---|---|---|
| Git Bash (so every run through the launcher, the window guard's included) | 0x0003 | yes |
| Node | 0x8003 | yes |
| PowerShell, with no shell between | 0x0001 or 0x8001 | **no** |
| A double click | not measured; expected 0 | **no** |

So start the engine through the launcher, never straight from PowerShell. `turnstile-selftest.mjs` reads the mode through the launcher from a PowerShell parent. This does not explain the box of 21:33: a run started as above should have shown none, so either something started the engine another way, or Windows showed it in spite of the mode. That second case was not tested, as testing it risks another box.

## The box the exit code does not show (2026-12-22)

Four boxes (`0xC06D007F`, 21 and 22 December) reached Orb's screen while the launcher's crash list held nothing. Windows writes each one to its System log (Application Popup, event 26), so after every run on a person's Windows PC the launcher now reads that log (`tools/machine/crash-boxes.mjs`, about 0.2 s) and writes a new box to `crashes.log` as `BOX record N` with **every run open at that moment**; the event names no process, so two runs open at once are both listed. `--status` looks back a day, and says `no launched run` for a box from a start outside the launcher. `ORB_BOX_CHECK=0` turns it off.

What was measured about the four (not proven which run): the address is inside `KERNELBASE.dll`, where a raised exception is reported from; the engine program itself has no delay-loaded library, so the missing function is in some library loaded into it; Windows' error reporting is off on the development machine, so there is no dump and no other record. Every engine running when looked at, the console wrapper and its child among them, had both error-mode bits set. The window starter now sets them itself before it starts anything.

## A box is recorded, never closed (2026-12-25)

The record lines now also give each open run's start time and the free memory and commit when written down. The launcher closes no window: Windows names no process for a box and logs no crash event for it, so none can be shown to be a launched run's, and the PC owner's own editor raises the same one. A launched run's engine starts with the box switched off (the self-test reads it), so a box that does appear most likely came from a start outside the launcher.

## At most 10 Godot jobs at once (2026-12-21)

The launcher waits for a place before it starts a run: `--class gate|normal|short`, `--status`. See `docs/tools/turnstile.md`.

## The template link limit, and freeing links

NTFS allows 1,023 hard links to a file. Every run data folder links every template, so the installed files filled up (2026-12-03, found by Simulation: `--print-env` then gave a tool an empty templates folder).

- When an installed file is full, the link is made to a shared copy of it: `<temp>/orb-run-data/templates-pool` (`ORB_TEMPLATE_POOL` overrides), 2 GB, made once by `--print-env` or an export. A full copy gets a further one, so no run fails for want of templates.
- A plain `--fresh` run places no templates at all (an export still does).
- **Free your own links:** `bash tools/godot-run.sh --drop`, or in PowerShell:

      & "C:\Program Files\Git\bin\bash.exe" tools/godot-run.sh --drop

  It covers this session's default folder, `ORB_RUN_DATA`'s and every data folder in its scratch folders. Name other folders of yours after `--drop` if you keep run data elsewhere. It removes only files in a data folder's own `export_templates`, and refuses another session's folder, a real data folder and a folder holding several sessions'. Not while an export of yours is running; the next run puts back what it needs.

## Fresh folders: gates and shards

**A reused data folder keeps the game's caches, and those are keyed by data, not code.** A session's folder is kept between runs on purpose (a planet baked once is not baked again), so a check that must see what the code does *now* needs an empty one: a golden check once passed at tick 0 in a reused folder when the code had moved it (World, 2026-11-28).

- `--fresh` (first argument), or `ORB_FRESH=1`: a new, empty folder under the data folder, for this run alone.
- A gate or a shard that starts the game several times takes **one** new folder and keeps it for that run: `export ORB_RUN_DATA="$(bash tools/godot-run.sh --fresh --where)"` before the first start (docs/ep/gate does this).
- Old `fresh-*` folders stay in the temp folder until it is cleaned; each is small except for the caches it baked.

**The ratchet** (`tools/lint-godot-launch.mjs`, CI): a new script under `tools/`, `qa/` or `docs/*/tools` that starts the game any other way fails. Older ones are listed in `tools/godot-launch-baseline.json`; the list only gets shorter. Under `qa/` the way through is QA's own `runEnv()` (qa/lib/userdata.js), on every call that starts the engine; no QA script is on the list.

**The guard** (two `.editor` lines in `project.godot`; `tools/userdata-guard-check.mjs`): a run from the project, launcher or not, keeps its data, logs included, in `app_userdata/Orb Combat EX dev`. A built program keeps `app_userdata/Orb Combat EX`, as before.

**What neither stops:** a built program started by hand, not through the launcher, uses the player's folder, as a player's does.

## Exports: a temp folder each, and a check

An export writes its settings through `<temp>/tmpproject.binary`. Two exports at once share that file, and the one that cannot open it **still exits 0**: its pack holds an empty `project.binary` and the game never starts (2026-12-07; it cost a two-hour capture).

- `tools/godot-run.sh` gives every export its own `TEMP`, `TMP` and `TMPDIR`. Our other export tools do the same through `tools/lib/export-guard.mjs`. A script of your own that starts the engine directly does not get this: export through the launcher.
- Check what an export wrote before you use it: `node tools/lib/export-guard.mjs <exported index.html> --log <its log>` (exit 1 and BROKEN EXPORT when it cannot start).
- `capture-web.mjs`, `run-pixels.mjs` and `tools/machine/capture.mjs` read the pack themselves and refuse a broken one before any browser starts.

## A script that would put up a box is refused (2026-12-21)

The engine answers a `--script` that is not a `SceneTree` or `MainLoop` with a **message box, even headless**, and the run sits behind it. The launcher reads the file first and refuses it (exit 2) when it has no `extends` line or extends a built-in that is not a main loop (`Node`, `RefCounted` and the like), following `extends "res://..."`. It does not refuse what it cannot tell (a class name of the project's own, a missing file) or a `--check-only` run. Only runs through the launcher are covered.

Other boxes the engine can put up, from its `main.cpp` at 4.7: a project with no main scene and no `--script`; a main scene written as a `uid://` in a copy that was never imported; a `main_loop_type` setting that is not a main loop; and a **built** program whose pack file is missing. Ours names its main scene by path and sets no `main_loop_type`.
