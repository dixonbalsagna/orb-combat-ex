# Smoke of Orb's copy `355e8646` (Pile-On, LAN trial build)

QA, 2026-12-15 afternoon, for the EP. Zip `orb-combat-ex-ORB-PRIVATE-windows-x86_64-355e8646-lan-horde.zip`, sha256 `508e8fc32e219873433900eb5f80845179cf9066ee23441282f8c13ffedc400e` (matches the `.sha256.txt` beside it). Unzipped to scratch, isolated user data, headless, below normal priority. Simulated pads and keys; nobody looked at a picture and nothing was heard. No network checks on this PC.

## Verdict: GOOD TO PLAY

All runs exit 0 with no script errors (only the engine's "leaked at exit" lines). The 25 switches (28 keys) read as set from the program's own pack. The refill in the program's own `horde.json` is 12 ticks.

## Asked this time

| Ask | Read |
| :--- | :--- |
| No hitch after player two joins | Three fresh-data joins, each run alone: worst frame in the 10 s after the press 28 to 29 ms, none over 33 ms. The two full two-player runs: 27 and 30 ms. This morning's copy: 0.8 to 1.8 s. |
| F9 writes after F5 has moved the arrival | Yes. The file holds `dial_arrival=3` (with the other dials) in `settings` and `replayExact: false`. F9 with no dials: `settings: defaults`, no `replayExact`. |
| Refill reads 12 ticks | 249 of 249 falls (one player) set to 12; two players 479 at 12 and 3 at 11. Fall to next arrival p50 and p90: 12 ticks. |
| Pack blows a minute per player, two fighting, near 13 | **13.7 and 12.2** on this commit with the pad the ruling was made on (table below). My own bot in the built program reads lower: 7.3 to 12.3. |

## Pack blows, two players fighting

Encounter's two-seat probe (`docs/director/runs/e86c642b/pile-two-seats/pile_two.gd.txt`) on a scratch tree of `355e8646` in Orb's state (`tools/orb-state.mjs`), Medium, both seats the mixed pad, seeds 1001 to 1008, run to the end:

| | Player one | Player two |
| :--- | ---: | ---: |
| Pack blows landed a minute | 13.7 (10.3 to 15.8) | 12.2 (11.1 to 13.7) |
| Health lost in a run | 17% | 17% |
| Knocked down | never | never |
| Own body within 8 body heights, of wave time | 69% | 68% |

Game Design's expectation for 12 ticks was 13.5 and 12.5 a minute, 17% health lost, 68%.

In the built program with my bot (it holds guard through wind-ups and never dodges, so more blows are blocked than with that pad):

| Run | Player one | Player two |
| :--- | ---: | ---: |
| 1, from the join to the end | 12.3 (10.8 without the apart flight) | 7.3 (7.5) |
| 2, from the join to the end | 11.0 (9.2) | 10.8 (9.1) |

"The apart flight" is the 8 seconds in which both bots fly apart and press nothing, to open the split screen; the pack lands often then. Player two's low figure in run 1 did not repeat.

## Same checks as this morning

- **One player:** waves 1 to 7 in 275 s (stopped by the probe's clock), 17.4 pack blows a minute, 1,351 of 1,600 health left. Arrivals 26 ticks (longest 30), last steps falling in 222 of 252. Circling bodies 0 to 5 body heights: median 0.19 of flat-out. No circling body past 12 body heights with one player. Worst play frame 156 ms (tick 6, the start of the match); 3 of 16,647 over 33 ms.
- **Two players:** join in 0.2 s, both plates and hints at once; the screen split, closed and merged; all eight waves cleared on both runs; circling bodies past 19 body heights fly at 1.0 of flat-out (median, 30 samples). Play again keeps both in without a press. Save this match and F9 wrote files. Refill and entrances as above.
- **Dials:** F5, F12 and Ctrl+F12 each moved one step and the note showed; the report's Settings line names all three; Shift put them back. The log copy beside the report has no account name or user path.
- **A match against the computer (Medium):** K.O. at T 318, Save this match wrote. Three frames of 102 to 111 ms late in the match, taken while two other runs of mine were going; not re-measured.
- **Settings remembered** (preferences are now written off the main thread): Easy and the pad are read back on the next start, both after 20 s of play and when the game is closed straight after Start.

## Not covered

The picture, the sound, a real pad, a person playing, anything over a network. The web build.

## Files

`scripts/` (the probe and its runner, as this morning's with the pack count, the join window, the report-file fields and the quit-at-once case) and `logs/` (each run's `Q ` lines, `runs.txt`, and `probe_two_seats.txt`, the summary of the eight seeds). To run: unzip the build to scratch, add an `override.cfg` beside the exe autoloading `q_probe.gd`, write `keys.json` with `keys.mjs <repo> <out>`, then `run.sh <log> <case> <data folder> <limit s>` with `SMOKE_DIR` and `REPO` set. The data folder's path must hold `smoke-355e8646`.
