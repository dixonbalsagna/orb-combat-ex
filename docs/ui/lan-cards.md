# Play over a network: the cards and the screen words (UI & UX, paper, 2026-12-02; the EP's addendum a)

On Netcode's plan `docs/net/plans/lan-host-join.md`, with Legal's words and screen rules `docs/legal/lan-words-and-terms.md` (RL-337 to 339). **The screens are built (2026-12-03; section 8a); the game does not yet connect them to Netcode's link, so the row still says Coming in every build.** It replaces section 4's network part of `lan-friend.md`. Words marked **(Legal)** are Legal's, word for word; **(plan)** are Netcode's, which Legal passed as written; **(new)** are UI's, passed by Legal (RL-343), still for Orb's read.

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
- A rematch does not repeat J3's warning: that PC passed it in this run of the game (Legal, RL-343).
- The pause card's **Main menu** and **Quit** leave in the same way, after their usual question.

## 7. The failure cards

A card over the menu, with Legal's words exactly (RL-337), and the lit button **Back**.

| Reason | Words (Legal) |
| :--- | :--- |
| no answer in 15 s | "Couldn't connect: no answer from K7QM. Check both PCs are on the same network, then try again." |
| this PC can't open its port | "Couldn't host: the game couldn't open its network port. Close any other copy of the game, then try again." |
| different versions | "Couldn't start: the two PCs have different versions of the game. Use the same copy on both." |
| different game files | "Couldn't start: the two PCs have different game files. Use the same copy on both." |
| different worlds | "Couldn't start: the two PCs built different worlds. Close both games and try again. If it happens again, choose Save a report." (RL-343) |
| wait too long | "Couldn't start: the connection between the PCs is too slow for a match." |

**The worlds card carries Save a report** (Legal, RL-343: no menu can save a report before a match, so the line names the button). The button writes the one-press report (`report-zip-plan.md`) and says "Report saved: {file}" or "Could not save the report". **Without the button the third sentence goes.** The other "Couldn't start" cards carry the same button.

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

## 8a. What is built, and the link it takes (2026-12-03)

`ui/core/ui_lan_flow.gd` (which card is up, what the link last said, the code being typed), `ui/widgets/ui_lan.gd` (the cards on the Rail), and the glue in `ui/hud/ui_hud.gd`. No net class is named in `ui/`.

**To switch it on, the game (Netcode's and Rendering's code, not written) gives the HUD one object, `ui_hud.lan_link`, and passes it the states:**

| Member | What it must do |
| :--- | :--- |
| `host(cfg)` | make the match from the menu's choices (`p1_fighter`, `p2_fighter`, `planet_size`, the boxes) and open a hosting `NetLan` with discovery |
| `find()`, `join(code) -> bool` | look for games; call one (`needWarning` on, so it holds until the warning is passed) |
| `accept_warning()`, `play_again()`, `leave()` | as `NetLan`'s |
| `cancel()` | stop. `NetLan.cancel()` is final, so the next Host or Join needs a new one |
| `save_report() -> String` | `NetLan.save_report()`; it returns "" before a match, and the HUD then writes the one-press zip |
| `local_slot() -> int` | the fighter this PC plays |
| (states) | `NetLan.onNetState` -> `ui_hud.net_state`; call `NetLan.poll(now)` every menu frame; on `starting`, start the match's picture; set `ui_hud.report_lan` |

**Where the build differs from the sections above:**
- A friend who pauses shows as the line; it is the pause card's first line if this player opens it. The card does not open by itself (that would pause this side too).
- The two network setup pages have no Intros box: a network match plays none.
- **Reduce flashing is locked on** from Host or Join until the player leaves (Legal RL-362; RL-230, RL-253 (3)): no switch on these pages or in Settings, the line is Legal's (a locked build keeps "in this version"; an unlocked one says "in a network match", RL-364), and the player's saved choice is untouched and returns. J3's box list above reads without it. The wiring needs nothing for this: the option arrives on as any other change does (`option_changed`).
- Calling, then Cancel, returns to Host or Join, not to the list.
- After Play again the highlight moves to Save this match; the card keeps Save this match and Send feedback, and says "Back to menu".
- The friend's controls, markers, join note and beam alert are not drawn on this screen; the pause card has no New match.
- A `starting` that arrives after Cancel is ignored (`NetLan` reports its "off" that way after `cancel()`).

New words for Orb, beyond the sections above: "Friend's fighter", "your friend", the tags "YOU" and "FRIEND", "Cancel".

**Accessibility's two (2026-12-03):** a game in the list that has stopped answering reads "{code}, not answering"; on a box of the typed code the hints read "Change letter" (up and down) and "Next box", and on the last box "Join".

## 9. Size and checks, when it is built

About three to four days for UI: the pages (N0, H1 to H3, J1 to J4, failures), the edge lines, the match-over states, the code entry, and `hud_check` rows: every state's words from data and equal to Legal's; every card reachable and left by pad and keys; the code never in a report or the saved choices (a check that searches both for it); J3 cannot be passed without the press; the text fits at every size and step; nothing over a fighter.

## 10. Ruled, and still open

Ruled by Legal (RL-343, 2026-12-02): the Save a report button with the worlds line; a rematch need not repeat the warning; the focus on **I understand, start** is as on the setup page; "Host a match", "Join a match", "Your friend picks this code on their PC.", "Your friend wants to play again." and "Save a report" pass; a saved report holds no code.

Open: Orb's read of the new words; and when a friend leaves mid-match the computer takes over (today's rule, the plan's), where Orb may want a wait instead.
