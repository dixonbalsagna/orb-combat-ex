# Smoke of Orb's copy `454c53c0` (Pile-On, LAN trial build, 0.1.2)

QA, 2026-12-17, for the EP. Zip `orb-combat-ex-ORB-PRIVATE-windows-x86_64-454c53c0-lan-horde.zip`, sha256 `f03d4971a8ef6d3a2890adb71dad13b56b7af142e943474f82b169f4514e56ec` (matches the `.sha256.txt` beside it and the EP's brief). The zip was copied to scratch and unpacked there; nothing in `homework/` was written. Isolated user data (one folder a run), headless, 1280 by 720, below normal priority, at most two runs at once, no network checks. Simulated pads and keys; nobody looked at a picture and nothing was heard.

## Verdict: GOOD TO PLAY

All 13 runs exit 0. No script errors, parse errors or warnings of ours in any log; the only engine lines are "leaked at exit". The switches read as set from the program's own pack: **29 rows, 32 keys, 0 wrong** (4d8ddb22: 26 rows, 29 keys; the three new rows are `height_tilt`, `calm_sweep`, `rear_third`). `dev_keys` is on in the program.

## What was new, checked one by one

| New item | Read |
| :--- | :--- |
| Height tilt ON | The rig reads `height_tilt=true`, horizon 0.85, cap 15. One player in Pile-On flying straight up for 18 s (to about 6,500 units over the ground): tilt 9.8 degrees at 6 s, 15.0 at 12 s and 18 s; diving back: still 15.0 at 5 s and 10 s down, 6.1 at 15 s, **0.00 on landing and 4 s later**. Nothing tips on the ground. Fighting in an ordinary Pile-On the tilt reached 8.3 degrees (solo) and 8.6 (two players); in a duel 9.6 |
| Ctrl+F4 cap steps | Four climbs, one Ctrl+F4 press before the last three: peak tilt **15.0, 22.5, 12.0, 15.0** degrees (the dial file reads 12, 15, 22.5). The same climb and dive each time, back to 0.00 on landing every time |
| Ctrl+F5 horizon steps | From the start step 2 (0.85): one press went to step 3 (0.90), a second to step 1 (0.80); the dial file reads 0.80, 0.85, 0.90 and the rig's `ht_horizon` followed. The ground-kept effect on the picture is not seen (needs eyes) |
| Dials line, note and report | The dial line shows "tilt: ground kept 2/3 ... (horizon at 0.85), tilt: most it tips 2/3 15 degrees" at the start; the note for the screen showed ("TILT: MOST IT TIPS 1 of 3 12 degrees"); the report's Settings line read `dial_arrival=3, dial_cap=1, dial_horizon=1, dial_lunge=2, dial_top_speed=2` with `replayExact: false`; Shift and Ctrl+Shift stepped back to the starts. F9 with no dial moved still wrote `settings: defaults` |
| Calm sweep | `calm_sweep=true` read from the rig. The two-player run (where it does nothing, by design) and the one-player Pile-On run ran clean; the look is not covered |
| Scatter pace A (0.85) and lead-room | **The live number is not 0.85.** `CamParams.POC_TWO_PACE` reads **0.7** (lead-room took it down from scatter pace's 0.85, in 728effac2/454c53c0c); `POC_TWO_LEAD` true, `POC_TWO_LEAD_MAX` 0.85 (the take-up cap, as scatter pace's limit), part 300, pick 3.0, in 0.06. That is what the commits say, so I read it as right, not a fault. The two-player run (8 waves, 6.1 min) ran clean; the look is not covered |
| Rear third ON | `play.rear` reads `enabled true`, coneDeg 60, bh 4, windupTicks 30, gapTicks 600/480/300 (easy/medium/hard). The two-player run's pack blows a minute fell to 9.4 and 10.0 (4d8ddb22: 13.2 and 8.1), no seat felled (health left 1,441 and 1,440 of 1,600); one player alone 17.2 (4d8ddb22: 17.0) as before |
| Hold clock | The pack holds `holdCount`: easy "window", medium and hard "since" (GD section 8); `sees` true at medium and hard, stickFromTicks 28; the trial row `grab_charge` is on (so the hold answers read the set). **No separate "hold-clock" switch or file is in this commit** (its park folder is not in the repo either), so there was nothing more to read |
| Stick chances | With `grab_charge` on, the set reads medium `windowTicks` 300, `byCount` [0, 0.3, 0.6], `byCountStick` [0, 0.15, 0.3]. A duel against the computer at Medium with the bot holding B (50 frames) and pushing the right stick (45 frames) ran to **K.O. at T 248 (the computer won)**, no error. I did not count the hold answers (my feed-line count matched nothing), so this is "runs, no error", not "the chances fired" |

## Same checks as the 4d8ddb22 smoke

| Ask | Read |
| :--- | :--- |
| Starts | Main scene 6.1 to 6.8 s after launch, booted card closed at 17.6 to 19.1 s (4d8ddb22: 6 to 7 s and about 20 s). Mode list: solo, versus, couch 2v2, horde, practice, custom planet, lan, campaign, back, quit |
| A Pile-On alone | Runs to its 275 s cap in wave 6, 248 felled, 1,361 of 1,600 health left, **17.2 pack blows a minute**. Refill 12 ticks on 248 of 248 arrivals; entrances p50 26 ticks (longest **32**, the last read 30), last steps non-increasing in 217 of 249 (4d8ddb22: 223 of 251); circling bodies near the player 0.18 of flat-out. Play frames over 33 ms: 16 of 16,717 (4d8ddb22: 5 of 16,646), worst 150 ms at tick 6 (match start). A second job (the duel) ran beside it, so the frame counts are indicative only |
| Two players | Joins; all eight waves cleared, 523 felled, health left 1,441 and 1,440; pack blows a minute 9.4 (8.1 without the apart flight) and 10.0 (9.1). Save and F9 both wrote files; the log copy has no account name or user path. Play again keeps both players in without a press |
| A duel (Medium) | K.O. at T 248, Save wrote the file; worst play frame 100 ms at tick 47 (match start) |
| Dials | F5, F12 and Ctrl+F12 each moved one step and the note showed (see the table above for the tilt pair); F9 with the three camera dials wrote `dial_lunge=2, dial_top_speed=2`, with the arrival moved `dial_arrival=3` and `replayExact: false` |
| Quit mid-match, Close the game, a second start (Easy kept), the log copy beside a report | Each ran and exited 0; the log copy and every report file hold no account name and no user path |
| First-join hitch | Worst frame in the 10 s after the press: **26, 31 and 28 ms** (and 25 ms in the two-player run), none over 100 ms, 0 over 33 ms. Joins 1 and 2 ran beside the duel and Pile-On solo; join 3 beside the two-player run, so the readings are slightly pessimistic if anything. 4d8ddb22: 31, 38 and 44 ms |

## Notes for the EP

- Entrance length now peaks at 32 ticks (4d8ddb22: 30; the entry ease of 8 ticks is a trial row that was on in both). Not a fault; the run's median is 26 as before.
- Pack blows a minute with two players fell to about 9.5 and 10 from 13.2 and 8.1; with the rear-third rule on, blows from behind are rare by design, and no player was felled. A read of that would be a separate job.
- The first tilt run (`logs/tilt.txt`) printed the height as 0 (my probe subtracted the wrong way round); `logs/tilt2.txt` has the fixed probe and is the one to read. The tilt figures in the first run agree.

## Not covered

The picture and the sound (so the tilt's look, calm sweep, lead-room's middle-of-the-picture, dash trails, the crater fix and the lunge and behind-warning buzzes are checked only as "no error" and as numbers, not seen or heard), the hold answers' firing, a real pad, a person playing, anything over a network (LAN included), the web build. The build's own gameplay hash (8f4c1b43534b1fa6) was not re-run here.

## Files

`scripts/` (the probe, runner and key list: `q_probe.gd` is the 4d8ddb22 probe with the new `_check_new`, the tilt, duel and Ctrl+F5/F4 lines) and `logs/` (each run's `Q ` lines and `runs.txt` with wall times). To run: copy the unzipped build into `<scratch>/pkg/`, add an `override.cfg` beside the exe autoloading `q_probe.gd`, write `keys.json` with `keys.mjs <tree of the commit> <out>`, then `run.sh <log> <case> <data folder> <limit s>` with `SMOKE_DIR` and `REPO` set. The data folder's path must hold `smoke-454c53c0`. New cases: `tilt`, `duel`.
