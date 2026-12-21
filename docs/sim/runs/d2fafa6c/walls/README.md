# walls: buildings collide, re-cut on today's main and batch 2 (Simulation, 2026-12-22)

The EP's brief of 22 December: ADR 0015, buildings collide, for the pre-alpha. Re-cut on 142a9954a with the EP's batch 2 applied (the 19 patches, in its order). The first cut (19 December, on 9ad6d706a) is in `docs/sim/runs/9ad6d706a/walls/park/`.

**It applies after batch 2,** and on 4f70a7572 with batch 2 (batch 2's own heap-records.patch needs a re-cut there: `tools/world-checks.json` moved). The design is in `docs/architecture/walls.md` (in the patch). Gates: `docs/sim/runs/142a9954a/walls/gates.txt`.

## Re-gated on today's main (2026-12-21)

**The three patches apply as they are on 63638ac51** (Netcode's snapshot cuts landed) **and on 9c97bf4eb**; nothing in them changed. The full record is `docs/sim/runs/63638ac51/walls/gates.txt`: 312 runs of CI's own steps, read from ci.yml, in main's data and in Orb's full state (57 keys of 54 rows).

- **With the walls off every gameplay hash is main's:** the hash trace is 300 of 300 lines in both states, parity is 90 ok with the golden check passed, and every rollback and desync run passes. The Pile-On rollback in Orb's state makes 120 comparisons with 0 failures.
- **walls_check** is 9 of 9 in both states; its negative control fails the 4 contact rows.
- **Netcode's in-place copy** finds fields by reflection, so `S.wallsOn` and `Swing.nextMin` need no SNAPSHOT entry. The walls add no Fighter sub-object.
- **CI's jobs, all passing:**
  - godot-sim, with the 58 input tests;
  - godot-parity, -b and -c; godot-states, godot-sim-b, godot-horde, godot-grab and godot-roll-render;
  - every net job, except the ENet and socket checks, which run in CI only;
  - Rendering's 15;
  - every Orb's-state job: Pile-On parts a, b and c, the input tests, b to f, and anim.
- **Not run here:** camera, audio, UI and the render-only jobs (godot-parity-d, roll-render-b and -c, audio-vfx, vfx-hash, director, world). With every hash the same, they read the same sim.
- **The data and sim jobs:** 47 of 47 on 63638ac51, and 46 of 46 on 9c97bf4eb (web_parity's self-test is gone there).

## The patches

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `walls.patch` | 93d5f493 | `data/combat/depth.json`; `sim/core/` `depth.gd`, `state.gd`, `sim.gd`, `hash.gd`, `replay.gd`, `fighter.gd`, `swing.gd`; `sim/core/tools/` `places_check.gd`, `pose_index_check.gd`, `walls_check.gd` (new); `docs/architecture/walls.md` (new) | Simulation's |
| `grant-world-inband.patch` | 548407cb | `sim/world/structures.gd`: `inBand` and `buildIndex` | **World's (a grant),** as in the first cut |
| `grant-tools.patch` | 8ede7069 | `tools/schemas/combat-depth.schema.json` (optional `walls`); `.github/workflows/ci.yml`: walls_check and its negative control, written after the fights check in godot-sim (about 20 s each) | **Tools' (a grant).** Tools places the steps |

All apply with `git apply`; 0 CR bytes.

## The switch, for Encounter (unchanged)

- `data/combat/depth.json` `"walls"` (off on main) is copied into `S.wallsOn` at the head of a match. A setup's `"walls"` overrides it.
- Pass a swing's minimum in `SimSwing.ask({..., "min": degrees})`. `SimSwing.clearAngle` gives the clear angle.
- `SimFighter.lineWayOut(S, x, y, z)` gives the nearest clear place for a body inside a building.

## What changed from the first cut

**The merge.** The first cut's three patches were merged three ways onto today's code: the first cut against its own base (9ad6d706a) and today's main with batch 2.
- Four places met rings step 1's lines in the same spot: the `ringsOn` and `wallsOn` switches, their resets at a match's head, the replay's data hash, and the swing's free pivot. Each keeps both: the split pivot is the walls', with rings' "not split" check in it.

**What the juggle, rings and the swing index changed under it:**
- **The juggle.** The walls' line contact leaves a juggled body to the juggle's own building contact (`SimJuggle._walls`), so a juggled send never meets two. A juggled body a swing carries into a building leaves with its arc: `SimSwing._packOut` moves the arc's start too, or the next tick of the arc put it back.
- **The swing index.**
  - A bug fixed: the walls' per-tick backstop stopped a swing inside the swing tick's standing-cache window and returned with the cache still on. It now turns the cache off first.
  - The walls' candidate search (`_nearOn`) reads the index's cells, with one reach for all (the largest building's half diagonal), instead of walking all ~3,400 buildings each check. The test on each candidate is the walk's own.
- **Rings.** Each ring's line keeps its own buildings' index and poses, so the walls run on each ring's own line. A body carried at a join keeps its true place. A juggled one keeps its arc and meets buildings by the juggle's contact; any other leaves by the nearest way out on its next step.
- **A check of its own.** `walls_check.gd`, with a negative control (`SimFighter.wallsBlind`, tests only). The first cut's rules probe was never kept; this replaces it with nine rows, the old eight rules among them, plus the juggle, the carry and the backstop.

**Not here:** Game Design's re-ruled section 2 (a hit body is a projectile that glances, crashes through, embeds or bounces). The walls only stop a body's own movement, which section 2 keeps. Sent bodies are the projectiles park's, next (`docs/architecture/projectile-meet.md`).

## Gates

All passed. The record is `docs/sim/runs/142a9954a/walls/gates.txt`.

**walls_check** (walls on and depth off, field planet 7), in main's data and in Orb's state:
- a step into a face stops a skin short with its speed into it gone; a step up a wall slides up past the roof; a step down onto a roof stands on it; a body inside leaves by the nearest clear way;
- a building beside the line (461 off it) isn't met;
- a swing toward one is cut at the last clear angle (40 to 1.4 degrees) and refused with a minimum above that;
- a swing the backstop stops leaves no kept body inside and the standing cache off;
- in Pile-On with the juggle on, a juggled body sent at a face is moved only by its arc and the juggle's contact, never inside by its flight body; one a swing carried into a building leaves with its arc and stays out.
- Its negative control fails exactly the four contact rows.
- **On a tree without the folds,** the check fails the backstop's cache, the juggled send (3 ticks off its arc) and the carried arc (back inside a tick later). Each fold is needed.

**With the walls off, every gameplay hash is main + batch 2's:**
- the cross-machine hash trace, 306 lines, in main's data and in Orb's state. Only the case headers' data hash moves, because `depth.json` gained its `walls` key.
- the city under a turning line (241 lines), both states;
- 13 AI matches (1v1 and 2v2);
- parity 90 ok, golden passed against batch 2's regenerated golden.json, as main + batch 2 alone; determinism, plain and `--intro`; replay_xproc (both states) and its negative control; load_split and its negative control.

**The rest:**
- all 14 steps of CI's godot-sim job (fights_check among them);
- rings_check (both states) and its negative control; pose_index_check with its new walls-on city duel (index against walk, 0 differ) and its negative control;
- places_check, fall_flight_check, horde_body_check;
- all 36 of CI's rollback and desync runs; 34 render checks (Rendering's 15, CI's and `drawn_check --tiles`). CI's 6 render negative controls fail as they must, row for row as on main + batch 2.
- The CI data job: 44 of 44 steps on a5f2c10a with batch 2 and the three patches.
- juggle_check fails two rows on main + batch 2 with or without the walls. That's batch 2's ground against the check's window, fixed by juggle-pin (c2ac59914, landed) and juggle-flat.

## For the other walls parks

On main + batch 2 + this park, in landing order:
- **Apply as they are:** World's walls-face and walls-sweep; Encounter's walls-director (with its Tools grant); Netcode's wall-contact, and walls-trial's after-see-through cut; Tools' walls-ci.
- **Need re-cuts:** Encounter's walls-sends (`brawl.gd` moved) and Tools' walls-row (`trial-switches.json` moved).
- **The November wall-hold parks** (wall-hold-air, wall-cone, wall-hold-on, wall-hold-split; Rendering's foot-walls) fail on today's main whatever the walls do.
- **For the owners:**
  - Encounter's `walk_check` and World's `box_turn_world_check` call `inBand` without a building's width. That's fine with the walls off; with them on they read the index differently from the game.
  - A juggled or launched body meets buildings by the flight body (22.5 wide), a standing one by the fighter's box (37.5), so a juggled body stopped at a face sits within 15 units of the box. That's the brunt's existing convention.
