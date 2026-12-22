# The next copy: what it carries, what holds it up, who has it

21 December, main 8f7bffde2. Production Operations. No dates. "Next copy" means the one after 790c2477. The Executive Producer decides what it carries; this is the list as it stands.

| What it would carry | Where it is | What holds it up | Who has it |
| :--- | :--- | :--- | :--- |
| Beams that meet more often | parked, being re-gated (Encounter's B2) | the gates, then the look check | Encounter, Rendering |
| A held beam no longer fizzles into a blast | parked, being re-gated | the gates, then the look check | Encounter, Rendering |
| Building smashes that reach the building | to be done | the work; then the look check | Encounter |
| The game-speed switch | moved to the front | the build itself | Combat |
| Stick-click targeting and the taunts | on main (a37b0e39f) | Controls finding them ready | Controls |
| A Big planet that builds without freezing | on main (c9c32c7d3) | nothing known; wants a timing on Orb's PC | Performance |
| B no longer drops a built match | on main (a36b836d7) | nothing known; B still leaves while the planet is being made | UI |
| Rubble mounds back on | fault fixed (f25f84dee), switched off in Orb's copy | a check on two PCs | Netcode, Orb and Orb 2 |
| Solid walls, and fighters through or off buildings | built, off (b7049e901, bb8f21a64, 544b89802, 446c403a7) | debris, dust and marks; sounds in place; how hard a hit must be at each form; a test pass; a look check side by side; Legal's reading of a posed scene (RL-473) before a friend copy | VFX, Audio, Game Design, QA, Rendering, Legal |
| Play online between two homes | on main (a37b0e39f) | never played between two homes; the two-home run | Netcode, Orb |
| Partner's big moments in a small picture | built, off (a37b0e39f, a800b0ca1) | not switched on; a look check | UI, Camera |
| D-pad Up and the rings | being worked on | the build itself | Controls, Camera |
| Planet preview's choices | not started | Orb looks at the preview first | Orb, then World and UI |
| Mac and Linux copies | contents on main (78a50b228) | **Orb types the names file, then one local screen run** (RL-483: the name check has never run), before any friend copy goes out; no run on a real Mac; the checklist; how the files reach them | Tools, Netcode, Legal |
| Planet made while you pick | first steps on main (7735c8457, 8f7bffde2) | the rest of the work | World, Simulation |
| Fewer frame drops on city camera turns | cause read (b69a27484) | the fix | Rendering, Performance |

**Not in the next copy unless the EP says otherwise:** co-op attacks, the new beam struggle's re-cut, a richer picture, and the roster's new shape language (a hybrid of heavy ends and long cloth: tagged after alpha).

## Switches on in Orb's copy and off in main

**The rule (EP, 21 December):** when a copy built from Orb's state has been played by Orb and Orb is happy with it, all its rows go on in main in one landing and the rows are deleted. The usual gates still hold for each row.

Counted by Tools (docs/tools/orb-state-to-main.md). Read at each check-in; it should fall, not grow.

| Date | Main read | Rows | With a written condition | Waiting only on another switch | No condition written |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 21 December | 43ec37e73 | 51 | 25 | 7 | 19 |

Not in the 51: three more switches the network copy turns on (the Pile-On mode itself, the planet choices, play over a network), and the walls and crash-through rows, which are still parked.
