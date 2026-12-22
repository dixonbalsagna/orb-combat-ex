# lunge-follow: the picture starts with your lunge and eases out after it (Camera, 2026-12-22)

**Off. Its own checks pass, but it hasn't been looked at yet,** so it must not be switched on in any copy. The look gate is the next step.

## Results (22 December)

| Check | Result |
| :--- | :--- |
| `lunge_follow_check --played`, both ways | 34 of 34 passed |
| `pile_calm_check` with the switch off | 84 of 84 passed, so the parked code changes nothing it measures until it's switched on |

The played match (7,884 ticks), read both ways:

| | Off | On |
| :--- | ---: | ---: |
| Hardest jolt, 36 s | 0.055 | 0.006 |
| Hardest jolt, 105 s | 0.060 | 0.006 |
| Hardest jolt, 128 s | 0.067 | 0.005 |
| Hardest jolt in the whole match | 0.067 | 0.006 |
| Jolts over 0.03 | 8 | 0 |
| Ticks held at the picture's edge | 300 | 0 |
| Ticks out of the picture | 0 | 0 |
| 99 ticks in 100 are under | 0.0029 | 0.0051 |

**The last row is the price.** The big jerks go, but the picture's ordinary changes of pace get somewhat bigger. They stay under an ordinary send's 0.006. The look gate should watch for that.

## The fault

In a played Pile-On on player one's own PC (planet 7, touch 3, seed 1), the three hardest jolts of the match weren't from buildings. Each was the player diving after an enemy they had just slammed down.

| Moment | Hardest jolt (change of the picture's step in one tick, screen widths) |
| :--- | ---: |
| 36 s | 0.055 |
| 105 s | 0.060 |
| 128 s | 0.067 |
| *An ordinary open send, for scale* | *0.006* |

Why:

1. While an enemy is being juggled, the picture may lean up or down by only 0.15 of its height a second (`POC_JUG_LEAN_V`). That limit also held it back from the **player's own** dive.
2. So it all but stood still until the player reached its bottom margin. There the hard edge took over: the picture jumped to the player's full speed in one tick, and stopped dead in one tick when they did.

`lunge_gentle`, Orb's existing dial, doesn't cure this. It aims at where the enemy is **now**, but a slammed enemy falls about 33 units a tick, and the 0.15 limit still holds the picture back.

## What changes

One switch, `lungeFollow` in `data/camera/swing.json` (off). With it on, for one player's calm picture:

- **It starts with the lunge,** toward where the lunge will land. The falling enemy's own speed is counted in, and the landing is never below the ground.
- **It comes to rest a tenth of a second after the lunge ends,** on one smooth curve. Its speed changes by at most 0.006 of a width per tick.
- **You land between 0.20 and 0.78 of the picture's height,** so there's room under you.

**What stays as it is:** how big you're drawn, the hard edge that never lets you out, the juggle's slow lean at every other time, a lunge that ends inside your box, two players on one screen, a split, and duels. It does nothing while Orb's `lunge_gentle` dial is on.

**It covers every lunge at an enemy, not only dives.** Sideways and upward lunges use the same start and stop. That's wider than the three moments, so the look gate should include an ordinary run of sideways lunges.

## The ease-out's length

A tenth of a second was chosen from sums on the three recorded paths. At 0.17 s and over, the picture falls behind and the edge catches the player again.

## The check

```
bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/lunge_follow_check.gd -- --played
```

- **Staged:** the three recorded paths, tick by tick. With the switch off, the fault must show (0.03 or more). With it on: 0.012 at most, the player always in the picture, and the picture at rest half a second later.
- **Left alone:** a lunge inside the box, no lunge, and two players on one screen must give the same picture either way.
- **`--played`:** that match again to 131 s, both ways, reading the same three moments, how near the bottom edge the player gets, and the whole match's hardest jolts. If the match has gone another way because the fight's code changed, a moment is reported as missing, not passed.

Without `--played` it runs on any tree. The played moments need the tree they came from: Orb's state with building-meet and its three patches.

## Files

- `lunge-follow.patch`: `render/camera/split_rig.gd`, `camera_params.gd`, the check, `data/camera/swing.json` (off) and its schema. It applies to HEAD, and on top of building-meet and the network launch fix.
- `trial-row.json`: the row for `tools/trial-switches.json`. **Left out of the patch on purpose,** so no trial copy picks it up before the look gate.

## Before it goes on

1. Camera's other checks with it on. Not run yet.
2. A side-by-side of the three moments and of a run of sideways lunges, with both flash readings, and the camera's state printed to prove the new code ran.
