# The chase chain row with the trial switches on (Encounter, 2026-11-30)

Camera's record `docs/camera/runs/e3050aa0/chase/`: `chase_rush_check`'s row "seed 2, 0 after the send, 4 taps, share 0.7" fails with all eleven trial switches on (UPPERCUT, 1 catch) and passes with them off (PROP SMASH, 4 catches). The EP's brief: name the switch, give the cause, and say whether it's a regression or the check's assumption.

**How:**
- The probe (`chrec/ch_probe.py.txt`) is the check copied so it runs only that row, printing the send's plan, its candidates and the chase cues.
- Each switch was turned on alone with `tools/trial-switches.mjs` `applyRows`, the rows it needs included (`chrec/ch_runs.sh.txt`).
- Every run went through `tools/godot-run.sh`, with a fresh data folder, below normal, one Godot at a time.

## The switch: `landmark_swing`, alone
- **Every other row leaves the send a PROP SMASH with 4 catches:** `grab_charge`, `beam_trial`, `beam_trial` with `beam_segments`, `ballistic_shots`, `ballistic_shots` with `flee_rules`, `brawl_hits`, `music`, `look_profiles`, `split_line_choice` and `dev_keys` (`chrec/by-switch.txt`).
- **Turned on alone, `landmark_swing` gives the failing result:** UPPERCUT, 1 catch.
- **The same on 9c2cce86:** none 4 catches, `landmark_swing` 1, all 1.

## The cause
**The swing's bonus picks the send.**
- `launch.json` `landmarkFit` gives a no-target candidate whose flight lasts the swing's turn a bonus: town 20, city 40 (Game Design's ring-any-angle section 16a).
- At seed 2's send, UPPERCUT has no target and fits a town behind the fight, so it scores 43 + 20 = 63 and beats PROP SMASH's 44.

**The chain breaks after an UPPERCUT send, whatever the switch.**
- At the chase's first catch, high in the air, the planner's own pick is DRIVE DOWN (44, against UPPERCUT's 17). It drives him to the ground, and he lands (tick 122) before the check's next tap (55 ticks after the last).
- The chain ends at one catch.
- After a PROP SMASH send he's lower, the first catch picks UPPERCUT, and all four taps catch.

**The same scene over seeds 1 to 8** (`chrec/seeds-*.txt`):
- **Off:** five seeds send an UPPERCUT and catch once; seeds 2, 3 and 8 send a PROP SMASH and catch four times.
- **`landmark_swing` on:** all eight send an UPPERCUT and catch once.

## The verdict
- **Not a fault in the landmark swing:** it does what section 16a asks.
- **The row's `catches >= taps - 1` holds only when the send is a PROP SMASH.** That's seed 2's send with the swing off, and five of eight seeds already fail it with every switch off.
- **It's the check's assumption.** The case for Camera: the chain row should read the send's plan, and expect the chain only after a send that keeps him up. Or, since it tests the chase rig, it should pin the swing off for that row, as it pins the chase tap and the arc (`DirSwing.setLmForce(0)`).
- **For Game Design, a feel question rather than a bug:** with the swing on, a heavy send that opens a chase is almost always an UPPERCUT, and that chase ends at one catch. The swing's bonus and the multi-catch chase pull against each other.
