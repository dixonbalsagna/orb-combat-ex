# pile-on-players: one player or two on Pile-On's setup page

**Run on 2026-12-13, on top of `end-from-state`** (`dd95bc81b`): `hud_check` 9,211 checks, 0 failed; `overflow_check` 39 of 39, 0 new; `text_size_check` 2,702, 0 failed. UI files only, no grant. Stills retaken.

| Patch | sha1 | What |
| :--- | :--- | :--- |
| `pile-on-players.patch` | `387246745fe0` | The players row, with the level chosen for one player or two |
| `2-difficulty-word.patch` | `13dab74bbacd` | On top: the level row reads "Difficulty" in Pile-On (approved by Narrative and Legal) |
| `3-page-for-first-read.patch` | `2b30920dc556` | On top: the EP's three fixes for a first read (below) |

The earlier version (`bd6ca82bcdfd`, tested, level for one player only) is what this replaces.

## What a player sees

- Pile-On's setup page has a **Players** row, first: `1` or `2`.
- With 2, player two's Keyboard or Controller row is **added** under the level row. The level stays, because it shapes the pack for two as for one. Player two is in from the first tick.
- Choosing Pile-On again keeps the number; after another mode it is one.
- The "This match" card lists **Player 2** with their fighter and controls, and the level under "Against".
- The one-screen menu (small screens) has both rows live for two in Pile-On.

## The third patch

- **The player two fighter row stays with one player, because a second player who joins mid-run plays that fighter** (the match takes both picks from this page). With one player the card now says how they join, in the pause menu's own words ("Player two: press any button on a controller to join", and its forms), and drops "One player plays against the computer" and the sentence about two of the same fighter.
- **Order:** Players, player one's rows, player two's rows, Difficulty, Planet size.
- **"Against"** reads "Waves of weaker fighters, Medium". The words are the mode list's; the phrase is a new string (`prompt.menu_against_pack`) for Narrative and Legal to see.
- Checked: `hud_check` 9,211, 0 failed; `overflow_check` 39 of 39, 0 new; `text_size_check` 2,702, 0 failed. `orb-state-rows` and `own-ending-card` still apply after it.

## Fitting

- The choices read `1` and `2` on this page: "1 player" and "2 players" did not fit beside the label at Larger text.
- With two players the page has a row more than any other. A third tightening step shrinks the page's title to the rows' size at Larger text on 720p. It is enough: the row in `hud_check` passes at four sizes and three text steps with one and two players.

## The level row's name

"Computer" read oddly when the computer is the pack, so in Pile-On only it reads **Difficulty** (`2-difficulty-word.patch`).

## Stills

`img/`: the real web build in Orb's state, 1280 by 720: one player and two. The normal-size pair shows all three patches; the Larger-text pair is from before the third (same rows, two of them in a new order).
