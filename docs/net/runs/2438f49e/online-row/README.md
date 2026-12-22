# A copy that plays online and not on the home network (Netcode, 2026-12-21; re-cut and run 2026-12-22)

For the friends' playtest after New Year, not for Orb's next copy. Made with AI assistance.

A friend's copy may not have the home-network mode (Legal RL-339), and today the home-network switch (`lan_play`) is the only thing that makes the network link, so a friend's copy has no Online row. This adds one switch, `online_play`, in `ui/data/features.json` (off).

| `lan_play` | `online_play` | What the menu offers | Who |
| :--- | :--- | :--- | :--- |
| off | off | neither; no link is made (as now) | public builds |
| on | either | the home network and Play online (as now) | Orb's copy |
| off | on | **Play online only**; the link also refuses the home network | a friend's copy |

| Patch | Owner | What |
| :--- | :--- | :--- |
| `online-row.patch` | Netcode | `net/lan_link.gd`: `lanOn`; off, no home-network Host or Join. `lan_cards_check`: one row for a copy with Online only |
| `grant-rendering.patch` | **Rendering (grant)** | `render/core/main.gd`: make the link for either switch, and tell it about `lan_play` before the HUD gets it |
| `grant-ui.patch` | **UI (grant)** | `features.json`: `online_play`, off. `ui_hud.gd`: the network row follows what the link offers |

**Land all three together** (`git -c core.autocrlf=false apply`). Rendering's line sets a property that Netcode's patch adds. They apply with or without the aura fix (`two-screens`).

## Still to do after these land (Tools, `tools/friend-switches.json` and the build)

Set `online_play` on in the friend build's scratch copy; pack `net/` without `net/tools/`; fill the list's `"online"` field (null today, so the build refuses a friend's copy); Legal's online words.

## Checked, 2026-12-22 (the three patches on a clean clone of 1d6a10421)

| Run | Result |
| :--- | :--- |
| Import, then `lan_cards_check` | 0 failed; the online-only row passes |
| `lan_cards_check -- --negative-control` | PASS |
| Control: the home-network refusals taken out of `lan_link.gd` | the online-only row FAILS, as it should |
| `render/core/main.gd` compile check | clean |

`git apply` also takes all three on top of the picked-ground set (`../picked-ground/`); they weren't run together.

## Not checked

- `main.gd`'s two lines have no run behind them: the check's game is a stand-in. Only the compile check covers them.
- A network match's saved file is written beside the program. On a Mac that is inside the app, which may be read-only. Untried.
