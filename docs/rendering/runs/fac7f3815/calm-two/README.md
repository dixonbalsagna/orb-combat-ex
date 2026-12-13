# Look and flash gate: Camera's calm-two (Rendering, 2026-12-12)

**Verdict: a big step, and not ready to land.** The picture is far calmer and three of the four two-player town clips now pass easily. Three things hold it back: the pale-towers clip is still over our gate, the picture can get stuck too wide, and the fight can sit at the edge of the screen with enemies under the interface.

| | |
| :--- | :--- |
| Main | `fac7f3815`, Orb's full state |
| The patch | the same, plus `docs/camera/pending/calm-two/calm-two.patch` (`4d0bde2c19c5`) |
| The fights | the flash clips' own two scripted players, the same match on both sides |

## Flash

Reduce flashing on. Each cell is full scale / half scale, with the two stricter tests in brackets (area 15% lower, longer memory). Our gate is 2.5, and 3 on a stricter test.

| Clip | Size | Main | The patch | |
| :--- | :--- | :--- | :--- | :--- |
| Town, night, 2 players | 960 by 540 | 3 (3, 1) / 3 (3, 2) | **1** (1, 0.5) / 1 (1, 0.5) | pass |
| | 1024 by 768 | 3 (3, 2) / 2 (2, 2) | **1** (1, 1) / 1 (1, 1) | pass |
| Town, noon, 2 players | 960 by 540 | 3 (3.5, 2) / 3.5 (3.5, 3) | **1** (1, 1) / 1 (1, 1) | pass |
| | 1024 by 768 | 3 (3.5, 2) / 4.5 (4.5, 3) | **1** (1, 1) / 1 (1, 1) | pass |
| Second town fight, 2 players | 960 by 540 | 2 (2.5, 0.5) / 3 (4.5, 0.5) | **2** (2, 0.5) / 2 (2, 1) | pass |
| | 1024 by 768 | 3 (3.5, 1) / 3 (3.5, 1) | **1** (1, 1) / 2 (2, 1) | pass |
| **Pale towers, 2 players** | 960 by 540 | 3 (3, 1) / 3 (3.5, 2) | **3** (3, 1) / 2 (3, 2) | **over the gate** |
| | 1024 by 768 | 3 (3, 1) / 3 (5, 1) | **2** (2, 2) / 2 (2, 2) | pass |
| Open sky, 2 players | both | 2.5 at most | **1** at most | pass |
| Town, night, 1 player | both | 2 at most | the same, every number | pass |
| Town, noon, 1 player | both | 2.5 at most | the same, every number | pass |
| Fast flight, 1 player | 1024 by 768 | 3 at half scale | the same, every number | as expected, GB-025 |

**GB-024 doesn't close.** Its rule is 2.5 or under at both sizes in all four town clips, and the towers read 3 in one of their four readings.

**What I reused.** Main's numbers are this afternoon's: `d2df50811` for the first seven clips, and the same commit with Camera's two one-player patches for the fast flight. Between there and `fac7f3815` the game changed only in those two patches, in the 2v2 code, and in small interface fixes. I stopped main's own run at `fac7f3815` early.

### The towers clip

Ticks 697 to 746, at 960 by 540. The split stays shut. The second player lunges away, both reach the edge of their shared box, the view slides after them, and one wide pale tower crosses the picture. Four of the six counted changes are only just over the line.

Taken again with the camera held: 2, so **Camera**, by QA's rule. But the scenery alone reads 0.5 in those seconds, so most of it needs the bodies and effects drawn over the tower. A gentler slide can take off the last bit, not the rest. One player had left the held picture during the stretch.

## The look

### Better, plainly

- **The picture rests.** It is still 59% of the time, against 3% on main. In the first match its average speed falls to a fifth, and changes of speed past the camera's own limit fall from 862 to 90.
- **The town is in the picture.** A heavy that sends an enemy into the roofs shows him landing. On main he is often off the bottom.
- **A pointless split is gone.** On main, in match 3, the screen splits with both halves showing the same fight. The patch stays in one view.
- **When they really fly apart,** the view pulls back, and the split opens about half a second later than on main. It looks no rougher.

### The size: yes at 7.5%, no below 7%

Camera measured 8.2% of the height against 9.8%. In these matches it is **7.5% against 9.6%, so 22% smaller**, not a sixth.

- **At 7.5% I'd accept it.** On a 720-line screen a fighter is about 54 lines tall. The two players are easy to tell apart by colour and outline, and you can see who is hitting whom.
- **At 5 to 6% I wouldn't.** In a knot of three I couldn't tell who was hitting whom.
- **The target is the weak part at any size.** The game draws no mark on it: you read it from your fighter's head and chest turning. That cue shrinks with the fighter.

### Fault 1: stuck wide

When the players part, the picture pulls back. Once they are together again it comes in only if it is more than 25% too wide, and only after 5 seconds. So a brief parting leaves the fighters small long after.

6 of 16 matches spend over a tenth of their time together with the fighters under 7%. The longest spell is 862 ticks, over 14 seconds.

### Fault 2: the fight at the edge

The players' box starts at 24% of the picture's width, and nothing brings the fight back toward the middle. So it settles in a corner, often the top left, with half the screen empty. The enemies circle further out still, under the planet map.

## The measures, for the next version

`two_camera_read.gd.txt`, beside this file, steps both cameras through the same matches in one run. How to run it is in its header. It takes about 5 minutes for 16 matches.

| While one view holds both players | Main | calm-two | Main, planet 3 | calm-two, planet 3 |
| :--- | ---: | ---: | ---: | ---: |
| Fighters' height: middle value, smallest tenth, smallest | 9.6, 7.8, 5.5% | 7.5, 6.3, 4.8% | 9.8, 8.3, 5.7% | 8.1, 6.6, 6.1% |
| Together, under 7% | 2.5% | **19.9%** | 1.8% | **19.0%** |
| ... longest spell | 57 ticks | **862** | 46 | **1,247** |
| Players' middle in an outer third | 1.2% | **40.2%** | 0.7% | **33.6%** |
| An enemy in the fight under the interface | 1.1% | **10.3%** | 0.9% | **4.3%** |
| A player under the interface | 0.2% | 0.4% | 1.9% | 1.5% |
| The picture still (all ticks) | 3% | 59% | 5% | 72% |
| The split opens | 10 times | 4 | 1 | 0 |

Planet 7, seeds 1 to 16, and planet 3, seeds 1 to 8; 30 seconds each; 1280 by 720. "Together" is within 6 body heights.

**For the check line on size:** main itself goes under 7% while they're together, for up to 57 ticks. "Never" would be stricter than today's camera.

## Pictures

Git-ignored, because they show fighters: `docs/rendering/img/calm-two/` on this PC. Main is on the left in all of them.

- **For Orb,** with no names, words or interface, at real speed: `1-together.gif` (6 seconds: the two together, lunges, an enemy into the roofs) and `2-stuck-wide.gif` (5.5 seconds: fault 1). Stills: `1-together-t00091.png`, `1-together-t00310.png`, `2-stuck-wide-t00210.png`.
- **For Camera,** with the interface: `for-camera-fight-under-the-map.png`, `for-camera-stuck-wide.png`.

## Limits

- Scripted players, not people, and judged from stills and numbers. I haven't held a pad.
- All from the first 30 seconds of a match, so wave 1. Camera's own read covers the late waves.

## Found on the way: player two has no interface plate (for UI and Simulation)

On both sides, the top left shows player one's plate and the top right is empty for the whole match. It isn't the camera's doing, and by reading it isn't my scene's either:

- The interface counts player one as present and learns of player two only from the event `horde_join` (`ui/core/ui_event_hub.gd`, `_on_horde`).
- The match sends that event only when a seat comes in from being away (`sim/director/horde.gd`).
- The start menu's two-player Start puts both in from the first tick (`render/core/main.gd`, `_on_menu_started`), so nothing is sent.

The same test hides player two's control hints. `hud_check` sends `horde_join` by hand, so it wouldn't notice. **I read this in the code and saw it in my captures; I haven't started a match from the menu to confirm it.**
