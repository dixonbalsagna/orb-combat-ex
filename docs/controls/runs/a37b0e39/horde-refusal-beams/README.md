# horde-refusal-beams (Controls, 2026-12-21)

CI red on 2fd696494, job "Orb's full state 5": `sim/input/test/horde_refusals_test.gd`, "e2e: the stick's beam, pushed in a horde match, is refused and knocked (horde_sig)". With the Pile-On beams row on (`beams.enabled`, one of the six trial rows), the stick's beam is let through, so there is no refusal to expect.

**Fix (tests only, `sim/input/test/horde_refusals_test.gd`, already in the working tree; `horde-refusal-beams.patch` is the same diff):**
- `_end_to_end(beams)` forces `DirHorde.setBeamsForce(beams)` and is run twice, then puts the force back to -1.
- Beams forced off: the stick's beam is refused and knocked (horde_sig), as before. This row now reads the same in either state.
- Beams forced on (when `DirBeamSpace.on()`): no horde_sig comes from the stick. The grab is refused and knocked in both runs.

**Checked** (scratch clone of d5e1a42ab, headless):
- Plain data: 47 checks, 0 failed.
- Orb's full state (`orb-state.mjs`, 54 keys read back): the old test fails exactly that row (43 checks, 1 failed, stick_sig 0); the new test passes (47 checks, 0 failed).
- No sim code changed.
