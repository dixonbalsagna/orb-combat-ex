# The button table: every press, in every mode, in one place

Owner: Combat. Controls reviews it, UI prints it (the EP's alpha brief of 26 December, point F). The source for its rows is [controller-map.md](../ep/proposals/controller-map.md), and the grab's rules are [the-open-hand.md](../design/the-open-hand.md).

**`data/combat/buttons.json` says what every press does, in this build.** The pause page, How to play and the hints are printed from it, so nobody writes those words by hand again. Nothing in play reads it, so changing a word never changes a fight, and never stops two PCs from playing together.

```powershell
node tools/buttons.mjs --orb --page main
```

That prints the pause page as Orb's copies would show it. `--fight duel` or `--fight horde` picks one, `--plan must --changed` shows only what the alpha's must-haves add, and `--gaps` lists the presses where nothing happens and nobody says so. `--words` prints plain lines with no pictures or tables, and `--set` prints them for a player with other settings.

## How to print it

1. **Find the fight.** `modes` turns the menu's mode into `duel`, `horde` or `practice`. `match` means whichever fight was picked (a network match, a custom planet). Practice reads one on one's lines where a row has none of its own.
2. **Take the first line whose `if` switches are all on.** A switch is a true or false in a data file (`is` says which one counts as on). `"built": false` is a switch that isn't there yet, so it's off. Its `plan` is the EP's list: `must`, `if_time`, `after`, or `asked` (waiting on Orb).
3. **Print it by its kind:**

| Kind | What it means | On the page |
| :--- | :--- | :--- |
| `text`, with `short` | What it does. `short` is for the hints; `text_toggle` is step 6 | Print it |
| `same` | Another fight's lines hold here too | Print those |
| `no`, with `short` | Refused, and this is the reason the player gets | Print the reason, or leave it out: UI's call |
| `plain` | Just the button's ordinary press, as if nothing were held. With a name, just what that row does | Leave it out |
| `never` | This can't come up here, and why | Leave it out |
| `unused` | Nothing is on this control in this build | Leave it out |
| `silent` | **A gap:** the press does nothing and nobody says so | Leave it out. `--gaps` lists them |

4. **Draw the button from `press`,** through the player's own layout. No line ever names a button, and the data check fails one that does. `with` is what's held, `how` is tap, hold, mash, flick or release, `stick` is where it's pushed.
5. **Leave out a row the layout has no control for.** `aliases` are a layout's other names for an action, such as the strike on one key. `unless` leaves a row out where the layout binds that action, and `option` prints a row only for a player with that setting.
6. **Print it for this player's settings:**
   - `toggles` names the setting that turns holding a button into two presses. With it on, print the line's `text_toggle` where it has one. If only some of a row's buttons have it on, show just those.
   - `no_hold` names the setting that takes a button's hold away ("Charges off"). With it on, leave that button out of rows whose `how` is hold or release.
7. **Every row can be read as words,** for a screen reader or a plain text file. `say` has the words: what's held and what's pressed, joined by "and", then how, as in "LT and A, hold". `toggles` has the words for two presses: "press, then press again to let go". `sayPress` in `tools/lib/buttons.js` is the pattern to copy, with `pressFor` and `textFor` for step 6.
   - `toggle_once` on a line means the first press does it all, such as a latched press from far off that flies in by itself. Read it as "press", not "press, then press again to let go".
   - A line's `not_toggled` names buttons whose press is a hold from the start for that player, so a tap isn't a thing they have. Leave those out of that line.
8. **`says_when` on a row** means its sentence already says when, so print it without the `when` in front.
9. `page` is `main` (the pause page), `more` (How to play) or `off` (for the teams and the pad check). Rows outside a fight have `controls`, the fixed buttons, in place of `press`.

## The pause menu's first page

`glance` has one short line for each button, in each fight, and the words are UI's. Print them in the order they stand, and draw each button from `action`. Lines work as they do in the rows: take the first whose switches are on. Entries that say the same thing, such as "Nothing yet.", can share a row. A line that says to hold has a `text_toggle` too, read as in step 6.

The data check wants every single button of the default controller there exactly once, the ones that do nothing yet too. `node tools/buttons.mjs --orb --page glance` prints it.

## Changing it

- **A new press, or a new thing on an old one, comes with its row.** Put the switch in `switches` and the new line first in the list. The page changes itself on the day the switch does.
- **If Pile-On isn't the same as one on one, `differs` says why.** That's what Tools' same-in-every-mode check reads.
- **The words are quick, medium and big,** in every mode. New words are Narrative's and Legal's to read first.
- `node tools/validate.js` fails a row that names an unknown action, switch, situation or setting; a button on any pad or keyboard layout with no row; a line that names a button or calls a blow light or heavy; an unexplained difference; a line that says to hold a button a player may have set to two presses, with no `text_toggle`; and a built fighter with nothing for a slot in `fill`.

## The fighters

`fill` names the slot a press plays from: a pool in `recipes.json` or `stick.json`, or a slot in **`data/combat/grabs.json`**. That second file is A's missing half. For each fighter it has `reach`, `far` and `rush`, each with a catch, a hold (driving, and stopped short) and four releases: onward, back, up and down.

- **The Protagonist and the Anti-hero** have their catch and four releases from poses that exist. **Their holds in flight say `waiting`:** Animation makes those for the first playable.
- **The Empress and the Cyborg** are `sketch`: the same slots, empty. The day one is called `built`, the data check lists everything they still lack.
- `names` is for a fighter's own word for a row, such as a signature's name. It's empty until Narrative has names for them.

Nothing plays from `grabs.json` yet. When the game does, it joins the files two PCs must match on.
