# The rest swing's lens in the trial row, with Game Design's lever

Encounter, 17 December. The EP's ask, after Rendering's look gate passed ([docs/rendering/runs/ccd57f9d/lens-tips](../../../rendering/runs/ccd57f9d/lens-tips/README.md)): split the held row, so the rest swing's lens can go on in Orb's copy now and the tips can wait. Then Game Design's ruling on the one check it failed ([rulings-2026-12-15.md](../../../design/rulings-2026-12-15.md) section 8).

The held row was one pair of patches for both switches ([runs/148aa981/sight-cap/park/trial-row](../../runs/148aa981/sight-cap/park/trial-row/)). This park is its lens half. The tips half is in [tips-ready/trial-row](../tips-ready/trial-row/).

## Already landed

- **The shown list's own slots,** 53a896488.
- **tips-ready** (Game Design's section 7, the tip's ease), f06369b88. Its 7.2 changes what the lens counts as shown, so the lever was re-checked on it.

### The slots

The first full check in Orb's state with the lens on found the shown list sharing the first player's light-press slots. That fix landed alone as 53a896488 (park copy: [runs/454c53c0/shown-slots/park](../../runs/454c53c0/shown-slots/park/)). This park is cut on it.

## The lever (section 8.2): a landmark already shown lifts nothing

With the lens on and the slots fixed, T30's batch failed section 1.3's spread: 13 of 21 rest swings between 45° and 75°. A landmark near straight behind the fight is kept in the lens by the smallest turn, 45°.

- **The change:** the rest swing's lens takes only a pick whose landmark the run hasn't shown. A skyline already shown can't hold the swing at the same small turn rest after rest.
- **With no unshown landmark in reach,** the swing runs on today's score, where variety's costs reach every size. A shown landmark counts there only as today's score counts any skyline.
- **No data change.** Variety's costs (6 and 2), the unshown 20 and the kinds stay as they are in `horde.json`.
- `DirSwing.atRest` skips a shown landmark's pick. `_lensPicks` is unchanged, so T30's record still reads every pick.

## The rows

- **T30's batch (section 8.1).**
  - The 30° spread is judged over the rests that took no unshown landmark: at most half within any 30°.
  - Neither side over 65% is still judged over all rests.
  - The spread over all rests and the count of unshown-landmark rests are printed, not judged.
  - Each rest swing is recorded with what it took: an unshown landmark, a shown one, or today's score. It's read from the swing's landmark and size against the lens's picks.
- **T32, new (section 8.2).** A city already shown sits where a 45° turn keeps it in the lens, every other landmark in reach is shown, and the last rest turned 45° that way. The rest's size must be today's score's, the same as with no landmark in reach. To prove the staging, the same spot with the city unshown takes its 45°. It's staged with the sight cap off, as T31 is, on T33's test planets in turn (medium first). The small test planet has no city where 45° keeps it in the lens.
- **T32's first row** now stages a spot with an unshown landmark in the lens, since a shown one no longer lifts a size.

## Files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `lens-lever.patch` | Encounter | `swing.gd`: `atRest` skips a shown landmark's lens pick, and the notes; `horde_check.gd`: T30's record and batch line, T32's rows |
| `grant-tools-rest-lens.patch` | Tools | the `rest_lens` row in `tools/trial-switches.json`, after `rear_third` |
| `grant-netcode-rest-lens.patch` | Netcode | `net/tools/trial.gd`: `rest_lens` is Pile-On only, its switch, and the trial line's "rest lens" |

All three apply on 318f1fdad (today's main; f06369b88 brought the tips' section 7 changes), before or after the building tip's fix. The lever changes nothing on main, where the lens is off. The lens works without the tips: the shown list is kept while either is on (`DirSwing.showOn`).

## Checks

On f06369b88 with this park, one Godot job at a time, below-normal priority.

- **The old 13 bunched rests, split (section 8.3's ask):** 11 kept a shown landmark, 2 ran on today's score, none took an unshown one. Over all 21 rests: 2 unshown, 16 shown, 3 today's score. The bunching was shown skylines held by the 45° turn, the case the lever removes.
- **T30 in Orb's state, lens on (seeds 7, 11, 23): passes.** 21 rests: 1 took an unshown landmark and 20 ran on today's score. At most 9 of those 20 fall within any 30° (half is 10). 48% go one way.
  - Seed 7: 60, −100, 131, −125, −61, 92, −61.
  - Seed 11: 60, −101, 133, −95, −46, 125, 63.
  - Seed 23: 98 (the unshown landmark), −46, −115, 50, 89, −131, −52.
- **T30 in main's state:** passes as before. 21 rests, all on today's score, at most 10 in any 30°, 52% one way. The lever changes nothing on main.
- **The full check in Orb's state:** 383 checks. The only failure was T32's new section 8.2 row, which found no spot on the small test planet. Restaged on T33's planets, T32 passes 7 of 7 in both states.
- **Same game every time:** determinism passes in Orb's state. The rollback trial makes 120 comparisons with 0 failures in both states. Cross-process replays keep main's hashes (Hard 0ab1a7d5f766bc8e, Easy 030aadec406b8a81, Medium 94504f7cc412c89e).
- **Data job:** all 37 steps pass on f06369b88 with every pending Encounter park applied (this one, the building tip's fix and the tips' trial row).

### What the lever costs: section 4.2's first line

The view read over 8 seeds (7, 11, 23, 3, 5, 13, 17, 19), Orb's state, 56 rests:

| | With the lever | Without |
| :--- | :--- | :--- |
| Rests where some size could show a landmark that end with one in the lens (4.2 asks 4 in 5) | 11 of 52: fails | 49 of 49 |
| Rests with an unshown one in reach that pick it | 3 of 3 | 1 of 1 |
| All rests that end with a landmark in the lens (reported) | 11 of 56 | 49 of 56 |

Section 8.2 says a shown landmark lifts nothing, so a rest with only shown landmarks in reach runs on today's score, and most such rests end with no landmark in the lens. Section 4.2's first line still counts shown landmarks, so the two rules disagree. Under the 6,000-unit cap, only 3 of 56 rests had an unshown landmark in reach. The call is Game Design's, and nothing is tuned.
