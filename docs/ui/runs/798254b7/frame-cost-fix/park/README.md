# frame-cost-fix: a match names its own mode (UI, 2026-12-18; the EP's urgent CI item)


**CI on main went red at 287de3343:** `frame_cost_check` row "Pile-On: all 900 frames draw the same with the savings on (first difference: 0)", in both states.

## Cause (mine, from first-five-small)
`UiData.name_mode` (the mode the name rows read for: `reference_horde` is Pack fighter) is a static. The check plays a Pile-On twice in one process. The first run ends with `name_mode` "horde"; the second run's HUD set up its models **before its first frame had set the mode again**, so the pack's bodies took their name from the previous run: `Pack fighter` on one side and `Opponent` on the other, a difference on frame 0 (the model's `name` is in the digest). It is a real fault too, not only the check's: a match began with the last match's mode until its first frame.

## Fix
- `UiSimBridge.fighters(S)` (called when a match is set up) now sets the mode from the sim: `UiData.set_name_mode("horde" if S.hordeOn else "")`. A match names its own mode before any model is named; no state from the last match survives.
- `UiHud._advance` sets it from the start menu's choice only while the start menu is open (the This match card), and to "horde" while a Pile-On's state is in the hub; it no longer writes it every frame in a match, so no frame can read the last match's.
- `hud_check`: the HUD half of `_reference_name_rules` opens the start menu first, and a new row holds that a match sets its mode from the sim when it starts (Pile-On, then a plain match).

## Checks
- The Pile-On pair of `frame_cost_check`, 900 frames, savings off against on: **7 checks, 0 failed in the plain tree and in Orb's state** (a cut of the check to that pair, so it finishes in 40 s; see Limits). Before the fix the same pair fails at frame 0.
- `hud_check` rules touching the change (`_reference_name_rules`, `_horde_rest_banner_rules`, `_menus_a1_rules`, `_horde_ui_rules`, `_horde_caption_rules`): 215 checks, 0 failed. The full `hud_check` in both states runs in the EP's gate.

## Limits
The full `frame_cost_check` (all passes, both gens, touch) was running on this PC for over an hour when I stopped waiting; the machine was crowded, so I cut the check to its Pile-On pair (the row that failed) and ran that in both states. The other passes never name a Pile-On and do not read `name_mode`, so they are unchanged by this patch. The EP's CI run is the full proof.

## Apply
`git apply frame-cost-fix.patch` on main (cut on `c82eb9f68`; the three files are unchanged since): `ui/core/ui_sim_bridge.gd`, `ui/hud/ui_hud.gd`, `ui/tools/hud_check.gd`. No data, no words, no grant. It goes before `pile-on-teaching` and `start-focus`, which do not touch these hunks.
