# Probe round 8: the diagnosis switch (Tools, 2026-12-21)

Windows run 50733989033 (commit 6e78f5bea, `frames` 1800, 20 minutes, free). What the fix7 numbers settled:

- **The game's window is in front the whole time** ("in front: process 2512 (the game)", titled `MovieWriter: Frame N (time ...) - Orb Combat EX`). It is not a window that lost focus.
- **The pattern comes down as it went up and says where it is** (flying right, up and right, down, back left, attacks; three rounds in 1,500 frames). So the fighter is not drifting into the sky.
- **The scene is still active for about 900 frames after it comes up, in bursts tied to the first round of the pattern** (24, 7, 34, 10, 12 per cent of cells changing between samples 60 frames apart), **then essentially nothing from frame 2400 to the end (1,100 frames, 18 seconds of game time) through the second and third rounds, whatever the keys do.** The picture is a bright scene (brightness 120.6, about 2,150 colours with a few pixels moving), not a card. The recording is void on motion (1.3 per cent against 2).

So the likeliest readings are what UI said from the code: a **set-piece pause that does not end**, the **match ended into a held scene**, or a rival that stands still. In friend's state Pile-On is on, and its run has its own end (every wave cleared, every player down, a backstop). Numbers from outside cannot tell these apart, so as I told you on the 21st: **a separate, labelled diagnosis build.**

**fix8** (patch `friend-read-windows-fix8.patch`, sha1 in the report; applies on today's tree; 0 CR bytes by node count):
- New `tools/first-run/diag-clock.mjs`: adds, **only to the runner's own scratch checkout** and only on a CI runner, **read-only prints** to `render/core/sim_host.gd` after the step: every 60 ticks the tick, the set-piece pause's ticks left, the intro's, the Pile-On run's wave and end state (0 running, 1 cleared, 2 every player down, 3 backstop), and whether the match has ended; and each `pause_start`, `pause_end`, `ko`, `match_end` and `clock_start` event with its tick. I read the host and the state classes for the names, and checked the edited file parses (`godot --headless --check-only` on a clean import: exit 0).
- The workflow gets a **`diag` input, off by default**. With it on: the prints are added after every check of the friend's state; the run **refuses an expected pack hash** (the program is not the one a friend gets); its summary says **"DIAGNOSIS BUILD, NOT THE READING"**; a step prints the DIAG lines (up to 400) with the run's numbers. Nothing is uploaded that was not before.
- Self-test 37 checks (two new): the prints go in once after the step and are `print` lines and a loop over events only (no pause, quit, setter or write; a second application or a changed host is refused); the switch is off by default, refuses an expected hash, is named in the summary, edits only after the checks, and its two steps run only for `diag` true.

How to run it (after you commit and push): Actions, "Friend read, Windows program (numbers only)", Run workflow with `diag` true and `frames` 1800; or I dispatch it with `gh workflow run friend-read-windows.yml -f diag=true -f frames=1800`.

Not run on a runner. Not a reading, and it never can be one.
