# The next copy: what it carries, what holds it up, who has it

22 December, about 04:45. Production Operations. Aim: 22 or 23 December (docs/ep/week-plan-2026-12-22.md). "Next copy" means the one after 790c2477. The Executive Producer decides what it carries; this is the list as it stands.

**Built from 03c08c13e.** QA is smoking it and CI run 51057090701 is running; it goes to Orb when both pass, expected a little after 06:00.

| What it carries | On main at | Still waiting on | Who |
| :--- | :--- | :--- | :--- |
| Bodies hitting buildings, solid walls off (a trial row) | 9c82b0495; online 2ecd5e8e8; one wall meeting counted once 2477e4bf0 | the smoke and CI | QA, EP |
| Houses that open ahead of a fighter | 3cb4c1c54 | the same | QA, EP |
| Four waves; slower enemy attacks as a choice | 86540e33b | the same | QA, EP |
| A charged beam survives the end of an exchange | 5d84c9c4c | the same | QA, EP |
| The button card no longer blinks | 2f1e5b326 | the same | QA, EP |
| Rubble mounds back on; big planet without freezing; B keeps a built match | on main | a check on two PCs for the mounds | Netcode, Orb and Orb 2 |

The crash at quit came from the timing tool; the game closes cleanly (8428d7534).

**A second copy today** adds the aimed smash (docs/design/rulings-2026-12-22.md section 10); its commit is due about 07:30.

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
