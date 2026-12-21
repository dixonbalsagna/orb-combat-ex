# maneuver-spelling-target-rows: Legal RL-472, items (1) and (2)

Parked by UI, 2026-12-21. Frozen until the EP confirms. Patch is against HEAD 55c1f72e4; 11 files, LF.

## (1) Target, partner and Auto-target rows with the switches off: nothing shows (answered from the code; now a check)

With switches.targetActions and switches.targetClicks off (data/input/timing.json, and Orb's state keeps them off):

- The Controls page (Remap) lists a row only from the layout as Controls joins it. A preset's `targetBindings` join only while targetActions is on, `clickBindings` only while targetClicks is on (sim/input/input_data.gd), and remap.gd adds the empty pad rows only with targetClicks on. So no Next, Previous or Nearest target, no Auto-target, no Head for partner (not built yet) and no Call partner row, and so none of their lines ("Switch to the next opponent to the right.", "Head for your partner instead of an opponent.", "Ask your partner for help.", "Turn Auto-target on or off.") which sit only on those rows.
- Settings: the two Auto-target rows are hidden until the `target_clicks` feature, which is Controls' targetClicks switch (ui_settings.gd HIDE_UNTIL, ui_data.gd). "Clicking both sticks switches it too." is that row's help, so it shows only with the row.
- Partner view is a separate switch (partnerView, viewBindings) and is not part of this item.

So no fix to the game was needed. What is new: two `hud_check` rows (`_target_click_ui_rules`), one with the data's own switches (runs only while both are off) and one with all switches pinned off: no Remap row for any of the six actions on any layout, and no Auto-target row and no click line in Settings. The existing row "target words: ... with the switches on ... list the target actions" is the positive control.

## (2) "Maneuver" in player-facing strings (ids stay)

Changed text only, in ui/data/{options,settings,stances,howto,terms}.json: the Settings label "Maneuver stance: hold or toggle" and its player-two row, the two help lines, the Remap/Controls help for Dodge (hold and toggle, keys and pad), the How to play stance line ("(maneuver)"), the stance's name, title, legend and how-to words ("Maneuver (hold)", "the maneuver stance"). Ids, keys and tokens are untouched (`manoeuvre_style`, `stances.manoeuvre`, `{manoeuvre}`, `keys_remap_manoeuvre`, `kind: manoeuvre`). Pseudo-locale regenerated (`tools/l10n/pseudo.mjs --write`, `--check` current). hud_check's expected words follow. Nothing outside ui/ prints the word (data/ and sim/ hold ids and comments only).

## Gates (scratch tree from HEAD)

hud_check plain: 9,339 checks, 0 failed. Orb's state (tools/orb-state.mjs, 57 keys read back): 9,339 checks, 0 failed. overflow_check: 0 failed (the ratchet's known rows unchanged). The words are the same length or shorter ("Maneuver" is one letter shorter than "Manoeuvre"), so no card grows.

Apply: `git -c core.autocrlf=false apply docs/ui/pending/maneuver-spelling-target-rows/maneuver-spelling-target-rows.patch`
