# Walls: every send meets a face (re-cut on the projectile meeting)

Encounter, 20 December. Re-cut for the EP's brief: Simulation's projectiles park (`docs/sim/pending/projectiles/`, `SimMeet`, its interface in `docs/architecture/projectile-meet.md`). Game Design's §2 ruling as amended says a hit body is a projectile: it glances, crashes through, embeds, bounces or stops.

**It lands after Simulation's walls park (three patches), `docs/director/pending/walls-director/` (two, re-cut 21 December with two fixes) and Simulation's projectiles park (two)**, in that order. The whole sequence applies plainly on 98b4bc2d7 (today's main, with the controls chain, the cache and horde_check's host-waves fix landed). The first cut (19 December, every send stopping a skin short of a face) is this park with the meeting off.

## Re-gated on today's main, 21 December (after Simulation's walls and projectiles landed)

Simulation's walls (b7049e901) and projectiles (bb8f21a64) are on main now. **This park and its juggle grant apply as they are on 641c20057, after walls-director.** Simulation's note that `brawl.gd` moved was already met by the 21 December re-cut. Re-diffed on 8aee3bb41, the content is the same line for line; only the hunk positions moved, and the patches here are the re-diffed ones. The gates are walls-director's (its README): the same stack, gated as one.

## What it does

### The meeting off (`data/fight/meet.json` `enabled`, off on main): as the first cut

`DirWalls.stopShort(S, f, r, ticks)` runs at every send (a point rush: no target, not a loop).
- It samples the send's way when it's sent, straight or bowed, and finds the first face the body would enter.
- It moves the end a skin short of that face, with the same speed over the shorter way.
- A pop, a spike or a fall onto a roof stops on the roof.
- The call sites:
  - `launch.gd`: the knock's drift or slide, after `_wallsSend`;
  - `recoil.gd`: the heavy recoil's slide and the two flips;
  - `brawl.gd`: the pop, the spike, the pop's fall, the throw apart;
  - `horde.gd`: Pile-On's medium send.

A send at `walls.sendLine` (1,500 a second) or faster that World's brunt takes as a flight (`DirLaunch._wallsSend`) never comes here.

### The meeting on: `SimMeet.meet` at the face (`DirWalls._meetSend`, `_goOn`)

- **The send keeps its whole way** (`stopShort` leaves it as it is).
- **Each tick, after the fighters' step** (`DirWalls.tick`, the director's last), every point rush's next step is tested against the faces, the way the core will take it:
  - a straight rush moves `dt / rem` of what's left, a bowed one its bow's fraction, and its last step goes to the end;
  - `S.T` moves on a tick before the core steps it;
  - a rush sent this tick takes where the body is as its start.

  The test is `WorldStructures.sweep`, the juggle's own, with a building the body already overlaps passed and a barred landmark passed (RL-243).
- **At a face, the meeting is now.** The body is put at the face, and `SimMeet.meet` decides with the building's strength as it stands, less what it has taken. It applies the outcome:
  - the building takes the energy;
  - the body is hurt by the outcome (a pack body never);
  - `building_hit` goes out.

  The pace into the face is the rush's own: what's left of its way over what's left of its time, or a bow's tangent.
- **The body goes on by the outcome**, for what's left of the rush's time, as a point rush of its own:
  - **through:** on along its way at `throughMul` of the speed, passing the building it's in;
  - **embed:** held at the face for its seconds (`WorldBrunt.holdBody`: stun and the face's depth), the rush over;
  - **bounce or glance:** off the face at `away` and along it at `alongMul`;
  - **stop:** only the part along the face;
  - **down onto a roof:** it stops on the roof, with no meeting.
- **The sender's tier** is World's reading (`WorldBrunt._sender`: the launch's sender, else the rival). A pack body takes no hurt from a building and meets at tier 1, as the juggle's does.
- **No state of its own:** the rush's fields (`x0`, `y0`, `dur`, `end`, `arc`) say where the body is on its way. No director slot is added, so no hash moves with the meeting off.
- Depth on: as `stopShort`, untouched (`tick` doesn't run with depth on).

### The juggle's sender (Simulation's grant, `needs-simulation.patch`)

The EP's ask: a juggled body's sender is kept, so a building it meets reads that seat's tier (it read 1).
- `SimJuggle.send` takes `o.by`. With the meeting on, it keeps the sender's keys in `byKeys`, already a hashed field, the slam's.
- The juggle's meeting reads the sender from those keys (`_sender`).
- With the meeting off, `byKeys` is set at a slam only, as before.
- `horde.gd` passes the seat (`"by": A`) at its four sends.

## The planner (the EP's question)

**Yes, BUILDING SMASH's scoring should read the meeting's outcome when the meet is on.**
- The planner aims and scores a BUILDING SMASH by the brunt's predicted hit: the flight's speed at the face (`brunt.hit.vx`, `vy`) and the ladder's outcome there.
- With World's brunt-meet-flight (B2 lifted) and the meet on, what happens at that building is `SimMeet.decide`'s: through, embed, bounce, glance or stop. A candidate scored for a lodge can crash through or bounce off.
- `decide` is pure and cheap, and the plan already has the speed at the face, so the plan can call it.
- Who does what:
  - **World**, in brunt-meet-flight (it owns the launched flight's prediction): `decide`'s outcome in the plan's `hit`.
  - **Encounter:** the candidate's score by that outcome.
  - **Game Design:** what each outcome is worth, for example a crash through against a lodge.

It waits for World's park. This one doesn't touch the planner.

## The patches

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `walls-sends.patch` | `sim/director/` `walls.gd`, `launch.gd`, `recoil.gd`, `brawl.gd`, `horde.gd`, `tools/walls_check.gd`, `tools/horde_check.gd` | Encounter's |
| `needs-simulation.patch` | `sim/core/juggle.gd`: `send`'s `o.by`, the meeting's `_sender` | **Simulation's (a grant)** |

## The rows

- **walls_check W1 to W14:** as in the first cut, the meeting off.
- **walls_check W15**, the meeting on, on field planet 7: each send goes straight at a face, its speed set from the building's own strength there (E = (speed / 900)² against it), so it aims at the outcome the rules give.
  - A bounce on the tower (1,909 a second, E 4.5 against 15): it comes back 252 from the face.
  - An embed on the tower (3,019 a second, E 11.25): it's held at the face for 30 ticks.
  - A crash through a house (1,138 a second, E 1.6 against 1): it ends 402 past the face.
  - A glance (along the face 1.5 times faster than into it): it goes off along the face.
  - A stop (600 a second): it ends at the face.
  - A spike onto the roof: it stops on it, with no meeting.
  - The control, the meeting off: no meeting, and the send stops short of the face, as the first cut does.

  Every row's send goes through `stopShort` as a real send does: with the meeting on it's left whole.
- **horde_check T49:** with the meeting on, a seat's break keeps the seat as the sender; off, nobody.

## Gates

**On a37b0e39f** (today's main), with the whole sequence, against the same with the old walls-sends in its place:
- the 12 AI matches, the meeting off: 0 of 12 differ, in main's data and in Orb's state as CI builds it (57 keys of 54 rows, the six Pile-On switches on). With the meeting off, this park is the first cut;
- Simulation's core `walls_check`, `meet_check` and `juggle_check`, and Encounter's `walls_check`: 0 failed in main's data. Encounter's `walls_check` in Orb's state: 0 failed;
- the data job: 47 steps, 0 failed;
- `horde_check`: main's data, 458 checks, 0 failed.

**On 98b4bc2d7** (today's main), with the whole sequence, in Orb's state as CI builds it:
- `horde_check`, CI's three parts: a 176, b 95, c 191 checks, 0 failed. On a37b0e39f part a failed four rows and part c T30. Those were horde_check's own (the host's waves, on in Orb's state since Tools' row) and failed the same on clean main, before Encounter's fix landed (9d7431f2a);
- Encounter's `walls_check`: 0 failed;
- the data job: 47 steps, 0 failed.

**On 2771a4c7e**, where it was built (the same sequence), also:
- the meeting on (`meet.json` enabled in a copy): the 12 matches twice, the same both times, with 0 errors;
- `walls_check` with W15: 0 failed, in main's data and in Orb's state;
- `horde_check`: 458 checks, 0 failed in main's data, with T49. Orb's state: 176, 95 and 191 checks, 0 failed;
- `meet_check`: 0 failed in both states. `juggle_check`: 0 failed in main's data. In Orb's state it fails one row, "juggle off by the setup is the data's off", the same on clean main (the EP has sent it to Simulation);
- `git apply --check` clean; 0 CR bytes.
