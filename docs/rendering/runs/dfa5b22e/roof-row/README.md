# Record: the roof row look pair (Rendering, for Game Design's rulings 2026-12-11 section 6; Encounter's roof row, 418065042)

The look gate Game Design asked for before a roof send goes into an Orb build: with launch.json `roofRow` on, a felled pack body may be sent down into a house in the nearest row up to 600 off the line, bent up to 45 degrees. Does it read as "knocked down into the street below" or "flung off behind the fight"?

**Read: knocked down into the street below, with the allowance on and off alike.** The EP accepted the read (the allowance stays). The framing point (the first send's roof contact falls just below the frame) went to Camera.

## How it was taken

- A scratch `roofrow` scene in the capture hook plays Encounter's look-gate run in the web build of HEAD `dfa5b22ea`, the same run as `docs/director/runs/56cf49b9/roof-row/zz_rawide.gd.txt`:
  - the host's Pile-On setup for the seed (`WorldDefault.apply`, medium), alone (seat 1 the AI's);
  - World's roof send and pack landing on before the match;
  - Encounter's mixed pad (60% X, 20% Y, 20% B, its keyed draw ported as is) fed to seat 0;
  - page word `norow=1` turns `roofRow` off.
- A headless check of the same run in the game's main matches Encounter's summary send for send. Seed 1, allowance on: falls at 105, 385, 1604, 2567 and 3191 reach their roofs at 132, 402, 1622, 2589 and 3217. The houses are 483, 477, 479, 481 and 477, at 404, 430, 396, 348 and 430 off the line. Allowance off: falls at 105, 1054 and 1673 reach their roofs at 138, 1084 and 1718.
- The stills are 1280 by 720, allowance off on the left and on (main's data) on the right. They show fighters, so they are kept out of the repo in `docs/rendering/img/roof-row/` (git-ignored).
- **Corrected 2026-12-11:** the stills are at the flash hook's own settings, with VFX's destruction effects **on** (shards, collapse dust and decal holes, which are off in Orb's build). An earlier line here said they were at Orb's look: the scene never read the page word that turns them off. The read is about where the body goes, and does not depend on them.

## The read

- **The first send** (tick 105; the two runs are identical up to it).
  - The body leaves the fight down and to the left. It stays drawn at full size in front of the houses it passes, never shrinking into the distance or rising, and drops out of the bottom of the frame at tick 126. Its roof contact at 132 is just below the frame, under the town.
  - With the allowance off it does the same and lands on the low left roofs at the frame's edge (ticks 126 to 138).
  - Pile-On's camera looks down on the fight from above, so a row-1 house 350 to 450 off the line sits below the fight on the screen: behind the line reads as down into the town.
- **The allowance's other sends** land as bursts among the town's houses below the fight (402, 1622, 3217). The one at 2589 is least clear: the camera sits higher there.
- **The allowance shows little on the screen.** Its houses are in the same row as the off run's, at a similar depth (348 to 449 off). The bend (26 to 32 degrees) shows as a somewhat more sideways path.

## Flash, both modes

Tools' `run-pixels.mjs` read the whole run as a clip of 3,260 ticks, in normal and reduced mode, at both sizes, four readings each. The flash hook's own settings apply, with VFX's destruction effects on.

| Seed | Clip | Allowance off | Allowance on |
| ---: | :--- | :--- | :--- |
| 1 | roofrow-normal | 2.5, PASS | 3, over our 2.5 gate |
| 1 | roofrow-reduced | 2.5, PASS | 3, over our 2.5 gate |
| 2 | roofrow-normal | 3, over the gate (sensitivity 3.5) | 3, over the gate (sensitivity 3.5) |
| 2 | roofrow-reduced | 3, over the gate (sensitivity 4) | 3, over the gate (sensitivity 3.5) |

- **Seed 1.** The allowance-on clip's stretches over the gate are at ticks 770 to 816, 1143 to 1186, 1377 to 1428 and 3163 to 3242.
  - They are brawl hits: white hit bodies and VFX's dark impact bursts, in a fight that has diverged from the off run's since the first send.
  - Only the last one overlaps a roof send (3191, contact 3217), and its counted changes all come before the contact.
  - The first send's window reads alike on both sides.
- **Seed 2** (7 roof sends with the allowance on, 8 with it off; the EP's check, so a second run could confirm where the 3 comes from).
  - **The allowance off reads as high as on.** Its stretches over the gate (717 to 784, 2787 to 2840) are both clear of its eight roof sends.
  - The allowance-on stretches are at 940 to 1029 and 2919 to 2964 (clear of its sends), 1162 to 1206 (starting 24 ticks after the 1138 contact) and 274 to 331.
  - That last one starts the tick after the 273 contact. Its two largest changes (274 darker, 292 brighter) are whole-frame edge shifts: every building and hillside outline moves at once, as when the camera moves or shakes. The roof break's own drawing (the hole, its debris and dust) is a small area by comparison.
  - About a third of each run's counted changes fall within 1.5 s before to 1 s after a roof contact, on both sides (on 47 to 56 of 148 to 157, off 60 to 66 of 131 to 147), about the share of the run those windows cover. The changes do not gather at the roof sends.

**So the 3 is the Pile-On brawl at this framing, not the roof sends.** The same scene reads 3 with the allowance off at seed 2. One thread is left for Camera, who has the framing point: whether the frame shift on the tick after a roof contact is a camera reaction to the hit.

## The stills (`docs/rendering/img/roof-row/`, git-ignored)

- **Pairs, allowance off | on:**
  - The first send: `pair-t0110`, `t0118`, `t0124`, `t0132`, `t0138`.
  - Each later allowance send's launch, contact and after: `pair-t0392`, `t0402`, `t0410`; `t1612`, `t1622`, `t1630`; `t2579`, `t2589`, `t2597`; `t3207`, `t3217`, `t3225`.
  - After the first send the two runs are different fights, so those pairs show the same tick, not the same moment.
- **Sheets:** `sheet-first-send-off-on.png`, `sheet-first-send-left-town.png`, `sheet-first-send-on-tracked.png`, `sheet-other-allowance-sends.png`.
