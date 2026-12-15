# orb-dials: two camera settings for Orb's dev keys (Camera, 2026-12-14)

**Two settings on the split rig: `lunge_gentle` and `pile_top_speed`. Tools' dials set them; at 0 both give today's picture, to the last digit.** One patch on top of `calm-panes` v3b (sha1 `30c25cab`) and `pitch-ease` (sha1 `2af1a520`), on main at `04cfa6272`. The checks ran on main at `2a3163453`, as theirs did. The look gate hasn't been taken. `docs/camera/orb-dials.md` says what each does.

Both act only on the calm picture of one player in a Pile-On.

## For Tools

- `SplitRig.lunge_gentle`, an int: 0 today, 1 the recommended lunge camera, 2 the gentler one.
- `SplitRig.pile_top_speed`, a float in screen widths a second, 0 for no ceiling (today). **Steps: 1.5 and 1.0.**

## The numbers

Orb's build state, one player, the same 12 matches of 60 s for every setting. Rates are a minute; "over 1" is the share of the time with a fight on that the picture moves faster than 1 screen width a second.

| | Violent starts | Snaps at the edge | Picture still | Over 1 | Fastest in a fight, 99 in 100 | Blows from an unseen enemy |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Today (both 0) | 27.9 | 1.5 | 24% | 6.4% | 2.08 | 0 of 550 |
| **Lunge 1** | **0.5** | **0.6** | **32%** | 4.4% | 1.68 | 0 of 550 |
| Lunge 2 | 1.2 | 1.8 | 33% | 4.0% | 1.59 | 1 of 550 |
| Top 1.5 | 22.0 | 1.5 | 24% | 6.0% | 1.66 | 0 of 550 |
| Top 1.0 | 17.8 | 1.5 | 25% | 3.7% | 1.69 | 1 of 550 |
| Lunge 1 and top 1.5 | 0.5 | 0.6 | 32% | 4.4% | 1.68 | 0 of 550 |
| Lunge 1 and top 1.0 | 0.5 | 0.6 | 32% | 4.4% | 1.68 | 0 of 550 |

No player was ever off the picture, in any setting.

- **The lunge dial does the work.** Lunge 1 takes the violent starts from 28 a minute to 0.5.
- **Lunge 2 is worse than 1:** it falls behind, snaps three times as often, and once let a blow come from an enemy never in the picture.
- **The top speed is a weak lever.** Most of the picture's fast moves come with the player's own lunges near the edge, where it gives way to keep him in. With lunge 1 on it changes nothing measurable.

**A fault found and fixed on the way:** the first ceiling cut the speed in one tick, a jolt of its own. With lunge 1, top 1.0 took the violent starts from 0.5 back up to 6.4. Now it eases down to the ceiling at most 0.1 of a width a second per tick, under the hard-start line. The first read is in `results.txt` beside the second.

## The checks

| | Main's data | Orb's state |
| :--- | :--- | :--- |
| `pile_calm_check`, whole, both dials 0 | 60 of 60 | 60 of 60 |
| Both dials 0, every tick's camera numbers against `pitch-ease` (20 matches) | identical | identical |
| `pile_calm_check --dials` | not run | the table above |

## Limits

- Scripted players, not people.
- No row holds a dial's behaviour; the read is the proof. They are for Orb's hands, not for shipping as they are.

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
