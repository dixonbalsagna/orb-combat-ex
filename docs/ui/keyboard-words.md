# Keyboard wording (UI & UX, 2026-11-30)

Game Design's wording (`docs/design/keyboard-wording.md`, with its "UI's five gaps"), wired as templates with action tokens. `UiKeyWords` (`ui/core/ui_key_words.gd`) fills them from the player's layout as played, so a remap, the swapped layout and the shared keyboard print the right keys. The words are in `ui/data/terms.json` (`prompt.*_keys`, `prompt.keys_*`). Controller and touch wording is unchanged, except player two's two Settings rows (below).

A player is on keys when no pad or touch has sent input for them (the rule the beam teaching line already used).

| Doc row or gap | Line | Where it is drawn |
| :--- | :--- | :--- |
| rows 1, 2, 4 | fire back, hold for a beam, open: press | the teaching line, the legend's beam row, the open caption |
| row 3 | report a problem | unchanged (F9) |
| row 5 | player two's way in | the pause menu, when the keyboard is the only device |
| row 6 | change stance | How to play |
| row 8, gap 1 | Beam | How to play, under the same switches as the controller's line (`right_hand`, `legend_beam`) |
| rows 7 and 9, gaps 1 and 2 | Brace, tap a stance button | withdrawn: the keyboard page's own Brace row says the first; the second is Full touch only |
| row 11, gap 3 | beam struggle push help, both players | Settings, each row in that player's own keys |
| row 12, gap 4 | the push choices | Settings: "Arrow keys", "W A S D" or "Strike key", and "Attack keys" |
| gap 5 | brace style help, both players, and its choices "Tap" and "Key only" | Settings (the rows are hidden while Brace is not in the build) |
| rows 13 to 16 | Power and the stance buttons | Remap controls, on a keyboard layout |

Player two's rows say what player one's say, in their own keys on a keyboard, and end "Player one's is the row above."; the push help opens "How player two pushes". On a controller they used to say only "The same for player two when two people play".

## The shared keyboard

One strike key per half, which fires where the held movement key points (Controls, `docs/controls/runs/f6a728cb/`). It is worded three ways, each as the doc writes it:

- the teaching line and the legend: "Hold B and the movement key toward them (A or D): beam. Let go of B to fire." (letting go of the movement key instead moves the aim);
- fire back: "E + B toward them: fire back";
- How to play: "Beam: hold E, hold B and the movement key toward them, let go of B to fire."

## Choices made here

- A full stop and a comma are written as words; "the comma lets go" takes its article.
- Where the push help opens with the choice's name, it uses the name as the choice shows it ("W A S D: tap the one toward them").

## Left as the doc leaves them (for Game Design)

- The Defensive and Charging toggle lines are the keyboard versions of the toggle wording.
