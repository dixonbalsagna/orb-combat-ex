# horde-body-setup: run records (Simulation, 2026-12-10)

Park: docs/sim/pending/horde-body-setup/ (horde-body-setup.patch cb73dc19, grant-tools-ci-horde-body.patch b0a36fd5).

**Trees.** Scratch exports of main 3fad50274 (`git -c core.autocrlf=false archive`):
- F, the fix: the park's core patch.
- N, the negative control: main plus `sim/core/tools/horde_body_check.gd` only.

**Runs.** Every Godot run is headless, through the tree's own `tools/godot-run.sh`, with a new ORB_RUN_DATA folder each (scripts/lib.sh.txt `ci`, `gold`). At most three of this session's Godot jobs ran at once. The no-fix lane ran at below-normal priority. Eight other sessions' jobs were running too, and nothing timed here is a measurement.

| log | what | result |
|---|---|---|
| logs/hbc_F2.txt | the park's check on F, CI line (`gate.mjs --verdict`) | 12 checks run, 0 failed, 0 SCRIPT ERROR, 28 s |
| logs/hbc_N2.trimmed.txt | the same on N | 5 failed; 18,790 SCRIPT ERROR lines (well.gd:154 `ext`, flee.gd:243 `winded`); verdict and gate fail |
| logs/hbc_F.txt, logs/hbc_N.trimmed.txt | the check's first cut, the same rows | the same results (it printed a trial-events tally that reads 0 in a Pile-On, since nothing starts an exchange there, and a verdict line gate.mjs couldn't read; both changed) |
| logs/hcheck_F.txt | Encounter's horde_check on F | 224 checks, 0 failed |
| logs/hbuild_F*.txt, jump_F*.txt, lone_F.txt | the horde's CI lines on F, with their negative controls | 0 failed |
| logs/ls_F*.txt | load_split on F, and its negative control | ok; 3 of 3 breaks caught |
| logs/golden_F_cold.txt | golden.gd on F, cold | the file is main's byte for byte: sha256 ad8cf006c21b0573608e8da25e6afe4ebbb32a7994b8c583f243d69323b4554c (step2.log) |
| logs/probe_F.txt, logs/probe_N.trimmed.txt | scripts/flee_probe.gd.txt: Orb's trial switches in a Pile-On as it plays (no scripted falls), seeds 11 and 12, 3600 ticks each | F: places' lowest wind 86.7 and 87.1 of 100, 0 winded ticks, 0 flee cues or feed lines from any body (118 and 117 refills, wave 2). N: the same refills and place ticks, the places with no flee state, 24,055 SCRIPT ERROR lines (7,158 well.gd:154, 16,897 flee.gd:243) |

The node checks on F were the determinism lint, the two-fighter ratchet (331 of 365) and the fighter-specific ratchet (0). With the CI grant applied, check-workflows (19 files) and ci-budgets were ok too.
