# Two rings on one planet (step 1)

Simulation, 2026-12-20. Game Design's rulings-2026-12-19.md section 9.7 (re-ruled the same evening, commit 1d88cef7c). Code: `sim/core/rings.gd` (SimRings), with hooks in `stage.gd`, `swing.gd`, `cross.gd`, `sim.gd`, `state.gd`, `replay.gd`. Data: `data/fight/rings.json`, switch off.

## What it is

In a match of two fights (SimStage) on a field world, each fight may run on a line of its own. A player's ring is the loop round the planet through them and their enemy. Locked, it runs through their partner too. Every lock on is one shared ring, today's game.

## The switch

`data/fight/rings.json` `enabled` (off), or a setup's `"rings"`. `S.ringsOn` is set by `SimStage.open` only for a stage on a field world. Off, nothing in `rings.gd` runs, the hash gains nothing, the replay's data hash doesn't take the file, and a match is the same to the bit.

## The line record and the swap

`SimState.Line` holds the fields of S that belong to a line: the frame, the swing, the buildings' poses (`bX`, `bZ`, `bJ`), the index and pose list, and the strip's marks and water (`deform`, `water`, `scorch`, `crack`, `rubble`, `low`, `aftermath`, `aftermathT`, `deformZ`, `rubbleZ`, `craters`, `slides`). While split, each fight's record holds one (`Fight.line`). `SimStage._swap` swaps it with S's fields as the fight is entered, and the record of the fight in S holds the blanks, as for every other field. The buildings' Hold is pointed at S's pose arrays on every swap.

Shared, as before: the planet, its store (craters and marks in planet terms), the buildings' records and what they've taken, the trees. So a crater made on one ring is there when the other comes near.

SimField keeps a memo bank per line (`_bankBack`, `_other`), so two lines read in turn swap banks and don't lay the memos again.

## Parting and joining

- **The partners' distance decides** (step 2b; Game Design's rulings 2026-12-19 section 9.7 and 2026-12-20 section 8): the two players' true distance on the planet, depth and all, not the fights' nearest bodies, which flit. Online and on LAN there's no split, so `partGap` (3,800) and `rejoinGap` (2,100) stand for where a local split would open and merge: Camera's numbers, just past the widest setting's open (about 3,720, the floor) and just inside its merge (about 2,170).
- **Part** (`SimRings.tick`, once a tick before the line's tick): with any lock off, the swing's motion not "off", and the partners at least `partGap` apart. The other fight takes a copy of the line, so nothing moves.
- **While split** each fight's line turns in its own tick (`SimStage.swingOwn`), answering to its own pair. The shared tick (`swingTick`) doesn't run. A beam rests only its own ring.
- **Follow** (the mixed case, Game Design's proposal): a locked ring at rest turns about its player until the partner is on it, once the partner is more than `followZ` off it.
- **Tap** (`SimRings.tap`): the player's ring turns about them until their partner is on it. If the partner's ring is locked (following), the tapper's ring eases onto it as a rejoin does: about the crossing next to the player, aimed again each time a turn ends, the other ring holding still, and the rings join once the lines coincide. (One turn at the partner's place missed by however far the bodies moved while it turned: in Orb's state the rings never joined.)
- **Rejoin**: with a lock off, once the partners are within `rejoinGap` plus their current closing speed times the rejoin's ease for the angle between the lines (the angle at `rate`, plus the ramps: at most about 3.3 s), never from farther than `partGap`. No lead while they fly apart. Once started, a rejoin finishes, and the rings part again only at `partGap`, so they can't flicker. The ring of the player who unlocked last eases onto the other's. It turns about the crossing of the two lines nearer its player, by the angle between them. The other ring holds still (`halts`), and the easing ring takes no other swing (`holds`).
- **Join** (`SimRings.merge`): when the lines are within `joinDeg` and a rejoin, a tap or both locks call for it. Refused while a beam is out or a body is launched or rushing. Every body and shot of the other fight keeps its true place: its strip x from its planet point in the staying line, its speed (along the line and in depth) and facing turned if the lines run opposite ways, and its depth kept with depth on (the plane's ease takes it out) or set to 0 with depth off.
- **A juggled body at a join** (step 2, Game Design's bound before the rings and the juggle are on together): carried, not waited for. In the air, its arc starts again where it now stands on the joined line, at its height and with its speed at that point of the arc, turned if the lines run opposite ways (`SimRings._carryArc`). The hang's pace, the forecast landing and the counts run on, since the path is the same. Lying or in a slam's fall, its place is all it has. (Step 1 refused the join while a body was juggled.)

Every swing here is cause `"ring"` at `rate` (30 degrees a second, eased in over 20 ticks and out over 10: the cause falls back to the launch ramps). The swing law holds: the sweep limits, a beam bringing it to rest, and the walls' stop-short.

## Stand-ins and the cross pass

`SimRings.standIn(S, f)` gives where body f of any fight truly stands in the line of the fight in S: strip x and depth (its distance off this line). `SimRings.into(S, i, x, z)` gives a place in S's line in fight i's line. Both write nothing.

SimCross tests the other ring's bodies at their stand-ins, depth and all:
- a shot meeting an enemy of its shooter's goes over into his fight where it met him (`_over`), carried into his line (`carryShot`);
- a beam stops at the first enemy of another fight on its line (`beams`);
- a shot inside another fight's beam is eaten (`eaten`);
- a mine trips and blasts by true distance (`trips`, `blast`).

The friend rule is unchanged: a hit lands only on the thrower's enemies. Blows and aimed shots stay on one ring while split (`enemiesNear` and `fireAt` refuse). No body changes fights while split (`trade` and `rejoin` refuse).

## Up

`SimRings.read` takes each fight's player's `targetCmd` (slot 2i): 6 is a tap, 7 toggles the lock. These are Controls' proposed values; nothing produces them yet.

**Counts for QA** (hashed with the switch on): `rejoinStarts`, `rejoinJoins`, and `lateJoins`, the rejoins that joined with the partners already nearer than `rejoinGap` (accepted online; locally the picture's merge waits). A rejoin is never undone, so started minus joined is at most the one in progress.

## Hash and snapshots

`SimStage.collect` enters each fight, so each fight's walk hashes its own line. With the switch on it adds `split`, `parted`, `merged`, each lock, unlock tick and tap, `rejoining`, the partners' last distance and the three counts. A Line is copied by the snapshot like any record; its index is shared, as S's is (a bucket is copied before it's written).

## Not in step 1

- The picture: each half drawing its own ring and the other ring's bodies at their stand-ins (Rendering), and the picture held split while `S.stage.split` (Camera).
- Bodies hitting bodies (Game Design's own piece, its own switch).
- Pile-On co-op (needs Encounter's split of the pack by mark).
- The director's own stored places for the moved fight at a join (Encounter: a SimDir forward to carry them).
