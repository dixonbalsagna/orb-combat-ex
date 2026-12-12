# Pile-On brawls at 1280 by 720: before and after (2026-12-12)

Question (EP brief): for one player and for two, how does main with Rendering's two patches (B3) compare with the build Orb has (A0); what do the two patches do on their own (B0 against B3); and what is the largest cost left with two players, and whose is it?

## Method

- Planet 7, first Pile-On match, release exports run **headless** at **1280 by 720** (the runner refuses a smaller screen) through `tools/godot-run.sh`, isolated data folder, one program at a time, 180 s a run, scenes `brawl-1p` and `brawl-2p` (Netcode's brawler bot), two repetitions, 12 runs. Quiet PC: load 0 to 6% before and after every run, no other Godot program; all 12 valid, none repeated. Each program ended with the timing hooks' known crash on closing (exit 2816), after its frames were written.
- Three builds:
  - **A0** = a959d9817, every trial row on except `fall_flight` (19 rows). Orb's build as played.
  - **B0** = 7f6ee8df1 in Orb's full state (`tools/orb-state.mjs`): main before Rendering's two patches.
  - **B3** = 813f2cfa6 in the same state: the two patches landed (550a57b50). It also holds UI's edge-arrow fix and a Simulation fix for a shot fired into the other fight.
- **B0 and B3 played the same fight**: camera position and live bodies agree on every match tick the two runs share (10,771 ticks for one player, 10,661 for two). So B0 against B3 differs in cost, not in what happened. UI's arrow fix was for the 64 by 64 screen and is not expected to act at 1280 by 720, so the difference is read as the two patches'; the fix was not switched off separately to prove it.
- Game counters (`n_*`) are in B0 and B3 and in A0; they are a few dictionary writes a frame.

## Limits

- **main has moved since B3 was built** (UI, Camera and checks), and none of it is in B3.
- Headless runs measure the **CPU side only**. The graphics card's share is not measured, and nothing here says how any particular PC will run (ADR 0013).
- **A0 and B3 are not the same fight.** B3 has more bodies alive (4.0 against 3.4 for one player, 5.3 against 4.4 for two) and about twice to four times the roof contacts. The before and after is what a player would feel, not the cost of one change.
- These figures do not compare with the earlier 64 by 64 runs (`../../c404cde05/re-time/`).

## Results (share of frames over 16.7 ms; median, p95, p99 in ms)

| scene | A0 (Orb's build) | B0 (before the patches) | B3 (with them) |
|---|---|---|---|
| one player | 5.51% / 9.27 / 17.02 / 22.41 | 1.68% / 9.41 / 14.29 / 18.45 | **0.91%** / 8.89 / 12.91 / 16.40 |
| two players | 49.30% / 16.58 / 25.38 / 30.94 | 6.34% / 11.36 / 17.13 / 22.22 | **3.13%** / 10.45 / 15.85 / 20.17 |

- **One player, A0 to B3:** from about 1 frame in 18 over budget to about 1 in 110.
- **Two players, A0 to B3:** from about every other frame over budget to about 1 in 32; better, not clean.
- **The two patches alone (B0 to B3):** they roughly halve the over-budget frames in both (1.68 to 0.91%, 6.34 to 3.13%), take 1.3 to 2 ms off p95 and p99, and leave the fight as it was. With two players the ground's mean drawing time (`v_tiles`) falls from 3.46 to 2.68 ms, about half of that in the keep-off work (0.83 to 0.43).
- Rendering's forecast was "16.2% to about 8%", worked out on 64 by 64 figures. The measured result is not comparable with it in either direction.

## What is left

`slow-frames.txt`: for each part, how many frames would still be over if it cost only its usual (median) amount. This is arithmetic on these frames, not a measured fix.

**Two players (675 frames over, of 21,598):** two things, about equal.

| part | mean in slow frames / in the rest, ms | frames still over without its excess | owner |
|---|---|---|---|
| ground tiles (`v_tiles`) | 4.67 / 2.62 | 332 | Rendering |
| sim step (`t_sim`) | 4.88 / 1.33 | 377 | Simulation (the hook covers the whole step, director included) |
| fighters drawn (`v_fighters`) | 2.96 / 2.11 | 489 | Rendering |
| both of the first two | | 64 | |

- Ground tiles account for more of the over-budget frames; the sim step has the bigger jump when it happens (over 5 ms on 272 frames, worst 15.9 ms, and 255 of those frames are over budget).
- **One player (196 over):** the sim step is clearly first: without its excess, 50 would be over.
- The slow frames come back at the same match ticks in both repetitions (two players 258 of 343 and 332; one player 88 of 100 and 96), so they come from what happens in the fight, not from the PC.
- **Not done:** which event or which code in the sim step makes the jumps. The hooks do not split the step; that is the next thing to measure if the EP wants the last frames.

## The fight against the last timing

B0 against the last flight build (A2, c404cde05, which lacked the wider lane gap and the press-to-press flurry): with two players it is about the same fight (5.35 against 5.50 bodies, 64 roof contacts in both). With one player the bodies are the same (4.0) but roof contacts rose from 36 to 60 over the two runs.

## Files

`compare.txt`, `scenes-summary.txt` (every part, roof windows), `slow-frames.txt`, `runs.txt` (run validity). Tools: `docs/perf/tools/pileon-chase/` (`run-scenes.mjs`, `scenes.mjs`, `slow-frames.mjs`). Raw per-frame files are kept outside the repo.
