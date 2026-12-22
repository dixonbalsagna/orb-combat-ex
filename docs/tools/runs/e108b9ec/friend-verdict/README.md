# friend-verdict: the friend read is red unless the reading is PASS (Tools, 2026-12-21; Legal RL-489)

Apply `friend-verdict.patch` on main. Not needed for the next copy.

- A new last step turns the run red unless the analyser says PASS: primary at most 2.5, the area-15% and two-second-memory readings at most 3.
- A run given `expect_pack_hash` is also red unless the required span is whole (RL-463). The packed files are already compared first, and a difference stops the run.
- A run with no hash can end green on a PASS, but the run list names it **PROBE** and the step says it clears nothing.
- The kept artifact now also holds `analysis.json` (the per-frame reading) and `match.json` (the match's key presses, no picture), so a stretch can be traced with `tools/flash/stretch_causes.gd`. **Legal may want to know of these two**; they are numbers, and are kept one day like the rest.

The hash to give is the `pack file list hash` line of the friend build's record on Orb's PC. There is no such record yet: the friend build refuses while `online` is null. The runner's build and a PC build have never been compared, so the first comparison may differ.

Checked: friend-program-read self-test 47 (2 fail with the step removed), the step's shell run over seven cases, data job 46/46. Not run on GitHub.
