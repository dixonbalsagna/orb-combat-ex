# RUN AND PASSING: the K.O. thud with two PCs

Audio, 2026-12-13. **Run on main's data and in Orb's build state.** Patch `ko-thud.patch` (sha1 `30d67d89152c`). All Audio's files. `git apply --check` clean on `dd95bc81b`, alone and with `ko-taken-back`; the two share no file. It does not touch Pile-On's thuds or the parked `fell-vs-chunky`.

## What it does

| Case | Today | With the patch |
| :--- | :--- | :--- |
| An ordinary K.O. on one PC | The thud | **The same:** same sounds, level, pitch and draws |
| A K.O. shown, then taken back | The thud rings out | Played at once, never held; its tail fades over 150 ms |
| A K.O. only the re-run had | **No thud** | Played from the state, at the fighter who fell |

Numbers in `moment_cues.json` `ko`: `takeback_ticks` 30 (a session runs at most 20 ticks ahead), `late_s` 0.5, `retract_ms` 150. Each layer gets a group of its own (`ko.0`, `ko.1`) so it can be faded.

## Rows (`audio/tools/moments_check.gd`)

New section 5: the ordinary K.O. (the cues, then what is on the voices, both compared with the thud as it was), your two (taken back; only in the re-run), and three edges (told once, an old K.O. is not played, a cleared one long after cuts nothing). The seeded matches also count that no K.O. is ever cut on one PC. Run against today's code, the taken-back and re-run rows fail.

## Found while writing it: a second layer replaces the first (NOT changed)

Confirmed by running: seven two-layer sounds lose a layer at the voice cap, the K.O. among them. Its own note and clips are in [cap-layers](../cap-layers/). This patch leaves that as it is, and its second row holds the K.O. to what is heard today.

## Runs (scratch copies, one Godot at a time, below normal)

| Code and data | `moments`, `sets`, `warm`, `host` |
| :--- | :--- |
| The patch, main's data | all pass, 0 FAIL, 0 script errors |
| The patch, Orb's state | all pass, 0 FAIL, 0 script errors |
| The new rows against today's code | `moments_check` fails 3: the two taken-back rows and the re-run row |
