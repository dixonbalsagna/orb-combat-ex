# horde-nudge: a chaser flying flat out is never the nudge's flier

Encounter, 2026-12-11. Built on main 27e16eb70 (horde-flee-swing landed). Records: `docs/director/runs/27e16eb7/horde-nudge/`.

**The brief (the EP).** When no human is flying flat out, the nudge must not read a pack body as its flier (`DirSwing._flyer`). The same shape as horde-flee-swing:
- a skip under `S.hordeOn`;
- a row with a negative control;
- one-on-one untouched.

## What was open

The nudge (`swing.json` `nudge`; Game Design's section 13) slowly turns the ring toward a place ahead of a fighter flying flat out by choice. `_flyer` picks the human doing so. **When none is, it takes any AI-run fighter flying flat out more than 3,000 units from its rival**, and in Pile-On a pack body is one. horde-flee-swing's README named this as possible; no run had shown it.

## The change (`horde-nudge.patch`, Encounter's own files, sha1 d949caf840eba8f99d48579d1619c5860c79e2d7)

- `sim/director/swing.gd`, `_flyer`: with the horde on, a pack body (`f.hd.kind != 0`) is skipped. The human branch comes first and is unchanged, and one-on-one is untouched (the condition starts with `S.hordeOn`).
- `nudgePackForTests`: a tests-only static, false, for T17's negative control only.
- `sim/director/tools/horde_check.gd`, T17's nudge rows (`_t17nudge`, called at the end of T17), on a speedster staged 45 bh off, flat out away from seat 0:
  - **the player still:** the nudge reads no flier;
  - **the negative control** (`DirSwing.nudgePackForTests`, the rule as it was): it reads the speedster;
  - **the player's own nudge is untouched:** with the player flying flat out too, the player is the flier, with the rule and with the control.

## Checks

All on main plus this patch (records: `gates.txt`):
- **The golden doesn't move:** regenerated, it's byte-equal to main's. Parity: golden check passed.
- Validate: 352 files, 0 errors. Determinism lint ok (self-test ok). Ratchet ok.
- **horde_check 229 of 229.** T17's flee rows and its three nudge rows all pass:
  - "the nudge reads no flier (the speedster flat out true; flier -1)";
  - the control "reads the speedster (flier 2, the speedster 2)";
  - "the player is the flier with the rule and with the control (0, 0)".
- swing_check, swing_legal_check, swing_landmark_check: 0 failed.
- Simulation's horde gates on the first block of twelve: 0 failed.

## Limits

- The rows read `_flyer` directly, the nudge's own choice of flier. The nudge's turn after it (`_nudgeTick`'s places, window and rate) is untouched and isn't re-read here.
