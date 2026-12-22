# The next copy: what it carries, what holds it up, who has it

22 December, main 13545e99c. Production Operations. Aim: 22 or 23 December (docs/ep/week-plan-2026-12-22.md). "Next copy" means the one after 790c2477. The Executive Producer decides what it carries; this is the list as it stands.

| What it would carry | Where it is | What holds it up | Who |
| :--- | :--- | :--- | :--- |
| Bodies hitting buildings (bounce, glance, stick, crash through), solid walls off | trial row on main (9c82b0495); rewind agrees on all five ways (b8dc421f9) | the online fix; camera pictures; the look check | Netcode, Camera, Rendering |
| Houses that open ahead of a fighter | being built | the whole check list and picture gates | Rendering |
| Four waves; slower enemy attacks as a choice | page on main (86540e33b) | two last checks | Encounter |
| A charged beam survives the end of an exchange | on main (5d84c9c4c) | two last checks | Encounter |
| The button card | being worked on | the build itself | UI |
| Rubble mounds back on; big planet without freezing; B keeps a built match | on main | a check on two PCs for the mounds | Netcode, Orb and Orb 2 |
| A crash when the game closes, looked at | seen in Performance's drawn test programs (docs/perf/meet-reading-2026-12-22.md) | being looked at tonight | Performance |
| The build itself | waits on the rows above | every CI job green (last fully green: 86540e33b); QA's played smoke test (rehearsed, 36b032569) | EP, Tools, QA |

**Not in it:** solid walls, stick-click targeting, the taunts, D-pad Up's ring (after this copy, Orb 21 December), the partner picture (shelved by Orb), ground breaking and the throw, co-op attacks, the beam struggle's re-cut, a richer picture, the roster's new shape language (after alpha).

**For the friends' copy, not this one:** Orb types the names file, then one local screen run (RL-483); one safety reading still fails (RL-489).

## Switches on in Orb's copy and off in main

**The rule (EP, 21 December):** when a copy built from Orb's state has been played by Orb and Orb is happy with it, all its rows go on in main in one landing and the rows are deleted. The usual gates still hold for each row.

Counted by Tools (docs/tools/orb-state-to-main.md). Read at each check-in; it should fall, not grow.

| Date | Main read | Rows | With a written condition | Waiting only on another switch | No condition written |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 21 December | 43ec37e73 | 51 | 25 | 7 | 19 |
| 22 December | 13545e99c | 53 | not re-counted | | |

The two added: bodies meeting buildings, and slower enemy attacks. Tools' page still counts 51.

Not counted in the rows: three more switches the network copy turns on (the Pile-On mode itself, the planet choices, play over a network), and the solid-walls row, which is still parked.
