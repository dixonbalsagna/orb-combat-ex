# Play online: the row and its cards

UI & UX, 2026-12-20, on the EP's brief. Netcode's side: `docs/net/plans/online-webrtc.md` section 3 (as built in `online-link`). Legal's: `docs/legal/online-play-terms.md` (RL-423).

## Where it is

"Play online" is its own row on the start menu, after "Play over a network". It is there only when the link says `online_available()`: no add-on, no row. A testers' copy shows it (the friend preset packs the add-on) and keeps the network row hidden.

## The cards

| Card | Words and buttons | What it asks of the link |
| :--- | :--- | :--- |
| First | Legal's privacy lines; Host a match, Join a match (Your aura, when it is on) | nothing: nothing is sent until Host or Join |
| Host | the setup page and its warning, then "Getting your code…" | `host(cfg)` with `cfg.online` |
| Host's code | the code in groups of five; **Copy code**, **Paste their reply** | `reply(text)` with what is on the clipboard |
| Join | "Paste the code your friend sent you."; **Paste code** | `find({"online": true})`, then `join(text)` |
| Joiner's reply | the reply code; **Copy reply** | |
| Connecting | "Connecting…" | |

After these come the network screens' own cards (the warning, building, ready, the match). Reduce flashing is held on from the first card, as for a home network.

## While the code is being made (2026-12-22)

"Getting your code…" can stay up for ten seconds on a PC with no internet. Under the line a short arc goes round a faint ring, one turn in 2.4 s. Its brightness never changes, so nothing blinks. After 3 s the line reads "Still looking. This can take a few seconds more." Under Reduce motion there is no arc and only the line changes.

## Where a first-time player can go wrong, and what the cards say (2026-12-21)

| What happens | What they see |
| :--- | :--- |
| Nobody knows who hosts, or both do | The first card says "One of you chooses Host a match. The other chooses Join a match." A host who pastes a host's code is told "That code is from a host. One of you goes back and chooses Join a match." |
| The host presses Paste their reply with their own code still on the clipboard | "That's your own code. Send it to your friend, then paste the reply they send back." Nothing is asked of the link |
| The friend has built the match and is reading the notice | The host sees "Your friend is here. Waiting for them to press start." (only after a build percent was seen near its end) |
| The friend drops mid-match | The 6 s line as before; the pause card adds "To play together again, both go back to the menu and start a new game." There is no rejoin |

The new lines are drafts for Legal.

## The code

- **Never typed:** Copy and Paste (Ctrl+V, Command+V). There is no text box; what is pasted is read from the clipboard and handed to the link.
- **Treated as an address** (RL-423): held in memory while its card is up, shown, copied on the player's press, and written nowhere: no log, record, report or saved file. It is forgotten once the games are connecting or the attempt fails. Screenshots and clips of these cards must cover it.
- A paste that isn't taken leaves the card as it was, with a line: not a code, the wrong kind, another version, or an earlier code.

## Words

"computer", never "PC", in every line an online player can meet; the home network's cards keep their own. The privacy paragraph is Legal's, word for word (as corrected by RL-439), and the other lines are cleared by the same ruling. The code and reply cards say "right away", with no time limit named until Netcode has measured one. They are (`ui/data/terms.json`, keys `lan_online_*`, `lan_fail_*_online`, `lan_fail_no_*`, `lan_out_online`).

A joiner who hears nothing reads `lan_fail_no_answer_online` (Netcode, docs/net/friend-pages.md): no code, since an online code is not kept after a failure, and no word of a home network.
