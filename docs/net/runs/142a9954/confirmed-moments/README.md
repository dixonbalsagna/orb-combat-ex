# confirmed-moments: the partner inset's moments, only as each tick finally ran (Netcode, 2026-12-20)

**What it's for:** Game Design's rulings-2026-12-20 section 8 says the inset opens online only on what both machines agree happened. Camera's `docs/camera/partner-inset-plan.md` asks for those cues and fields. In a network match, LAN or online, the game draws each tick's first run, which is a guess at the other player's input. A late input runs the tick again, but the first run's cues were already drawn. This park hands the render each tick's moments from the run that stands, once the tick is final. How it works and what a record holds: `docs/net/confirmed-moments.md`, in the patch.

| Patch | Owner | sha1 | Files |
| :--- | :--- | :--- | :--- |
| `confirmed-moments.patch` | Netcode | `05b1b2fcdf077759c29a03b338887bb393fcd81c` | `net/session.gd` (keepFn, kept, finalKept, takeKept, KEEP_CAP, keepFirstOnly), `net/lan.gd` (setUp sets keepFn; `moments()`), new `net/moments.gd` + uid, new `net/tools/moments_check.gd` + uid, new `docs/net/confirmed-moments.md` |
| `grant-rendering-net-moments.patch` | **Rendering (needs its OK)** | `09cd913b6059437b51aa6549f5e30deaa37634f5` | `render/core/sim_host.gd`: `net_moments()`, four lines after `alpha()` |
| `grant-tools-ci-moments.patch` | **Tools (needs its OK)** | `ae525f5b40aa9d25ced642dd63dd0d52b916f931` | `.github/workflows/ci.yml`: the check and its control in Network checks 3 of 6, its name and budget note |

All three land together: the data job's check-scripts table fails a new check with no CI line. They apply on main 142a9954a, 0 CRLF.

**Landing order:** nothing else pending touches these lines.
- The `net/lan.gd` lines sit at the top of `setUp`, outside the context of my frozen online-link and online-capture parks, so either order applies.
- The `sim_host.gd` lines sit after `alpha()`, away from every pending grant on that file (aura-hello's goes after `loading()`).

## What Camera reads

- **Each frame:** `host.net_moments()`. In a network match it returns one record per tick that became final since the last call, oldest first. Off the network it returns `[]`, because every tick is final there and S is read as it is.
- **The record:** `{"t", "fights": [{"fight", "cues", "seats", "clash", "slams"}]}`:
  - `cues`: the tick's events of the kept kinds;
  - `seats`: `[stage, worn, hp, maxhp]` per seat;
  - `clash`: `[A, D, mid]` while `S.game.clash` is set;
  - `slams`: the slammed body's slot mapped to its juggle's `sends`.
- **The kept kinds:** Camera's list. The `horde_down`, `horde_wind`, `horde_break`, `horde_slam` and `horde_fall` cues, `beam_clash_end`, and the `tier_up` event.
  - The struggle's start is the first record whose `clash` is set; it has no cue of its own.
  - The lists are static (`NetMoments.cues`, `NetMoments.types`), so Camera can add the show-offs' or a voice panel's cue kinds itself, with no Netcode change.

## Checked (scratch copies of main 1d628e2aa and 142a9954a with the three patches; one Godot at a time, below normal)

- **`moments_check`**, Pile-On with every trial switch on plus the juggle and the fall flight in the setup:
  - It passes at the CI settings (1 seed, 600 ticks, lan/p120/far) and at 2 seeds, 900 ticks, lan/p80j/p120/far.
  - Every final tick was handed over once, in order, and equal to the straight run's, and both peers' final states hash as the straight run's.
  - Ghosts are ticks whose first run, the one the game drew, held something the final run didn't. There were 1 to 3 at 80 ms, 7 to 12 at 120 ms and 29 to 73 at 400 ms. Most held a cue: a `horde_break` or `horde_wind` that never happened. None reached the records.
  - The straight runs kept `horde_wind`, `horde_break`, `horde_fall` and `horde_slam`. They kept no `horde_down`, `tier_up` or clash, because the bots never got that far.
- **Its negative control,** which keeps each tick's first run: caught on p120 and far, missed none.
- **Keep's cost:** about 15 µs a run of a tick, re-runs included. The longest single run was 0.37 ms.
- **How far final ticks trail the picture,** in ticks: 0 on LAN; 0.9 on average at 80 ms (at most 3); 2.0 at 120 ms (at most 4); 10 at 400 ms (at most 14).
- **Run on 142a9954a:**
  - `rollback_check --setup=pileon`: PASS, 2,400 hash comparisons.
  - `lan_cards`: 0 failed.
  - Data job: 48 steps, 0 failed.
- **Run on 1d628e2aa,** where the Netcode files are the same:
  - `lan_check`: 0 failed in 937 s, with NetLan setting the hook in every match.
  - `rollback_check` at CI's default row: PASS, 1,800 hash comparisons.
- Records: `docs/net/runs/142a9954/confirmed-moments/`.

## Found on the way

- **An event list can hold an earlier tick's events.** In a one-fight match the session doesn't clear the shown tick's list before the step, because the game drains it once a frame. So `keep` takes only the events stamped with its own tick. The check drains every second frame to keep that case live.
- **Camera's plan says LAN's own ticks are confirmed, and they aren't.** LAN runs the same rollback session, with fewer wrong guesses (the 80 ms row above). The inset should read these records on LAN too.

## Not covered

- **Two fights or two rings:** the other fight's lists are read the same way, but the check plays one fight.
- **Knock-outs, transformations and clashes:** no bot match reached one, so those kinds and the `clash` field were kept in the code but never compared under a rollback.
