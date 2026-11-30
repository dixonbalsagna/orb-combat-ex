# Keyboard wording (UI & UX, 2026-11-30)

Game Design's wording (`docs/design/keyboard-wording.md`), wired as templates with action tokens. `UiKeyWords` (`ui/core/ui_key_words.gd`) fills them from the player's layout as played, so a remap, the swapped layout and the shared keyboard print the right keys. The words are in `ui/data/terms.json` (`prompt.*_keys`, `prompt.keys_*`). Controller and touch wording is unchanged.

A player is on keys when no pad or touch has sent input for them (the rule the beam teaching line already used).

| Doc row | Line | Where it is drawn |
| ---: | :--- | :--- |
| 1, 2, 4 | fire back, hold for a beam, open: press | the teaching line, the legend's beam row, the open caption |
| 3 | report a problem | unchanged (F9) |
| 5 | player two's way in | the pause menu, when the keyboard is the only device |
| 6 | change stance | How to play |
| 7, 8 | Brace, Beam | **not drawn**: How to play hides these two rows from a keyboard. The templates are ready if the rows are ever listed |
| 9 | tap a stance button | **unchanged**: drawn only with the Full touch layout |
| 10 | brace style help | Settings (the row is hidden while Brace is not in the build) |
| 11, 12 | beam struggle push: help and choice name | Settings; Controls' answer for the shared keyboard |
| 13 to 16 | Power and the stance buttons | Remap controls, on a keyboard layout |

## Choices made here

- Shared keyboard, line 1: "E + B: fire back", as the doc's sentence has it; other lines use "B (with a direction held)", as its table has it.
- A full stop and a comma are written as words.

## Left as the doc leaves them (for Game Design)

- Player two's push help still reads "The same for player two", and player two's shared keys differ ([ to push; H, M, U).
- The choice beside "Arrow keys" is still named "Face buttons" for a keyboard, though the help calls them attack keys.
- Brace style's help still says "guard and flick the stick" before the keyboard sentence.
- The Defensive and Charging toggle lines are the keyboard versions of the toggle wording.
