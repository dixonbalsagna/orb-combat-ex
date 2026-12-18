# Camera's checks name "horde" (park, not landed)

**What it fixes.** In Orb's state `data/fight/horde.json` is on, so a match whose setup does not name `"horde"` plays a Pile-On (`sim/core/sim.gd`: `setup.get("horde", SimHorde.enabled())`). Eleven of Camera's checks failed in Orb's state for that reason alone. split_sweep was worse: its many-pane tick read `S.horde.mark[k]` past the end of the list and flooded the log.

**Files.** One patch, `horde-rows.patch`, against HEAD 45cff7fc0 (calm-sweep in):
- **The 18 checks in Tools' baseline** (chase_rush, cross_ko, cut_register, launch_shots, own_pane, peak_retry, peak_shot, reduced_pan_cap, reset_frame, split_share, split_vision, struggle_far, struggle_view, swing_fight, swing_places, swing_read, swing_real, swing_shot). Each match setup gets `"horde": false`. A setup handed in from elsewhere gets `.merged({"horde": false})`. own_pane gets `main._match_setup(seed).merged(...)`, as Rendering's fix did. The first changed line in each file carries the reason as a comment.
- **split_sweep.gd.** The same for its 8 setups.
- **split_rig.gd.** The guard in `_many_pane_tick`: `k < S.horde.mark.size()` before reading the mark.
- **Three check fixes the duel showed in Orb's state** (results.txt has the numbers):
  - `launch_shots_check`: a step out of a sliver's camera counts as fresh, like the sliver itself. The 0.0477 zoom jolt was the sliver's camera meeting the one view at a slam's end, and the picture on the screen was smooth.
  - `split_sweep`: the beam trial's struggle joining an open split is exempt from the 0.8 s dwell, as a slam is. The join is by design (the EP, 2026-11-28).
  - `split_sweep`'s bounce row (the EP's ruling): a full-length match that never bounces reads the next seeds of the same match, until one bounces, at most 8 seeds in all (`BOUNCE_SEEDS`, `_bounce_seek`), as Simulation reads its event rows. A match that bounces reads as before.
- **`tools/horde-default.json`.** Camera's 18 entries come out of `known` (50 to 32 on HEAD 45cff7fc0); the lint passes on HEAD with the patch. **Tools' file: granted by the EP, 2026-12-17.** Without these lines the patch still works; the lint only warns that 18 entries are clean.

**Results.**
- Every check passes in both states.
- In Orb's state split_sweep's seed 3 at pitch 49 lands 14 times and never bounces; the row reads seed 4 (1 bounce, 1 push).
- The runs were on 668ff5dac and on HEAD 58584b237 (Orb's state). HEAD's only camera change since 668ff5dac is calm-sweep, which acts in a one-player Pile-On, and every one of these checks is a duel. results.txt has the runs.

**Not changed.** No behaviour of the camera. The guard only stops a read past the end of the list.
