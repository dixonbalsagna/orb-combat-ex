# w10-air-arrival: the hovering fighter's arrival (parked 2026-12-08)

The atom World's hovering start asks for (`docs/world/pending/w10-opening-middle/HOVER.md`, "For others"). The account is `docs/animation/air-arrival.md`, which the first patch adds.

## Patches

| File | What | sha1 |
| :-- | :-- | :-- |
| `w10-air-arrival.patch` | Animation: three poses, `_intro_air`, timings in `data/anim/intro.json`, the test, the account | bbda3544 |
| `w10-air-arrival-tools-grant.patch` | **Tools'** `anim-intro.schema.json`: the new `air` block | 88891c5d |

Apply both together, **after World's three `w10-hover*` patches** (built on `86d0af0cb` plus those). Without World's, nobody hovers and the new `anim_check` test fails by design.

## What changes on screen

Only the opening, and only for a fighter who starts in the air. It falls as before, turns over, brakes feet-under, stops, gives once at the knees and settles into the hover. It waits and stares from the hover. `--no-air-arrival` draws the old ground landing.

## Proof (on a fresh tree with World's patches and these two)

| Check | Result |
| :-- | :-- |
| `anim_check` | passes, 11,683 checks, no script errors |
| `joint_scan`, `held_scan`, `lead_scan` (strict) | pass; 0 of 48,000 fighter-frames feet-first outside a tumble |
| Render determinism (intro on) | passes |
| Golden | sha256 `6e00c453`, exactly World's record for its hover alone: this park moves nothing in the sim |
| Data validation | 0 errors |
| Default match and highest hover (1,289) | hips lowest -5.0 after the stop (the ground crouch is -29.7); the air idle exactly 40 ticks on; worst one-tick bone turn from the turn-over 29.8 degrees; 0 joints past a limit |
| The wait (seed 14) | 150 ticks in the air idle |
| The test can fail | with the arrival switched off the crouch plays in mid-air, and the test requires that |

## Look gate

Before and after, in frames where the arrival plays, in the git-ignored `docs/animation/private-img/air-arrival/` (stills and a GIF each, `default` and `highest`). Left is World's hover alone, right is with this park. Captured with a scratch capture scene that plays the game's own composed opening (seed 4); the web scenes on main skip the entrance.

Flash analysis of the default opening, 320 ticks: normal PASS (general 2, red 0, the same reading as before the change), reduced PASS (1.5, 0).

## Seen in the pictures, not Animation's

- The landing ring and rubble still play in mid-air under the hovering fighter. World's note gives that to VFX (`entrance_land` with mode `air`).
