# The rest swing aims at the lens, the shown list, and Pile-On's tips

Encounter, 17 December. Game Design's [rulings-2026-12-15.md](../../../design/rulings-2026-12-15.md): §3.1 (the view read), §4.1 (the rest swing aims at a landmark behind the fight), §5 (one shown list), §2.1 with §5.2 (the tips), and §2.3 (both run under the landmark switch in Pile-On). Everything is off on main and Pile-On only. Every key is in `data/fight/horde.json`, which only a Pile-On match hashes, so the duel replays don't move.

**Held, as the EP asked:** no weight is tuned, and §4.2's two lines and the inside-wave line aren't judged until Rendering confirms that `inView` matches the picture (the data is in [runs/c66d2c3a/view-read](../../runs/c66d2c3a/view-read/README.md)). The reads below are reported, not judged.

## What changes, with the switches on

- **The rest swing aims at the lens** (`rest.swing.lens`, off).
  - Among its 45° to 135° either way, it takes the size that ends with the best landmark in view (World's `inView`) inside the lens behind the fight, as near the middle as the sizes allow.
  - The score is lens.unshown (20) for one not yet shown, plus its kind (city 3, town 2, peak 1), less lens.centre (1) times its distance from the middle over the lens's half width.
  - The rest's own variety costs (`sameSize`, `sameSide`) still choose among the sizes that show one.
  - With none in reach, today's score decides, as before.
- **The shown list** (§5.1) is kept while the tips or the lens are on.
  - Every `tip.showEvery` (30) live ticks, a landmark in the lens behind either seat at `tip.showRuns` (2) samples running is marked shown. So is one within `nudge.closeD` (3,000) of a seat.
  - It's one bit a landmark, in seat 0's Pile-On slots (5 slots of 31), empty at each run's start.
  - The rest swing, the tips and the lean's pick read it.
- **The tips** (`tip`, off). A heavy that fells a pack body may tip the course 3° to 8° at the impact, at least 3 s apart, by the jolt's score, pivoting on the seat.
  - **Where it aims:** the best town or city in sight within 60° of straight behind the fight, either side, not shown and not steered away from. A city beats a town, then the fewer tips to bring it into the lens, then the nearer the middle.
  - **A send at a building off the ring** tips toward that building, up to 8°.
  - **With nothing to aim at:** the direction score's best in that window, else no tip.
  - **Two players:** a standing partner's sweep limit clips it, and under 2° it's refused.
- **The lean's pick** (for the lean, later) is the nudge's own score within `lean.aimDeg` (20°) of the heading, leaving out the steered-away list and anything shown.

## How it's built

- `sim/director/swing.gd`:
  - `lensOn`, `_lensPicks`, and the lens branch in `atRest`;
  - `showOn`, `_showTick` / `_showSample`;
  - `tipOn`, `atFell`, `_tipAim`;
  - `leanPick`;
  - "tip" appended to `CAUSES`, so the others keep their numbers.
- `sim/director/horde.gd`:
  - the shown list's slots (`T_SHOWN`, `T_LENS`), sized only while it's kept;
  - `_send` returns its plan;
  - `_fell` calls `atFell` after a seat's heavy send.
- `sim/director/tools/horde_check.gd`:
  - T30 records the view at each wave's start and end (`_viewKeys`, `_viewRead`), as §3.1 reads it;
  - `--t30view=<seeds>` prints the read, and `--tips-lens` adds the tips and the lens to it;
  - new sections T31 and T32.

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `lens-tips.patch` | Encounter | `swing.gd`, `horde.gd`, `horde_check.gd` |
| `grant-horde-data.patch` | `data/fight/horde.json`'s owner | `tip` and `lean`, and `rest.swing.lens`, all off |
| `grant-tools.patch` | Tools | `fight-horde.schema.json`: the same keys. None is required, so the validator's fixture needs nothing |

All three apply on 4d8ddb22e, after the rear-third park.

## Rows

**T31** (the tips and the shown list), on a staged small-planet match:
- **Off:** a heavy fell tips nothing.
- **§5's first row:** an unshown town 35° off straight behind.
  - The first tip takes it to 27.2°, the second to 19.2°, inside the lens.
  - Two samples running mark it shown.
  - The next tip aims elsewhere.
- **§5's second row:** a town already shown is passed by.
- **§5's third row:** in the lens, out, in again: not marked. In for two samples running: marked.
- **§5's fourth row:** nothing within the window: the direction score's best, or no tip. With fallback "none", no tip.
- **Spacing:** 1 s after a tip, none. 3 s after, the usual rules.
- **A send at a building off the ring:** tips 8° toward it.
- **Two players:** a partner standing 2,000 units off refuses it; in the air, it's taken.
- **§5's last row, a duel:** with the tips and the lens on, the duel plays tick for tick as with them off (same hash).

**T32** (the lens):
- The rest swing turns −124.3°, ending with the town 0.0° off straight behind.
- The same town once shown scores 20 less.
- With the lens off, the rest swing turns by today's score.
- With nothing in reach (staged with a test switch, since every spot on the small planet has a landmark some size could show), the lens on turns as today's score does.

## Results

**Checks, on d5cc70489 with the rear-third park:**

| | Main's data | Orb's state |
| :--- | :--- | :--- |
| `horde_check` in full (Orb's `--trial`) | 370 rows, 0 failed | 371 rows, 0 failed |
| T31 and T32 | 16 rows, 0 failed | (in the full run) |
| `validate.js` | passes | |
| `validate.js --self-test` | 2 failed, the same 2 as clean main had then (Tools' fix, 6e3b7b0dd) | |

**The read** (Orb's state, small planet, Medium, T30's eight seeds; reported, not judged):

| | Before (rest swing only) | With the lens and the tips |
| :--- | ---: | ---: |
| Rests ending with a landmark in the lens | 21 of 56 | 56 of 56 |
| ... bringing something no earlier view held | 15 of 56 | 25 of 56 |
| Seeds that never show one | 1 (seed 19) | 0 |
| Waves ending with something their start view didn't hold | 8 of 64 | 14 of 64 |
| Tips a minute, alone | | 11.2 to 12.5 (72 to 82 a 6.5-minute run) |

- "No earlier view held" counts the start-and-end views, not the shown list, so it undercounts. A landmark the tips showed mid-wave isn't new to the read, but it isn't new to the swing either. §4.2's line "where an unshown one was there, 4 in 5 pick it" needs the rest's own record of what was in reach, which T30 will read when it's judged.
- **Tips:** §2.4 sends it back to GD past 12 a minute alone. Three seeds are just over: 12.4, 12.5 and 12.4. T30's hunter pad presses heavy often, so a player who mixes blows would see fewer. That's a number for GD, and the minimum gap is data (`tip.minSec`).
