# The right stick's own chances at Medium: 0/15/30, B keeps 0/30/60

Encounter, 17 December. Game Design, [rulings-2026-12-13.md](../../../design/rulings-2026-12-13.md), the end of section 8 (3f1aaf8d2), after QA's gate read ([docs/qa/runs/c66d2c3a/charge-gate](../../../qa/runs/c66d2c3a/charge-gate/README.md)): walking in with the stick, the computer answered so seldom (1.7%) that GD withdrew the stick's 35% floor and gave the stick its own chances. With grabCharge on (Orb's copy) only.

## What changes

At Medium, the computer's chance of answering a held charge, by how many the player has shown on that hand since their last other blow:

| Hand | First | Second | Third and on |
| :--- | ---: | ---: | ---: |
| The right stick | 0 | **15%** | **30%** |
| B | 0 | 30% | 60% (as now) |

The count, `holdOther`, Easy and Hard don't change.

## How it's built

- **`data/director/ai.json`:** grabCharge's set for `levels.medium.brawl.holdAnswer` gains `"byCountStick": [0, 0.15, 0.3]` beside `byCount`.
- **`sim/director/brawl.gd`:** `_seeShare`'s stick branch reads `byCountStick` where the level has it, else `byCount` as before. B's branch is untouched.
- **`tools/schemas/director-ai.schema.json`:** `byCountStick` is an optional array beside `byCount` (three places, one a level).
  - The validator's virtual fixture needs nothing. Its `grabCharge.set` is empty, and its levels carry no `holdAnswer`.
- **The row** (`grab_charge_check`, in the count rows): three stick holds on Medium's data, nothing between, are answered at 0, 0.15 and 0.3. Three B holds on the same count are answered at 0, 0.3 and 0.6.

## The duel replays' hashes move, on purpose

`ai.json`'s text is in every match's data hash (`DirData`, through `DirAI.skillText`), so any edit to it moves the cross-process replays, switch or no switch. Nothing a duel plays changes. The new values are Hard **0ab1a7d5f766bc8e**, Easy **030aadec406b8a81**, Medium **94504f7cc412c89e**. Main's are still hold-count's agreed values (Hard 7bb089570b5f06ec, Easy 4ad7b3eec012a253, Medium a42ca0426d3d0f98, c66d2c3ab): since then only `data/fight/horde.json` and Pile-On code have changed, and a duel hashes neither.

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `stick-chances.patch` | Encounter | `brawl.gd`, `ai.json`, and `grab_charge_check`'s row |
| `grant-tools.patch` | Tools | the schema's optional `byCountStick` |

Both apply on 4d8ddb22e.

## Results

On 4d8ddb22e with both patches, one Godot job at a time:

| Check | Main's data | Orb's state |
| :--- | :--- | :--- |
| `grab_charge_check` (`--ci`; Orb's `--trial --ci`) | 0 failed (892 s) | 0 failed (974 s) |
| parity (golden) | passed | |
| fights | 0 failed | |
| cross-process replays | passed, the values above | |
| `validate.js` and `--self-test` | passes; 10,609 of 10,609 | |
