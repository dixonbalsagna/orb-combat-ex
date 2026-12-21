# Parked: "Play online", the row and its cards

UI & UX, 2026-12-20, on the EP's brief. **Lands after Netcode's `online-link`** and its chain (`aura-step`, its card grant, `waves-row`, `big-planet-link`, `aura-hello`, `waves-hello`). It also applies with every other pending UI park in place. The page: `docs/ui/online-cards.md` (in the patch). No grant.

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `online-cards.patch` | UI | the mode row, the cards, copy and paste, the words, checks, pseudo-locale, the page | d2653f65ce26 |

## What the player sees

"Play online" on the start menu, only in a copy that can (`online_available()`); a testers' copy shows it and keeps the network row hidden. First card: Legal's privacy lines over Host and Join. Host: the setup page, then the code with "Copy code" and "Paste their reply". Join: "Paste code", then the reply to copy and send back. Then the network screens as they are. The code is never typed, never logged or saved.

## Gates

| Gate | Result |
| :--- | :--- |
| `ui/tools/hud_check.gd` | 9,284 checks, 0 failed |
| `ui/tools/frame_cost_check.gd` | 14 checks, 0 failed |
| `node tools/validate.js`, `--self-test` | 0 errors; 10,721 of 10,721 |
| Data job | one step fails, the same one main's copy fails in a scratch tree |

One shared check changed: the mode list's row check now leaves "Play online" out where the copy cannot play online.

Seen as stills from a web export with a made-up code (not committed): the first card and the host's code card. **Not run:** a real connection or add-on (none here), a Mac, two computers, Command+V on a Mac.

## Words

Cleared by RL-439 with its two fixes applied: the privacy paragraph as Legal corrected it, and `no_route` now reads "Couldn't connect straight to your friend's computer. Try again and send the codes right away. If it still fails, one of your networks may be blocking it." (plus the line naming Play over a network where the copy has it). The code and reply cards say "right away", with no time limit until Netcode has measured one. No report or firewall lines on screen.
