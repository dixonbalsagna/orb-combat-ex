# Confirmed moments: what the partner inset reads in a network match

Netcode, 2026-12-20. For Game Design's rulings-2026-12-20 section 8 ("online, it opens only on what both machines agree happened") and Camera's `docs/camera/partner-inset-plan.md`.

## The problem

In a network match, LAN and online alike, each PC runs every tick first on a guess at the other player's input. The game draws that first run: its sounds, effects and cues. When the real input arrives and differs, the session rolls back and runs the tick again. The re-run's events are dropped, because the first run's were already drawn (`NetSession._run`, `presentOut`).

So a cue the render has seen can belong to a run that was taken back: a wind-up that never happened, or a break that broke something else. The inset must not open on one, or shut on one.

LAN is no exception. It runs the same rollback session, only with fewer wrong guesses.

## What Netcode hands over

`sim_host.net_moments()` returns an Array. In a network match it holds one record for each tick that became final since the last call, oldest first. A final tick ran on every player's real input and is never run again. Off the network it returns `[]`: every tick there is final, so the render reads S as it is.

Each record is what `NetMoments.keep` read after the tick's last run, the one that stands:

```
{"t": tick, "fights": [ {"fight": 0, "cues": [...], "seats": [...], "clash": [...], "slams": {...}}, ... ]}
```

- **`t`** is the tick: the state after that many ticks, and the stamp (`tick`) its events carry.
- **`fights`** has one entry per fight: the match's own, then a second fight's or ring's, if there is one.
- **`cues`** are the tick's events of the kept kinds, as dictionaries. Each has `type` and `tick`, plus the fields the sim's digest reads for that type (`SimHash.FX_FIELDS`). A cue carries `actor`, `kind`, `text` and `source`, and `tier_up` carries `actor`, `tier` and `onGround`.
- **`seats`** has, per seat (a Pile-On's two, or a duel's pair): `[stage, worn, hp, maxhp]`.
  - `stage` is `DirHorde.stage`: 0 over half, 1 half or less, 2 a quarter or less, 3 on their last legs.
  - `worn` is `hd.worn`, or -1 outside a Pile-On.
- **`clash`** is `[A's slot, D's slot, mid]` while `S.game.clash` is set, else `[]`. The struggle's start is the first record where it's set, and its end is the record where it's empty again, plus the `beam_clash_end` cue.
- **`slams`** maps each body slammed on that tick (`horde_slam`'s actor) to its juggle's `sends`, catches included.

The kept kinds are `NetMoments.cues` and `NetMoments.types`:
- cues: `horde_down`, `horde_wind`, `horde_break`, `horde_slam`, `horde_fall`, `beam_clash_end`;
- other event types: `tier_up`.

They're static lists that the render may set before a match, for example to add a show-off's cue or a voice panel's line cue once those exist. That needs no Netcode change. Nothing in a record is hashed, sent or saved, and `keep` writes nothing in the state.

## When it arrives

A tick becomes final once the other PC's input for it has arrived, so records trail the picture. The most is `maxAhead`, 20 ticks (a third of a second), because past that the session waits. Measured in the check's runs at the input delay of 2:

| Link | Ticks behind, on average | At most |
| :--- | ---: | ---: |
| LAN | 0 | 0 |
| 80 ms ping | 0.9 | 3 |
| 120 ms ping | 2.0 | 4 |
| 400 ms ping | 10 | 14 |

The inset's moments last seconds and its two-moments rule works on half a second, so the lag fits inside both. Keeping a record costs about 15 microseconds a run of a tick, re-runs included.

Read the records once a frame. The session keeps at most 600 untaken records (10 s), so a game that never reads them doesn't grow.

## How it works

- `NetLan.setUp` sets the session's `keepFn` to `NetMoments.keep` for every network match.
- The session calls it after every run of a tick and keeps the newest record per tick, so a re-run's record replaces the first run's.
- As each tick becomes final, the session moves its record to `finalKept` (`NetSession._confirm`).
- `NetLan.moments()` takes them (`NetSession.takeKept`), and the sim host's `net_moments()` forwards that.

A tick's event list can still hold an earlier tick's events, because the game drains it once a frame. `keep` takes only the events stamped with its own tick, so each event is in exactly one record.

## The check

`net/tools/moments_check.gd` plays the Pile-On trial's match (every trial switch on, the juggle and the fall flight named in the setup) twice:
- once straight, with no network, keeping every tick's record;
- once as two peers over the loopback on each profile, run as a game runs them and taking their records every frame.

It passes only if every final tick is handed over once, in order, and equals the straight run's, and both peers' final states hash as the straight run's. It also fails if no tick's first run, the one the game drew, differed from its final run ("ghosts"), because then nothing was tested.

Its negative control keeps each tick's first run (`NetSession.keepFirstOnly`) and must be caught on every profile with a ghost. CI runs the pair in Network checks 3 of 6.

## Not covered

- **Two fights or two rings:** the other fight's lists are read the same way (`S.stage.fights`), but the check plays one fight.
- **The voice-line panel:** its line's cue kind gets added to `NetMoments.cues` when lines exist.
