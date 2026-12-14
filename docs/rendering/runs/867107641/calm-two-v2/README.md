# Look and flash gate: Camera's calm-two, second version (Rendering, 2026-12-13)

**Verdict: land.** It landed the same evening as `20c679aa0`. Both faults that stopped the first version are fixed, the pale towers pass, and for two people it is better than main: much better while they're together, slightly better when they fly apart.

| | |
| :--- | :--- |
| Main | `867107641`, Orb's full state |
| The patch | the same, plus `docs/camera/pending/calm-two/calm-two.patch` (`e5f9a6f13380`) |
| The fights | the same matches as the first version's gate (`docs/rendering/runs/fac7f3815/calm-two/`); nothing in the fights has changed since |

## Flash

Reduce flashing on. Each cell is full scale / half scale, with the two stricter tests in brackets. Our gate is 2.5, and 3 on a stricter test.

| Clip | Size | Main | First version | **This one** |
| :--- | :--- | :--- | :--- | :--- |
| Pale towers, 2 players | 960 by 540 | 3 (3, 1) / 3 (3.5, 2) | 3 (3, 1) / 2 (3, 2) | **2** (2, 1) / 2 (2, 1) |
|  | 1024 by 768 | 3 (3, 1) / 3 (5, 1) | 2 (2, 2) / 2 (2, 2) | **1** (1, 1) / 1 (1, 1) |
| Town, noon, 2 players | 960 by 540 | 3 (3.5, 2) / 3.5 (3.5, 3) | 1 (1, 1) / 1 (1, 1) | **1.5** (1, 1) / 1 (1.5, 1.5) |
|  | 1024 by 768 | 3 (3.5, 2) / 4.5 (4.5, 3) | 1 (1, 1) / 1 (1, 1) | **1** (1.5, 1) / 1 (1.5, 1) |
| Town, night, 2 players | 960 by 540 | 3 (3, 1) / 3 (3, 2) | 1 (1, 0.5) / 1 (1, 0.5) | **1** (1.5, 0.5) / 1.5 (1.5, 0.5) |
|  | 1024 by 768 | 3 (3, 2) / 2 (2, 2) | 1 (1, 1) / 1 (1, 1) | **1** (1, 0.5) / 1 (1, 0.5) |
| Second town fight, 2 players | 960 by 540 | 2 (2.5, 0.5) / 3 (4.5, 0.5) | 2 (2, 0.5) / 2 (2, 1) | **1.5** (2, 1) / 1.5 (1.5, 1) |
|  | 1024 by 768 | 3 (3.5, 1) / 3 (3.5, 1) | 1 (1, 1) / 2 (2, 1) | **1** (1, 1) / 1.5 (1.5, 1) |
| Open sky, 2 players | 960 by 540 | 2 (3, 1) / 2 (2, 1) | 1 (1, 1) / 0.5 (1, 0.5) | **0.5** (0.5, 0.5) / 0.5 (0.5, 0.5) |
|  | 1024 by 768 | 2.5 (2.5, 2.5) / 2.5 (2.5, 2.5) | 0.5 (0.5, 0.5) / 0 (1, 0) | **0.5** (0.5, 0.5) / 0.5 (0.5, 0.5) |
| Town, night, 1 player | 960 by 540 | 2 (2, 1) / 2 (2, 1) | 2 (2, 1) / 2 (2, 1) | 2 (2, 1) / 2 (2, 1) |
|  | 1024 by 768 | 1.5 (2, 1) / 1.5 (1.5, 1) | 1.5 (2, 1) / 1.5 (1.5, 1) | 1.5 (2, 1) / 1.5 (1.5, 1) |
| Town, noon, 1 player | 960 by 540 | 2 (3, 1.5) / 2.5 (2.5, 1.5) | 2 (3, 1.5) / 2.5 (2.5, 1.5) | 2 (3, 1.5) / 2.5 (2.5, 1.5) |
|  | 1024 by 768 | 2 (2, 1.5) / 1.5 (2.5, 1.5) | 2 (2, 1.5) / 1.5 (2.5, 1.5) | 2 (2, 1.5) / 1.5 (2.5, 1.5) |
| Fast flight, 1 player | 960 by 540 | 2.5 (2.5, 1.5) / 2 (2, 2) | 2.5 (2.5, 1.5) / 2 (2, 2) | 2.5 (2.5, 1.5) / 2 (2, 2) |
|  | 1024 by 768 | 2 (2, 1.5) / 3 (3, 2) | 2 (2, 1.5) / 3 (3, 2) | 2 (2, 1.5) / 3 (3, 2) |

- **GB-024's rule is met.** All four two-player town clips read 2 or under at both sizes, with no stricter reading over 2.
- **One player is unchanged.** All three one-player clips read the same as main, every number. The fast flight stays over the gate, as expected (GB-025).
- **All eight clips were read,** at both sizes. None was skipped.

Main's readings are the ones reused in the first gate. The first version's are that gate's own.

## Together

`two_camera_read.gd.txt`, beside this file, is the first gate's script with one addition: player two's plate, hints and buttons, which UI has since put on the right. My run gives Camera's own numbers.

| While one view holds both players | Main | First version | **This one** | Main, planet 3 | **This one, planet 3** |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Fighters' height: middle value, smallest tenth, smallest | 9.6, 7.8, 5.5% | 7.5, 6.3, 4.8% | **8.9, 8.8, 4.8%** | 9.8, 8.3, 5.7% | 8.9, 8.9, 6.3% |
| Together, under 7% | 2.5% | 19.9% | **0.5%** | 1.8% | 0.3% |
| ... longest spell, ticks | 57 | 862 | **51** | 46 | 30 |
| Players' middle in an outer third | 1.2% | 40.2% | **0.6%** | 0.7% | 0.9% |
| An enemy in the fight under the interface, left side | 1.1% | 10.3% | **0.8%** | 0.9% | 0.3% |
| ... under player two's side | 0.1% | | **1.5%** | 0.1% | 1.8% |
| A player under player two's side | 0.0% | | **0.7%** | 0.0% | 0.3% |
| The picture still (all ticks) | 3% | 59% | **47%** | 5% | 61% |

**Sudden moves,** eight matches of 30 s, changes of the picture's speed in one tick (screen widths a second):

| | Over 0.5 | Over 1 | Over 2 | The worst |
| :--- | ---: | ---: | ---: | ---: |
| Main | 86 | 55 | 23 | 8.4 |
| **This one** | **4** | **0** | **0** | **0.8** |

**By eye:** the framing is close to main's, with the fight in the middle, and the picture rests. In yesterday's stuck-wide moment the fighters are back near main's size at once. Main's needless split there is gone. The two players, their blows and the enemies read as clearly as on main.

**What was given up from the first version:** a heavy that sends an enemy into the roofs can be off the bottom again, as on main. The first version's wide view showed it.

## Flying apart on purpose

The clips' players rarely part, so I made a scene for it: every 8 seconds the two fly apart for 1.6 s, fight their own enemies, and come back. Both cameras, the same match, stepped through a few frames at a time.

- **Opening:** this one opens the split 0 to 8 ticks sooner. At the moment main has lost player one off the left edge, with only an arrow for them, this one still has them in view. It loses player two at the right edge for a moment instead.
- **After about half a second** the two pictures are the same.
- **Closing:** to the tick the same.

| Eight matches, 32 partings | Over 0.5 | Over 1 | Over 2 | The worst |
| :--- | ---: | ---: | ---: | ---: |
| Main | 147 | 76 | 21 | 11.7 |
| **This one** | **194** | **47** | **10** | **4.9** |

More middling jolts, fewer big ones. Camera's own matches have this one's worst at 4.9 against main's 2.9, so which is worse depends on the fight. **By eye it isn't rougher than main:** the picture stands still and then sets off, where main is already swinging.

A player lost at the edge for a moment as they part is poor on both. That is what step 4 is for. It is no reason to keep main meanwhile.

## Pictures

Git-ignored, because they show fighters: `docs/rendering/img/calm-two-v2/`. Main on the left, no names, words or interface, at real speed: `1-together.gif` and `2-after-a-parting.gif`, with stills. Both can be shown to Orb.

## Limits

- **The build read here is `867107641` plus the patch.** Main had since taken Encounter's launch planner and brink changes and some interface work. The EP ran `pile_calm_check` and `target_frame_check` on the merged tree; no picture or flash clip has been taken of it.
- Scripted players, the first half minute of each match, judged from stills and numbers and not with a pad.
- The fly-apart scene is mine and regular as a clock. People part in messier ways.
