# The page of every button

UI & UX, 2026-12-26. The alpha brief, row 1. Words from the one-pad page (`docs/ep/proposals/one-pad-and-the-grab.md`).

## One set of words

| Button | Word |
| :-- | :-- |
| X | Quick |
| Y | Medium |
| B | Big blow |

Every place that names them says these, in one on one and in Pile-On. This part has no switch.

## The page (`features.pad_page`, off)

- **Where:** the pause menu's second entry, **Buttons**, with a short pager of its own (six pages on a 720p screen; more at large text or in a short window). A small window, or a short one with large text, keeps the short Controls page instead. **Back** opens it and closes it again (`UiHud.buttons_page_toggle()`, which Controls connects to the press). It isn't offered on a match's end or inside a question.
- **One source:** every sentence is in Combat's button table (`data/combat/buttons.json`). UI writes none of its own.
- **First page:** the table's `glance` list in its order, one line a button, drawn from the player's own binding of its `action`. Blows on the left; from the move line on, the right. Lines that say the same thing share a row. It also takes the place of How to play's Controls page. Under the blows, three lines for what is held together: a blow with RB, the stick with RB, a blow with LT, in the table's own names.
- **Pages after it:** the table's groups, short ones sharing a page, only what is on. At the largest text the Blows group is two pages, each one column (it is taller than a 720p screen). Each line starts with the press's name, then when it applies, unless the sentence says so (`says_when` on the row).
- **Left out:** the Menus, Two players and Practice groups (they are not presses in a fight), except the table's join line, last on the first page while a second player can still join.
- **The buttons shown** are the player's own bindings (`data/input/layouts.json`). A keyboard player sees their keys, and no line is printed for keys left over. A controller's free buttons are shown even when the action they are kept for is switched off.
- **What prints:** a line with `text` or `no`. `plain`, `never`, `unused` and `silent` print nothing. A player with a toggle reads `text_toggle`.
- **A switch that is off:** the table's next line for that press is printed instead, down to "Nothing yet".
- **Touch** keeps its own Controls page.

## The letters (`features.pad_letters`, off; Legal RL-555)

On a pad the game knows has the Xbox layout (Xbox, Steam Deck) the face buttons show plain A, B, X and Y in our own circle, one color for all four, everywhere a prompt is drawn. Every other pad keeps the position diamond. The sticks say L and R.

## Keeping it true

A change to what a button does changes its row in the table, its `glance` line too. No first-page line names a button: the glyph beside it does.
