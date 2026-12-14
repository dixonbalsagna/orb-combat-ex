# The planner's cost: the runs (Encounter, 2026-12-12 and 13)

Headless, below-normal priority, 2 Godot programs at most. The park is [planner-cost](../../../pending/planner-cost/). The probes, loggers and counters were scratch scripts and aren't kept.

## Old against new, in Orb's full state

Each block is two copies of the game playing the same matches, with every planner call, launch event, feed line and hash compared.

```
== brawl: --mode=brawl1,brawl2 --planets=7,12 --seeds=3-5 --ticks=10800 ==
brawl1 planet 7 seed 3: 101 planner calls, 10800  hash e8d231b9504a1423
brawl1 planet 7 seed 4: 94 planner calls, 10800  hash b0ee91e70a9aaa3e
brawl1 planet 7 seed 5: 98 planner calls, 10800  hash fc6a57aab2a3464a
brawl1 planet 12 seed 3: 90 planner calls, 10800  hash 69e7b97ed51e3aee
brawl1 planet 12 seed 4: 96 planner calls, 10800  hash 2d47b86fd404f04d
brawl1 planet 12 seed 5: 103 planner calls, 10800  hash b4dcc8c97ee81724
brawl2 planet 7 seed 3: 168 planner calls, 10800  hash f1cc391503f4c0a0
brawl2 planet 7 seed 4: 161 planner calls, 10800  hash b8a0fd940c8839b0
brawl2 planet 7 seed 5: 152 planner calls, 10800  hash 4629e6d45183baa0
brawl2 planet 12 seed 3: 169 planner calls, 10800  hash 5f69b51e89058da9
brawl2 planet 12 seed 4: 157 planner calls, 10800  hash 3d589e25e7a0df5c
brawl2 planet 12 seed 5: 162 planner calls, 10800  hash a7ecdad916b7b557
SAME: CALLS 1551, 8598 lines
== mash: --mode=mash1,mash2 --planets=7,2 --seeds=1-1 --ticks=10800 ==
mash1 planet 7 seed 1: 122 planner calls, 10800  hash 8921e8eeac008eb1
mash1 planet 2 seed 1: 132 planner calls, 10800  hash d129b9f4601ac693
mash2 planet 7 seed 1: 179 planner calls, 10800  hash 94c5fac2583cf8b6
mash2 planet 2 seed 1: 189 planner calls, 10800  hash d314ae89f3a8dde4
SAME: CALLS 622, 1946 lines
== duel: --mode=duel --planets=7,12 --seeds=1-3 --ticks=10800 --probe=29 ==
duel planet 7 seed 1: 374 planner calls, 10800  hash 9d2863b8c88edffa
duel planet 7 seed 2: 374 planner calls, 10800  hash 0392f22ba61efa43
duel planet 7 seed 3: 374 planner calls, 10800  hash a0563942614fe6ce
duel planet 12 seed 1: 374 planner calls, 10800  hash 2a9cbde45901729f
duel planet 12 seed 2: 374 planner calls, 10800  hash 50863cef702fe06e
duel planet 12 seed 3: 376 planner calls, 10800  hash 360dd451e1ba95a7
SAME: CALLS 2246, 3767 lines
```

On the version before the last tidy-up, the same too: depth on (410 calls), the hand-made world (187), and main's data, Pile-On and one-on-one (543).

## Reads and work a call, old and new (504 calls, Pile-On, one and two players)

```
field reads, all                       2412.1    465.1
  aiming at buildings                  1636.9     38.9
  listing the buildings                  16.9      9.1
  the roof send                          76.9     25.3
  candidates that use the ground        483.6    284.3
  scoring                               193.8    102.5
ground under a building (baseY)          78.6     15.6
lived-in mass                           172.9     69.2
field samples                            26.0     13.8
flights to buildings                      4.4      4.4
steps of them read                      542.7     12.7
prop flights                              1.2      1.2
their steps read (moveAir)               74.6     17.1
their slides (stepContact)                8.9      8.9
```

## Time, a guide only (ms a thousandth; the PC was shared)

```
old run 1
microseconds a call: n 504 mean 9482 p50 9202 p90 16583 p99 23080 max 27032
new run 1
microseconds a call: n 504 mean 3529 p50 3147 p90 5238 p99 8679 max 12670
old run 2
microseconds a call: n 504 mean 9652 p50 9393 p90 16812 p99 23021 max 28239
new run 2
microseconds a call: n 504 mean 3465 p50 3121 p90 5274 p99 8242 max 11393
the same fights
```

## Where the old planner's time went (microseconds a call)

```
us head           72.6 a call   0.8%
us list          538.6 a call   5.8%
us aim            44.0 a call   0.5%
us aim.flights   4190.8 a call  45.4%
us aim.rest       75.7 a call   0.8%
us roof           64.8 a call   0.7%
us World.roofCandidates    197.7 a call   2.1%
us World.aimDown    496.9 a call   5.4%
us mountain        2.1 a call   0.0%
us biome          59.9 a call   0.6%
us bio.cliff     279.7 a call   3.0%
us bio.small      69.1 a call   0.7%
us bio.trees      94.6 a call   1.0%
us bio.skim        1.2 a call   0.0%
us bio.downhill    179.7 a call   1.9%
us bio.propsNear     54.7 a call   0.6%
us bio.vent        2.8 a call   0.0%
us bio.propTargets     15.3 a call   0.2%
us bio.propFlight    260.8 a call   2.8%
us filter          5.7 a call   0.1%
us score          55.2 a call   0.6%
us score.flight    705.4 a call   7.6%
us score.street      9.2 a call   0.1%
us score.lived    349.5 a call   3.8%
us score.terms     92.8 a call   1.0%
us score.landTerms    184.9 a call   2.0%
us score.terms2    145.2 a call   1.6%
us tail            3.0 a call   0.0%
us World.moveAir    385.7 a call   4.2%
us World.groundPhase    371.3 a call   4.0%
us World.stepContact    231.5 a call   2.5%
```

## planner_reads_check

Main's data:

```
ok    1 seat: the fight's blows plan launches (43)
ok    1 seat: a planner call reads the field 461 times (at most 750), 1579 at worst (at most 2600)
ok    1 seat: 79 plans made twice, as shipped and with every read whole: 0 differ (345 candidates)
ok    1 seat: 4392 flights to buildings against the plain flight: 0 differ (18 meet the face)
ok    2 seats: the fight's blows plan launches (51)
ok    2 seats: a planner call reads the field 317 times (at most 750), 653 at worst (at most 2600)
ok    2 seats: 94 plans made twice, as shipped and with every read whole: 0 differ (360 candidates)
ok    2 seats: 2820 flights to buildings against the plain flight: 0 differ (11 meet the face)
ok    glide: 120 bodies, 4800 steps, against moveAir's: 0 differ
PLANNER READS: 0 check(s) failed
```

Orb's full state:

```
ok    1 seat: the fight's blows plan launches (45)
ok    1 seat: a planner call reads the field 544 times (at most 750), 1744 at worst (at most 2600)
ok    1 seat: 43 plans made twice, as shipped and with every read whole: 0 differ (162 candidates)
ok    1 seat: 3096 flights to buildings against the plain flight: 0 differ (584 meet the face)
ok    2 seats: the fight's blows plan launches (61)
ok    2 seats: a planner call reads the field 434 times (at most 750), 1256 at worst (at most 2600)
ok    2 seats: 49 plans made twice, as shipped and with every read whole: 0 differ (178 candidates)
ok    2 seats: 3528 flights to buildings against the plain flight: 0 differ (393 meet the face)
ok    glide: 120 bodies, 4800 steps, against moveAir's: 0 differ
PLANNER READS: 0 check(s) failed
```

Faults put back, one a copy, in Orb's full state (a: flights to buildings read every step; b: the roof send reads each house every step; c: prop flights read every step; d: the kept ground forgotten; e: the bounds read for each flight; f: glide without the heavier fall; g: the sums too eager; h: the bound two body heights low; i: the kept masses forget their reach):

```
a:
FAIL  1 seat: a planner call reads the field 2117 times (at most 750), 4986 at worst (at most 2600)
FAIL  2 seats: a planner call reads the field 2716 times (at most 750), 5108 at worst (at most 2600)
PLANNER READS: 2 check(s) failed
b:
FAIL  1 seat: a planner call reads the field 694 times (at most 750), 3653 at worst (at most 2600)
ok    2 seats: a planner call reads the field 539 times (at most 750), 2381 at worst (at most 2600)
PLANNER READS: 1 check(s) failed
c:
FAIL  1 seat: a planner call reads the field 893 times (at most 750), 3592 at worst (at most 2600)
ok    2 seats: a planner call reads the field 548 times (at most 750), 2449 at worst (at most 2600)
PLANNER READS: 1 check(s) failed
d:
FAIL  1 seat: a planner call reads the field 1257 times (at most 750), 3321 at worst (at most 2600)
FAIL  2 seats: a planner call reads the field 1131 times (at most 750), 2382 at worst (at most 2600)
PLANNER READS: 2 check(s) failed
e:
ok    1 seat: a planner call reads the field 618 times (at most 750), 2024 at worst (at most 2600)
ok    2 seats: a planner call reads the field 465 times (at most 750), 1466 at worst (at most 2600)
PLANNER READS: 0 check(s) failed
f:
ok    1 seat: a planner call reads the field 538 times (at most 750), 1679 at worst (at most 2600)
FAIL  1 seat: 43 plans made twice, as shipped and with every read whole: 2 differ (162 candidates)
ok    2 seats: a planner call reads the field 432 times (at most 750), 1149 at worst (at most 2600)
FAIL  2 seats: 49 plans made twice, as shipped and with every read whole: 1 differ (178 candidates)
FAIL  glide: 120 bodies, 4800 steps, against moveAir's: 80 differ
PLANNER READS: 3 check(s) failed
g:
ok    1 seat: a planner call reads the field 544 times (at most 750), 1744 at worst (at most 2600)
FAIL  1 seat: 3096 flights to buildings against the plain flight: 96 differ (488 meet the face)
ok    2 seats: a planner call reads the field 434 times (at most 750), 1256 at worst (at most 2600)
FAIL  2 seats: 3528 flights to buildings against the plain flight: 85 differ (308 meet the face)
PLANNER READS: 2 check(s) failed
h:
ok    1 seat: a planner call reads the field 439 times (at most 750), 1292 at worst (at most 2600)
FAIL  1 seat: 44 plans made twice, as shipped and with every read whole: 8 differ (163 candidates)
ok    2 seats: a planner call reads the field 356 times (at most 750), 876 at worst (at most 2600)
FAIL  2 seats: 52 plans made twice, as shipped and with every read whole: 6 differ (185 candidates)
PLANNER READS: 2 check(s) failed
i:
ok    1 seat: a planner call reads the field 543 times (at most 750), 1741 at worst (at most 2600)
FAIL  1 seat: 43 plans made twice, as shipped and with every read whole: 27 differ (162 candidates)
ok    2 seats: a planner call reads the field 499 times (at most 750), 1293 at worst (at most 2600)
FAIL  2 seats: 50 plans made twice, as shipped and with every read whole: 33 differ (183 candidates)
PLANNER READS: 2 check(s) failed
```

## Gates

```
[main]
exit 0 errors 0 fails 0 199s field_static_check_gd | FIELDSTATIC: 0 check(s) failed
exit 0 errors 0 fails 0 51s field_static_check_gd_--_--negative-control | FIELDSTATIC negative control: 0 check(s) failed
exit 0 errors 0 fails 0 20s field_static_check_gd_--_--negative-control-ceil | FIELDSTATIC negative control (ceiling): 0 check(s) failed
exit 0 errors 0 fails 0 57s memo_check_gd | MEMO: 0 check(s) failed
exit 0 errors 0 fails 0 13s memo_check_gd_--_--negative-control | MEMO negative control: 0 check(s) failed
exit 0 errors 0 fails 0 28s ceil_check_gd | CEIL: 0 check(s) failed
exit 0 errors 0 fails 0 13s ceil_check_gd_--_--negative-control | CEIL negative control: 0 check(s) failed
exit 0 errors 0 fails 0 223s two_states_check_gd | PASS  0 failure(s)
exit 0 errors 0 fails 0 737s parity_gd | golden check passed
exit 0 errors 0 fails 0 222s power_check_gd | POWER: 0 check(s) failed
exit 0 errors 0 fails 0 89s frame_check_gd | PASS
exit 0 errors 0 fails 0 23s launch_tier_check_gd | LAUNCH TIER: 0 check(s) failed
exit 0 errors 0 fails 0 89s fork_check_gd | FORK: 0 check(s) failed
exit 0 errors 0 fails 0 24s horde_body_check_gd | HORDE BODY: 0 check(s) failed
exit 0 errors 0 fails 0 23s box_turn_check_gd | BOX TURN: 0 check(s) failed
exit 0 errors 0 fails 0 394s fall_flight_check_gd | FALL FLIGHT: 0 check(s) failed
exit 0 errors 0 fails 0 98s horde_lone_check_gd | HORDE LONE: 0 check(s) failed
exit 0 errors 0 fails 0 95s launch_cone_check_gd | LAUNCH CONE: 0 check(s) failed
exit 0 errors 0 fails 0 69s swing_landmark_check_gd | SWING LANDMARK: 0 check(s) failed
exit 0 errors 0 fails 0 13s aim_throw_check_gd | AIM THROW: 0 check(s) failed
exit 0 errors 0 fails 0 596s horde_check_gd | HORDE: 288 check(s), 0 failed
exit 0 errors 0 fails 0 94s sigafter_probe_gd_--_--ci | SIGAFTER: 0 check(s) failed
exit 0 errors 0 fails 0 63s rollback_check_gd_--_--setup=field_--seeds=1_--ticks=300_--profiles=la | PASS  2 sessions, 1200 confirmed-tick hash comparisons, 0 failure(s)
exit 0 errors 0 fails 0 85s rollback_check_gd_--_--seeds=1_--ticks=300_--profiles=lan_p80j_p200 | PASS  3 sessions, 1800 confirmed-tick hash comparisons, 0 failure(s)
exit 0 errors 0 fails 0 34s props_check_gd | ERROR: 14 resources still in use at exit (run with --verbose for details).
exit 0 errors 0 fails 0 353s determinism_gd | ERROR: 19 resources still in use at exit (run with --verbose for details).
[orb]
exit 0 errors 0 fails 0 158s horde_lone_check_gd | HORDE LONE: 0 check(s) failed
exit 0 errors 0 fails 0 17s horde_gates_gd_--_--jump-row | HORDE JUMP: 0 check(s) failed
exit 0 errors 0 fails 0 33s horde_build_check_gd | HORDE BUILD: 0 check(s) failed
exit 0 errors 0 fails 0 378s fall_flight_check_gd | FALL FLIGHT: 0 check(s) failed
exit 1 errors 0 fails 2 61s memo_check_gd | MEMO: 2 check(s) failed
exit 1 errors 0 fails 1 826s horde_check_gd | HORDE: 288 check(s), 1 failed
exit 0 errors 0 fails 0 257s field_static_check_gd | FIELDSTATIC: 0 check(s) failed
[orb2]
exit 1 errors 0 fails 1 7s rollback_check_gd_--_--setup=trial_--seeds=2_--ticks=900_--hash-every= | FAIL  the trial setup doesn't know trial switch(es) kept_target (Pile-
exit 0 errors 0 fails 0 54s rollback_check_gd_--_--setup=pileon_--seeds=1_--ticks=900_--hash-every | PASS  2 sessions, 120 confirmed-tick hash comparisons, 0 failure(s)
exit 0 errors 0 fails 0 199s roof_send_check_gd | ROOFSEND: 0 check(s) failed
exit 0 errors 0 fails 0 47s pack_land_check_gd | PACKLAND: 0 check(s) failed
exit 0 errors 0 fails 0 821s horde_check_gd_--_--trial | HORDE: 289 check(s), 0 failed
[main2]
exit 3 errors 2 fails 0 1s launch_cost_check_gd | godot-run: STOPPED: the log shows a script that did not compile (SCRIPT ERROR: Parse Error: Too few arguments for "_gBeg
exit 0 errors 0 fails 0 7s load_split_gd | ok: the director is a load of its own, SimDir's calls are all in their scripts, and the core and the world call it by name
exit 0 errors 0 fails 0 30s places_check_gd | PLACES: 0 check(s) failed
[world]
exit 0 errors 0 fails 0 11s power_world_check_gd | POWERWORLD: 0 check(s) failed
exit 0 errors 0 fails 0 9s field_water_check_gd | FIELDWATER: 0 check(s) failed
exit 0 errors 0 fails 0 25s brunt_check_gd | BRUNT: 0 check(s) failed
exit 0 errors 0 fails 0 11s water_read_check_gd | WATERREAD: 0 check(s) failed
exit 0 errors 0 fails 0 17s upper_floor_check_gd | UPPERFLOOR: 0 check(s) failed
exit 0 errors 0 fails 0 53s bystanders_check_gd | BYSTANDERS: 0 check(s) failed
exit 0 errors 0 fails 0 91s interior_check_gd | INTERIOR: 0 check(s) failed
exit 0 errors 0 fails 0 41s box_turn_world_check_gd | BOXTURNWORLD: 0 check(s) failed
exit 0 errors 0 fails 0 43s pack_land_check_gd | PACKLAND: 0 check(s) failed
exit 0 errors 0 fails 0 46s probe_gd | probe: 0 check(s) failed
exit 0 errors 0 fails 0 177s roof_send_check_gd | ROOFSEND: 0 check(s) failed
[last]
exit 0 errors 0 fails 0 40s rollback_check_gd_--_--setup=trial_--seeds=2_--ticks=900_--hash-every= | PASS  2 sessions, 120 confirmed-tick hash comparisons, 0 failure(s)
exit 0 errors 0 fails 0 435s launch_cost_check_gd | LAUNCH COST: 0 check(s) failed
exit 0 errors 0 fails 0 25s launch_cuts_check_gd | LAUNCH CUTS: 0 check(s) failed
exit 0 errors 0 fails 0 424s launch_cost_check_gd_--_--negative-control | LAUNCH COST: 0 check(s) failed
[the old code, Orb's full state]
exit 1 errors 0 fails 2 61s memo_check_gd | MEMO: 2 check(s) failed
exit 1 errors 0 fails 1 826s horde_check_gd | HORDE: 288 check(s), 1 failed
```

- In `orb`, `horde_check` has one red row because it was run without `--trial`, which CI passes there. With it: 289 rows, none red. The old code gives the same red row.
- In `orb2`, the trial setup's rollback refuses a tree where Pile-On is on. CI runs it on main's data, and so does `last`.
- In `main2`, `launch_cost_check` didn't compile: it called `_gBegin` with no match. Repaired, and run whole in `last`.

## My 30 checks, on both states

| Check | Time | Main's data | Orb's state | Plan | Stale or a fault |
| :--- | ---: | :--- | :--- | :--- | :--- |
| `a_press_check` | 15 s | ok | ok | keep |  |
| `arc_check` | 30 s | ok | ok | keep |  |
| `arrive_check` | 49 s | ok | ok | keep |  |
| `carry_round_check` | 13 s | ok | ok | keep |  |
| `driver_check` | 21 s | ok | ok | keep |  |
| `ending_check` | 30 s | ok | ok | keep |  |
| `flick_keep_check` | 17 s | ok | ok | keep |  |
| `flight_strike_check` | 49 s | ok | ok | keep |  |
| `full_send_check` | 12 s | ok | ok | keep |  |
| `location_check` | 20 s | ok | ok | keep |  |
| `morning_fixes_check` | 17 s | ok | ok | keep |  |
| `pace_check` | 15 s | ok | ok | keep |  |
| `phrase_check` | 18 s | ok | ok | keep |  |
| `press_answers_check` | 16 s | ok | ok | keep |  |
| `reads_check` | 17 s | ok | ok | keep |  |
| `refusal_reasons_check` | 17 s | ok | ok | keep |  |
| `stance_check` | 18 s | ok | ok | keep |  |
| `stick_check` | 53 s | ok | ok | keep |  |
| `stick_lunge_check` | 15 s | ok | ok | keep |  |
| `strike_stages_check` | 17 s | ok | ok | keep |  |
| `sure_reach_check` | 15 s | ok | ok | keep |  |
| `planner_reads_check` | 28 s | ok | ok | keep |  |
| `ring_check` | 98 s | ok | ok | keep |  |
| `swing_legal_check` | 130 s | ok | ok | keep |  |
| `beam_ai_check` | 25 s | ok | ok | beam |  |
| `beam_front_check` | 11 s | ok | ok | beam |  |
| `beam_move_check` | 8 s | ok | ok | beam |  |
| `push_mode_check` | 15 s | ok | ok | beam |  |
| `outside_check` | 21 s | ok | ok | 2v2 |  |
| `ending_team_check` | 15 s | ok | ok | 2v2 |  |
