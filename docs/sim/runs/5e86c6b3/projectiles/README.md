# projectiles: a sent body meets a building (Simulation, 2026-12-22)

Game Design's `docs/design/rulings-2026-12-19.md` section 2 as amended (a hit body is a projectile: it glances, crashes through, embeds, bounces or stops; both embed conditions, 3c312152b; a building keeps what it takes, 24e8be52d), with Combat's values. The interface and its as-built notes are in `docs/architecture/projectile-meet.md` (in the patch). **Off by default** (`data/fight/meet.json`). With it off, a match is the same to the bit.

**It applies after batch 2 and the walls park, on today's main with World's brunt grant (1af47f9dc); checked on fb9713990.** Gates: `docs/sim/runs/4f70a7572/projectiles/gates.txt`.

## Re-cut and re-gated on today's main (2026-12-21)

**Both patches apply on main with the walls landed** (b7049e901; checked on 5e86c6b36). The code is the 12-22 cut's. Two check edits were added for one finding (below). grant-tools.patch is the same content, re-cut on the same base. The record is `docs/sim/runs/af27d5cf/projectiles/gates.txt`. It covers 63638ac51 + the walls + the 12-22 cut, in main's data, Orb's full state and with the meet on, then the re-cut in four states.

- **The finding:** with the meet on, juggle_check fails 3 building rows (the plain stop, the ricochet line, the roof). That's by design: the meeting decides there, and the one building keeps what each row took, so the next blow goes through it. Tools' trial row (`meet.enabled`) would put that in Orb's state and turn CI red. So:
  - `juggle_check`'s building rows run the meet-off rule with `S.meetOn` false, whatever the data says;
  - `meet_check` gains their meet-on rows: past maxInRow a bounce sends a juggled body no way back, and a body coming down onto a roof lies there with no meeting (22 rows).
  - Both pass in main's data, with the meet on, in Orb's state, and in Orb's state with the meet on (as the trial row will make it).
- **With the meet off every gameplay hash is the walls':** the hash trace is 300 of 300 in both states, the case headers too. Parity is 90 ok with the golden check passed.
- **With the meet on:** the hash trace twice is the same (main's data, and Orb's state with the meet on), and replay_xproc passes. Rollback passes: AI, the field world, the trial, and Orb's Pile-On with the meet on (120 comparisons, 0 failures; its negative control catches 8 of 8).
- **CI's jobs on the 12-22 cut:** godot-sim and the 58 input tests, godot-parity, -b and -c, godot-states, sim-b, roll-render, every net job (except ENet and sockets), and every Orb's-state job (Pile-On a, b and c) all pass.
- **Data and sim jobs:** 47 of 47 on 63638ac51; the re-cut 46 of 46 on 418dc282. Combat's `check_meet.py`: 13 values match.
- **Netcode's snapshot cuts:** the copier is reflective, so `S.bTaken`, `Fighter.meetRun`, `JugState.hold` and `passed` need no SNAPSHOT entry. No new sub-object.

## The patches

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `projectiles.patch` | 64dfcf16 | `sim/core/meet.gd` (new, SimMeet); `data/fight/meet.json` (new, off, Combat's values); `sim/core/tools/meet_check.gd` (new); `sim/core/` `state.gd`, `hash.gd`, `sim.gd`, `replay.gd`, `juggle.gd`; `sim/core/tools/juggle_check.gd`; `docs/architecture/projectile-meet.md` (as built) | Simulation's |
| `grant-tools.patch` | 238b9b7f | `tools/schemas/fight-meet.schema.json` (new) and its `map.json` row; five cases in `tools/fixtures/cases.json`; `tools/fixtures/virtual/data/fight/meet.json` (new); `.github/workflows/ci.yml`: meet_check and its negative control after the walls check (about 20 s each) | **Tools' (a grant).** Tools places the steps and adds the trial row (`meet.enabled`) |

Both apply with `git apply`; 0 CR bytes.

## What it does

- **`SimMeet.decide`** (pure): a glance under 40 degrees at any energy; else energy `(speed / 900)²` against the building's strength, which is World's `strength` less the building's `taken`:
  - through at or above it, at the speed the rest carries;
  - an embed from half the strength up to it **and** 1,500 or more into the face (houses never embed);
  - otherwise a bounce above the body's floor (a fighter's 900, a broken pack body's 60), back at its rebound (0.4, 0.6), and along at 0.7;
  - or a stop.
- **`SimMeet.meet`** (applied):
  - World's `take`, and the building's `taken` grows by what it took;
  - Combat's hurt: an embed 2 × the speed into the face × 0.012, a bounce or glance 1 ×, a crash through 2 HP a unit of strength, a stop none; a broken pack body none;
  - the run of throughs (`Fighter.meetRun`);
  - one `building_hit` event with every field Audio, Animation, VFX and Camera asked for.
  - It moves no body; the caller flies it on by what it returns.
- **The juggle** goes through it with the meet on (its dead stop is gone). Through: on at the speed left, past that building. Embedded: held, then down. Otherwise back off the face and along it; the run of rebounds still ends at `maxInRow`.
- **`Building.taken`** is a per-tick building field (copied by snapshots and rollback). It's hashed only when it isn't 0. `Fighter.meetRun`, `JugState.hold` and `JugState.passed` are hashed only with the meet on.

## Gates

All passed. The record is `docs/sim/runs/4f70a7572/projectiles/gates.txt`.

- **meet_check:** 20 of 20 in main's data and in Orb's state.
  - The decision for a fighter (glance, through, a house never embedding, an embed by both conditions, a bounce, a stop) and for a broken pack body (a bounce at 0.6, a stop under 60, no hurt).
  - Applied: the embed's hurt, `taken` growing, a repeat embed going through, the crash through's hurt, the run, the event's fields.
  - A juggled body crashing through a house at 1,200 (on at about the speed the rest carries) and stopping under the floor at 600. Planet 7's across-the-line buildings are all houses.
  - With the meet off, no event.
  - Its negative control (unbreakable buildings) is caught: 8 rows fail.
- **Combat's `check_meet.py`:** ok, all 13 values match.
- **With the meet off, every gameplay hash is the base's** (main + batch 2 + walls): the hash trace in main's data and in Orb's state; the city swings in both states; 13 AI matches. Parity 90 ok with golden passed (batch 2's regenerated golden); determinism, plain and `--intro`; replay_xproc (both states) and its negative control; load_split and its negative control; juggle_check (both states), walls_check, rings_check and its negative control.
- **With the meet on** (a copy with `enabled` true): the hash trace twice is the same; replay_xproc; rollback_check (AI, and the field world); meet_check.
- All 14 steps of CI's godot-sim job; 16 of CI's rollback and desync runs (field, 2v2, trial, kick).
- **The CI data job:** 46 of 47 on 06dcf0d0 with batch 2, walls and these patches. The one is batch 2's `heap_records_check` (unreviewed), because its registration in `tools/world-checks.json` is in the hunk of `heap-records.patch` that no longer applies on HEAD. World's re-cut brings it back.

## For World and Encounter

- **World:** with the meet on, `strength` should leave out the marks (`_memory`). `taken` now does that job, so a repeat would otherwise count twice. Then step 3 (B2 lifted, the launched flight calling `SimMeet.meet`) and step 4 (the fall rule by `taken`).
- **Encounter:** walls-sends re-cut routes every other send through `SimMeet.meet`. A juggled body's sender isn't kept today (the juggle reads its tier as 1): a `by` on `SimJuggle.send` would carry it.
