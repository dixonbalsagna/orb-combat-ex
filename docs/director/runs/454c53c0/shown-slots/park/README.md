# The rest swing's lens, alone in the trial row, and the shown list's own slots

Encounter, 17 December. The EP's ask, after Rendering's look gate passed ([docs/rendering/runs/ccd57f9d/lens-tips](../../../rendering/runs/ccd57f9d/lens-tips/README.md)): split the held row, so the rest swing's lens can go on in Orb's copy now and the tips can wait.

The held row was one pair of patches for both switches ([runs/148aa981/sight-cap/park/trial-row](../../runs/148aa981/sight-cap/park/trial-row/)). This park is its lens half. The tips half is in [tips-ready/trial-row](../tips-ready/trial-row/), with Game Design's section 7 changes, which the tips wait for. The row's owner text now cites the landed cap's folder (`docs/director/runs/148aa981/sight-cap/park`) in place of the pending one.

## A fault the lens would have brought into Orb's copy

The first full Pile-On check in Orb's state with the lens on failed 6 rows (T15, T16 and T23). Three of them were a real fault. The shown list (the places a run has shown, kept while the lens or the tips are on) sat in the first player's slots 14 to 23. The light-punch flurry keeps that same player's press ticks in slots 16 to 19, so each overwrote the other:

- a light pressed with the lens on read the list's bits as its press ticks, so lights counted half or whole wrongly (the masher row: 244 of 497 lights half);
- each press wrote over part of the list.

Main never had it, because the lens and the tips are both off there, and neither is on in Orb's copy yet. Rendering's look gate ran with both on, so its fight timing had the fault too, but the look it judged (the turns, the places) doesn't read light counts.

`shown-slots.patch` (mine) moves the list past the press ticks: the list to slots 20 to 24, the lens's last sample to 25 to 29, and the block to 30 while it's kept. Nothing else reads those slots. With both switches off, nothing is written there, so main's replays and hashes don't change.

It also adds a check row and fixes two:

- **T23 apart from the shown list (new).** Every bit of the list is set, the lens and tips are on, and two lights are pressed 12 ticks apart. They must count and land as they do with the list off, and every bit must stay set. On today's main without the move, this row fails (the control run below).
- **T15 and T16 state.** These measure the kept target's block size. They now switch the list off while they measure, as they already do for the roof send and the flurry, because in Orb's state the lens sizes the block for itself.

| Patch | Owner | What |
| :--- | :--- | :--- |
| `shown-slots.patch` | Encounter | `sim/director/horde.gd`: the list's slots past the press ticks; `horde_check.gd`: the new T23 row, and T15 and T16 measure with the list off |
| `grant-tools-rest-lens.patch` | Tools | the `rest_lens` row in `tools/trial-switches.json`, after `rear_third` |
| `grant-netcode-rest-lens.patch` | Netcode | `net/tools/trial.gd`: `rest_lens` is Pile-On only, its switch, and the trial line's "rest lens" |

Apply `shown-slots.patch` first. All three apply on 454c53c0c, today's main, which has the rear-third row the old cut collided with. The lens works without the tips: the shown list is kept while either is on (`DirSwing.showOn`), so a rest still prefers a landmark the run hasn't shown.

Game Design's section 7.2 (a city the fight stands at counts as shown) is in `tips-ready`. It follows the lens into Orb's copy and doesn't hold this switch.

## Checks

On 454c53c0c with the three patches (scratch trees: main's data, and the same in Orb's state from `tools/orb-state.mjs`: 33 keys of 30 rows). One Godot job at a time, below normal priority.

| Check | Main's data | Orb's state |
| :--- | :--- | :--- |
| `horde_check` | T15, T16, T23: 63 checks, 0 failed (the new row: 155 of 155 bits kept, lights [1.0, 0.5] as with the list off) | the whole check: 378, **1 failed** (T30's batch, below). The 6 earlier failures are gone |
| The new row on main without the move (the control) | fails: 74 of 155 bits kept | |
| `replay_xproc_check` | pass: Hard 0ab1a7d5f766bc8e, Easy 030aadec406b8a81, Medium 94504f7cc412c89e (main's) | |
| `rollback_check` | `--setup=trial` and `--setup=pileon`: 120 comparisons each, 0 failures; the trial line lists `rest_lens` as Pile-On only | |
| `desync_check` `--setup=trial` | 5 runs, 11 checkpoints, 0 failures | |
| `determinism.gd` | | pass |
| CI's data job (all 37 node steps) | 37, 0 failed | |

### The one failure: the rest swing's sizes bunch at 45° with the lens on

Game Design's line (rulings 2026-12-15 section 1.3): across a batch, no more than half the swing sizes fall within any 30°. T30 judges it on three seeds:

| | Seed 7 | Seed 11 | Seed 23 | Most in any 30° |
| :--- | :--- | :--- | :--- | :--- |
| Lens on, the press slots fixed | 60, -60, 106, -118, -45, 135, -125 | 60, -60, 77, -48, -45, 45, -78 | 98, -124, 45, 45, -45, 45, -45 | **13 of 21** |
| Lens on, before the fix | 99, -135, 45, 45, 45, 45, -131 | 98, -135, 45, 77, -108, 48, -45 | 99, -135, -45, 57, 47, -135, 135 | 10 of 21, on the line |

The cause is the lens's own aim (section 4.1). A landmark that's already near straight behind the fight is kept in the lens by the smallest turn allowed, 45°, so many rests turn exactly 45°. Variety's soft costs (6 for a size within 30° of the last swing's, 2 for the same side) choose only among sizes that show a landmark. When the only landmark in reach sits near behind, every one of those is about 45°, and an unshown landmark's 20 outweighs them. The fix's fair light timing changed the three fights and tipped the batch over the line.

This needs Game Design's word: whether section 1.3's spread still holds with the lens on, or which lever to use (for example, letting a size that shows nothing win over a repeated 45°, or a larger variety cost). The lens row is otherwise ready.
