# Blows from behind are rare, and every one is warned

Encounter, 2026-12-15. Game Design's [rulings of 13 December, section 5](../../../design/rulings-2026-12-13.md), step 2, on the EP's go. The count that came first: [runs/77bd1080/rear-count](../../runs/77bd1080/rear-count/runs.md).

## What changes

In Pile-On, the pack can hit you from anywhere past your back, and the warning sound plays for every one of those: about 22 times a minute alone. With this switch on:

- **The rear third** is within 60° of directly behind the way you face, in the side view, and no further than 4 body heights. Above and below count as in front.
- **A swing from there** gives you 30 ticks (half a second) from the warning to the blow. Today it's 20.
- **At most one every 8 seconds at each player** (Easy 10, Hard 5), warning to warning and blow to blow. Until then a body in your rear third doesn't swing. It keeps circling, and it may swing once it's out of the rear third.
- **The warning plays for every swing from the rear third, and only for those.** A swing from elsewhere past your back (high above, low below, or further than 4 body heights) keeps today's 20 ticks and plays no warning.
- **With two players,** each has their own gap.

Off, which is main's setting, everything is as it is today.

## How it's built

- **The data,** in `data/fight/horde.json`, under `play.rear`: `enabled` (false), `coneDeg` 60, `bh` 4, `windupTicks` 30, and `gapTicks` by level (600, 480, 300).
- **The code,** in `DirHorde.aiInput`: where a free body would wind up, a body in its mark's rear third waits while the mark's gap runs. `inRear` is the test, and `rearGap` gives the level's gap. `rearHeld` is a read for checks and probes.
- **The gap** is kept on the seat's own `ready` tick. `ready` is a pack body's "may wind up from" tick; a seat never used it. It's already in the state hash, the desync digest and the snapshot, so nothing in Simulation or Netcode's hash changes, and with the switch off the hashes are main's. The next swing from the rear third may start at the last one's blow, plus the gap, less the 30 ticks. So both the warnings and the blows are a full gap apart.
- **The readers don't change.** The warning is the same cue as today (`horde_wind` with the source `behind`), and Audio's sound, the caption and the pad's thud all follow it. With the switch on it simply comes for fewer swings.

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `rear-third.patch` | Encounter | `sim/director/horde.gd` (the rule) and `horde_check`'s T28 (30 rows) |
| `grant-horde-data.patch` | `data/fight/horde.json`'s owner | The `play.rear` block, off, and its note |
| `grant-tools.patch` | Tools | `play.rear` in `fight-horde.schema.json`: the angle up to 90°, the rest as its neighbours |
| `grant-tools-trial-row.patch` | Tools | The trial row `rear_third` (`play.rear.enabled` to true), so Orb's copy has it on |
| `grant-netcode.patch` | Netcode | `rear_third` in `net/tools/trial.gd`'s Pile-On-only list, with its switch and its word in the log line. Without it, `trial-switches.mjs --check` fails on the new row |

All five apply on main c8580cc31. They were tested on f87bd6e5e with the lunge park applied, which has the same code as c8580cc31 (that commit adds only docs). The trial row and Netcode's line go together; the rest can land without them, and the switch then stays off in Orb's copy.

## Results

All runs and checks are in [runs/c8580cc3/rear-third](../../runs/c8580cc3/rear-third/runs.md).

**The read, in Orb's state:** Medium, QA's mixed pad, 8 seeds, whole runs. A minute of run time, the median of the runs:

| | Alone, off | Alone, on | Two, off (each) | Two, on (each) |
| :--- | ---: | ---: | ---: | ---: |
| Warned | 22.2 | **4.9** (4.7 to 5.2) | 14.5, 13.8 | **4.2, 3.9** (3.3 to 4.6) |
| Pack swings | 63.2 | 62.0 | 45.2, 44.9 | 43.3, 41.7 |
| Swings that waited | | 20% | | 11%, 13% |
| Body lost | 38% | **35%** | 17%, 17% | **16%, 15%** |
| Wave 8, mean | 61.9 s | **61.2 s** | 50.8 s | 50.5 s |

Against Game Design's conditions:

- **3 to 7 a minute for each player:** yes, 4.9 alone and about 4 each with two.
- **Swings mostly wait, they aren't lost:** yes, more than Game Design expected. A fifth of the swings alone, and an eighth with two, were held back first. Overall swings fell only 2% alone, and 4 to 7% with two (Game Design expected about a tenth).
- **Body lost inside 20 to 45%, and the 30% line alone:** alone it's 35%, so the gap between pack blows stays at 125 ticks. With two it's 15 to 16%. That is under 20%, but it was already 17% with the switch off. The rule takes one or two points.
- **Wave 8's 60 s line, alone:** still passes, at 61.2 s on average (61.9 off). The median is 60.0 s, and 4 of 8 runs reach 60 s (5 of 8 off).
- **The pack hanging behind somebody and waiting:** no sign of it. A held body circles on. Held time adds up to under 2 body-seconds a minute for each player, and before the rule a body was in the rear third about a third of the time.
- **QA's three hard rows:** none broke in the read's 32 runs. Every warned swing had at least 30 ticks, and no two at one player came closer than the gap. T28 checks the same rows, along with "warned if and only if from the rear third".

**The checks:** `horde_check` passes on main's data and in Orb's state (T28's run with two first failed in Orb's state, because of the check's own bookkeeping; fixed, see the record). Parity, determinism, the cross-process replay hashes (main's), fights, rollback and desync all pass, and so do the readers (sound, draw, camera, animation, HUD, pad, barks). The sound check's seven known rows in Orb's state are the same as main's, word for word. The five faults each fail T28. The effects check fails in Orb's state, but it fails the same way with the switch off, so that's from something else.
