# Lens sight: the shown list's readers ask World's picture, and the cap comes off

Encounter, 18 December. Game Design's rulings-2026-12-15.md sections 6.1 and 9 (279f0426d). Re-cut on 269c5cab2: the lever (670a3fc52) and the building tip's wait (269c5cab2) are on main.

## Game Design's count (section 9.2): under the bar

Orb's state, with the tips and the lens on, on the small planet, the same 8 seeds (7, 11, 23, 3, 5, 13, 17, 19), 56 rests.

| Read | With this park | Under the 6,000 cap (lever, before this park) |
| :--- | :--- | :--- |
| **Rests with an unshown landmark in reach (the bar: at least 1 in 5, 12 of 56)** | **1 of 56: under** | 3 of 56 |
| Of those, the swing picks it (section 4.2's line, judged from 10 such rests) | 1 of 1: not judged | 3 of 3 |
| Rests where some size could show any landmark that end with one in the lens (reported) | 12 of 47 | 11 of 52 |
| All rests ending with a landmark in the lens (reported) | 12 of 56 | 11 of 56 |

- **On the small planet the fight sees two landmarks,** ids 4 and 14, and one of them is already shown by the first rests. World's picture shows little past the band Game Design described (about 3,000 to 6,000 units), so taking the cap off adds nothing there.
- **On a medium planet it's different.** T30's batch runs on the medium planet 7 (a setup that names no size is medium). There, 6 of its 21 rests took an unshown landmark, so at least 6 had one in reach, more than 1 in 5. Section 9.2 says the lens may suit bigger planets.
- **Under the bar, the lens stays built and off,** and the figure goes back to Game Design (section 9.2). Section 4.2's line wasn't judged: 10 such rests would take far more seeds on the small planet.

## What this park does

Every reader of the shown list asks World's picture (`WorldLandmarks.sees`, 58584b237) whether a landmark shows, where the reader would leave it. Then the 6,000-unit cap comes off: the field stays in the data, set to 0.

| Reader | Before | Now |
| :--- | :--- | :--- |
| A launch's landmark swing (`swing.gd` `_landmarks`) | `inView` | `WorldLandmarks.inSight(S, M, N, alt)`, no cap |
| The tips (`_tipAim`) | in view, within the cap | in reach, and shown once the tip has turned |
| The shown list (`_showSample`) | in view, within the cap | in reach, and shown now |
| The rest swing's lens (`_lensPicks`) | in view, within the cap | in reach, and shown once the swing has turned |
| `horde_check`'s view read and T31's spot | in view, within the cap | as the readers |

"In reach" is `DirSwing.reach`: in view, within `tip.sightD`, now 0 (no cap). The cap's code stays. A turned frame's normal is N' = N cos δ − T sin δ, about the same point.

**Orb's state changes in one place:** the launch's landmark swing is on there, so Orb's duels can turn differently. It's off on main, where replays don't change. The tips and the lens are off in Orb's copy.

## Since the earlier cut

- **The lever's and the tips' new rows** called `DirSwing.inSight`, which this park renames `reach`. Both now call `reach`.
- **T31's spot** asks the picture and measures `closeD` to a place's edge (section 7.2). On the small test planet no town is then 35° to 45° off straight behind, so T31 stages with every landmark showing (`DirSwing.sightAllForTests`), as T33 does. T31 tests the tips' turn, gap, ease and wait. T34 tests the picture.
- **The 4.2 judge, per section 9:**
  - Line 1 is reported, not judged.
  - Line 2 is judged only once the batch has 10 such rests.
  - Section 9.2's bar is printed, met or under.
- **T30's record** keeps the lever's reading of what each rest took, with this park's note on the rest's own cap.

## Checks

On 269c5cab2 with this park (scratch trees of the same director code), main's state and Orb's state (`tools/orb-state.mjs`, with the tips and the lens rows on). Two Godot jobs at most, below-normal priority.

| Check | Main's state | Orb's state |
| :--- | :--- | :--- |
| `horde_check`, the whole | 390 checks, 0 failed | 392 checks, 0 failed |
| T31 alone, after its staging | 16, 0 failed | 17, 0 failed |
| T32, T33, T34 | pass | pass |
| T30's batch (medium planet 7) | 21 rests, all on today's score, at most 10 in any 30°, passes | 6 took an unshown landmark; of the other 15, at most 6 in any 30° (half 7), 48% one way: passes |
| `rollback_check` | 120 comparisons, 0 failures | 120, 0 |
| `desync_check` | 5 runs, 11 checkpoints matched | |
| `determinism.gd` | | passes |
| `chase_rush_check` | | 246 passed |
| `swing_landmark_check` | 0 failed | 1 failed: the row that the switch is off on main, which it isn't in Orb's state (as before) |
| `ring_check` | 0 failed | 0 failed |
| Cross-process replays | main's hashes (Hard 0ab1a7d5f766bc8e, Easy 030aadec406b8a81, Medium 94504f7cc412c89e) | |
| CI's data job | 41 steps, 0 failed, on 4f60597c8 with this park | |

## Cost

World's test costs nothing steady. Seeds 7 and 11 ran 6,000 ticks each, with World's test and without it:
- The tick mean is 1.46 ms with it and 1.44 ms without.
- p99 is 4.3 ms and 4.4 ms.

The first ask on a planet bakes the ground along each line once, about 95 ms per landmark in reach. In Pile-On, with the tips or the lens on, that lands on the first shown sample: one hitch of about 100 ms per landmark in reach, once per planet per run of the game. With the switches off, as on main, nothing asks World's test.

## Files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `lens-sight.patch` | Encounter | `sim/director/swing.gd` (the readers, `reach`, `showsAfter` and `seesAfter`, `restMost`); `sim/director/tools/horde_check.gd` (the view read, T31's staging, T33, T34, the 4.2 record and judge) |
| `grant-horde-data.patch` | `data/fight/horde.json`'s owner | `tip.sightD` 0, and its note |

Both apply on 4f60597c8, today's main.
