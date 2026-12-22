# Full control list: first lines beside the planet map (parked 2026-12-22)

For the copy after the second one (EP, 2026-12-22). Goes on `proof/copy2`'s head, after `map-stays/guide-row.patch`.

`git apply docs/ui/pending/guide-beside/guide-beside.patch`

## What it does

The planet map sits at the top of the left column and pushes the doll's and cards' space, the button row and the control list down. Since the map is never left out, a full control list lost 2 to 4 lines to it. Now the list's first lines run in a second small panel to the right of the disc, and the rest stay where they are. The disc does not move.

- Only a full list (the opening, pause, or Control hints Always), only the column under the map, never the compact list.
- Lines go beside in order, as many as fit across and in height. A teaching line never does. Each line's words follow its own glyphs there.
- Lines about to be cut are first closed up to a pixel apart, with a one-pixel edge above and below the panel. This also saves the last line at 1280x720 with no map.
- A fighter under either panel hides the whole list, as before.

## Lines lost from a full list at Normal text

| Window | With the map, before | With the map, now | With no map, now |
| :--- | :--- | :--- | :--- |
| 960x540 | not measured | 6 | 6 |
| 1024x576 | not measured | 5 | 5 |
| 1280x720 | 5 | 0 | 0 |
| 1280x800 | 3 | 0 | 0 |
| 1920x1080 | 2 | 0 | 0 |
| 2560x1440 | 2 | 0 | 0 |

So the map takes no line at any of the six sizes.

## Check

The row in `ui/tools/hud_check.gd` (`guide column: with the globe on Auto a full guide loses no line at normal text ...`) covers six window sizes at three text sizes: the lines lost, the attack lines at 1280x720, and that both panels are on nothing and hold their words.

## guide-pad.patch (for the branch after, on top of guide-beside.patch)

`git apply docs/ui/pending/guide-beside/guide-pad.patch`

With guide-beside alone, a pad's full list at 1280x720 showed "Specials not" with "yet" cut off, and at 1024x576 the map still took the Strike line. Now, only when lines would be cut, the greyed lines (a button with no move yet) drop the words "not yet" and stay greyed. The check's map row now runs on the keyboard and on a pad, and knows a line by its buttons rather than its words.

Lines lost from a full list at Normal text in Orb's state, with the map (without): 960x540 keyboard 6 (6), pad 4 (4); 1024x576 keyboard 4 (4), pad 4 (4); 1280x720 and up 0 (0) on both.
