# A right-stick charge outlives the brawl: the runs (Encounter, 2026-12-13)

On `3c59a062e` with the [park](../../../pending/stick-charge/) laid over it, and the last table on `e6bbd03bc`. Headless, below-normal priority, 2 Godot programs at most.

## grab_charge_check, the new rows

Main's data:

```
      the hold let go in its brawl: ends launch, goes on false (in place false, move 1.00, plant ''), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 39.6 at 61, meets nothing false, drops false, reason '', left over false
      the rival boosts away at 30: ends left, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 39.6 at 66, meets nothing false, drops false, reason '', left over false
      ... the switch off: ends left, goes on false (in place false, move 1.00, plant ''), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 0.0 at -1, meets nothing false, drops false, reason 'brawl left', left over false
      ... at 6, still winding: ends left, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 39.6 at 66, meets nothing false, drops false, reason '', left over false
      apart, then 2.5 bh: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 39.6 at 66, meets nothing false, drops false, reason '', left over false
      apart, then 3.5 bh: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 0.0 at -1, meets nothing true, drops false, reason '', left over false
      apart, then his light: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 2.8 at 43, lands 39.6 at 61, meets nothing false, drops false, reason '', left over false
      ... the switch off: ends apart, goes on false (in place false, move 1.00, plant ''), stages [[12, "1"], [28, "2"]], took 9.2 at 43, lands 0.0 at -1, meets nothing false, drops false, reason 'brawl apart', left over false
      apart at 2, then his medium: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"]], took 23.0 at 26, lands 0.0 at -1, meets nothing false, drops false, reason '', left over false
      apart at 20, then his medium: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 23.0 at 43, lands 39.6 at 61, meets nothing false, drops false, reason '', left over false
      apart at 20, then his heavy: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 55.2 at 59, lands 0.0 at -1, meets nothing false, drops false, reason '', left over false
      apart at 2, then his grab: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"]], took 49.3 at 68, lands 0.0 at -1, meets nothing false, drops false, reason '', left over false
      the rival's flight strike X: ends flight, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 61.7 at 40, meets nothing false, drops false, reason '', left over false
      ... the switch off: ends flight, goes on false (in place false, move 1.00, plant ''), stages [[12, "1"], [28, "2"]], took 28.8 at 40, lands 0.0 at -1, meets nothing false, drops false, reason 'brawl flight', left over false
      his own boost-away: ends left, goes on false (in place false, move 1.00, plant ''), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 0.0 at -1, meets nothing false, drops false, reason 'brawl left', left over false
      apart, then his own dodge: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 0.0 at -1, meets nothing false, drops true, reason '', left over false
      apart, then his own guard: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 0.0 at -1, meets nothing false, drops true, reason '', left over false
ok    C5, the right stick: the rival boosts away and the charge goes on in place at 0.5 of his speed; let go it closes in and lands (at 66) for what the same hold does in a brawl (39.6); with the switch off the brawl's end clears it
ok    ... one still winding goes on too, on the same clock: its stages come on the ticks they do in a brawl ([[12, "1"], [28, "2"]]), and it's said to start once
ok    ... let go at stage 2 it reaches 2.5 bh (at 66) and not 3.5: chargeClose's firstBh, as in a brawl
ok    ... a brawl started again takes it back with its armour: a light does 2.8 of 9.2 and the charge lands (at 61); with the switch off there's nothing to land
ok    ... a medium landing before tick 28 stops it (at 26), and one after doesn't (at 43)
ok    ... a heavy stops it, and a grab before it's full
ok    ... the rival's flight strike from the brawl doesn't end it: it meets him, as a stick strike held anywhere does; with the switch off he's hit
ok    ... his own boost-away, dodge or guard still drops it
ok    ... and nothing of it is left over afterwards, however it ended
ok    ... kept through the same endings as B's (flight, signature, left, burst, apart, walk, idle, zip, beam), and no send, set piece or break (launch, knockback, perfect_block, reversal, break, finisher, double, countered); none with the switch off
ok    ... and either hand's is said to be held in place as its brawl ends (charge_plant), so the picture and the pad know
ok    a charge lost with its brawl says so on its wind-up's end, and how the brawl ended ('brawl left', 'brawl apart')
      the beam held, apart at 40: ends apart, still held true, fires at 87
      ... he boosts away: ends left, still held true, fires at 87
      ... his flight strike X: ends flight, still held true, fires at 87
      ... the switch off: ends apart, still held true, fires at 87
      ... apart at 12, then his heavy: ends apart, still held true, fires at -1
ok    a beam held on RB and the stick lives through a brawl's end, switch or no switch, and fires when he lets go (at 87)
ok    ... the control: the rival's heavy landing on the same hold ends it, and nothing fires
GRAB CHARGE: 0 check(s) failed
```

Orb's full state (--trial):

```
      the hold let go in its brawl: ends launch, goes on false (in place false, move 1.00, plant ''), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 39.6 at 61, meets nothing false, drops false, reason '', left over false
      the rival boosts away at 30: ends left, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 39.6 at 66, meets nothing false, drops false, reason '', left over false
      ... the switch off: ends left, goes on false (in place false, move 1.00, plant ''), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 0.0 at -1, meets nothing false, drops false, reason 'brawl left', left over false
      ... at 6, still winding: ends left, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 39.6 at 65, meets nothing false, drops false, reason '', left over false
      apart, then 2.5 bh: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 20.9 at 79, meets nothing false, drops false, reason '', left over false
      apart, then 3.5 bh: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 0.0 at -1, meets nothing true, drops false, reason '', left over false
      apart, then his light: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 2.8 at 43, lands 39.6 at 61, meets nothing false, drops false, reason '', left over false
      ... the switch off: ends apart, goes on false (in place false, move 1.00, plant ''), stages [[12, "1"], [28, "2"]], took 9.2 at 43, lands 0.0 at -1, meets nothing false, drops false, reason 'brawl apart', left over false
      apart at 2, then his medium: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"]], took 23.0 at 26, lands 0.0 at -1, meets nothing false, drops false, reason '', left over false
      apart at 20, then his medium: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 23.0 at 43, lands 39.6 at 61, meets nothing false, drops false, reason '', left over false
      apart at 20, then his heavy: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 55.2 at 59, lands 0.0 at -1, meets nothing false, drops false, reason '', left over false
      apart at 2, then his grab: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"]], took 49.3 at 68, lands 0.0 at -1, meets nothing false, drops false, reason '', left over false
      the rival's flight strike X: ends flight, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 61.7 at 40, meets nothing false, drops false, reason '', left over false
      ... the switch off: ends flight, goes on false (in place false, move 1.00, plant ''), stages [[12, "1"], [28, "2"]], took 28.8 at 40, lands 0.0 at -1, meets nothing false, drops false, reason 'brawl flight', left over false
      his own boost-away: ends left, goes on false (in place false, move 1.00, plant ''), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 0.0 at -1, meets nothing false, drops false, reason 'brawl left', left over false
      apart, then his own dodge: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 0.0 at -1, meets nothing false, drops true, reason '', left over false
      apart, then his own guard: ends apart, goes on true (in place true, move 0.50, plant 'stick carried'), stages [[12, "1"], [28, "2"]], took 0.0 at -1, lands 0.0 at -1, meets nothing false, drops true, reason '', left over false
ok    C5, the right stick: the rival boosts away and the charge goes on in place at 0.5 of his speed; let go it closes in and lands (at 66) for what the same hold does in a brawl (39.6); with the switch off the brawl's end clears it
ok    ... one still winding goes on too, on the same clock: its stages come on the ticks they do in a brawl ([[12, "1"], [28, "2"]]), and it's said to start once
ok    ... let go at stage 2 it reaches 2.5 bh (at 79) and not 3.5: chargeClose's firstBh, as in a brawl
ok    ... a brawl started again takes it back with its armour: a light does 2.8 of 9.2 and the charge lands (at 61); with the switch off there's nothing to land
ok    ... a medium landing before tick 28 stops it (at 26), and one after doesn't (at 43)
ok    ... a heavy stops it, and a grab before it's full
ok    ... the rival's flight strike from the brawl doesn't end it: it meets him, as a stick strike held anywhere does; with the switch off he's hit
ok    ... his own boost-away, dodge or guard still drops it
ok    ... and nothing of it is left over afterwards, however it ended
ok    ... kept through the same endings as B's (flight, signature, left, burst, apart, walk, idle, zip, beam), and no send, set piece or break (launch, knockback, perfect_block, reversal, break, finisher, double, countered); none with the switch off
ok    ... and either hand's is said to be held in place as its brawl ends (charge_plant), so the picture and the pad know
ok    a charge lost with its brawl says so on its wind-up's end, and how the brawl ended ('brawl left', 'brawl apart')
      the beam held, apart at 40: ends apart, still held true, fires at 86
      ... he boosts away: ends left, still held true, fires at 86
      ... his flight strike X: ends flight, still held true, fires at 86
      ... the switch off: ends apart, still held true, fires at 86
      ... apart at 12, then his heavy: ends apart, still held true, fires at -1
ok    a beam held on RB and the stick lives through a brawl's end, switch or no switch, and fires when he lets go (at 86)
ok    ... the control: the rival's heavy landing on the same hold ends it, and nothing fires
GRAB CHARGE: 0 check(s) failed
```

Faults put back, one a copy (x1 the stick never carried; x2 its clock starts over; x3 it reaches as if full; x4 it winds up again in the new brawl; x5 a dropped charge leaves its request behind; x6 the label without its reason; x7 a send keeps it):

```
== x1
FAIL  C5, the right stick: the rival boosts away and the charge goes on in place at 0.5 of his speed; let go it closes in and lands (at -1) for what the same hold does in a brawl (39.6); with the switch off the brawl's end clears 
FAIL  ... one still winding goes on too, on the same clock: its stages come on the ticks they do in a brawl ([]), and it's said to start once
FAIL  ... let go at stage 2 it reaches 2.5 bh (at -1) and not 3.5: chargeClose's firstBh, as in a brawl
FAIL  ... a brawl started again takes it back with its armour: a light does 9.2 of 9.2 and the charge lands (at -1); with the switch off there's nothing to land
FAIL  ... a medium landing before tick 28 stops it (at 26), and one after doesn't (at 43)
FAIL  ... the rival's flight strike from the brawl doesn't end it: it meets him, as a stick strike held anywhere does; with the switch off he's hit
FAIL  ... his own boost-away, dodge or guard still drops it
FAIL  ... kept through the same endings as B's (), and no send, set piece or break (flight, signature, left, burst, apart, walk, idle, zip, beam, launch, knockback, perfect_block, reversal, break, finisher, double, countered); non
FAIL  ... and either hand's is said to be held in place as its brawl ends (charge_plant), so the picture and the pad know
FAIL  a charge lost with its brawl says so on its wind-up's end, and how the brawl ended ('brawl left', 'brawl apart')
GRAB CHARGE: 10 check(s) failed
== x2
FAIL  ... one still winding goes on too, on the same clock: its stages come on the ticks they do in a brawl ([[18, "1"], [34, "2"]]), and it's said to start once
FAIL  ... a brawl started again takes it back with its armour: a light does 2.8 of 9.2 and the charge lands (at 61); with the switch off there's nothing to land
FAIL  ... a medium landing before tick 28 stops it (at 26), and one after doesn't (at 43)
FAIL  ... the rival's flight strike from the brawl doesn't end it: it meets him, as a stick strike held anywhere does; with the switch off he's hit
GRAB CHARGE: 4 check(s) failed
== x3
FAIL  ... let go at stage 2 it reaches 2.5 bh (at 66) and not 3.5: chargeClose's firstBh, as in a brawl
GRAB CHARGE: 1 check(s) failed
== x4
FAIL  ... a brawl started again takes it back with its armour: a light does 9.2 of 9.2 and the charge lands (at 63); with the switch off there's nothing to land
FAIL  ... a medium landing before tick 28 stops it (at 26), and one after doesn't (at 43)
GRAB CHARGE: 2 check(s) failed
== x5
FAIL  ... and nothing of it is left over afterwards, however it ended
GRAB CHARGE: 1 check(s) failed
== x6
FAIL  a charge lost with its brawl says so on its wind-up's end, and how the brawl ended ('', '')
GRAB CHARGE: 1 check(s) failed
== x7
FAIL  ... kept through the same endings as B's (flight, signature, left, burst, apart, walk, idle, zip, beam, launch), and no send, set piece or break (knockback, perfect_block, reversal, break, finisher, double, countered); none 
GRAB CHARGE: 1 check(s) failed
```

## Old code against new: computer against computer, 8 matches of 7,200 ticks on planets 7, 12 and 3, a hash every 300

```
== old w
seed 1: 7200 ticks, charges that went on 0 (the stick's 0), hash 200120ba28c5a476
seed 2: 7200 ticks, charges that went on 0 (the stick's 0), hash 91d102b81b8d82f1
seed 3: 7200 ticks, charges that went on 0 (the stick's 0), hash a9dba117b94e8927
seed 4: 7200 ticks, charges that went on 0 (the stick's 0), hash 4518d1c38254555a
seed 5: 7200 ticks, charges that went on 0 (the stick's 0), hash 3191cf60a41792aa
seed 6: 7200 ticks, charges that went on 0 (the stick's 0), hash a4f73a498b1a0496
seed 7: 7200 ticks, charges that went on 0 (the stick's 0), hash 0180602fbae8a687
seed 8: 7200 ticks, charges that went on 0 (the stick's 0), hash d4947b73e5323d43
  new:
seed 1: 7200 ticks, charges that went on 0 (the stick's 0), hash 200120ba28c5a476
seed 2: 7200 ticks, charges that went on 0 (the stick's 0), hash 91d102b81b8d82f1
seed 3: 7200 ticks, charges that went on 0 (the stick's 0), hash a9dba117b94e8927
seed 4: 7200 ticks, charges that went on 0 (the stick's 0), hash 4518d1c38254555a
seed 5: 7200 ticks, charges that went on 0 (the stick's 0), hash 3191cf60a41792aa
seed 6: 7200 ticks, charges that went on 0 (the stick's 0), hash a4f73a498b1a0496
seed 7: 7200 ticks, charges that went on 0 (the stick's 0), hash 0180602fbae8a687
seed 8: 7200 ticks, charges that went on 0 (the stick's 0), hash d4947b73e5323d43
SAME (192 hashes)
== oldo wo
seed 1: 7200 ticks, charges that went on 0 (the stick's 0), hash 6f09420772a05fed
seed 2: 7200 ticks, charges that went on 0 (the stick's 0), hash 0373a07028a52660
seed 3: 7200 ticks, charges that went on 0 (the stick's 0), hash 8487ebdd303e2cb1
seed 4: 7200 ticks, charges that went on 0 (the stick's 0), hash c7bd48a56de71484
seed 5: 7200 ticks, charges that went on 0 (the stick's 0), hash db95d6d4142f36f9
seed 6: 7200 ticks, charges that went on 0 (the stick's 0), hash 656970613fec2cdb
seed 7: 7200 ticks, charges that went on 0 (the stick's 0), hash 309052feab026df5
seed 8: 7200 ticks, charges that went on 0 (the stick's 0), hash 5e92096699f0cc6e
  new:
seed 1: 7200 ticks, charges that went on 0 (the stick's 0), hash 6f09420772a05fed
seed 2: 7200 ticks, charges that went on 0 (the stick's 0), hash 0373a07028a52660
seed 3: 7200 ticks, charges that went on 0 (the stick's 0), hash 8487ebdd303e2cb1
seed 4: 7200 ticks, charges that went on 0 (the stick's 0), hash c7bd48a56de71484
seed 5: 7200 ticks, charges that went on 0 (the stick's 0), hash db95d6d4142f36f9
seed 6: 7200 ticks, charges that went on 0 (the stick's 0), hash 656970613fec2cdb
seed 7: 7200 ticks, charges that went on 0 (the stick's 0), hash 309052feab026df5
seed 8: 7200 ticks, charges that went on 0 (the stick's 0), hash 5e92096699f0cc6e
SAME (192 hashes)
```

(`old w` is main's data, `oldo wo` Orb's full state.)

## stick_check's dodge rows

```
[w]
      dodged while held, grabCharge off: 0 hits, charge 0, goes on false, open 17 more ticks, exchange false
ok    a dodge while it's held makes it miss (grabCharge off)
ok    ... and he's open for 0.33 s (17)
      dodged while held, grabCharge on: 0 hits, charge 0, goes on true, open -57 more ticks, exchange false
ok    with grabCharge on, his rival's dodge away doesn't take a charge he's still holding, and he isn't open
      dodged at the release, grabCharge on: 0 hits, charge 0, goes on false, open 17 more ticks, exchange false
ok    a dodge timed to the release makes it miss (grabCharge on)
ok    ... and he's open for 0.33 s (17)
STICK: 0 check(s) failed
[wo]
      dodged while held, grabCharge off: 0 hits, charge 0, goes on false, open 17 more ticks, exchange false
ok    a dodge while it's held makes it miss (grabCharge off)
ok    ... and he's open for 0.33 s (17)
      dodged while held, grabCharge on: 0 hits, charge 0, goes on true, open -57 more ticks, exchange false
ok    with grabCharge on, his rival's dodge away doesn't take a charge he's still holding, and he isn't open
      dodged at the release, grabCharge on: 0 hits, charge 0, goes on false, open 17 more ticks, exchange false
ok    a dodge timed to the release makes it miss (grabCharge on)
ok    ... and he's open for 0.33 s (17)
STICK: 0 check(s) failed
```

## QA's reader on 12 computer matches

```
how the charges ended: { "released": 61, "missed": 11, "stopped by a blow": 9, "lost (brawl signature)": 1 }
```

## Gates

```
[mainb]
exit 0 errors 0 fails 0 259s grab_charge_check_gd_--_--ci | GRAB CHARGE: 0 check(s) failed
exit 0 errors 0 fails 0 227s two_states_check_gd | PASS  0 failure(s)
exit 0 errors 0 fails 0 41s fights_check_gd_--_--ci | FIGHTS: 0 check(s) failed
exit 0 errors 0 fails 0 92s replay_xproc_check_gd | PASS  6 replays from 2 recording processes, each played in a fresh process: Hard fe94b61fd9f64860, Easy 43263f9664656d
exit 0 errors 0 fails 0 94s fork_check_gd | FORK: 0 check(s) failed
exit 0 errors 0 fails 0 780s parity_gd | golden check passed
exit 0 errors 0 fails 0 257s beam_trial_check_gd_--_--ci | BEAM TRIAL: 0 check(s) failed
exit 0 errors 0 fails 0 141s horde_lone_check_gd | HORDE LONE: 0 check(s) failed
exit 0 errors 0 fails 0 734s horde_check_gd | HORDE: 288 check(s), 0 failed
exit 0 errors 0 fails 0 29s press_decides_check_gd | PRESS: 0 check(s) failed
exit 0 errors 0 fails 0 41s chase_tap_check_gd | CHASE: 0 check(s) failed
exit 0 errors 0 fails 0 569s hold_answer_check_gd | HOLD ANSWER: 0 check(s) failed
exit 0 errors 0 fails 0 109s sigafter_probe_gd_--_--ci | SIGAFTER: 0 check(s) failed
exit 0 errors 0 fails 0 42s rollback_check_gd_--_--setup=trial_--seeds=2_--ticks=900_--hash-every=30_--profi | PASS  2 sessions, 120 confirmed-tick hash comparisons, 0 fa
exit 0 errors 0 fails 0 71s rollback_check_gd_--_--right-stick_--seeds=1_--ticks=300_--profiles=lan_p80j | PASS  2 sessions, 1200 confirmed-tick hash comparisons, 0 failu
exit 0 errors 0 fails 0 73s rollback_check_gd_--_--ai_--seeds=1_--ticks=600_--profiles=lan_p120_far | PASS  3 AI sessions, 0 reached a KO, 1 also matched the AI's own str
exit 0 errors 0 fails 0 104s rollback_check_gd_--_--seeds=1_--ticks=300_--profiles=lan_p80j_p200 | PASS  3 sessions, 1800 confirmed-tick hash comparisons, 0 failure(s)
exit 0 errors 0 fails 0 113s desync_check_gd_--_--setup=trial_--seeds=auto_--ticks=720_--profiles=lan | PASS  5 runs, 11 checkpoints matched, 0 failure(s)
exit 0 errors 0 fails 0 16s brawl_check_gd | brawl check passed
exit 0 errors 0 fails 0 432s determinism_gd | determinism passed
exit 0 errors 0 fails 0 7s full_send_haptic_test_gd | full_send_haptic_test: 14 checks, 0 failed
exit 0 errors 0 fails 0 7s haptics_test_gd | haptics_test: 80 checks, 0 failed
exit 0 errors 0 fails 0 401s anim_check_gd_--_--set=push | ANIM CHECK SET PUSH: 0 failed
exit 0 errors 0 fails 0 32s hub_test_gd | hub_test: 62 checks, 0 failed
exit 0 errors 0 fails 0 25s impact_haptics_test_gd | impact_haptics_test: 58 checks, 0 failed
exit 0 errors 0 fails 0 7s push_stick_test_gd | push_stick_test: 34 checks, 0 failed
exit 0 errors 0 fails 0 8s stage_haptics_test_gd | stage_haptics_test: 30 checks, 0 failed
exit 0 errors 0 fails 0 7s stick_feel_test_gd | stick_feel_test: 142 checks, 0 failed
exit 0 errors 0 fails 0 7s strike_hub_test_gd | strike_hub_test: 63 checks, 0 failed
[orbb]
exit 1 errors 0 fails 55 359s grab_charge_check_gd_--_--ci | GRAB CHARGE: 55 check(s) failed
exit 0 errors 0 fails 0 51s rollback_check_gd_--_--setup=pileon_--seeds=1_--ticks=600_--hash-every=30_--prof | PASS  2 sessions, 80 confirmed-tick hash comparisons, 0 fai
exit 0 errors 0 fails 0 17s brawl_check_gd | brawl check passed
exit 0 errors 0 fails 0 940s horde_check_gd_--_--trial | HORDE: 289 check(s), 0 failed
```

In `orbb`, `grab_charge_check` failed 55 rows because it named no mode and played a Pile-On. It names it now, and passes there (above).

## My other stick and charge checks, on both states

| Check | Time | Main's data | Orb's state | Plan | Stale or a fault |
| :--- | ---: | :--- | :--- | :--- | :--- |
| `stick_check` | 60 s | ok | **1 red** | keep | not read yet |
| `a_press_check` | 16 s | ok | ok | keep |  |
| `brink_fair_check` | 139 s | ok | ok | keep |  |
| `flick_keep_check` | 19 s | ok | ok | keep |  |
| `flight_strike_check` | 55 s | ok | ok | keep |  |
| `full_send_check` | 14 s | ok | ok | keep |  |
| `press_answers_check` | 18 s | ok | ok | keep |  |
| `reads_check` | 19 s | ok | ok | keep |  |
| `refusal_reasons_check` | 19 s | ok | ok | keep |  |
| `stance_check` | 21 s | ok | ok | keep |  |
| `stick_lunge_check` | 17 s | ok | ok | keep |  |
| `strike_stages_check` | 19 s | ok | ok | keep |  |
| `sure_reach_check` | 16 s | ok | ok | keep |  |
| `beam_move_check` | 9 s | ok | ok | beam |  |
| `push_mode_check` | 16 s | ok | ok | beam |  |

## What failed

- `stick_check`, orb: 1 row(s) failed
    - ... and he's open for 0.33 s (-57)

## The second version: a charge planted at range is taken in by a new brawl

2026-12-13, on `dd95bc81b` plus `full-mark.patch` (the same `sim/` and `data/` as `f53caca62`, where full-mark has landed). One Godot process at a time, below normal priority, headless, a fresh data folder each run. "Orb's state" is `node tools/orb-state.mjs` on a scratch copy, 26 keys.

**The fault, without any version of this patch** (`755b158ba` plus full-mark, `grabCharge` on, staged): the right stick held from 8 bh, the rival put in reach and pressing X at 20, 34 or 50. `stick_refused` "late" on the tick the brawl begins, and nothing lands, all three times. B in the same three lands 55.2, 92.1 and 92.1.

**The three new rows:** red on the first version of this patch, green on the second.

**QA's match** (`qa/godot/charge_players.gd -- 1 1 --hand=stick --place=plain --level=easy`, Orb's state, the script as QA had it that evening, not committed):

| | First version | Second |
| :--- | ---: | ---: |
| Charges begun | 124 | 151 |
| Refused as "late" | 4 | 0 |
| Reached full | 75 | 94 |
| "Gone with no word from the sim" | 24 | 29 |

It's one match each, and the two play out differently after the first charge that's saved, so only the second row is a comparison. The last row is what charge-causes is for.

**Computer matches,** with full-mark only against with this too: 4 of two minutes on main's data (96 hashes) and 8 on Hard in Orb's state (192 hashes), all identical.

| Check | Data | Result |
| :--- | :--- | :--- |
| `grab_charge_check -- --ci` | Main's | Pass |
| `grab_charge_check -- --ci --trial` | Orb's state | Pass |
| `stick_check` | Both | Pass |
| `strike_stages_check`, `stick_lunge_check`, `flight_strike_check`, Audio's `brawl_check` | Main's | Pass |
| `rollback_check`: the right stick; the trial setup; the trial setup with the right stick | Main's | Pass |

**A slip:** the trial rollback was first run on the Orb-state copy, where it refuses to start. The results above are from main's data.

**Not run again:** `parity`, `determinism`, `horde_check`.
