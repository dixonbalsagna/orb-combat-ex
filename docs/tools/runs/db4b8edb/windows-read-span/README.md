# Windows reading: the saved match is read for the span (Tools, 2026-12-21)

Step a of `docs/tools/scene-comparison-plan.md`, first part. One patch, `windows-read-span.patch` (the driver, the workflow, the driver self-test, `docs/tools/friend-read-windows.md`; applies on main db4b8edba; 0 CR bytes by node count). Frozen until you commit it; then I dispatch.

## What it adds

- `runner-program-read.ps1`: after the frames are recorded the driver presses **F9** (the game's own Report this key: it saves the match so far as a file on the runner) once, waits 90 frames, copies the recorder's `solo-*.json` to `read/match/` and prints the file's name. `F9 = 0x78` joins the key table.
- `friend-read-windows.yml`: a step replays that file with `span_events.gd` and prints the span, each moment with its tick, the body kinds, and a FINDING when something is missing; `span.txt` goes into the kept numbers and the summary. A missing file or a file that does not reproduce is printed as the result, not hidden.
- The driver self-test: the key list is held with F9 (38 then 39 checks ok), the F9 press is once, after the frames, copies only `solo-*.json`, says names not paths, and the workflow step is held.

## Needs your word (a Legal-reviewed list moves)

The self-test held the driver to the ordinary keys (RL-449 (3)). **F9 is the game's own "Report this" key** (a documented player function that writes a plain file on the player's PC, nothing sent), not a debug, bypass or flash word, but the list is Legal's: please confirm with Legal that one F9 press is inside RL-449's "ordinary keys", or tell me to take it out and read the file another way (no other key saves a match before it is over).

## Checked

Driver self-test 39 checks ok; the ps1 parses (Windows PowerShell parser); `check-workflows` and `check-workflow-shell` ok; content screen 0. Not run on a runner: no dispatch before it lands.

## After it lands

One dispatch at a time: `gh workflow run friend-read-windows.yml --ref main -f frames=3600` (about 50 min; the longer pattern that powers up to full before a charge and the full span come after I see what this run's file shows). It will say which of the six moments the present pattern reaches, and confirm `horde_arrive` and the beam's event name from a real list (your request).
