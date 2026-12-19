# Smoke of Orb's copy `a6e1b168` (Pile-On, LAN trial build, 0.1.2)

QA, 2026-12-18, for the EP. Zip `orb-combat-ex-ORB-PRIVATE-windows-x86_64-a6e1b168-lan-horde.zip`, sha256 `8e5bdfe64da268ea74a7d15570f4214fbadc474c39253e0d70c70066b3da2592` (matches the brief and the `.sha256.txt`). Copied to scratch and run from there; nothing in `homework/` was written. Isolated user data, headless, 1280 by 720, below normal priority, two runs at most at once, simulated pads and keys, no network. Nobody looked at a picture and nothing was heard.

## Verdict: GOOD TO PLAY

All 12 runs of this copy exit 0 (the 9 of the smoke and 3 timing reruns of the two-player case), and so does the one run of the previous copy used for comparison; no script errors, parse errors or warnings of ours; only "leaked at exit". The pack's switches read as set: **38 rows, 41 keys, 0 wrong** (454c53c0: 29 rows, 32 keys). One thing to hand to Camera or Performance, not a stop: in a two-player run the frames over 33 ms went from 3 to 34 to 70 (below).

## The new items, read from the pack

| New item | Read from the pack | Run briefly |
| :--- | :--- | :--- |
| swing_line and its ease | the trial row is among the 41 keys read, ON | Pile-On alone (7 waves in 275 s) and two players (8 waves) swung round at every break with no error; the picture is not covered |
| layout_calm_normal | `layoutCalmNormal` true in `camera/swing.json`; the rig reads it | two players, whole run, clean |
| pile_on_tips, rest_lens | rows ON (keys read); rest_lens on medium and larger by data | the breaks of both Pile-On runs, clean |
| plain_fight and down_grace | `DirPlainFight.on()` true; `down.lastGrace` true | duel against the computer at Medium: K.O. at T 300 (computer's first seat won), no error; Pile-On runs clean. The grace itself (two seconds from NEARLY BEATEN) is not re-run here |
| ground_depth, ground_cracks | rows ON | headless, so only "no error" (no picture) |
| pile_on_teaching | `UiData.feature` true | the Pile-On page and the behind-you hint were read on main (`docs/qa/runs/27e84805/pile-on-page/`); not re-read in this copy |
| The plate's stage words | `horde_plate_stage` true | read on main in the same record; not re-run |
| Animation's brace and follow-through | `RenderAnim.rush_brace` true, `follow_through` true (74 pieces) | no error through the Pile-On and duel runs; the picture is not covered |
| The speed dial, Ctrl+F3 | in the pack with its three steps: off, "copies and tracers (as the game plays)", "the full pick, and top-speed lines" | the dial starts on step 2 (level 1); three presses went to **3, 1, 2** with levels **2, 0, 1** and the note on the screen each time ("SPEED EFFECTS 3 of 3 ..."); the Settings line carries the dial |

## The same checks as last time

| Ask | Read |
| :--- | :--- |
| Starts | Main scene 4.7 to 5.1 s after launch, booted card closed at 14.9 to 15.5 s |
| A Pile-On alone | Runs to its 275 s cap in wave 7, 253 felled, 1,374 of 1,600 left, **16.6 pack blows a minute** (454c53c0: 17.2; 4d8ddb22: 17.0). Refill 12 ticks on 253 of 253; entrances 26 ticks, **longest 34** (454c: 32); last steps non-increasing in 219 of 255 |
| Two players | Joins; all eight waves cleared, 523 felled, 1,383 and 1,413 of 1,600 left, pack blows a minute 11.9 and 11.1. Save and F9 wrote files; play again keeps both players in. First-join hitch worst **30, 35 and 32 ms** across the three runs, none over 100 ms |
| A duel (Medium) | K.O. at T 300; worst play frame 70 ms at the start |
| Dials | F5, F12, Ctrl+F12, Ctrl+F5, Ctrl+F4 and now Ctrl+F3 each step and show their note; F9 with the arrival moved: `dial_arrival=3, dial_lunge=2, dial_top_speed=2`, `replayExact false` |
| Quit mid-match, Close the game, second start (Easy kept: the second run reads `ai_level=easy`), the log copy beside a report | Each ran and exited 0; the log copy and the reports hold no account name and no user path |

## One thing to look at: slow frames in a two-player run

In the two-player case, play frames over 33 ms: **70** (of 24,173, beside the solo and join runs), **44** (of 24,295, alone), **34** (of 23,650) and **58** (of 24,049) on this copy, against **3** (of 24,200, run just after, under the same machine load) on the 454c53c0 copy, and 5 in its own smoke. The worst play frame is still the start (106 to 112 ms, as before) and none besides it passes 58 ms. They are 34 to 58 ms (median 36), spread over all eight waves, in both the merged and the split picture, and **54 of the 58 located ones fall exactly on a half-second tick** (a tick divisible by 30): something runs every half second in a two-player run and costs 5 to 25 ms more. The one-player Pile-On shows 2 slow frames and the duel 2, so it is the two-player case. Headless, so it is the sim, the camera's maths or the HUD, not drawing. It is not a blocker (a 30 fps frame now and then every half second, in a headless run on a busy PC) but it is a regression since 454c53c0, and the half-second cadence points at something new (the layout calm's or the tips' or the rest lens' sampling, not isolated). A look from Performance or Camera, with the located log (`logs/two_s33b.txt`), would find it.

## Not covered

The picture and the sound (every look item above is only "no error"), the down grace and the plate's words in this copy, the page and hint in this copy, the rest swing's lens as drawn, a real pad, anything over a network (LAN included), the web build. The build's own gameplay hash was not re-run here.

## Files

`scripts/` (the probe is the 454c53c0 smoke and walk probe with the new-item reads, the Ctrl+F3 presses and a slow-frame print), `logs/` (each run's `Q` lines, `runs.txt` with wall times, `previous-copy-two.txt` for the comparison). To run: copy the unzipped build into `<scratch>/pkg/`, add an `override.cfg` beside the exe autoloading `q_probe.gd`, write `keys.json` with `keys.mjs <tree of the commit> <out>`, then `run.sh <log> <case> <data folder> <limit s>` with `SMOKE_DIR` and `REPO` set; the data folder's path must hold `smoke-a6e1b168`.
