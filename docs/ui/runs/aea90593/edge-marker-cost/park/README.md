# The edge-pointer stutter (UI, 2026-12-12)

**Patch:** `edge-marker-cost.patch` (on aea905935; `ui/widgets/ui_split.gd`, `ui/widgets/ui_incoming.gd`, `ui/hud/ui_hud.gd`, `ui/tools/hud_check.gd`, one line in `docs/ui/hud-spec.md`). No new words, no data change.

## The cause (measured, on 7f6ee8df1 in Orb's full state, 1p brawl, seed 77)

Performance's reading of the code is right about the search, but the body it grows from is not a fighter in the picture.

- One player's Pile-On keeps the second seat **away**: a body parked at height 30,000 that nobody sees. The HUD still ran the chip search for the pair every frame and then threw the result away.
- From match tick 5767 to 5838 that parked body falls **behind the camera plane** (the camera is tilted; fighter depth and `focus_z` were both 0, so tilt is the only way out of the flat projection; read from `split_frame.gd`). `project()` clamps the depth to 1, so its "drawn height" reads 8,900 to 58,000 px on the headless screen and about 100,000 px at 1280 by 720 (most seen in that run: 311,000; normal is 70).
- The search reaches `h * 2.5`. It stops early only when it finds a clear place. **On the headless runs' 64 by 64 screen there is none** (the chip is 96 by 26, the screen 64 wide), so it walked the whole reach: **6,867 to 44,621 places a frame**, 10 to 93 ms in that call. It lasts as long as the parked body is behind the camera.
- **At 1280 by 720 the same ticks did not stutter**: the first place is clear, so the huge reach is never walked (HUD and audio together at most 2.0 ms over ticks 5760 to 5850). The stutter in the timed runs comes from the headless screen's size. A real screen can reach the same walk only when no place is clear (a fighter drawn tall enough to shut the whole edge).

The smaller burst near tick 9170 was not traced; in one player no chip is searched for now.

## The fix

1. **A seat away: no search.** The `horde_away` test now comes before `UiSplit.pointers`, not after it. The chips were already emptied there.
2. **The search is bounded** (`UiSplit._dodge`, and `UiIncoming._clear_of`, which had the same shape): it stops once both ways have reached the edge (each further step repeats a place already tried), and gives up at once when a fighter's distance rule covers the whole screen. It gives the same answer as before: a clear place whenever the old one found one, and the same place.

## Proof

| | main | fix |
|---|---|---|
| 1p Pile-On, 40 frames, a body 9,000 px tall | 40 places tried | 0 |
| two players, one 9,000 px tall, places in one frame | 3,063 | 4 or fewer |
| the whole edge shut, one chip (1280x720 check) | 413 | 236 or fewer |
| incoming marker, fighter taller than the screen | 2,335 | 2 or fewer |

- `hud_check`: **9,087 checks, 0 failed**, no script errors (9,077 before, plus 10). The new rows are `_chip_search_rules`, at 1280x720 and 1280x800.
- On main with only the counter added, the 8 new cost rows fail (`runs/rows-main.txt`).
- Bounded against unbounded (the old functions copied into the check): 1,500 cases over five screen sizes, heights 2 to 20,000 px, all directions, both chip sizes: **0 differ**, chip and incoming marker.
- Same tick, old beside new on each frame's own anchors, four brawls (1p and 2p; 1280x720, 1280x800, 64x64; 6,419 HUD frames each, 4,784 chips): **0 frames differ**. Most places tried in a frame: 86 (`runs/same-tick.txt`).

## For others (nothing needed for this fix)

- `SplitFrame.hud_anchor` gives nonsense for a point behind the camera (position in the millions, height over 100,000 px) with `visible` false. UI no longer reads it for an away seat; other readers of `h` might (Camera's).
- The timed stall numbers are of the headless 64 by 64 screen; a timing harness that sets 1280 by 720 would measure what a player gets (Performance's).
