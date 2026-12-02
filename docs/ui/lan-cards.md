# Play over a network: the cards and the screen words (UI & UX, paper, 2026-12-02; the EP's addendum a)

On Netcode's plan `docs/net/plans/lan-host-join.md`, with Legal's words and screen rules `docs/legal/lan-words-and-terms.md` (RL-337 to 339). **Paper only: nothing is built.** It replaces section 4's network part of `lan-friend.md`. Words marked **(Legal)** are Legal's, word for word; **(plan)** are Netcode's, which Legal passed as written; **(new)** are UI's and need Legal's and Orb's read.

## 1. Rules every card keeps

- **No address, PC name, folder path, key or version number on screen.** The join code is shown on screen only. **No copy button** (Legal): it is plain drawn text, never a text field, never in a report, a log, a replay, the saved menu choices or the window title. UI keeps no "last game" memory.
- A discovery answer is listed only if its code has the right length and letters; nothing else from it is ever drawn.
- The cards use the Rail, like the other menu pages. Pad and keys reach everything; Back (B, Esc) always leads out; the focus never starts on a button that cannot be undone.
- In a match, every network line is one plain line at the screen's edge, cut in and out, never over a fighter, never a fade.
- Nothing listens or sends until the player chooses Host or Join, and nothing after they leave.

## 2. The way in

The mode row stays **Play over a network** ("Host a match or join one on your local network."), `ready` only in a build that packs the network (today Orb's and Orb 2's own). A on it opens one card:

| Card | Title | Rows |
| :--- | :--- | :--- |
| N0 | Play over a network | **Host a match** (new), **Join a match** (new), Back |

**Host a match** goes to the existing setup page (the host's picks, Legal's warning, **I understand, start**), then to H1. **Join a match** goes to J1.

## 3. Hosting

| State | The card shows | Buttons (lit first) |
| :--- | :--- | :--- |
| H1 waiting | "Waiting for your friend." (plan) / "Your code:" (plan) with the code on its own line, large, the letters set apart so they can be read aloud; under it "Your friend picks this code on their PC." (new) | **Cancel** |
| H2 friend here | "Your friend is here. Getting ready…" (plan). The code is gone | Cancel |
| H3 starting | "Starting" (plan) | none: the card goes on the first tick |

Cancel returns to the setup page with the picks kept, and stops answering.

## 4. Joining

| State | The card shows | Buttons (lit first) |
| :--- | :--- | :--- |
| J1 looking | "Looking for games on this network…" (plan). Each answering game is a row: "K7QM, waiting for a friend" (plan), in the order first heard, so a row never moves under the cursor; a game that stops answering greys out and then goes | the first game when there is one, else **Type a code** (plan); Back |
| Type a code | Four slots; up and down step the letter, left and right move, A on the last confirms. Only the code's own letters are offered, so a wrong kind of character cannot be typed. A keyboard types them directly | the first slot |
| J2 calling | "Calling K7QM…" (plan) | **Cancel** |
| J3 **the warning** | **Required before this PC reports ready (Legal).** The setup page, read-only for the host's picks: Legal's notice word for word, "This match" (planet size, who plays whom), this player's own boxes (Reduce flashing, Screen shake, Captions, Move guide), Reduce flashing's line | **I understand, start**; Back (leaves) |
| J4 getting ready | "Getting ready…", then "Building the world…" (plan) | Cancel |

- J3 never skips and has no timer on this PC. The host stays on H2 until the press, so Netcode's wait for "ready" must allow for a person reading.
- The warning is lit on J3 only; the focus starts on **I understand, start** as on the setup page today (Legal to confirm the focus, as for the host).

## 5. In the match

One line at the edge, in the legend's teaching row (where "Report saved" shows today):

| State | The line | When |
| :--- | :--- | :--- |
| a stall over 1 s | nothing (the game holds, as today) | |
| silent 3 s | "Waiting for your friend" (plan) | Netcode's event at 3 s; the line goes the moment packets return |
| gone (8 s, or the link closed) | "Your friend left. The computer plays their side." (plan) | shown 6 s; their plate's tag turns from FRIEND to CPU and stays |
| paused by the other | "Paused by your friend" (plan) | on the pause card, as its first line; this player's Resume stays |
| out of step | "Out of step: the two PCs stopped agreeing, so the match stopped. A report was saved." (plan). **The last sentence only if the save succeeded (Legal)** | a card, not a line: the match has stopped. Buttons: **Back to menu** |

The plates: the other person's tag reads **FRIEND** instead of CPU (`lan-friend.md` section 2).

## 6. After the match: rematch and leave

- The match-over card: **Play again** and **Back to menu**; **Save this match** as today.
- After Play again: the button is greyed and the card's first line says "Waiting for your friend to press Play again" (plan). Back to menu still works.
- The friend pressed first: the card's first line says "Your friend wants to play again." (new), so the choice is known.
- **Back to menu** tells the other PC and returns this one to N0. The other PC's card says "Your friend went back to the menu." (plan), Play again goes, Back to menu is lit.
- A rematch does not repeat J3's warning: the player has passed it in this session. (Legal to say if it must.)
- The pause card's **Main menu** and **Quit** leave in the same way, after their usual question.

## 7. The failure cards

A card over the menu, with Legal's words exactly (RL-337), and the lit button **Back**.

| Reason | Words (Legal) |
| :--- | :--- |
| no answer in 15 s | "Couldn't connect: no answer from K7QM. Check both PCs are on the same network, then try again." |
| this PC can't open its port | "Couldn't host: the game couldn't open its network port. Close any other copy of the game, then try again." |
| different versions | "Couldn't start: the two PCs have different versions of the game. Use the same copy on both." |
| different game files | "Couldn't start: the two PCs have different game files. Use the same copy on both." |
| different worlds | "Couldn't start: the two PCs built different worlds. Close both games and try again. If it happens again, save a report from the menu." |
| wait too long | "Couldn't start: the connection between the PCs is too slow for a match." |

**The worlds line needs something to press.** "Save a report from the menu" has nothing behind it today: no menu offers a report before a match (the report keys and the Send feedback panel work only during or after one). So this card, and the other "Couldn't start" cards, carry a second button, **Save a report** (new), which writes the one-press report (addendum b, `report-zip-plan.md`) and says "Report saved: {file}" or "Could not save the report". Without that button the sentence must not ship.

The "no answer" notice names the code on screen; the log line for it must not (Legal).

## 8. What UI needs from Netcode

One event stream and a handful of calls. UI draws; it decides nothing about the link.

```
net_state {
  state:  "host_waiting" | "host_ready" | "starting" | "join_looking" | "join_calling" | "join_warning" | "join_ready" | "join_building"
          | "silent" | "back" | "gone" | "paused_by_friend" | "out_of_step" | "over_waiting" | "friend_wants_rematch" | "friend_left" | "failed" | "off"
  code:   the code to draw (host_waiting, join_calling, failed/no_answer only)
  games:  [{code, state}]            (join_looking: the whole list each time it changes)
  match:  {planet_size, you, friend}  (join_warning: what the host picked)
  reason: "no_answer" | "port" | "version" | "files" | "world" | "slow"   (failed)
  saved:  true | false               (out_of_step: whether the report was written)
}
calls: host(setup), find(), join(code), accept_warning(), cancel(), play_again(), leave(), save_report() -> file or ""
```

- `join_warning` is a state of its own: Netcode waits in it for `accept_warning()` before sending ready.
- `silent` at 3 s and `back` when packets return; UI holds no timer of its own for the link.

## 9. Size and checks, when it is built

About three to four days for UI: the pages (N0, H1 to H3, J1 to J4, failures), the edge lines, the match-over states, the code entry, and `hud_check` rows: every state's words from data and equal to Legal's; every card reachable and left by pad and keys; the code never in a report or the saved choices (a check that searches both for it); J3 cannot be passed without the press; the text fits at every size and step; nothing over a fighter.

## 10. Open, for the EP

1. **Save a report** on the failure cards (section 7): needed for Legal's worlds line to be true.
2. The rematch without the warning again (Legal).
3. The new words (marked new): "Host a match", "Join a match", "Your friend picks this code on their PC.", "Your friend wants to play again.", "Save a report".
4. When a friend leaves mid-match the computer takes over (today's rule, the plan's). Orb may want a wait instead.
