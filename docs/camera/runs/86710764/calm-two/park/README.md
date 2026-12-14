# calm-two: the calm camera for two players, step 1, second version (Camera, 2026-12-13)

**The two faults that stopped the first version are fixed: the picture comes back in with the players, and the fight stays in the middle.** Together, it meets every line I can measure. When the players fly apart on purpose it is steadier than main but still misses three lines, and those wait for step 4.

Step 1 of `docs/camera/pile-on-two-players-plan.md`. One patch against main at `867107641`, replacing the one parked on 2026-12-12 (sha1 `4d0bde2c`). The flash reading and the look are Rendering's, and haven't been taken on this version.

## What changes on the screen

- While one view holds both players, they share a middle box and no enemy moves the picture. When one leaves the box, the picture brings the pair back to the middle, then rests. If neither goes anywhere, it drifts there slowly.
- The fighters are one size while the two are together, about 8.9% of the screen's height (main 9.6%). The picture pulls back as the players part and eases in again as soon as they're together.
- A lunge no longer throws the picture: it picks up the player's pace gently, and the edge still keeps them in.
- One player: nothing changes.

`CamParams.POC_TWO` turns it off.

## Rendering's read

Its own script and matches (`docs/rendering/runs/fac7f3815/calm-two/two_camera_read.gd.txt`). The first version's figures are from its record.

| While one view holds both players | Main | First version | **This one** |
| :--- | ---: | ---: | ---: |
| **Planet 7, 16 matches** | | | |
| Fighters' height: middle value, smallest tenth, smallest | 9.6, 7.8, 5.5% | 7.5, 6.3, 4.8% | 8.9, 8.8, 4.8% |
| Together, under 7% | 2.5% | 19.9% | **0.5%** |
| ... longest spell, ticks | 57 | 862 | **51** |
| Players' middle in an outer third | 1.2% | 40.2% | **0.6%** |
| An enemy in the fight under the interface | 1.1% | 10.3% | **0.8%** |
| A player under the interface | 0.2% | 0.4% | **0.7%** |
| The picture still (all ticks) | 3% | 59% | **47%** |
| **Planet 3, 8 matches** | | | |
| Fighters' height: middle value, smallest tenth, smallest | 9.8, 8.3, 5.7% | 8.1, 6.6, 6.1% | 8.9, 8.9, 6.3% |
| Together, under 7% | 1.8% | 19.0% | **0.3%** |
| ... longest spell, ticks | 46 | 1,247 | **30** |
| Players' middle in an outer third | 0.7% | 33.6% | **0.9%** |
| An enemy in the fight under the interface | 0.9% | 4.3% | **0.3%** |
| A player under the interface | 1.9% | 1.5% | **0.8%** |
| The picture still (all ticks) | 5% | 72% | **61%** |

**The price is some stillness,** because the picture now brings the fight back to the middle.

**The pale towers lunge** (ticks 680 to 760): the fastest slide is 1.26 widths a second, against 2.21 in the first version and 1.97 on main. That's camera movement, not a flash reading.

## Together, and split up on purpose

My own read: Orb's build state, 18 matches of 60 s for each pair, both cameras on the same matches. Main in brackets. Rates are a minute.

| | The line | Together | Split up |
| :--- | :--- | ---: | ---: |
| A player off the picture, ticks in 18 minutes | 0 | **0** (53) | **628, missed** (1,488) |
| Hard starts | 58 or under | **37** (11) | **83, missed** (56) |
| Violent starts | none with both idle | **0.2**, none idle (0.3) | **2.6**, none idle (1.0) |
| Direction changes | a quarter of main's or less | **12** (114) | **35, missed** (97; a quarter is 24) |
| The split opens or closes | no more than main | **0.7** (2.1) | **13.2** (13.3) |
| Blows from an enemy never in the picture | 0 | **0** of 802 | **0** of 882 |
| Longest an enemy within reach was hidden, ticks | 15 | **6** (19) | **17, missed** (17) |
| Time the picture is still | | 44% (18%) | 22% (10%) |
| Sideways travel, screen widths | | 7.3 (29) | 18 (33) |

**What still isn't right when they fly apart:**
- A player is still lost for a moment at times: 360 of the 628 ticks are while the split opens and 268 once it is open. Once it is open, that is a little worse than main (204).
- The picture starts moving more sharply than on main. The sharpest start while a split opens or closes is 4.9 widths a second in one tick, against 2.9 on main; together it is 0.6 against 1.0.
- All of that is in the halves of the split, which are still main's. Step 4 gives each half its own calm camera.

## The checks

| | Main's data | Orb's state |
| :--- | :--- | :--- |
| `pile_calm_check`, whole | 50 of 50 | 50 of 50 |
| ... its two-player rows on the first version | fail, as they should | fail, as they should |
| ... with main's camera put back | fail, as they should | fail, as they should |
| `target_frame_check` | 36 of 36 | 36 of 36 |
| `horde_view_read --calm`, 12 runs | not run | 71 of 72 (main 70 of 72) |
| One player, every tick's camera numbers, before and after | the same, 48,000 ticks | the same, 48,000 ticks |

- **The one failure in `horde_view_read`** is on main too: the joining player off their own half of the split for 21 ticks (main 20). It waits for step 4. The 19-tick enemy fault is fixed.
- **The last row** also covers a duel, and two players with the calm camera off.

**New rows in `pile_calm_check`** (`--two` runs the two-player ones alone):
- **The middle:** on Rendering's definitions, the pair's middle in an outer third at most 5% of the time, an enemy in the fight under the interface no more than on main plus 1 in 100, and the fighters under 7% of the height for no more than 60 ticks in a row. The first version reads 60%, 10% and 576 ticks in Orb's state.
- **The size:** two players part by 10 to 26 body heights and come back, and 2 s later the fighters are their size again. With one up to 6 body heights over the other, they are never under 7%.

**One rule of the count changed.** A player whose chest is within half a body's width of the dividing line now counts as drawn, since half of them is in each picture. Without it, the check called a player standing on the line, as the split closed, off the picture for 3 ticks. The table above uses the strict count.

## Limits

- Scripted players, not people.
- The interface's place is Rendering's reading at 1280 by 720. If the interface moves, the row's numbers must move with it.
- For one player, the picture's height still jumps when an angled shot begins. That's its own small park, after step 4.
- The new rows add about a minute and a half to each run of `pile_calm_check` on Orb's PC, and CI runs it twice.
