# The net checks' trial setup (Netcode, 2026-11-29)

`rollback_check --setup=trial`, `desync_check --setup=trial` and `enet_check --setup=trial` play matches with every trial switch on, as Orb's trial build has them (`tools/trial-switches.json`). Before this, the net checks played main's matches only, so they never ran the trial's systems. `lan_check`'s Pile-On rows and `rollback_check --setup=pileon` play a Pile-On for two with them (below).

## What is on, and how

`net/tools/trial.gd` (`NetTrial`) reads the switch list.
- **Per match.** A switch with a setup key goes in the setup, so it's in the match key: `flee` (flee_rules), `beamSeg` (beam_segments, the stream), `walls` (walls, ADR 0015, 2026-12-19: buildings across the line collide; `SimCore.newMatch` takes the setup's key over `data/combat/depth.json`'s, and `SimReplay.dataHash` folds `depth.json` in whenever the walls are on, so two PCs whose builds differ refuse each other at the hello) and `meet` (meet, ADR 0015 part 2, 2026-12-21: a body sent into a building glances, crashes through, embeds, bounces or stops; `SimMeet.onFor` takes the setup's key over `data/fight/meet.json`'s, and `SimReplay.dataHash` folds `meet.json` in whenever it is on; the row's second key, `data/biomes/brunt.json` `repeatMarks`, has no setup key, so it is on only where the data has it, as in Orb's state). The Pile-On trial has them too: `pileOnSetup` merges the setup.
- **In the process.** The rest are switched on with their owners' tool forces, as a trial build's flipped data would be:
  - `DirBeamSpace.setForce(1)` (beam_trial);
  - `DirInterrupt.setGrabChargeForce(1)` (grab_charge);
  - `DirSwing.setLmForce(1)` (landmark_swing);
  - `SimShots.ballisticOverride = 1` (ballistic_shots).
- **A data switch, in every match** (2026-12-18): crater_cut_only (World's `data/biomes/craters.json` `globe.cutOnly`, craters only ever cut). It has no tool force, so `NetTrial.craterCutOnly` sets the data in this process, both copies: the parsed file and `WorldCraters`' switch, which the store reads on every ground read. `WorldContact.dataHash` is made on every call and names the switch while it is on, so two PCs whose builds differ in it refuse each other at the hello, a one-on-one too. The trial line says "craters only cut".
- **Another, the same way** (2026-12-18): heap_records (the same file's `globe.heapRecords`: a fallen house's rubble is a store record at its planet point, not the strip's). `NetTrial.heapRecords` sets both copies, and the hash names it while it is on. Unlike the cut it writes: a house that falls lays a record in the store, which a snapshot keeps and a rollback restores like any other. The trial line says "heaps as records".
  - **Proved across rollbacks** (`rollback_check --setup=trial` and `pileon`, with it on): the bots fell no house in the trial's ticks, so the check fells the house nearest the first fighter before tick 300 and every 50 ticks after it, on every run of those ticks and in the straight run (`_forceFell`). It counts the heap records laid (`NetTrial.tally`, "heap records laid") and the rollbacks that re-ran a tick that laid one (`Flights.heaped`), and fails if the sessions rolled back and none did. One fall alone was crossed by none of 630 rollbacks, which is why there are several. A felled house is not an input, so the straight run's replay check passes it, as it does a forced calm turn.
- **Not in a match:** look_profiles, split_line_choice and dev_keys (an aura look, a Settings row and the developer keys); planet_map and planet_map_over (UI's globe and the match-over card's Where you flew, 2026-12-11: fed from the sim read only, read by `ui/` alone).
- **Pile-On only:** kept_target (2026-12-09), roof_send, pack_landing and fall_flight (2026-12-11), far_flat_out (2026-12-14), entry_ease (2026-12-15). These matches are one-on-one: the setup names no `horde`, and the horde switch is off on main. If they ever play Pile-On, the check fails until each of the six is turned on and tried there. The Pile-On trial (below) turns them on.
  - **The kept target** is read in the sim only in a Pile-On, so it changes nothing here; the trial's straight run is the same tick for tick with it on.
  - **The roof send** (World's `data/biomes/roof.json`): only the horde's felling send asks the launch planner for a roof, and the start by a town and the fold run in a Pile-On alone.
  - **The pack landing** (World's `data/biomes/packland.json`): the rule holds back only a felled pack body's landing.
  - With both of World's on, the one-on-one trial's straight runs at seeds 2, 3 and 26 are the same at every checkpoint for 1,200 ticks, the digest and the full `SimHash`.
  - Either one on is part of World's data hash, so of every match's, a one-on-one's too. Two PCs whose builds differ in it refuse each other at the hello.
  - **The fall flight** (Simulation's `data/fight/horde.json` `flight.enabled`): a match copies the switch as it starts, and only a Pile-On gets the flight slots. With it on, the one-on-one trial's straight runs at the same three seeds are the same at every checkpoint.
  - `horde.json` is not in World's data hash. It has its own (`SimHorde.dataHash`), and `SimReplay.dataHash` folds that in for a Pile-On only. So two PCs whose builds differ in the fall flight alone refuse each other's Pile-On, and play a one-on-one, where it does nothing.
  - **The far flat out** (the same file's `play.farFlatOut`, Encounter's `DirHorde.circlePush`): a circling pack body more than `play.farBh` (19 bh) from its player flies flat out. Only that push reads it, so a one-on-one never does, and the same hash holds it. `lan_check`'s far rows have the bots fly flat out away from the pack twice (`NetBot.roam`), since the Pile-On rows' bots stay near the start and never leave the pack that far behind.
  - **The eased entrance** (the same file's `play.entryEaseTicks`, Encounter's `DirHorde._easeIn`): an arriving pack body slows evenly to its stop over its last ticks, 8 in Tools' row (0 on main, a straight rush). It is a number, not on and off: `NetTrial.entryEase` sets the row's own value (its `to`), with the file's hash, as for the fall flight. Only an arriving body reads it, and the same hash holds it. Its state is the body's `hd.t` and the rush's end, which a rollback's snapshot copies like any other field.
- **A new sim switch fails the check** until `trial.gd` handles it, so a trial switch can't skip the net checks unnoticed.
- **The input data** (`data/input/timing.json`) loads on first use. The right stick and the rest of main's input switches are on in these matches, as in the game.
- **No intro**, so the ticks go to the fight. The world is main's default (the field world, planet 7).

## The walls, met (2026-12-19)

`rollback_check --setup=walls` proves the walls (ADR 0015) across rollbacks. The trial's own world has no building across the fighters' line (the nearest edge is 58 units off it, more than a body's 37.5), so `--setup=trial` plays with the walls on but never meets one.
- **The world:** field planet 7 at touch 1 (`WALLS_WORLD`), whose line crosses 15 buildings, with every trial switch and `"walls": true`.
- **The start:** before tick 0, on every run of it and in the straight run, the two start either side of the building across the line nearest the first fighter (`_townStart`). It is not an input, so the replay check passes it, as it does `--near`. No house is felled, so the building stays.
- **The count:** `NetTrial.atWall` reads which bodies are against a standing building's side within 1 unit, or on its roof (World's `along` and `sweep`, which write nothing). `tally` counts the body-ticks at a wall, and `Flights.walled` counts the rollbacks that re-ran a tick with a body at one.
- **It fails** if no body was ever at a wall, or if the sessions rolled back and none re-ran such a tick.
- `--setup=trial` and `--setup=pileon` print the same count while the walls are on, with no fail.

## Pile-On for two (2026-12-11)

Orb plays Pile-On over the network with every trial switch on. Two checks play that match:
- `lan_check`'s Pile-On rows (Network checks 4), over the in-memory link with NetLan as the game runs it;
- `rollback_check --setup=pileon`, against a straight run tick for tick.

**What is on, and how**
- **The match.** `NetTrial.pileOnSetup()`: the LAN folder's setup (`NetLan.SETUP`), the trial's setup keys and `"horde": true`. In Orb's build, `main.gd`'s `lan_match` names the horde from the menu's mode, and the per-match switches are on in the data rather than in the setup. The sim reads a setup key first and the data's switch when the key is missing, so the match is the same.
- **The switches.** `NetTrial.apply(true, true)` turns every row on, the Pile-On only ones too, and `apply(false, true)` puts them back. The roof send and the pack landing have World's forces (`WorldBrunt.setRoof`, `setPackLand`). The kept target has none: it is set in the data's dictionary in this process, as Encounter's `horde_check` and Controls' `target_tap_test` do. The fall flight (`NetTrial.fallFlight`) is set in the data too, with `SimHorde`'s copy of it and the file's hash made again, so the hello compares what two real builds would. The setup's `"hordeFlight"` key would turn it on without the hash, but Orb's build names none.
- **Bodies hit bodies (`pile_body_hits`, 2026-12-27).** `NetTrial.bodyHits` sets the director's copy of `data/fight/bodyhit.json` and the core's (`SimBodyHit.setOn`, with its hash, so the hello compares what two real builds would). A match copies the switch into `S.bodyHitOn` as it starts, and the two new fields, `hitBits` and `hitLaunch`, are in the online digest (`NetDesync.FIGHTER_REST`). The runs print how many body hits they had; none is required yet.
- **The players.** Both seats are people (`NetLan.AI`), played by the network checks' bots with their trial presses (`NetBot.trial`) and brawling near the start (`NetBot.brawler`): short pushes, each turned back toward the start, and a heavy about every sixteen ticks. A plain bot flies away from the start's town and hardly ever fells a body with a heavy: at seeds 2 and 3 it had no roof send in 1,500 ticks. Two brawlers had six or seven in 1,300 ticks at each of seeds 1 to 6.
- **What it needs to see** (`NEEDS_PILE_ON`). A Pile-On has no exchange, so it has no grab (`DirGrapple.press` refuses it) and no beam stream. The Pile-On trial needs these instead:
  - kept-target changes (the `horde_target` cue, counted by its reason) and ballistic shots;
  - roof sends (the launch plan's pick, ROOF SMASH) and the houses they went into;
  - landings of felled bodies, which the pack landing holds back;
  - felled bodies that flew on in a flight slot outside their places (the `horde_carry` cue);
  - ticks of an arriving body in its eased end (the eased entrance's). Every refill arrives, so every Pile-On run has them.
- **A flying body must cross a rollback** (`NetTrial.Flights`). It counts a rollback only if the same flight slot had a body in it in every tick the rollback took back, in the state it restored, and before every tick it ran again, up to the one it came from. `lan_check` on p120 and `rollback_check --setup=pileon` fail if none did.
- **A rollback must restore an eased entrance** (`NetTrial.Flights.eased`): the state it restored had a body in its eased end, so its arrival tick and the rush's end came back from the snapshot. The same two fail if none did.

**lan_check's rows**
- **The match.** The host offers the Pile-On at seed 2 and the joiner adopts it. They play 1,320 frames with no scripted hit-stops.
- **What passes, on lan and p120:**
  - both PCs play the Pile-On, at least 1,200 ticks;
  - the digests match at every checkpoint, and so does the full `SimHash` at every checkpoint both PCs hold;
  - both PCs' matches have the juggle on (`S.jugOn`), as Orb's state has it;
  - on lan, every kind the trial needs happened except roof sends, and on p120 a flying body crossed a rollback and a rollback restored an eased entrance;
  - on lan, a PC whose build has the roof send, the pack landing, the fall flight, the far flat out or the eased entrance off is refused at the hello with the "files" reason (UI's card), and no match starts.
- **With the juggle off (2026-12-21).** The six Pile-On rows put the juggle on in Orb's state (`pile_juggle`). A body a heavy fells is then broken open and juggled (`DirHorde._break`), not sent by the fall. So a roof send comes only from a heavy break whose launch picks ROOF SMASH: none in lan's 1,200 ticks at seed 2, four on p120. (The pack landing holds back a juggled body's landing as a felled one's since World's b79775e46.) The same Pile-On is therefore played once more on lan with `"juggle": false` in the host's setup, which the joiner adopts (`PILE_ON_NO_JUGGLE`). Both PCs' matches must have the juggle off, the PCs must agree as above, and every kind the trial needs must happen, roof sends into a house among them.
- **The negative control.** One switch at a time is off on the second PC alone: its ticks run with the switch off, like a PC whose build differs. Each time, the PCs must be found out of step within 360 frames.
  - The kept target and the ballistic shots are off from the start. In this process they are forced without changing the data's text, so the hello can't tell.
  - The roof send, the pack landing, the fall flight, the far flat out and the eased entrance go off at frame 60, once the match is running (the far flat out's row has the bots fly off and runs as long as its own rows, 1,100 frames: with the eased entrance on, the first flight alone left no body far enough behind). Off from the start, the hello refuses them. A running match keeps its own copy of the fall flight's switch, so that one is turned off at the fall: a felled body stays in its place (`DirHorde.noCarryForTests`).
  - The fall flight's row plays with the juggle off, as above: `noCarryForTests` holds the carry at a fall (`DirHorde._fell`), not the one at a juggle's break, so with the juggle on the row never put the PCs out of step (CI on 2fd696494).
  - The pack landing's row plays in Orb's state. Before World's b79775e46 it read only a felled body (phase 6), so with the juggle on it acted on none, and the row ran with the juggle off too (4c5acaa11). It now reads a juggled body (phase 8) as well, and the row finds the PCs out of step at tick 240.

**rollback_check --setup=pileon** plays seed 2 for 1,200 ticks on lan and p120, and compares every confirmed tick with the straight run.

**Not covered yet**
- `enet_check` has no Pile-On setup (it runs in CI only).
- `desync_check` has no Pile-On injection. The digest already reads `S.horde.mark` and every fighter's director integers, where the kept target lives.
- There are no rematch rows: a Pile-On ends only when the horde is over.

## Two processes over ENet (CI only)

`enet_check --setup=trial` plays the trial in two Godot processes over a real ENet link (`enet_peer`, a host and a joiner on 127.0.0.1), each with the trial's switches applied, and compares both with the straight run in the check's own process: every confirmed tick's digest and output, and `SimHash` every 60 ticks. Its negative control flips one RNG bit in the joiner and must be caught. It counts the trial's events in the straight runs and fails if a kind never happened. Seed 2 has a stream, grabs and ballistic shots by tick 600 at every input delay from 2 to 8, so the CI rows play seed 2 for 900 ticks on lan and p200. Like every `enet_check` row, it runs in CI only: never on Orb's PC (it opens a port).

## The bots

The bots don't read the state, and a grab is A in the close band (`DirGrapple.press`). At the plain bot's 1% of A presses, a run of 1,800 ticks had no grab on most seeds.

With `NetBot.trial`, a bot also presses A about one tick in thirty, from a random stream of its own. Every other press, and every other setup's bots, are as before.

## What the checks require

- **Events.** Each check counts the trial's events in its straight runs and fails if a kind never happened:
  - streams (beams with segments);
  - grabs (a reach for a catch; clinches and throws are counted too);
  - ballistic shots (a shot fired with the ballistic model on and a row for its kind).
- **Desync injections.** `desync_check` plays only the trial's injections (the others are the other setups' rows):
  - a ballistic shot turned back;
  - a fighter's flee wind;
  - with the digest's stream reading, a stream's newest segment.
- **Injection timing.** All from tick 120, with a checkpoint still to come.
  - A stream's change and flee's go in two ticks before the first checkpoint where what they change is there both then and at the checkpoint. Injected earlier, a stream can end before the checkpoint, and the change heals.
  - The bots' ballistic shots are charged shots at close range that live 1 to 5 ticks, so none spans a checkpoint. That injection goes at a shot's first live tick and turns it back, and the change reaches the checkpoint through what the shot hits.
- **Negative control.** Only the trial's own rows: a digest without the beam stream and one without the beam in space must each miss their change. The other rows (the blind injections, the stale guess, and the rest-, marks- and floor-blind digests) are the default and field setups' controls, which CI runs on their own.

## The CI rows: rollback on seed 2, desync on the seed they pick

The rollback rows play seed 2 for 900 ticks (their control 600). The desync rows play 720 ticks with `--seeds=auto`: the check picks its seed and prints it ("seed pick: seed 3, ..."). It tries seeds 1 to 96 (`SEED_PICK_MAX`; 24 until s473, whose matches have fewer grabs: no seed of 1 to 24 covered the trial there, and seed 26 is the first that does, in about 76 s).

**How it picks.** The first seed from 1 whose straight run, at the row's length and checkpoint spacing:
- has a tick for every trial injection;
- has one of each event the trial needs (a stream, a grab, a ballistic shot);
- keeps each injection's change to its checkpoint: a straight run with the change made must still differ from the plain one there (`SimHash`). Seed 2 with a checkpoint every 30 failed only on this: flee's change healed by 90.

It tries seeds 1 to 24 and fails if none works, naming each seed it passed over and why. The same commit always picks the same seed. The line shows when a change to the fight's flow moves it.

**Why the desync rows left seed 2 (window 3).** The trial's desync injections go in from tick 120, two ticks before a checkpoint where what they change is there both then and at the checkpoint. Window 3 (the L4 wear, the brink hunt) changed the fight's flow:
- seed 2's only stream now runs from tick 73 to 162, so it crosses no checkpoint from 120 on, and the stream and beam-in-space injections had nothing to change;
- of seeds 1 to 12, only seed 3 has a tick for every injection and one of each event by 720, at the checkpoint spacing of 60.

**Seed 3 by tick 720** (the bots at delay 2, with the trial's A presses): two streams (ticks 381 to 416 and 601 to 664), a reach for a catch and a ballistic shot. The checkpoints that catch the desync injections are 180 (flee's wind), 420 (a ballistic shot) and 660 (a stream, and the trial beam's reach).

**When the fight's flow changes again,** the pick moves to another seed by itself, and its line says so. Only if no seed of 1 to 24 works does the row fail.

## The stream and the digest

Before PROTO 7 the digest read only how many beams there are. A change to a live stream that reached a checkpoint showed in `SimHash` there, but not in the digest. It was missed at that checkpoint on both profiles, and caught only once it spread to the fighters or the ground.

Since PROTO 7 the digest reads a beam stream's state and segments, on a beam with segments only, so main's matches digest as before. `desync_check --setup=trial` injects a stream's newest segment, and its negative control's stream-blind digest must miss it.

## The beam trial's own fields

Simulation's beam-hash put the beam trial's 12 fields on `Beam` into `SimHash` (`SimHash.BEAM_SPACE`: `sv`, `hw`, `stage`, `touched`, `dealt`, `whole`, `holdT`, `hitAny`, `passed`, `clashing`, `off`, `reachS`), on a trial beam only (`sv > 0`), so main's beams hash as before.

Since PROTO 8 the digest reads them the same way. A divergence that lives only in them is caught at the next checkpoint, not once it reaches a fighter.
- `desync_check --setup=trial` changes a trial beam's reach (`reachS`). It is set when the beam fires, and after that only a stream's segment reads it, at the end of its reach, so the change stays in the beam's own fields.
- Its negative control's space-blind digest must miss that change.
