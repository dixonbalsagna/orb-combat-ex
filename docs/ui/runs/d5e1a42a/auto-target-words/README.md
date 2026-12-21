# Parked: the Auto-target row's help in Legal's words (RL-450)

UI & UX, 2026-12-20, on the EP's brief. **A follow-up to `target-clicks-ui`**, which already holds the row (`auto_target`, `auto_target_p2`, sent to `hub.set_auto_target` by Rendering's grant; Controls' w13 writes `targetManual` from it). No new row, no new key; one help text changed. UI's files only, no grant.

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `auto-target-words.patch` | UI | the help on the pad and the keyboard, one check, pseudo-locale | 0a5ba4bf7648 |

**Order:** after `target-clicks-ui` and `sig-off-face` (it edits the same long `terms.json` line that `sig-off-face` does; applies clean after all the pending UI parks, 0 CR).

## What changes

The label stays "Auto-target" with its On and Off. The help becomes Legal's cleared text with the tap and hold ending (RL-450): "On: the game picks your target when you have none. Off: it never does. You point at the enemy you want, or click it; when your target falls you have none until you pick another, and a tap with no target swings at the air; holding it flies at the enemy you face." Then the sentence RL-420 cleared before, kept: on a pad "Clicking both sticks switches it too."; on a keyboard "{target_auto} switches it too." with the player's own key. Player two's row keeps its line. If Legal wants the switching sentence off, it is one clause in each of two lines.

## Gates

`hud_check` 9,317 checks, 0 failed (with the whole stack); `frame_cost_check` 14, 0 failed; `node tools/validate.js` 0 errors; the data job 0 failed. New check: the row's help starts with Legal's text and ends with the switching sentence; the keyboard's starts with it and still names the key and no stick. Not seen as a still.
