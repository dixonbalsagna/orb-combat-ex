# pitch-ease: the one-player picture eases to an angled shot's height (Camera, 2026-12-13)

**When an angled shot begins in a one-player Pile-On, the picture no longer jumps up or down. It eases there, as it already does with two players.** One patch on top of `calm-panes`' third version (v3b, sha1 `30c25cab`), on main at `04cfa6272`. The checks ran on main at `2a3163453`, as calm-panes' did. The look gate hasn't been taken.

The code is the same as in the first park (sha1 `65055a0c`), moved onto the new calm-panes.

## What changes on the screen

An angled shot aims the picture at a height of its own. The calm camera took the step to that height as if the player had moved that far, and went there in a few ticks. Now the step is eased like any other.

`CamParams.POC_PITCH_EASE` turns it off.

## The numbers

With the match held still, an angled shot of 8 degrees is brought in and taken out again, from above and from below.

| | Main's data | Orb's state |
| :--- | ---: | ---: |
| Shots that move the picture up or down | 8 | 7 |
| The furthest one moves it, of its height | 0.15 | 0.20 |
| Sharpest tick before, widths a second | 1.06 | 1.34 |
| **Sharpest tick now** | **0.04** | **0.04** |
| The follower's own limit | 0.17 | 0.17 |

## What it touches in play

Measured on the first park: 20 runs of 40 s in each state, every tick's camera numbers compared with `calm-panes`. On the new one, the one-player camera changes in exactly the same ticks (2 of 20 matches change in Orb's state and 4 of 20 on main's data, every tick the same as in the first park).

| | Runs | Changed on main's data | Changed in Orb's state |
| :--- | ---: | ---: | ---: |
| One player, calm camera | 8 | 4 | 2 |
| One player, calm camera off | 4 | 0 | 0 |
| A duel | 4 | 0 | 0 |
| Two players, calm camera off | 4 | 0 | 0 |

## The checks

| | Main's data | Orb's state |
| :--- | :--- | :--- |
| `pile_calm_check`, whole, with the new `angle` row | 60 of 60 | 60 of 60 |
| ... the `angle` row with the old way put back | fails, as it should | fails, as it should |
| `target_frame_check` | 36 of 36 | 36 of 36 |
| `horde_view_read --calm`, 12 runs | not run | 72 of 72 |

`--angle` runs the row alone, and `--angle-old` puts the old way back.

## Limits

- The row brings the angle in by hand, with the fight held. The angled shots of play are the same kind of move, at about the same speed.
- This changes the one-player picture on purpose, so "one player identical" holds only up to `calm-panes`.
- The checks haven't been run on main since the charge's brawls changed (`grabCharge`).

## Re-cut on calm-panes v3 (2026-12-15)

This patch now applies on top of calm-panes' third version (v3b, sha1 `30c25cab`) and the layers below it, on main at `04cfa6272`. It is the same change as before; only its base moved. The whole stack (calm-panes v3b, Rendering's `main.gd` line, pitch-ease, orb-dials, reveal-high, curve-one) was proved by applying it in order to an archive of main and comparing every file with the files under test.

At the top of the stack, on main at `2a3163453`, both data states:

| | Main's data | Orb's state |
| :--- | :--- | :--- |
| `pile_calm_check`, whole | 64 of 64 | 64 of 64 |
| `--angle` (pitch-ease) | passes | passes |
| `--reveal` (reveal-high) | 3 of 3; `--reveal-old` fails, as it should | the same |
| `--one` (curve-one) | passes; `--one-old` fails, as it should | the same |
| `target_frame_check` | 36 of 36 | 36 of 36 |
| `split_vision_check` | 1,303 of 1,303 | 1,303 of 1,303 |
| `horde_view_read --calm`, 12 runs | not run | 72 of 72 |
| One player, every tick, with orb-dials at 0 against pitch-ease's first park | identical | identical |
