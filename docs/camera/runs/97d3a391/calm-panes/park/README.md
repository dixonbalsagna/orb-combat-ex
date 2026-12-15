# calm-panes: a calm camera for each half of the split, step 4, third version (Camera, 2026-12-15)

**When the two players fly apart, neither is drawn off the picture any more, at any height, and the split opens without the hillside flash.** The first version (`b722aaa1`) placed players as if the world were flat. The second (`123c71d1`) passed every reading but the wander-off flash clip: its halves lagged as the split opened. This one holds each half's player at his height while it opens. Rendering's flash read of it passes everything main passes.

Step 4 of `docs/camera/pile-on-two-players-plan.md`. One patch against main at `04cfa6272`, with `grant-rendering-main.patch` beside it. The checks ran on main at `2a3163453`; since then no camera file has changed, and nor has `main.gd`. Fights have (the charge's brawls, `grabCharge`, on in Orb's state).

## What changes on the screen

- **Each half of the split follows only its own player,** and rests while they stay in their box.
- **While the split opens,** each half holds its player's height in his box with no lag, and the opening's own blend does the easing, as with the ordinary halves (`CamParams.POC_PANE_OPEN_HOLD`). Across, the half's calm follower works as ever. A half's box up and down is 7% of the height (`POC_PANE_UP`; it was 20%).
- **A player is kept on the screen as drawn,** on the planet's curve (`docs/camera/curve.md`), in the one view and in the halves.
- **In a long fast flight a half pulls back,** so the scenery sweeps past no faster than on main, and comes in again after.
- **The split no longer waits for the low angle of a fast climb** when the one view can't hold the two.
- **The interface's arrows and marks** point to the right place here too. UI needs no change.
- One player, duels and two against two: nothing changes (every tick the same as main's, one player, both states).

`CamParams.POC_PANES` turns the halves off, and `CamParams.POC_CURVE` the curve.

## For Rendering

**Your one line in `main.gd`, in the same commit:** `grant-rendering-main.patch`. The old strip ground is flat, so the curve is off there. Row `two, the ground` reads that line and fails without it.

**Your depth on the globe is in,** as your proposal wrote it (`SplitFrame.project`, `docs/rendering/pending/pane-check-drawn/camera-depth-on-globe.proposal.patch`). Your `pane_check` change goes in the same commit.

### The place a fighter is drawn at

**`SplitFrame.drawn_pos(pane, x, y, z, SimField.R)`,** in screen pixels, in every mode. `y` is the height of the point itself. `SplitFrame.screen_pos` gives the same where the camera's own sum is corrected.

## Rendering's flash read (2026-12-15)

Of this version, at 960x540, both modes: **every reading main passes, this passes.** The wander-off clip is 2.5 throughout. The parting clip's default look is 2.5, at the limit. Opening jolts are fewer and softer than the first candidate's. Rendering's record: `docs/rendering/runs/44ad2ed10/calm-panes-v2/` and their read of this one.

## Rendering's scenes

Its own tool and matches, where a body is drawn. Ticks a player is in no picture, and jolts:

| | Main | **This one** |
| :--- | ---: | ---: |
| `pileon2scatter`, 16 matches: off in one view, opening, open | 434, 280, 3,718 | **19, 17, 0** |
| ... longest spell | 261 | **6** |
| ... jolts as the split opens, over 0.5, 1, 2 widths a second | 394, 85, 10 | **198, 20, 6** |
| ... the sharpest | 4.41 | **4.43** |
| `pileon2apart`, 8 matches: off in one view, opening, open | 0, 548, 137 | **0, 0, 0** |
| ... jolts as the split opens, over 0.5, 1, 2 | 384, 90, 19 | **326, 66, 7** |
| ... the sharpest | 6.47 | **3.23** |
| The camera's sum misses a drawn body by, at most | 315 px | **1 px** |

**The four ticks** of seed 1 (`at_ticks.gd`, its own output; camera 1 is this one, camera 2 main's places):

```
seed 1 tick 786, camera 1, player 1, 49 body heights up: the camera's sum 28% across 41% down, drawn 28% across 41% down, in his picture
seed 1 tick 786, camera 1, player 2, 52 body heights up: the camera's sum 73% across 53% down, drawn 73% across 53% down, in his picture
seed 1 tick 786, camera 2, player 1, 49 body heights up: the camera's sum 28% across 65% down, drawn 25% across 65% down, in his picture
seed 1 tick 786, camera 2, player 2, 52 body heights up: the camera's sum 73% across 67% down, drawn 77% across 68% down, in his picture
seed 1 tick 810, camera 1, player 1, 53 body heights up: the camera's sum 22% across 61% down, drawn 22% across 61% down, in his picture
seed 1 tick 810, camera 1, player 2, 53 body heights up: the camera's sum 72% across 54% down, drawn 72% across 54% down, in his picture
seed 1 tick 810, camera 2, player 1, 53 body heights up: the camera's sum 28% across 63% down, drawn 25% across 64% down, in his picture
seed 1 tick 810, camera 2, player 2, 53 body heights up: the camera's sum 69% across 62% down, drawn 72% across 63% down, in his picture
seed 1 tick 840, camera 1, player 1, 53 body heights up: the camera's sum 19% across 56% down, drawn 19% across 56% down, in his picture
seed 1 tick 840, camera 1, player 2, 53 body heights up: the camera's sum 80% across 57% down, drawn 80% across 57% down, in his picture
seed 1 tick 840, camera 2, player 1, 53 body heights up: the camera's sum 28% across 62% down, drawn 25% across 63% down, in his picture
seed 1 tick 840, camera 2, player 2, 53 body heights up: the camera's sum 82% across 62% down, drawn 87% across 63% down, in his picture
seed 1 tick 890, camera 1, player 1, 53 body heights up: the camera's sum 50% across 65% down, drawn 50% across 65% down, in his picture
seed 1 tick 890, camera 1, player 2, 53 body heights up: the camera's sum 60% across 63% down, drawn 60% across 63% down, in his picture
seed 1 tick 890, camera 2, player 1, 53 body heights up: the camera's sum 50% across 65% down, drawn 50% across 65% down, in his picture
seed 1 tick 890, camera 2, player 2, 53 body heights up: the camera's sum 59% across 63% down, drawn 61% across 63% down, in his picture
```

Rendering's scene puts the players near 50 body heights at those ticks in this run; on 13 December, in their tree, it had them at 120 and 220, where main lost player one. Both cameras keep them in their pictures here.

## Split up on purpose, my matches

Orb's build state, 18 matches of 60 s, read **as drawn**. Rates are a minute. "Climbing" is the same pair going for heights of 20 to 170 body heights, 12 matches.

| | The line | Main | **This one** | Main, climbing | **This one, climbing** |
| :--- | :--- | ---: | ---: | ---: | ---: |
| A player off the picture as drawn, ticks in 18 minutes (climbing: in 12) | 0 | 1669 | **0** | 1287 | **33** |
| Sharpest start as the split opens or closes, widths a second in one tick | 2.9 | 4.9 | **2.1** | 3.5 | **0.9** |
| ... counting every tick, not only fresh starts |  | 5.3 | **3.3** | 7.1 | **7.2** |
| Hard starts | 58 or under | 83 | **58.0** | 132 | **58** |
| Violent starts, and with both idle | none idle | 2.6, 0.00 | **2.0, 0.00** | 1.8, 0.00 | **1.6, 0.00** |
| Direction changes | 24 or under | 35 | **24.5** | 53 | **21.6** |
| Longest an enemy within reach was hidden, ticks | 15 | 22 | **16** | 31 | **17** |
| Blows from an enemy never in the picture | 0 | 0 of 882 | **0 of 882** | 2 of 600 | **0 of 600** |
| The split opens or closes | no more than main | 13.2 | **13.3** | 7.8 | **7.9** |
| Time the picture is still |  | 22% | **19%** | 8% | **10%** |
| A fighter's height in a half |  | 6.7% | **6.2%** | 6.0% | **5.3%** |

The pair that stays together, the same 18 matches: off the picture 0 ticks (main 0), hard starts 38 a minute (37), direction changes 12.6 (12.0), still 42% of the time (44%).

**Lines this one misses:**
- **Off the picture while climbing:** 33 ticks in 12 minutes, against a line of 0 (main 1,287).
- **An enemy within reach hidden:** 16 ticks, 17 climbing, against a line of 15 (main 22 and 31).
- **Direction changes:** 24.5 a minute, against a line of 24 (main 35).
- **Hard starts** sit on the line, 58.0.
- **The hold costs some calm:** 2.0 violent starts a minute, where the second version had 0.9 (main 2.6). Holding across as well made 3.3; that was the first candidate.

## The faults behind it, and the row that guards each

Each row fails with its fault put back or on main's own camera, and passes here. The planted faults were run on the second version; the code they test hasn't changed since. The opening's was run on this one.

| Fault | What it did | Where it was | Its row in `pile_calm_check` |
| :--- | :--- | :--- | :--- |
| **The flat sum** | high up, a player was drawn off the screen while the camera had him on it | main, and worse in the first version | `two, high up` |
| **The split waited for the low angle** of a fast climb | two players flew 60 body heights apart, both in no picture for over 60 ticks | main | `two, bolting apart as the low angle of a climb is in` |
| **The sides waited a second to swap** in the one view, where nobody sees them | two who had just flown past each other were carried across the screen as the split opened, off it for up to 10 ticks | main | `two, bolting apart just after they flew past each other` |
| The halves swept faster than main's in a long flight | the houses went past a fifth faster | the first version | `two, a long fast flight` |
| The fighters stayed small after such a flight | a half came in again only when a quarter too wide | while this was made | the same row |
| An enemy hidden after a dash back toward the divider | up to 21 ticks, the line being 15 | the first version, read as drawn | `horde_view_read --calm` |
| The curve on the old strip ground | the world is flat there | while this was made | `two, the ground` |
| A cut read as a half's own pace | one half thrown sideways | main (`20c679aa0`) | `two, a cut` |
| **A half lagged as the split opened** | the opening's blend stayed on the one view's wide, low picture of the hillside as a player climbed: the wander-off clip failed flash | the second version | `two, the opening` |

## Where else the flat sum is used

Measured, and not changed here. Each needs its own look gate, as its picture would move.

- **Duels** (16 computer matches of 60 s, 115,200 fighter ticks): a fighter drawn off the screen while the flat sum has him on it for 216 ticks (0.19%), the longest spell 34 ticks. 186 of them in the one view, 30 as the split opens or closes. By height: 128 below 30 body heights, 76 at 30 to 60, 12 above. Another 112 ticks he is off by both sums.
- **Launch shots and the K.O.** run inside those duels. No tick of theirs was drawn off.
- **One player in a Pile-On** (12 matches of 60 s, 43,200 ticks): none. But this scripted player hardly flies high, and Orb did: on Orb's seed high up the camera's place missed him by 7 to 10% of the width. That is `curve-one`, parked on top of this.

## The checks

| | Main's data | Orb's state |
| :--- | :--- | :--- |
| `pile_calm_check`, whole | 60 of 60 | 60 of 60 |
| ... `--two --open-old` (the lagging opening put back) | fails, as it should | fails, as it should |
| `target_frame_check`, `split_vision_check` | 36 of 36; 1,303 of 1,303 | 36 of 36; 1,303 of 1,303 |
| `horde_view_read --calm`, 12 runs | not run | 72 of 72 |
| One player, every tick's camera numbers, against main | the same, 20 matches | the same, 20 matches |

**New row:** `two, the opening`. Two part, one climbing; while the split opens each half keeps its player within 0.20 of the height of his place up and down (0.16 here, 0.24 with the old opening).

## Limits

- Scripted players, not people, at 1280 by 720.
- The few units the drawn ground lifts a body that stands on it aren't in the sum.
