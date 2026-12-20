# The friend's copy, part 2 and the readings: Windows first, then the Mac (Tools' plan, 2026-12-20)

For the EP, after Legal's RL-443 and RL-444. A plan only: nothing in it is built, run or started. Made with AI assistance. Read with `friend-copy-plan.md` (the preset, the list, the night queue) and `macos-package-plan.md`.

## 0. What is already settled

- **Words and platforms (part 2a): built, parked** as `docs/tools/pending/friend-part2-words/`. Windows is the default, `--platform both` makes both packages, Legal's RL-430/443/444 lines are in code and checked against Legal's page.
- **G21 (Legal RL-427, RL-429, RL-444): one reading per program**, on the friend's own platform, same commit, preset and list, packed files matching, nothing uploaded or kept, nothing on Orb's PC. A text-only job does not count. A Windows reading does not stand in for the Mac's.

## 1. Two kinds of reading, and which answers what

| | **A. The worst-case clips** (what my scratch `friend-read.mjs` does) | **B. The program's own frames** (G21, new) |
| :--- | :--- | :--- |
| What it runs | the web export of the friend's state, the flash set's clips, Reduce flashing locked | the real friend's program (Windows exe, Mac app) on a CI runner's unseen screen |
| Where | Orb's PC, below normal, after the freeze: about 14 hours, two nights (the night queue) | a GitHub runner, by hand; nothing on Orb's PC |
| Poses the worst cases | yes (the capture hook) | no: the package refuses the hook, so it plays a real match with a fixed key pattern |
| Answers | does any worst-case scene in the friend's list flash past the limit | does the program the friend will open flash, as built, on its own platform |
| Count | once, after the freeze (platform-free: the same pictures) | **once per program** (Windows, Mac) |

A is already planned and scripted in my scratch (prepare, export, read); I will move it into the repo as `tools/friend-read.mjs` when the freeze is near, with the list read from `tools/friend-switches.json` instead of my proposed list. B is the new work below.

## 2. Part 2 in four steps

**Step 1 (now, needs nothing from others): the Windows program reading, as a probe first.** A new by-hand workflow `friend-read-windows.yml`, a sibling of `mac-check.yml` and `desktop-builds.yml`'s `windows-local` job. On `windows-2025`:

1. Refuse a commit not on main (the same compare step as `mac-check`).
2. Install Godot 4.7.2 and the Windows release template, checksums checked, as `windows-local` does.
3. Make the friend's state of that checkout only: `friend-state.mjs apply` (list, no music, lock, testers' menu), lock, version and astc steps, import, export "Windows Desktop". Read the switches, lock and file list back from the exported pack (`friend-state.mjs read`). **The pack's file list is hashed and printed**, and the same hash line is added to the friend build's record on Orb's PC, so "packed files matching" is a comparison of two printed lines.
4. Start the windowed program on the runner's own desktop through ANGLE/WARP (`--rendering-driver opengl3_angle`, as `windows-local` already does, then the still is measured), at the size the reading is of.
5. **Press past the warning by script:** reuse `tools/first-run/window.ps1` (`-Action keys`, `-Action capture`; it touches only the window of the process it is given). I add a guard in the workflow: only when `GITHUB_ACTIONS` is true on a GitHub-hosted runner, only to the process the job started, only ordinary keys (Enter, Escape, the arrows, the game's own attack keys). RL-302's wording is about "a hidden screen it made itself"; on Windows the runner's desktop is the screen, so **Legal is asked to confirm that guard is the condition** (see section 5).
6. Record with the movie writer (`--write-movie`, `--fixed-fps 60`, `--quit-after N`), player one driven by the fixed key pattern the Linux kit uses (`linux-usb-reading.sh`: attacks and beams). The recording must move (`motion.mjs`) before the analyser reads it.
7. `node tools/flash/analyse-frames.js <frames> --scale 1 --json`; the frames are deleted in the step that makes them. Kept: the numbers and counts only (one day). No frame, clip or program is uploaded; a self-test holds the workflow to that, as `desktop-record-selftest.mjs` does.

**Built, not yet run (2026-12-20):** the workflow, the key script, the numbers helper and the self-test are parked as `docs/tools/pending/friend-read-windows/`; how it works and which condition is held how: `friend-read-windows.md`.

The first run is a **probe**: about 600 frames, to learn whether the window opens, the keys arrive, the movie writer records under WARP and what it costs in time. A full reading is a second dispatch with `frames` raised. A hosted runner's time limit is the ceiling; a match recorded under WARP is slow, so a long reading may need to be split into windows, as `nightly-windows.json` does for clips. I do not know the cost until the probe runs.

**Step 2 (after Netcode's online path (b)):** `net/` packed without `net/tools/` in the friend preset only; the Windows .dll (and the Mac framework) allowed beside the program by the folder manifest (RL-320); `online` in `tools/friend-switches.json`; a real export with the add-on (nobody has done one); the program's online words on screen read back. This also changes what the readings are of (the online menu), so a **reading run before this step is a probe, not G21**.

**Step 3 (after step 1 shows the method works): the Mac program reading**, `friend-read-mac.yml` (or steps added to `mac-check.yml`): the same recipe on `macos-15`, the key presses by `osascript` or a small compiled helper. **The risk is the press itself**: a hosted macOS runner often refuses synthetic keystrokes without the Accessibility permission, which a hosted runner cannot grant itself. `mac-check` already proved the runner can draw (180 frames through ANGLE on Metal). If the keys cannot be sent, the answer goes back to Legal with what was tried (RL-429); I do not have a second route that keeps "program unchanged".

**Step 4 (the freeze):** the list frozen after the pre-alpha batch and Orb's copy built; reading A and the two readings B are run on that list, one after the other (A on Orb's PC in the night queue, B on runners, any time). A change to the list means all three again.

## 3. What the friend-read script grows into

`tools/friend-read.mjs` (from my scratch): `prepare <commit>` (git archive, the committed list applied, every key read back, no Godot), `export` (import and Web export, below normal), `read [--max N]` (reduced-mode clips one at a time, stops when the PC is not quiet). For two platforms it needs nothing platform-specific: A is the same pictures on both. What differs is B, which is the workflow files above plus a small shared `tools/first-run/friend-program-read.mjs` that holds the key pattern, the motion check, the analyser call and the "numbers only" printing, so the Windows and Mac workflows differ only in how the program is started and keys pressed.

## 4. Order and cost

1. Windows probe (step 1): about a day of work, one runner dispatch, no Orb's PC.
2. Part 2 words (parked, waiting for commit), step 2 when Netcode's (b) lands.
3. Mac probe (step 3), only after step 1 works.
4. Freeze and the three readings (step 4).

## 5. Questions

- **Legal:** for the Windows program, is the guard in step 1.5 (hosted runner, the process the job started, ordinary keys only) the condition RL-302 and RL-427 ask for, given there is no screen the job makes itself? The self-test will hold the workflow to it.
- **Orb, through the EP:** nothing yet. Each dispatch uses GitHub Actions minutes; if the repository is private, a Windows runner counts double a Linux one and a Mac runner ten times (GitHub's own rates), which matters only if the free allowance is short. Zero spend is the rule, so I will say the minutes each run used.
- **Not asked, said:** a reading under WARP says nothing about how the program looks on the friend's card (desktop-capture.md says the same of Linux). It reads the pictures the program draws, not the card.
