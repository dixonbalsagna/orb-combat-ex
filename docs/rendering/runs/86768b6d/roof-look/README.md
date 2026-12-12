# Record: the look gate on Camera's roof look (Rendering, 2026-12-11; Camera b229fb77e, read 86768b6d9)

The last gate before the rooftop smash goes into an Orb build. Camera's roof look: from a roof send until half a second past its contact, the calm Pile-On camera eases down to keep the contact framed, then eases back. **The question:** does that ease read calm and smooth, or as a jerk?

**Verdict: calm and smooth.**

- **No jerk.** The view eases down over about a third of a second (an eased start, a plateau, an eased stop), holds, and eases back over about two thirds of a second. It never steps from one frame to the next. Its largest frame-to-frame change is below the brawl's own on the same frames.
- **It pays off.** With the look off, none of seed 1's three roof contacts is in the picture. With it on, all three are: the body lies on the roof in mid-picture or at the lower right.
- **Two notes, neither a jerk:**
  1. At the first send the player rides up under the "WAVE 1 OF 8" banner for about half a second (ticks 121 to 145). The banner text sits over his figure. That is a UI and Camera point (keep the seat's box clear of the banner while it shows), not a look-gate fail.
  2. The picture moves more in total around a send. At the first send the mean change per frame is 2.9 with the look against 2.0 without; at the other two sends, 3.6 against 3.2 and 3.5 against 2.9. That is the half-second dip Camera's read named.

## How it was taken

- **Build and scene.** The web build of HEAD `86768b6d9` runs my scratch `roofrow` scene (Encounter's seed 1 run; `docs/rendering/runs/dfa5b22e/roof-row/`) with:
  - World's roof send and pack landing on;
  - Game Design's section 6 row allowance on (main's data);
  - the calm Pile-On camera on (the rig's `pile_calm`, which is `swing.json pieces.pileOnCalm`, off on main);
  - one player.
- **Off side.** The look is turned off with the rig's own `roof_look` flag (scratch page word `nolook=1`).
- **Same fight both sides.** The camera never touches the sim, so both sides play the same fight frame for frame. The pairs differ only by the camera: identical before the first send (tick 104, 0 pixels differ).
- **Look.** Orb's look, with VFX's destruction effects off.
- **Contacts.** World's roof cap (c024d342e) and Encounter's fold (e9152be4e) change the run. Seed 1 now has three roof contacts in 1,500 ticks:
  - 129, house 483 holed;
  - 969, house 483 brought down;
  - 1392, house 109.

## What the look does on the screen

| Send | Look off | Look on |
| :--- | :--- | :--- |
| First (launch about 104, contact 129) | The contact is off the bottom of the picture | The view eases down and in over about 20 ticks (106 to 125). At the contact the body lies on the roof in mid-picture, while the player is at the top by the wave banner (121 to 145). It eases back from about 160 to 205; the two match again from 316 |
| Second (969) | The contact is not in the picture | It is: the body on a rooftop at the lower right, the player high on the left |
| Third (1392) | The contact is not in the picture | It is, on a rooftop at the lower right, with the player about a sixth of the way down from the top (1392, 1405) |

The player is never pushed off the edge.

## Smoothness, measured

The measure is the picture's change from one frame to the next: the mean absolute difference of consecutive frames, 320 by 170, the HUD's top strip left out. Both sides are the same fight, so on minus off is the look's own motion.

- **The ease down is a ramp, not a step.** At the first send, on's change per frame climbs from 4.4 (tick 106) through 5.2, 5.8, 6.4, 7.7, 8.2 and 8.6 to a plateau of about 9.7 (114 to 117), then tapers to 6.1 by 123: an eased start and stop. Off's own step at 115 (1.2 to 8.2) is a brawl beat.
- **The look's motion is spread out.** The extra change runs over about 20 to 25 ticks going down and about 40 coming back (6-tick averages at the first send: +5.5, +2.8, +2.5, +2.2, then +2.4, +4.3, +3.6, +2.0 on the way back).
- **It adds no frame-to-frame jump of its own.** The largest rise in change from one frame to the next:

| Window | Look on | Look off |
| :--- | ---: | ---: |
| First send | +6.6 (tick 310) | +7.5 (tick 310) |
| Second send | +2.6 | +3.8 |
| Third send | +2.6 | +3.8 |

The biggest single frames on both sides are the same brawl hits.

## Flash, both modes

Tools' `run-pixels.mjs`, the scene as a 1,500-tick clip, both sizes, four readings each, at the flash hook's own settings (VFX's destruction effects on):

| Clip | Look off | Look on |
| :--- | :--- | :--- |
| Normal | PASS 2.5 (red 0, area-15% 2.5, 2 s memory 2, 0 dips) | PASS 2.5 (red 0, area-15% 2.5, 2 s memory 2, 0 dips) |
| Reduced | PASS 2.5 (red 0, area-15% 2.5, 2 s memory 2, 0 dips) | PASS 2.5 (red 0, area-15% 2.5, 2 s memory 2, 0 dips) |

The readings are the same, and each clip counts 22 general changes with none over the gate. The look adds no flash: its motion is a pan and zoom, which shifts edges but never flips the picture's brightness.

## The stills (`docs/rendering/img/roof-look/`, git-ignored: they show fighters)

- **Pairs, look off | on:**
  - `pair-t0104` (the control, identical);
  - the first send: `t0116`, `t0129`, `t0145`, `t0170`, `t0210`;
  - the second: `t0955`, `t0969`, `t0985`, `t1010`;
  - the third: `t1375`, `t1392`, `t1405`, `t1430`.
- **Sheets:**
  - `sheet-first-send-off-on.png`: ticks 104 to 300;
  - `sheet-look-on-ease-down-105-125.png`: every second tick of the ease down.
