# A charged blow in Pile-On: two patches

Encounter Systems, 22 December 2026. Cut on `5673a940f` (proof/copy2); main has the same six files. Apply in order. The first can land without the second.

| | File | sha256 | What it does |
| :--- | :--- | :--- | :--- |
| 1 | `1-charge-level-left-behind.patch` | `24a4b627a38fd86ccf927724378a76fdcfe50763733ea7e3c86b727c50984024` | Fixes a fault. No switch. |
| 2 | `2-charge-lands.patch` | `82dbf7d24b8f296c998a9f2f6a613674115016de48b2fd82c23384c54873e125` | A charged blow lands as you let go. Switch `charge.landsOnRelease` in `data/fight/horde.json`, off; trial row `pile_charge_lands`. |

## 1. The level left behind

A charged blow dropped in its wind-up (a pack blow hits the player, or they guard or dodge) left its level behind. The next blow took it: after a spoiled level 2 charge, a tap of X spent 9.0 of the enemy's toughness instead of 1.0 and landed as a level 2 charge. This is in every copy with charging on.

The fix clears a leftover level when the next blow is thrown. T44 in `horde_check.gd` has two new rows, a pack blow and a guard press. Both fail on the old code and pass on the new.

## 2. It lands as you let go

Game Design, `docs/design/rulings-2026-12-22.md` section 12 (4): the hold is the wind-up.

- From level 1 up, the blow lands 4 ticks after the release. The 4 is read from the duel's own number (`interrupts.json`, `brawl.heavy.charge.landTicks`).
- With the enemy out of reach, the lunge's flight comes on top.
- A tap of B, a quick strike, X and Y keep their wind-up.

| Ticks from the release to the hit | Now | With the switch |
| :--- | ---: | ---: |
| Enemy in reach | 28 | 4 |
| Enemy 8 body heights away | 19 | 13 |

### What it does to spoiled charges

QA's driver, wave 1, tier 1, 30-tick holds let go at level 2, six seeds each way, both columns in Orb's state (`docs/tools/orb-state-to-main.md`) with only this switch different. The aimed smash is not in this tree. Every seed of the driver starts in the same town with the same dice, so runs share their opening blows; each shared opening is counted once here (corrected on 22 December: the first table counted them every time and said 54 and 49%).

| | Now | With the switch |
| :--- | ---: | ---: |
| Different holds | 149 | 162 |
| Spoiled in the hold | 47 | 50 |
| Let go | 102 | 112 |
| Spoiled between the release and the hit | 38 (37% of those let go) | 35 (31%) |
| Hit | 56 | 70 |
| Swung, the enemy gone | 6 | 6 |
| Let go, no blow recorded | 2 | 1 |
| **Spoiled from the press to the hit** | **85 (57%)** | **85 (52%)** |

- Seeds 1017191, 6773231, 2210477, 3390181, 5550123 and 8812309.
- By seed, without what each shares with the ones before it: now 14 of 31, 23 of 38, 22 of 36, 13 of 24, none left (that run was the first one over again) and 13 of 20; with the switch 17 of 37, 10 of 30, 13 of 23, 18 of 28, 16 of 27 and 11 of 17. The spread between seeds is wider than the gain, so read it as "a little better".
- It does not meet the bar of 1 in 4. That needs the shrug, which is the next patch.
- Every spoil was by the smallest enemy. No run left wave 1, so nothing here is about bruisers or speedsters.

### The picture

`img/lunge-normal.gif` and `img/lunge-reduced.gif`: the same hold with the switch off (top) and on (bottom), at real speed and then a quarter. The enemy is 4.5 body heights away; it lands at 18 ticks now and at 12 with the switch. The blow in reach, 28 against 4, was not filmed. `img/sheet.png` has three moments side by side. In both rows the drawn fist meets the enemy about 2 ticks after the tick the game counts the hit on.

## Checks, run from the patches in clean clones

| Run | Result |
| :--- | :--- |
| Patch 1 alone, main's data, T44 | 7 checks, 0 failed |
| Both, main's data, all of `horde_check.gd` | 467 checks, 0 failed |
| Both, Orb's state, parts a, b and c | 176, 95 and 200 checks, 0 failed |
| Negative control: patch 2's timing taken out | 1 of 8 fails, the new row, as it should |
| CI's data job (46 steps) | 0 failed |

## What moves

- No recorded golden covers Pile-On, so none can move. Charging exists only in Pile-On, and duels never reach this code. The parity run was left to CI.
- The public site's pin does not move.
- With charging on, a Pile-On fight plays out differently from the first charge dropped in its wind-up (patch 1), and from the first charge let go at level 1 or more (patch 2). Old Pile-On recordings from those copies will not replay past that point.
- With charging off, nothing moves: the same random presses on three seeds (3,000 ticks, two players) gave the same state hashes on the old code, with patch 1, and with both.
- With charging on, the same presses gave different hashes with patch 1, and patch 2 with its switch off matched patch 1 exactly.

## Grants

`tools/schemas/fight-horde.schema.json` and `tools/trial-switches.json` (Tools), `net/tools/trial.gd` (Netcode): one line or one row each, in patch 2 only. `pile_charge_lands` is not in `tools/friend-switches.json`.
