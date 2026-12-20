# rings: two rings on one planet, step 1 (Simulation, 2026-12-21)

Game Design's rulings-2026-12-19.md section 9.7 (re-ruled in 1d88cef7c) and the EP's brief of 2026-12-20. It's behind a switch, off: with it off a match is the same to the bit. The design as built is `docs/architecture/rings.md` (in the patch).

Cut on 349281e6c and re-gated on f39a51b23 (the swing index landed, and this patch edits `swing.gd` too). Both patches apply on 5b26c6f45. Gates: `docs/sim/runs/349281e6c/rings/gates.txt`.

## The patches

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `rings.patch` | f3e783e3 | `sim/core/rings.gd` (new: SimRings); `sim/core/tools/rings_check.gd` (new); `data/fight/rings.json` (new, `enabled` false); `docs/architecture/rings.md` (new). Hooks in `state.gd`, `sim.gd`, `stage.gd`, `swing.gd`, `cross.gd`, `replay.gd`; SimField's two memo banks in `field.gd` | Simulation's |
| `grant-tools.patch` | f1c3008f | `.github/workflows/ci.yml`: rings_check and its negative control, written after the cross check in godot-states. `tools/schemas/fight-rings.schema.json` (new) and its `map.json` row. Five cases in `tools/fixtures/cases.json`. `tools/fixtures/virtual/data/fight/rings.json` (new, the self-test's copy) | **Tools' (a grant).** Tools places the two steps where there's room. Locally rings_check takes about 80 s and its control about 45 s |

Apply `rings.patch` first: the grant's cases read `data/fight/rings.json`. Both apply with `git apply`; 0 CR bytes.

## What it does

In a match of two fights (the 2v2 stage) on a field world, each fight may run on a line of its own. A player's ring is the loop round the planet through them and their enemy. Locked, it runs through their partner too. Every lock on is one shared ring, today's game.

- **Part:** with a lock off and the fights `partGap` apart, the other fight takes a copy of the line, so nothing moves. Each fight's line then turns in its own tick, answering to its own pair.
- **Follow:** a locked ring turns about its player until the partner is on it.
- **Tap:** the player's ring turns until their partner is on it.
- **Rejoin:** fights truly near, the ring of the player who unlocked last eases onto the other's.
- **Join:** lines within `joinDeg`. Every body and shot of the moved fight keeps its true place on the planet.
- **Across the rings:** shots, beams and mines meet the other ring's bodies where they truly stand, by the friend rule. Blows and aimed shots stay on one ring.
- **Up:** `targetCmd` 6 taps and 7 toggles the lock. These are Controls' proposed values; nothing produces them yet.

The planet, its store, the buildings' records and the trees stay shared, so a crater made on one ring is there when the other comes near. SimField keeps a memo bank a line, so two lines read in turn don't lay their memos again.

## What changed since the paused build (2026-12-20)

- **Cut on plain HEAD.** Walls never landed, so four anchors moved, and the memo banks fold in here.
- **A join waits while a body is juggled.** A juggled body's arc is in its own line's terms. No match runs the juggle with two fights today, so it's a guard.
- **The tap's fix.** With the partner's ring locked, a tap used to turn the ring once at the partner's place. The bodies keep moving while it turns, so the lines missed by more than `joinDeg`, the tap was spent and the rings never joined: in Orb's state it never did. Now it eases onto the partner's ring as a rejoin does: about the crossing next to the player, aimed again each time a turn ends, the other ring holding still. The rings join after 39 ticks in main's data and 64 in Orb's state. Without the lock, a tap is one turn at the partner, as before.
- **rings_check, tightened:**
  - beam rows join the bolt rows;
  - the tap row first turns the tapper's ring 20 degrees off, so the tap has work to do (in Orb's state it had joined on the first tick, testing nothing);
  - the off-line rows stand the enemy 300 on along the shot's way, truly 150 off its line (at 1,500 he was behind the shooter whenever the shooter faced the other way, so the rows couldn't fail);
  - the negative control runs only the rows blind stand-ins break.

## Gates

All passed. The record is `docs/sim/runs/349281e6c/rings/gates.txt`.

**With the switch off, every hash is HEAD's** (the final build):
- the cross-machine hash trace (5 matches, 3,600 ticks), 306 lines, in main's data and in Orb's state;
- 13 AI matches (1v1 and 2v2): no key, `"rings": false` and `"rings": true` with every lock on all give HEAD's hashes, and the rings never part.

**The rest** (the build before the tap fix, which runs only with the rings on):
- the city under a turning line (a duel and Pile-On, a 90-degree swing every 300 ticks), 241 lines, in both states;
- parity 90 ok, golden passed; determinism, plain and `--intro`;
- replay_xproc and its negative control (4 of 4 caught); replay_xproc in Orb's state;
- memo_check, field_static_check, cross_check, cross_end_check, cross_rules_check;
- all 36 of CI's rollback and desync runs;
- all 38 render checks (Rendering's 15 among them, `stage_check` and `drawn_check --tiles` too);
- load_split and its negative control (on the final build).

**With the rings on:**
- rings_check passes in main's data and in Orb's state (the final build);
- its negative control (blind stand-ins) is caught in both: the stand-in row and the beam row fail;
- the memo banks: two lines 30 degrees apart read in turn six times, 0 reads differ from a fresh read, 11 bank swaps.

**The CI data job:** all 43 steps pass on de0e9cb17 with both patches applied.

**Re-gated on f39a51b23** (the landed swing index, with this patch on top; main's data and Orb's state):
- the hash trace and the city swings: 0 differ from f39a51b23 in both states; the 13 AI matches the same with no key, off and locked;
- rings_check passes in both states, and its negative control is caught in both;
- pose_index_check passes in both states with the rings in (the swing index's standing cache is cleared at each swing tick's start and off before the turn, so the two rings' ticks never share it);
- parity 90 ok, golden passed; determinism; replay_xproc in Orb's state; load_split and its negative control; the memo banks probe.

## Not in step 1

- The picture: each half drawing its own ring and the other ring's bodies at their stand-ins (Rendering), and the picture held split while `S.stage.split` (Camera).
- Bodies hitting bodies (Game Design's own piece, its own switch).
- Pile-On co-op (it needs Encounter's split of the pack by mark).
- The director's own stored places for the moved fight at a join (Encounter: a SimDir forward to carry them).
- Up's two values from Controls (`targetCmd` 6 and 7).
