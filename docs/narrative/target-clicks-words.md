# The new words in UI's target-clicks park

Narrative, 2026-12-19, on the EP's brief. Read from `docs/ui/pending/target-clicks-ui/` (patch and `docs/ui/target-clicks-ui.md`) and `docs/controls/dpad-taunts.md`. Proposals only; UI's files are untouched. Legal reads after. UI should check the fit of any longer line.

## Proposed changes

| Where | In the park | Proposed | Why |
| :--- | :--- | :--- | :--- |
| Auto-target help (controller) | On: the game picks an opponent when you have none. Off: you pick every one yourself. Clicking both sticks switches it too. | On: the game picks a target when you need one. Off: you choose every target. Clicking both sticks switches it too. | "When you have none" and "every one yourself" are hard to follow. |
| Auto-target help (keyboard) | On: the game picks an opponent when you have none. Off: you pick every one yourself. {target_auto} switches it too. | On: the game picks a target when you need one. Off: you choose every target. {target_auto} switches it too. | The same words as the controller's. |
| Next target, help | Switch to the next opponent. | Switch to the next opponent to the right. | Controls reads next and previous as screen right and left. |
| Previous target, help | Switch back to the previous opponent. | Switch to the next opponent to the left. | "Back" and "previous" sound like the last one you had. |
| Head for partner, help | Make your partner the one you are flying to. | Head for your partner instead of an opponent. | It chooses where you're headed. Pressing it doesn't move you. |
| Taunt 1, 2, 3, help | Taunt your opponent. | Taunt your opponent. A hit cuts it short. | The one thing a player needs to know before pressing it. |
| Partner view, name | Partner view | Partner swing | Up no longer turns your view. It swings you toward your partner (Game Design's §9.7, `docs/design/rulings-2026-12-19.md`). |
| Partner view, help | Shows your partner for a moment. | Tap: swing toward your partner. Hold: stay with them, or go your own way. | §9.7: a tap swings once; a hold turns your lock on or off, and it starts on. |
| How to play, Dodge line (both forms) | Dodge (tap), sprint (hold) / (toggle) | Dodge (tap), sprint (hold). Sprint off to get away. (and the toggle form) | With the Escape and Vanish lines gone, the page no longer says how to get away. |

## Kept as they are

- **Names:** Auto-target; Auto-target, player 2; One opponent; Next target; Previous target; Nearest target; Auto-target on/off; Head for partner; Call partner.
- **Help:** Nearest target, Auto-target on/off, Call partner, and both player 2 lines.
- **How to play:** the two removals. The touch line "Escape: swipe up on Guard" stays with the swipe.

## Taunts

They have no names of their own yet, only Taunt 1, 2 and 3. Keep the numbers: each fighter has their own three, so one shared name per button wouldn't fit all of them.

## Not new, for UI if wanted

Target tap's help says "another enemy"; the new rows say "opponent". "Opponent" throughout would match.
