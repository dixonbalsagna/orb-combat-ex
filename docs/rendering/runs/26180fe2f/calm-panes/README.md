# Look and flash gate: Camera's calm-panes, the halves of the split screen (Rendering, 2026-12-13)

**Verdict: hold.** At ordinary heights it is clearly better than main. High up, a player can stand and fight off the edge of the screen for seconds with no arrow to them, and the patch makes that worse. The cause is an older fault that main has too: the camera reckons with a flat world, and the world is drawn round.

| | |
| :--- | :--- |
| Main | `26180fe2f`, Orb's full state |
| The patch | the same, plus `docs/camera/pending/calm-panes/calm-panes.patch` (`b722aaa11ba8`) |
| The fights | two players who part on purpose: `pileon2apart` (seeds 1 to 8) and `pileon2scatter` (seeds 1 to 16), 32 s each, planet 7's first town |
| Pictures | in scratch. No loops went to Orb, as the patch is to be cut again |

## The fault

The tile ground draws every body on its own ray from the planet's middle (`render/shaders/bend.gdshaderinc`). At height h, that puts a body 1 + h / 24,446 times as far from the middle of the view as a flat world would: 9% further at 30 body heights, 40% at 130. `SplitFrame.screen_pos` and `project` leave it out. So the camera believes a player is inside the edge when they are past it, and UI's arrows use the same sum, so none points to them.

**The pictures say so.** I looked for player one's hair in captured frames of the web build and compared its place with both sums (`hair_place.cjs.txt`):

| | Frames read | The flat sum is out by | The round one by |
| :--- | ---: | ---: | ---: |
| About 219 body heights up | 48 | 206 px | **0.7 px** |
| 25 to 55 body heights up | 233 | 40 px | **4.8 px** |

Middle values, across the screen, 1280 by 720. The rest of the round one's miss is the head leaning as the body flies.

## Who is off the picture

Where a body is drawn, the split fully open, by its height over the sea:

| Body heights | Main | The patch |
| :--- | ---: | ---: |
| 0 to 40 | 1.2% | **0.0%** |
| 40 to 70 | 0.6% | 0.5% |
| 70 to 100 | 0.5% | **2.3%** |
| 100 to 130 | 1.6% | **8.0%** |
| 130 to 170 | 3.1% | **18.9%** |
| Over 170 | 24.0% | **31.2%** |

Two players who stay together fight near 30, the highest at 39. Climbing at full speed goes from there past 70 in one second. The patch is worse up there because it lets a player rest further from the middle of their half.

**By the camera's own sum nobody is ever off in an open half of the patch.** That is why neither Camera's checks nor my first count saw it.

## At ordinary heights

The clockwork scene, eight matches:

| | Main | The patch |
| :--- | ---: | ---: |
| Ticks off the picture: opening, open | 548, 137 | **361, 30** |
| ... the longest spell | 28 | **11** |
| A fighter's height in a half, of the whole screen's | 5.0% | **5.7%** |
| Player one under their own interface, in their half | 73% | **15%** |
| The half still | 0% | 14% |
| Sharpest jolt: opening, open (widths a second) | 6.5, 4.9 | **2.1, 2.1** |
| Jolts over 1: opening, open | 90, 10 | **66, 5** |

- **Size.** 5.5% reads well enough. A half holds one player and a few enemies, not a knot, and the blows, the flashes round a hit and the enemies beside them can be told apart. It is larger than main's.
- **The opening.** At the moment main loses both players, with two arrows for them, the patch still has both.
- **The moment one player vanishes** as both bolt apart (up to 11 ticks, as drawn) goes by with the cut itself. It wouldn't hold the patch.
- **Together** the patch is main, every number.
- **One line isn't behind the switch.** `_mf_age >= 2` in `_mass_follow` changes the first two ticks after a cut whether `calm_panes` is on or off, so the patch with its switch off isn't quite main: 93 jolts over 1 in the openings, not 90. It looks harmless, and belongs in the patch's notes.

## Flash

**No clip had ever read a parting.** On the fights of the four two-player town clips and the open sky one, at both sizes, the split is open on 0 of 1,500 ticks, and the two cameras differ on 0. Those clips can't see this patch, so a pass from them would have meant nothing. Main alone was read on the two new scenes, as the patch is to be cut again. Reduce flashing on; each cell is full scale / half scale, with the two stricter tests in brackets.

| Clip | 960 by 540 | 1024 by 768 |
| :--- | :--- | :--- |
| `pileon-apart-night-2p` | **4** (4.5, 3) / **4** (4.5, 3) | **3** (3.5, 3) / **3** (3.5, 3) |
| `pileon-scatter-night-2p` | 1.5 (1.5, 1.5) / 2.5 (2.5, 1.5) | 1.5 (1.5, 1.5) / 2.5 (2.5, 1.5) |

**Main fails the first one.** The worst second runs from tick 1252, with both halves open and following two players in fast flight among pale houses.

**It is the camera's.** The same fight was taken again with both halves held still (`held-camera.mjs`): the same seconds read 2 at both sizes. One limit: with the halves held, both players fly out of the picture, so what was on them isn't in that reading. The scenery alone, with the camera as it was, reads 3.

## What was wrong on the way

1. **My first count of players off the picture used the camera's own sum,** so it was too kind to both: 173 and 11 ticks on main, against 548 and 137 as drawn.
2. **My first captures of the parting scene were another fight.** The scene asked each scripted pad twice in a tick, and a pad remembers its last press, so every blow was swallowed. It showed when the captured fight and the headless one were compared place by place. All the pictures were taken again.
3. **The gate on calm-two used the camera's sum too.** Read again as drawn (16 matches, two who stay together), the verdict stands: nobody is off the picture on any of 28,800 ticks, the size and the share in a small view are the same, and no view has a jolt over 0.5 while it holds both. It landed as `20c679aa0`.

## For later readings

`docs/rendering/pending/parting-scenes/` puts this in the standing set: `DrawnPlace` (where a body is drawn, with its check), `two_player_read.gd` (this reading, for any switch of the camera's) and the two clips. `readings.txt` beside this file is its output on main and on the patch.
