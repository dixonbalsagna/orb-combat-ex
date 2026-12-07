# Window 9: the horde G3 with G8b at 600 (Simulation, 2026-12-06)

**The tree:** main dcffd79e plus, in order:
- `horde-core` 5581851c (G8b's line 600);
- Encounter's `horde-director` 03d2817e, then `horde-lunge-pace` 5c0801e9;
- the grants: Controls 85af72a9, Netcode 36abb245, Tools b13eabde;
- Tools' `horde-fixtures` d8647c4c.

The park and its full reading are in `docs/sim/pending/horde-first-size/README.md` ("Window 9: the G3 at 600").

**How the runs were made:**
- the tree's own `godot-run.sh`, headless, below-normal priority, a new data folder per run;
- three lanes, one Godot job each, beside the EP's window 8 gate.

## Result

- **G3 to G9 pass.** 1,000 of 1,000 runs end by a ruled end, and 20 of 20 replays match.
- **G8b fails:** 8 jumps over 600 units, one in each of 8 runs (604 to 784). None is a lunge.
  - five lodges in a tower (World's);
  - two seats coming back under the ground (Encounter's `_seats`);
  - one arriving rush dropping off a ridge (Simulation's `stepRush`).
- **The largest step under the line:** 580.
- **Run length:** median 341 s (the last G3: 359 s); run for run, 0.948 of the old.
- **The jump row** passes at 600, and its negative control sees the homing and the jump.
- **`horde_check`:** 124 checks, 0 failed.

## Files

- `gates/`:
  - `gates_A.txt`, `gates_B.txt`, `gates_C.txt`: runs 0 to 332, 333 to 665 and 666 to 999 (the RUN lines, the JUMP lines, the verdicts);
  - `g3read.txt`: the three lanes read together, against the last G3 (`docs/sim/runs/4408efad/horde-first-size/gates/runs.txt`).
- `checks/`:
  - `jump_row.txt` and `jump_row_neg.txt`;
  - `horde_check.txt`;
  - `laneA.log`, `laneB.log`, `laneC.log`.
- `probes/`: each jump traced on a copy of the tree. `probe-horde_gates.diff` is the probe's change to the gates tool: a state dump of the jumping body before and after its tick, the tick's events, the ground at both ends, and a per-tick trace of one slot.
  - `probe45.txt` and `probe679.txt`: the tower lodges;
  - `probe934*.txt` and `probe814*.txt`: the seats back under the ground (`g`: the ground; `t`: the trace from before the seat left);
  - `probe598.txt`: the ridge drop.
- `scripts/`: the runner, the lanes, the reader, the first probe edit and the gates tool's 650 edit (`gates650.py`), as `.txt`.

## After the EP's rulings (the same day)

The final chain:
- `horde-core` 99df9a88: G8b's line at 650, and a lodge tick is a placement, on its own row;
- Encounter's `horde-lunge-pace` ae99b752, with the floor for a seat coming back;
- the Tools grant 29926294;
- the rest unchanged.

- `final/`:
  - the 8 jump runs (`f_<run>.txt`): all pass, every one plays as in the G3;
  - CI's jump row and its negative control (both pass at 650);
  - `horde_check` (127 checks, 0 failed);
  - the lane logs.
- `rush-drop-cap-horde/`: the 8 jump runs on window 9's first cut with `docs/sim/pending/rush-drop-cap/` and the line at 600 (scratch only).
  - Run 598's largest step is 380 (it was 604).
  - Runs 814 and 934 still jump there, because that tree had Encounter's 5c0801e9, before the seat floor.
