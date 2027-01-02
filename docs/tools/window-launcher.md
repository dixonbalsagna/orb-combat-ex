# The guarded window launcher (Tools, 2026-12-21)

Orb's decision of 2026-12-21: a Godot window may open on Orb's PC for **picture and clip capture and native frame benches only**, on these terms. Checks stay headless. Until the proof below has been reported and accepted, no director opens a window.

    node tools/machine/window-guard.mjs [--limit 120] [--proof f.json] -- --path . --script res://tools/flash/flash_worst.gd -- --only=clash --modes=normal --ticks=240 --capture=<dir>
    node tools/machine/window-guard.mjs --status          # who holds the lock
    node tools/machine/window-guard.mjs --preflight       # only the idle check
    node tools/machine/window-guard.mjs --self-test       # no Godot, no window

`ORB_RUN_DATA` must be set to a scratch folder (the guard refuses without it; `godot-run.sh` refuses any real data folder). Windows only for now.

## How each of Orb's terms is met

| Term | How |
| :-- | :-- |
| Off-screen, never takes keyboard or mouse focus | The program starts on a **hidden desktop** of the session (`CreateDesktop`, with every right except switching to it, so this tool can never bring it to the screen). A window on it is never drawn to any monitor and can neither take focus nor receive input. It is also started with `--position -32000,-32000`. |
| One window at a time across the whole team | A lock directory in the user's own folder (`~/.orb-window-lock`; `mkdir` is atomic) holding the owner, its time limit and a nonce. A second run is refused (exit 75) and told who holds it. A holder that is dead, or past its limit and a minute, is taken over. |
| Its turn first, the lock second | A window run waits its turn in the queue (`tools/machine/turnstile.mjs`) before it takes the lock. Places and memory never hold it back; a reservation (`first --only`) does, and while it waits it holds nothing, so the named session's window run gets in. The wait is outside `--limit`. |
| Time limit, below-normal priority | The limit is the guard's (default 120 s, at most 900) and ends the whole tree through a job object (kill on close: the tree ends with the guard however it ends). The program is created at below-normal priority; the proof records the class it actually had. Which processes are the run's own is asked of that job, never read from parent numbers: Windows reuses them, and a program already running was once taken for the run's child that way (2026-12-26). |
| Only through `godot-run.sh` with `ORB_RUN_DATA` | The guard starts `bash tools/godot-run.sh --window ...`. `--window` is refused unless the lock's nonce is in the environment and in the lock's owner file (only the guard has both). It does not add `--headless`; it adds the off-screen `--position`. Everyone else's run is as before. |
| Starts only when the GPU is idle | Three samples of the card's 3D engine (per-process counters): over 20% for the other programs, or a program covering a whole monitor in front (a game: exact monitor size and no title bar; a maximized program does not count), and it does not start (exit 76 or 77). |
| Stops if Orb starts something | While it runs, every 3 s the card's use by programs that are not its own tree is read (over 50% twice in a row ends the run) and the foreground window is checked every quarter second for a full-screen program of someone else. |
| Only capture and bench tools | `tools/machine/window-allow.json` names the scripts, each with the argument it needs, and what a built program needs: `--bench` after its `--`, or `--write-movie <file>` before it (below). Adding one is a change to that file, Tools' own. |

## A movie of a built program (2026-12-23)

    node tools/machine/window-guard.mjs --limit 600 -- --program <built program> --write-movie <scratch>/movie/a.avi -- <the game's own arguments>

- `--write-movie` is the engine's own, so it goes **before** `--`. After it the engine never sees the word, and the guard refuses the run.
- The file is a full path ending in `.avi` or `.png`, its folder already there, inside your own scratch: `ORB_RUN_DATA`, `ORB_SCRATCH` or your session's scratchpad, each under the temp folder, links resolved.
- Let the run quit by itself (`--quit-after <frames>` before `--`, or the probe quits). A run ended by the time limit leaves an unfinished movie.
- Everything else is as for any window run: hidden desktop, one at a time, below normal, the time limit, not while Orb is playing.

## The proof (what a window run reports about itself)

The guard writes `window-proof-<time>.json` and prints one verdict. It holds only if all of these do:

- No window of the program (the whole process tree) was ever the foreground window: the OS's own foreground-change event (`SetWinEventHook`, not a poll) is recorded for the whole run, each change with its process; the count belonging to the program must be 0. The foreground window before and after is recorded too.
- No window of the program is on the desktop Orb sees (enumerated every quarter second against the tree's pids).
- A window of the program was seen on the hidden desktop (so it did draw, which makes "nothing showed" mean something), its rectangle, and the monitors' bounds beside it.
- The program's priority class was BelowNormal.
- The run ended as asked (it finished, or the time limit); a run ended because the card got busy or a program went full screen is a failed proof and is reported as such.

The self-test runs the whole chain with a stand-in engine (no Godot): the lock, the idle check, the hidden desktop, the launcher's `--window`, the proof. The first real run (the EP's proof, reported with this park) used the capture tool on Orb's PC.

## What it cannot do

- It cannot prove the picture a program draws looks right: that is the capture's own job (the analysers).
- A hidden desktop cannot show a window on a screen, but a driver or a capture of the whole screen made by someone else would not see it either: nothing there can be screenshotted from the visible desktop. The program's own pictures come from its own viewport (`flash_worst.gd --capture`).
- Linux and macOS: not built. On a runner use the virtual display (`native-capture-spike.yml`).

## The first proof run (2026-12-21, Orb's PC, off a scratch clone of main)

`window-guard.mjs --limit 300 -- --path . --rendering-driver opengl3 --audio-driver Dummy --script res://tools/flash/flash_worst.gd -- --only=clash --modes=normal --ticks=300 --capture=<dir> --size=960x540`:

- The card was at 10.7% (the other programs), the foreground window was Orb's Claude window (not full screen). It started.
- The game started on the hidden desktop (OpenGL 3.3 on the NVIDIA card), played 300 ticks and took 300 pictures of 960x540 in **50.4 s in all** (about 15 s of start-up, so about 0.12 s a tick; the web capture's was 8 to 21 s a tick on a runner), exit 0.
- **Foreground**: the OS recorded **0** foreground changes for the whole run (the program's windows never became the foreground window: 0); the foreground window before and after was the same window (Orb's Claude window).
- **Visible desktop**: 0 windows of the program on the desktop Orb sees (checked every quarter second). On the hidden desktop its windows were seen at once (its main window, 2048 by 1154, the monitor's size: `--position -32000` was passed but was not kept there, which does not matter on a desktop nothing is drawn from).
- **Priority** BelowNormal. The card's use by other programs peaked at 12.6% (so the run was never stopped); nothing was ended early.
- The pictures are real (about 110 distinct coarse colours, moving) and the analyser read them: primary 1, red 0, area-15% 1.5, two-second 1, against the web nightly's recorded 1, 0, 1, 1 for the same clip (`tools/flash/native-read.mjs`). The area-15% figure is half a flash higher; it is a different renderer and a different draw point, and the web reading stays the one that counts until Legal's row.
- Before it worked, three things stopped a windowed capture: the program's own first-start flashing notice (a capture run now starts without it, as the web capture hook does: `flash_worst.gd --capture` sets `UiHud.notice_auto = false`); the focus-lost pause (a window on a hidden desktop never has focus: the capture closes the pause card); and the match start needing real frames. All three are in `flash_worst.gd`'s `--capture` path and change nothing for the headless count.

## Legal's RL-469 (a reading through the hidden window counts for G4, per tier, not G21): how each condition is held

| Condition | Where |
| :-- | :-- |
| (a) the printed proof saved with every reading; a reading without it is void; a run ended because the machine got busy is no reading | The guard saves the lines it printed in the proof file (`printed`), with the verdict, the record and `noReading`. `tools/flash/native-read.mjs` takes `--proof` and refuses (VOID, exit 2, frames left alone) with no proof, a proof that did not hold, a run that did not finish (busy card, a program full screen, time limit, a non-zero exit), a proof of another capture folder. A busy end is exit 78 from the guard. `--unproven` (the runner spike) asks no proof and the record says it counts for nothing. |
| (b) the notice skip lives in the capture path only; the route scan proves no packaged route, setting, command line or file reaches it | The skip is `UiHud.notice_auto = false` in `tools/flash/flash_worst.gd` (`--capture`), and `tools/` is never packed (`NEVER_PACKED` now holds `tools` and `ui/demo`: every preset must exclude them and the built pack's file list is read for them). The route scan (`desktop-package.mjs routeProblems` 4b) names every packed write of `notice_auto` that is not inside a branch asking `UiHud.bypass_allowed()` (which a locked build answers no to). It found two: `render/core/main.gd` (the word `flashcap` skipped the notice in a locked desktop build) and `ui/demo/hud_demo.gd` (sets it from an argument, and was packed): the first is a one-line grant (`grant-main-flashcap-bypass.patch`), the second is excluded from the presets. |
| (c) frames stay on Orb's PC, are deleted after the analyser, never in run files, uploads or the repo; only numbers and the proof are kept | `native-read.mjs` deletes the PNGs after the analyser and the record says `framesDeleted`; `--keep-frames` keeps them and the reading counts for nothing. The window guard never copies a frame. |
| (d) each record names tier, renderer and adapter | A capture run needs `--tier low` or `--tier high`; the proof's `record` holds the tier, the renderer the run asked for and the adapter the program's log named; `native-read` voids a proof with any missing. |
| (e) one window at a time, Windows only | The lock; the guard refuses off Windows. |
| (f) if the guard cannot prove the window stays off every screen, the run stops and says so | The probe stops the run at once (reason `visible-window` or `took-focus`) if a window of the program appears on the visible desktop or becomes the foreground window, and does not start (`cannot-prove-focus`) if the foreground-change event cannot be hooked. The proof says "STOPPED: the guard could not prove the window stays off every screen" and the run is no reading. |

## Whose a window is (2027-01-01)

A foreground change counts as ours by the process itself: in the job when it came to the front, or the same number and start time as one seen there. A number alone is not enough (Windows hands ended numbers out again, and the launcher's `sleep` loop leaves one a second); it is the fallback only when a process cannot be identified. The proof file lists every change with its time, pid, start time and why it was or was not judged ours; a program name only for a process of ours, anything else reads "another program". Never a title. A proof file stays private.
