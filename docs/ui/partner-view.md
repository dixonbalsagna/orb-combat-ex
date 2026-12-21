# The partner's picture (UI & UX, 2026-12-19)

Game Design, `docs/design/rulings-2026-12-19.md` section 9.7 (Orb's D-pad Up swings the ring; it replaces 9.6 and keeps the partner strip). Up's binding is Controls'. **Behind `data/camera/swing.json` `pieces.partnerView` (the trial row `partner_camera`), off on main.**

## What a player sees
In a two-player split, a tap of Up opens a small live picture on each half: on yours, your partner's view; on theirs, yours. Each sits on the edge that faces the other half, for 3 seconds. It follows the strip's own rules: with Reduce flashing or reduced motion it is a still that stays where it opened and opens or closes at most once a second; it is never shown while the two halves are merged (a tap then is dropped), nor while a close-up strip is running; and it is never drawn over a fighter (it keeps off every fighter's picture in that half, and if there is no room it is left out). Nothing reaches the sim.

## How it is built (`render/camera/partner_view.gd`, added to `SplitView`)
- **No extra view.** Each half's pane already draws its full screen; the inset is a crop of the partner's pane round the partner (1.35 times the inset's size). No second camera, no extra 3D pass.
- **For Controls:** `SplitView.partner_tap()` (both halves, 3 s). It does nothing with the switch off or while merged. Time is the rig's own sim seconds, so a replay shows the same.
- **Size and place.** 20% of the width by 20% of the height, in the top band (16%, or below the HUD's plates) or the bottom band (62%), beside the divider on the half's own side, 12 px in.
- **The flash register** is asked once when insets open (their area together; two asks at one instant read as two flashes and the second is refused), as the strip asks.
- **A still** (Reduce flashing or reduced motion) is one read of the partner's pane when it opens.

**The old lock is gone.** Section 9.6's lock that held an inset open is removed, not just unused: 9.7's ring lock is on from the match start, so an inset hung on it would stay open all match.

## Cost
Headless (processor only, 1280 by 720): 28 µs a frame with both insets open, 3 µs with the switch off. The graphics cost is two textured rectangles sampling textures already drawn; it was not measured here (no GPU run on this PC). The frame-time measurement in a city at 1280 by 720 with the strip open is Performance's.

## Checks
`hud_check` `_partner_view_rules` (the game's own scene, two players held 3,000 world units apart by the test): the tap opens both halves on their own side and facing edge, on screen, off every fighter, showing part of the partner's pane; closes after 3 s; nothing while merged, a tap while merged is not kept, nothing with the switch off; with reduced motion it is a still that holds its region and place, closes after its 3 s and does not reopen within a second.
