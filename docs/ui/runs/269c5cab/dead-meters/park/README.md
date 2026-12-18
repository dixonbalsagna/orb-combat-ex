# dead-meters: the Menace and Anguish bars are not drawn (UI, 2026-12-18)

Brief: the EP, for ADR 0014 and Game Design's rulings of 18 December (item 6). Orb's decision 6 set every feed to the Menace and Anguish meters to 0, so they can never fill, and the pillar 5 change takes destruction-fed meters out of fights.

## What I found (main `8578ea515`, and Orb's state)
- **The shipped HUD never draws them.** `minimal_hud` is on in main and in Orb's state (`tools/orb-state.mjs` does not touch it), and the minimal plate has no ego row: Charge takes that row. So nothing changes on screen in either state.
- **They are drawn only on the full plate** (`minimal_hud` off: the older hud_check rules, any build that turns it back): the stand-in Protagonist's ANGUISH bar and the Rival's MENACE bar, fed from `ui_sim_bridge.gd`'s read of `f.anguish` and `f.menace` (always 0 now). These are the two "ego" meters fed by destruction. The real fighters' own meters (Respect, Pride, Wrath, Hunger) are not fed by destruction and are left as they are.
- Nothing else in `ui/` reads menace, anguish or care for display. The damage chip's structures-and-craters counts (`damage_facts`) are a tally on the pause screen and the match-over card, not a meter: not touched; whether pillar 5 reaches them is Game Design's and the EP's call.

## The fix (a switch, nothing deleted)
- New feature `destruction_meters` in `ui/data/features.json`, **off**. `UiPlate.ego_dead(model)`: with it off, a plate whose own meter is Menace or Anguish draws no label, bar or shame squares, and Charge takes the row, as in the minimal HUD. Switch on, the bars come back, for the campaign events these ideas return as.
- `ui_sim_bridge.gd` keeps reading the meters (read-only), so the data is there when the switch is on.
- On `plain_fight`: the EP says the switch for the pillar is `DirPlainFight.on()` (from Encounter's park, not on main yet, so UI can't name the class). This switch is independent of it and hides the bars today. When `DirPlainFight` is on main, one line makes it exact: `ego_dead` also returns true while `DirPlainFight.on()` is true, so the bars stay hidden in a fight even if `destruction_meters` is turned on for the campaign. I'll add it on the EP's word.

## Checks
- New `_dead_meter_rules` (2 rows) draws the plate and reads the words it draws (`UiText.trace`): with the switch off no ANGUISH or MENACE in the full plate or the minimal one, and CHARGE present; the four real fighters' own meters present; both back with the switch on.
- **hud_check 9234 checks, 0 failed, in the plain tree and in Orb's state.** text_size_check 2702, 0 failed. (`runs/checks.txt`)
- Data job: all 37 `run:` steps of CI's data job on the patched tree and on main, side by side: identical results (35 pass; the two that fail, `check-scripts-table` and `lint-horde-default`, fail the same on main in a scratch tree with no `.git`). `node tools/validate.js` 0 errors. No string changed, so the pseudo files are current (`pseudo.mjs --check` passes). `runs/data-job-*.txt`.
- Look gate: nothing visible changes in the shipped HUD (the changed code is behind `not minimal`). The full plate in a build that turns `minimal_hud` off loses the two bars. I took no stills (the plate has no fighters in it, but the rows have not moved either way).

## Apply
`git apply dead-meters.patch` on main (cut on `df8020ccd`; the four files are unchanged since): `ui/widgets/ui_plate.gd`, `ui/data/features.json`, `ui/tools/hud_check.gd`, `docs/ui/hud-spec.md` (new section 97). No grant, no new words. Independent of my other parks except `hud_check.gd`, where it adds one call and one rule in different places.
