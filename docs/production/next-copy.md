# The next copy: what it carries, what holds it up, who has it

22 December, about 05:50. Production Operations. Aim: 22 or 23 December (docs/ep/week-plan-2026-12-22.md). "Next copy" means the one after 790c2477. The Executive Producer decides what it carries; this is the list as it stands.

**The first copy, 03c08c13e, is with Orb (05:48).** CI passed but for one out-of-date meet check (fixed since, 8c235ec37); nightly 5 of 5; skipped checks passed; QA played it with two players (e10350066); no slower than 790c2477 (docs/perf/copy-reading-2026-12-22.md). Known: GB-035, one body really hits a building twice a tick apart (S4, Simulation; QA replaying).

**A second copy today:**

| What it adds | Where it is | Who |
| :--- | :--- | :--- |
| A charged blow aimed at a house goes to it (docs/design/rulings-2026-12-22.md section 10) | joins about 06:15 | Encounter |
| The planet map no longer blinks off early in a match | joins about 06:15 | UI |
| Buildings cut open instead of fading | in CI on proof/copy2 | Rendering |
| Beams lit when they meet | in CI on proof/copy2 | Rendering |

**Not in it:** solid walls, stick-click targeting, the taunts, D-pad Up's ring (after this copy, Orb 21 December), the partner picture (shelved by Orb), ground breaking and the throw (week plan; its own copy for the 26th), co-op attacks, the beam struggle's re-cut, a richer picture, the roster's new shape language (after alpha).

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
