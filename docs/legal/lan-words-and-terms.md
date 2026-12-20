# Play with a friend: the words, the code, and what testers would need

Legal, 2026-12-02 (RL-337 to RL-339), on `docs/net/plans/lan-host-join.md`. A screen, not legal advice. Paper only: the in-game flow is not built.

## 1. The failure notices (RL-337)

Use these words. No keys, numbers, versions, addresses, PC names or folder paths on screen.

| When | Words |
| :--- | :--- |
| No answer in 15 s | "Couldn't connect: no answer from K7QM. Check both PCs are on the same network, then try again." |
| This PC can't open its port | "Couldn't host: the game couldn't open its network port. Close any other copy of the game, then try again." |
| Different versions | "Couldn't start: the two PCs have different versions of the game. Use the same copy on both." |
| Different game files | "Couldn't start: the two PCs have different game files. Use the same copy on both." |
| Different worlds | "Couldn't start: the two PCs built different worlds. Close both games and try again. If it happens again, choose Save a report." |
| Wait too long | "Couldn't start: the connection between the PCs is too slow for a match." |
| The link closes before the match | "Couldn't start: the link to your friend's PC was lost. Both of you go back and try again. If it happens again, choose Save a report." |

Changes from the plan: the port line no longer names a cause the game can't know; "download" is "copy", since private builds are not downloaded; the worlds line names no report channel. **RL-343:** the card carries a **Save a report** button, which the line now names (no menu can save before a match). If the button is not built, the third sentence goes. **RL-433:** the "link closes before the match" row is added; its card carries **Save a report** too.

The other state lines pass as written. "Out of step: ... A report was saved." shows **only if the save succeeded**; otherwise it stops after "so the match stopped."

## 2. The join code (RL-338)

Yes: on screen only, and treated as the host's address, because it is made from it.

1. It is never written anywhere: not the LAN log, Godot's own log file (on by default on desktop; check that engine messages from a failed call carry no address either), reports, feedback copies, replays, settings, a "last game" memory, file names or the window title. The two notices that show it are logged without it.
2. It travels only in the local discovery answer and on screen. No copy button.
3. Clips and screenshots that leave Orb's PCs have it cropped or covered.
4. A discovery answer is accepted only if its code is the right length and letters; nothing else from it is ever shown as text.
5. The code is a label, not a password: anyone on the same network can see a waiting host. So the host listens and answers only while the Host card is open or a match is running, takes one friend, and keeps today's same-subnet filter. No internet play, relay, port forwarding or automatic router opening. (2026-12-20, RL-423: an Online path with a friend in another home has its own terms in `online-play-terms.md`; this point still governs LAN.)

**For Orb's and Orb 2's own builds** the earlier terms stand (RL-230, RL-253), with one change for the in-game way: a Windows firewall allowance that Windows itself asked for may stay, if it is for **private networks only** and the game's note says how to remove it. The game never asks for administrator rights and never changes the firewall itself. **The Join path must show the flashing warning with "I understand, start" on the joining PC** before it reports ready: the warning lives on the match setup screen (RL-321), and a joiner may never pass through it.

## 3. A-LEGAL-04: before any tester preset packs `net/` (RL-339)

**Today: it must not.** Orb's recorded decision keeps LAN for Orb and Orb 2, and gate G19 stands: the testers' package has no network row and no `net/*`.

If Orb changes that, all of this comes first, then a new Legal row:

| | Needed |
| :--- | :--- |
| 1 | Orb's decision to offer it to testers, which reopens G19 |
| 2 | Both players are cleared testers, each with the note, their own adult reply and the photosensitivity line (RL-322) |
| 3 | The warning on both PCs before the first tick, no skip, by Host and by Join; shown in the build record's routes |
| 4 | Network only after choosing Play with a friend: nothing sent or listening before, or after leaving. Local subnet only, as in section 2 |
| 5 | New privacy words in the README, the tester note, the folder notices and the permission page, since "makes no network connection" stops being true: the game connects to the other PC on your own network when you choose Play with a friend; what travels is the match setup and your button presses; no names or files; nothing goes to the internet or to Orb; Windows will ask, allow private networks only; what a saved report holds, and that one is saved by itself if the two PCs stop agreeing. Legal writes them |
| 6 | The saved report and the LAN log read for what is in them: game numbers only, no address, code, PC name or path |
| 7 | Gate G10 rewritten, and a check that a package holds `net/` only when this ruling's row says so |
| 8 | A flash reading of a LAN match screen on both sides, or Tools' showing that it draws exactly what a one-PC match draws |
| 9 | One real two-PC run on Windows, including what Windows asks of a player without administrator rights; Linux or Deck play waits for its own reading and build |
