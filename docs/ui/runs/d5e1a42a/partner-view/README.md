# partner-view: a tap of Up shows each player the other's picture (UI, 2026-12-19; GD rulings-2026-12-19 section 9.7, re-cut)

Re-cut for section 9.7, which swings the ring and keeps the partner strip as built. **The lock path of section 9.6 is removed** (not left unused): 9.7's ring lock is on from the match start, so an inset hung on it would stay open all match. **Behind `data/camera/swing.json` `pieces.partnerView`, off; the trial row is its own patch, to land with Controls' Up binding, so it stays off in Orb's state until then.**

| Patch | sha1 | Files | When |
| :--- | :--- | :--- | :--- |
| `partner-view.patch` | f0286b438e8b | UI's: `ui/tools/hud_check.gd` (`_partner_view_rules`), `docs/ui/partner-view.md` | with the grant below |
| `grant-camera-tools.patch` | f104a4c9f62a | **Camera's:** `render/camera/partner_view.gd` (new), `split_view.gd` (adds it, forwards `partner_tap()`, updates and resets it), `data/camera/swing.json`. **Tools':** `tools/schemas/camera-swing.schema.json` | now |
| `grant-row-with-up-binding.patch` | dbfd8b1d9652 | **Tools':** `tools/trial-switches.json` (row `partner_camera`). **Netcode's:** `net/tools/trial.gd` (NOT_SIM) | **with Controls' Up binding**, not before |

## What a player sees (switch on)
A tap of Up opens a small live picture on each half of the split for 3 s: on yours, your partner's view; on theirs, yours; beside the divider on the half's own side, off every fighter and both control legends. A still with Reduce flashing or reduced motion, one change a second. Never while merged (a tap then is dropped), never while a close-up strip runs. No extra view: a crop of the other half's pane, already drawn. Nothing reaches the sim. Controls binds the tap to `SplitView.partner_tap()`.

## Checks
- hud_check **9243 checks, 0 failed**; frame_cost_check **14, 0 failed** (plain tree). The partner rule: both halves on their own side and facing edge, on screen, off every fighter, showing part of the partner's pane; closed after 3 s; nothing while merged, a tap while merged dropped, nothing with the switch off; with reduced motion a still that holds its region and place, closes after its 3 s and does not reopen within a second.
- Data job: identical on main and on the patched tree without the row (5 of 41 fail on both, the scratch tree has no .git) and with it. validate.js 0 errors. `trial-switches --check`: 39 rows without the row, 40 with it.
- Cost (measured on the earlier cut, same drawing): 28 µs a frame processor-side with both insets open, 3 µs switched off. The GPU frame time in a city at 1280x720 with the strip open is Performance's.
- Orb's state: the row is held back, so the switch is off there; the earlier cut's Orb-state run (row on) passed hud_check 9243 and frame_cost_check 14.
- Look: the still of a two-player split over a city was of the earlier cut; the drawing did not change. It shows fighters, so it is not in the repo.

## Known limits
The still is one GPU read of the partner's pane per opening. 2v2 is not ruled (each half shows the other pane). An inset is left out if both bands are over a fighter on its half.

2026-12-20: `grant-camera-tools.patch` re-cut after e157a8b9a (Camera's tilt) changed the same line of `swing.json`; nothing else in it changed.

2026-12-20 (late): `grant-camera-tools.patch` re-cut again after Camera's partner-inset commit (a800b0ca1) changed the same line of `swing.json` and the schema's last entry; nothing else in it changed (the new file and `split_view.gd` apply as before). b1697e5c34b3 -> f104a4c9f62a.
