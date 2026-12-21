# pile-calm-np-off: pile_calm_check's rows run with Pile-On's new pieces off (Camera, 2026-12-21, CI fix)

CI was red on 2fd696494, in the job "Orb's full state 6". Six Pile-On trial rows are now on in Orb's state: pile_tough, pile_juggle, pile_knock, pile_charge, pile_beams and pile_energy. They change the fight pile_calm_check's rows were sized on:
- A carried body breaks into a juggle instead of falling: the carry rows' "no 1-th fall" and "0 of 8 carried bodies were a seat's focus". `noCarryForTests` holds only the fall's carry, not the one at a juggle break (Netcode's note).
- There are more bodies standing and moving: the gate's middle-box share, stand, the snaps at the edge, idle's "13 bodies against 5", refocus, and the two-player rows.

## The fix (`pile-calm-np-off.patch`, against 4c5acaa11; applies, 0 CR)

- `render/camera/tests/pile_calm_check.gd`: `_np_off()` at the top of `_init`, before any row runs. It switches the six off whatever the data says:
  - `DirHorde.setToughForce(0)`, `setKnockForce(0)`, `setChargeForce(0)`, `setBeamsForce(0)`;
  - `energyOnFall.enabled` false in `SimHorde.data()`;
  - the juggle off as juggle_check sets it (`SimJuggle.data().enabled` and `SimHorde.jugOn_`).
- The camera with the six on is read by its own reads (juggle_look_read, partner_inset_read).
- Test only: nothing the game runs changes.

## Checks (on d5e1a42ab, the check unchanged to 4c5acaa11)

| Tree | pile_calm_check |
| :--- | :--- |
| Orb's state (54 keys of 51 rows), as is | 13+ FAIL: CI's rows reproduced |
| Orb's state, with the fix | 84 checks passed |
| main's state, with the fix | 84 checks passed |
