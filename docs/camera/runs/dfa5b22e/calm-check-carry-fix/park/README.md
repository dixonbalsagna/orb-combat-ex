# calm-check-carry-fix (Camera, 2026-12-11)

CI went red on main after Encounter's GB-019 wiring (877399502). DirHorde._fell now carries a sent body into its seat's flight slot itself, so
pile_calm_check's carry rows, whose own SimHorde.carry call came after the step, found the body already gone (10 of 41 failed: idle, the
carry rows, "carry: 0 of 8").

## The fix (render/camera/tests/pile_calm_check.gd only, no grant)

- The carry rows' pair (`_pair`) sets `DirHorde.noCarryForTests = true` for both matches, as Simulation's fall_flight_check does: X leaves
  every fall in place and Y's one carry is still made by hand. The flag is cleared on every way out, and both matches are disposed.
- The idle row's flight run (`carry` false) sets the same flag, so the flight slots are made and nothing is carried.
- `--flight` now uses Encounter's real carry and counts the `horde_carry` cues. The old stand-in (`_carry_stand`) is removed.
- Nothing in the rig changes. The rows, their cases and their pass rules are the same as at carry-frame (a513e5f25).

## Results (results.txt)

- `pile_calm_check`: **41 passed**. The carries, ticks and landings match carry-frame's run (3 of 8 carried bodies were the focus).
- `pile_calm_check --carry`: passed.
- `--negative-control`: passed. With the handover undone, 3 of 8 carries change the picture.
- `--flight`: **32 passed**. Encounter's real carry moved 98 bodies (the stand-in moved 104). Drift was 6.0 turns a minute, against 34.5 with the switch off.

## Apply

    git -c core.autocrlf=false apply docs/camera/pending/calm-check-carry-fix/calm-check-carry-fix.patch
