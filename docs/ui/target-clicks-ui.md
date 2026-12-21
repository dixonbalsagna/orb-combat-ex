# The stick clicks on screen: names and the Auto-target row

UI & UX, 2026-12-19, on the EP's brief. Controls' side: `docs/controls/target-actions.md`. Everything here follows Controls' switches, which are off, so nothing new shows until they are on.

## The Auto-target row

Settings, Controls section, after Target tap: **Auto-target** and **Auto-target, player 2** (the second only while two people play). A toggle, On to begin with.

| State | What the row shows |
| :--- | :--- |
| `switches.targetClicks` off | no row |
| A pack, two against two, or the start menu | On or Off, and it can be changed |
| A one-on-one being played | greyed, **One opponent**; the focus skips it |

- The pick goes out as `option_changed("auto_target"` or `"auto_target_p2")`. The host passes it to `SimInputHub.set_auto_target` (Rendering's line).
- Both stick clicks, or their key, flip the same setting in a match. `UiSimBridge.patch_input` reads `auto_target_of` and the row follows, and it is saved like a pick from the screen. Only a change seen at the hub is copied.
- On a keyboard the help names the player's own key.
- The HUD learns how many opponents there are from `UiSimBridge.patch` (`UiHud.set_many_foes`): a pack, or more than two fighters.

## Remap names

| Action | Name | Help |
| :--- | :--- | :--- |
| `target_next` | Next target | Switch to the next opponent to the right. |
| `target_prev` | Previous target | Switch to the next opponent to the left. |
| `target_nearest` | Nearest target | Switch to the closest opponent. |
| `target_auto` | Auto-target on/off | Turn Auto-target on or off. |
| `target_partner` | Head for partner | Head for your partner instead of an opponent. (No row until it is built.) |
| `target_call` | Call partner | Ask your partner for help. |
| `taunt_1` to `taunt_3` | Taunt 1 to Taunt 3 | Taunt your opponent. A hit cuts it short. |
| `partner_view` | Partner view | Shows your partner for a moment. |

`target_prev` and `target_call` have no pad button: their rows are empty until the player gives them one.

## Words

Narrative's (`docs/narrative/target-clicks-words.md`), cleared by Legal (RL-420). Up stays **Partner view**, "Shows your partner for a moment.", until a build swings; then it becomes "Partner swing", "Tap: swing toward your partner. Hold: stay with them, or go your own way." The Auto-target and taunt lines sit behind switches that are off: a switch goes on only when its line is true (QA checks).

How to play's dodge line now ends "Sprint off to get away."

## Removed

- The legend's Escape rows (`ui/data/hints.json`) and Remap's Escape words: no layout binds it.
- How to play: the Vanish line (guard and dodge together no longer does anything of its own) and the Escape button row. The touch line "Escape: swipe up on Guard" went with Controls' escape retirement, which removed the swipe.
