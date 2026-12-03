| Status | Id | Measure | Value | Band |
| :--- | :--- | :--- | :--- | :--- |
| PENDING | 1.protagonist | Protagonist win rate over both slots |  |  |
| PENDING | 1.mirror-villain | mirror-villain slot and spawn effects |  |  |
| PENDING | 1.mirror-hero | mirror-hero slot and spawn effects |  |  |
| PASS | 2.len.median | Match length median (game, 1v1) | 470.7 s | 360.0 s to 480.0 s |
| PASS | 2.len.p10 | Match length, 10th percentile | 401.9 s | at least 300.0 s |
| PASS | 2.len.p90 | Match length, 90th percentile | 526.8 s | at most 660.0 s |
| **FAIL** | 2.timeouts | Timeouts at the 900 s cap | 0.0% [-0.0%, 6.0%] | at most 1.0% |
| PASS | 3.tier3 | A fighter reaches tier 3 before the KO | 100.0% [94.0%, 100.0%] | at least 70.0% |
| PASS | 3.tier4 | A fighter reaches tier 4 before the KO | 90.0% [79.9%, 95.3%] | at least 60.0% |
| PENDING | 3.transform | First transformation timing; the last 60 s has a clash or finisher |  |  |
| INFO | 4.civ.mean | Civilians lost at the KO, mean share of ALL the people on the planet (whole ring: information only, RL-244) | 0.00% |  |
| PENDING | 4.civ.reached | Civilians lost, share of the people in the places the fight reached (12 to 30%; RL-245) |  |  |
| PASS | 4.civ.worst | Worst pairing's mean civilians lost (default) | 0.00 | at most 55.00 |
| PASS | 4.civ90.default | Matches losing 90% or more of civilians (default) | 0.0% [-0.0%, 6.0%] | at most 10.0% |
| PASS | 4.bleed | Low-tier bleed: civilians lost per minute while both fighters are at tier 2 or below, % of population (default arm) | 0.00 | at most 4.00 |
| **FAIL** | 4.struct.row1 | Structures lost at the KO, mean share of row-1 (front-row) structures | 2.36 | 25.00 to 50.00 |
| INFO | 4.struct.all | Structures lost, all rows (watch metric, not a gate; §21 band 15 to 40%) | 2.6% |  |
| INFO | 4.struct.row1 | Structures lost, row 1 | 2.4% |  |
| INFO | 4.struct.row2 | Structures lost, row 2 | 2.7% |  |
| INFO | 4.struct.row3 | Structures lost, row 3 | 2.8% |  |
| INFO | 4.struct.wrecked | Structures wrecked at the KO (stage 3 or 4), all rows, mean share (default arm) | 3.9% |  |
| INFO | 4.struct.wrecked.row1 | Structures wrecked at the KO, row 1 | 3.6% |  |
| INFO | 4.struct.wrecked.row2 | Structures wrecked at the KO, row 2 | 4.1% |  |
| INFO | 4.struct.wrecked.row3 | Structures wrecked at the KO, row 3 | 4.0% |  |
| PENDING | 4.cyborg | Civilians left at 4:00: at least 25% alive in at least 80% of matches |  |  |
| INFO | 4b.rolling | Matches with a 60 s window over the tier budget (2%, 4%, 8%, 15%): what the ramp will have to change (default arm) | 0.0% |  |
| INFO | 4b.ceiling | Matches over the cumulative ceiling (10%, 30%, 60%, 90% by highest tier so far) (default arm) | 0.0% |  |
| INFO | 4b.split | Per-tier split of casualties by the higher tier when they happened (default arm) | tier 1 NaN%, tier 2 NaN%, tier 3 NaN%, tier 4 NaN% |  |
| PASS | 5.cap.default | No launch type above 45% (default): largest is SMASH ACROSS | 20.2% [16.1%, 24.4%] | at most 45.0% |
| PASS | 5.cap.default.upper | Largest launch type's clustered upper bound at most 47% (default) | 24.4% | at most 47.0% |
| PASS | 5.floor | At least 4 launch types at or above 5% (default arm) | 5.00 | at least 4.00 |
| PASS | 5b.share | Share of all planner launches that are building brunts (4 to 15%; was 4 to 10% until 2026-10-17, buildings.md section 4) | 11.9% [8.4%, 15.4%] | 4.0% to 15.0% |
| **FAIL** | 5b.perMin | Brunts per minute (0.3 to 1.0, game-scale band; re-based at M1b) | 0.09 | 0.30 to 1.00 |
| INFO | 5b.mirrors | Villain and hero mirror brunt rows | retired |  |
| INFO | 5b.reach | Launches that pick a building, out of those with a building candidate in reach, pooled (the 35 to 60% band is RETIRED: buildings.md section 3, 0c677f0c) | 78.4% |  |
| **FAIL** | 5b.reach.care0 | A building in reach is taken by a fighter whose care is 0 or less (at least 80%: "preferred" means taken; buildings.md section 4) | 78.4% [65.4%, 87.5%] | 80.0% to 100.0% |
| PENDING | 5b.reach.cares | A building in reach is taken by a fighter who cares, while people are inside (under 35%) |  |  |
| **FAIL** | 5b.propSmash | PROP SMASH is picked when it is offered (5 to 30%; Game Design, Encounter's count) | 50.0% [27.7%, 72.3%] | 5.0% to 30.0% |
| PENDING | 5b.chains | Chains among brunts, chain lengths, the per-tier casualty budget for one chain (hard test), the launcher tier cap (hard test) |  |  |
| PASS | 5c.mix.halted: | How launches end: halted: of the journeys that end on the ground (halt, wall or slam), the journey ends skidding or tumbling to a stop, with or without bounces first (40 to 65%; re-set 2026-12-02, wave1-balance-read §7 item 7) (per launch) | 60.2% [54.4%, 66.0%] | 40.0% to 65.0% |
| **FAIL** | 5c.mix.against | How launches end: against a wall (a slope steeper than 0.8; 5 to 15%) (per launch) | 1.2% [0.1%, 2.3%] | 5.0% to 15.0% |
| **FAIL** | 5c.mix.slam: | How launches end: slam: the journey ends in a crater (8 to 18%) (per launch) | 28.0% [23.1%, 32.8%] | 8.0% to 18.0% |
| **FAIL** | 5c.mix.caught | How launches end: caught in the air (the follow-up before the journey ends; 15 to 30%) (per launch) | 8.0% [4.6%, 11.5%] | 15.0% to 30.0% |
| INFO | 5c.haltOfGround | Halted as a share of journeys that end on the ground (halt, wall or slam; the old at-least-55% row is superseded by the re-based 40 to 60% row above, 2026-10-17) | 60.2% |  |
| PASS | 5c.largest | Halted is the largest class (balance-targets 20) | halt 44.0%, wall 1.2%, slam 28.0%, caught 8.0%, water 5.4%, brunt 9.8% | halted largest |
| PASS | 5c.bounced | Launches at tiers 3 and 4 with at least one bounce (20 to 40%; re-set 2026-12-02, wave1-balance-read §7 item 7) | 26.9% [19.7%, 34.1%] | 20.0% to 40.0% |
| **FAIL** | 5c.bounces.cap | Launches with more ground bounces than settle's cap for the sender's tier at contact (0, 0, 1, 1 by tier) | 205 cases of 1067 | 0 cases |
| INFO | 5c.bounces.capByTier | The same, contact tier 1 / 2 / 3 / 4: over the cap of launches | 132 of 266 / 73 of 194 / 0 of 320 / 0 of 287 |  |
| **FAIL** | 5c.firstContacts.low | First contacts that are a ground bounce, tiers 1 and 2 at the contact | 176 cases of 345 | 0 cases |
| **FAIL** | 5c.mix.slam.tier | Slam share of launches at tiers 3-4, at least the share at tiers 1-2, by the tier at contact (2026-12-02, §7 item 7) | tiers 3-4 26.9% (n=182) against tiers 1-2 29.2% (n=154) | tiers 3-4 at least tiers 1-2 |
| INFO | 5c.mix.byTier | By tier 1 / 2 / 3 / 4: slam share of launches; halted share of ground endings | 31.9%; 64.6% / 25.4%; 68.0% / 29.7%; 53.8% / 23.5%; 53.1% |  |
| PASS | 5c.firstContacts.end | Journeys that end neither dug in nor stopped (the 4 s or 8-contact bound) | 0 cases of 942 | 0 cases |
| INFO | 5c.firstContacts.mix.t1 | First ground contacts at tier 1: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 33%, bounce 51%, slam 16%, stop 0% (n=218) |  |
| INFO | 5c.firstContacts.mix.t2 | First ground contacts at tier 2: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 35%, bounce 51%, slam 13%, stop 0% (n=127) |  |
| INFO | 5c.firstContacts.mix.t3 | First ground contacts at tier 3: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 42%, bounce 41%, slam 17%, stop 0% (n=187) |  |
| INFO | 5c.firstContacts.mix.t4 | First ground contacts at tier 4: skid or tumble / bounce / slam / stop (reported, no band) | skid or tumble 56%, bounce 26%, slam 18%, stop 0% (n=135) |  |
| PASS | 5c.mix.water | How launches end: water (skim or splash first; 2 to 10%, re-based at §21) (per launch) | 5.4% [2.4%, 8.3%] | 2.0% to 10.0% |
| PASS | 5c.mix.brunt | How launches end: brunt (a building first, launches that end in a building; 4 to 15%, was 4 to 10% until 2026-10-17) (per launch) | 9.8% [6.7%, 12.9%] | 4.0% to 15.0% |
| INFO | 5c.other | Planner launches with no contact and not caught (KO, the cap, launched again first), share of launches | 3.6% |  |
| INFO | 5c.stop | Planner launches that landed at a stop (a contact under 350, no skid or tumble), share of launches | 0.0% |  |
| INFO | 5c.all | Landing mix over every launch event, beam and finisher launches included (not banded) | slide 53.0%, slam 23.4%, caught 4.6%, bounce 0.0%, water 9.7%, brunt 3.1%, none 3.9% |  |
| **FAIL** | 5c.lip | Flights off a crater lip a minute, seen (in the air at least 10 ticks; 0.4 to 2.5, the floor was 0.5 until 2026-10-17) | 0.14 | 0.40 to 2.50 |
| **FAIL** | 5c.terrain | Flights off any terrain a minute, seen (lips, crests, cliffs, heaps; 1.5 to 5) | 0.22 | 1.50 to 5.00 |
| PASS | 5c.capped | Journeys that reach the 4 s or 8-contact bound (at most 8%) | 0.0% | at most 8.0% |
| PASS | 5c.long | Journeys longer than 4,000 units (at most 20%; Camera chase rule covers them) | 0.0% | at most 20.0% |
| PASS | 5c.bounces | Bounces per bounced journey, any surface, mean (1.0 to 1.3; re-set 2026-12-02, wave1-balance-read §7 item 7) | 1.04 | 1.00 to 1.30 |
| **FAIL** | 5c.tumble | Halted journeys with a tumble that is seen (tumble_end of 18 ticks or more; 30 to 60%) | 57.4% [49.0%, 65.4%] | 30.0% to 60.0% |
| PENDING | 5c.tech | Early recoveries as a share of the chances, medium AI (20 to 40%) |  |  |
| INFO | 5c.detail | Slides: mean length and trench width; slams per match; water skims per match | 1748 units, 237.9 wide; 8.0 slams; 2.9 skims |  |
| PENDING | 5c.budget | Casualties from one slide at most 2% (tier 2 or below), 5% (tier 3), 10% (tier 4); 0 in open country; the planner declines launches over budget (hard tests) |  |  |
| INFO | 10.heavy.default | Heavies landed and heavy clashes won per minute of match, both fighters (default; Game Design's estimates about 6 and 1.5) | 4.92 and 0.00 |  |
| PASS | 15.str.t1 | Structures levelled per minute at tier 1, % of all structures (at most 2%) | 0.05 | at most 2.00 |
| PASS | 15.str.t2 | Structures levelled per minute at tier 2, % of all structures (at most 4%) | 0.13 | at most 4.00 |
| **FAIL** | 15.str.t3 | Structures levelled per minute at tier 3, % of all structures (2 to 10%) | 0.40 | 2.00 to 10.00 |
| **FAIL** | 15.str.t4 | Structures levelled per minute at tier 4, % of all structures (6 to 20%) | 1.50 | 6.00 to 20.00 |
| INFO | 10.launches.perMatch | Launches a match, the AI against itself, with the match median, the 10th percentile and the civilians lost beside it (6 to 12; the top is 14 if all three hold) | 5.6 a match; median 471 s, 10th percentile 402 s, civilians lost 0.0% |  |
| **FAIL** | 11.blast | Blasts as a share of match damage (10 to 25%, provisional) | 6.5% [6.2%, 6.9%] | 10.0% to 25.0% |
| PASS | 11.signature | Signatures (beams) as a share of match damage (at most 30%, provisional) | 12.4% [11.6%, 13.1%] | at most 30.0% |
| PASS | 10.reach | Damaging melee strikes within 68 units of horizontal reach (hard test, 100%) | 0 of 68545 strikes beyond 68 units; longest 67.8 | 100% within 68 |
| **FAIL** | 10.reach.height | A height difference beyond 68 units only on sloped ground (hard test) | 569 strikes with more than 68 units of height difference, 277 of them on flat ground; largest 300.1 | none on flat ground (slope at most 0.15, no ground step between the two) |
| PASS | 6.time.default | No biome holds more than 40% of fight time (default): largest is plains | 26.1% | at most 40.0% |
| **FAIL** | 6.time.floor | Every biome holds at least half its planet share or 3% of fight time, whichever is lower (default arm) | ocean 21.7%, village 0.0%, plains 26.1%, city 0.0%, forest 25.8%, desert 15.6%, mountains 10.8% | see rule |
| PASS | 6.variant.cap | No beam variant above 40% of beams: largest is FIELD SCAR | 28.2% | at most 40.0% |
| **FAIL** | 6.variant.floor | Every beam variant at least 3% of beams (one planet; FIELD SCAR at least 2%, §21) | HORIZON CLEAVE 21.4%, BOULEVARD RAZE 0.0%, FIRESTORM 24.0%, RIDGE BORE 11.2%, GLASS TRENCH 15.2%, FIELD SCAR 28.2% | at least 3.0% each (SCAR 2.0%) |
| PENDING | 6.planets | Location and variant bands over a fixed set of at least 20 seeded planets |  |  |
| INFO | 7.parry | Parries per 100 melee exchanges | retired |  |
| PASS | 7.pb.perMin.medium | Perfect blocks a minute, medium AI (1 to 4; Game Design, melee-press-feel 9f; sixth round: easy 0.5 to 2.5, hard 2 to 6.5) | 1.60 | 1.00 to 4.00 |
| INFO | 7.pb.medium | Perfect blocks per 100 melee exchanges, medium AI (the old basis, reported; 5 to 15 before the brawl) | 32.11 |  |
| INFO | 7.pb.perblow | Perfect blocks per 100 blows thrown in brawls (the brawl basis; proposed band to be set by Game Design) | 1.04 |  |
| INFO | 10.brawl.perMin | Brawls a minute, blows a minute, closes a minute (flurry staggers), heavy staggers a minute, trade breaks a minute | 7.7, 154.2, 1.4, 1.0, 0.0 |  |
| INFO | 10.brawl.len | Median brawl length and blows (B5: 6 to 12 s and 10 blows or more; the share of fight time in a brawl 45 to 60%) | 2.4 s and 13 blows; 44.8% of fight time |  |
| PASS | 10.brawl.share | Share of fight time in a brawl, the AI against itself (30 to 50%; until the zip the demo target is 25%) | 44.8% | 30.0% to 50.0% |
| INFO | 10.brawl.ends | How brawls end, as shares of brawls (the basis for "knock-backs" and "continues": a brawl continues until it ends; the 25 to 35% and 40 to 50% bands read against launch decisions) | flight 75.2%, signature 14.5%, launch 4.3%, beam 2.1%, idle 1.7%, break 1.2%, knockback 1.1% |  |
| INFO | 10.partings.byKind | Partings a match, by kind: launch, knock-back, throw, shove, double hit (reported until C2b) | launch 2.55, knockback 0.65, throw 0.00, shove 0.00, double 0.00 |  |
| INFO | zip.perMin | Zips a minute, and by kind | 5.62 a minute (1633 strikes, 999 heavies over 2632) |  |
| **FAIL** | zip.clean | Zips whose blow lands clean, against an opponent who answers (35 to 55%) | 78.8% [77.2%, 80.4%] | 35.0% to 55.0% |
| **FAIL** | zip.countered | Zips countered by a tech or heavy strike (10 to 25%) | 2.3% [1.8%, 3.0%] | 10.0% to 25.0% |
| **FAIL** | zip.caught | Zips that end with the zipper caught (20 to 35%) | 0.0% [-0.0%, 0.1%] | 20.0% to 35.0% |
| **FAIL** | zip.kiShare | Ki spent on zips, as a share of all ki spent (at most 25%) | 50.7% | at most 25.0% |
| INFO | zip.reported | Zips reported: blocked, dodged (a zip that completed and did no damage), stopped by a shot, outrun, knocked down, and every end | blocked 8.3%, dodged 0.1%, stopped by a shot 2.6%, outrun 2.2%, down 0.0%; ends {"shot":12,"done":2275,"countered":61,"missed":169,"stopped":56,"outrun":59} |  |
| **FAIL** | zip.price | A zip costs exactly the table ki, paid at the press (hard test) | 2625 of 2632 off the table, first: light paid 12.71, seed 1 | strike 20, heavy 30 |
| PENDING | zip.price.kept | Every zip record keeps the price the director printed at its press, one that ended in its first tick included (harness test) | no zip in this set has a printed price (records made before the harness read the director line) | all of them |
| **FAIL** | zip.table | A zip tell is the table ticks and its whole length is in the table range for the default exit (hard test; the ticks in reach are the zip.reach row) | 2632 of 2632 off the table, first: light tell 6, whole 30, seed 1 | strike tell 6, whole 32 to 34; heavy tell 10, whole 52 to 54 (up to 12 more for a longer exit) |
| **FAIL** | zip.reach | The ticks in reach before and after the blow are exactly the table: strike 4 and 6 (8 before when held), heavy 12 and 10 (4 off a rushed tap, two at most) (hard test) | 1586 of 2632 planned off the table, first: heavy 1 before, 1 after, seed 1 | strike 4 and 6 (held 8 before); heavy 12 and 10 |
| **FAIL** | zip.travel | Travel is never under the floor, each way: at least max(4, ceil(distance in bh / 3)) ticks (Legal RL-076, a hard test) | 1 of 2632 under the floor, first: way in 4 ticks over 12.73 bh, way out -1 over -1 bh, seed 14 | at least max(4, ceil(bh / 3)) ticks |
| **FAIL** | zip.exit | No stick exit over 12.5 bh from the rival or inside the ground or a building; the home exit is exempt (hard test) | 254 of 1844 bad, first: far exit 1.5 bh, inside true, seed 1 | at most 12.5 bh, never inside |
| **FAIL** | zip.brawl | No brawl is announced during a zip unless the zipper is caught or countered (hard test) | 8 brawl_start cues during a zip with another text | never |
| INFO | zip.drops | The dropped state: drop_start, drop_land and drop_end (reported; every start should land and end, apart from a KO in the air) | 0 starts, 0 lands, 0 ends |  |
| PENDING | double | The double hit rows: a match rate, matches with one, never over 4, both hit, the aftermath |  |  |
| INFO | 7.pb.byStrength | Perfect blocks per 100 blows by strength (reported; held as bands after the first three-strength baseline: lights 0.5 to 1.5, mediums 2 to 6, heavies 6 to 15 at medium) | no perfect block carries its strength on this build (the stagger source) |  |
| **FAIL** | 10.energy.share | Energy blows as a share of the AI's brawl blows (5 to 15%) | 4.3% | 5.0% to 15.0% |
| PASS | 10.windup.perMin | The AI winds up or charges a medium or a heavy, a minute of brawl, per fighter (4 to 10; an AI-against-AI match has two fighters, so the total is counted twice: 8.3 in all) | 4.13 | 4.00 to 10.00 |
| PASS | 7.chain | Chains per 100 melee exchanges (10 to 30, agency pass 14; strings now come from the presses) | 22.53 | 10.00 to 30.00 |
| PASS | 7.slip | Pursuit slip rate (escape gamble) | 46.8% [41.9%, 51.7%] | 35.0% to 65.0% |
| PASS | 7.beamEscape | Beam escape rate against an ESCAPE defender | 32.4% [22.4%, 44.2%] | 20.0% to 50.0% |
| PENDING | 7.probe | Fixed-stance round robin: no forced stance above 55%, each stance below 45% against some other |  |  |
| INFO | 8.hides | Hides and ambushes | retired |  |
| PENDING | 8.sigs | Signatures fired per match (2 to 4, median 3) | today 15.5 (median) | 2 to 4 |
| **FAIL** | 8.clash | Beam clashes: share of signatures fired that end in a CLASH (30 to 60%; re-based at G0) | 18.4% [16.0%, 20.9%] | 30.0% to 60.0% |
| PASS | 8.lock.max.all | No lock break longer than 4 s, all arms (hard test) | longest 4.02 s (default seed 26 from 390.7 s); 0 over 4 s of 68 | at most 4 s |
| PASS | 8.lock.perMatch | Lock breaks per match (1 to 4) | 1.13 | 1.00 to 4.00 |
| **FAIL** | 8.lock.median | Median lock-break length (2 to 3 s) | 0.9 s | 2.0 s to 3.0 s |
| PASS | 8.lock.max | No lock break longer than 4 s (hard test) | longest 4.02 s over 68 breaks | at most 4 s |
| PASS | 8.lock.gap | Never within 6 s of the same fighters last one (hard test) | shortest gap 6.90 s over 22 | at least 6 s |
| INFO | 8.lock.attempts | Attacks refused for lost lock (lock_lost) per match | 2.45 |  |
| PASS | 8.brink2ko | Brink to KO, median (45 to 90 s) | 58.7 s | 45.0 s to 90.0 s |
| PASS | 8.firstBrink | First brink, median (4:30 to 7:00) | 409.5 s | 270.0 s to 420.0 s |
| **FAIL** | 8.survival | Finisher survival rate (25 to 40%) | 21.1% [13.4%, 31.5%] | 25.0% to 40.0% |
| **FAIL** | 8.rallies | Rallies per match (0.3 to 0.7) | 0.23 | 0.30 to 0.70 |
| PASS | 8.regionBreaks | Region breaks per match (1.5 to 2.5) | 2.35 | 1.50 to 2.50 |
| **FAIL** | 8.limbBreaks | Limb breaks per match (0.3 to 0.5) | 0.22 | 0.30 to 0.50 |
| **FAIL** | 8.limbArms | Arms share of limb breaks (35 to 65%; legs is the rest) | 23.1% | 35.0% to 65.0% |
| PASS | 8.breath | Second breath: battered wear recovered through it, as a share of all battered wear taken (at most 25%) | 4.3% | at most 25.0% |
| INFO | k.rate | Damage per minute to the loser (input to the k retune: k_new = k_old x rate before / rate after) | 1262.3 |  |
| PENDING | 8.blitz | Blitz rate: 2 to 6 a minute in Tense and Frenzied acts |  |  |
| PENDING | 8.comebacks | Comebacks 15 to 35% of matches; lead changes median at least 2 |  |  |
| **FAIL** | mood.calm | Mood: Calm share of match time (20 to 40%, re-based for the brawl, spec-wounds §9) | 60.2% | 20.0% to 40.0% |
| **FAIL** | mood.tense | Mood: Tense share of match time (40 to 65%, re-based for the brawl, spec-wounds §9) | 38.0% | 40.0% to 65.0% |
| **FAIL** | mood.frenzied | Mood: Frenzied share of match time (5 to 20%) | 1.8% | 5.0% to 20.0% |
| PASS | mood.calmAct1 | Calm share of act 1 (at least 60%) | 99.9% | at least 60.0% |
| **FAIL** | mood.frenziedAct4 | Frenzied share of act 4, the climax (at least 15%) | 11.6% | at least 15.0% |
| **FAIL** | mood.act2 | Act 2 starts at, median (1:30 to 2:30) | 157.5 s | 90.0 s to 150.0 s |
| **FAIL** | mood.act3 | Act 3 starts at, median (2:30 to 4:00) | 282.3 s | 150.0 s to 240.0 s |
| **FAIL** | mood.act4 | Act 4 starts at, median (4:30 to 5:45) | 402.6 s | 270.0 s to 345.0 s |
| **FAIL** | mood.act4beforeBrink | Act 4 arrives before the first brink (at least 80% of matches with a brink) | 33.3% [22.7%, 45.9%] | at least 80.0% |
| PASS | style.entries | Style label entries per fighter per match, median (at most 3; AI play) | 1.00 | at most 3.00 |
| PASS | style.events | Style label events per fighter per match, entries and endings, median (at most 5) | 1.00 | at most 5.00 |
| PASS | style.shortest | Shortest label held (at least 12 s; a label cut off by the KO is not counted) | 336.4 s | at least 12.0 s |
| PASS | style.unlabelled | Unlabelled share of match time, mean (at most 40%) | 10.3% | at most 40.0% |
| **FAIL** | 10.exPerMin | Exchanges started per minute (15 to 28, agency pass 14) | 7.00 | 15.00 to 28.00 |
| INFO | 10.exLen | Exchange length, request to release, median | retired |  |
| INFO | 10.gap | Breathing room, release to the next request, median | retired |  |
| **FAIL** | 10.gap10 | Matches with no gap over 10 s (a gap: no strike, blast, charge or taunt from either fighter) | 96.7% [88.6%, 99.1%] | at least 95.0% |
| PASS | 10.end.launch | Exchanges that end in a launch, of those that reach a launch decision (18 to 30%, agency pass 14) | 19.4% [17.3%, 21.5%] | 18.0% to 30.0% |
| INFO | 10.end.knockback | Exchanges that end in a knock-back, of those that reach a launch decision (RETIRED in the sixth round: a brawl has no launch decision for each exchange; it belonged to the planned exchange) | 6.3% |  |
| PENDING | 10.end.separating | Launches as a share of the partings (the brawls that end with the two parted: a launch, a knock-back, a throw, a shove or a double hit; 25 to 40%, the figure from Orb) |  |  |
| **FAIL** | 10.end.continue | Exchanges after which the brawl continues (STAY), of those that reach a launch decision (40 to 50%) | 74.3% [72.0%, 76.6%] | 40.0% to 50.0% |
| INFO | 10.end.split | Melee exchanges: reach a launch decision / of those launch, knock-back, stay | 19.9% reach one; 19.4% / 6.3% / 74.3% |  |
| INFO | 10.launchShare | Launches as a share of exchanges, planner launches over all exchanges (old row, band 40 to 65% retired by agency pass section 3) | 10.3% |  |
| **FAIL** | 10.longHaul | Launches with at least 9,000 units of horizontal travel (1,500 x the launch traversal factor), of the launches that do not end in a building | 11.0% | at least 30.0% |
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
| PASS | 10.newBiome | Launches that land in a different biome | 46.2% | at least 25.0% |
| PASS | 10.underwater | Fight time underwater (both fighters) | 0.4% | at most 10.0% |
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
| PASS | swing.share | Swings: share of fight time spent swinging (3 to 8%; Game Design 2026-11-02, it was 10 to 15%) | 5.9% [5.5%, 6.3%] | 3.0% to 8.5% |
| PASS | swing.big | Big swings a match, mean (6 to 12) | 7.58 | 6.00 to 12.00 |
| PASS | swing.jolts | Jolts a match, mean (20 to 40, section 10) | 25.32 | 20.00 to 40.00 |
| INFO | swing.batch.shares | Batch shares of the big swings: by cause, and by 30 degree band of size (reported) | brawl 39%, chase 36%, form 23%, launch 2% / 0-30 deg 40%, 30-60 deg 39%, 60-90 deg 14%, 90-120 deg 6%, 120-150 deg 1% |  |
| PASS | swing.batch.launch | Batch cap: launch swings at most 50% of the big swings | 2.0% [0.8, 3.2] | at most 50% |
| PASS | swing.batch.other | Batch cap: any other cause at most 40% of the big swings | brawl 38.7% [36.1, 41.3] | at most 40% |
| PASS | swing.batch.size | Batch cap: no 30 degree band of size over half of the big swings | 0-30 deg 40.2% [35.4, 45.1] | at most 50% |
| PASS | swing.causes3 | Matches with at least three causes among the big swings (matches with at least 6; "most", so over 50%) | 98.0% [89.3%, 99.6%] | at least 90.0% |
| PENDING | swing.biomes | Biomes seen in a match, swings on against the same seeds with swings off (clearly above: at least +1 with the interval above 0) |  |  |
| INFO | swing.gap.min | The shortest gap between two swings, a match (reported) | median 1.3 s, shortest 0.1 s |  |
| PENDING | swing.toll.assoc | No positive association between the civilian toll and a match's big swing count or swing time (RL-215) |  |  |
| PENDING | swing.civless | A run with the civilians removed swings the same number of times, within one (RL-215) |  |  |
| PENDING | nudge.turn.place | The nudge never turns over 6 degrees for one place (hard, section 13) |  |  |
| PENDING | nudge.turn.10s | The nudge never turns over 10 degrees in any 10 s (hard, section 13) |  |  |
| PENDING | nudge.rate | The nudge's rate is never over 3 degrees a second (hard, section 13) |  |  |
| PENDING | nudge.lines | Nudge voice lines a match (about 2 to 5, a soft count) |  |  |
| PENDING | nudge.toll.assoc | No positive association between the civilian toll and the nudge's strength or frequency (RL-216) |  |  |
| PENDING | hunger.toll.assoc | No association between the civilian toll and the Cyborg's Hunger (RL-217) |  |  |
| **FAIL** | clean.near | Time near a building: the pair midpoint with a standing structure within 1,500 units, sampled twice a second (20 to 35%; QA's definition of "near") | 47.08 | 20.00 to 35.00 |
| **FAIL** | clean.sends | Sends into a building a match (landings that end on a building; 4 to 8 from a start in town, QA does not restrict the start) | 0.55 | 3.00 to 6.00 |
| PASS | clean.visited | Places visited a match (first ring and far alike; a fighter within 1,500 units of one of its buildings as it fell; 2 to 4) | 3.05 | 2.00 to 4.00 |
| PENDING | clean.felled | Buildings felled with swings on, against swings off (at least two thirds); needs an arm "swingsoff" |  |  |
| PASS | clean.sea | The open sea's share of fight time (at most 25%) | 21.68 | at most 25.00 |
| INFO | clean.broken | Buildings broken a minute (reported, whole fight; the in-frame read is Camera's) | 11.45 |  |
| INFO | clean.craters | Craters made a minute (reported, whole fight; the in-frame read is Camera's) | 2.65 |  |
