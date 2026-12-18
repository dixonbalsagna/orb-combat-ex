# The set-back latch (Animation, 2026-12-18)

Owner: Animation. From the attack-polish brief; found by tracing a heavy blow's pelvis tick by tick in Pile-On. Render only: no sim state, no contact tick, no hash moves. Switch `RenderAnim.step_latch`; `--no-step-latch` is the before. No data and no schema.

## What was wrong

A heavy thrown at a body 58 units off (a spinning kick, an uppercut, a roundhouse) is drawn from closer than its key was made for, so the contact solve sets the whole body back: 20 units for each limb the blow uses, 40 in all, held for the hold's ticks. The set-back is worked out from where the limb is now. When the hold ended and the limb left its key for the follow, the set-back shrank, and the drawn body hopped forward 13 to 16 units in one tick (5 of 11 heavy pieces in Pile-On: `pr.spinning_back_kick`, `pr.uppercut`, `pr.crescent_kick`, `pr.roundhouse`). That is about 20 pixels at the Pile-On camera.

## What it does

The set-back each limb had on the contact tick is kept from then on (never less than it was, scaled by the blow's weight as the contact solve lets go), so the body stays set back through the hold and the follow and comes forward with the solve's own release. Forward steps are not touched.

## Measured (16 blows a weight, Pile-On, Orb's state)

The largest one-tick pelvis step in the 14 ticks after the contact: heavy 13.6 before, 7.96 after; mean of the worst per blow 5.7 to 3.7. Mediums and lights unchanged (7.3 and 7.8).

## Check

`_test_setback_hop` (push set): with the latch on no tick after a heavy's contact moves the pelvis more than 10 units (16 heavies); with it off the same blows hop 11 or more (the control).

## Not done

- The body stays 20 to 40 units behind its sim place for the hold and the follow, as it was drawn at the contact already: the set-back itself (a heavy drawn from closer than its key) is a pose choice for the chambers park.
