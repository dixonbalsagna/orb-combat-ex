# roof-cap-caller: the roof offer asks inside World's box (one line), and T18's staged offer finds a house the box lets in

Encounter, 2026-12-11. On main c024d342e (World's roof-cap, committed locally). Records: `docs/director/runs/c024d342/roof-cap-caller/`.

**The brief (the EP):** with World's roof-cap in, horde_check fails 3 T18 rows (offer, ration, fight): the roof offer called `roofCandidates(S, D)` without the sender, so the plans came back null. Pass the sending seat as A, add any T18 staging it needs, and have horde_check pass on c024d342e.

## The change (`roof-cap-caller.patch`, Encounter's own files, sha1 2d9bd75336ebbff3f1740caed818967874289f13)

- **`sim/director/launch.gd`, `_roofOffer`:** `WorldBrunt.roofCandidates(S, D, A)`. The sender is passed, so the list is World's box: 10 bh below and 10 bh aside of him (`roof.json` `capBelowBh`, `capAsideBh`; Game Design's rulings 2026-12-11 §8a).
- **`sim/director/tools/horde_check.gd`, T18's staged offer:** the sender was put on World's start spot only.
  - With the sender passed, the three rows still found no roof there: on main, World kept the start pick, and from the spot itself no house is inside the box.
  - The staging now tries the spot first and then along the street, 2 bh at a time up to 12 each way, as T21's sweep does. It takes the first fall that sends into a roof, and the force row reuses that scene.
  - The rows and their bounds are unchanged.

## Checks (main c024d342e plus the patch; `gates.txt`)

- **horde_check: 276 of 276.** The T18 offer is a house 529 units off (reach 2,250), with ROOF SMASH taken; the ration, fight and force rows pass.
- **The golden doesn't move** (World's roof switch is off): regenerated, it's byte-equal to main's. Parity: golden check passed.
- Validate: 0 errors. Determinism lint ok. Ratchet 334.
- These all pass: World's roof_send_check, brunt_check and pack_land_check; launch_cone_check and launch_cuts_check.

The fold's lean down (§8 b) follows as its own park, built on this one.
