# Fallen-air row: horde_check T36 (Orb's playtest item 15)

Encounter, 19 December, for the EP's brief: a guard row that bodies felled in the air, by every attack, with fall flight off and on, land or go away within 300 ticks. The trace is in `docs/director/fallen-midair-2026-12-19.md`. The sim was sound. What Orb saw was the pane's fallen pictures after a course turn, which is Rendering's fix (b).

## What it changes

- `fallen-air-row.patch`: `sim/director/tools/horde_check.gd` only (136 lines in, 1 out). Check code only: no sim, data or render file changes, so replays and hashes don't move.
  - **T36**, appended to SECTIONS, plus a line in the header's list.
  - Seat 0 uses the game's own seats (`PLAYS`, so RB with X or Y is a blast) and stays about 2,000 units over the ground.
  - It cycles X, Y, B, then with RB a bolt, a tapped blast, a second bolt, and a fully charged blast (held for the charge plus 4 ticks).
  - The pad sends its family every tick, as a real pad does. Otherwise one RB press leaves every later X or Y a blast.
  - Two runs of 2,400 ticks, fall flight off and on (the setup's `hordeFlight`).
  - Each fall is sorted by what felled it and how:
    - a blast when one of the seat's shots landed on it that tick, otherwise a blow;
    - dropped, sent or launched;
    - with its height over the ground the tick before.

    A body that fall flight carries into a flight slot is followed back to its place: `SimHorde.carry` renames that tick's events to the new slot, and its `horde_carry` cue names the old one.
- **Judged, each way:**
  - every attack (blow dropped, sent, launched; blast dropped, sent) fells at least one body more than 200 units up. The blasts are judged only where `DirBlast.on()`;
  - no pack body that is felled, or in any state but free, stays over 40 units up for 300 ticks.

## Results (on 082dfabdc)

| State | Fall flight | Falls in the air: X, Y, B | Bolt; tapped or charged blast | The longest any stayed up | Checks |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Main's data | off | 6, 8, 5 | 8, 5 | 192 ticks | ok |
| Main's data | on | 6, 9, 6 | 6, 4 | 190 ticks | ok |
| Orb's state (`--trial`) | off | 3, 6, 5 | 10, 5 | 212 ticks | ok |
| Orb's state (`--trial`) | on | 7, 5, 6 | 10, 5 | 183 ticks | ok |

The row costs about 46 s on main's data and 53 s in Orb's state, for each horde_check job.

## A correction to the trace

The first trace's sim probes set their seats up without the game's controls (no `v2`), so RB with X or Y fell back to the plain blows: they never fired a blast. The note said they had; it's corrected in `docs/director/fallen-midair-2026-12-19.md`. This row fires real blasts, and the answer holds: the sim lands every body a blast fells in the air.

## Gates

- `git apply --check` on 082dfabdc: clean. 0 CR bytes.
- horde_check `--only=t36`: main's data 4 checks, 0 failed; Orb's state (`--trial`) 5 checks, 0 failed.
- The full horde_check on main's data: 403 checks, 0 failed (2,026 s on a busy PC).
- The full horde_check in Orb's state (`--trial`): T1 to T29 passed, 360 checks and 0 failed, before my run's own 3,000 s limit cut it inside T30 (the 8 view seeds, slow beside my other runs). Then `--only=t31,t32,t33,t34,t35,t36`: 44 checks, 0 failed. T30's code isn't touched here, and it passed in the main-data run.
- The data job on 082dfabdc with the patch applied: 41 steps, 0 failed.
- Content screen clean. No leaked paths.
