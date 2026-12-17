# Smoke of Orb's copy `4d8ddb22` (Pile-On, LAN trial build)

QA, 2026-12-17, for the EP. Zip `orb-combat-ex-ORB-PRIVATE-windows-x86_64-4d8ddb22-lan-horde.zip`, sha256 `93e19dbdadd11f8463585136368f527264f569c67e747ba5da5c19c3c661d941` (matches the `.sha256.txt` beside it). The unzipped folder was copied to scratch and run from there; nothing in `homework/` was written. Isolated user data, headless, 1280 by 720, below normal priority, one run at a time. Simulated pads and keys; nobody looked at a picture and nothing was heard. No network checks on this PC.

## Verdict: GOOD TO PLAY

All 10 runs exit 0 with no script errors, parse errors or warnings of ours; the only engine lines are "leaked at exit". The switches read as set from the program's own pack: **26 rows, 29 keys, 0 wrong** (the 355e8646 smoke had 25 rows, 28 keys; the one new row is the rest swing). `dev_keys` is on in the program (the dials case read it).

## Asked this time

| Ask | Read |
| :--- | :--- |
| Starts | Main scene 6 to 7 s after launch, booted card closed at about 20 s, the same as before. Mode list: solo, versus, couch 2v2, horde, practice, custom planet, lan, campaign, back, quit |
| A Pile-On alone | Runs to its 275 s cap in wave 6, 251 felled, 1,365 of 1,600 health left, **17.0 pack blows a minute** (355e8646: 17.4). Refill 12 ticks on 251 of 251 arrivals; entrances 26 ticks (longest 30), last steps falling in 223 of 251; circling bodies near the player at 0.19 of flat-out. Worst play frame 138 ms (tick 6, match start); 5 of 16,646 frames over 33 ms |
| Two players | Joins; all eight waves cleared, 523 felled, health left 1,365 and 1,452; pack blows a minute 13.2 (11.8 without the apart flight) and 8.1. Save and F9 both wrote files; the log copy beside the report has no account name or user path |
| A duel against the computer (Medium) | K.O. at T 327, Save this match wrote the save file. Two frames of 100 ms or more across the run (worst 187 ms at T 277); the PC had other sessions' jobs running, so indicative only |
| The trial rows read back from the build | 26 of 26 rows as the build record says, read from the program's own pack, 0 wrong |
| Errors in the log | None of ours in 10 logs |
| First-join hitch | Three fresh-data joins, each run alone: worst frame in the 10 s after the press **31, 38 and 44 ms**, none over 100 ms, 0 to 4 frames over 33 ms. The two-player run: 30 ms. The 355e8646 copy read 28 to 29 ms; the 15 December morning copy 0.8 to 1.8 s. The extra 10 ms is within what other sessions' load does to a headless run |

## Same checks as before

- **Dials:** F5, F12 and Ctrl+F12 each moved one step and the note showed; F9 with no dials wrote `settings: defaults` and no `replayExact`; after the arrival dial moved, the report read `dial_arrival=3, dial_lunge=2, dial_top_speed=2` with `replayExact: false`.
- **Play again** keeps both players in without a press; **quit mid-match** and **Close the game** closed the program within 10 s.
- The log copy, the second copy and every report file hold no account name and no user path.

## Not covered

The picture and the sound (so dash trails, the crater fix, curve-one's fade, the lunge buzz and the behind-warning buzz are checked only as "no error", not as seen or heard), the rest swing's turn between waves, the charging stack's feel (the gate read has the numbers), a real pad, a person playing, anything over a network. The web build. The build's own gameplay hash (8f4c1b43534b1fa6) was not re-run here.

## Files

`scripts/` (the probe, runner and key list, from the 355e8646 smoke with only the token changed) and `logs/` (each run's `Q ` lines and `runs.txt` with the wall times). To run: copy the unzipped build into `<scratch>/pkg/`, add an `override.cfg` beside the exe autoloading `q_probe.gd`, write `keys.json` with `keys.mjs <tree of the commit> <out>`, then `run.sh <log> <case> <data folder> <limit s>` with `SMOKE_DIR` and `REPO` set. The data folder's path must hold `smoke-4d8ddb22`.
