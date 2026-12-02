# Easy against the scripted player (orbs_player.gd --solo --level=easy --combat --mode=kit, 96 matches a column, main 02fc5163; left: switches off, right: the five on)

| Measure | Easy kit off | Easy kit on |
| :--- | :--- | :--- |
| matches | 96 | 96 |
| match length, sim s: median (95%) | 299 (292 to 306) | 281 (266 to 288) |
| match length p10 / p90, sim s | 257 / 349 | 221 / 351 |
| scripted player wins | 78.1% (68.9 to 85.2), 75 of 96 | 87.5% (79.4 to 92.7), 84 of 96 |
| **GRABS** computer grab tries a minute | 0.32 (0.27 to 0.38) | 0.18 (0.14 to 0.23) |
| ... computer grabs landed (clinches) a minute | 0.27 (0.22 to 0.32) | 0.14 (0.11 to 0.18) |
| ... player grab tries a minute | 0.00 (0.00 to 0.00) | 0.00 (0.00 to 0.00) |
| computer grab tries begun while the player was winding or charging a heavy | 99.4% (96.4 to 99.9), 154 of 155 | 100.0% (95.6 to 100.0), 83 of 83 |
| ... while the player was gathering a stick beam | 0.0% (0.0 to 2.4), 0 of 155 | 0.0% (0.0 to 4.4), 0 of 83 |
| grab tries begun farther than 0.6 BH past contact (as the catch measures), both sides | 3.9% (1.8 to 8.2), 6 of 155 | 1.2% (0.2 to 6.5), 1 of 83 |
| two tries by one fighter inside 180 ticks: computer | 0.0% (0.0 to 4.6), 0 of 80; shortest 351 | 0.0% (0.0 to 11.0), 0 of 31; shortest 1115 |
| **CHARGES** player heavies wound (a match) | 1668 (17.4) | 2143 (22.3) |
| ... reached the charge flash | 57.6% (55.2 to 59.9), 960 of 1668 | 58.3% (56.2 to 60.4), 1250 of 2143 |
| ... released | 80.2% (78.2 to 82.0), 1337 of 1668 | 89.0% (87.6 to 90.3), 1908 of 2143 |
| ... interrupted (stopped by a blow or a grab, or lost) | 14.7% (13.1 to 16.5), 245 of 1668 | 6.0% (5.0 to 7.1), 128 of 2143 |
| ... interrupted by what (count) | a grab 131; lost (stagger or brawl end) 114 | lost (stagger or brawl end) 65; a grab 63 |
| ... interrupted before the flash | 84.9% (79.9 to 88.8), 208 of 245 | 78.9% (71.0 to 85.1), 101 of 128 |
| player lunges with a wound blow stopped on the way in (charge_stopped) | 1 | 1 |
| computer heavies wound; interrupted | 114; 18.4% (12.4 to 26.5), 21 of 114 | 147; 15.6% (10.7 to 22.4), 23 of 147 |
| three heavies in a row, grabbed at least once (player; non-overlapping triples) | 20.8% (17.6 to 24.5), 110 of 529 | 8.9% (7.0 to 11.3), 61 of 683 |
| player stick-beam gathers; ended without firing | 1529; 0.0% (0.0 to 0.3), 0 of 1529 | 0; none seen |
| **BEAMS** player's beams: outcomes | HIT 63.1%, GUARD 10.9%, DODGE 0.3%, ESCAPE 0.4%, CLASH 17.4%, DEFLECT 7.9% (of 1501; ±2.5 at most) | HIT 25.4%, GUARD 6.9%, DODGE 7.0%, ESCAPE 0.0%, CLASH 0.0%, DEFLECT 0.0% (of 1363; ±2.7 at most) |
| **BEAMS** computer's beams: outcomes | HIT 83.2%, GUARD 0.0%, DODGE 0.0%, ESCAPE 0.0%, CLASH 16.8%, DEFLECT 0.0% (of 399; ±4.9 at most) | HIT 33.9%, GUARD 0.0%, DODGE 6.5%, ESCAPE 0.0%, CLASH 0.0%, DEFLECT 0.0% (of 387; ±5.0 at most) |
| struggles a match | 3.42 | 3.89 |
| struggles won by the scripted player | 0.0% (0.0 to 1.2), 0 of 328 | 0.0% (0.0 to 1.0), 0 of 373 |
| struggles won by the computer; drawn | 97.3% (94.9 to 98.5), 319 of 328; drawn 9 | 93.3% (90.3 to 95.4), 348 of 373; drawn 25 |
| ... player wins when the player's beam opened it / the computer's did | 0.0% (0.0 to 1.5), 0 of 261 / 0.0% (0.0 to 5.4), 0 of 67 | 0.0% (0.0 to 1.1), 0 of 358 / 0.0% (0.0 to 20.4), 0 of 15 |
| **FLEEING** share of match time the scripted player flies away beyond 12.5 BH (from positions) | 0.00% (0.00 to 0.00) | 0.00% (0.00 to 0.01) |
| **FLEEING** share of match time the computer flies away beyond 12.5 BH (from positions) | 1.17% (1.01 to 1.36) | 0.69% (0.55 to 0.84) |
| share of match time the pair is beyond 12.5 BH | 9.6% (9.0 to 10.1) | 5.2% (4.5 to 5.8) |
| cross-check: director's feed lines against the events (reaches vs grab tries; beam outcome lines vs outcomes) | 155 vs 155; 1900 vs 1900 | 83 vs 83; 0 vs 1750 |
| data hash | e2293f28bfb482dd | 8a419a0ac13d5c9e |
