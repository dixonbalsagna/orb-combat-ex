# The match-over card: rematch, change fighter, new match

The alpha brief, row 2. The rules are Game Design's ([the-rematch.md](../design/the-rematch.md) §0) and the two-PC calls are Netcode's. Switch: `rematch_card` in `ui/data/features.json`, **off**.

## At one PC

| Button | What it does |
| :--- | :--- |
| **Rematch on fresh ground** | The last match's seed and setup again: the same hills, no holes, every building standing. No intro (with `versus_flow`). The focus starts here |
| **Change fighter** | The card shows the fighters. Then it comes back |
| **New match** | What Play again did before: on Surprise me a new planet; a ground picked by hand keeps its planet and spot. No question first |

- **Alone:** "You" and "Computer" rows. In a Pile-On only "You": there is no computer rival.
- **Two players:** "Player one" and "Player two". Left and right on a player's own controller (or their own keys on one keyboard) change their own row, wherever the focus is. Taking the other's fighter swaps the two, and the card says "You've swapped fighters".
- Picks stay for the matches that follow.

## On two PCs

- Each picks their own fighter. The other's fighter is named on the card.
- The **host** has both ground choices; the ground follows their focus, so the friend reads it before pressing. The **friend** has one button, **Ready**, and reads "The host picks the ground: ...".
- The first to press reads "Waiting for your friend", with the choices greyed. The other reads "Your friend is ready."
- If both want one fighter the link swaps them, and each screen says so as the match begins.
- With the friend gone there is nothing to ready for: the card keeps Back to menu.

## In the same park

- **A friend who leaves a Pile-On:** the line says "Your friend left. You play on alone." and their plate takes no tag (nobody takes their place). One on one and two against two say what they said.
- **The Pile-On help page at very large text** is two pages of one column each; as one it was taller than a 720p screen.

## Keep the damage

Not built, and no button is drawn. Its place is above Rematch on fresh ground.

## The host's part

A rematch asks for `same_start` in `menu_started`'s choices; `render/core/main.gd` then starts from the last match's seed and setup.
