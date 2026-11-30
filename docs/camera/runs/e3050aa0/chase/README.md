# chase_rush_check on main e3050aa0, trial switches off and on

Camera, 2026-11-30, the EP's A2 job 1 (docs/ep/reviews/A2-sprint.md row 1). `render/camera/tests/chase_rush_check.gd` ran on two `git archive` copies of e3050aa0. Each run went through `tools/godot-run.sh`, headless, with its own fresh data folder (`--fresh`), at below-normal priority and one Godot at a time (`chase_job.sh`).

- **Switches off:** main as committed. All 130 checks pass, exit 0 (`chase-switches-off.txt`).
- **Switches on:** all eleven rows of `tools/trial-switches.json` flipped with the tool's own `applyRows` (`switches-on.txt`). It ran 130 checks with 1 failure, exit 1 (`chase-switches-on.txt`).
- **The failure:** in the row "seed 2, 0 after the send, 4 taps, share 0.7", the chain caught him 1 time. The check's limit is at least taps minus 1, which is 3. With the switches on, that send plays as an UPPERCUT with one catch; off, it was a PROP SMASH with four. This is a check on the fight's chain, not one of the camera's picture limits. Which switch causes it was not looked for, and nothing was fixed.
- **Within limits on both runs:** every step and jolt, the player off his picture, flaps and slam doors. The sharpest with the switches on is an ordinary send at top power: step 0.180 and jolt 0.105, against that row's limits of 0.25 and 0.12.
