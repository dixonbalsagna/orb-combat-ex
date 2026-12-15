# The 28 November kit-player batch, read again with the fixed reader (QA, 2026-12-15)

**The answer: the November interrupted shares were low.** Encounter's batch (docs/director/runs/8b80b7e1/wave1-recut/b2batch/table.md) said 5.3% (Easy) and 6.6% (Medium) of the player's heavy charges were interrupted. Read again, with the charges that end outside a brawl counted, it is **8.0% and 9.4%**. About a third of the interrupted charges (62 of 182, 82 of 245) were ones that ended with no cue from the sim, and the old reader never closed them. The same run counted the old way gives 5.3% and 6.3%, so the re-run reproduces the batch (same wins, 78 and 14 of 100; the same 59 and 62 grabs).

**What was run.** The tree is `b0b6eebf7` (where grab-charge and the beam trial landed, switched off) with both switches turned on, as the November batch had them. QA's kit player (`orbs_player.gd --solo --combat --mode=kit`), 100 matches a level, seeds 1 to 100, headless, below normal priority, two processes. Reader: `qa/godot/combat_core.gd` and `qa/combat-base.js`, which now also end a charge on `charge_drop` and, if nothing in the state keeps it for 3 ticks, call it "lost (no cue)" (the same rule the charge players use). Rows added to the table: the share ended with no cue, the share without them (the old way), and the charges let go out of reach or dropped by his own dodge or guard outside the brawl. A slight tree difference from November is possible; the old-way row matching the published figures is the check.

**Not read here:** what the "no cue" ends were. A blow, a burst or an exchange of the rival's took them; charge-causes (35e32c600) now names them in the sim.

| Measure | easy | medium |
| :--- | :--- | :--- |
| matches | 100 | 100 |
| match length, sim s: median (95%) | 335 (318 to 351) | 336 (317 to 343) |
| match length p10 / p90, sim s | 250 / 727 | 285 / 417 |
| scripted player wins | 78.0% (68.9 to 85.0), 78 of 100 | 14.0% (8.5 to 22.1), 14 of 100 |
| **GRABS** computer grab tries a minute | 0.14 (0.11 to 0.17) | 0.15 (0.12 to 0.18) |
| ... computer grabs landed (clinches) a minute | 0.10 (0.07 to 0.12) | 0.11 (0.08 to 0.14) |
| ... player grab tries a minute | 0.00 (0.00 to 0.00) | 0.00 (0.00 to 0.00) |
| computer grab tries begun while the player was winding or charging a heavy | 100.0% (95.6 to 100.0), 84 of 84 | 100.0% (95.7 to 100.0), 86 of 86 |
| ... while the player was gathering a stick beam | 0.0% (0.0 to 4.4), 0 of 84 | 0.0% (0.0 to 4.3), 0 of 86 |
| grab tries begun farther than 0.6 BH past contact (as the catch measures), both sides | 1.2% (0.2 to 6.4), 1 of 84 | 0.0% (0.0 to 4.3), 0 of 86 |
| two tries by one fighter inside 180 ticks: computer | 0.0% (0.0 to 13.3), 0 of 25; shortest 792 | 0.0% (0.0 to 11.4), 0 of 30; shortest 1221 |
| **CHARGES** player heavies wound (a match) | 2285 (22.9) | 2597 (26.0) |
| ... reached the charge flash | 58.0% (56.0 to 60.0), 1326 of 2285 | 58.6% (56.7 to 60.5), 1523 of 2597 |
| ... released | 83.6% (82.1 to 85.1), 1911 of 2285 | 72.3% (70.6 to 74.0), 1878 of 2597 |
| ... interrupted (stopped by a blow or a grab, or lost) | 8.0% (6.9 to 9.1), 182 of 2285 | 9.4% (8.4 to 10.6), 245 of 2597 |
| ... interrupted by what (count) | lost (no cue) 62; lost (stagger or brawl end) 61; a grab 59 | lost (stagger or brawl end) 97; lost (no cue) 82; a grab 62; a blow (medium/medium) 3; a blow (heavy/heavy) 1 |
| ... of those, ended with no cue (seen in the sim's state only) | 62 of 182 | 82 of 245 |
| ... interrupted, without the ones that ended with no cue (as a reader that missed them counts) | 5.3% (4.4 to 6.2), 120 of 2285 | 6.3% (5.4 to 7.3), 163 of 2597 |
| ... let go out of reach, or dropped by his own dodge or guard, outside the brawl | 44; 1 | 35; 7 |
| ... interrupted before the flash | 80.8% (74.4 to 85.8), 147 of 182 | 82.9% (77.6 to 87.1), 203 of 245 |
| player lunges with a wound blow stopped on the way in (charge_stopped) | 1 | 0 |
| computer heavies wound; interrupted | 179; 10.6% (6.9 to 16.0), 19 of 179 | 810; 4.3% (3.1 to 6.0), 35 of 810 |
| three heavies in a row, grabbed at least once (player; non-overlapping triples) | 7.4% (5.7 to 9.6), 54 of 728 | 7.7% (6.1 to 9.7), 64 of 832 |
| player stick-beam gathers; ended without firing | 0; none seen | 0; none seen |
| **BEAMS** player's beams: outcomes | HIT 24.0%, GUARD 10.6%, DODGE 4.3%, ESCAPE 0.0%, CLASH 0.0%, DEFLECT 0.0% (of 1734; ±2.4 at most) | HIT 12.4%, GUARD 14.6%, DODGE 5.1%, ESCAPE 0.0%, CLASH 0.0%, DEFLECT 0.0% (of 1945; ±2.2 at most) |
| **BEAMS** computer's beams: outcomes | HIT 81.3%, GUARD 0.2%, DODGE 0.0%, ESCAPE 0.0%, CLASH 10.9%, DEFLECT 0.0% (of 432; ±4.7 at most) | HIT 77.8%, GUARD 0.0%, DODGE 0.3%, ESCAPE 0.0%, CLASH 9.4%, DEFLECT 0.0% (of 374; ±5.1 at most) |
| struggles a match | 0.47 | 0.35 |
| struggles won by the scripted player | 0.0% (0.0 to 7.6), 0 of 47 | 0.0% (0.0 to 9.9), 0 of 35 |
| struggles won by the computer; drawn | 100.0% (92.4 to 100.0), 47 of 47; drawn 0 | 100.0% (90.1 to 100.0), 35 of 35; drawn 0 |
| ... player wins when the player's beam opened it / the computer's did | none seen / 0.0% (0.0 to 7.6), 0 of 47 | none seen / 0.0% (0.0 to 9.9), 0 of 35 |
| **FLEEING** share of match time the scripted player flies away beyond 12.5 BH (from positions) | 0.00% (0.00 to 0.00) | 0.01% (0.01 to 0.02) |
| **FLEEING** share of match time the computer flies away beyond 12.5 BH (from positions) | 1.19% (0.99 to 1.39) | 0.95% (0.77 to 1.16) |
| share of match time the pair is beyond 12.5 BH | 5.3% (4.7 to 5.9) | 6.9% (6.5 to 7.3) |
| cross-check: director's feed lines against the events (reaches vs grab tries; beam outcome lines vs outcomes) | 84 vs 84; 363 vs 2166 | 86 vs 86; 317 vs 2319 |
| data hash | 0e299d91afb5ddd5 | f21374bbcec83091 |

