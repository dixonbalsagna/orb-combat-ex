| Status | Id | Measure | Value | Band |
| :--- | :--- | :--- | :--- | :--- |
| PENDING | 1.protagonist | Protagonist win rate over both slots |  |  |
| PENDING | 1.mirror-villain | mirror-villain slot and spawn effects |  |  |
| PENDING | 1.mirror-hero | mirror-hero slot and spawn effects |  |  |
| **FAIL** | 2.len.median | Match length median (game, 1v1) | 264.5 s | 360.0 s to 480.0 s |
| **FAIL** | 2.len.p10 | Match length, 10th percentile | 208.3 s | at least 300.0 s |
| PASS | 2.len.p90 | Match length, 90th percentile | 344.1 s | at most 660.0 s |
| **FAIL** | 2.timeouts | Timeouts at the 900 s cap | 0.0% [-0.0%, 6.0%] | at most 1.0% |
| PASS | 3.tier3 | A fighter reaches tier 3 before the KO | 100.0% [94.0%, 100.0%] | at least 70.0% |
| **FAIL** | 3.tier4 | A fighter reaches tier 4 before the KO | 36.7% [25.6%, 49.3%] | at least 60.0% |
| PENDING | 3.transform | First transformation timing; the last 60 s has a clash or finisher |  |  |
| INFO | 4.civ.mean | Civilians lost at the KO, mean share of ALL the people on the planet (whole ring: information only, RL-244) | 0.00% |  |
| PENDING | 4.civ.reached | Civilians lost, share of the people in the places the fight reached (12 to 30%; RL-245) |  |  |
| PASS | 4.civ.worst | Worst pairing's mean civilians lost (default) | 0.00 | at most 55.00 |
| PASS | 4.civ90.default | Matches losing 90% or more of civilians (default) | 0.0% [-0.0%, 6.0%] | at most 10.0% |
| PASS | 4.bleed | Low-tier bleed: civilians lost per minute while both fighters are at tier 2 or below, % of population (default arm) | 0.00 | at most 4.00 |
| **FAIL** | 4.struct.row1 | Structures lost at the KO, mean share of row-1 (front-row) structures | 1.70 | 25.00 to 50.00 |
| INFO | 4.struct.all | Structures lost, all rows (watch metric, not a gate; §21 band 15 to 40%) | 1.9% |  |
| INFO | 4.struct.row1 | Structures lost, row 1 | 1.7% |  |
| INFO | 4.struct.row2 | Structures lost, row 2 | 2.1% |  |
| INFO | 4.struct.row3 | Structures lost, row 3 | 1.9% |  |
| INFO | 4.struct.wrecked | Structures wrecked at the KO (stage 3 or 4), all rows, mean share (default arm) | 2.6% |  |
| INFO | 4.struct.wrecked.row1 | Structures wrecked at the KO, row 1 | 2.4% |  |
| INFO | 4.struct.wrecked.row2 | Structures wrecked at the KO, row 2 | 2.8% |  |
| INFO | 4.struct.wrecked.row3 | Structures wrecked at the KO, row 3 | 2.7% |  |
| PENDING | 4.cyborg | Civilians left at 4:00: at least 25% alive in at least 80% of matches |  |  |
| INFO | 4b.rolling | Matches with a 60 s window over the tier budget (2%, 4%, 8%, 15%): what the ramp will have to change (default arm) | 0.0% |  |
| INFO | 4b.ceiling | Matches over the cumulative ceiling (10%, 30%, 60%, 90% by highest tier so far) (default arm) | 0.0% |  |
| INFO | 4b.split | Per-tier split of casualties by the higher tier when they happened (default arm) | tier 1 NaN%, tier 2 NaN%, tier 3 NaN%, tier 4 NaN% |  |
| PASS | 5.cap.default | No launch type above 45% (default): largest is SMASH ACROSS | 28.4% [23.6%, 33.2%] | at most 45.0% |
| PASS | 5.cap.default.upper | Largest launch type's clustered upper bound at most 47% (default) | 33.2% | at most 47.0% |
| PASS | 5.floor | At least 4 launch types at or above 5% (default arm) | 7.00 | at least 4.00 |
| **FAIL** | 5b.share | Share of all planner launches that are building brunts (4 to 15%; was 4 to 10% until 2026-10-17, buildings.md section 4) | 12.9% [8.7%, 17.0%] | 4.0% to 15.0% |
| **FAIL** | 5b.perMin | Brunts per minute (0.3 to 1.0, game-scale band; re-based at M1b) | 0.14 | 0.30 to 1.00 |
| INFO | 5b.mirrors | Villain and hero mirror brunt rows | retired |  |
| INFO | 5b.reach | Launches that pick a building, out of those with a building candidate in reach, pooled (the 35 to 60% band is RETIRED: buildings.md section 3, 0c677f0c) | 86.7% |  |
| **FAIL** | 5b.reach.care0 | A building in reach is taken by a fighter whose care is 0 or less (at least 80%: "preferred" means taken; buildings.md section 4) | 86.7% [73.8%, 93.7%] | 80.0% to 100.0% |
| PENDING | 5b.reach.cares | A building in reach is taken by a fighter who cares, while people are inside (under 35%) |  |  |
| **FAIL** | 5b.propSmash | PROP SMASH is picked when it is offered (5 to 30%; Game Design, Encounter's count) | 17.6% [-0.2%, 35.5%] | 5.0% to 30.0% |
| PENDING | 5b.chains | Chains among brunts, chain lengths, the per-tier casualty budget for one chain (hard test), the launcher tier cap (hard test) |  |  |
| **FAIL** | 5c.mix.halted: | How launches end: halted: of the journeys that end on the ground (halt, wall or slam), the journey ends skidding or tumbling to a stop, with or without bounces first (40 to 65%; re-set 2026-12-02, wave1-balance-read §7 item 7) (per launch) | 68.1% [61.9%, 74.3%] | 40.0% to 65.0% |
| **FAIL** | 5c.mix.against | How launches end: against a wall (a slope steeper than 0.8; 5 to 15%) (per launch) | 1.7% [0.3%, 3.0%] | 5.0% to 15.0% |
| **FAIL** | 5c.mix.slam: | How launches end: slam: the journey ends in a crater (8 to 18%) (per launch) | 23.4% [18.5%, 28.4%] | 8.0% to 18.0% |
| **FAIL** | 5c.mix.caught | How launches end: caught in the air (the follow-up before the journey ends; 15 to 30%) (per launch) | 1.7% [0.0%, 3.3%] | 15.0% to 30.0% |
| INFO | 5c.haltOfGround | Halted as a share of journeys that end on the ground (halt, wall or slam; the old at-least-55% row is superseded by the re-based 40 to 60% row above, 2026-10-17) | 68.1% |  |
| PASS | 5c.largest | Halted is the largest class (balance-targets 20) | halt 53.5%, wall 1.7%, slam 23.4%, caught 1.7%, water 6.3%, brunt 11.6% | halted largest |
| PASS | 5c.bounced | Launches at tiers 3 and 4 with at least one bounce (20 to 40%; re-set 2026-12-02, wave1-balance-read §7 item 7) | 31.8% [25.4%, 38.2%] | 20.0% to 40.0% |
| **FAIL** | 5c.bounces.cap | Launches with more ground bounces than settle's cap for the sender's tier at contact (0, 0, 1, 1 by tier) | 159 cases of 934 | 0 cases |
| INFO | 5c.bounces.capByTier | The same, contact tier 1 / 2 / 3 / 4: over the cap of launches | 99 of 241 / 60 of 181 / 0 of 414 / 0 of 98 |  |
| **FAIL** | 5c.firstContacts.low | First contacts that are a ground bounce, tiers 1 and 2 at the contact | 105 cases of 333 | 0 cases |
| **FAIL** | 5c.mix.slam.tier | Slam share of launches at tiers 3-4, at least the share at tiers 1-2, by the tier at contact (2026-12-02, §7 item 7) | tiers 3-4 21.9% (n=192) against tiers 1-2 26.1% (n=111) | tiers 3-4 at least tiers 1-2 |
| INFO | 5c.mix.byTier | By tier 1 / 2 / 3 / 4: slam share of launches; halted share of ground endings | 28.1%; 70.4% / 24.1%; 72.3% / 24.8%; 63.6% / 14.5%; 71.1% |  |
| PASS | 5c.firstContacts.end | Journeys that end neither dug in nor stopped (the 4 s or 8-contact bound) | 0 cases of 824 | 0 cases |
| INFO | 5c.firstContacts.mix.t1 | First ground contacts at tier 1: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 53%, bounce 34%, slam 13%, stop 0% (n=193) |  |
| INFO | 5c.firstContacts.mix.t2 | First ground contacts at tier 2: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 60%, bounce 29%, slam 11%, stop 0% (n=140) |  |
| INFO | 5c.firstContacts.mix.t3 | First ground contacts at tier 3: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 50%, bounce 33%, slam 17%, stop 0% (n=252) |  |
| INFO | 5c.firstContacts.mix.t4 | First ground contacts at tier 4: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 56%, bounce 18%, slam 26%, stop 0% (n=50) |  |
| PASS | 5c.mix.water | How launches end: water (skim or splash first; 2 to 10%, re-based at §21) (per launch) | 6.3% [3.6%, 8.9%] | 2.0% to 10.0% |
| PASS | 5c.mix.brunt | How launches end: brunt (a building first, launches that end in a building; 4 to 15%, was 4 to 10% until 2026-10-17) (per launch) | 11.6% [7.9%, 15.2%] | 4.0% to 15.0% |
| INFO | 5c.other | Planner launches with no contact and not caught (KO, the cap, launched again first), share of launches | 2.0% |  |
| INFO | 5c.stop | Planner launches that landed at a stop (a contact under 350, no skid or tumble), share of launches | 0.0% |  |
| INFO | 5c.all | Landing mix over every launch event, beam and finisher launches included (not banded) | slide 59.7%, slam 18.3%, caught 3.6%, bounce 0.0%, water 9.0%, brunt 3.7%, none 3.7% |  |
| PASS | 5c.lip | Flights off a crater lip a minute, seen (in the air at least 10 ticks; 0.4 to 2.5, the floor was 0.5 until 2026-10-17) | 0.48 | 0.40 to 2.50 |
| **FAIL** | 5c.terrain | Flights off any terrain a minute, seen (lips, crests, cliffs, heaps; 1.5 to 5) | 0.61 | 1.50 to 5.00 |
| PASS | 5c.capped | Journeys that reach the 4 s or 8-contact bound (at most 8%) | 0.0% | at most 8.0% |
| PASS | 5c.long | Journeys longer than 4,000 units (at most 20%; Camera chase rule covers them) | 0.0% | at most 20.0% |
| PASS | 5c.bounces | Bounces per bounced journey, any surface, mean (1.0 to 1.3; re-set 2026-12-02, wave1-balance-read §7 item 7) | 1.10 | 1.00 to 1.30 |
| **FAIL** | 5c.tumble | Halted journeys with a tumble that is seen (tumble_end of 18 ticks or more; 30 to 60%) | 63.3% [55.4%, 70.6%] | 30.0% to 60.0% |
| PENDING | 5c.tech | Early recoveries as a share of the chances, medium AI (20 to 40%) |  |  |
| INFO | 5c.detail | Slides: mean length and trench width; slams per match; water skims per match | 1214 units, 228.8 wide; 5.0 slams; 3.1 skims |  |
| PENDING | 5c.budget | Casualties from one slide at most 2% (tier 2 or below), 5% (tier 3), 10% (tier 4); 0 in open country; the planner declines launches over budget (hard tests) |  |  |
| INFO | 10.heavy.default | Heavies landed and heavy clashes won per minute of match, both fighters (default; Game Design's estimates about 6 and 1.5) | 4.08 and 0.00 |  |
| INFO | 15.str.t1 | Buildings levelled a minute at tier 1 (reported) | 3.7 |  |
| INFO | 15.str.t2 | Buildings levelled a minute at tier 2 (reported) | 8.5 |  |
| **FAIL** | 15.str.t3 | Buildings levelled a minute at tier 3 (5 to 25) | 27.50 | 5.00 to 25.00 |
| PASS | 15.str.t4 | Buildings levelled a minute at tier 4 (15 to 50) | 33.90 | 15.00 to 50.00 |
| **FAIL** | 15.places.low | Buildings fallen at tiers 1 and 2 in the hardest-hit settlement of each match: median 15% or less, none over 30% (settlements of 10 buildings or more) | median 14.9%, highest 60.6%; 17 of 60 matches over 30% | median at most 15%, none over 30% |
| INFO | 15.places.high | The same share at tier 3 / tier 4 (reported) | 6.4% / 1.5% |  |
| INFO | 10.launches.perMatch | Launches a match, the AI against itself, with the match median, the 10th percentile and the civilians lost beside it (6 to 12; the top is 14 if all three hold) | 5.0 a match; median 265 s, 10th percentile 209 s, civilians lost 0.0% |  |
| **FAIL** | 11.blast | Blasts as a share of match damage (10 to 25%, provisional) | 5.9% [5.6%, 6.1%] | 10.0% to 25.0% |
| PASS | 11.signature | Signatures (beams) as a share of match damage (at most 30%, provisional) | 10.2% [9.2%, 11.2%] | at most 30.0% |
| PASS | 10.reach | Damaging melee strikes within 68 units of horizontal reach (hard test, 100%) | 0 of 74584 strikes beyond 68 units; longest 67.4 | 100% within 68 |
| PASS | 10.reach.height | A height difference beyond 68 units only on sloped ground (hard test) | 1 strikes with more than 68 units of height difference, 0 of them on flat ground; largest 300.1; left out by rule: 59 grapple throws, 14 flight strikes over or under | none on flat ground (slope at most 0.15, no ground step between the two) |
| PASS | 6.time.default | No biome holds more than 40% of fight time (default): largest is forest | 35.5% | at most 40.0% |
| **FAIL** | 6.time.floor | Every biome holds at least half its planet share or 3% of fight time, whichever is lower (default arm) | ocean 12.1%, village 0.0%, plains 32.7%, city 0.0%, forest 35.5%, desert 10.3%, mountains 9.4% | see rule |
| PASS | 6.variant.cap | No beam variant above 40% of beams: largest is FIRESTORM | 35.6% | at most 40.0% |
| **FAIL** | 6.variant.floor | Every beam variant at least 3% of beams (one planet; FIELD SCAR at least 2%, §21) | HORIZON CLEAVE 12.8%, BOULEVARD RAZE 0.0%, FIRESTORM 35.6%, RIDGE BORE 12.6%, GLASS TRENCH 8.1%, FIELD SCAR 30.8% | at least 3.0% each (SCAR 2.0%) |
| PENDING | 6.planets | Location and variant bands over a fixed set of at least 20 seeded planets |  |  |
| INFO | 7.parry | Parries per 100 melee exchanges | retired |  |
| PASS | 7.pb.perMin.medium | Perfect blocks a minute, medium AI (1 to 4; Game Design, melee-press-feel 9f; sixth round: easy 0.5 to 2.5, hard 2 to 6.5) | 1.89 | 1.00 to 4.00 |
| INFO | 7.pb.medium | Perfect blocks per 100 melee exchanges, medium AI (the old basis, reported; 5 to 15 before the brawl) | 50.15 |  |
| INFO | 7.pb.perblow | Perfect blocks per 100 blows thrown in brawls (the brawl basis; proposed band to be set by Game Design) | 0.65 |  |
| INFO | 10.brawl.perMin | Brawls a minute, blows a minute, closes a minute (flurry staggers), heavy staggers a minute, trade breaks a minute | 3.8, 292.3, 1.5, 3.0, 1.7 |  |
| INFO | 10.brawl.len | Median brawl length and blows (B5: 6 to 12 s and 10 blows or more; the share of fight time in a brawl 45 to 60%) | 5.8 s and 57 blows; 50.1% of fight time |  |
| **FAIL** | 10.brawl.share | Share of fight time in a brawl, the AI against itself (30 to 50%; until the zip the demo target is 25%) | 50.1% | 30.0% to 50.0% |
| INFO | 10.brawl.ends | How brawls end, as shares of brawls (the basis for "knock-backs" and "continues": a brawl continues until it ends; the 25 to 35% and 40 to 50% bands read against launch decisions) | signature 49.8%, launch 16.3%, double 9.3%, break 7.1%, flight 5.7%, beam 5.5%, knockback 3.8%, idle 2.7% |  |
| INFO | 10.partings.byKind | Partings a match, by kind: launch, knock-back, throw, shove, double hit (reported until C2b) | launch 2.72, knockback 0.63, throw 0.00, shove 0.00, double 1.55 |  |
| PENDING | fs.clean.medium | Flight strikes whose blow lands clean (35 to 55%), medium |  |  |
| PENDING | fs.clean.hard | Flight strikes whose blow lands clean (35 to 55%), hard |  |  |
| INFO | fs.clean.easy | Flight strikes whose blow lands clean (35 to 55%): Easy, reported only | 62.7% |  |
| PENDING | fs.countered.medium | Flight strikes countered (10 to 25%), medium |  |  |
| PENDING | fs.countered.hard | Flight strikes countered (10 to 25%), hard |  |  |
| INFO | fs.countered.easy | Flight strikes countered (10 to 25%): Easy, reported only | 1.2% |  |
| INFO | fs.caught.easy | Flight strikes that end with the striker caught (reported, no bar: a strike carries through blows that are not counters by design): Easy, reported only | 0.0% |  |
| INFO | fs.reported | Flight strikes reported: blocked, missed, stopped by a shot, outrun, and every end | blocked 10.2%, missed 12.0%, stopped by a shot 13.3%, outrun 3.0%; ends {"shot":10,"done":117,"missed":20,"countered":2,"outrun":5,"stopped":12} |  |
| INFO | fs.perMin | Flight strikes a minute, by button and path | 0.61 a minute (x 88, y 56, b 22; under 42, parting 36, zip 31, over 29, line 28) |  |
| PASS | fs.price | A flight strike costs a price inside its table range: the button's ki plus 0 to 10 by distance, times 1.5 a chain link (hard test) | 0 of 166 | X 10-20, Y 15-25, B 20-30, x1.5 a link |
| PASS | fs.tell | A flight strike's tell is the table's ticks, or on a chain link half of it, 4 at least (hard test) | 0 of 166 | X 6, Y 10, B 14 |
| PASS | fs.reach | The planned ticks in reach before and after the blow are the path's (hard test) | 0 of 166 | line and arcs 1 and 1; zip and parting X 4 and 6, Y and B 12 and 10 |
| PASS | fs.travel | The planned way in is never under max(4, ceil(bh / 3)) ticks for the distance at the press (hard test; creative rulebook) | 0 of 95 | at least max(4, ceil(bh / 3)) |
| INFO | fs.speed | Flight strikes with a tick over 3 body heights of real travel (reported; with Animation, creative rulebook) | 1 of 166; the fastest tick 3.01 bh |  |
| INFO | fs.kiShare | Ki spent on flight strikes, as a share of all ki spent (no bar of its own: if 10.energy.share is under 5% and this is over 30%, the flight strike's price goes up first, Encounter) | 3.9% |  |
| **FAIL** | fs.cut | No flight strike is paid for and stopped within 2 ticks (hard test) | 1 of 166, first: y under link 1 after 1 tick, seed 12 | none |
| PASS | fs.exit | No finished flight strike leaves his middle inside a building at his own depth, and no exit point is over 12.5 bh from the rival (hard test; the strict test, Game Design and Encounter 2026-12-03) | 0 of 117 | never inside, at most 12.5 bh |
| PASS | fs.brawl | No brawl is announced during a flight strike unless the striker is caught or countered (hard test) | 0 over 166 | never |
| INFO | fs.drops | The dropped state: drop_start, drop_land and drop_end (reported; every start should land and end, apart from a KO in the air) | 0 starts, 0 lands, 0 ends |  |
| INFO | double.perMatch | Double hits a match, the AI against itself (reported; the band 0.5 to 2 is for a presser against the medium AI: the double.presser rows) | 1.55 |  |
| INFO | double.matchesWith | Matches with at least one double hit, the AI against itself (reported) | 81.7% (49 of 60) |  |
| PASS | double.max | Never more than 4 double hits in one match (hard test) | the most in one match is 4 | at most 4 |
| PASS | double.cue | Every double_hit cue ends its brawl with the text double, and every double end follows a cue (hard test; a KO in the 8 ticks between may cost one) | 93 cues, 93 double ends | equal (within 2%) |
| PASS | double.trade240 | Every double hit comes from a trade level for 240 ticks (hard test: the cue's dur, the trade's length, is 240 to 244) | 93 of 93 at 240 to 244 | 240 to 244 |
| PASS | double.both | Both fighters are hit by a double hit (hard test) | 93 of 93 hit both | both take damage on the landing tick |
| INFO | double.after | The double hit: damage to each and the separation 30 ticks after the landing (reported; the rule: 4 brawl lights each, thrown back 6 bh each way, so about 12 bh apart from the centre) | 37.5 and 37.1 damage; apart 0.8 bh at the throw, 8.1 bh after 30 ticks |  |
| INFO | 7.pb.byStrength | Perfect blocks per 100 blows by strength (reported; held as bands after the first three-strength baseline: lights 0.5 to 1.5, mediums 2 to 6, heavies 6 to 15 at medium) | no perfect block carries its strength on this build (the stagger source) |  |
| PASS | 10.energy.share | Energy attacks (shots, beams and streams, bolt and blast blows) as a share of all attacks, flight strikes among them (at least 5%) | 7.5% | at least 5.0% |
| **FAIL** | 10.windup.perMin | The AI winds up or charges a medium or a heavy, a minute of brawl, per fighter (4 to 10; an AI-against-AI match has two fighters, so the total is counted twice: 7.9 in all) | 3.96 | 4.00 to 10.00 |
| PASS | 7.chain | Chains per 100 melee exchanges (10 to 30, agency pass 14; strings now come from the presses) | 22.97 | 10.00 to 30.00 |
| PASS | 7.slip | Pursuit slip rate (escape gamble) | 44.2% [37.5%, 51.2%] | 35.0% to 65.0% |
| PASS | 7.beamEscape | Beam escape rate against an ESCAPE defender | 40.0% [30.7%, 50.1%] | 20.0% to 50.0% |
| PENDING | 7.probe | Fixed-stance round robin: no forced stance above 55%, each stance below 45% against some other |  |  |
| INFO | 8.hides | Hides and ambushes | retired |  |
| PENDING | 8.sigs | Signatures fired per match (2 to 4, median 3) | today 13.0 (median) | 2 to 4 |
| **FAIL** | 8.clash | Beam clashes: share of signatures fired that end in a CLASH (30 to 60%; re-based at G0) | 20.1% [17.4%, 22.8%] | 30.0% to 60.0% |
| PASS | 8.lock.max.all | No lock break longer than 4 s, all arms (hard test) | longest 4.02 s (default seed 14 from 202.1 s); 0 over 4 s of 66 | at most 4 s |
| PASS | 8.lock.perMatch | Lock breaks per match (1 to 4) | 1.10 | 1.00 to 4.00 |
| **FAIL** | 8.lock.median | Median lock-break length (2 to 3 s) | 0.9 s | 2.0 s to 3.0 s |
| PASS | 8.lock.max | No lock break longer than 4 s (hard test) | longest 4.02 s over 66 breaks | at most 4 s |
| PASS | 8.lock.gap | Never within 6 s of the same fighters last one (hard test) | shortest gap 6.88 s over 19 | at least 6 s |
| INFO | 8.lock.attempts | Attacks refused for lost lock (lock_lost) per match | 3.03 |  |
| PASS | 8.brink2ko | Brink to KO, median (45 to 90 s) | 61.3 s | 45.0 s to 90.0 s |
| **FAIL** | 8.firstBrink | First brink, median (4:30 to 7:00) | 196.8 s | 270.0 s to 420.0 s |
| **FAIL** | 8.survival | Finisher survival rate (25 to 40%) | 31.0% [22.3%, 41.4%] | 25.0% to 40.0% |
| PASS | 8.rallies | Rallies per match (0.3 to 0.7) | 0.40 | 0.30 to 0.70 |
| **FAIL** | 8.regionBreaks | Region breaks per match (1.5 to 2.5) | 2.55 | 1.50 to 2.50 |
| **FAIL** | 8.limbBreaks | Limb breaks per match (0.3 to 0.5) | 0.27 | 0.30 to 0.50 |
| PASS | 8.limbArms | Arms share of limb breaks (35 to 65%; legs is the rest) | 50.0% | 35.0% to 65.0% |
| PASS | 8.breath | Second breath: battered wear recovered through it, as a share of all battered wear taken (at most 25%) | 4.2% | at most 25.0% |
| INFO | k.rate | Damage per minute to the loser (input to the k retune: k_new = k_old x rate before / rate after) | 2148.2 |  |
| PENDING | 8.blitz | Blitz rate: 2 to 6 a minute in Tense and Frenzied acts |  |  |
| PENDING | 8.comebacks | Comebacks 15 to 35% of matches; lead changes median at least 2 |  |  |
| **FAIL** | mood.calm | Mood: Calm share of match time (20 to 40%, re-based for the brawl, spec-wounds §9) | 45.4% | 20.0% to 40.0% |
| PASS | mood.tense | Mood: Tense share of match time (40 to 65%, re-based for the brawl, spec-wounds §9) | 48.2% | 40.0% to 65.0% |
| PASS | mood.frenzied | Mood: Frenzied share of match time (5 to 20%) | 6.4% | 5.0% to 20.0% |
| PASS | mood.calmAct1 | Calm share of act 1 (at least 60%) | 92.6% | at least 60.0% |
| PASS | mood.frenziedAct4 | Frenzied share of act 4, the climax (at least 15%) | 18.9% | at least 15.0% |
| PASS | mood.act2 | Act 2 starts at, median (1:30 to 2:30) | 93.7 s | 90.0 s to 150.0 s |
| **FAIL** | mood.act3 | Act 3 starts at, median (2:30 to 4:00) | 142.5 s | 150.0 s to 240.0 s |
| INFO | mood.act4 | Act 4 starts at, median (reported: the brink itself raises the act, Game Design 2026-12-03; the old band was 4:30 to 5:45) | 194.6 s |  |
| PASS | mood.brinkAct4 | The brink plays in act 4: at the tick of the first brink the act is 4 (every match with a brink, by rule; Game Design 2026-12-03) | 60 of 60 matches with a brink | all of them |
| PASS | style.entries | Style label entries per fighter per match, median (at most 3; AI play) | 1.00 | at most 3.00 |
| PASS | style.events | Style label events per fighter per match, entries and endings, median (at most 5) | 1.00 | at most 5.00 |
| PASS | style.shortest | Shortest label held (at least 12 s; a label cut off by the KO is not counted) | 30.0 s | at least 12.0 s |
| PASS | style.unlabelled | Unlabelled share of match time, mean (at most 40%) | 18.2% | at most 40.0% |
| **FAIL** | 10.exPerMin | Exchanges started per minute (15 to 28, agency pass 14) | 6.82 | 15.00 to 28.00 |
| INFO | 10.exLen | Exchange length, request to release, median | retired |  |
| INFO | 10.gap | Breathing room, release to the next request, median | retired |  |
| PASS | 10.gap10 | Matches with no gap over 10 s (a gap: no strike, blast, charge or taunt from either fighter) | 100.0% [94.0%, 100.0%] | at least 95.0% |
| **FAIL** | 10.end.launch | Exchanges that end in a launch, of those that reach a launch decision (18 to 30%, agency pass 14) | 34.7% [31.2%, 38.1%] | 18.0% to 30.0% |
| INFO | 10.end.knockback | Exchanges that end in a knock-back, of those that reach a launch decision (RETIRED in the sixth round: a brawl has no launch decision for each exchange; it belonged to the planned exchange) | 8.5% |  |
| PENDING | 10.end.separating | Launches as a share of the partings (the brawls that end with the two parted: a launch, a knock-back, a throw, a shove or a double hit; 25 to 40%, the figure from Orb) |  |  |
| **FAIL** | 10.end.continue | Exchanges after which the brawl continues (STAY), of those that reach a launch decision (40 to 50%) | 56.9% [53.1%, 60.6%] | 40.0% to 50.0% |
| INFO | 10.end.split | Melee exchanges: reach a launch decision / of those launch, knock-back, stay | 39.3% reach one; 34.7% / 8.5% / 56.9% |  |
| INFO | 10.launchShare | Launches as a share of exchanges, planner launches over all exchanges (old row, band 40 to 65% retired by agency pass section 3) | 16.4% |  |
| **FAIL** | 10.longHaul | Launches with at least 9,000 units of horizontal travel (1,500 x the launch traversal factor), of the launches that do not end in a building | 5.7% | at least 30.0% |
| PENDING | flip.perMin | Recoil flips a minute, both fighters (2 to 6) |  |  |
| PENDING | flip.counter | Counter-rush follow-ups after a flip |  |  |
| PENDING | chase.perMatch | The chases of a launch the AI threw, a match, AI against AI (1 to 4) |  |  |
| PENDING | chase.catch | Of the chases of the AI, the share that catch the body (at least 60%) |  |  |
| PENDING | wallkick.perMatch | Wall kicks a match in AI play (0.2 to 2 from a city start; watched from the default start) |  |  |
| PENDING | campaign.episode | An episode's length, median (40 to 50 minutes) |  |  |
| PENDING | campaign.places | A column's places from the pair, each way, on a Half ring (322 to 806 columns; columns 1 to 4, the climax may lie farther) |  |  |
| PENDING | campaign.turns | Columns 1 to 4 that turn the ring (40 to 60%; raise minGain first, then lower turn.bonus: rulings-2026-10-26 item 5) |  |  |
| PENDING | campaign.partner | Stages won with a partner who joined mid-stage (read only, to tune x1.6) |  |  |
| PENDING | campaign.rescues | Rescues won (30 to 60%) |  |  |
| PENDING | campaign.rematches | Rematches won after Previously on (50 to 75%: the lesson should help, not decide) |  |  |
| PENDING | campaign.templates | Templates repeated inside one episode (none); inside an arc at most 3 |  |  |
| PENDING | rally.dazes | Dazes a match, AI against AI (2 to 8) |  |  |
| PENDING | rally.perMatch | Rallies a match (3 to 10) |  |  |
| PENDING | rally.links | Links a rally, median (2 to 4); a rally's links are their own row, and the full-launch row counts a rally once, by its opening send (rulings-2026-10-26 item 11) |  |  |
| PENDING | rally.repeat | Two links of one kind in a row, of the links (at most 25%) |  |  |
| PENDING | rally.autotech | Rallies ended by repetition, the tech by itself (at most 20%) |  |  |
| PENDING | rally.turns | Rallies that turn at least once (15 to 40%; 10 to 40% for AI v AI only if links and turns still conflict, rulings-2026-10-26 item 9) |  |  |
| PENDING | rally.time | Rally time, of match time (at most 25%) |  |  |
| PENDING | rally.sells | Sells a daze (reported) |  |  |
| PENDING | design.L16.ai | Full launches a match, the AI against itself (power 0.8 or more at the send, after freshness; 6 to 12) |  |  |
| PASS | 10.newBiome | Launches that land in a different biome | 38.1% | at least 25.0% |
| PASS | 10.underwater | Fight time underwater (both fighters) | 0.5% | at most 10.0% |
| PENDING | 10.rest | Strike spacing, wind-up width, hit-stop floors, gap-close flight |  |  |
| PASS | 11.bleed | Low-tier bleed with every living-destruction source included (same measure as §4) | 0.00 | at most 4.00 |
| PENDING | 11.fires | Spreading fires: 0.5 to 3 in matches with 5% of fight time in forest or villages |  |  |
| PENDING | 11.forest | Forest burnt at the end among tier-3 matches: 15 to 60% of trees |  |  |
| PENDING | 11.clouds | Cover-capable clouds 3 to 10 |  |  |
| PENDING | 11.slides | Real slides 0.5 to 2; at most 1 peak collapse |  |  |
| PENDING | 11.quakes | Quakes in 30 to 70% of tier-4 matches, at most 2; rifts at most 1 |  |  |
| PENDING | 11.lava | Lava events 1 to 3 in tier-4 matches |  |  |
| PENDING | 11.wear | Hazard share of all wear at most 15% |  |  |
| PENDING | arena.turns.max | The arena calm turn: at most 4 a match, 60 s apart (hard) |  |  |
| PENDING | stick.balance | Hand-to-hand balance with stick strikes on: the Protagonist win rate within 3 points of the default arm, same seeds |  |  |
| PENDING | stick.claw | Zero claw advantage with stick strikes on (the Controls claw-bot gate, strike_gate_test.gd: a hard test in the gate own run) |  |  |
| PASS | swing.share | Swings: share of fight time spent swinging (3 to 8%; Game Design 2026-11-02, it was 10 to 15%) | 5.7% [5.3%, 6.2%] | 3.0% to 8.5% |
| **FAIL** | swing.big | Big swings a match, mean (6 to 12) | 4.22 | 6.00 to 12.00 |
| **FAIL** | swing.jolts | Jolts a match, mean (20 to 40, section 10) | 12.93 | 20.00 to 40.00 |
| INFO | swing.batch.shares | Batch shares of the big swings: by cause, and by 30 degree band of size (reported) | brawl 46%, chase 31%, form 20%, launch 3% / 0-30 deg 45%, 30-60 deg 42%, 60-90 deg 10%, 90-120 deg 3%, 120-150 deg 1% |  |
| PASS | swing.batch.launch | Batch cap: launch swings at most 50% of the big swings | 3.2% [1.1, 5.3] | at most 50% |
| **FAIL** | swing.batch.other | Batch cap: any other cause at most 40% of the big swings | brawl 46.2% [40.6, 51.8] | at most 40% |
| PASS | swing.batch.size | Batch cap: no 30 degree band of size over half of the big swings | 0-30 deg 44.7% [38.5, 50.9] | at most 50% |
| PENDING | swing.causes3 | Matches with at least three causes among the big swings (matches with at least 6; "most", so over 50%) |  |  |
| PENDING | swing.biomes | Biomes seen in a match, swings on against the same seeds with swings off (clearly above: at least +1 with the interval above 0) |  |  |
| INFO | swing.gap.min | The shortest gap between two swings, a match (reported) | median 1.8 s, shortest 0.2 s |  |
| PENDING | swing.toll.assoc | No positive association between the civilian toll and a match's big swing count or swing time (RL-215) |  |  |
| PENDING | swing.civless | A run with the civilians removed swings the same number of times, within one (RL-215) |  |  |
| PENDING | nudge.turn.place | The nudge never turns over 6 degrees for one place (hard, section 13) |  |  |
| PENDING | nudge.turn.10s | The nudge never turns over 10 degrees in any 10 s (hard, section 13) |  |  |
| PENDING | nudge.rate | The nudge's rate is never over 3 degrees a second (hard, section 13) |  |  |
| PENDING | nudge.lines | Nudge voice lines a match (about 2 to 5, a soft count) |  |  |
| PENDING | nudge.toll.assoc | No positive association between the civilian toll and the nudge's strength or frequency (RL-216) |  |  |
| PENDING | hunger.toll.assoc | No association between the civilian toll and the Cyborg's Hunger (RL-217) |  |  |
| **FAIL** | clean.near | Time near a building: the pair midpoint with a standing structure within 1,500 units, sampled twice a second (20 to 35%; QA's definition of "near") | 40.95 | 20.00 to 35.00 |
| **FAIL** | clean.sends | Sends into a building a match (landings that end on a building; 4 to 8 from a start in town, QA does not restrict the start) | 0.58 | 3.00 to 6.00 |
| PASS | clean.visited | Places visited a match (first ring and far alike; a fighter within 1,500 units of one of its buildings as it fell; 2 to 4) | 2.15 | 2.00 to 4.00 |
| PENDING | clean.felled | Buildings felled with swings on, against swings off (at least two thirds); needs an arm "swingsoff" |  |  |
| PASS | clean.sea | The open sea's share of fight time (at most 25%) | 12.14 | at most 25.00 |
| INFO | clean.broken | Buildings broken a minute (reported, whole fight; the in-frame read is Camera's) | 14.44 |  |
| INFO | clean.craters | Craters made a minute (reported, whole fight; the in-frame read is Camera's) | 3.61 |  |
