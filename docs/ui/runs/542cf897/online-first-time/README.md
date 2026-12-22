# Parked: what stops a first-time player online

UI & UX, 2026-12-21, base 8f7bffde2. Apply after `body-captions` (they share `terms.json` and `hud_check.gd`).

| Patch | Owner | sha1 |
| :--- | :--- | :--- |
| `online-first-time.patch` | UI | 02c18e9a60c3 |

## The fixes

| What goes wrong today | After the patch |
| :--- | :--- |
| Press Back (or Esc, or B) on the loading screen while the host's or joiner's match builds: the build is dropped but the link stays, and takes the unbuilt match as its own. The next thing is a broken match | Back cancels the link too and returns to the first card |
| Copy the code, then press Paste their reply before the friend has answered: "That's the wrong code: each of you pastes the other's" | "That's your own code. Send it to your friend, then paste the reply they send back." |
| Both choose Host | The first card says one hosts and one joins; a host who pastes a host's code is told so |
| The friend has built and is reading the notice; the host sees "Getting ready" | "Your friend is here. Waiting for them to press start." |
| The friend drops | The pause card says how to play together again (there is no rejoin) |

## New words for Legal (keys `prompt.lan_*`)

1. `online_roles`: "One of you chooses Host a match. The other chooses Join a match."
2. `online_why_own`: "That's your own code. Send it to your friend, then paste the reply they send back."
3. `online_why_host_code`: "That code is from a host. One of you goes back and chooses Join a match."
4. `friend_reading`: "Your friend is here. Waiting for them to press start."
5. `gone_again`: "To play together again, both go back to the menu and start a new game."

## Not UI's, found on the walk (for the EP to route)

See the report: the friend copy is refused while `tools/friend-switches.json` `online` is null; the link should not hand over a dropped build (Netcode or Rendering); the host's code is hidden behind the loading screen until the planet is built.

## Gates

| Gate | Result |
| :--- | :--- |
| hud_check, the network card rules only | 83 checks, 0 failed |
| `validate.js`; `pseudo.mjs --check` | 0 errors; current |
| hud_check, full (plain and Orb's state) | **not run**, held for the EP's call |

Never run with a real connection, two computers or a Mac.

**The long run (2026-12-21), all the next-copy parks and `up-partner-picture` together:** main's state passed `hud_check`, `frame_cost_check` (on its second go: the first failed one wall-clock row on a full PC), the LAN cards check and its negative control, pane, text size, loading, overflow and D-pad. Orb's state passed the same but the negative control and overflow, which were not run there; its three `hud_check` rows that failed are the remap screen under `up-partner-picture`, fixed by `remap-partner-view`.
