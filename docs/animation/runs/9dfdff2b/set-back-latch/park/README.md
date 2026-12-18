# set-back-latch (Animation, 2026-12-18)

The attack-polish brief's P4 (the post-contact hop), found and fixed. Render only; no data, no schema. Account: `docs/animation/set-back-latch.md` (inside the patch). **Stacks on `rush-brace/`** (both edit `anim_fighter.gd` and `render_anim.gd` beside each other).

    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/set-back-latch/set-back-latch.patch

## What it fixes

A heavy blow thrown at a body 58 units off (spinning back kick, uppercut, roundhouse, crescent kick in Pile-On) is drawn from closer than its key was made for, so the body is set back 20 units a limb, 40 in all, for the hold; when the hold ends the set-back, which is worked out from where the limb is, shrinks, and the drawn body hopped forward 13 to 16 units in one tick (about 20 pixels at the Pile-On camera). The set-back each limb had on the contact tick is now kept from then on.

## Measured (16 heavies, Pile-On, Orb's state)

Largest one-tick pelvis step in the 14 ticks after contact: 13.6 before, 7.96 after (mean of each blow's worst 5.7 to 3.7). Mediums and lights unchanged. Stills of the same blows before and after show no pop either way at the Pile-On scale and nothing new.

## Checked

- `_test_setback_hop` (new, push set, about 60 s): after a heavy's contact no tick moves the pelvis more than 10; the control with `--no-step-latch` hops 11 or more.
- `_test_rush_brace`, `_test_horde_strikes`: 0 failed with this stacked on rush-brace. Joint lint exit 0 (see rush-brace).

## Not checked

- The whole push set with this patch alone (it ran with rush-brace under it): run it with the stack at the gate.
- Flash modes (a shift of up to 40 units kept steady, no flashes).
- The body still stands 20 to 40 units behind its sim place through the hold and the follow, as it was drawn at the contact already; that is a pose choice, for the chambers park.
