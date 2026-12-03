# W4 combined read: rows and script (QA, prepared 2026-12-02, run 2026-12-02 to 03)

**Run on `913f3587`. The reading is `docs/qa/readings/w4-combined.md`;** the rows and the script stay here for the next read.

    bash docs/qa/pending/w4-read/run.sh <commit> <empty folder outside the repo>

- **Runs:** 576 matches, computer against computer (Easy, Medium, Hard; switches off and on; 96 a cell, seeds 1001-1012, 2001-2012, 3001-3012, 4001-4012 in both seatings), then the 60-match §5c batch. At most 3 jobs at once, below normal priority. The time for the 576 was not measured.
- **Six switches on:** `landmark_swing`, `beam_trial`, `grab_charge`, `ballistic_shots`, `flee_rules`, `beam_segments`. Every run reads them back from the game.
- **Probe:** Simulation's `onarm_probe2_make.py` builds it from QA's `wave_read.gd` (the same matches, plus fade ledgers). A one-match smoke of each arm runs first.
- **Before:** `docs/qa/runs/02fc5163/wave1/` (window 3, the same seeds).
- `in-the-tree.txt` records what landed. A row whose change is not in the commit is read and marked "not landed", not passed.

## Rows

| # | Row | Bar | If not | From |
| :--- | :--- | :--- | :--- | :--- |
| 1 | Length median, p10, p90 | 360 to 480 s; p10 at least 300; p90 at most 660. Easy computer cells are not the length row | | §7.1 |
| 2 | **Medium off p10** (L4 300 with `dmgMul` 1.02) | at least 300 s | L4 back to 275; `dmgMul` stays | §7.6 |
| 3 | **Hard on median** | at most 510 s | fade lever (b), a longer quiet wait | §7.1 |
| 4 | **Spell fade**, by the flee rules' own spell count (opening count above 0 or back turned), not QA's "running" bucket | 0 inside spells, on arm (a Rally's mend is traced, not counted); off arm reported; fade while apart reported | back to Simulation | §7.1 |
| 5 | **F6, per brink stretch** | a stretch with a turned back ends in a KO within 60 s more often than one with none, every level; off arm has no turns and says so | to Game Design | §7.2 |
| 6 | **Brink over 3 minutes without an opening** | none at Medium and Hard; Easy reported | seeds named, to Encounter | §7.4 |
| 7 | Brink to KO median, from the loser's first entry | Medium 45 to 90 s; **Hard 35 to 90 s**, both arms | Medium off under 40: Medium `close` 0.25 to 0.20. Hard under 35: its hunt press or urge down a step | §7.4 |
| 8 | **Row A** (struggles from a level start) | neither slot nor fighter over 60%, every level | to Simulation | §5 row A, §7.1 |
| 9 | Match wins by slot (beside row A: the spell-fade read saw a swing) | reported; a cell over 60% goes to Simulation | | §7.1 |
| 10 | Protagonist's wins | 45 to 55% pooled, off and on; cells reported. Medium on over 60% | to Game Design | §7.6 |
| 11 | `brinkEscape`: Medium openings from a turned back (on) | at most 20% | 0.8 to 0.6 | §6 |
| 12 | Destruction by tier; beams; struggles; grabs | reported | | |
| 13 | §5c: bounces 1.0 to 1.3; cap by tier; first contacts; halted 40 to 65%; slam 8 to 18% and its tier row; `5c.bounced` 20 to 40% at tiers 3 and 4 | as `qa/godot/bands.js` | | §7.7 |

**Row 13 before window 5:** the cap and first-contact rows are **expected to fail** until World's cap fix lands (Game Design §7.7); they are reported as that known fault. Slam and halted are read again after the fix before any lever moves.

**Not in this read:** the gravity well (needs scripted-pad or human matches); Encounter's count of hunting strings that end with no send (its own probe).

**Run (2026-12-02):** started on `913f3587`, which also holds brink-close A, B and C, so rows 6 and 7 read them. Setup, with the one fix to `run.sh` (the switch loader), and the one-match smoke of each arm passed. Simulation's probe generator is not in `913f3587`; `run.sh` took the copy on disk (sha1 3d247686), committed unchanged as `263d782d`.
