# fall-flight-craters (Simulation, check only)

CI's job "Orb's full state 2 of 2" failed on e86c642b: fall_flight_check row 3, "main: the carried flights dug craters (0)". The flights themselves
were right (3 of 3 carried heavies flew, dug and landed as in place, byte for byte). In Orb's state the three falls the row samples at opening 2
fly plans that dig nothing (SMASH ACROSS, DRIVE DOWN, UPPERCUT), so the floor that makes the ground comparison mean something found no crater.

The fix: row 3's main scenario flies further falls when none of its own digs, in order (`MORE_FALLS`: openings 0 and 3, falls 1 to 3, then
opening 2's falls 4 and 5), and stops at the first that digs. Each further fall is checked as the others are (the carried flight against the
flight in place, every tick). If none of the eleven digs, the floor fails, as before. No other row changes; the sim is not touched.

- Patch: `fall-flight-craters.patch` (sim/core/tools/fall_flight_check.gd only; applies on a2cdb747a).
- Main's data: the first three falls dig (1 crater), no further fall is flown, so CI's main-data job costs no more.
- Orb's full state: falls 4 and 5 are flown (opening 0, falls 1 and 2); the second digs. About 2 minutes more there.
- Runs and the probe: docs/sim/runs/5e9fa4092/fall-flight-craters/.
