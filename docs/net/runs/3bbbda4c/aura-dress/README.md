# aura-dress (Netcode, 2026-12-21): ready to land

A network match now dresses both fighters in the right aura (Legal RL-431). One file, `net/lan_link.gd`. Made with AI assistance.

**The fault:** a network match is built before the link is the game's, so the game's dressing read slot 0 and no friend's pick. A joining PC's own pick landed on the host's fighter, and neither PC showed the friend's.

**The fix:** the link dresses them again once it is the game's, and when the friend's pick comes in. Drawn only: the sim and its hashes are untouched.

## Checked, in Orb's state

Two processes, each drawing its own screen, over Play online with a file stand-in for WebRTC (the `two-screens` check):

| | Before | After |
| :--- | :--- | :--- |
| Each screen wears both picks (host; join) | yes, no; no, no | yes, yes; yes, yes |
| Frames an aura was drawn while charging or attacking, host screen | 638 of 639; **0 of 379** | 630 of 631; 372 of 375 |
| The same, join screen | 640 of 641; **0 of 380** | 630 of 631; 376 of 379 |
| Desync, saved matches, blows | none; replay; | none; replay; 78 blows |

`lan_cards_check`: 0 failed (55 rows). Its `--negative-control`: passes.

## Not checked

- Play over a network and the real WebRTC add-on (they open a port: CI only).
- `lan_cards_check` on main's data (CI's `net-5` runs it). With the pick off the game's dressing returns at once.
- No picture: the counts are of drawn frames, headless. It only changes a network match, so there is no side-by-side.
