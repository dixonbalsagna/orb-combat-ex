# The flash reading of the aura mixes (VFX, 2026-12-20)

For the EP's word of 2026-12-20: read the mixes in a quiet window, through Tools' guarded launcher, at below-normal priority, and fold the reading into Tools' friend-copy plan (`docs/tools/friend-copy-plan.md`, section 3) so nothing is read twice. Nothing has been captured yet.

## Now: a screen of every mix (VFX)

| | |
| :--- | :--- |
| What | The 20 pattern-and-colour mixes and the 4 patterns in their own colours, two to a clip (one on each fighter): 12 clips |
| Scene | `mash`, the two fighters at close quarters, so both auras are large and switching on and off with the blows. 600 ticks |
| Modes and size | Reduced and normal, 960 by 540 |
| Controls | The same scene with no chosen aura, one for each mode |
| Total | 26 captures, about 1.5 hours on a quiet PC |
| Build | A web export of main with `find-maker` and `aura-choice` applied, in Orb's state, in scratch. Two page words choose the auras, added in the scratch copy only |

A clip that fails is read again with one fighter's aura at a time, against the control, and the fix goes into the look's limits.

It is a screen to find a bad mix while there is time to fix it. It is not one of the readings the friend's copy needs.

## Later: inside Tools' candidate reading

Tools' clips choose no aura, so none of them reads this. To their set for the friend's candidate, add only the **two worst mixes** the screen finds (and any that needed a fix), in the locked (reduced) mode, at their two frame sizes. The normal-mode readings are not needed for that copy.

That needs the capture hook to choose an aura: page words `aura0` and `aura1` (`pattern.colour`) in `render/tools/flash_capture.gd` (Rendering's) and on the reading's allowed words (`tools/flash/clips.mjs`, Tools'). I ask for both through the EP.
