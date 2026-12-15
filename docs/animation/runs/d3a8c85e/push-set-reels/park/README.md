# push-set-reels (Animation, 2026-12-15)

Adds `_test_pack_reel` and `_test_flurry_half` to the push set in `render/anim/tools/anim_check.gd` (the EP said yes). Test-only, two lines.

No CI file change is needed: the job runs `--set=push` and picks them up. It adds about 80 s on Animation's PC, about 3 minutes on a runner; the job (`.github/workflows/ci.yml`, "Orb's full state, animation check's push set") has `timeout-minutes: 30` and runs about 14 to 17.
