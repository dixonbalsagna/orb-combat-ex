# Smoke test of the built program Orb gets tonight (e86c642b, lan-horde zip)

QA, 2026-12-15, for the EP. The zip in `homework/Files/desktop/e86c642b-ORB-PRIVATE-lan-horde/` (sha256 042e0404a692…, matches its `.sha256.txt`), unzipped in a scratch folder. The exe and its pack were not changed: an `override.cfg` beside the copy adds `scripts/q_probe.gd`, which presses simulated pad and key events and reads the game. Headless, 1280 by 720, data folders moved by `tools/godot-run.sh --program`, one run at a time at below-normal priority, on a PC with other sessions' Godot jobs running (frame times are indicative only). No network run (no ENet, discovery or address checks).

Verdict sent to the EP: **good to play**, with the notes below.

## What passed

- **Switches:** 25 rows / 28 keys on, read from the program's own pack (the build record's two new ones included: `far_flat_out`, `entry_ease`). Horde data in the running program: refill 30 ticks, entrance speed x2.0, spawn 40 bh, `farFlatOut` true (farBh 19), `entryEaseTicks` 8.
- **All runs:** exit 0, 0 script errors. The only ERROR lines are the engine's "leaked at exit" clean-up lines.

| Run | Result | Longest frame in play | Frames over 33 ms |
| :--- | :--- | ---: | ---: |
| Pile-On, one player (`solo`), flights at 100 s and 150 s | waves 1 to 7 in 275 s, cut at the time limit; then dials, quit mid-match | 149 ms (first tenth of a second) | 3 of 16,647 |
| Pile-On, two players (`two`, run 1) | join, split, all 8 waves cleared in 5:55, Save this match, Play again, F9, quit | 1,805 ms (see note 3) | 21 of 23,766 |
| Pile-On, two players (`two2`, run 2) | the same | 780 ms (see note 3) | 15 of 24,043 |
| Against the computer (`ai`) | ended by K.O. at 5:58; Save this match; Main menu; quit | 96 ms | 22 of 24,678 |
| Second start on the same data (`again1`, `again2`) | Easy and pad read back; quit mid-match | 106 and 108 ms | 4 of 1,222 and 7 of 1,391 |

### The new Pile-On speed (observer reading the sim each tick; `solo` and `two`, `far2`)

- **Half-second refill:** 240 of 240 felled places (solo) and 482 (two players; 480 at 30 ticks and two at 29) were set to refill 30 ticks after the fall; fall to next arrival 30 ticks at the median and at the 90th percentile (the long gaps are the ten-second breathers between waves).
- **Eased arrivals:** an entrance lasts 26 ticks (longest 29). Its last 8 steps fall evenly (for example 1.46, 1.28, 1.10, 0.91, 0.73, 0.55, 0.37, 0.18 bh a tick, from a peak of about 1.59); the steps never rise in 220 of 243 entrances (solo) and 443 of 481 (two players), the rest have a last step a little bigger than the one before it (the end step that puts the body on its place).
- **Calm circling:** bodies within 5 bh of their mark move at a median 0.17 to 0.21 of flat-out speed (90th percentile 0.32 to 0.34), their `speedMul` of 0.35 or less.
- **Far bodies back:** in the two-player run a circling body more than 19 bh from its mark was seen 29 times, at a median 1.12 of flat-out speed (90th 1.28), and between 12 and 19 bh at 0.93; so they fly back flat out. In the one-player flights (player up to 99 bh a second) no circling body was ever more than 12 bh out; the only bodies over 19 bh were entrances (phase 1).

### Two players, one process

The join (a button on pad two) took 0.2 s; both plates drawn at once. The camera rig's mode went merged, solo, merged, **split at 1.9 s** (the split opening), then in run 1 closing at 10.0 s, merged at 10.5 s, **opening at 15.3 s and split at 15.7 s** when the two bots flew apart (seat one left, seat two right, 7 s), merged again at 41.7 s. In run 2 the picture was already split when they flew apart and stayed so until it merged at 54 s. After Play again both players were in from the first tick (plate two at once, hints 2.2 s later; the `GB-026` fault is gone).

### Dials (developer keys on, `solo` and `dials`)

| Press | Step | What the program holds |
| :--- | :--- | :--- |
| start | arrival 2, top speed 1, lunge 1 | respawn ticks 30, speedMul 2.0; rig `pile_top_speed` 0.0, `lunge_gentle` 0; line "dials: arrival speed 2/3 the file's own, picture top speed 1/3 as today, lunge camera 1/3 today's" |
| F5 | arrival 3 ("slower") | respawn ticks 45, speedMul 1.0; Settings part `dial_arrival=3` |
| F12 | top speed 2 | rig `pile_top_speed` 1.5; `dial_top_speed=2` |
| Ctrl+F12 | lunge 2 | rig `lunge_gentle` 1; `dial_lunge=2`; screen note "LUNGE CAMERA 2 of 3 the new one" |
| Shift + each | back to 2, 1, 1 | numbers back to the file's own; Settings part empty |

The report text (the feedback panel's Copy report, `feedback_report()`) holds `Settings: defaults` at the start and `Settings: dial_arrival=3, dial_lunge=2, dial_top_speed=2` with all three moved.

## Notes (follow-ups, none stops play)

1. **F9 writes no file after the arrival dial (F5) has moved.** The dial drops the match's replay by design (`recorder.armed` false), so `record_file` has nothing to save. F9 with no dial, and with only the two camera dials moved, wrote its file. The player gets no file and (as far as the probe could see) no word. Copy report still works and names the dial.
2. **The F9 file carries no Settings line** (its keys: build, kind, marks, mode, pc, reason, replay, savedAt, slot, tick). Only Copy report and the match record carry `Settings:`, so an F9 file cannot say where the camera dials were.
3. **A 0.8 to 1.8 s hitch about 3.7 s after player two joins** (T 5.7 to 5.9, tick about 345), in both runs. The 13 December smoke showed a 1.2 s stall at about the same time in a thrown-away run. It sits where the pair's poses are baked on demand ("44 baked on demand", 29 slices over budget); the log does not say more, and other sessions' load may add to it.
4. **One 61 s frame in the menus** in run 1 of the two-player case (category menu, first label T=0), not repeated in run 2 (worst menu frame 83 ms); read as the PC being starved by other jobs, not as a game fault.

## Not covered

- Nothing was drawn or heard: frame times are the processor's share only. The first screen (the flashing notice) is skipped in a headless run.
- No real controller (the probe gives pad one to player one as the game does for a plugged-in pad). The pads are bots; the results say the modes finish, not that they balance.
- No network: LAN, discovery, address and firewall pieces of this build were not touched.
- "Far bodies back" in the one-player flights could not be read as flat-out flight (nothing circling went far); the two-player run did.
- The picture itself (pane sizes, nobody drawn off the picture) was not looked at; only the camera rig's mode names were read.

## Files

`scripts/q_probe.gd` (the probe, with the pack observer, the flee move and the dials cases), `scripts/run.sh`, `scripts/keys.mjs`; `logs/` hold each run's own `Q` lines (cut from the run logs, no engine banner) and `runs.txt` with the wall times. Cases: `solo`, `two`, `far`, `dials`, `ai`, `again`. Run: `SMOKE_DIR=<scratch> REPO=<repo> bash run.sh <log name> <case> <data folder name> <limit s>` after unzipping the build into `<scratch>/pkg/` and writing an `override.cfg` beside the exe that autoloads the probe.
