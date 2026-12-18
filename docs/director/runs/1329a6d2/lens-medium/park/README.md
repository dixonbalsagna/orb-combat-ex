# The lens on medium and larger planets

Encounter, 18 December. Game Design's rulings-2026-12-18.md section 9: the lens is shelved on the small planet, and on for medium and larger once the bar holds. It holds.

## Game Design's count on medium: the bar holds

Orb's state, with the tips and the lens on, the medium planet, the same 8 seeds (7, 11, 23, 3, 5, 13, 17, 19), 56 rests, with [lens-sight](../lens-sight/) (park 2).

| Read | Medium | Small (park 2's count) |
| :--- | :--- | :--- |
| **Rests with an unshown landmark in reach (12-15 section 9.2's bar: 1 in 5, 12 of 56)** | **17 of 56: met** | 1 of 56 |
| Of those, the swing picks it (12-15 section 9.1, judged from 10 such rests: 4 in 5) | **17 of 17: passes** | 1 of 1, not judged |
| Rests where some size could show any landmark that end with one in the lens (reported) | 33 of 56 | 12 of 47 |
| All rests ending with a landmark in the lens (reported) | 33 of 56 | 12 of 56 |

**12-15 section 8.1's spread, on medium (T30's batch, seeds 7, 11, 23): passes.**
- 6 of 21 rests took an unshown landmark.
- Of the other 15, at most 6 fall within any 30° (half is 7).
- 48% go one way (at most 65%).

On medium the fight sees six landmarks across the seeds (ids 5, 9, 29, 38, 54, 79), and most seeds' first two rests bring an unshown one into the lens.

## The gate

- **`data/fight/horde.json` `rest.swing.lens.minPlanet`,** "medium": the smallest size the lens acts on, beside its switch. The size's columns come from `data/biomes/sizes.json`.
- **`DirSwing.lensOn()`** is the data's switch and a planet of at least that size (`SimConst.NC`, set at the match's start from its setup). The planet is the setup's choice, so the gate is the same on every machine.
- "" means any size, and a size `sizes.json` doesn't name means none. A tool's force (`setLensForce`) stands over the gate, so the lens rows that stage on the small planet still run.
- The shown list is kept while the tips or the lens are on (`DirSwing.showOn`). On the small planet the lens's half is now off, so only the tips keep it.

## Rows

- **T32 (12-18 section 9),** new. With the lens on in the data and no force, it acts by planet:
  - small, off;
  - medium and big, on;
  - small with `minPlanet` "", on;
  - small with an unknown size, off.
- **`horde_check --t30view=... --t30size=<size>`:** the view reads the planet named (small by default, as Game Design's first count did).

## The trial row

Re-cut in [trial-split](../trial-split/) (`grant-tools-rest-lens.patch`): "In Pile-On on medium and larger planets, the turn between waves brings a town, a skyline or a mountain into view behind the fight, one you haven't seen yet where there is one. On the small planet it's off." The Netcode grant is unchanged. Both apply on 4f60597c8. The tips' row and plain_fight's held row also go after `rear_third`, so whichever lands second needs a re-cut.

## Checks

On 4f60597c8 with park 2 and this park (scratch trees), one or two Godot jobs, below-normal priority.
- `horde_check --only=t32`, main's state: 8 checks, 0 failed.
- `horde_check --trial --only=t30,t32`, Orb's state with the lens and tips on: 15 checks, 0 failed.
- The medium view as above, 1,407 s.
- CI's data job: 41 steps, 0 failed, on 4f60597c8 with lens-sight, this park, its grants, the lens rows and plain_fight.

Main changes nothing: the lens is off there, and the gate only narrows it.

## Files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `lens-medium.patch` | Encounter | `sim/director/swing.gd` (`lensOn`'s gate, `_lensPlanetOk`); `sim/director/tools/horde_check.gd` (T32's planet row, the view's `--t30size`) |
| `grant-horde-data.patch` | `data/fight/horde.json`'s owner | `rest.swing.lens.minPlanet` "medium" |
| `grant-tools-schema.patch` | Tools | `tools/schemas/fight-horde.schema.json`: `minPlanet`, a string |

They apply on 87984f0a6, today's main (lens-sight landed as fe6ef8ee8).
