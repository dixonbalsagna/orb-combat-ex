# hints-off-body: a control legend with a body under it moves off the body instead of vanishing (UI, 2026-12-15)

**What the player sees.** When a fighter stands under a player's control legend, the legend moves toward the middle of the screen, just far enough to be off every body (8 px of room), and is drawn there. It is never drawn on a fighter (Orb's rule). Only when there is no clear place is it left out, as before. Cuts only: no fade, no slide.

Why now: with Camera's calm-panes stack, player two stands high on the right (1079, 289 of 1280x720) with their body inside their two-column guide's box, and the legend was cut for 672 of 840 ticks (hud_check "real start": 168 of 840 up).

## How it behaves (`UiHud._legend_covers`, `_legend_shift`, `_legend_spot_ok`)
- The legend's box (the real drawn box, `UiHints.screen_box`) meeting a body (`UiHints.body_box`, plus 8 px) starts the move. Direction: toward the middle. Distance: past the body's near edge.
- A place is allowed only if it is off both bodies, not past the plate of the column it moves toward (plus a gap), not on the damage chip, the world card or the speech lanes, and not on the other player's legend.
- A place that is found and still clear is kept (no creeping after a body). It goes home, or comes back if it was hidden, 0.6 s after the body has left its home box (the existing `LEGEND_CLEAR_HOLD`), so a fighter at its edge does not make it jump.
- The painted legend is shifted by `_lc_dx[slot]`, and the layer's signature carries it so it repaints.
- No new words, no data files, no grant. Switch: the existing `legend_clear` (on); off, nothing changes.

## Checks (`ui/tools/hud_check.gd`)
- `_legend_clear_rules` (rewritten rows): a legend over a body moves off it and is clear of it; it stays put 0.33 s after the body goes and is home after 0.6 s; with bodies wider than the room it is not drawn and comes back.
- `_legend_shift_rules` (new): the lifted two-column legend with the camera's two bodies (player two at 0.843 x 0.401 of the window, player one mirrored, body heights 0.12, 0.2, 0.3 of the height) at 960x540, 1280x720, 1280x800 and 1920x1080, text x1.0 and x1.5: all 24 cases had a body under it, all 24 found a clear place (furthest move 395 px), none was empty.
- `real start` (the game's own Start, both stand still 14 s): the existing 9-in-10 row is unchanged, and a new row asserts no drawn legend box meets a body in any frame (0 frames).

## Runs (runs/)
- `real-start-before.txt`: HEAD + calm-panes + its grant, in Orb's state, without this patch: "168 of 840 ticks" (the fault, reproduced).
- `real-start-after.txt`: the same with this patch: 21 checks, 0 failed.
- `hud-check-stack-orb-state.txt`: full hud_check on HEAD + calm-panes + grant + this patch, Orb's state (tools/orb-state.mjs): 9228 checks, 0 failed.
- Not run: curve-one and the other camera parks on top (the legend reads only the anchor, so they change where bodies are, not this rule); overflow_check and text_size_check (no text or layout rect changed).

## Apply
`git apply hints-off-body.patch` on main (`2dab433f0`): `ui/hud/ui_hud.gd`, `ui/tools/hud_check.gd`, `docs/ui/hud-spec.md` (section 73 and 91 reworded; section 73 said "no move"). Independent of guide-fits, portrait-guide and report-setup (it touches different hunks). Lands before or with the camera stack.

## Not in this patch
Fighter placement, the camera, and any look beyond the legend's position. Where bodies stand is Camera's. A narrower screen than 960x540, or a very large text size, may leave no clear place; the legend is then not drawn, and the check does not claim otherwise.
