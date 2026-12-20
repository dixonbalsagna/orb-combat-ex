# Capturing pictures without taking the machine (2026-10-12)

Owner: Tools and Pipeline. The rule (CLAUDE.md, "Machine discipline"): **headless Chrome is started only through the project's launcher, never by a director's own script.** Every capture has a time limit, runs at below-normal priority, carries its session's name in its profile folder, and one software-rendered capture runs at a time per session.

Why: on 2026-10-12 from 07:20 to about 10:15 two software-rendered captures (`stepcap-*`, `--use-angle=swiftshader`) whose launcher was gone each took about 7.5 of the machine's 16 cores. A recent Chrome on Windows starts with a launcher process that exits at once and leaves the browser running under another PID, so a script that kills "its child" kills nothing; and SwiftShader takes every core it is given.

## The three commands

```
node tools/machine/capture.mjs still  --dir <built site> --path /index.html --out shot.png --session <you> [--wait-js "window.__ready"] [--init-js "window.__cap = 1"] [--after-js "..."]
node tools/machine/capture.mjs frames --dir <built site> --out <folder> --count 600 --step-js "window.__adv = {n}" --tick-js "window.__tick" --session <you> [--info-js "window.__scn"] [--format jpeg]
node tools/machine/captures.mjs                  # who has a capture browser open, how old, how much CPU, whether its launcher is alive, whether it is past its deadline
```

- `still` loads the page, waits (a pause, or until `--wait-js` is true), runs `--after-js`, saves one picture. `eval --js "expr"` is the same without a picture (a probe).
- `frames` steps a page that offers a hook, one tick a picture: it runs `--step-js` with `{n}` replaced by the frame number, waits until `--tick-js` reads at least `n`, saves frame `n`. That is a posed scene with a scratch hook, a study stepped a tick at a time (what `stepcap.mjs` did), a motion clip. `--init-js` runs before the page's own scripts, so a scratch hook is switched on by a global.
- The flash check's clips are `tools/flash/capture-web.mjs` and `run-pixels.mjs` (unchanged to use): they start their browser the same way.
- `--session <name>` (or `MERIDIAN_SESSION` in the environment) is the owner tag in the profile folder `cap-<session>-<purpose>-<id>`; use your own title's slug. **A capture with no session name is refused** (2026-12-06; it used to run as `nosession`, which no one could trace): `capture-web.mjs` stops at the top with `REFUSED`, and `launchBrowser()` throws before it looks for a browser, makes a profile folder or starts a helper (`sessionName()` in `tools/machine/browser.mjs`; self-test checks in `tools/machine/selftest.mjs --quote-only`). On a GitHub runner (`GITHUB_ACTIONS=true`) with no name the owner is `ci`. `--time-limit <seconds>` is the hard limit (default 3600 for the wrapper; the flash capture's is its page timeout plus 5 minutes); the log states it and the time it ends. `--cpu-cap <percent>` (default 25).
- `run-pixels.mjs`, `held-camera.mjs`, `match-flash-read.mjs` and `bench-web.mjs` take `--session <name>` too and pass it to the captures they start.
- **A software-rendered capture (`--software`) is one at a time per session.** Hardware rendering (the default) is light; software rendering is what starved the machine.
- Need something the wrapper does not do? Import `launchBrowser` and `Cdp` from `tools/machine/browser.mjs` in your script (see its header): you keep your own logic and still get every guard. Do not call `spawn` on Chrome.

## What the launcher guarantees (and how it was checked on this PC)

| Guard | How | Check |
|---|---|---|
| a hard time limit | the job helper (`tools/machine/capture-job.ps1`) polls a deadline and ends the browser tree; the limit and its end time are in the log | `tools/machine/selftest.mjs` check 2 |
| cannot outlive its launcher | the browser tree is in a Windows **Job Object with kill-on-close**, held by the helper, which also polls the launching process and ends the job when it is gone; elsewhere a detached watchdog shell polls the parent and the deadline and kills by the profile folder | check 3 (launcher killed mid-run) |
| the launcher's own deadline | a timer in the launching process ends the browser **and the process** (exit code 124) at the hard end, even when it is stuck awaiting a page | check 3b |
| an idle capture is ended | every protocol call is a heartbeat; the helper ends the browser after 15 minutes (`idleS`) of silence while the launcher is still alive: the capture is done, or stuck, and a page left open keeps rendering | check 3c |
| no call waits for ever | a protocol call fails after 10 minutes, and at once when the connection closes (the browser is gone); before 2026-10-12 a capture whose browser was stopped by hand waited 15 hours | (in `Cdp`) |
| below-normal priority | the job's priority class | (set in the job) |
| a CPU cap | the job's **affinity mask: the highest-numbered 25% of the logical processors** (4 of 16) however many threads SwiftShader starts, the same cores for every capture, so all captures together stay inside it (a hard CPU-rate cap was tried first and starved the browser's start-up on a busy machine). The flash set's `run-pixels.mjs` uses 40% for its whole set (`--cpu-cap`) | check 4: a page that keeps every core busy |
| an owner you can read | profile folder `cap-<session>-<purpose>-<id>` in the temp folder, and a registry entry in `<temp>/meridian-captures/` (launcher pid, deadline, limits) | `captures.mjs` |

No install: Windows PowerShell 5.1 and its .NET (the helper compiles a few P/Invoke lines at start; about a second on an idle machine, much more on a busy one), and Node 24's built-ins.

`node tools/machine/selftest.mjs` runs the four checks on real browsers (about a minute; `--quick` skips the CPU check).

## Looking and reaping

`node tools/machine/captures.mjs` prints one row per capture browser: owner (`session/purpose`), processes, age, CPU seconds, whether its launcher is alive, its deadline and a state (`running`, `ORPHAN (guard ends it)`, `PAST DEADLINE, ORPHAN`). `--json` gives the same as data. `--reap` ends **only** those that are past their deadline **and** whose launcher is gone, by process tree, removes their profile folder and prints what it did; `--reap --dry` says what it would do. Old-style browsers (profile folders `flash-cap-*` and `stepcap-*`, no registry entry) have no deadline and a launcher pid that cannot be known; they are listed, and reaped only with `--legacy-minutes <n>` (an age, and no capture script of an earlier start still running). Registry entries and profile folders nothing runs on any more are removed by `--reap` after 10 and 15 minutes.

## A software-rendered capture takes no CPU mask (2026-10-13)

The CPU cap above is an affinity mask. A software-rendered browser (SwiftShader: `--software` on capture.mjs and capture-web.mjs, or any `swiftshader` flag) **hangs under any mask**: the same lobby page answered a screenshot in 43 s with no mask, and never within 4 minutes under 94%, 75%, 50% or 25% of the cores (the `DevTools connection closed` Rendering saw is the guard ending a browser whose page never answered). So a software browser is started with **no mask, at IDLE priority** (it yields to everything else), still bounded by the time limit, the job (it dies with its launcher) and the idle end. The log line says so, and the registry entry has `cpuPercent: 0`. One software capture at a time per session still applies: with no mask it takes whatever the machine has left. Guard checks 4 (the mask, for hardware browsers) and 4b (a software browser asks for 25 and gets none) are in `tools/machine/selftest.mjs`.

## Older launchers

`tools/bench-web.mjs`, `docs/perf/tools/phone-emu-check.mjs` and `research/engine-spike/tools/bench-browser.mjs` still start Chrome themselves (their owners decide when to move them onto `launchBrowser`). Scratch scripts such as `stepcap.mjs` (Animation's, in a session scratchpad) are replaced by `capture.mjs frames`.

## The profile folder and the error dialog (2026-10-27)

A capture put "Failed To Create Data Directory: Google Chrome cannot read and write to its data directory" on Orb's desktop (a modal box, from a browser of the site-hook check's self-test, profile `cap-tools-sitehook-e9e6f4`). The folder was gone by the time anyone looked, and no process carried it. What can be said: a launch attempt that fails (the helper ends before the DevTools port opens, or the port wait runs out on a loaded machine) used to end with `stop()` killing the helper and the profile's processes and then deleting the folder at once; a Chrome that the helper had started a moment before and that was still coming up could find its folder gone, and Chrome's answer to that is a modal box, not an exit. The earlier failures of that day were launches with a flag that has a space in it (`--host-resolver-rules=MAP ...`), which hung or failed to start a browser in these runs (the cause was not pursued); those are the attempts that failed and were retried. It was not reproduced, so the three changes below close every way in that was found:
- **The folder is made and proven writable before every start** (`prepareProfile`: made, a probe file written and removed, checked again), and once more the moment before the browser is started; a folder that cannot be made is a plain error that names it and counts as a failed attempt (the next attempt has a new folder).
- **`--noerrdialogs`** is on every browser's command line, so a profile or start-up failure exits quietly instead of putting a modal box on the desktop.
- **`stop()` deletes the folder only when no process carries it any more** (`processesWithProfile`, up to 10 s of kill and wait), so a browser still coming up never finds its folder removed.
Self-test (tools/machine/selftest.mjs check 1b): the folder is made and writable; a folder that cannot be made is a plain error that names it; the browser's command line carries `--noerrdialogs`; a start that fails (no such browser) raises its error and leaves no folder behind. A flag with a space in it did not start a browser in these runs: tools/check-site-hook.mjs uses a proxy flag with none.

## A browser's command line is checked before anything starts (2026-11-01)

**The incident:** a Chrome started for Performance's old-PC trial put a dialog on Orb's screen whose data directory was Chrome's whole command line (the profile path followed by every flag). **The cause** was in `tools/machine/capture-job.ps1`: it quoted the flags with `$list = @(... | ConvertFrom-Json)` and a one-line test per element, and Windows PowerShell 5.1's `ConvertFrom-Json` gives an array back as ONE object, so `$list` held one element, the whole array. With no space or quote in any flag the join came out right; as soon as ANY flag held a space or a double quote (a `--user-agent`, a path with a space, a temp folder under a user name with a space) the test matched and the whole list was wrapped in one pair of quotes: Chrome received one argument, `--user-data-dir=<profile> --remote-debugging-port=0 ...`. `--noerrdialogs` does not cover a bad switch value. A caller could produce it with any flag containing a space.

**The guards now:**
- `assertSafeFlags` (browser.mjs) refuses, before a profile folder, a registry entry, a helper or a browser exists: a flag list that is not a list, a flag that is not a non-empty string, a flag with a line break or NUL, and a caller's own `--user-data-dir` (the launcher owns the profile folder).
- `assertWindowsRoundTrip` (browser.mjs): on Windows the line the helper will quote is read back by the Windows rules (`winQuote` and `winSplit`) and must equal the flags exactly, or the launch is an error naming the first flag that differs.
- `capture-job.ps1` walks the JSON as a list of strings (a nested array or a non-string stops it with exit 3 before a job or a browser exists), quotes each argument by the `CommandLineToArgvW` rules (quotes escaped, backslashes before a quote doubled, a trailing run doubled), and has `-DryRun`, which prints the line it would run and starts nothing.
- Self-test check 0 (no browser; `node tools/machine/selftest.mjs --quote-only`, a few seconds): eight cases (the launcher's own flags, a profile path with a space, a user agent with spaces, quotes, a trailing backslash, backslashes before a quote, one flag, an empty argument) read back from the quoted line as exactly their flags, by the launcher's own reader and by the real Windows parser (`CommandLineToArgvW`) on the PowerShell helper's dry run; the helper refuses a non-string; the refusals above; a launch with an unsafe flag throws before it makes a profile folder. Checked end to end with a real Chrome and a flag with spaces: its user agent reached the page and its data directory was the profile folder alone.

## The UI's picture size: `--preset ui` (A-UI-09, 2026-11-14)

`node tools/machine/capture.mjs still --dir <kept web build> --path "/index.html?..." --preset ui --out shot.png` takes the picture at **1280 by 800**, the size the menus are judged at (a Steam Deck's own screen); with no preset the size is still 1024 by 768, and an explicit `--width` or `--height` wins over the preset. It is the same guarded browser as every other capture (time limit, below-normal priority, CPU cap, the session's name in the profile folder). Checked on 2026-11-14 with `eval --preset ui --js "innerWidth+'x'+innerHeight"`: reads `1280x800` (without the preset `1024x768`), and no browser process was left behind. The page's own device pixel ratio stays 1 (the launcher forces it), so a still is 1280 by 800 pixels, not twice that.

For a menu at a state (the How to play card, the start menu, the pause menu, the match-over card) use `--wait-js` for the hook the page offers and `--after-js` to put the menu in its state; the rows' names are in `UiHud._menu_rows()` and `UiPause.ids()`. A kept build is made by the preview tools (`docs/tools/preview.md`); a still of a menu is a visible change and goes with a side-by-side (the look gate, ADR 0010).
