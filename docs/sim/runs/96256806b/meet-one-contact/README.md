# One contact is one meeting (GB-034): the park (Simulation, 2026-12-22)

A body that meets a face and doesn't leave it now slides along it: no new loss, hurt, event, sound, rumble or dust. It is a new meeting when it comes away and hits again, is sent or launched again, or meets another face or building. Bounces, and the count that ends a run of them, are as before.

## Cause

Depth is off in Orb's state, and a building can stand turned on the ring, so a face can be at an angle to the street. A meeting turns the body's speed away from that face, but the part of it in z is then dropped, and what is left along the street can still point into the face. Every next tick met the same face again at the same spot, each time losing 30% of the speed and asking for a new loss, event and sound. QA's reading (a glance with nothing away) is one way in; in the saved case the first meeting did have speed away (a pack body's floor is 60).

The launched flight (a duel's ordinary launch step, `WorldBrunt._checkMeet`) had the same shape, and is fixed the same way.

## Apply

`git apply --whitespace=nowarn docs/sim/pending/meet-one-contact/meet-one-contact.patch`, on HEAD. Cut from 96256806b with Encounter's smash park underneath, as ordered; that park has since been committed (4c4b5faa3) with the same game code, and this one applies to HEAD as it is. The two share no file.

## Lines in World's file (`sim/world/brunt.gd`, granted by the EP)

- `arm`: two lines, a new launch holds no face.
- `_checkMeet`: the face held by the body is checked first (a body on it has no speed or step into it, so it goes straight up or down it); the held building is left out of the sweep; the early returns give back `slid`, so the caller keeps the changed position; `SimMeet.hold` after the meeting.

## The rest (Simulation's)

- `sim/core/meet.gd`: `hold`, `faceOf`, `faceNormal`, `onFace`.
- `sim/core/juggle.gd`: `send` lets go; `_air` calls the new `_alongFace`; `_walls` leaves the held building out; `_meet` holds.
- `sim/core/state.gd`, `hash.gd`: `Fighter.meetB` and `meetFace`, hashed only with the meet on and a face held.
- `sim/core/fighter.gd`: out of flight lets go.
- `sim/core/tools/meet_check.gd`: the new rows.
- `docs/architecture/projectile-meet.md`: the rule.

## Results

Records: `docs/sim/runs/96256806b/meet-one-contact/`.

**The saved case** (`two-players-save-5a6c4fc43`, seed 112313, body 9, building 402):

- Unfixed: 23 meetings, ticks 13597 to 13619, the body frozen at one spot.
- With the fix from tick 13590 (a scratch switch, so the match up to the case is the saved one): **one event**, at 13597. The body then slides straight down the face. A snapshot taken on the face at 13598 and restored plays to the same hash, with no new event.
- **Both saved matches with the fix from the start:** no body meets a face on two ticks in a row (the first had 44 events in old code and 16 now; the second 101 and 42). After the first changed contact they drift from the save, as expected.

**Also changed:** in the launched flight the old code did one of two things, by rounding: repeat the meeting, or let the body go on **into** the face (the first saved match did this at tick 10188: a fighter sank about 9 units into the house and came back out). It now slides down the outside.

**The test rows** (`meet_check`, on a house turned 60 degrees, depth off):

| Row | Old code | Now |
| :--- | :--- | :--- |
| Juggled body, one contact | 35 events | 1 |
| Launched body in a duel, one contact | 35 events | 1 |
| Snapshot taken on the face, restored | 34 more events | 0, same hash |
| A second send at the same wall | 2 events | 1 |
| Comes away and hits again in one flight | 2 | 2 |

So the launched flight did the same as the juggle.

**QA's smoke row** (a body meeting the same face on the next tick) is at 0 in both matches replayed with the fix; the smoke run itself wasn't run here. A body *sent* again on the very next tick would count there though the rule calls it a new meeting; neither replay has one.

**Checks** (gate class, on 96256806b with the smash park and this one):

| Check | Result |
| :--- | :--- |
| `meet_check` | 0 failed (old code: 4 of the new rows fail) |
| `meet_check --negative-control`, `juggle_check --negative-control` | pass |
| `juggle_check`, `meet_flight_check`, `walls_check` | 0 failed |
| `set_piece_check --ci` (Encounter's) | 0 failed |
| `meet_rumble_test` (Controls') | 33 checks, 0 failed |
| `horde_check --trial --only=t49` (Encounter's new smash row, the meet on) on HEAD at the time (96a866e60 or older) with this patch | 0 failed; the rest of `horde_check` wasn't run here |
| Golden parity | passed |
| `hash_trace`, meet off, old code against the fix | the same 300 lines in main's data (digest `077b130cbf684444`) and in Orb's state without the meet row (`cb1d5b9ac9f5f566`) |

## What a meeting takes from a house (reported for Game Design, not tuned)

A house falls when what it has taken reaches its strength. Its health bar loses only half as fast, so it falls with about half the bar still showing.

Set knock speeds, as they recur in the matches:

| Speed into the face | Share of a house's strength | Health bar | Knocks to fall |
| :--- | :--- | :--- | :--- |
| 810 (bounce) | 53% | 26% | 2 |
| 640 (bounce) | 33% | 16% | 4 |
| 270 (bounce) | 6% | 3% | 18 |
| under 100 (slow glance) | 2 to 3% | 1 to 2% | 30 to 60 |

- **In the two saved matches replayed with the fix (25 house meetings; a sample, since the replays drift):** median 6% of strength (3% of the bar), mean 19% (14%). 14 were light (under 10% of strength, mean 4%), 7 medium (mean 31%), 4 heavy (mean 49%). On average about five meetings bring a house down; with strong knocks two to four.
- **What the stuck glance had added:** all the speed the body still had after its first meeting. In a fast staged glance that is half to two thirds more than the one meeting. In the two saved matches it was small: 0.075 of a house's strength out of 4.9 spent on houses (1.5%), and 0.13 out of 2.0 (6%). So the fix takes little away from how fast houses fall in ordinary play.
