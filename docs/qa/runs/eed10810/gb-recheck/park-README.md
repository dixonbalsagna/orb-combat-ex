# A-QA-11: the five older bug entries, re-checked (QA, 2026-12-01)

**Tree:** main `eed10810`, exported clean (`git archive`), headless, one Godot job at a time. No sim commit landed after it up to `1eac53dc`. **Nothing here was seen in a picture:** every reading is a check or a record of numbers. Records: `runs/eed10810/`. The rows are updated in `qa/known-bugs.md`.

| ID | Marked | The replay used | What it read | Still needed |
| :--- | :--- | :--- | :--- | :--- |
| GB-002 (pale aura in the far sky) | **fixed** (632f6c9), not seen | `render/tools/sky_check.gd`: a fresh match, fighters posed at tier 4 and 3, camera 0, 3,000 and 9,000 up | By default the reaction's weight is 0 and the shader's parting is off at every height; it runs only under `--skyreact` | Orb's sight of the sky, flying high at tier 4 |
| GB-003 (split camera jolts on a knock-away) | **fixed** (d7323551, QA's reading of the log), not seen | `launch_shots_check.gd --fights=3 --ticks=3600` (staged sends by tier up to 26,700 u/s, meteor, tower, chase, three computer fights) and `split_sweep.gd` (scripted splits and real matches 3, 10, 17) | 1,258 checks pass, largest jolt 0.048 of the screen against a limit of 0.06; the sweep passes | Orb knocking a rival away in split screen |
| GB-005 (mountain tumbles gain momentum) | **fixed** (2c4c0de7), closed | `run-arm.js --count=60`: seeds 1 to 60, computer at Easy, whole ring (the batch of `docs/qa/runs/cf909e93`) | Journeys over 4,000 units **0.0%** (24.5% at cf909e93); the cap `slope.speedCap` 1.25 is in `data/biomes/contact.json` | nothing |
| GB-006 (launched feet first) | **fixed** (cce8a59), not seen | `lead_scan.gd --strict --max=40`, seeds 4, 12345, 7, 99, 5, 6, 8, 9, 3,000 ticks each | 5 feet-first frames that are not a tumble in 48,000 fighter-frames (budget 40) | a clip of a launch, or Orb's sight |
| GB-007 (rocks ride along) | **fixed** (0c1d39f7), closed | `render/vfx/tools/effects_check.gd`, the rocks sections (a posed fighter, seed 6) | A dashing fighter keeps no rock: the nearest piece is 496 units from him after 40 ticks (3 fighter heights is 225); all gone a second later. The rocks are on by default | nothing |

## Found on the way, not among the five

1. **`5c.bounces` is now under its band:** 1.05 bounces a bounced journey (band 1.2 to 2.0; 1.79 at cf909e93). Fewer bounces, not more momentum. World's and Game Design's. `5c.firstContacts` (skids at least as common as bounces) also fails: 87 skids or tumbles against 129 bounces.
2. **The split sweep's real matches still record camera jerks** above 0.05 of the screen, mostly on the slam's rush and the zip (largest 0.41, the "full" mode with two people, pitch 49). The sweep passes with them. They are not knock-aways. Camera's, if wanted.
3. **PR-009** (six or seven bounces off one outcrop) stays open: GB-005's cap is about speed, and no row reads the most bounces in one journey.
