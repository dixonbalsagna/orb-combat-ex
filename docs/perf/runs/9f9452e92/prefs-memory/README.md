# UI's preferences-in-memory patch against the join probe (2026-12-15)

Question (EP brief): on HEAD plus `docs/ui/pending/prefs-memory/prefs-memory.patch`, with fresh data folders and several joins, is there any preferences-file call on the main thread after frame 0, and any hitch at the join?

## Answer

- **No preferences-file call on the main thread after frame 0, in all 9 patched runs.** Without the patch the same probe makes 827 to 1,199 of them in 45 s. With the patch the six writes of a fresh folder all run on the worker thread (about 0.3 to 0.4 ms each, off the HUD's tick).
- **No hitch at the join:** in the 8 fresh-folder joins the worst frame between the join and the third chase hint (frames 85 to 400) is 20.6 ms or less in 7 and 23.7 ms in one; the worst frame in a whole run is 20.6 to 29.2 ms and is never at the join. Honest limit: the stall was intermittent (2 in 8 fresh joins before), the 3 unpatched controls here did not stall either, so the no-hitch result alone is weak; the no-main-thread-call result is the one that is certain.

| build | runs | fresh folder | main-thread file calls after frame 0 | worst frame near the join |
|---|---|---|---|---|
| HEAD (control) | 3 | 3 | 827, 833, 1,199 | 21.1 to 22.9 ms |
| HEAD + patch | 9 | 8 (run 1 not: two invalid tries wrote the folder first) | 0 in all 9 | 19.6 to 23.7 ms (fresh); 26.5 ms (run 1) |

## Method

- Scratch exports of 9f9452e92 in Orb's full state (28 keys of 25 rows), one with the patch; every `FileAccess.open` and `file_exists` in `ui/core/ui_prefs.gd` goes through a timer that writes the frame, the thread (main or worker) and the time. Headless 1280 by 720, a one-player Pile-On, a second pad pressed 90 frames after the first wave, the bot plays both seats; normal priority, load 1 to 18%, no other session's run counted as disturbing. A fresh folder is a data folder moved aside before each run.
- The patch file has been parked again since I built (it now also touches `ui/tools/text_size_check.gd`, a test file that does not exist at 9f9452e92); the runtime files `ui_prefs.gd`, `ui_hud.gd` and `hud_check.gd` that I tested are the same as the current patch's on HEAD (2d1bf3c78). I did not run UI's checks.
- "Frame 0" is the probe's first measured frame, after the match is built: the first read of the file (menu choices, options) happens before it, as in the game.

## Seen on the way

- In patched run 1 the first read of the file, at frame 0, took **4.25 s**. That run was the third try of three, after two disturbed tries had just written the same folder, with other sessions' programs starting around it. It is before play and no part of the fight, but it is the same kind of stall as the 151 ms seen before, and it supports a slow file open of a just-written file (a scan on access) as the cause.

## Files

`runs.txt`, `patched-run-file-calls.txt`. Tools: `docs/perf/tools/pileon-chase/hook-join.mjs` (now times every UiPrefs file call by thread), `join-top.mjs`. Raw frames are kept outside the repo.
