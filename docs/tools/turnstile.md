# The turnstile: a limit on Godot jobs for the whole PC (Tools, 2026-12-21)

The per-session cap did not see the total: seventeen Godot jobs ran at once and the critical gate starved. `tools/godot-run.sh` now lets at most **10** run at once on this PC, across every session, and the rest wait in line. The number is in `tools/machine/turnstile.json`.

## What you do

Nothing, unless your run is not `normal`:

```bash
bash tools/godot-run.sh --class gate  ...   # critical path: goes first
bash tools/godot-run.sh --class short ...   # under 3 minutes: goes before normal ones
ORB_RUN_CLASS=gate node tools/gate.mjs -- bash tools/godot-run.sh ...   # the same, for a script's runs
bash tools/godot-run.sh --memory 5 ...      # the run will hold about 5 GB (say so over 3)
bash tools/godot-run.sh --status            # who is running, what each holds, and who is waiting
```

A waiting run prints one line with its place (again every 5 minutes). The wait does not count against `--time-limit`.

## The line

1. Gates.
2. Then sessions under their share (10 divided by the sessions with jobs) before sessions over it. A session over its share still gets a free place when nobody under theirs wants it. Nothing running is ever stopped.
3. Then short before normal. A normal job that has waited 5 minutes counts as short.
4. Then who came first.

**Nobody waits for ever:** a job that has waited **20 minutes** goes ahead of all of the above except the session named to go first, those that have waited that long in order of arrival. A job queued by an older copy of the turnstile is not moved up.

A place is held by a live process, not by a file: a killed or crashed job frees it at once. If the turnstile cannot work, the run goes ahead and says so. CI is never queued.

## Memory: a free place is not enough

While less than **4 GB of committed memory** is free (Windows), a job waits although a place is free, and says so: "waiting for memory: 2.5 GB of committed memory free, floor 4 GB". With no Godot job of ours running, one always goes, so the line never stops. A job under 30 seconds old counts as 1 GB already spoken for. The number is `minFreeCommitGB` in `tools/machine/turnstile.json` (0 turns it off; `ORB_TURNSTILE_MIN_FREE_GB` for one shell). `--status` shows the figure. Window runs are not held.

**Short of memory, the line still decides** (2026-12-22). The next memory to come free is for the first in line; each one behind is let go only when there is room, 1 GB each, for everyone ahead of it too. So a named session, then a gate, gets it before anything else, and nothing is slower when memory is plentiful. No job can be too big for the head, as all are counted alike. A head that dies leaves the line at the next look; one that is alive but has not looked for 30 seconds is passed over until it does.

**Scratch clones with an older copy.** Their waiting jobs check memory without the line, so the first in line, while it waits, shows them a figure under the floor (in `memory.json`, so an older `--status` reads about 3.5 GB). That holds any copy that checks memory at all, but only while a new copy is at the head. A clone should run the main folder's launcher by its full path, from the clone: `bash "<main folder>/tools/godot-run.sh" ... --path .`

Why 4: on 2026-12-21 a headless job held about 0.6 GB, and ten of them left 2.7 to 3.9 GB free of 46. A floor of 6 would have held about half of them.

## Big jobs

A run that will hold **more than 3 GB** of committed memory says so: `--memory 5` (or `ORB_RUN_MEMORY=5`). It then **does not start while another session is named to go first**; it says so and waits. The named session's own big run starts as usual.

`--status` shows what each running job holds (the job and everything it started). When the floor is what holds the line, it names the job that holds the most, and what all running jobs hold together (a small total means the memory is elsewhere on the PC). A job past 3 GB that did not say so is marked there and written once to `~/.orb-turnstile/big-jobs.log`, by `--status` or by the first in line (which looks every 30 s); with nobody waiting and nobody asking, nothing looks. **Nothing is ever stopped by the tool: only its owner stops a job.**

## One session first (for the EP)

```bash
node tools/machine/turnstile.mjs first simulation                 # its jobs go ahead of everyone's, gates included
node tools/machine/turnstile.mjs first simulation --only          # and nobody else starts: the PC drains to that session
node tools/machine/turnstile.mjs first --clear
```

The name is the start of a session id (the column in `--status`) or the `ORB_SESSION` name it runs under. A tool's job can be under another name than its session's (Orb's copy build is under `tools`): if no job waiting or running is under the name, `first` still sets it and warns, listing the names there are. It ends by itself after 2 hours (`--minutes N`). Nothing running is stopped, and only runs through the launcher are held.

## What it does not see

- **A timeout outside the launcher** (`timeout 600 bash tools/godot-run.sh ...`, or a Node script's `spawnSync` timeout) still counts the waiting. Use `--time-limit` instead.
- **Engines started without the launcher** (the old scripts listed in `tools/godot-launch-baseline.json`, and the Node tools that start the engine themselves, such as `desktop-local-build.mjs`). A Node script joins with one line, `holdPlace()` from `tools/machine/turnstile.mjs`, before its first engine run (it keeps the launcher's rules: not on CI, not under a parent that holds a place). `clips/trial-web`, `preview` (so `bisect`, `stack` and `blackbox-verify` too) and `smoke/mode-smoke` do.
- **A job that starts more engines** (`batch.gd` starts several) counts as one.
- `--window` runs are counted but never held back, for places or memory: the window guard has its own lock and clock.

`ORB_TURNSTILE=0` turns it off for a shell; `ORB_SESSION=name` gives your runs a readable name in `--status`.
