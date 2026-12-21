# host-hooks (Rendering, 2026-12-20): the host's hooks for Controls' target clicks, UI's partner view, the players' auras and the host's Waves

The EP's asks, for Controls' `w13-target-clicks`, UI's `partner-view` and the aura card (VFX's `aura-choice`, contract `docs/vfx/aura-choice.md`; UI's `aura-step`). One file, `render/core/main.gd`. It applies after see-through (the same file):

    git -c core.autocrlf=false apply docs/rendering/pending/host-hooks/host-hooks.patch

## The change

1. **At a match's start** (`_mb_begin`): the input hub is told whether the match has more than one enemy to pick (`hub.set_target_clicks_live`): a Pile-On (`S.hordeOn`), or a match with other fights (`host.other_count() > 0`). In a one-on-one the clicks then flip nothing, so a setting doesn't change unseen.
2. **Each frame, after the refusals are taken:** D-pad Up's presses since the last frame (`hub.take_view_events()`) are drained.
   - A `tap` opens the partner strip (`SplitView.partner_tap()`).
   - A `hold` is left for the camera's ring lock, when Simulation's ring work lands. Nothing takes it yet.

3. **The auras.**
   - **At a match's start**, with UI's aura card on (`aura_pick`), this PC's player wears the card's choice: `VfxLookProfile.wear(slot, pattern, colour)` from `ui_hud.aura_of(0)`, `{}` being their own glow.
   - **In a network match** the friend wears what their hello carried, through `host.peer_aura()` and `host.local_slot()`. Those names are Netcode's to give: until SimHost has them, this PC's player is slot 0 and the friend wears nothing.
   - **With the card off nobody is dressed**, so a fighter keeps the trial's look, as VFX's contract has it.
   - **Taking them off:** `VfxLookProfile.take_off_all()` runs as each new match starts (a match is left by starting the next).

4. **The host's Waves** (UI's `waves-row`; Game Design's rulings-2026-12-20 section 4).
   - The menu's Waves choice (its config's `"waves"`, 1 to 12) is kept like the menu's other choices and named in every Pile-On's setup after it as `"waves"`, clamped 1 to 12. Encounter reads it under `play.hostWaves`.
   - It's set by Start and by a network match's setup (`lan_match`), so New match and Play again keep it.
   - With no Waves row the setup names none, as before; a duel never names it.

All ends are guarded (`has_method`, and the card's feature): until Controls', UI's, VFX's and Netcode's parks land the hooks do nothing, and they can land in any order.

## Checked

- **With Controls' w13-target-clicks and UI's partner-view applied** in scratch: everything applies but UI's `data/camera/swing.json` hunk, left out, which the hooks don't read. A probe on `render/main.tscn`, headless at 1280×720:
  - a one-on-one, once built, leaves the clicks not live;
  - a Pile-On makes them live;
  - a drained `hold` leaves the partner strip alone, and a `tap` reaches it (`PartnerView.tap`);
  - the hub's list is empty after.
- **The probe waits for the match to be built:** a loading match calls `_mb_begin` a few frames later.
- **With VFX's aura-choice (and its find-maker, which it needs) and UI's aura-step applied:** UI's trial-row grant doesn't apply on today's `net/tools/trial.gd` and isn't needed. A probe found:
  - card on, with a choice made: slot 0 wears it;
  - card off: the next match takes it off and dresses nobody.
- **Waves** (a probe on the tree alone): a Pile-On with 9 chosen names 9, with 20 names 12, with no row none; a duel names none.
- **Without those parks:** the tree imports with 0 script errors, `hud_words_check` passes, and CI's data job passes 41 of 41.
