# Parked: Play again counts only on an end that stands

Netcode, 2026-12-13, at the EP's ask. **Run and passing, alone and with UI's fix.** Records: [runs/26180fe2/play-again-sure](../../runs/26180fe2/play-again-sure/lanes.txt).

| Patch | sha1 | Needs |
| :--- | :--- | :--- |
| `play-again-sure.patch`: the fix and `lan_check`'s rows | `d101a396fd4b` | Nothing |
| `corrected-end-cards.patch`: the same fault played through UI's real cards, in `lan_cards_check` | `2f34fda95ec1` | The patch above **and UI's `end-from-state`** (`7ff549f95acc`). Without UI's fix its rows fail |

**Simplest is one push of all three, in this order:**

    git -c core.autocrlf=false -c core.eol=lf apply docs/ui/pending/end-from-state/end-from-state.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/net/pending/play-again-sure/play-again-sure.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/net/pending/play-again-sure/corrected-end-cards.patch

All three apply to `13f4154b9`, and there `net/` and `ui/` come out the same as the tree that was run. Netcode's files only.

## What went wrong

Two PCs play. One goes quiet at the last moment, so the other plays on a guess and its match ends there. It waits, and after 3 seconds its result card comes up. Its player presses Play again. Then the late press arrives and the match turns out not to be over.

The press stayed: on this PC (`wantAgain`), and on the other one, which had been told each frame (`theirAgain`). At the real end, the friend's Play again alone started the next match.

## What it does now

| | Before | Now |
| :--- | :--- | :--- |
| Play again pressed on a wrong end | Kept for the real end | Taken back when the end is, and UI hears the link's state again |
| "Again" to the other PC | Sent at once | Sent once the end is sure. **So a wrong one never goes across, and there's nothing to call back** |
| The next match starts | When both have pressed | When both have pressed and the end is sure |
| Pressed on an end that turns out right | Kept | Kept, and sent as soon as it's sure |
| **The match saved as over** | On the wrong end, and then not on the real one | Once, on the real one |

"Sure" means every press up to the end is here (`NetSession.overFinal`). Both PCs play the same ticks on the same presses, so an end that's sure on one is the end on the other.

The save wasn't in the ask. It's the same fault, one line, and that file is what we'd read if Orb ever saw a wrong card.

- **Nothing new from UI.** `NetLan` sends the state again when it takes a press back, which clears the card's "waiting".
- **The sim, the packets and the protocol number don't change.**
- **Two fights apart (`--lan-2v2`)** work as before: the session knows only the first fight's end there. One-on-one and Pile-On have rows. 2v2 together takes the same path and has none.

## What the runs show

| | Result |
| :--- | :--- |
| **With both fixes, through UI's real cards** (one-on-one and Pile-On, the host's card and the joiner's) | All 16 pass. The wrong card comes up after its 3 seconds, closes by itself when the late press lands, and the game runs on both PCs. At the real end the friend's Play again alone starts nothing, and both presses start the next match. An end that's only in the corrected run gets its card and its line |
| **The same rows without UI's fix** | 12 of 16 fail. **So the fault is reproduced, not only read:** the wrong card stays up and neither PC plays on, and a corrected end gets no card |
| `lan_check`'s new rows with the old Play again rule | 8 fail |
| `lan_check`, alone and with UI's patch | 0 failed |
| Its control, and `lan_cards_check` with its control (alone and with UI's patch) | Pass |
| Short `rollback_check` (plain, a PC that leaves, every trial switch on) and `desync_check` with its control | Pass |

`lan_check` has no HUD in it, so it can't prove UI's half. That's why `corrected-end-cards.patch` exists.

**The K.O. and the run's end are staged.** They depend on the late player's own input on that tick, as a dodge would, so the PC without it guesses wrong and both agree once it comes. No real dodge or Wi-Fi drop was played, and no real link was opened. The new card rows add about 10 seconds to `lan_cards_check` in CI, and the others about half a minute to `lan_check`.
