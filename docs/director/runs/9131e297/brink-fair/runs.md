# A fair contest on the brink: the runs (Encounter, 2026-12-13)

On `9131e2978` with the [park](../../../pending/brink-fair/) laid over it. Headless, below-normal priority, 2 Godot programs at most.

## brink_fair_check

Main's data:

```
ok    staged: a finisher starts and its contest opens, with a person and with the computer on the brink
ok    the data: a person's presses aren't scored, and the chance is 0.35
ok    a person who presses nothing holds on in 59 of 200 (28 to 42 in 100), at 0.35, and no press is announced (0)
ok    a person who mashes holds on in 59 of 200 (28 to 42 in 100), at 0.35, and no press is announced (0)
ok    a person who hits every beat holds on in 59 of 200 (28 to 42 in 100), at 0.35, and no press is announced (0)
ok    ... and it's the same contests, whatever they press
ok    the rule before it: 8, 8 and 39 of 80 held on (nothing, mash, every beat): none is inside the band, so these rows can fail
ok    ... and the presses that hit every beat did reach it (240 hits of 240)
ok    the computer on the brink ends each of 80 the same under either rule, to the hash (30 held on, 148 presses)
ok    a minute past 6:00 takes 0.10 off it (0.244)
ok    a Rally takes 0.10 off it (0.25)
ok    past the time cap nobody holds on (0.00)
ok    over a network, 4 contests between two PCs, the one on the brink mashing: both end as a straight run of the same presses does, at 0.35 (1 held on; 154 rollbacks inside an open contest)
ok    ... and one whose player leaves in the middle of it: the computer has the slot on both, and the contest stays the person's ([false, 0.35])
ok    ... the control: with the old rule on one PC only, 4 of 4 part
BRINK FAIR: 0 check(s) failed
```

Orb's full state:

```
ok    staged: a finisher starts and its contest opens, with a person and with the computer on the brink
ok    the data: a person's presses aren't scored, and the chance is 0.35
ok    a person who presses nothing holds on in 59 of 200 (28 to 42 in 100), at 0.35, and no press is announced (0)
ok    a person who mashes holds on in 59 of 200 (28 to 42 in 100), at 0.35, and no press is announced (0)
ok    a person who hits every beat holds on in 59 of 200 (28 to 42 in 100), at 0.35, and no press is announced (0)
ok    ... and it's the same contests, whatever they press
ok    the rule before it: 8, 8 and 39 of 80 held on (nothing, mash, every beat): none is inside the band, so these rows can fail
ok    ... and the presses that hit every beat did reach it (240 hits of 240)
ok    the computer on the brink ends each of 80 the same under either rule, to the hash (30 held on, 148 presses)
ok    a minute past 6:00 takes 0.10 off it (0.244)
ok    a Rally takes 0.10 off it (0.25)
ok    past the time cap nobody holds on (0.00)
ok    over a network, 4 contests between two PCs, the one on the brink mashing: both end as a straight run of the same presses does, at 0.35 (1 held on; 154 rollbacks inside an open contest)
ok    ... and one whose player leaves in the middle of it: the computer has the slot on both, and the contest stays the person's ([false, 0.35])
ok    ... the control: with the old rule on one PC only, 4 of 4 part
BRINK FAIR: 0 check(s) failed
```

Faults put back, one a copy (x1 presses still read; x2 who is a person asked again as it ends; x3 the computer gets the person's chance; x4 the time's tilt left out):

```
== x1
BRINK FAIR: 2 check(s) failed
FAIL  a person who hits every beat holds on in 59 of 200 (28 to 42 in 100), at 0.35, and no press is announced (600)
FAIL  a person who mashes holds on in 59 of 200 (28 to 42 in 100), at 0.35, and no press is announced (2200)
== x2
BRINK FAIR: 1 check(s) failed
FAIL  ... and one whose player leaves in the middle of it: the computer has the slot on both, and the contest stays the person's ([false, 0.08])
== x4
BRINK FAIR: 1 check(s) failed
FAIL  a minute past 6:00 takes 0.10 off it (0.350)
== x3
BRINK FAIR: 1 check(s) failed
FAIL  the computer on the brink ends each of 80 the same under either rule, to the hash (31 held on, 0 presses)
```

## Computer against computer, old code against new

To the K.O., the same to the line (every contest, and a hash every 300 ticks):

```
seed 11: ended at 22261 (KO true), contests 1, held on 0, hash e47dd730ab0bf4d8
seed 12: ended at 26882 (KO true), contests 2, held on 1, hash fed0cc5fc4116a6a
seed 13: ended at 21275 (KO true), contests 1, held on 0, hash fa11f975c66e4194
seed 14: ended at 23199 (KO true), contests 3, held on 2, hash b77755c704335026
seed 15: ended at 21033 (KO true), contests 2, held on 1, hash 9446a712aa0f833f
seed 16: ended at 23674 (KO true), contests 1, held on 0, hash 5630a52cf1025249
```

And 8 matches of 7,200 ticks on planets 7, 12 and 3: 192 hashes, the same.

## Gates

```
[main]
exit 0 errors 0 fails 0 239s two_states_check_gd | PASS  0 failure(s)
exit 0 errors 0 fails 0 50s brink_act_check_gd | BRINK ACT: 0 check(s) failed
exit 0 errors 0 fails 0 136s flee_check_gd | FLEE: 0 check(s) failed
exit 0 errors 0 fails 0 42s fights_check_gd_--_--ci | FIGHTS: 0 check(s) failed
exit 0 errors 0 fails 0 229s cross_end_check_gd | CROSSEND: 0 check(s) failed
exit 0 errors 0 fails 0 777s parity_gd | golden check passed
exit 0 errors 0 fails 0 6s load_split_gd | ok: the director is a load of its own, SimDir's calls are all in their scripts, and the core and the world call it by na
exit 0 errors 0 fails 0 92s replay_xproc_check_gd | PASS  6 replays from 2 recording processes, each played in a fresh process: Hard 44d0391a02b0fc62, Easy b4ef8a8b263860
exit 0 errors 0 fails 0 16s flee_brink_check_gd | FLEE BRINK: 0 check(s) failed
exit 0 errors 0 fails 0 26s ending_check_gd | ENDING: 0 check(s) failed
exit 0 errors 0 fails 0 14s push_mode_check_gd | PUSH MODE: 0 check(s) failed
exit 0 errors 0 fails 0 69s match_end_check_gd | MATCH END: 0 check(s) failed
exit 0 errors 0 fails 0 101s horde_lone_check_gd | HORDE LONE: 0 check(s) failed
exit 0 errors 0 fails 0 88s rollback_check_gd_--_--seeds=1_--ticks=300_--profiles=lan_p80j_p200 | PASS  3 sessions, 1800 confirmed-tick hash comparisons, 0 failure(s)
exit 0 errors 0 fails 0 68s rollback_check_gd_--_--ai_--seeds=1_--ticks=600_--profiles=lan_p120_far | PASS  3 AI sessions, 0 reached a KO, 1 also matched the AI's own str
exit 0 errors 0 fails 0 110s rollback_check_gd_--_--takeover=150_--seeds=1_--ticks=300_--profiles=lan_p120 | PASS  4 sessions, 2400 confirmed-tick hash comparisons, 0 fai
exit 0 errors 0 fails 0 96s desync_check_gd_--_--setup=trial_--seeds=auto_--ticks=720_--profiles=lan | PASS  5 runs, 11 checkpoints matched, 0 failure(s)
exit 0 errors 0 fails 0 360s determinism_gd | determinism passed
[orb]
exit 0 errors 0 fails 0 31s ending_check_gd | ENDING: 0 check(s) failed
exit 0 errors 0 fails 0 128s brink_fair_check_gd | BRINK FAIR: 0 check(s) failed
exit 0 errors 0 fails 0 42s rollback_check_gd_--_--setup=pileon_--seeds=1_--ticks=600_--hash-every=30_--prof | PASS  2 sessions, 80 confirmed-tick hash comparisons, 0 fai
exit 0 errors 0 fails 0 162s horde_lone_check_gd | HORDE LONE: 0 check(s) failed
```
