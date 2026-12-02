# Proposal: the LAN hello compares the world (Netcode, 2026-12-01)

**Built** (the EP's yes, 2026-12-01; `NetWorld`, `net/world.gd`), with one change from this paper: a towns part. `SimHash` leaves a far building nothing has touched out (its plan is in the match key), so a far town laid another way, with the same count, would pass the state part; the towns part reads every building's laid record and planet point. The title's words are the testers' ("Couldn't start: the two PCs built different worlds. Close both games and try again. If it happens again, say so in the report channel."), and the part goes in the LAN log.

**Why.** World found that two PCs with different earlier matches could build different far towns, because the town cache was keyed without the match's own ground (fixed in 54bda7af, town-cache-key). Today a different world shows only as OUT OF STEP at the first checkpoint, or later, once the fight reaches what differs. That gives no reason and makes the testers start over.

The world is built from the seed, the data and each PC's own caches. Comparing it once, before the first tick, turns the next cache bug of this kind into a clear refusal at the start, naming what differs.

## What it compares

`NetWorld.digest(S)`, taken once on the match as built, at tick 0, has three parts:

| Part | What | Catches |
|---|---|---|
| `g` (ground) | MD5 of the ring's base heights (`S.base`), its water (`S.water`) and the field records (`S.fieldRecs`: platforms and basins, which World's `groundDigest` reads). `SimHash` hashes only the ground's changes (`S.deform`), not the ground itself | a planet, climate or ground cache that differs |
| `s` (state) | `SimHash.stateHash(S).gameplay` at tick 0: every building's position, size, floors, kind and district, the trees, the people, the fighters and the director. This is the test World's `town_cache_key_check` uses | towns, trees and anything else the hash reads |
| `n` (count) | how many buildings stand | names the towns in the refusal ("8,292 buildings here, 8,328 there") |

## Where it runs

- **`NetHost`**, when it's made: it already takes the built match (`S`, still at tick 0) and the match key. So the LAN kit (`NetLan._open`), `enet_peer` and `lan_check` all get the digest, with no new step.
- **`NetHandshake`'s hello** carries it next to the match key, and is compared the same way. A difference fails the hello, as a different match key does:
  - the title reads "Couldn't start: the two PCs built different worlds (the ground / the towns, 8,292 here and 8,328 there / the match). Close both and tell the EP.";
  - the LAN log gets both peers' three parts (no address, as RL-230 asks).
- **No new message or round trip.** The hello is sent until both have agreed, as now; it grows by about 80 bytes.
- **The loopback checks** (`rollback_check`, `desync_check`) make their handshakes in `NetLoopback`, not through `NetHost`, and both peers there are built from the same caches in one process. They can leave the field empty, and an empty field on both sides is not compared. A field on one side only fails, like a different match key.

## Cost

Measured on planet 7, NetLan's 1v1 setup, on a busy PC (other sessions' Godot jobs running). The numbers are a ceiling.

| Size | Build | `SimHash` at tick 0 | Ground part | Buildings |
|---|---|---|---|---|
| Small | 4.6 s | 15 ms | 1.7 ms | 963 |
| Medium | 6.9 s | 25 ms | 7.1 ms | 3,365 |
| Big | 15.7 s | 45 ms | 15 ms | 7,267 |

- That is once a match, at the start, where the build already takes seconds. At Big it adds 60 ms to a 15.7 s build, about 0.4%. Nothing changes a tick.
- A separate towns part, built in GDScript from the same buildings, cost 59 ms at Big and caught nothing the state part doesn't, so it is left out. The count names the towns instead.

## Protocol

The hello gains a field, so **PROTO 8 to 9**. The planned A3 setup-in-hello (`docs/net/a1-wave2.md`) would move to 10, or both can share 9 if they land together.

## Checks

- **`lan_check`** (no socket, runs locally and in CI's job 4): the existing rows start as before, since both peers build the same world. Three new controls change one peer's world after it is built and before the hello, and the hello must refuse and name the part:
  - a base height plus 1 (ground);
  - a building moved 1 unit (towns);
  - a building fewer (towns, with the count).
- **`enet_check`** (CI only): its rows already run the hello between two processes, so they prove the field on a real link.
- **World's `town_cache_key_check`** stays the guard of the cache itself. The digest is the net's guard of whatever comes next.

## Not covered, and a small follow-on

**Rings built during the match.** A ring built during a calm-moment turn (`WorldEpoch`) is laid from the caches too. `SimHash` has the ring's slice hash (`S.epoch.sh`), but the running digest doesn't, so a ring that differs is caught only once it reaches a digested field.

Adding `S.epoch.n` and `S.epoch.sh` to the running digest, on a match that can turn, catches it at the next checkpoint. That is two values, in the same PROTO 9, with a desync_check row.

## Size of the park, if you want it built

- **net/** (about 120 lines): `net/world.gd` (new, `NetWorld`), `host.gd`, `handshake.gd`, `lan.gd` (the title) and `desync.gd` (the epoch, optional).
- **Checks:** `lan_check` rows and controls.
- **Docs:** `rollback.md`, `lan-v1.md`.

Nothing outside net/ is touched. The refusal sentence is new text on testers' screens, so it may want UI's and Legal's eyes.
