# The next copy: what it carries, what holds it up, who has it

22 December, about 12:50. Production Operations. "Next copy" means the one after the second copy of 22 December. The Executive Producer decides what it carries; this is the list as it stands.

**With Orb:** the second copy, 0783d710b (about 09:20), which replaces the first, 03c08c13e. QA smoked it with two players and alone, no failure (c8c744561); as smooth as the first and quits cleanly (7b7e999c2). The aimed charged blow was taken out of it: 1 smash in 112 blows (2ff5ea83f). GB-035 closed, two real sends (5696ab602).

**Third copy, 2438f49e5, being tested:** built, tests 41 of 54 passed so far (EP), QA smoking it. A charge in Pile-On survives one light hit, charged blows land more often, fast bodies slide to a stop, small-window menus.

**For the 26th** (one local branch, not on main): the throw, World's trench and baked starts, large text, the online trench test. Being finished, due 23 December evening: bodies plow through crater sides, trench drawn without delay, slide poses redrawn, slabs on rock and paving, tearing sound, camera keeps body and ground in view, Play online in Orb's copy (RL-509, RL-510). Maybe: the ground-picking sheet. Cut line: evening of 24 December (np-status.md).

**After the 26th:** aimed blow, slanted landing, lunge camera, side bank on loose ground, rocks from the ground.

**For the friends' copy, not this one:** Orb types the names file, then one local screen run (RL-483); one safety reading still fails (RL-489).

## Switches on in Orb's copy and off in main

**The rule (EP, 21 December):** when a copy built from Orb's state has been played by Orb and Orb is happy with it, all its rows go on in main in one landing and the rows are deleted. The usual gates still hold for each row.

Counted by Tools (docs/tools/orb-state-to-main.md). Read at each check-in; it should fall, not grow.

| Date | Main read | Rows | With a written condition | Waiting only on another switch | No condition written |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 21 December | 43ec37e73 | 51 | 25 | 7 | 19 |
| 22 December | a29b98b6f | 53 | not re-counted | | |

The two added: bodies meeting buildings, and slower enemy attacks. Tools' page still counts 51.

Not counted in the rows: three more switches the network copy turns on (the Pile-On mode itself, the planet choices, play over a network), and the solid-walls row, which is still parked.
