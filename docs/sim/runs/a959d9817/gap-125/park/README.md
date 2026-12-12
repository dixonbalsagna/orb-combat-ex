# gap-125: Pile-On's lane gap at Medium, 113 to 125 ticks

Simulation & Engine, 2026-12-12. Asked for by the EP after Game Design's ruling ([rulings-2026-12-11.md](../../../design/rulings-2026-12-11.md) sections 2 and 7, GB-021) and QA's reading ([pileon-newest-build-2026-12-11.md](../../../qa/readings/pileon-newest-build-2026-12-11.md)). Easy (170) and hard (68) don't change. With two players up the Medium gap is 100 ticks (125 x 0.8), where it was 90.

## Land these together

All four are cut to apply on `c92bb1866`, in any order.

| Patch | Owner | What it changes | Needed? |
|---|---|---|---|
| [gap-125.patch](gap-125.patch) | Simulation | `data/fight/horde.json`: the number, and its note | yes |
| [grant-animation-gap-125.patch](grant-animation-gap-125.patch) | Animation | `render/anim/tools/anim_check.gd`, `_tg_run`: three lines of staging | **yes: CI's `anim_check` fails without it** |
| [grant-encounter-gap-125.patch](grant-encounter-gap-125.patch) | Encounter | `sim/director/horde.gd:1410`: a comment that said 90 | a note |
| [grant-game-design-gap-125.patch](grant-game-design-gap-125.patch) | Game Design | `docs/design/horde-first-size.md:21`: the line that said 113 | a note |

| File | sha1 |
|---|---|
| gap-125.patch | 31c27bf5d1036549652525c34235609d8233a3ca |
| grant-animation-gap-125.patch | e3e268c38d71a0ad3722407f034cae4627b56af4 |
| grant-encounter-gap-125.patch | f24ba05943e3d9bf58157ad30323497c22cf16b0 |
| grant-game-design-gap-125.patch | 747918ba3b6bc6620c000b770d880425a60bc152 |

## Why Animation's check breaks

No check names 113. One depended on it without saying so. `anim_check`'s "target body: a change to a body at the same pitch still moves the head" moves the target from slot 3 (lifted by the test) to slot 2 at tick 240, and takes for granted that the player sees both at one pitch. Nothing set that: it came from where the live pack stood.

| Tree | Pitch to slot 3 | Pitch to slot 2 | Row |
|---|---|---|---|
| gap 113 (main) | 0.560 (the cap) | 0.560 (the cap) | passes |
| gap 125 | 0.560 | 0.182 | fails |
| gap 125, with the patch | 0.560 | 0.560 | passes |
| gap 113, with the patch | 0.560 | 0.560 | passes |

The patch holds slot 2 where slot 3 is for those eight ticks. The game is not at fault: the head reaches its new target in the same 6 ticks. With flight, roof and pack landing on, the row fails at 113 and at 125, and passes at 125 with the patch.

**For Animation, not in the patch:** the row can't see a missing nod, and couldn't before. With the nod at 0 in the data the head still turns 0.255 rad (0.051 in the old staging at 113), over the 0.03 the row asks for. The gaze's dip under its target tells them apart: 0.120 with the nod, 0.000 without.

## Gates

The gap at 125, on `a959d9817`. Every run is in [gates.txt](../../runs/a959d9817/gap-125/gates.txt).

| Check | Switches off (as main) | Flight, roof and pack landing on |
|---|---|---|
| golden | main's file byte for byte (`ad8cf006`) | not run |
| horde_check | 282 checks, 0 failed | 16 fail, all there at 113 |
| horde_body_check | 0 failed | 0 failed |
| fall_flight_check | 0 failed | 3 fail, the same at 113 |
| roof_send_check | 0 failed | 3 fail, the same at 113 |
| horde_sound_check | 0 failed | 1 fails, the same at 113 |
| pile_calm_check | 41 passed | 1 fails, the same at 113 |
| effects_check | passed | passed |
| hud_check | 9,077 checks, 0 failed | 9,077 checks, 0 failed |
| anim_check | 1 fails; **the whole check passes with Animation's patch** | 3 fail, all there at 113 (only those two tests were run at 113); Animation's patch clears one |

Added to the brief's list, because they play a Pile-On too:

| Check | Switches off | On |
|---|---|---|
| horde_lone_check | 0 failed (the gap goes 100 to 125 when one player is left) | 0 failed |
| horde_build_check | 0 failed | 1 fails, the same at 113 |
| horde_gates --jump-row | 0 failed | 0 failed |
| pack_land_check | 0 failed | 2 fail, the same at 113 |
| target_frame_check, horde_refusals_test, target_tap_test | 0 failed | 0 failed |
| lan_check and its negative control | 0 failed (it turns the trial switches on itself: 24 and 28 bodies flew on) | |
| rollback_check --setup=pileon | 0 failures (the same: 24 flew on, 246 and 264 rollbacks crossed) | |

**The tree as it would land** (`c92bb1866` plus the four patches): golden the same, and 0 failed in horde_check (282), horde_body_check, fall_flight_check, horde_lone_check, fore_line_check and store_near_rows_check. The data validates with 0 errors.

**The "on" column.** "On" is the three `enabled` values flipped in the data. Many of these rows ask for the data to be off ("off in the data", "five slots") and turn the path on themselves. I ran the same checks on the same tree at 113. Six lists match word for word. horde_check's differs in one row's count and in one row that failed at 113 only (T16's target changes, seed run at tick 3730) ([on-113-against-125.txt](../../runs/a959d9817/gap-125/on-113-against-125.txt)). So the gap causes none of them. I did not trace each one.

## Recorded matches

Nothing needs re-recording. The repo holds no Pile-On replay. The two recorded Pile-On clips (`docs/director/horde-trial/clips/`) are from the November trial build with its own data. A Pile-On that a player saved on an older build is refused on a new one, as with any change to `horde.json`; other matches' replays don't carry this file.

## Places that still say 113, left alone

- `docs/design/horde-trial.md` (lines 11, 12, 59, 65, 77), `docs/design/README.md:74` and `docs/director/horde-trial.md` (6, 47, 118): the history of the trial.
- `docs/design/rulings-2026-12-11.md` (232, 434): the ruling. Game Design may want to note that it landed.
- `tools/fixtures/virtual/data/fight/horde.json:21`: a shape fixture, not kept equal to the data.
- QA's records.
