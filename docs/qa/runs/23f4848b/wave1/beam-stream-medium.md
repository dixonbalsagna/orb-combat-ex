# Wave 1 re-read: the beam-stream switch added (main 23f4848b; Medium, 48 matches: seeds 1001 to 1012 and 2001 to 2012, each in both arms; QA 2026-11-30)

The five trial switches of the main run plus `beam_segments`. Compare with the same seeds and arms of the five-switch run: buildings fallen a match 121 (105 to 139) without the stream, **55 (47 to 64) with it**; everything off, 121 (108 to 135).

## Seeds, arms and command lines

**Tree:** `git archive 23f4848b`, then `tools/trial-switches.mjs` `applyRows` with `landmark_swing`, `beam_trial`, `grab_charge`, `ballistic_shots`, `flee_rules`, `beam_segments`, then `--import`. Data hash at Medium `5f034e0ef1494a66`; every run reads back `segments: true`. The five-switch and all-off runs compared with it are the main run's blocks 1 and 2 at Medium (same seeds, same arms, without `beam_segments`, and with no switch).

**One batch** (four of them: base 1001 and 2001, each with arm `default` and `swap`):

    node qa/godot/run-chunks.js --root=<tree> --script=res://qa/godot/wave_read.gd --total=12 --chunks=3 --base=1001 --out=<dir>/b1_medium_on_default -- --level=medium --arm=default --wall=900

which starts three chunks, each `bash tools/godot-run.sh --path <tree> --script res://qa/godot/wave_read.gd -- 4 <first seed> --level=medium --arm=<arm> --wall=900`:

| Chunk files | Arm | Seeds (chunk 0 / 1 / 2) |
| :--- | :--- | :--- |
| `b1_medium_on_default_0..2` | default | 1001-1004 / 1005-1008 / 1009-1012 |
| `b1_medium_on_swap_0..2` | swap | 1001-1004 / 1005-1008 / 1009-1012 |
| `b2_medium_on_default_0..2` | default | 2001-2004 / 2005-2008 / 2009-2012 |
| `b2_medium_on_swap_0..2` | swap | 2001-2004 / 2005-2008 / 2009-2012 |

`swap` puts each fighter in the other's starting slot (`SimGolden.applyArm`). Each match is the computer in both slots, set up from the input hub's setup with `intro` off and `aiLevel` medium, on the default planet; the run ends 3 s after the KO or at 900 sim s.

## The table

Runs: 12; data hashes: on medium 5f034e0ef1494a66 (12). Matches the wall clock ended (dropped): 0.

| Measure | medium on |
| :--- | :--- |
| matches | 48 |
| **LENGTH** median s (band 360-480) | 607 (563-638) |
| p10 / p90 s (bands: at least 300 / at most 660) | 487 / 675 |
| reached the 660 s time cap | 29.2% (18-43) n=48 |
| no KO by 900 s | 0 |
| a fighter reached tier 4 (band at least 60%) | 100.0% (93-100) n=48 |
| **WINS** slot 0 (both arms; fair is 50) | 43.8% (31-58) n=48 |
| PROTAGONIST (either slot; band 45-55) | 39.6% (27-54) n=48 |
| **RUNNING** share of match time a fighter flies away beyond 12.5 BH (both added) | 7.8% (7.0-8.4) |
| running spells of 1 s or more, a match | 19.4 |
| ... how a spell ends (read over 3 s) | hit: melee 27%; turned and landed a blow 27%; got away 24%; hit: shot 15%; hit: beam 5%; came back, no blow 2%; hit: impact 0% (n=932) |
| ... spells that end with him hit, on the brink | 53.6% (45-62) n=140 of brink spells hit |
| pursuit exchanges a match; slips away / caught | 2.9; caught 51%; slips 39%; caught, decisive 10% (n=138) |
| back turned / winded a match (flee rules) | 9.5 / 0.3 |
| brink openings that came from a turned back (flee rules) | 38.8% (29-50) n=80 |
| ... of those, he was running at the time | 90.3% (75-97) n=31 |
| matches whose first brink opening was a turned back | 31.3% (20-45) n=48 |
| KO within 60 s of the loser's last entry to the brink (F6: at least 90%; only runs that record it) | 52.1% (38-66) n=48; median 60 s |
| PROTAGONIST: seconds a match opening the gap, by cause (flee rules) | dash, not escaping 27.3; escape 10.8; no dash 2.9 |
| PROTAGONIST: seconds a match with his back turned, by what last opened the gap | dash, not escaping 6.5; escape 2.4; no dash 0.0 |
| PROTAGONIST: brink openings from his turned back, by cause (a match) | 0.54: escape 73%; dash, not escaping 23%; no dash 4% (n=26) |
| RIVAL: seconds a match opening the gap, by cause (flee rules) | escape 8.5; dash, not escaping 2.2; no dash 2.1 |
| RIVAL: seconds a match with his back turned, by what last opened the gap | escape 1.2; no dash 0.0 |
| RIVAL: brink openings from his turned back, by cause (a match) | 0.10: escape 100% (n=5) |
| **WIND** matches where a fighter was winded (more than 0 wanted) | 20.8% (12-34) n=48 |
| ... share of match time winded: all matches, either fighter / worst single match (band: at most 15%) | 0.54% / 14.2%; 0 of 96 fighter-matches over 15% |
| ... times winded a match, share of them on the brink | 0.29; 0% on the brink (n=14) |
| ... lowest wind seen: median match | 36 |
| **DESTRUCTION** buildings fallen a match by the fight's tier at the fall (1 / 2 / 3 / 4) | 4.1 / 3.9 / 10.0 / 37.3 |
| **GRABS** tries a minute (both) | 1.36 (1.27-1.46) |
| ... how a try ends | clinch: tech 25%; clinch: thrown_down 22%; clinch: time 14%; clinch: thrown_up 13%; clinch: throw_across 12%; stopped by a blow 12%; clinch: superseded 0%; miss 0% (n=641) |
| **BEAMS** fired a match (both) | 21.1 |
| ... outcomes | PART 63%; GUARD 9%; MISS 8%; HIT 7%; DODGE 7%; PASS 6% (n=614) |
| ... left the beam (DODGE + PART) a match | 8.9 |
| ... beam damage a match (both) | 2189.6 |
| struggles a match | 4.38 |
| ... ends | time 87%; detonate 12%; overwhelmed 1% (n=210) |
| ... starting point, share toward the favoured side: median / most one-sided | 0.500 / 0.600 |
| ... won by the side favoured at the start (draws and even starts apart) | 55.6% (34-75) n=18 |
| ... won by the bigger beam stage (where the stages differ) | 46.4% (39-54) n=168 |
| ... the bigger beam stage starts ahead (row D's check: every one after the build) | 9.3% (6-14) n=193 |
| ... from a level start (within 0.005): slot 0 wins / PROTAGONIST wins (row A: neither over 60%) | 47.3% (40-55) n=167 / 44.3% (37-52) n=167 |
| ... won by the one who fired first | 49.2% (42-56) n=185 |
| ... won by the higher tier (where tiers differ) | 25.0% (5-70) n=4 |
| **SHOTS** fired a match (both) | 168.0 |
| ... what a shot that reached a fighter did | hit 52%; dodge 19%; guard 16%; deflect 6%; stop 3%; shrug 3% (n=5741) |
| ... shots that hit a fighter, per shot fired | 38% (n=7988) |
| ... how a shot ends | hit 53%; building 18%; life 11%; clash 7%; ground 6%; water 6%; mine 0% (n=8063) |
| **KO** last blow | heavy/heavy 35%; beam 35%; light/light 17%; medium/medium 13% (n=48) |
| ... kind of finisher | launch 54%; beam 27%; time cap, no opening 19% (n=48) |
| ... what won the last decisive exchange | launch 69%; knockback 19%; beam_clash 6%; barrage 6% (n=48) |
| **BUILDINGS** buildings fallen a match; bodies into buildings | 55.2; 1.5 |
| world swings a match; of them from a launch | 22.5; 6.0 |
