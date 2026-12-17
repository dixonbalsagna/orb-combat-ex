# In each rest between Pile-On waves, the way you fly swings round

Encounter, 2026-12-15. Game Design's [rulings of 15 December, section 1.1](../../../design/rulings-2026-12-15.md) (committed as 16d189d24), from Orb's playtest ("I want to see the direction change during the fight"), on the EP's brief. Behind its own switch, off on main.

## What changes

Today a Pile-On run flies one great circle round the planet: nothing in Pile-On turns the ring. With the switch on:
- **When:** once in each 10 s rest between waves, so 7 in a run. It starts once the last fall's flight has ended. It is at rest at least 2 s before the next wave begins.
- **How much:** 45° to 135°, chosen by the swing's own score, as in a one-on-one: new ground worth seeing, never people. Its own variety marks down a size within 30° of the last one, and the same side again.
- **How fast:** 30° a second at the peak, eased in over 20 ticks and out over 10. That's the core's "form" rate, until Simulation names a "rest" one.
- **Pivot:** the player, who keeps their place on the screen while the world wheels round. With two players, the swing law's own pivot.
- **What stops it:** swing motion "off" refuses it, and a beam brings it to rest, as with every swing. Its size is capped by what's left of the rest, so it never runs into the next wave. (The player's own turn, which wins over it, comes with the turn's build.)

## How it's built

- **The data,** in Pile-On's own file, `data/fight/horde.json`: `rest.swing` with `enabled` (false), `minDeg` 45, `maxDeg` 135, `settleSec` 2, `reach` 6000, `cause` "form", `moment` 3, `sameSize` 6, `sizeBand` 30 and `sameSide` 2.
- **Why there and not in `data/director/swing.json`:**
  - Every duel's data hash (`DirData`) takes in that file's whole text while the swing is on, as it is on main.
  - The first build put the block there, so main's cross-process replay hashes moved with the switch off (the EP's gate caught it).
  - `horde.json` is hashed only in a Pile-On match. With the block there, `swing.json` stays byte for byte main's, and so do the duel hashes.
- **The code,** in `DirSwing.atRest`, asked on each tick of the rest from `DirHorde.tick`:
  - "rest" is the swing director's tenth cause, using the swing's own score (plus the rest's moment), ask and feed line ("SWING rest");
  - only one big swing runs in a rest.
- **Simulation's line** (`sim/core/swing.gd`, `_pair`): in Pile-On with one player, the empty seat is parked far away. The swing law's speed limit shrinks with each body's distance from the pivot, so that seat would slow every swing to a crawl. With one seat in the run, the pair is that seat twice. Nothing else changes: no swing ran in Pile-On before this.
- **For Orb's copy:** a trial row `rest_swing` (Tools), and its Pile-On-only line in Netcode's trial setup with the swing's own tool force (as the landmark swing has).

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `rest-swing.patch` | Encounter | `sim/director/swing.gd`, `sim/director/horde.gd`, `horde_check`'s T30 |
| `grant-horde-data.patch` | `data/fight/horde.json`'s owner | `rest.swing`, off, and the rest's note |
| `grant-simulation.patch` | Simulation | `SimSwing._pair` in Pile-On with one player |
| `grant-tools.patch` | Tools | `rest.swing` in `fight-horde.schema.json` |
| `grant-tools-trial-row.patch` | Tools | the trial row `rest_swing` (`rest.swing.enabled` to true) |
| `grant-netcode.patch` | Netcode | `rest_swing` in `net/tools/trial.gd` |

All six apply on main (228e7c089).

## The look gate

Before and after from the same run: the capture hook's Pile-On scene ("pileon1", one player on its scripted pad), seed 12345, Orb's state, two web builds that differ only in the switch. Left is off, right is on. The first rest's swing is 76° and runs from tick 2038 to tick 2205. The next wave starts at 2590.

| Still | What it shows |
| :--- | :--- |
| [tick 2038](img/rest-swing-tick2038.png) | The swing's first tick: the two are the same, except that the cracks on the cliff face (left) aren't drawn on the right |
| [tick 2077](img/rest-swing-tick2077.png) | 40 ticks in: the world has started to wheel round the player. The city block on the left falls back and the hillside comes round |
| [tick 2130](img/rest-swing-tick2130.png) | About 40° in: the hillside village fills the view where the city's towers stood |

For the look gate, two things to look at:
- **The player keeps their place across the screen, but sits about 80 pixels lower** while the line turns. That's the camera framing the ground on the new line. It's Camera's to judge.
- **The cracks on the cliff face disappear on the swing's first tick.** That's Rendering's to judge.

No marker, caption or cut is added. Both are from software-rendered captures at 960 by 540. The builds were made before the data moved to `horde.json`. T30 gives the same swings both ways, so these show the same thing.

**The whole swing,** in, peak and out: [rest-swing-whole.gif](img/rest-swing-whole.gif) (3.3 MB, every third tick from 1999 to 2215, the switch on: Reduce flashing off on the left, on on the right). It ends at [tick 2205](img/rest-swing-end-tick2205.png), 76° round: the hillside village and its slope fill the view.

**Both flash modes, the switch on, over that whole swing** (`capture-web.mjs`, one capture at a time, idle priority; `analyse-frames.js`):

| Mode | Frames | Primary reading | Verdict |
| :--- | ---: | ---: | :--- |
| Reduce flashing off | 217 | 0.5 | PASS |
| Reduce flashing on | 217 | 1 | PASS |

The gate is 2.5 in any second. The Pile-On clips in `tools/flash/sources.json` are 1,500 ticks, and this scene's first rest begins at 1990. So the clip here is taken over the rest itself, from the same capture hook.

## Results

**T30 (`horde_check`), in both states:**
- Three whole runs alone with the hunter pad: every rest swings once (7 of 7 each run), 45° to 135°, on the player. None starts while a fall's flight is still going, and every one is at rest 2 s before the next wave.
- Across the 21 swings, at most 9 (main's data) and 8 (Orb's state) fall in any 30°. One way takes 62%, under the 65% line.
- Against the same three seeds with it off, the runs cover more of the globe: 20° cells under the player, 14 against 8 on main's data, 4 against 3 in Orb's state. They meet as many biomes, and last as long, within 2%.
- Off, and with swing motion "off", there's no rest swing.

**Faults** (main's data, T30): each breaks its rows.

| Fault | What T30 caught |
| :--- | :--- |
| More than one swing a rest | each seed's run: 2 to 4 swings in a rest |
| Starts during a fall's flight | "a flight going" on every seed |
| Not capped by what's left of the rest | a swing still turning less than 2 s before the wave |
| Pivot off the player | on every seed |
| No variety of its own | 12 of 21 sizes in one 30°: half is 10 |

**The replays, main's data, the switch off,** after the data's move (today's main c7c4f233a, then the same with all six patches): `replay_xproc_check` gives Hard 73ea32118c5d533a, Easy 95bcdab8c4e55050, Medium ea377f00d52091ca on both. Those are main's. T30 again, in both states: the same swings, size for size, as before the move. Pile-On rollback and desync: 0 failures.

**The gates, main's data (the switch off), before the data's move:** `horde_check` 342 checks, 0 failed. Parity's golden check passed. The cross-process replays agree. Fights 0 failed. Rollback (trial and Pile-On) and desync 0 failures.

**Orb's state:** `horde_check --trial` 343 checks, 0 failed (re-run after the PC's crash cut the first). With the rest swing on, the camera's `target_frame_check` passes 36 of 36.

**The calm camera, with the rest swing on: 3 of 65 fail.** `pile_calm_check` says "still: after 5 s in the boxes the picture panned on 50 ticks" (53 on one), on its three Pile-On gates (seeds 1000 to 1002). With the switch off, the same copy passes all 65. During the swing the camera moves, framing the ground on the new line: the "about 80 pixels lower" in the stills. Game Design's rule is that the player keeps their place on the screen while the world wheels round. So the camera should hold through a rest swing, or the row should leave out the ticks when the line is turning by design. Both are Camera's.
