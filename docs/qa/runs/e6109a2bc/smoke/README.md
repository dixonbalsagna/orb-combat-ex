# Smoke test of the built program Orb gets tonight (e6109a2bc, lan-horde zip)

QA, 2026-12-13, for the EP. The zip in `homework/Files/desktop/e6109a2b-ORB-PRIVATE-lan-horde/` (checksum matches its `.sha256.txt`), unzipped in a scratch folder. The exe and its pack were not changed: an `override.cfg` beside the copy adds `scripts/q_probe.gd`, which presses simulated pad buttons and reads the game. Headless, 1280 by 720, data folders moved by `tools/godot-run.sh --program`, one run at a time at below-normal priority. No network run.

## Faults

1. **"Play again" drops player two in Pile-On.** After a two-player run, Play again starts with player two's seat empty: their plate and hints are gone, a "left" note shows, and the join prompt is up. One press on pad two brings them back (plate at once, hints 2 s later). By reading: Pile-On's setup page has no two-player choice, so Play again re-sends "one player". (GB-026)
2. **A saved report has no copy of the game's log beside it** in a run with no errors. The copy is made while the log is still unwritten (the game reads it as 0 characters). After one line on the error stream it copies correctly. The match file itself saves. (GB-027)

## What passed

| Run | Result | Exit | Script errors | Longest frame in play | Frames over 33 ms |
| :--- | :--- | ---: | ---: | ---: | ---: |
| Pile-On, one player | all 8 waves cleared, 6:22; quit from the menu | 0 | 0 | 121 ms (first tenth of a second) | 28 of 23,081 |
| Pile-On, two players | all 8 waves cleared, 5:15; Play again; quit mid-match | 0 | 0 | 389 ms (first fifth of a second) | 24 of 20,943 |
| Against the computer | ended by KO at 3:58 (computer won); quit from the menu | 0 | 0 | 72 ms | 18 of 16,989 |
| Second start on the same data | settings read back; quit mid-match | 0 | 0 | 78 ms | 3 of 1,391 |

- **Switches:** 26 of 26 keys (23 rows) are on, read from the program's own pack; the build record says the same.
- **Settings:** saved; the computer level and player one's "controller" choice were there at the next start.
- **Reports:** "Save this match" on the result card wrote a file after all three matches, F9 wrote one mid-match; each file's replay is as long as its match.
- **Player two:** there is no two-player choice on the Pile-On setup page; they join by pressing a button on a second pad. Their plate appears at once and was drawn in every frame of play after. Their control hints came 1.9 s after the press (cause not checked).
- **Loading:** about 3 s for the first planet, 2 to 3 s from Start to the match.

Each run ends with the engine's "leaked at exit" lines (four ERROR, one WARNING). They are exit clean-up messages, not script errors.

## Not covered

- Nothing was drawn or heard: frame times are the processor's share only, on a PC at 22 to 55% load.
- No real controller. With none plugged in the game leaves player one on the keyboard and a pad press joins as player two, so the probe gave pad one to player one the way the game does for a plugged-in pad (three input fields, nothing in the match).
- The first screen (the flashing notice) is skipped in a headless run; the menu was reached through the pause list.
- One 1.2 s stall at 3.8 s showed once, in a trial run that was thrown away for the pad mistake above; it did not show again. Cause unknown.
- The pad is a bot. Its results say the modes finish; they are not balance readings.
