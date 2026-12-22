# Crash-through: where the worst frame will come from, and the bench for it (2026-12-21)

Performance and Platform, for the EP, before crash-through is switched on in Orb's copy. Read from the code at 8f7bffde2. **The ranking is a prediction. Nothing here is a timing;** the counts marked "counted" are exact and come from a smoke run of the bench's scripts.

What "switched on" means: `data/combat/depth.json` `walls` (every body meets buildings; every building stands, with see-through), `data/fight/meet.json` `enabled` (a sent body glances, crashes through, embeds, bounces or stops), and `data/biomes/brunt.json` `repeatMarks` 2.

## 1. The worst frame: a swing asked while two players are far apart (Simulation)

With walls on, every `SimSwing.ask` first runs `clearAngle` (`sim/core/swing.gd` 51 and `clearAngle`), so no swing carries a player, partner or rival into a building. It turns a copy of the frame in up to **720 steps**, and at each step tests **every building posed within reach of each kept body**. The step gets finer and the reach wider as a body gets farther from the pivot, so the work grows with about the cube of the distance.

- **Near (one player, the pivot his own): almost free.** So the bot's one-player runs will not show it.
- **Far apart (two seats, a partner, the other fight in two rings): one tick does the whole search.** Refused swings pay too (the rest swing is asked again every `walls.restEveryTicks`).

Counted on planet 7 (medium, 3,055 buildings), a 90 degree swing, two bodies, the pivot on player one, both high above the roofs (so the search runs to the end):

| Apart, units | Steps (counted) | Buildings tried a step (counted) | Smoke time (**not a reading**) |
| ---: | ---: | ---: | ---: |
| 500 | 45 | 17 | 8 ms |
| 2,000 | 45 | 102 | 34 ms |
| 5,000 | 105 | 380 | 0.25 s |
| 10,000 | 210 | 1,017 | 1.2 s |
| 20,000 | 419 | 2,718 | 6.7 s |
| 40,000 | 720 | 5,514 | 25 s |

A 20 degree swing is about a fifth to a tenth of these (20,000 apart: 0.15 s). The smoke times come from a busy PC and only show the size: nothing about the load turns a second into a millisecond. When the pivot is halfway between two airborne players, each is half the distance from it.

**It can be fixed without changing a bit of the result.** A turn about the pivot keeps every point's distance from the pivot. So a building can only ever hit a body if it stands at the body's distance from the pivot, give or take its own half diagonal and the body's. Filtering the candidates to that ring once, before the steps, removes only buildings that could never match. Simulation's call.

### How often it is asked, in Orb's state

**Seen in a running program** (walls on, player two moved 10,000 away, a swing asked): 7 of 11 asks spent 0.13 to 0.24 s in the search, in one frame. With the players together the asks cost 0.5 to 7 ms. Busy PC: sizes, not readings.

**Who asks when the players are apart** (read from `sim/director/swing.gd`):

- **The rest swing** (between Pile-On waves; on in Orb's state). Refused, it is **asked again every 15 ticks** for the rest of the break: up to 40 asks in a 10 s break. If each is refused at 10,000 apart (5,000 from a pivot halfway, about 0.25 s by the table), the game crawls for the whole break.
- **The form pause, and the launch, chase and brawl swings**, as play brings them.
- **The nudge does not**: it is off while the landmark swing is on.
- Nothing caps the separation before the search (two rings, which has a cap, is off).

**Counted in bot matches (partial: stopped for the machine at 4 of 12 matches, and only the bot that stays near the start town):**

| Match (3 minutes each) | Ticks with a swing asked | Farthest body from the pivot |
| :-- | ---: | :-- |
| one player, seeds 77, 78, 79 | 2, 2, 1 | 0 |
| two players, seed 77 | 14 | 47 to 1,774; 11 of them a refused rest swing asked again every 15 ticks (788 to 869) |

So near the start it is rare and cheap. **That says nothing about how often two people are far apart**: these bots stay together. The bot that flies round the planet has not run yet (`crash-bench.mjs asks`, counts only, about 10 minutes).

## 2. A block of bodies meeting buildings in one tick

A Pile-On strike can send several bodies into one street. Each meeting that breaks something runs, in that tick: the fall ladder and the splash on neighbours (`WorldBrunt.take`), a collapse, a heap record (after which the ground memo forgets the columns it reaches, so the next reads are cold), then the planet view's refresh, the ground's tiles re-baked under the heap, VFX's burst and collapse pieces, and the sounds. A row of falls already made a 56 to 65 ms frame on a weak card ([building-falls](building-falls-2026-12-03.md)). One meeting with its fall took about 1 ms in the smoke run (13 ms for the first house, a cold one), so a dozen in one tick is 12 ms or more in the sim alone. The deciding is nothing; **the falls and what follows them are the cost.**

## 3. A steady cost on every tick

With walls on, each of 13 bodies is swept against the buildings along its step (`contactLine`), tested for being inside one (`walls.tick`), and, if the computer steers it, looks ahead for a wall (`steer`). Each query returns every building in several of the index's buckets. In the smoke run (**not a reading**) those three queries for 13 bodies in the densest block came to about 1.5, 1.9 and 1.5 ms a tick (a mean of 26 buildings returned a body): together more than twice the whole Pile-On tick read with the walls off. That is the densest block, in an editor build on a busy PC, so read it as an upper side. The Pile-On tick is already over its 1.0 ms line.

## 4. Not expected to matter

The particle count (the pool holds 460, a tick spawns at most 260 and 200), the see-through (0 to 0.4 ms, measured), the meeting's decision itself, and the launched flight's sweep (one body, a short list).

## 5. Found while reading: the meeting's event is read as the old one (VFX, Audio, Camera)

`SimMeet.meet` sends an event of type `building_hit` with its outcome in `text`, and no `outcome`, `ux`, `uy`, `link`, `h` or `victim` (`sim/core/meet.gd`, `docs/architecture/projectile-meet.md`). The handlers on main still read the older fields. Wherever no `floor_hit` comes with it (every house, and a stop at a tower):

- **VFX** (`vfx_hub._on_building_hit`): the outcome reads as empty and the direction as zero, so **a bounce, an embed or a stop throws the exit burst of a crash-through, two rings and two holes, always toward +x.**
- **Audio** (`audio_scene._buildings`): no height and no outcome, so every meeting sounds as the smallest building at no trim.
- **Camera** (`split_rig`): no `victim`, so it ignores the meeting.

VFX's plan ([ballistic-building-plan.md](../vfx/ballistic-building-plan.md)) and Audio's say what each outcome should do; neither is built. This is read from the code, not seen on screen. It should be fixed before Orb sees crash-through, and it changes the cost too (a full burst for every meeting).

## 6. The bench

Two steps, so the quiet window is spent timing only:

```powershell
node docs/perf/tools/pileon-chase/crash-bench.mjs prepare --dir <new scratch folder>
```

```powershell
node docs/perf/tools/pileon-chase/crash-bench.mjs run --dir <that folder> --out <new folder>
```

```powershell
node docs/perf/tools/pileon-chase/crash-bench.mjs asks --dir <that folder> --out <new csv>
```

`asks` is a count, not a timing (the table in section 1).

`prepare` can run at any time (two scratch exports of HEAD in Orb's state: **off** as today, **on** with the three switches). `run` needs about 25 minutes of a quiet PC. All headless, below normal, on scratch data.

| Scene | What it catches |
| :-- | :-- |
| `micro` | section 1 by distance, section 3's three queries for 13 bodies, one meeting of each building class |
| `city`, one and two seats, off and on | the steady cost and whatever the bot's own play sends into buildings |
| `volley`, off and on | every live pack body sent into buildings at once, every 10 s: all into one building, then each into its own |
| `apart`, two seats, off and on | section 1 in a real frame: player two 20,000 away, swings asked |

It prints a row a run (frame percentiles, frames over 16.7, 33 and 50 ms, meetings by outcome, falls, bodies sent) and the worst frames with each piece's share (`crash-read.mjs`).

**Run so far (smoke, busy PC):** `micro` and `apart` as they are now. The `volley` ran and made 18 meetings (5 through, 3 embed, 9 bounce, 1 glance) and 2 falls; with the walls off it found nothing to send into, which is fixed (both arms now pick from every building) but **not re-run**, nor is the reader's new swing-ask table. The scratch programs segfault on quit, in both arms, after the data is written (the beam runs did too). That is the timing hooks or driver, not the game: [Tools checked](../tools/runs/clean-close-50c46fcd/README.md) on 2026-12-12 (the built game exited 0 on every quit, headless), and the plain release program of e8414f419 exited 0 in all three windowed bench runs today.

**What it cannot see:** anything drawn (the dust's overdraw, the decals, the holes on the card). The window guard does not allow the chase program; a windowed crash scene needs a row in Tools' allowlist. It also sees no other machine.
