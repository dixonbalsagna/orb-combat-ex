# The hitch after player two joins a Pile-On (2026-12-15)

Question (EP brief, from QA's smoke of e86c642b): a 0.8 s, then 1.8 s hitch about 3.7 s after player two joins, at match tick about 345; QA suspects the pair bake. Measure it, name the cause, propose a fix.

## Answer

- **It is not the pair bake.** It is the HUD reading and writing its small preferences file (`UiPrefs`, `ui/core/ui_prefs.gd`) in the middle of the fight, in the first three "a press can chase" hints a data folder has ever shown. The file call itself stalls now and then: the same read costs 0.2 to 1.2 ms normally and took **151 ms** once.
- Owner: **UI** (`ui/core/ui_prefs.gd`, with its callers in `ui/core/ui_event_hub.gd` and `ui/hud/ui_hud.gd`).
- It is intermittent and only on a data folder that has not yet shown the hint three times (QA's smoke starts each case on a fresh folder, which is why both runs showed it). Whether Orb's own folder still has hints to show is not something I can read (their data is not mine to open): their `ui_prefs.json` holds `taught_chase_n`, and under 3 means they will meet it.

## What was measured

- Scratch export of e86c642b6 in Orb's full state (28 keys of 25 rows set and read back), headless at 1280 by 720: a one-player Pile-On, a second pad's button pressed 90 frames after the first wave (as QA's probe does), then the bot plays both seats. Timers on the pose bake (every wave load, list build, on-demand find and bake, and each frame's slice), on each step of the HUD's part of the frame and on each HUD event, and on every call into `UiPrefs`. **15 runs:** 2 with no join as controls, 13 with the join; none on a loaded PC by my rules (load 0 to 14%, other sessions' Godot programs counted, at most 6 running).
- **The pose bake after the join is small.** In 13 join runs, nothing is loaded or built after the first 130 frames; there is no on-demand find; the worst on-demand bake is 2.0 ms; the worst per-frame bake slice is 2.5 ms. The "44 baked on demand" in QA's log is real and costs about 1 ms each at most.
- **The stall.** Two of the 8 join runs on a fresh data folder had one: 258 ms in the HUD's reading of events at tick 253 (first run, before the HUD was timed in detail), and a 170 ms frame at **tick 344** (2.1 s after the join) in which the HUD's read of `taught_chase_n` took 150.9 ms (`stalled-run.txt`). Tick 344 is the tick range of QA's 341 and 357. None of the 5 join runs on a folder that had already shown the hint three times stalled (they make no file calls there).
- **What the HUD does in a fresh folder, a 45 s match:** about 140 file reads (121 by the "how to report a problem" hint, which reads the file every frame while another line is showing; 19 by the chase hint) and 7 writes; each write is read-then-open-then-write on the main thread, each 0.3 to 0.5 ms normally. Opening the file for its first write took 160 ms in the same run, at the match start.
- The PC has real-time virus scanning on. A stall on a file that was written a second earlier fits a scan on access; I did not prove that.

## Limits

- Headless, the processor's share only. The stall is the operating system's, so it can differ on other PCs and may not be there at all on some (ADR 0013: nothing here says anything about any particular PC).
- 2 stalls in 8 fresh-folder runs is a small count; the 1.8 s QA saw was on a PC where the game took 81 s to start, so a 150 to 260 ms stall there could look like that. That scaling is a guess.
- My bots, not QA's, play the match, so the hint falls at tick 253 and 344, not QA's exact ticks.

## Proposed fix (UI's; not made)

Keep the file calls out of the fight: read `UiPrefs` into memory once (a static dictionary, loaded on first use and again if `UiPrefs.path` changes), have `get_value` and `get_bool` answer from it, and write the file from a worker thread (or at a pause, the match end or quit), never on the HUD's tick. That removes the ~140 reads and the writes from play. Cost: small (one file). Cautions: about 200 test lines set `UiPrefs.path` and delete the file between cases, so the memory must be dropped when the path changes and the tests that delete the file must call a `forget()` first; a crash before the write only teaches a hint again. After it, the check is the same scene: no `prefs_*` call after the first frame.

Not the fix: spreading or advancing the pose bake. It takes under 3 ms a frame in these runs.

## Files

`runs.txt` (every run's validity), `stalled-run.txt`, `worst-frames.txt`. Tools: `docs/perf/tools/pileon-chase/` (`hook-join.mjs`, `join-top.mjs`; `prepare.mjs --join`, `run-scenes.mjs --extra`). Raw frames are kept outside the repo.
