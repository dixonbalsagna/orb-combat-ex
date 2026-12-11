# gb019-audio-check: Audio's horde_sound_check drives the carry itself (a one-line grant)

Encounter, 2026-12-11. On main since GB-019 landed (877399502), **`audio/tools/horde_sound_check.gd` fails 7 rows.**
- **Why:** Audio's flight-slot rows (1ed126533, written before GB-019's wiring landed) call `DirHorde._fell` and then `SimHorde.carry` themselves. With the wiring in, `_fell` carries first, so their own `carry` finds the body gone and returns -1. This is the same cause as Simulation's fall_flight_check, which got the same line in e7c933a0d.
- **The rows:** "a medium's send / a heavy's launch: carried to slot -1 ..." (6 rows, seeds 41 to 43), and "in a real match too: a fall carried into slot -1 ..." (1 row).

**The grant** (`grant-audio-horde-sound-check.patch`, Audio's file, sha1 c0ef5460690ef96049450c67dafc7380d457bb44): one line at the top of `_initialize`, `DirHorde.noCarryForTests = true`. The check drives the carry itself, as it was written to.

**Checked** on a scratch tree of main e5a027a37 plus `docs/director/pending/gb023-carry-order/`: horde_sound_check **7 failed as main has it, 0 failed with the line.** Records: `docs/director/runs/e5a027a3/gb019-audio-check/`.

My miss: my GB-019 gates ran horde_sound_check on 841f5be26, before Audio's carry rows landed, and the re-check on 56cf49b98 ran only Simulation's check and horde_check.
