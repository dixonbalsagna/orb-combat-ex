# The distant impact's visual pair

VFX, 2026-12-02 (next-jobs VFX 2). Game Design (27ea18fa): a beam's carry-on may knock things down out of view as long as the player sees it leave the picture lit; a distant impact sound carries the rest.

**The pair is already there. Nothing new is drawn.**

In 12 computer matches with the beam trial on (16 carry-ons):

| What the player had seen by the time the sound plays | Carry-ons |
| :-- | --: |
| The beam leaving the picture, lit | 15 of 16 |
| The beam reaching its stop, in view and lit | 2 of 16 |
| One or the other | **16 of 16** |
| The beam still on screen and lit at the instant of the sound | 8 of 16 |

So the sight comes first and the sound a moment later, as a distant blow does. At the instant of the sound itself the beam is still bright on screen only half the time (its tail has drawn back, or it is nearly spent).

**Not covered:** normal flashing only (Reduce flashing draws the beam at 86% strength; Camera found framing identical between the two); the computer at its default level; no capture.

The carry-on's own drawing (`render/vfx/beam_carry.gd`, landed 2026-12-05, f6777d85) still serves the few stops that are on screen.

Run record: `docs/vfx/runs/714c4621/carry-pair/`.
