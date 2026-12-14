# play-again-two: GB-026, GB-028, and the first full control list

Cut on `867107641`. Three patches that land together.

| Patch | sha1 | Owner |
| :--- | :--- | :--- |
| `play-again-two.patch` | `a42847c7dcaa` | UI |
| `grant-rendering-main.patch` | `d70681f5af03` | Rendering: 4 lines of `render/core/main.gd` |
| `grant-accessibility-overflow.patch` | `01480c3518e6` | Accessibility: `tools/l10n/overflow_check.gd` calls the join words a new way |

## GB-026: Play again keeps whoever is playing

The number of players now comes from the two seats as they stand, not from the menu's saved choice. A second player who joined stays; one handed back to the computer stays out. The saved menu choice is not changed.

The Rendering half: without it both are in, but the game deals controllers out again in plug order, and a player who joined on a pad is moved to the keyboard (`runs/play-again-rows-without-the-main-gd-grant.txt`). On main today three of the new rows fail (`runs/play-again-rows-without-the-change.txt`): a joined player is dropped in Pile-On and against the computer, and a handed-back player is brought back.

Covered by rows through the game's own scene and the card's button: Pile-On and "Two players, one PC" started with both, Pile-On and "Against the computer" with a second pad joining mid-match, and a hand-back.

**Over the network**, host and joiner: no fault, by reading and by the start rows. The rematch sends the same setup with both seats played, through `lan_start`, which those rows drive. A real rematch over a link was not run.

## GB-028: the join words name what works

| Player one holds | Words (new ones in bold) |
| :--- | :--- |
| Keyboard | **P2: press any button on a controller to join** / **P2: press a controller button** / **P2: use a controller** |
| The only controller | **P2: press J on the keyboard to join** / **P2: press J to join** / **P2: press J** |
| A controller, another free | P2: press any button to join (as before) |
| Keyboard, no controller, developer keys on | P2: press T to join (as before) |

Pause menu: **Player two: press any button on a controller to join** and **Player two: press J on the keyboard to join**. The three lines of each cell are the full, short and narrowest forms.

**Legal and Narrative need to read the bold ones.** The key is read from player two's own layout (Light, `J` by default on a solo keyboard), so a remap is followed.

A row reads the words with the developer keys off, and another presses the named key in the real scene and checks that player two comes in.

## The first full control list

Each seat now gets it the first time it is played for its whole opening in a session, not only in the first match. A match left inside 12 seconds does not count. It is per seat: the game cannot tell one friend from another, so a new person on a seat already played gets it only by joining mid-match (as before) or with Control hints on Always.

## Checks

`hud_check` 9,191, 0 failed. In Orb's state the join, legend and horde rows 49 of 49. `text_size_check` 2,702, 0 failed; `overflow_check` 39 of 39, 0 new (with its grant); `difficulty_check`, `read_ahead_check`, `load_check`, `pseudo_switch_check`, `frame_cost_check` pass. Pseudo files regenerated.

## A correction to the two earlier Pile-On parks

On a PC screen **Pile-On's setup page has no players row**, so the menu cannot start it with two (QA saw this; I had set the choice directly in my rows and counts). On one PC, player two comes in by joining mid-match, or after this patch by Play again; over a network both are in from the start. Measured on the join route, at 1280 by 720, 1280 by 800 and 1920 by 1080: player two's plate and hints are up from the first tick and for all of the next 14 s (`runs/join-route-hints.txt`). QA's 1.9 s wait for the hints does not happen on today's code; I did not re-run QA's build.

## Worth deciding (not built)

Nobody would know a second player can join a Pile-On: there is no choice on the setup page, and with the quiet HUD the join line is only in the pause menu. A players row on Pile-On's setup page would fix both, and the game already handles a two-player start.

## Not covered

No real controller, no second PC, no built program.
