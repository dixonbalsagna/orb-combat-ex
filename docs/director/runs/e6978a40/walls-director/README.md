# Walls, the director's side (ADR 0015)

Encounter, 19 December, for the EP's brief: Game Design's `docs/design/rulings-2026-12-19.md`, sections 1, 4, 5 and 7, built on Simulation's switch (`walls` in `data/combat/depth.json`, read as `S.wallsOn`). Simulation's contact stops a body's own movement at a building's face. This park does the rest. With the walls off, nothing here runs.

**It lands with or after Simulation's park** (`docs/sim/pending/walls/`, all three patches). It uses `S.wallsOn`, `SimSwing.ask`'s `"min"` and `SimFighter.lineWayOut`. Cut on 0ae716f25 with Simulation's three patches applied.

## Re-gated on today's main, 21 December (after Simulation's walls and projectiles landed)

Simulation's walls park landed (b7049e901), then its projectiles (bb8f21a64). **Both patches here apply as they are on 641c20057**, with walls-sends and its juggle grant after them. Re-diffed on 8aee3bb41, the content is the same line for line; only the hunk positions moved, and the patches here are the re-diffed ones.

Gates (the whole stack: these two, walls-sends and its grant):
- **On 8aee3bb41, with Simulation's projectiles applied from its park:**
  - the 12 AI matches with the walls and the meeting off: 0 of 12 differ from clean main, in main's data and in Orb's state (57 keys of 54 rows);
  - the data job: 46 steps, 0 failed;
  - main's data: Simulation's core walls_check 9 ok, meet_check 20 ok, juggle_check 0 failed; this park's walls_check 38 ok; horde_check 458 checks, 0 failed;
  - Orb's state: walls_check 38 ok, core walls_check 9 ok, meet_check 20 ok, juggle_check 0 failed.
- **On 641c20057 (projectiles landed):** the game code is the same as above (only Simulation's meet_check and juggle_check grew). The data job: 46 steps, 0 failed. In both states: meet_check 22 ok, juggle_check 0 failed, core walls_check 9 ok, this park's walls_check 38 ok. Orb's state, horde_check, CI's three parts: a 176, b 95, c 191 checks, 0 failed.

## Re-cut, 21 December: two fixes found by walls-sends' gates

Re-cut on today's main (2771a4c7e) with Simulation's walls park. The whole walls sequence applies in order: Simulation's walls, this park, Simulation's projectiles, Encounter's walls-sends.
- **The two-fighter ratchet.** `closing()` named the rival with `SimRoster.opp`, and today's main counts that against its baseline (365 against 364: the data job failed). It now asks whether any other fighter is on its way in with MEET, looping over `S.fighters`. A meeting is the two of a dare, so in a duel it's the same answer, and Pile-On has no dares. 0 of the 12 AI matches' hashes change, in main's data or in Orb's state.
- **A juggled body is the juggle's.** `DirWalls.tick` skipped launched and downed bodies but not a juggled one, so its net could move a juggled body off its arc. It broke Simulation's core `walls_check` row, "a juggled body sent at a face is moved only by its arc and the juggle's own contact". Bisected: it passes with Simulation's walls alone and fails with this park added. `tick` now leaves a juggled body to the juggle's own contact (`SimJuggle._walls`). Core `walls_check`: 0 failed, in main's data and in Orb's state. The 12 matches: 0 of 12 change in either state.

The rest is as first parked below.

## What it does (`sim/director/walls.gd`, `DirWalls`)

| Ruling | What the director does |
| :--- | :--- |
| §1: attacks arc over a building between attacker and target | A body closing on its target arcs over any building between where its rush began and where it ends. That means a lunge, a zip, a chase, an exchange's close, the flight strike's loop, a pack body's step, and the meeting after a dare. After each tick's step it is held above a line: up from its start to the building's near roof corner, along the roof one body height (`clearBh`) over it, then down from the far corner to the rush's end. It never stops at the wall and never ploughs through. It applies to every fighter: depth.md §5's split by care isn't made. **A body sent by a blow never arcs** (Game Design's ruling on §2, 19 December). That's a recoil shove, a pop, a knock-back's drift or slide, or Pile-On's medium send. `DirWalls.closing`: a rush with a target, or either body of the meeting (the `MEET` approach). |
| §2 (Game Design's ruling, 19 December): a sent body at a face | A knock-back sent as a rush (a drift, or a short slide) at 1,500 units/s or faster (`sendLine`) whose own way meets a standing building under its roof isn't a rush through it. World's brunt takes the body at that building: the knock's existing wall plan, `DirLaunch._wallPlan`, at the drift's own speed, gives the flight to its face, then the ladder and the wall slam. The glance is off in main's data, so a flat drift always slams. This is `DirLaunch._wallsSend`. **When no flight reaches it** (World: too far for the speed, the ground in the way, a barred landmark), the drift stops short of the face instead, at the same speed over a shorter way, because the contact can't stop a rush. It isn't an aim: no care roll, no cone, no draw. Today that's only an airborne tier-4 drift (8 bh in 20 ticks, 1,800/s); ground knocks of tier 2 and up are skid launches already. Under the line, the stop at the face is Simulation's next cut (a flag on the rush). The wall knock's launching moved into `_wallGo`, shared by both. |
| The burst (Combat) | The power-up burst's shove (`DirInterrupt.burst`, 1,800/s) is a shove, never a send, whatever its speed. It's a velocity, not a rush, so Simulation's contact stops it at a face like a walked push: no brunt, no slam, no stagger. ADR 0014: the defender's way out never becomes a punish for standing near buildings. A note at the line and row W8 hold it. pushSpeed stays 1,800. |
| §1 and §4: no body inside a building | Some bodies end a tick inside a building: a rush that ended in one, or a body the exchange placed after the step. Each is put at the nearest clear place (Simulation's `lineWayOut`) on the same tick, so none is ever drawn inside. A launched or down body is World's (the brunt). So is a pack body while a swing eases it out (Simulation's `_packOut`). |
| §4: pathing over, and the computer's retreat | A computer fighter or pack body may steer along the line at a building ahead, within 4 bh (`lookBh`). If it's below that roof plus 1 bh (`clearBh`), it climbs. At the face it goes straight up until it's a body height clear, then comes on, and it holds that height over the roof. A retreat works the same way, so it never keeps pressing into a wall. There's no route-finding round blocks. |
| §4: Pile-On's open places | A pack body whose circling place falls inside a building takes the nearest open place on its circle. It tries 10° steps either way, up to 18 each way. |
| §5: the swing choice and the stop-short | Every swing the director asks for passes its own minimum to Simulation's `SimSwing.ask`: a rest 45° (horde.json `rest.swing.minDeg`), a tip 3° (`tip.minDeg`), a nudge or a jolt its own `leastDeg`, and every other kind the least swing that runs (20° while the landmark swing is on, else 2°). The core cuts the swing at its last clear angle and refuses it below that minimum. With the walls on, a rest swing refused that way is asked again every 15 ticks (`restEveryTicks`), not every tick, because its pick is costly. |

The numbers are in `data/director/interrupts.json` `walls`: `lookBh` 4, `clearBh` 1, `placeStepDeg` 10, `placeSteps` 18, `restEveryTicks` 15, `sendLine` 1,500.

## The patches

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `walls-director.patch` | `sim/director/walls.gd` (new); `exchange.gd`, `ai.gd`, `horde.gd`, `swing.gd`, `launch.gd`, `interrupt.gd` (a note) in `sim/director/`; `data/director/interrupts.json` `walls`; `sim/director/tools/walls_check.gd` (new); `docs/director/tools/director-checks.json` (its row) | Encounter's |
| `grant-tools-interrupts-schema.patch` | `tools/schemas/director-interrupts.schema.json`: the `walls` block | **Tools' (a grant).** The schema is closed |

The hooks are one line each:
- `DirExchange.dirUpdate`: `DirWalls.tick` last, after every placement;
- `DirAI.aiInput`: `DirWalls.steer` after its approach cap;
- `DirHorde.aiInput`: the open place, and `steer` for the wind-up step and the circling.

The walls check's row has plan `keep`, so Encounter's CI runner runs it. It needs no CI change.

## The rows (`walls_check.gd`, 20 checks)

Every row stages its fight among the buildings the line meets on field planet 7: `planetGen` 3 with no `touch`, which has 23 across the line. The default world (`touch` 3) has none. Each row sets the walls itself, and a duel turns Pile-On off by name, because in Orb's state Pile-On is the default match and a computer seat there is an empty one. Results are on main's data, then in Orb's state.

- **W1:** the director's lunge from the middle band (`DirBands.begin`, as a press there starts it) at a rival standing past a building. It's never inside the building, it clears the roof by 75 (one bh), and it closes.
  - Main's data: its blow lands on tick 32.
  - Orb's state: a lunge there arrives without a blow, because a blow is a press of its own. It ends 262 from the rival, in reach and out of the building.

  With the walls off (the control) it goes through the building for 4 ticks.
- **W2:** a body steered along the line at a building, both ways (an approach and a retreat). It crosses in 148 and 145 ticks, never inside, 121 and 83 over the roof. Without the climb (the control) it presses the face for 589 and 550 ticks and never crosses.
- **W3:** a circling place inside a building. The open place is 12 steps round, and no nearer step is open.
- **W4:** the minimums: rest 45, landmark 20, tip 3, and the least swing now (2 on main, 20 in Orb's state with the landmark swing on). A staged 60° turn that the stop-short cuts is refused as a rest and taken at its clear angle as a launch: 4.0° on main, 32.0° in Orb's state.
- **W5:** two computer duels and a Pile-On run, each 2,400 ticks beside the tallest building across the line, walls on. In each state, no body is inside a building at any tick's end, and no computer body is stuck at a face for 3 s. Bodies do come near the walls:
  - duels: 504 and 131 body-ticks within 2 bh of a face on main; 135 and 153 in Orb's state;
  - Pile-On: about 2,500 in each state.
- **W6:** a body sent by a blow (a point rush) through a building. It never arcs: its highest point is 1,245, under the roof at 1,662. Once its rush has ended, it's never inside at a tick's end. While it flies it still goes through, for 2 ticks: stopping it at the face below 1,500 units/s is the next cut.
- **W7:** the meeting after a dare (`DirBands.meet`) with a building between the two. Both arc over it (the lowest 465 against a roof of 405), and neither is ever inside it.
- **W8:** the burst's shove into a building, with the rival 90 short of its face. It stops at the face (0.0 short at the nearest) and is never inside: no brunt, slam, stagger or damage. With the walls off (the control) it goes into the building for 86 ticks.
- **W9:** a knock-back's drift into a building with the aimed wall off.
  - Tier 4 (1,800/s): the brunt takes the body at that building (aimed at it, launched).
  - Tier 4 with the walls off (the control): the rush it was.
  - Tier 3 (1,463/s, under the line): the rush it was.
  - Tier 4 with no flight reaching the building (World's fallback): the drift stops 0.01 short of the face and is never inside.

  The rows are here, not in `knock_wall_check`, because CI runs `walls_check` (plan keep) and `knock_wall_check` is plan off.

## Gates

All of these ran on 0ae716f25 with Simulation's three walls patches and both of these applied. Results are for this cut: the knock-back ruling, the send path with World's fallback, and the burst.
- `git apply --check` on top of Simulation's park: clean. 0 CR bytes. No leaked paths.
- **The walls off change nothing.** 12 AI matches: a duel on the default world (with no key and with `"walls": false`), gen 2 and field planet 7; Pile-On on the default world and on field planet 7; seeds 4 and 12345; 3,600 ticks each. Every gameplay hash at 1,200, 2,400 and 3,600 ticks matches the tree with Simulation's patches alone, line for line, on main's data and in Orb's state.
- `knock_wall_check` (the wall knock's launch now goes through `_wallGo`, and `_wallPlan` takes an optional speed): its output matches the tree with Simulation's patches alone, line for line, 32 ok.
- `walls_check`: 20 checks, 0 failed, on main's data and in Orb's state.
- Encounter's runner (`--plan=keep,beam,2v2`): all 35 checks ok, `walls_check` among them.
- The data job, with the new files tracked: 41 steps, 0 failed.
- `load_split` ok, and horde_check (main's data 399/0; `--trial` 401/0), on the first cut. Nothing they read changed since outside code behind `S.wallsOn`, as the hashes show.

## Open, for the EP to route

- **Under the line** (Game Design's §2): a sent rush below 1,500 units/s stops at the face. That's Simulation's next cut, a flag on the rush. For the knock's drift alone, the fallback's few lines here would do it at send time with no flag, because its path is straight and known; that's offered in the report. World is fixing the slam's place on a turned building in brunt.gd.
- **The trial row for Orb's copy** (§7's "then"): the walls in `tools/trial-switches.json` once both parks land.
- **The see-through building** is Rendering's and Camera's (§5). Until it's in, a wall a fighter touches may be drawn lowered (Simulation's note).
