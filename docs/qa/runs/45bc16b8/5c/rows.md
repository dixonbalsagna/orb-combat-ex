# §5c rows on main 45bc16b8 with Game Design's re-set rows and the ending fix (QA, 2026-12-02)

node qa/godot/run-arm.js --count=60 --jobs=1: seeds 1 to 60, the computer at Easy both sides, QA_PLANET gen=3, planets 3,7,11,13,17,19,23,25,37,31, touches 0-3, cols 4800 (the batch of docs/qa/runs/cf909e93).

| Status | Id | Measure | Value | Band |
| :--- | :--- | :--- | :--- | :--- |
| PASS | 2.len.median | Match length median (game, 1v1) | 408.3 s | 360.0 s to 480.0 s |
| **FAIL** | 5c.mix.halted: | How launches end: halted: of the journeys that end on the ground (halt, wall or slam), the journey ends skidding or tumbling to a stop, with or without bounces first (40 to 60%; re-based on ground endings 2026-10-17) (per launch) | 61.3% [56.3%, 66.3%] | 40.0% to 60.0% |
| **FAIL** | 5c.mix.against | How launches end: against a wall (a slope steeper than 0.8; 5 to 15%) (per launch) | 1.3% [0.4%, 2.3%] | 5.0% to 15.0% |
| **FAIL** | 5c.mix.slam: | How launches end: slam: the journey ends in a crater (8 to 18%) (per launch) | 26.5% [22.6%, 30.4%] | 8.0% to 18.0% |
| **FAIL** | 5c.mix.caught | How launches end: caught in the air (the follow-up before the journey ends; 15 to 30%) (per launch) | 7.4% [4.8%, 10.0%] | 15.0% to 30.0% |
| INFO | 5c.haltOfGround | Halted as a share of journeys that end on the ground (halt, wall or slam; the old at-least-55% row is superseded by the re-based 40 to 60% row above, 2026-10-17) | 61.3% |  |
| PASS | 5c.largest | Halted is the largest class (balance-targets 20) | halt 44.0%, wall 1.3%, slam 26.5%, caught 7.4%, water 7.2%, brunt 10.1% | halted largest |
| PASS | 5c.bounced | Launches with at least one bounce (20 to 40%, balance-targets 23; the boundary is 40 degrees) | 33.0% [28.8%, 37.1%] | 20.0% to 40.0% |
| **FAIL** | 5c.bounces.cap | Launches with more ground bounces than settle's cap for the sender's tier (0, 0, 1, 1 by tier) | 179 cases of 1001 | 0 cases |
| INFO | 5c.bounces.capByTier | The same, tier 1 / 2 / 3 / 4: over the cap of launches | 107 of 247 / 72 of 191 / 0 of 196 / 0 of 367 |  |
| **FAIL** | 5c.firstContacts.low | First contacts that are a ground bounce, tiers 1 and 2 | 150 cases of 326 | 0 cases |
| PASS | 5c.firstContacts.end | Journeys that end neither dug in nor stopped (the 4 s or 8-contact bound) | 0 cases of 875 | 0 cases |
| INFO | 5c.firstContacts.mix.t1 | First ground contacts at tier 1: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 27%, bounce 48%, slam 26%, stop 0% (n=192) |  |
| INFO | 5c.firstContacts.mix.t2 | First ground contacts at tier 2: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 32%, bounce 43%, slam 25%, stop 0% (n=134) |  |
| INFO | 5c.firstContacts.mix.t3 | First ground contacts at tier 3: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 36%, bounce 44%, slam 20%, stop 0% (n=120) |  |
| INFO | 5c.firstContacts.mix.t4 | First ground contacts at tier 4: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 53%, bounce 29%, slam 18%, stop 0% (n=179) |  |
| PASS | 5c.mix.water | How launches end: water (skim or splash first; 2 to 10%, re-based at §21) (per launch) | 7.2% [4.8%, 9.6%] | 2.0% to 10.0% |
| PASS | 5c.mix.brunt | How launches end: brunt (a building first, launches that end in a building; 4 to 15%, was 4 to 10% until 2026-10-17) (per launch) | 10.1% [7.5%, 12.7%] | 4.0% to 15.0% |
| INFO | 5c.other | Planner launches with no contact and not caught (KO, the cap, launched again first), share of launches | 3.4% |  |
| INFO | 5c.stop | Planner launches that landed at a stop (a contact under 350, no skid or tumble), share of launches | 0.0% |  |
| INFO | 5c.all | Landing mix over every launch event, beam and finisher launches included (not banded) | slide 48.9%, slam 24.3%, caught 5.3%, bounce 0.0%, water 11.1%, brunt 5.3%, none 3.8% |  |
| **FAIL** | 5c.lip | Flights off a crater lip a minute, seen (in the air at least 10 ticks; 0.4 to 2.5, the floor was 0.5 until 2026-10-17) | 0.18 | 0.40 to 2.50 |
| **FAIL** | 5c.terrain | Flights off any terrain a minute, seen (lips, crests, cliffs, heaps; 1.5 to 5) | 0.23 | 1.50 to 5.00 |
| PASS | 5c.capped | Journeys that reach the 4 s or 8-contact bound (at most 8%) | 0.0% | at most 8.0% |
| PASS | 5c.long | Journeys longer than 4,000 units (at most 20%; Camera chase rule covers them) | 0.0% | at most 20.0% |
| PASS | 5c.bounces | Bounces per bounced journey, any surface, mean (1.0 to 1.3; re-set 2026-12-02, wave1-balance-read §7 item 7) | 1.05 | 1.00 to 1.30 |
| PASS | 5c.tumble | Halted journeys with a tumble that is seen (tumble_end of 18 ticks or more; 30 to 60%) | 53.4% [46.8%, 59.9%] | 30.0% to 60.0% |
| PENDING | 5c.tech | Early recoveries as a share of the chances, medium AI (20 to 40%) |  |  |
| INFO | 5c.detail | Slides: mean length and trench width; slams per match; water skims per match | 1703 units, 240.2 wide; 11.4 slams; 2.2 skims |  |
| PENDING | 5c.budget | Casualties from one slide at most 2% (tier 2 or below), 5% (tier 3), 10% (tier 4); 0 in open country; the planner declines launches over budget (hard tests) |  |  |
