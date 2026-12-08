# zip-lead-cap (2026-12-07): a rush no longer tips a fighter back onto their feet

Built on `fdc0ed4dc`; applies cleanly on `f27e3e6eb`. Render only: no sim, data or schema change.

| File | sha1 |
|---|---|
| `zip-lead-cap.patch` | 5dd79680 |

## The fault

`lead_scan --strict` on the landed build read **7 feet-first frames** in 48,000 (seeds 99, 6 and 8). All 7 had one cause. The flight lead stands a body carried feet first up to 35 degrees of tilt. The zip's pitch along its path is laid on after that, and on a rush that backs out and down it tipped the body back over, to 48 to 57 degrees with the feet leading.

## The fix

`AnimZip._off_the_feet`: where the pitch would take the spine past the lead's tilt on the feet-first side, only as much is laid on as reaches it. It takes hold at once and lets go over a few ticks. A head-first dive or climb, a bowed rush, a launch, the air brake and a recoil exit are drawn as before. Switch: `RenderAnim.zip_lead_cap`, `--no-zip-lead-cap`.

## Proof

| Check | Result |
|---|---|
| `lead_scan --strict` with the fix | **0** feet-first frames, exit 0 |
| Negative control: the same with `--no-zip-lead-cap` | **7**, exit 1 |
| `_test_zip_lead_cap` (new rows in `anim_check`) | a backing rush reads 35 degrees with the cap and 71 without; a dive, a climb and a launch are the same either way |
| Full `anim_check` | **passed**, 11,595 checks |
| `joint_scan`, `held_scan`, `guard_scan` `--strict` | exit 0 |
| `pop_scan` | identical with and without |
| `validate.js` | 0 errors (2 audio warnings, not this work) |
| Pose hashes with the switch off | identical to `fdc0ed4dc` (seeds 4 and 7) |
| Footprint, 8 AI matches | 371 of 48,000 fighter-frames change at all; 58 by more than 5 degrees; 8 by more than 15; worst 22 |

## Look

Before and after, web build, seed 99, ticks 2468 to 2474: `docs/animation/private-img/zip-lead-cap/before-after-seed99.png` (kept out of git). Before, the body pitches over diagonally as it drops back; after, it stays upright for two ticks longer and then follows into the same dive, up to 15 degrees shallower. It lasts well under a quarter of a second.

**Flash check** (`check-clip`, a web export of `f27e3e6eb` + this patch, 1,500 ticks a clip): **pass in both modes.**

| Clip | General | Red | Area 15% | 2 s memory | Dips | Verdict |
|---|---:|---:|---:|---:|---:|---|
| collapse-normal | 2 | 0 | 3 | 1 | 0 | PASS |
| collapse-reduced | 2 | 0 | 2 | 1.5 | 0 | PASS |

The gate is 2.5 on the general reading with no sensitivity reading over 3. No run of the build without the patch was taken, so this says the patched build passes, not that the patch moved nothing.

The web build plays a different match from the headless tools for the same seed (fighter positions differ by tick 1675), so the web moment is not one of the scan's 7 frames. I have not looked into why.
