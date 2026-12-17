# CI fix: the shown list is kept by the run's first seat, not named as fighters[0]

Encounter, 17 December, on the EP's word. CI's data job fails the two-fighter ratchet on main: 366 places name exactly two fighters, against a baseline of 365. lens-tips (c05736975) added five `S.fighters[0]` reads in `sim/director/horde.gd`. The shown list is kept in seat 0's slots: `_tg` and `_ts` at `T_LENS`, and the shown bits.

## The fix

- **`sim/director/horde.gd`:** one keeper for the list, `_keeper(S)`, the run's first seat (`KEEPER_SEAT`, 0), in the fight or away. `setLensLast`, `_bit` and `_setBit` read and write through it.
- The bits stay in the same slots of the same fighter, so nothing a match hashes moves, with the switches on or off. With them off (main's data, and Orb's state until the trial row) nothing reads the list at all.

## The ratchet

`node tools/ratchet-two-fighter.mjs` on main with the patch: **361** against the baseline of 365. The baseline isn't touched. Its file is Tools', and `--write` would take the 4 of slack back.

The other files the ratchet names as grown (`sim/core/swing.gd` 2 to 7, `bands.gd`, `brawl.gd` and the rest) grew against an old baseline taken with parks applied. They're within the total, and none of them is this fix's.

## Results

On bfe74ff1a with the patch, main's data:

| Check | Result |
| :--- | :--- |
| `node tools/ratchet-two-fighter.mjs` | ok, 361 against 365 |
| import | 0 errors |
| `horde_check --only=t31,t32` (the shown list, the tips and the lens, forced on) | 16 rows, 0 failed |

The patch applies on bfe74ff1a, and nothing else in the Encounter queue touches `horde.gd`.
