# Parked: the "Enemy attacks" row

UI, 22 December 2026. The host picks **Normal** or **Slower** enemy attacks in Pile-On (Combat's switch, `docs/combat/pending/game-speed/`). For Orb's next copy.

`pace-row.patch` (sha1 b3c447c54d4c, `ui/` and the pseudo-locale's `terms.json`, no carriage returns). Apply in this order, each with `git -c core.autocrlf=false apply --whitespace=nowarn`:

1. `docs/combat/pending/game-speed/game-speed.patch` (the switch itself)
2. `docs/ui/pending/map-cut/map-cut.patch`
3. `docs/director/pending/waves-default/grant-ui-waves-default.patch`
4. `docs/ui/pending/loading-one-bar/`: the Rendering grant, then `loading-one-bar.patch`
5. this patch

## What it does

- A row under **Waves** on the Pile-On setup (one player or two) and on Host a match, only while `horde.json` `pace.offered` is on. Left, Right, a click or Accept change it.
- Starts on Normal (`pace: ""`) and is remembered like Waves. While the row is not offered, a saved "Slower" is not applied.
- The "This match" card says it. The joining PC's card shows **Slower** when the host sent it, and nothing when not (as it does for Waves).
- **To make room:** Pile-On for two loses the **Edge captions** box from this page only, at every size. It is off to start with and stays in Settings. It was one row more than 1280x720 holds at its tightest.

New words, for Legal: "Enemy attacks", "Normal", "Slower".

## What I ran, on the stack above

| | |
| :--- | :--- |
| `hud_check` (whole) | 9374 checks, 0 failed |
| `lan_cards_check` | 0 failed, Combat's pace rows among them |
| `frame_cost_check` | 14 checks, 0 failed |
| The Waves and Enemy attacks rows in Orb's settings | 65 checks, 0 failed |
| Real renderer, 1280x720, two players, Orb's settings | a still of the page: all rows, the card and the buttons fit |

`hud_check` whole was not run in Orb's settings for this stack. At 360x640 the setup page does not fit with or without the new row, as before.
