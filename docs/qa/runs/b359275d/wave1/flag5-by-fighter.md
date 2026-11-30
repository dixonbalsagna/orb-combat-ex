# Flag 5 before the re-read builds: openings and turned back, by fighter and cause (main b359275d, all five switches on; 96 matches on the main blocks' own seeds; QA 2026-11-30)

Cause: "escape" the computer's escape stance; "dash, not escaping" a dash away in another stance (the lure's mark, `sim/director/ai.gd`; a beam step-out counts there too). A turned-back time or opening takes the cause of the last tick that opened the gap. The 48 Medium matches replayed the main run's exactly (ticks and winner), so the counting does not change play.

Runs: 24; data hashes: on easy db335c8167bc4989 (6), on hard 2a536c843ac406e4 (6), on medium 9bf8b6eb8e6e4856 (12). Matches the wall clock ended (dropped): 0.

| Measure | easy on | medium on | hard on |
| :--- | :--- | :--- | :--- |
| matches | 24 | 48 | 24 |
| **LENGTH** median s (band 360-480) | 671 (666-675) | 566 (542-613) | 665 (628-673) |
| p10 / p90 s (bands: at least 300 / at most 660) | 607 / 693 | 460 / 671 | 575 / 676 |
| reached the 660 s time cap | 75.0% (55-88) n=24 | 14.6% (7-27) n=48 | 54.2% (35-72) n=24 |
| no KO by 900 s | 0 | 0 | 0 |
| a fighter reached tier 4 (band at least 60%) | 100.0% (86-100) n=24 | 100.0% (93-100) n=48 | 100.0% (86-100) n=24 |
| **WINS** slot 0 (both arms; fair is 50) | 58.3% (39-76) n=24 | 50.0% (36-64) n=48 | 50.0% (31-69) n=24 |
| PROTAGONIST (either slot; band 45-55) | 50.0% (31-69) n=24 | 33.3% (22-47) n=48 | 41.7% (24-61) n=24 |
| **RUNNING** share of match time a fighter flies away beyond 12.5 BH (both added) | 4.8% (4.1-5.6) | 8.0% (7.5-8.7) | 7.2% (6.6-7.8) |
| running spells of 1 s or more, a match | 12.7 | 20.1 | 19.0 |
| ... how a spell ends (read over 3 s) | hit: melee 35%; turned and landed a blow 30%; got away 20%; hit: shot 9%; hit: beam 4%; came back, no blow 2% (n=305) | turned and landed a blow 28%; got away 26%; hit: melee 26%; hit: shot 14%; hit: beam 3%; came back, no blow 3%; hit: impact 0% (n=963) | hit: melee 27%; got away 24%; turned and landed a blow 24%; hit: shot 19%; hit: beam 4%; came back, no blow 3% (n=456) |
| ... spells that end with him hit, on the brink | 42.6% (30-56) n=54 of brink spells hit | 40.0% (34-46) n=280 of brink spells hit | 40.8% (30-52) n=71 of brink spells hit |
| pursuit exchanges a match; slips away / caught | 5.2; slips 44%; caught 41%; caught, decisive 15% (n=124) | 3.5; caught 57%; slips 33%; caught, decisive 10% (n=167) | 2.1; caught 53%; slips 43%; caught, decisive 4% (n=51) |
| back turned / winded a match (flee rules) | 10.8 / 0.0 | 12.4 / 0.0 | 9.3 / 0.0 |
| brink openings that came from a turned back (flee rules) | 76.2% (55-89) n=21 | 73.7% (65-81) n=114 | 51.5% (35-67) n=33 |
| ... of those, he was running at the time | 93.8% (72-99) n=16 | 92.9% (85-97) n=84 | 94.1% (73-99) n=17 |
| matches whose first brink opening was a turned back | 33.3% (18-53) n=24 | 75.0% (61-85) n=48 | 37.5% (21-57) n=24 |
| KO within 60 s of the loser's last entry to the brink (F6: at least 90%; only runs that record it) | 87.5% (69-96) n=24; median 14 s | 64.6% (50-77) n=48; median 49 s | 83.3% (64-93) n=24; median 28 s |
| PROTAGONIST: seconds a match opening the gap, by cause (flee rules) | dash, not escaping 24.3; escape 9.4; no dash 2.7 | dash, not escaping 23.5; escape 15.4; no dash 2.5 | dash, not escaping 26.9; escape 10.0; no dash 2.5 |
| PROTAGONIST: seconds a match with his back turned, by what last opened the gap | dash, not escaping 6.2; escape 2.2; no dash 0.0 | dash, not escaping 6.2; escape 3.8; no dash 0.0 | dash, not escaping 6.3; escape 2.1; no dash 0.0 |
| PROTAGONIST: brink openings from his turned back, by cause (a match) | 0.50: escape 100% (n=12) | 1.13: escape 83%; dash, not escaping 15%; no dash 2% (n=54) | 0.42: escape 90%; dash, not escaping 10% (n=10) |
| RIVAL: seconds a match opening the gap, by cause (flee rules) | escape 7.3; no dash 2.1; dash, not escaping 0.1 | escape 11.9; no dash 1.6; dash, not escaping 0.2 | escape 7.8; no dash 1.8; dash, not escaping 0.2 |
| RIVAL: seconds a match with his back turned, by what last opened the gap | escape 0.8 | escape 2.5; no dash 0.0 | escape 1.0; no dash 0.0 |
| RIVAL: brink openings from his turned back, by cause (a match) | 0.17: escape 100% (n=4) | 0.63: escape 100% (n=30) | 0.29: escape 100% (n=7) |
| **GRABS** tries a minute (both) | 0.41 (0.32-0.50) | 1.30 (1.21-1.40) | 2.09 (1.94-2.24) |
| ... how a try ends | clinch: throw_across 24%; clinch: time 21%; clinch: thrown_down 17%; stopped by a blow 15%; clinch: tech 13%; clinch: thrown_up 9%; thrown_down 1% (n=108) | clinch: tech 25%; clinch: thrown_down 18%; clinch: throw_across 16%; clinch: thrown_up 14%; clinch: time 13%; stopped by a blow 12%; thrown_down 1%; clinch: unfinished 1% (n=588) | clinch: tech 41%; clinch: thrown_down 18%; clinch: thrown_up 11%; clinch: time 11%; clinch: throw_across 9%; stopped by a blow 7%; thrown_down 1%; clinch: unfinished 1% (n=531) |
| **BEAMS** fired a match (both) | 18.7 | 20.1 | 19.3 |
| ... outcomes | PART 42%; HIT 21%; MISS 15%; DODGE 11%; GUARD 6%; PASS 5% (n=303) | PART 50%; MISS 15%; DODGE 14%; HIT 10%; GUARD 6%; PASS 5% (n=581) | PART 53%; DODGE 16%; MISS 8%; HIT 8%; PASS 7%; GUARD 7% (n=286) |
| ... left the beam (DODGE + PART) a match | 6.7 | 7.7 | 8.3 |
| ... beam damage a match (both) | 1704.7 | 1914.3 | 1852.4 |
| struggles a match | 3.29 | 4.15 | 4.04 |
| ... ends | time 87%; detonate 13% (n=79) | time 93%; detonate 6%; overwhelmed 1% (n=199) | time 95%; overwhelmed 3%; detonate 2% (n=97) |
| ... starting point, share toward the favoured side: median / most one-sided | 0.521 / 0.607 | 0.535 / 0.646 | 0.541 / 0.650 |
| ... won by the side favoured at the start (draws and even starts apart) | 59.1% (47-70) n=66 | 78.1% (72-84) n=183 | 98.9% (94-100) n=92 |
| ... won by the bigger beam stage (where the stages differ) | 43.8% (31-58) n=48 | 37.4% (31-45) n=174 | 26.7% (19-37) n=86 |
| ... the bigger beam stage starts ahead (row D's check: every one after the build) | 33.3% (22-47) n=54 | 30.4% (24-37) n=184 | 28.4% (20-39) n=88 |
| ... from a level start (within 0.005): slot 0 wins / PROTAGONIST wins (row A: neither over 60%) | 55.6% (27-81) n=9 / 33.3% (12-65) n=9 | 52.9% (31-74) n=17 / 41.2% (22-64) n=17 | 55.6% (27-81) n=9 / 55.6% (27-81) n=9 |
| ... won by the one who fired first | 46.4% (35-58) n=69 | 38.3% (32-45) n=188 | 27.4% (19-37) n=95 |
| ... won by the higher tier (where tiers differ) | 50.0% (15-85) n=4 | 100.0% (34-100) n=2 | 83.3% (44-97) n=6 |
| **SHOTS** fired a match (both) | 75.6 | 160.0 | 218.8 |
| ... what a shot that reached a fighter did | hit 63%; guard 19%; deflect 6%; dodge 5%; stop 4%; shrug 2% (n=1257) | hit 59%; guard 21%; deflect 7%; dodge 4%; shrug 4%; stop 4% (n=4790) | hit 46%; guard 30%; deflect 9%; shrug 6%; dodge 5%; stop 5% (n=3453) |
| ... shots that hit a fighter, per shot fired | 44% (n=1801) | 37% (n=7612) | 30% (n=5184) |
| ... how a shot ends | hit 62%; building 19%; ground 7%; clash 6%; water 5%; life 1%; mine 0% (n=1814) | hit 55%; building 18%; clash 11%; water 8%; ground 6%; life 1%; mine 0% (n=7677) | hit 57%; building 18%; clash 9%; water 8%; ground 7%; life 2%; mine 0% (n=5250) |
| **KO** last blow | beam 58%; light/light 29%; heavy/heavy 8%; medium/medium 4% (n=24) | heavy/heavy 38%; light/light 23%; beam 23%; medium/medium 17% (n=48) | beam 46%; heavy/heavy 38%; medium/medium 8%; light/light 8% (n=24) |
| ... kind of finisher | time cap, no opening 58%; launch 29%; beam 13% (n=24) | launch 63%; beam 31%; time cap, no opening 6% (n=48) | time cap, no opening 42%; launch 38%; beam 21% (n=24) |
| ... what won the last decisive exchange | launch 58%; beam_clash 33%; knockback 8% (n=24) | launch 73%; beam_clash 15%; knockback 10%; barrage 2% (n=48) | launch 75%; beam_clash 25% (n=24) |
| **BUILDINGS** buildings fallen a match; bodies into buildings | 27.3; 1.3 | 50.4; 2.0 | 92.6; 3.9 |
| world swings a match; of them from a launch | 18.3; 3.3 | 21.0; 5.3 | 30.0; 10.2 |
