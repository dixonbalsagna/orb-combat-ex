# The host's Waves row

UI & UX, 2026-12-20, from Game Design's `docs/design/rulings-2026-12-20.md` section 4. It shows only while Encounter's `play.hostWaves` is on (`data/fight/horde.json`), so nothing changes until then.

## What the player sees

| Where | What |
| :--- | :--- |
| A solo or two-player Pile-On setup, and Host a match | a "Waves" row under Planet size: 1 to 12, Left and Right or its arrows, 6 to begin with, the last one remembered. The "This match" card says it |
| The joining PC's page | "Waves" on the card, as the host sent it |
| In the run | "WAVE 2 OF 3" counts against the run's own total |
| The result card | "Waves cleared: 1 of 3" under the headline |

At 1280 by 720 the two-player setup has no room for one more row, so there, and only there, the page's heading goes.

## What the others give and take

| Owner | |
| :--- | :--- |
| Rendering (the host) | the count is `waves` (an int, 1 to 12) in the `menu_started` choices and in `lan_link.host(cfg)` |
| Netcode | send it in the setup and the hash, and give the joiner `match_info.waves` |
| Encounter | read the count, and hold the run's own total in `S.horde.count`: the banner and the result card read that; without it they use the data's list |

## Words (Legal, Narrative)

"Waves"; "Waves cleared: {n} of {total}".
