# chase-keep-up-cam: Camera's half of chase-keep-up (park, 2026-11-30, on main b612d92a)

This lands with Encounter's `docs/director/pending/chase-keep-up/` (re-cut, `chase-keep-up.diff` sha1 75570239). It covers the EP's three items: the opening jolt, the chase rule's rows in `chase_rush_check`, and a reading of the view's comfort.

## Apply
On main b612d92a, after `chase-keep-up.diff`:
`git -c core.autocrlf=false apply chase-keep-up-cam.patch`

`git apply --check` is clean on b612d92a. It touches only `render/camera/split_rig.gd`, `render/camera/camera_params.gd` and `render/camera/tests/chase_rush_check.gd`. No sim file, no data file.

## 1. The opening jolt: eased, not a ceiling
**The fault.** In the row "energy model, base, seed 1, 20 after the send, 1 taps, share 0.7", the jolt was 0.048 at tick 255 in an opening, against the energy model's 0.03.
- The readable rule's floor on the one view's zoom (`_rd_on`) switched off for the rival the tick he sped up.
- The one view's zoom target came out 27% in one tick, 0.595 to 0.437.
- vkeep's clamp moved its height target 73 units with it.
- The jump was 0.043 of the width, just under the 0.05 that `M_YJOLT` eases. So it went through as a one-tick step: the shared view moved +54 against its −19 a tick.

**The fix.** The floor lets go over `READ_RELEASE` (0.3 s, the same as `READ_AFTER`), eased, when only a body's own slowness lapses.
- A shot of its own (a peak, a reveal, a turn, a wide, the intro, a fold) still drops it at once, as before.
- The rule switching on is as it was.

**The result.** That row's jolt is 0.016, and the energy model's limit of 0.03 holds with no known ceiling added.

## 2. The chase rule's rows
`_chainRow`: the landmark swing forced off and on (`DirSwing.setLmForce`, restored to −1 after), seeds 1 to 8. Each chain is four presses 55 ticks apart after the send, using Encounter's probe's setup. That is 64 chains and 128 checks.

| Mode | What it asserts |
| :--- | :--- |
| X and Y | **a neutral stick never sends him down:** no free launch (UPPERCUT, DRIVE DOWN, CRATER SLAM, SMASH ACROSS) goes down. An aimed one keeps its score whatever its direction. **Catches ≥ taps − 1,** unless the chain ended at an aimed catch |
| B2 (the second press is B) | **ends the chain** (2 catches) and **sends him down** |
| down2 (the stick held down through the second press) | **sends him down**, and the second press catches |

- **"Down":** his vertical speed on the launch plan's tick is under −50, as Encounter's probe reads it.
  - A read 16 ticks later was wrong: a drive-down had already bounced off the ground by then, and an aimed smash was falling into its prop.
- **The old chain row** ("seed 2, 0 after the send, 4 taps") gets the same aimed-catch exception. With every switch on, its send is an UPPERCUT, and two aimed PROP SMASH catches end it.

**Open, for Game Design: does a held-down stick end the chain?**
- After a PROP SMASH send (swing off, seeds 2, 3 and 8), the held stick drives him down. Then the chain goes on once it's let go: two more neutral catches, 4 in all. Encounter's re-cut README (c) says the same.
- `STICK_ENDS_CHAIN` (off) holds that assert. Turning it on is one line, if it's ruled so and Encounter changes the chase.

## 3. The view's comfort (`runs/comfort.txt`)
The same 64 chains without chase-keep-up (`runs/chase-rows-without-chase-keep-up.txt`) and with it.

- **The first catch doesn't get higher.** It's at the same place either way: 396 above the player after an UPPERCUT send, 92 after a PROP SMASH. The send is unchanged. What the park changes is the catches after it, which keep him up.
- **Every chain stays in the one view:** no split, nobody off the picture, before or after.
- **He's drawn smaller as the view widens to hold him up there.** The smallest body falls from 0.096 to 0.081 of the height (58 px at 720p), against the pixel floor's 0.032 and the readable 0.10.

| Measure | Before | After | Limit |
| :--- | :--- | :--- | :--- |
| Step | 0.055 | at most 0.061 | 0.30 |
| Jolt | 0.006 | at most 0.026 | 0.10 |
| Zoom rate (e-folds a second) | at most 1.33 | at most 1.23 | |

- **Reading:** within the view's comfort. The cost is size, not motion.

## Proof
All runs: headless, through `tools/godot-run.sh`, a fresh data folder each, below normal priority, one Godot at a time (`runs/*.sh.txt`).

| Run | Result |
| :--- | :--- |
| `chase_rush_check`, b612d92a + chase-keep-up + this park, switches off (`runs/chase-switches-off.txt`) | **258 checks passed** |
| The same with all eleven trial switches on (`runs/switches-on.txt`, `runs/chase-switches-on.txt`) | **258 checks passed** |
| The new rows on 87b429e8 without chase-keep-up (the same game code as b612d92a) | 47 failed. The rows test the rule |
| The other 17 camera checks and split_sweep at standard, switches off (`runs/suite-switches-off.txt`) | **all pass.** That run's chase line is the rows' first draft with the late down read, superseded by the line above |
| The camera suite on the first cut of chase-keep-up, 87b429e8 (`runs/suite-first-cut-87b429e8.txt`) | **all 18 and split_sweep pass** |

- **The golden:** not run. This park changes only `render/camera/`, which reads the sim and never writes it. Encounter's parity run (golden passed) covers the sim change.
