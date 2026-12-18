# ci-fixes (Animation, 2026-12-18): CI red on main after the attack polish

Two steps were red on 7d4852b6b. One patch, two files (`render/anim/anim_fighter.gd`, `render/anim/tools/anim_check.gd`); code and a check row, no data.

    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/ci-fixes/ci-fixes.patch

## 1. socket_check (main's data): a real fault in set-back-latch, mine

"hand_r does not reach the chest at 58 u (30)" and "foot_r ... (28)". Bisected by the switches: `--no-step-latch` gives 0 failed; `--no-rush-brace` and `--no-follow-through` change nothing. The latch kept each limb's contact-tick set-back and refused less, which also overrode a **forward** step the target then needed (socket_check steps the defender away; in play it would be a target that moves off after the contact, a fleeing pack body, and a striker that did not follow). A first repair (hold only a shrinking set-back) fixed socket_check but, in Orb's state, let a forward step hop 20 units in the hop row, so the patch now **eases instead of holding**: after the contact the step may change by at most `STEP_EASE` (4 units) a solve, either way; the contact tick and its hit-stop frames stay the solve's (socket_check reads them). No hop, and a wanted forward step comes over a few ticks. The doc (`docs/animation/set-back-latch.md`) says so.

## 2. The Orb-state push set: a row staged for the old send, not Animation's change

"a launched pack body sent over a roof ... its head no higher than 51.9 on the last 4 (16 or lower)", fall flight off and on. Orb's state now has `plain_fight` and `down_grace` on (landed after my stack was gated). Bisected with the Orb-state rows: all rows off but those two: passes; `plain_fight` off alone: passes; `down_grace` off alone: still fails. So `plain_fight` (Game Design / Encounter) is what changed the staged send: the roof send is still chosen (head up to 81) but the body is still 51.9 units up at tick 60 and lands later. Nothing is wrong with the fall's pose; the row gave it 60 ticks to land. It now gives 120 (the staging seed retry is unchanged). If you would rather Encounter look at why a plain-fight roof send flies longer, that is theirs; it is not a fault in a pose.

## Checked (the fixed tree, both states)

- `socket_check`: main's data 0 failed, Orb's state 0 failed (before the fix: 2 failed).
- Push set: main's data 0 failed; Orb's state (all 40 rows on, plain_fight and down_grace included) 0 failed.
- `_test_setback_hop` (with its control), `_test_rush_brace`, `_test_horde_strikes`, `horde poses`: 0 failed in both states.
- Joint lint (`joint_scan --strict`, Orb's state, seeds 4 and 12345): exit 0, 0 of 1166 poses.

## Not checked

The whole anim_check with this patch (it last ran with all six parks: 1 failed, the follow-through row, since fixed).
