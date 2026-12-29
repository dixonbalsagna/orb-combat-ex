extends SceneTree
## The rollback core's determinism check (docs/net/rollback.md section 6). For each seed it plays a straight,
## non-networked replay of the bots' inputs (SimReplay's recorder, so the run is a replay file too, which SimReplay.play
## then verifies), and for each network profile two peers over the loopback (net/loopback.gd), in verify mode. Passes
## (exit 0) only if, at every confirmed tick of both peers:
##   - SimHash.stateHash's gameplay hash equals the straight run's at that tick (every --hash-every ticks; 1 by default),
##   - the tick's feed lines and fx events (the director's decisions as the host sees them) equal the straight run's,
## and both peers' confirmed input logs and final states equal the straight run's, and neither peer's desync detection
## (NetSession.checkEvery, on at its default) fired. It also checks the state graph has no
## shared plain containers (NetSnapshot.aliasAudit) and that sessions free their objects.
##   godot --headless --path . --script res://net/tools/rollback_check.gd -- [--seeds=1,2,3] [--ticks=1200]
##     [--profiles=lan,p80j,...|all] [--setup=default|features|planet|calm] [--delay=2|auto] [--devices=1,1]
##     [--hash-every=1] [--sparse=K] [--negative-control]
##     [--takeover=T [--slot=K] [--by=owner|other|both]] [--drop=F [--slot=K] [--timeout=N]]
##     [--ai-level=easy|medium|hard] [--right-stick]
## --setup=trial plays with every trial switch on, as Orb's trial build has them (net/tools/trial.gd reads tools/trial-switches.json:
## the beam in space and its stream, grab and charges, ballistic shots, flee, the landmark swing). It counts the streams, grabs and
## ballistic shots in the straight runs and fails if a kind never happened.
## --setup=walls (ADR 0015) is the trial on a world whose line crosses buildings: field planet 7 at touch 1 (15 across the line; the trial's own
## world has none, so it never meets a wall). The two start either side of the one nearest the first fighter (_townStart), no house is felled,
## and it fails if no body was ever at a wall, or if the sessions rolled back and none re-ran a tick with a body at one (NetTrial.Flights.walled).
## --setup=pileon plays a Pile-On for two as Orb's build plays it over the network (NetTrial.pileOnSetup: the LAN folder's setup, the trial's
## keys and "horde": true), with every trial switch on, the Pile-On only ones too (the kept target, the roof send, the pack landing, the
## fall flight), and the bots brawl near the start (NetBot.brawler). It counts the kept-target changes, ballistic shots, roof sends, the houses they
## went into, the felled bodies' landings and the ones that flew on outside their places in the straight runs and fails if a kind never happened (a
## Pile-On has no grab and no beam stream). It fails too if the sessions rolled back and no flying body ever crossed a rollback (NetTrial.Flights), or
## no rollback restored a body in its eased entrance (Flights.eased: with the eased entrance on, its arrival tick and the rush's end come back from the snapshot).
## With heaps as records on (World's craters.json globe.heapRecords), both setups fell the house nearest the first fighter before tick FELL_AT and every
## FELL_EVERY ticks after it (the bots fell none), count the heap records laid (NetTrial.tally) and fail if the sessions rolled back and no rollback
## re-ran a tick that laid one (Flights.heaped: restored with fewer heap records than the last tick began with).
## --right-stick turns switches.rightStick on in this process: the bots throw strikes, so the word is on the wire, in every hash, in the straight
## run's replay and in its playback.
## --delay=auto runs each profile at the delay its handshake agrees (NetLoopback.agree: both peers ping over links of
## that profile, propose NetDelay.choose for their own device, --devices' slowdowns, and the larger wins), against a
## straight run with that delay.
## --sparse=K runs the sessions as a game would (not in verify mode): a save only before a predicted tick, at most one
## every K ticks. The feed and fx of every confirmed tick and the final states are still compared; the SimHash only at
## the confirmed ticks whose state the session still holds (a save, or the present).
## --negative-control breaks the session on purpose, twice (a restore that leaves one bit of the RNG wrong; late inputs
## that never roll back), and passes only if the check catches both on every profile where an input arrived late.
## The snapshot rows (docs/net/plans/snapshot-cuts.md, cuts 2 and 3), on every setup after its sessions: a straight run of the
## bots to SNAP_AT; there the new copy (owned sub-objects copied in place), the classic one (NetSnapshot.inPlaceOff) and the
## reflective one must be equal field by field (NetDesync.firstDiffs) and aliasAudit clean (its owned rules too); then SNAP_OFF
## ticks of other play (the bots of another seed), and an in-place restore must give the classic copy field by field with the
## live fighters kept; then SNAP_ON ticks of the first inputs, and the gameplay hash must equal the straight run's. With
## --negative-control each of four breaks must be caught by them: "owned alias" (a second fighter's act is the first's),
## "owned subclass" (an act of a subclass), "skip a field" (the generator leaves out a field of the act the live one has
## changed) and "in-place miss" (the restore leaves a fighter's x as the live fighter had it).
## The event rows (--setup=pileon): a session's own rollbacks may or may not reach into the one tick an event fires on, so
## each entry of EVENTS is staged, on every run of its ticks, and rolled back across on purpose with the session's own save
## and restore (NetSnapshot): from EVENT_AFTER ticks past the event to EVENT_BACK ticks before it, once for each. Each re-run
## must fire the event again, and every tick's feed, fx and full SimHash must be the straight run's. A row fails if the
## straight run never fired the event, or if not every re-run crossed it. With --negative-control the restore keeps the fields
## the entry names as they were after the event (a snapshot that missed the event's own mark), and a re-run must differ from
## the straight run.
##
## --ai (docs/net/rollback.md section 12): each slot's input comes from the fighter AI (NetAiDriver), run on its own peer
## from that peer's present state (predictions included) to a KO. --ticks is then the cap (45000 by default) and a run
## stops --tail ticks (120) after the KO. The inputs depend on what each peer saw, so the straight run replays the
## confirmed inputs the peers agreed on; and on every profile where no prediction was wrong (lan always), it also runs the
## AI itself, from the straight state, and its inputs must equal the peers' (the AI reads nothing the state does not
## carry). Each setup is played with v2 slots (the AI states its stance through held fields). With --negative-control it
## plants a third break, "impure": peer 0's AI runs on its live state, so its writes (S.rng draws, its timers) reach that
## sim alone; it must be caught on every profile.
## --ai=sim plays P2 as the sim's own AI (newMatch's ai flag): it runs inside every tick on the peer's state and is run
## again by every rollback, so it is rollback-safe only if the snapshot restores everything it reads and writes. P1 is the
## driver's, so inputs still arrive late. The "impure" break is P1's.
## In AI mode a planet setup with the calm turn (calm) is followed through its turns: each peer's confirmed states give
## the tick a turn was decided and the tick it swapped, every confirmed tick from the decision to 60 ticks after the swap
## is compared by its full SimHash, 60 ticks after each swap the whole state is walked field by field against the
## straight run's (NetDesync.firstDiffs: unhashed fields too), and the line counts the rollbacks that ran the swap
## again, that restored a state inside the turn's warm and preparation, and that ran any of those ticks again, and the
## slowest frame whose rollback ran a swap again (rollback.md section 13). The director's calm turn is off in the data
## (interrupts.json calmTurn.enabled), so no turn comes by itself:
##   --calm-director switches it on in this process (in memory, as parity.gd's gen 2 case does): the director asks World
##     in the tick, and its hold decides the swap;
##   --turn-at=N decides a turn before tick N on every run of it (the peers' first runs and re-runs, and the straight
##     run), as two_states_check's TURN_AT does, and World's own calm decides the swap.
##
## --takeover=T (rollback.md section 13): slot --slot (1, or 0 with --ai=sim) becomes the sim's own AI at tick T, agreed
## in the protocol. The proposer is the slot's own peer (a player who leaves) or the other (a host told the player left),
## --by; bot mode runs both. The proposer's player calls NetSession.proposeTakeover when its frame is T - delay, so the
## takeover lands at T, and every confirmed tick must equal a straight run that toggles the slot before tick T and plays
## it neutral from T. With --negative-control it plants "late" (the peer that did not propose switches at T + 1:
## caught wherever tick T is live; on a frozen tick no control runs, so the later switch gives the same state) and "once" (the proposer switches on tick T's first run only, not when a rollback runs it again:
## caught wherever a rollback ran tick T again).
## --drop=F: the slot's peer vanishes at loopback frame F (it runs, sends and receives nothing more; its packets in flight
## still land). The other peer drops the slot after --timeout frames (30) with no packet (NetSession.dropSlot): from its
## frame + delay the slot is the AI's, and its missing inputs below that are the ones its ticks ran with. The survivor's
## every confirmed tick must equal the straight replay of its confirmed inputs with the toggle at that tick. With
## --negative-control it plants "fill" (the missing inputs filled neutral, not with what the ticks ran with, and nothing
## rolled back): caught wherever those differ.

const SETUPS: Dictionary = {
	"default": {},
	"features": {"v2": [true, true], "forms": true, "brake": true, "flight": true, "hitstop": true, "ricochet": true},
	"planet": {"planet": 7, "touch": 3},   # planet-gen: the data's default ring world (gen 2); players' ground is --setup=field
	"calm": {"planet": 7, "touch": 3, "arena": {"cols": 2400, "turn": true}},   # the calm-moment turn: World's statics keyed by world. planet-gen: only a world with no line (gen 2) has this turn; players' gen 3 ground turns by the swing (swing_check.gd)
	"depth": {"depth": true},   # fight lanes: depth physical (data/combat/depth.json's switch, on for this match)
	"planet2": {"planet": 7, "touch": 3, "arena": {"cols": 2400}, "planetGen": 2, "intro": false},   # a gen 2 ring. planet-gen: the older ring's own state (fine biomes, lakes); players' ground is --setup=field
	"planet2depth": {"planet": 7, "touch": 3, "arena": {"cols": 2400}, "planetGen": 2, "intro": false, "depth": true},   # planet-gen: the same ring, with depth
	"field": {"planet": 7, "touch": 3, "planetGen": 3, "intro": false},   # a field world (sim/core/field.gd): its line and store, in the hash
	"fights": {"planet": 7, "touch": 3, "planetGen": 3, "intro": false, "fights": 2, "horde": false},   # two AI fights on one line (sim/core/stage.gd): the bots play the first; no horde, which has no two-fight form (as NetLan.SETUP2)
	"lan": NetLan.SETUP,   # the LAN 1v1 exactly as the folder plays it (the energy model on, travel 1.5)
	"fights2": NetLan.SETUP2,   # two fights with a player in each (--lan-2v2): the bots play slots 0 and 2, the sim's AI plays 1 and 3
	"together": NetLan.SETUP2X,   # the same with hits across the fights on (--lan-2v2-together)
	"power": {"planet": 7, "touch": 3, "planetGen": 3, "intro": false, "power": true},   # one energy model (sim/core/power.gd)
	"kick": {"kick": true},   # the kick and the coin turn (sim/core/kick.gd): six numbers a fighter, in the hash while on
	"trial": NetTrial.SETUP,   # Orb's trial switches, all on (net/tools/trial.gd)
}

## Containers the state reaches by two paths that are only read, never written in place (checked by reading the code,
## 2026-10-28): a snapshot splits them into two equal copies, which changes nothing. World's ring axis vectors: a turn
## replaces the ring and its vectors whole (world/epoch.gd, world/ringpick.gd). A gen 2 ring's fine biomes (checked
## 2026-10-28, ai-depth): S.fineCols and S.planetRing["fine"] are both the slice's array (core/sim.gd, world/planet_world.gd),
## and the calm turn builds a new one and sets both (world/epoch.gd); nothing writes either in place. A decided turn's
## ring (checked 2026-10-29, ai-takeover): WorldEpoch.choose puts the candidate's spec in E.next and in E.warm[0] (and
## tick() points E.next.spec at the warm ring it swaps on); the warm ticks write w.cols and w.ptk and tick() writes keys of
## E.next, never a spec, and ringFrom and turned only read one. Any other sharing fails the check.
const READ_ONLY_SHARED: Array = ["S.planetRing[c] and S.epoch[c0]", "S.planetRing[c] and S.epoch[ring][c]", "S.planetRing[t] and S.epoch[ring][t]", "S.fineCols and S.planetRing[fine]",
	"S.epoch[next][spec] and S.epoch[warm][0][spec]", "S.epoch[next][spec] and S.epoch[warm][1][spec]"]
const SNAP_AT: int = 300    # the snapshot rows: the save's tick,
const SNAP_OFF: int = 30    # ... the ticks of other play before the restore,
const SNAP_ON: int = 120    # ... and the ticks of the first inputs after it
## The event rows. name: the row's words; fx: the event that says it happened; stage: the function run before every run of every
## tick, which sets the event up; place: the pack place the event must name as its target (counted from SimHorde.seats);
## marks: the fighter fields the event leaves set, which the negative control's restore wrongly keeps.
const EVENTS: Array = [
	{"name": "a body hit", "fx": "body_hit", "stage": "_stageBodyHit", "place": 1, "marks": ["hitBits", "hitLaunch"]},
]
const EVENT_AT: int = 300              # the staging's first tick
const EVENT_WITHIN: int = 30           # the event must fire this many ticks from EVENT_AT
const EVENT_BACK: Array = [1, 4, 12]   # each rollback starts from this many ticks before the event's own
const EVENT_AFTER: int = 8             # ... and the run goes this many ticks past it before rolling back
const EVENT_SEND: float = 2500.0       # the staged body's speed, units a second
## A rollback row on these profiles must roll back: inputs arrive late on them, and with every input on time the row only compares two straight runs (_noRollback).
const MUST_ROLL: Array = ["p120", "p160", "p200", "p200c", "asym", "far"]
const TURN_TAIL: int = 60   # AI mode: the full SimHash on every confirmed tick from a turn's decision to this many after its swap

var failures: int = 0
var sabotage: String = ""   # the negative control's current break: "", "restore", "norollback", "impure", "late", "once", "fill"
var sparse: int = 0         # 0: verify mode; K: the game's saving, one save at most every K ticks
var devices: Array = [NetDelay.device(1.0), NetDelay.device(1.0)]
var refs: Dictionary = {}   # [seed, delay, takeAt] -> the straight run
var aiMode: bool = false    # --ai: the fighter AI drives every slot, to a KO
var trialOn: bool = false   # --setup=trial or pileon
var pileOn: bool = false    # --setup=pileon
var trialCount: Dictionary = {}   # its events in the straight runs (NetTrial.tally)
var wallsRolled: Array = [0, 0]   # --setup=trial or pileon, with the walls on: the sessions' rollbacks, and the ones that re-ran a tick with a body at a wall (NetTrial.Flights.walled)
const WALLS_WORLD: Dictionary = {"planet": 7, "touch": 1, "planetGen": 3}   # --setup=walls: the world whose line crosses buildings (15 across it)
var townStart: bool = false   # --setup=walls: the two start either side of the nearest building across the line (_townStart), before tick 0 on every run of it
var townBuilding: int = -1     # ... the building picked (-1: none across the line that can be met side on)
var townSaid: String = ""      # ... the last line printed about it (the start is run again by every re-run of tick 0)
var wallsOn: bool = false     # the match's walls: the setup's "walls", or depth.json's
var heapsRolled: Array = [0, 0]   # --setup=trial or pileon, with heaps as records on: the sessions' rollbacks, and the ones whose span laid a heap record (NetTrial.Flights.heaped)
var flightsRolled: Array = [0, 0, 0]   # --setup=pileon: the sessions' rollbacks, the ones a flying body crossed and the ones that restored an eased entrance (NetTrial.Flights)
var aiSim: bool = false     # --ai=sim: P2 is the sim's own AI (inside the tick, re-run by rollbacks); P1 the driver's
var aiFlags: Dictionary = {"p1": false, "p2": false}
var aiLevel: String = ""     # --ai-level: the computer's level, in the match setup as the start menu puts it
var tail: int = 120         # --ai: ticks played on after the KO
var takeAt: int = -1        # --takeover=T: the slot becomes the sim's AI at tick T
var takeSlot: int = -1      # --slot=K
var by: String = ""         # --by: who proposes the takeover (owner, other, both)
var dropAt: int = -1        # --drop=F: the slot's peer vanishes at loopback frame F
var timeout: int = 30       # --timeout=N: frames with no packet before the survivor drops the slot
var turnAt: int = -1        # --turn-at=N: a calm turn decided before tick N
const FELL_AT: int = 300
const FELL_EVERY: int = 50   # ... and another every so many ticks after it, until FELL_EVERY before the end: a heap's tick falls inside a rollback by chance, so there are several
var fellAt: int = -1        # with heaps as records on, --setup=trial or pileon: a house falls before this tick, on every run of it (_forceFell)
var fellEnd: int = -1
var _logWords: Array = []   # with --right-stick: each slot's confirmed second words, for the straight replay of a log
var near: float = -1.0      # --near=D, with two fights: the second pair starts crosswise inside the first, each enemy of the other fight D units from a player, nearer than his own rival (blows from outside, with hits across on)
var outsideCues: Dictionary = {}   # the straight run's blows from outside: "start", "hit", "whiff" -> count
var tradeAt: int = -1       # --trade-at=T, with --setup=fights2: the two players (partners) change fights at the first quiet tick from T, on every run
var walkTicks: Dictionary = {}   # --walk-at=B,...: walk the peers' confirmed states after these ticks against the straight run's (a diagnosis; log mode)


## A player who hands a slot to the sim's AI at tick `at` (the test's signal that the slot's player left): when its
## session's frame is at - delay it proposes the takeover (NetSession.proposeTakeover, which lands at frame + delay),
## then answers as `inner` (a NetBot or a NetAiDriver) does.
class TakePlayer:
	var inner
	var session: NetSession
	var slot: int
	var at: int
	var proposed: int = -1

	var word: int = 0   # the inner player's second word

	func _init(inner_, session_: NetSession, slot_: int, at_: int) -> void:
		inner = inner_
		session = session_
		slot = slot_
		at = at_

	func next() -> int:
		if proposed < 0 and session.frame >= at - session.delay:
			proposed = session.proposeTakeover(slot)
		var p: int = inner.next()
		var w = inner.get("word")
		word = int(w) if w != null else 0
		return p

	func close() -> void:
		if inner.has_method("close"):
			inner.close()


func _init() -> void:
	var seeds: Array = [1, 2, 3, 4]
	var ticks: int = -1
	var profiles: Array = NetLoopback.PROFILES.keys()
	var setupName: String = "default"
	var delay: int = 2
	var hashEvery: int = -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(s): return int(s))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--profiles=") and a.substr(11) != "all":
			profiles = Array(a.substr(11).split(","))
		elif a.begins_with("--setup="):
			setupName = a.substr(8)
		elif a.begins_with("--delay="):
			delay = -1 if a.substr(8) == "auto" else int(a.substr(8))
		elif a.begins_with("--devices="):
			devices = Array(a.substr(10).split(",")).map(func(s): return NetDelay.device(float(s)))
		elif a.begins_with("--hash-every="):
			hashEvery = maxi(1, int(a.substr(13)))
		elif a.begins_with("--sparse="):
			sparse = maxi(1, int(a.substr(9)))
		elif a == "--right-stick":
			NetBot.setRightStick(true)
		elif a == "--dodge-held":
			NetBot.setRightStick(true)
			NetBot.setDodgeHeld(true)
		elif a == "--negative-control":
			sabotage = "on"
		elif a == "--ai" or a == "--ai=sim":
			aiMode = true
			aiSim = a == "--ai=sim"
			if aiSim:
				aiFlags = {"p1": false, "p2": true}
		elif a.begins_with("--tail="):
			tail = maxi(1, int(a.substr(7)))
		elif a == "--outside":
			DirOutside.setForce(1)   # Encounter's blows from outside, as the LAN kit turns them on for 2v2 together (they need hits across fights on)
		elif a.begins_with("--near="):
			near = float(a.substr(7))
		elif a.begins_with("--trade-at="):
			tradeAt = int(a.substr(11))
		elif a.begins_with("--takeover="):
			takeAt = int(a.substr(11))
		elif a.begins_with("--slot="):
			takeSlot = clampi(int(a.substr(7)), 0, 1)
		elif a.begins_with("--by="):
			by = a.substr(5)
		elif a.begins_with("--drop="):
			dropAt = maxi(1, int(a.substr(7)))
		elif a.begins_with("--timeout="):
			timeout = maxi(1, int(a.substr(10)))
		elif a.begins_with("--turn-at="):
			turnAt = maxi(1, int(a.substr(10)))
		elif a.begins_with("--walk-at="):
			for w in a.substr(10).split(","):
				walkTicks[int(w)] = true
		elif a.begins_with("--ai-level="):
			aiLevel = a.substr(11)
		elif a == "--calm-director":
			DirInterrupt.data().calmTurn.enabled = true   # this process only: the data file says false
	if ticks < 0:
		ticks = 45000 if aiMode else 1200
	if hashEvery < 0:
		hashEvery = 60 if aiMode else 1
	if takeSlot < 0:
		takeSlot = 0 if aiSim else 1   # with --ai=sim, P2 is the AI already
	if by == "":
		by = "owner" if aiMode else "both"
	pileOn = setupName == "pileon"
	var setup: Dictionary = NetTrial.pileOnSetup() if pileOn else (WALLS_WORLD.merged(NetTrial.SETUP) if setupName == "walls" else SETUPS[setupName])
	if setupName == "walls":
		setup["walls"] = true   # whatever SETUP says: this setup is for them
	if not setup.has("horde"):   # a one-on-one: a setup that names no "horde" is a Pile-On in Orb's state (sim/core/sim.gd reads data/fight/horde.json), and these test the duel (the Pile-On is --setup=pileon)
		setup = setup.duplicate(true)
		setup["horde"] = false
	if pileOn:   # where the game itself starts on this planet (a planet and a touch alone are not it), for houses and roofs
		var start: Dictionary = WorldStarts.baked(setup)
		if start.has("arena"):
			setup["arena"] = start.arena
		print("Pile-On start: %s" % start.get("kind", "no baked place, planet and touch only"))
	if setupName == "trial" or setupName == "walls" or pileOn:   # Orb's trial switches (net/tools/trial.gd): the per-match ones are in the setup, the rest forced here
		var why: String = NetTrial.apply(true, pileOn)
		if why != "":
			print("FAIL  " + why)
			quit(1)
			return
		trialOn = true
		NetBot.trial = true   # more A presses, so grabs happen (the bots don't read the state)
		if setupName == "walls":
			WorldPin.oldPlanet()   # on a new planet the sweep meets none of its buildings side on, so this setup stands on today's planet (after the trial's rows)
		NetBot.brawler = pileOn   # in a Pile-On: near the start, with heavies, so roof sends happen
		wallsOn = setup.get("walls", SimDepth.walls()) == true
		if setupName == "walls" and wallsOn and not aiMode and turnAt < 0:
			townStart = true   # the walls: on the default world the fights never reach a town (Simulation's read), so the two start either side of a building across the line
			print("walls: the two start either side of the building across the line nearest the first fighter, before tick 0 on every run of it")
		if WorldCraters.globeHeapRecords() and not aiMode and turnAt < 0 and ticks > FELL_AT and not townStart:   # (not with --setup=walls: its building stays)
			fellAt = FELL_AT   # heaps as records: the bots fell no house in these ticks (none in the trial's 900, nor in a Pile-On's 1,300), so houses are felled here
			fellEnd = ticks - FELL_EVERY
			print("heaps as records: the house nearest the first fighter falls before tick %d and every %d ticks after it to %d, on every run of those ticks" % [fellAt, FELL_EVERY, fellEnd])
	if setupName == "kick":
		NetBot.flyer = true
		var kc: Array = NetBot.flyerCount(seeds[0], setup)
		print("kick: a straight 600 ticks has %d kicks and %d plants" % kc)
		if kc[0] < 5 or kc[1] < 3:
			print("FAIL  --setup=kick tests nothing unless the bots kick")
			quit(1)
			return
	if aiLevel != "":
		setup = setup.duplicate()
		setup["aiLevel"] = aiLevel
	if aiMode:
		setup = setup.duplicate(true)
		setup["v2"] = [true, true]
	if takeAt >= 0 and (takeAt <= maxi(delay, 2) or takeAt >= ticks or dropAt >= 0):
		print("FAIL  --takeover=%d needs a tick past the input delay and below --ticks, and no --drop" % takeAt)
		quit(1)
		return
	print("Orb Combat EX rollback check   Godot %s   setup %s   %d ticks   delay %s   hash every %d   %s" % [Engine.get_version_info().string, setupName, ticks, str(delay) if delay >= 0 else "auto (handshake)", hashEvery, "verify mode" if sparse == 0 else "sparse saving, every %d" % sparse])
	if trialOn:
		print(NetTrial.line(pileOn))
	if aiMode:
		print("fighter AI on every slot (%s), cap %d ticks, tail %d" % ["P1 NetAiDriver, P2 the sim's own AI" if aiSim else "NetAiDriver", ticks, tail])
	if takeAt >= 0:
		print("takeover: slot %d becomes the sim's AI at tick %d, proposed by %s" % [takeSlot, takeAt, "its own peer" if by == "owner" else ("the other peer" if by == "other" else "its own peer, then the other")])
	if dropAt >= 0:
		print("drop: slot %d's peer vanishes at frame %d; the other drops the slot after %d frames with no packet" % [takeSlot, dropAt, timeout])
	if turnAt >= 0 or bool(DirInterrupt.data().calmTurn.get("enabled", false)):
		print("calm turn: %s" % ("decided before tick %d on every run" % turnAt if turnAt >= 0 else "the director's, switched on in this process"))
	if sabotage != "":
		if takeAt >= 0 or dropAt >= 0:
			_takeNegative(seeds, setup, ticks, delay, hashEvery, profiles)
		elif aiMode:
			_aiNegative(seeds, setup, ticks, delay, hashEvery, profiles)
		else:
			_negative(seeds, setup, ticks, delay, hashEvery, profiles)
		return
	if aiMode or dropAt >= 0 or not walkTicks.is_empty():
		_logMain(seeds, setupName, setup, ticks, delay, hashEvery, profiles)
		return
	var objects0: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var sessions: int = 0
	var hashed: int = 0
	for seed in seeds:
		for pname in profiles:
			var d: int = _delayFor(seed, setupName, setup, pname, delay)
			if d < 0:
				continue
			var ref := _ref(seed, setup, ticks, d, hashEvery)
			for who in _proposers():
				var res := _session(seed, setup, ticks, d, hashEvery, NetLoopback.PROFILES[pname], ref, who)
				if res.err == "" and pname in MUST_ROLL:
					res.err = _noRollback(res)
				sessions += 1
				hashed += int(res.hashed)
				var tag: String = "ok  " if res.err == "" else "FAIL"
				var take: String = ("" if who < 0 else "  takeover by peer %d, late at %d peer(s)" % [who, res.late]) + res.turns
				print("  %s %-6s  delay %d  hashes %5d  outs %5d  rollbacks %5d  resim %6d  max depth %2d  stalls %4d  lost %4d/%d%s  %s" % [tag, pname, d, res.hashed, res.outs, res.rollbacks, res.resim, res.maxDepth, res.stalls, res.lost, res.sent, take, res.err])
				if res.err != "":
					failures += 1
	var snapFound: Array = _snapRows(seeds[0], setup)
	print("  %s snapshot rows at tick %d (the new copy = the classic = the reflective; an in-place restore after %d ticks of other play = the save; %d ticks on = the straight run)%s" % [
		"ok  " if snapFound.is_empty() else "FAIL", SNAP_AT, SNAP_OFF, SNAP_ON, "" if snapFound.is_empty() else ": " + "; ".join(snapFound.slice(0, 6))])
	if not snapFound.is_empty():
		failures += 1
	if pileOn:
		for ev in EVENTS:
			var row: Dictionary = _eventRow(seeds[0], setup, ev)
			print("  %s %s across a rollback: %s" % ["ok  " if row.err == "" else "FAIL", ev.name, row.line if row.err == "" else row.err])
			if row.err != "":
				failures += 1
	_worldCaches()
	var objects1: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	print("objects alive before %d, after %d" % [objects0, objects1])
	if objects1 > objects0 + 50:
		print("FAIL  sessions leak objects (%d more)" % (objects1 - objects0))
		failures += 1
	if sessions == 0:
		print("FAIL  no session ran")
		failures += 1
	failures += _trialVerdict()
	print("%s  %d sessions, %d confirmed-tick hash comparisons, %d failure(s)" % ["PASS" if failures == 0 else "FAIL", sessions, hashed, failures])
	quit(0 if failures == 0 else 1)


## --setup=trial or pileon: the straight runs' trial events, and a failure if a kind never happened (it tested nothing of it).
func _trialVerdict() -> int:
	if not trialOn:
		return 0
	print(NetTrial.summary(trialCount, pileOn))
	var miss: Array = NetTrial.missing(trialCount, pileOn)
	if miss.is_empty() and flightsRolled[0] > 0 and flightsRolled[1] == 0:
		print("FAIL  --setup=pileon tested no fall flight across a rollback: %d rollbacks, and no body flew through one" % flightsRolled[0])
		return 1
	if miss.is_empty() and flightsRolled[0] > 0 and flightsRolled[2] == 0:
		print("FAIL  --setup=pileon tested no eased entrance across a rollback: %d rollbacks, and none restored a body in one" % flightsRolled[0])
		return 1
	if WorldCraters.globeHeapRecords():   # heaps as records: a house that falls lays a store record, which a rollback must take back and lay again
		if int(trialCount.get("heaps", 0)) == 0:
			print("note  heaps as records is on, but no house fell in the straight runs, so no heap record was laid: untested here")
		elif heapsRolled[0] > 0 and heapsRolled[1] == 0 and fellAt >= 0:   # (the recipe fells a house every FELL_EVERY ticks, so one falls inside a rollback; a heap the fight lays alone, as with --setup=walls, may not)
			print("FAIL  --setup=%s laid %d heap record(s) in the straight runs, and none inside any of %d rollbacks" % ["pileon" if pileOn else "trial", int(trialCount.get("heaps", 0)), heapsRolled[0]])
			return 1
		elif heapsRolled[0] > 0 and heapsRolled[1] == 0:
			print("note  the fight laid %d heap record(s) in the straight runs, none inside any of %d rollbacks (no house felled by the check here): untested here" % [int(trialCount.get("heaps", 0)), heapsRolled[0]])
	if wallsOn and townStart:   # the walls: a body at a face must be taken back with the snapshot and meet the face again
		if int(trialCount.get("walled", 0)) == 0:
			print("FAIL  --setup=walls tested no wall: %s" % ("the two started beside a building, but no body was ever at one" if townBuilding >= 0 else "no building across the line to start beside, and no body was ever at a wall"))
			return 1
		if wallsRolled[0] > 0 and wallsRolled[1] == 0:
			print("FAIL  --setup=walls had %d body-ticks at a wall in the straight runs, and none inside any of %d rollbacks" % [int(trialCount.get("walled", 0)), wallsRolled[0]])
			return 1
	if miss.is_empty():
		return 0
	print("FAIL  --setup=%s tested no %s: none happened in the straight runs" % ["pileon" if pileOn else "trial", ", ".join(miss)])
	return 1


## The peers that propose the takeover, one session each ([-1]: no takeover).
func _proposers() -> Array:
	if takeAt < 0:
		return [-1]
	if by == "owner":
		return [takeSlot]
	if by == "other":
		return [1 - takeSlot]
	return [takeSlot, 1 - takeSlot]


## "" if the session rolled back at least once, else why its row is red.
static func _noRollback(res: Dictionary) -> String:
	return "" if int(res.rollbacks) > 0 else "nothing was ever rolled back: no input arrived late, so no rollback was tested"


## Each break must be caught on every profile that rolls back (lan never does, so it is skipped).
func _negative(seeds: Array, setup: Dictionary, ticks: int, delay: int, hashEvery: int, profiles: Array) -> void:
	var missed: int = 0
	var caught: int = 0
	for seed in seeds:
		for brk in ["restore", "norollback"]:
			for pname in profiles:
				if pname == "lan":
					continue
				sabotage = ""
				var d: int = _delayFor(seed, "", setup, pname, delay)
				if d < 0:
					continue
				var ref := _ref(seed, setup, ticks, d, hashEvery)
				sabotage = brk
				var res := _session(seed, setup, ticks, d, hashEvery, NetLoopback.PROFILES[pname], ref)
				if res.mispred == 0:
					if pname in MUST_ROLL:   # ... but on a profile made for late inputs that is a failure
						missed += 1
						print("  MISSED %-10s %-6s  nothing was predicted wrong, so the break was never tried" % [brk, pname])
					continue   # every input arrived in time: nothing was predicted wrong, so nothing to catch
				print("  %s %-10s %-6s  delay %d  %s" % ["caught" if res.err != "" else "MISSED", brk, pname, d, res.err])
				if res.err == "":
					missed += 1
				else:
					caught += 1
	# The control for "a rollback row must roll back": a link that delivers every input on time has to turn a row red.
	sabotage = ""
	var lanDelay: int = _delayFor(seeds[0], "", setup, "lan", delay)
	if lanDelay >= 0:
		var lanRef := _ref(seeds[0], setup, ticks, lanDelay, hashEvery)
		var quiet := _noRollback(_session(seeds[0], setup, ticks, lanDelay, hashEvery, NetLoopback.PROFILES["lan"], lanRef))
		print("  %s inputs on time (lan)  %s" % ["caught" if quiet != "" else "MISSED", quiet])
		if quiet != "":
			caught += 1
		else:
			missed += 1
	for brk in ["owned alias", "owned subclass", "skip a field", "in-place miss"]:
		var found: Array = _snapRows(seeds[0], setup, brk)
		print("  %s snapshot rows, %s: %s" % ["caught" if not found.is_empty() else "MISSED", brk, found[0] if not found.is_empty() else "nothing found"])
		if found.is_empty():
			missed += 1
		else:
			caught += 1
	if pileOn:
		for ev in EVENTS:
			var row: Dictionary = _eventRow(seeds[0], setup, ev, true)
			print("  %s %s across a rollback, the restore keeping its marks: %d of %d re-runs differ%s" % ["caught" if row.differ > 0 else "MISSED", ev.name, row.differ, EVENT_BACK.size(), "" if row.err == "" else " (%s)" % row.err])
			if row.differ > 0:
				caught += 1
			else:
				missed += 1
	print("%s  negative control: %d break(s) caught, %d missed" % ["PASS" if missed == 0 and caught > 0 else "FAIL", caught, missed])
	quit(0 if missed == 0 and caught > 0 else 1)


## The delay a profile's session runs at: the fixed one, or (fixed < 0) the one its handshake agrees; -1 on a failed
## handshake (a failure, counted).
func _delayFor(seed: int, setupName: String, setup: Dictionary, pname: String, fixed: int) -> int:
	if fixed >= 0:
		return fixed
	var ag: Dictionary = NetLoopback.agree(NetHandshake.keyOf(seed, aiFlags, setup), NetLoopback.PROFILES[pname], devices, seed * 131 + int(NetLoopback.PROFILES[pname].ping))
	if setupName != "":
		print("  handshake %-6s  proposals %d and %d -> delay %d   rtt median %.0f, %.0f ms   %d frames  %s" % [pname, ag.proposals[0], ag.proposals[1], ag.delay, ag.rttMedian[0], ag.rttMedian[1], ag.frames, ag.failed])
	if ag.failed != "" or ag.delay != maxi(ag.proposals[0], ag.proposals[1]):
		print("FAIL  handshake on %s: %s" % [pname, ag.failed if ag.failed != "" else "the delay is not the larger proposal"])
		failures += 1
		return -1
	return ag.delay


## The straight run for (seed, delay), made once and checked when made.
func _ref(seed: int, setup: Dictionary, ticks: int, delay: int, hashEvery: int) -> Dictionary:
	var key: Array = [seed, delay, takeAt]
	if refs.has(key):
		return refs[key]
	tradedAt = -1
	var ref := _straight(seed, setup, ticks, delay, hashEvery)
	if near >= 0.0 and sabotage == "":
		print("seed %d  blows from outside in the straight run: %s" % [seed, str(outsideCues)])
	if tradeAt >= 0 and sabotage == "":
		print("seed %d  the trade went through at tick %d" % [seed, tradedAt])
		if tradedAt < 0:
			failures += 1
			print("FAIL  seed %d: the trade never went through" % seed)
	if sabotage == "":
		print("seed %d  delay %d  straight: %d exchanges, %d ticks with feed or fx, replay %s, KO %s, aliases %s%s" % [seed, delay, ref.exN, ref.outTicks, "verified" if ref.replayOk else "FAILED", ref.ko, "none" if ref.aliases.is_empty() else str(ref.aliases), "" if takeAt < 0 else ", slot %d the AI's from tick %d" % [takeSlot, takeAt]])
		if not ref.replayOk or not ref.aliases.is_empty():
			failures += 1
	refs[key] = ref
	return ref


## The straight run: the same inputs, no network. {hash: tick -> gameplay hash, out: tick -> digest, final, inputs,
## exN, outTicks, replayOk, aliases, ko}. With --takeover the slot is toggled to the sim's AI before tick takeAt (the
## replay records the toggle) and plays neutral from it, as the session's confirmed inputs say.
func _straight(seed: int, setup: Dictionary, ticks: int, delay: int, hashEvery: int) -> Dictionary:
	var S := SimCore.createSim()
	var inFights: bool = _twoPlayers(setup)
	if setup.get("outside", false) and not NetLan.outsideKeyed():
		DirOutside.setForce(1)   # the together setup's blows from outside (Simulation's per-setup key does it once it's in)
	var rec := SimReplay.recorder(S, seed, NetLan.AI2 if inFights else {"p1": false, "p2": false}, setup)
	if inFights:
		_placeNear(S)
	outsideCues = {}
	var bots: Array = [NetBot.new(seed, 0), NetBot.new(seed, 1)]
	var hashes: Dictionary = {}
	var outs: Array = []
	var log: Array = [[], []]
	var aliases: Array = NetSnapshot.aliasAudit(S)
	var outTicks: int = 0
	for t in range(ticks):
		if t == takeAt:
			rec.toggle(takeSlot)
		var ins: Array = []
		if inFights:
			ins.resize(4)
		for k in range(2):
			var p: int = NetSession.NEUTRAL if t < delay else bots[k].next()
			var w: int = 0 if t < delay else bots[k].word
			if takeAt >= 0 and k == takeSlot and t >= takeAt:
				p = NetSession.NEUTRAL
				w = 0
			log[k].append(p)
			if inFights:
				ins[NetSession.slotNow(S, NetLan.SLOTS2[k])] = NetSession.intentOf(p, w)
			else:
				ins.append(NetSession.intentOf(p, w))
		if turnAt >= 0:
			_forceTurn(S, t)
		if townStart:
			_townStart(S, t)
		if fellAt >= 0:
			_forceFell(S, t)
		if inFights:
			_trade(S, t)   # after the inputs are placed, as a session's beforeTick runs
		rec.step(ins)
		if inFights:
			_countOutside(S)
		if trialOn:
			NetTrial.tally(S, trialCount)
		var d: String = NetSession.outDigest(S)
		if d != "":
			outTicks += 1
		outs.append(d)
		S.out.feed.clear()
		S.out.fx.clear()
		if (t + 1) % hashEvery == 0 or t + 1 == ticks:
			hashes[t + 1] = SimHash.stateHash(S).gameplay
		if t + 1 == ticks / 2:
			aliases += NetSnapshot.aliasAudit(S)
	aliases += NetSnapshot.aliasAudit(S)
	aliases = aliases.filter(func(a): return not READ_ONLY_SHARED.has(a))
	var play: Dictionary = SimReplay.play(rec.finish())
	var ref := {"hash": hashes, "out": outs, "final": hashes[ticks], "log": log, "exN": S.dirS.exN, "outTicks": outTicks,
		"replayOk": (play.ok and play.final == hashes[ticks]) or turnAt >= 0 or tradedAt >= 0 or near >= 0.0 or fellAt >= 0 or townStart, "aliases": aliases, "ko": SimCore.ended(S)}   # a forced turn or trade, a start moved, or a house felled (heaps as records), is not an input: no replay holds it
	SimCore.dispose(S)
	return ref


## NetLan's two-player setups: two fights with a player in each, hits across off or on.
static func _twoPlayers(setup: Dictionary) -> bool:
	return setup == NetLan.SETUP2 or setup == NetLan.SETUP2X


## --near: the second pair crosswise inside the first (slot 3 D units from slot 0 toward slot 1, slot 2 D units from slot 1 toward slot 0), between newMatch and the first tick, on every peer
## and the straight run alike.
func _placeNear(S: SimState) -> void:
	if near < 0.0:
		return
	var way: float = signf(SimWrap.sdx(S.fighters[0].x, S.fighters[1].x))
	S.stage.fights[1].fighters[1].x = SimWrap.wrap(S.fighters[0].x + way * near)
	S.stage.fights[1].fighters[0].x = SimWrap.wrap(S.fighters[1].x - way * near)


## The blows from outside the straight run's tick made, in every fight (DirOutside's cues).
func _countOutside(S: SimState) -> void:
	for r in [S.out] + S.stage.fights.map(func(f): return f.out):
		for e in r.fx:
			if str(e.type) == "cue" and str(e.kind) == "outside":
				outsideCues[str(e.text)] = int(outsideCues.get(str(e.text), 0)) + 1


## --trade-at: on every run of a tick from tradeAt, until it has gone through. The state says whether it has, so every run agrees.
func _trade(S: SimState, t: int) -> void:
	if tradeAt >= 0 and t >= tradeAt and NetSession.slotNow(S, 0) == 0 and _tradePartners(S):
		tradedAt = t


var tradedAt: int = -1


## The two players change fights (with hits across fights on, a trade is between partners only).
static func _tradePartners(S: SimState) -> bool:
	var bs: Array = SimStage.bodies(S)
	return SimStage.trade(S, bs.filter(func(f): return f.keys == "p1")[0], bs.filter(func(f): return f.keys == "p3")[0])


## The tests-only breaks a session carries for the current sabotage. A takeover's breaks: "late" on the peer that did not
## propose, "once" on the proposer; the drop's "fill" on the survivor.
func _plant(sess: NetSession, k: int, proposer: int) -> void:
	match sabotage:
		"restore":
			sess.afterRestore = func(S_: SimState) -> void: S_.rng.a ^= 1
		"norollback":
			sess.rollbackOn = false
		"late":
			if k != proposer:
				sess.aiLate = 1
		"once":
			if k == proposer:
				sess.aiOnce = true
		"fill":
			sess.fillWrong = true


func _session(seed: int, setup: Dictionary, ticks: int, delay: int, hashEvery: int, profile: Dictionary, ref: Dictionary, proposer: int = -1) -> Dictionary:
	var L := NetLoopback.make(seed, setup, profile, delay, seed, seed * 31 + int(profile.ping), false, NetLan.AI2 if _twoPlayers(setup) else {"p1": false, "p2": false})
	var res := {"err": "", "hashed": 0, "outs": 0, "rollbacks": 0, "resim": 0, "maxDepth": 0, "mispred": 0, "stalls": 0, "lost": 0, "sent": 0, "late": 0, "turns": ""}
	var recs: Array = []   # per peer: its calm turns and rollbacks (_turnTrack, _turnLine)
	var flights: Array = []   # per peer, with --setup=pileon: its rollbacks a flying body crossed (NetTrial.Flights)
	for k in range(2):
		var sess: NetSession = L.peers[k].session
		sess.verify = sparse == 0
		sess.saveEvery = maxi(1, sparse)
		if _twoPlayers(setup):
			_placeNear(sess.S)
			sess.slotOf = NetLan.SLOTS2
			if tradeAt >= 0:
				sess.beforeTick = _trade
		_plant(sess, k, proposer)
		if k == proposer:
			L.peers[k].bot = TakePlayer.new(L.peers[k].bot, sess, takeSlot, takeAt)
		if turnAt >= 0:
			sess.beforeTick = _forceTurn
		var r := {"rb": [], "win": [], "open": -1, "n": 0, "lastSwap": -1}
		recs.append(r)
		var fly: NetTrial.Flights = null
		if pileOn or (trialOn and turnAt < 0):   # (the trial setup for its heap records alone: a duel has no flight slot)
			fly = NetTrial.Flights.new()
			flights.append(fly)
			if fellAt >= 0 or townStart:
				var fl: NetTrial.Flights = fly
				sess.beforeTick = func(S2: SimState, t: int) -> void:
					_townStart(S2, t)
					_forceFell(S2, t)
					fl.before(S2, t)
			else:
				sess.beforeTick = fly.before
		var SS: SimState = sess.S   # the state, not the session: a session whose own hook holds it is never freed
		sess.onRollback = func(s: int, f: int) -> void:
			r.rb.append([s, f, 0])
			if fly != null:
				fly.rolledBack(SS, s, f)
		sess.onConfirmed = func(b: int, st, out: String) -> void:
			if st != null and st.epoch != null:
				_turnTrack(r, b, st.epoch)
			if res.err != "":
				return
			if out != ref.out[b - 1]:
				res.err = "peer %d: tick %d's feed and fx differ from the straight run" % [k, b]
				return
			res.outs += 1
			if ref.hash.has(b):
				if st == null:
					if sparse == 0:
						res.err = "peer %d: no state for confirmed tick %d" % [k, b]
					return
				if SimHash.stateHash(st).gameplay != ref.hash[b]:
					res.err = "peer %d: SimHash differs from the straight run after tick %d" % [k, b]
					return
				res.hashed += 1
	if not L.run(ticks):
		res.err = "did not confirm %d ticks in %d frames" % [ticks, L.frames]
	for k in range(2):
		var sess: NetSession = L.peers[k].session
		res.rollbacks += sess.rollbacks
		res.resim += sess.resimTicks
		res.mispred += sess.mispredicted
		res.maxDepth = maxi(res.maxDepth, sess.maxDepth)
		res.stalls += sess.stalls
		res.lost += L.links[k].lost
		res.sent += L.links[k].sent
		res.late += 1 if sess.takeoverLate > 0 else 0
		if res.err == "" and not sess.desync.is_empty() and sabotage == "":
			res.err = "peer %d: desync detection fired at checkpoint %d" % [k, sess.desync.tick]
		if res.err == "" and proposer >= 0 and int(sess.aiFrom.get(takeSlot, -1)) != takeAt:
			res.err = "peer %d: the takeover is at tick %d, not %d" % [k, int(sess.aiFrom.get(takeSlot, -1)), takeAt]
		if res.err == "":
			if SimHash.stateHash(sess.S).gameplay != ref.final:
				res.err = "peer %d: final state differs from the straight run" % k
			else:
				for slot in range(2):
					for t in range(ticks):
						if res.err == "" and (not sess.hasInput(slot, t) or sess.confirmedInput(slot, t) != int(ref.log[slot][t])):
							res.err = "peer %d: confirmed input of slot %d at tick %d differs" % [k, slot, t]
	res.turns = _turnLine(recs, [0, 1], PackedInt32Array())
	# A forced turn that never swaps (a world with no calm turn, or a refused ask) leaves every row above green with nothing tested.
	if turnAt >= 0 and sabotage == "" and res.err == "":
		for one in recs:
			var swaps: int = 0
			for w in one.win:
				swaps += 1 if w[2] else 0
			if swaps == 0:
				res.err = "no turn swapped on this world, so the run tested no turn"
	if pileOn:
		res.turns += "  a flying body crossed %d and %d rollbacks, %d and %d restored an eased entrance, %d and %d re-ran a finish's stop" % [flights[0].crossed, flights[1].crossed, flights[0].eased, flights[1].eased, flights[0].stopped, flights[1].stopped]
		flightsRolled[0] += flights[0].rollbacks + flights[1].rollbacks
		flightsRolled[1] += flights[0].crossed + flights[1].crossed
		flightsRolled[2] += flights[0].eased + flights[1].eased
	if flights.size() == 2 and WorldCraters.globeHeapRecords():
		res.turns += "  a heap record was laid inside %d and %d rollbacks" % [flights[0].heaped, flights[1].heaped]
		heapsRolled[0] += flights[0].rollbacks + flights[1].rollbacks
		heapsRolled[1] += flights[0].heaped + flights[1].heaped
	if flights.size() == 2 and wallsOn:
		res.turns += "  a body at a wall in %d and %d rollbacks" % [flights[0].walled, flights[1].walled]
		wallsRolled[0] += flights[0].rollbacks + flights[1].rollbacks
		wallsRolled[1] += flights[0].walled + flights[1].walled
	L.close()
	return res


## --ai, and --drop: every seed on every profile (to a KO with the AI), against the straight replay of the inputs the
## peers confirmed.
func _logMain(seeds: Array, setupName: String, setup: Dictionary, cap: int, delay: int, hashEvery: int, profiles: Array) -> void:
	var objects0: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var sessions: int = 0
	var hashed: int = 0
	var digests: int = 0
	var kos: int = 0
	var own: int = 0
	for seed in seeds:
		for pname in profiles:
			var d: int = _delayFor(seed, setupName, setup, pname, delay)
			if d < 0:
				continue
			for who in _proposers():
				var t0: int = Time.get_ticks_msec()
				var res := _logSession(seed, setup, cap, d, hashEvery, pname, who)
				if res.err == "" and pname in MUST_ROLL:
					res.err = _noRollback(res)
				sessions += 1
				hashed += int(res.hashed)
				digests += int(res.digests)
				kos += 1 if res.ko >= 0 else 0
				own += 1 if res.own else 0
				var tag: String = "ok  " if res.err == "" else "FAIL"
				print("  %s seed %d %-6s  delay %d  KO %s  ticks %5d  exchanges %4d  digests %5d  hashes %4d  rollbacks %5d  resim %6d  max depth %2d  stalls %4d  lost %4d/%d%s%s%s%s  %.0f s  %s" % [tag, seed, pname, d, "tick %d" % res.ko if res.ko >= 0 else "none", res.until, res.exN, res.digests, res.hashed, res.rollbacks, res.resim, res.maxDepth, res.stalls, res.lost, res.sent, "  AI straight %s" % ("same" if res.own else "-") if aiMode else "", res.take, res.turns, res.walk, (Time.get_ticks_msec() - t0) / 1000.0, res.err])
				if res.err != "":
					failures += 1
	_worldCaches()
	var objects1: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	print("objects alive before %d, after %d" % [objects0, objects1])
	if objects1 > objects0 + 50:
		print("FAIL  sessions leak objects (%d more)" % (objects1 - objects0))
		failures += 1
	if sessions == 0:
		print("FAIL  no session ran")
		failures += 1
	failures += _trialVerdict()
	if aiMode:
		print("%s  %d AI sessions, %d reached a KO, %d also matched the AI's own straight run, %d confirmed-tick digest and %d SimHash comparisons (every %d ticks), %d failure(s)" % ["PASS" if failures == 0 else "FAIL", sessions, kos, own, digests, hashed, hashEvery, failures])
	else:
		print("%s  %d sessions, %d confirmed-tick digest and %d SimHash comparisons, %d failure(s)" % ["PASS" if failures == 0 else "FAIL", sessions, digests, hashed, failures])
	quit(0 if failures == 0 else 1)


## --ai --negative-control: each break must be caught; "restore" and "norollback" wherever an input arrived late,
## "impure" everywhere.
func _aiNegative(seeds: Array, setup: Dictionary, cap: int, delay: int, hashEvery: int, profiles: Array) -> void:
	var missed: int = 0
	var caught: int = 0
	for seed in seeds:
		for brk in ["impure", "restore", "norollback"]:
			for pname in profiles:
				if pname == "lan" and brk != "impure":
					continue
				sabotage = ""
				var d: int = _delayFor(seed, "", setup, pname, delay)
				if d < 0:
					continue
				sabotage = brk
				var res := _logSession(seed, setup, cap, d, hashEvery, pname)
				if brk != "impure" and res.mispred == 0:
					if pname in MUST_ROLL:
						missed += 1
						print("  MISSED %-10s seed %d %-6s  nothing was predicted wrong, so the break was never tried" % [brk, seed, pname])
					continue
				print("  %s %-10s seed %d %-6s  delay %d  %s" % ["caught" if res.err != "" else "MISSED", brk, seed, pname, d, res.err])
				if res.err == "":
					missed += 1
				else:
					caught += 1
	sabotage = ""
	var lanDelay: int = _delayFor(seeds[0], "", setup, "lan", delay)   # a link on time has to turn a row red
	if lanDelay >= 0:
		var quiet := _noRollback(_logSession(seeds[0], setup, cap, lanDelay, hashEvery, "lan"))
		print("  %s inputs on time (lan)  %s" % ["caught" if quiet != "" else "MISSED", quiet])
		if quiet != "":
			caught += 1
		else:
			missed += 1
	print("%s  AI negative control: %d break(s) caught, %d missed" % ["PASS" if missed == 0 and caught > 0 else "FAIL", caught, missed])
	quit(0 if missed == 0 and caught > 0 else 1)


## --takeover or --drop with --negative-control: "late" must be caught on every profile; "once" wherever a rollback on the
## proposer ran tick T again; "fill" wherever a filled input differs from the one its tick ran with.
func _takeNegative(seeds: Array, setup: Dictionary, cap: int, delay: int, hashEvery: int, profiles: Array) -> void:
	var missed: int = 0
	var caught: int = 0
	var skipped: int = 0
	var breaks: Array = ["fill"] if dropAt >= 0 else ["late", "once"]
	for seed in seeds:
		for brk in breaks:
			for pname in profiles:
				sabotage = ""
				var d: int = _delayFor(seed, "", setup, pname, delay)
				if d < 0:
					continue
				sabotage = brk
				var who: int = -1 if dropAt >= 0 else takeSlot
				var res := _logSession(seed, setup, cap, d, hashEvery, pname, who)
				var applies: bool = (brk == "late" and res.liveT) or (brk == "once" and res.crossT) or (brk == "fill" and res.fillDiff > 0)
				if not applies:
					skipped += 1
					print("  n/a    %-6s seed %d %-6s  delay %d  (%s)" % [brk, seed, pname, d, ("tick %d is frozen (no control runs): a switch a tick later gives the same state" % takeAt) if brk == "late" else ("no rollback ran tick %d again on the proposer" % takeAt if brk == "once" else "every filled input is the one its tick ran with")])
					continue
				print("  %s %-6s seed %d %-6s  delay %d  tick %d %s  %s" % ["caught" if res.err != "" else "MISSED", brk, seed, pname, d, takeAt, "live" if res.liveT else "frozen", res.err])
				if res.err == "":
					missed += 1
				else:
					caught += 1
	sabotage = ""
	print("%s  takeover negative control: %d break(s) caught, %d missed, %d not applicable" % ["PASS" if missed == 0 and caught > 0 else "FAIL", caught, missed, skipped])
	quit(0 if missed == 0 and caught > 0 else 1)


## The calm turn in a peer's confirmed states: a window opens when a turn is decided (E.next set) and closes at the swap
## (E.n grew) or a cancel. True for the ticks whose full SimHash is taken: a window's, and TURN_TAIL after a swap.
func _turnTrack(r: Dictionary, b: int, E) -> bool:
	var n: int = int(E.n)
	if int(r.open) < 0 and E.next != null:
		r.open = b
	if n > int(r.n):
		r.win.append([int(r.open) if int(r.open) >= 0 else b, b, true])   # [decided, swapped: the state after b ticks has swapped, true]
		r.open = -1
		r.n = n
		r.lastSwap = b
	elif int(r.open) >= 0 and E.next == null:
		r.win.append([int(r.open), b, false])   # cancelled
		r.open = -1
	return int(r.open) >= 0 or (int(r.lastSwap) >= 0 and b - int(r.lastSwap) <= TURN_TAIL)


## One match over the loopback (the fighter AI's with --ai, else the bots'), with any takeover or drop: the confirmed ticks
## of every peer still there against the straight replay of the inputs they confirmed.
func _logSession(seed: int, setup: Dictionary, cap: int, delay: int, hashEvery: int, pname: String, proposer: int = -1) -> Dictionary:
	var profile: Dictionary = NetLoopback.PROFILES[pname]
	var L := NetLoopback.make(seed, setup, profile, delay, seed, seed * 31 + int(profile.ping), false, aiFlags)
	var res := {"err": "", "hashed": 0, "digests": 0, "rollbacks": 0, "resim": 0, "maxDepth": 0, "mispred": 0, "stalls": 0, "lost": 0, "sent": 0, "ko": -1, "until": 0, "exN": 0, "own": false,
		"take": "", "turns": "", "crossT": false, "fillDiff": 0, "walk": "", "liveT": true}
	var walkPool := NetSnapshot.Pool.new()   # the confirmed states walked field by field after a swap
	var stepUs := PackedInt32Array()          # each loopback frame's wall time (both peers), for the frames that re-ran a swap
	var runAt := {"frame": 0}                 # the loopback frame being run, for the rollback log (a callback must not hold L: a cycle)
	# Per peer: {dig: [NetDesync.digest after tick b, at b - 1], hash: {b: SimHash gameplay hash, every hashEvery ticks},
	# out: [feed and fx digests], ko, rb: [[restored boundary, frame]] its rollbacks, win: its turns}. The full gameplay hash
	# costs some 15 ms a state, so a match of 30,000 ticks hashes every hashEvery ticks (and its last, and a calm turn's
	# ticks), and the desync digest (a third of a millisecond, the same fields in a cheaper fold) every tick.
	var rec: Array = []
	for k in range(2):
		var sess: NetSession = L.peers[k].session
		sess.verify = sparse == 0
		sess.saveEvery = maxi(1, sparse)
		_plant(sess, k, proposer)
		if aiMode:
			var drv := NetAiDriver.new(k, seed, sess)
			drv.impure = sabotage == "impure" and k == 0
			L.peers[k].bot = drv
		if k == proposer:
			L.peers[k].bot = TakePlayer.new(L.peers[k].bot, sess, takeSlot, takeAt)
		if turnAt >= 0:
			sess.beforeTick = _forceTurn
		var r := {"dig": [], "hash": {}, "out": [], "ko": -1, "rb": [], "win": [], "open": -1, "n": 0, "lastSwap": -1, "walk": {}}
		rec.append(r)
		sess.onRollback = func(s: int, f: int) -> void: r.rb.append([s, f, int(runAt.frame)])
		sess.onConfirmed = func(b: int, st, out: String) -> void:
			r.out.append(out)
			r.dig.append(NetDesync.digest(st) if st != null else "")
			var turn: bool = st != null and st.epoch != null and _turnTrack(r, b, st.epoch)
			var near: bool = takeAt >= 0 and b > takeAt and b <= takeAt + TURN_TAIL   # a takeover's first ticks: SimHash holds the AI's timers, the digest does not
			if st != null and (b % hashEvery == 0 or b == res.until or turn or near):
				r.hash[b] = SimHash.stateHash(st).gameplay
			if st != null and ((int(r.lastSwap) >= 0 and b == int(r.lastSwap) + TURN_TAIL) or walkTicks.has(b)):
				r.walk[b] = NetSnapshot.take(st, walkPool)
			if r.ko < 0 and st != null and SimCore.ended(st):
				r.ko = b
	var until: int = cap
	res.until = until
	var done: bool = false
	var dropped: int = -1
	while L.frames < cap * 4 + 600:
		var u0: int = Time.get_ticks_usec()
		runAt.frame = L.frames
		L.step(until)
		stepUs.append(Time.get_ticks_usec() - u0)
		if dropAt >= 0:
			if not L.gone[takeSlot] and L.frames >= dropAt:
				L.gone[takeSlot] = true
			var sv: int = 1 - takeSlot
			if L.gone[takeSlot] and dropped < 0 and L.frames - int(L.heard[sv]) >= timeout:
				dropped = L.peers[sv].session.dropSlot(takeSlot)
		var ko: int = -1
		for k in range(2):
			if not L.gone[k] and rec[k].ko >= 0:
				ko = rec[k].ko if ko < 0 else mini(ko, rec[k].ko)
		if ko >= 0:
			until = mini(cap, ko + tail)
		res.until = until
		done = true
		for k in range(2):
			if not L.gone[k] and (L.peers[k].session.frame < until or L.peers[k].session.finalTo < until):
				done = false
		if done:
			break
	res.until = until
	var live: Array = []   # the peers still there
	for k in range(2):
		if not L.gone[k]:
			live.append(k)
	res.ko = rec[live[0]].ko if rec[live[0]].ko >= 0 and rec[live[0]].ko <= until else -1
	if not done:
		res.err = "did not confirm %d ticks in %d frames" % [until, L.frames]
	for k in range(2):
		var sess: NetSession = L.peers[k].session
		res.rollbacks += sess.rollbacks
		res.resim += sess.resimTicks
		res.mispred += sess.mispredicted
		res.maxDepth = maxi(res.maxDepth, sess.maxDepth)
		res.stalls += sess.stalls
		res.lost += L.links[k].lost
		res.sent += L.links[k].sent
		res.fillDiff += sess.fillDiff
		if res.err == "" and not L.gone[k] and not sess.desync.is_empty() and sabotage == "":
			res.err = "peer %d: desync detection fired at checkpoint %d" % [k, sess.desync.tick]
		if k == proposer:
			for e in rec[k].rb:
				if int(e[0]) <= takeAt and int(e[1]) > takeAt:
					res.crossT = true   # a rollback on the proposer ran tick T again
	# The takeover: every peer still there agrees on it, and a proposed one is at T.
	var at: int = int(L.peers[live[0]].session.aiFrom.get(takeSlot, -1))
	if takeAt >= 0 or dropAt >= 0:
		for k in live:
			if res.err == "" and int(L.peers[k].session.aiFrom.get(takeSlot, -1)) != at:
				res.err = "the peers' takeovers differ (%s, %s)" % [str(L.peers[0].session.aiFrom), str(L.peers[1].session.aiFrom)]
		if res.err == "" and proposer >= 0 and at != takeAt:
			res.err = "the takeover is at tick %d, not %d" % [at, takeAt]
		if res.err == "" and dropAt >= 0 and dropped < 0:
			res.err = "the survivor never dropped the vanished slot"
		if res.err == "" and dropAt >= 0 and at != dropped:
			res.err = "the drop's tick %d is not the takeover's %d" % [dropped, at]
		var late: int = 0
		for k in live:
			late += 1 if L.peers[k].session.takeoverLate > 0 else 0
		res.take = "  %s at tick %d (late at %d peer(s))" % ["drop, AI" if dropAt >= 0 else "takeover by peer %d" % proposer, at, late]
	var log: Array = [[], []]
	_logWords = L.peers[live[0]].session.words
	if res.err == "":
		for slot in range(2):
			for t in range(until):
				var s0: NetSession = L.peers[live[0]].session
				if res.err == "" and not s0.hasInput(slot, t):
					res.err = "peer %d holds no confirmed input of slot %d at tick %d" % [live[0], slot, t]
				var v0: int = s0.confirmedInput(slot, t) if s0.hasInput(slot, t) else NetSession.NEUTRAL
				if live.size() == 2:
					var s1: NetSession = L.peers[live[1]].session
					if res.err == "" and (not s1.hasInput(slot, t) or s1.confirmedInput(slot, t) != v0):
						res.err = "the peers' confirmed inputs of slot %d at tick %d differ" % [slot, t]
				log[slot].append(v0)
	if res.err == "" and live.size() == 2 and (rec[0].ko != rec[1].ko):
		res.err = "the peers saw the KO at different ticks (%d, %d)" % [rec[0].ko, rec[1].ko]
	var toggles: Array = NetDesync.togglesOf(L.peers[live[0]].session.aiFrom, aiFlags, until)
	if res.err == "":
		var hashAt: Dictionary = {}
		var walkAt: Dictionary = {}   # b -> the live peers' confirmed states after b ticks, walked against the straight run's
		for k in live:
			for b in rec[k].hash:
				hashAt[b] = true
			for b in rec[k].walk:
				if not walkAt.has(b):
					walkAt[b] = []
				walkAt[b].append(rec[k].walk[b].root)
		var ref := _aiStraight(seed, setup, until, delay, hashEvery, log, toggles, hashAt, walkAt)
		if not ref.walk.is_empty():
			var clean: int = 0
			var diffs: Array = []
			for b in ref.walk:
				for dl in ref.walk[b]:
					if dl.is_empty():
						clean += 1
					else:
						diffs.append("after tick %d: %s" % [b, str(dl)])
			res.walk = "  field walks after a swap: %d clean%s" % [clean, "" if diffs.is_empty() else ", DIFFERENT " + "; ".join(diffs)]
		res.exN = ref.exN
		res.liveT = takeAt < 0 or not ref.frozen.has(takeAt)
		if not ref.replayOk:
			res.err = "the straight run's replay did not verify"
		elif not ref.aliases.is_empty():
			res.err = "the state shares containers: %s" % str(ref.aliases)
		elif ref.ko != res.ko:
			res.err = "the straight run's KO (tick %d) is not the peers' (%d)" % [ref.ko, res.ko]
		for k in live:
			for b in range(1, until + 1):
				if res.err != "":
					break
				if rec[k].out[b - 1] != ref.out[b - 1]:
					res.err = "peer %d: tick %d's feed and fx differ from the straight run" % [k, b]
				elif rec[k].dig[b - 1] == "":
					if sparse == 0:
						res.err = "peer %d: no state for confirmed tick %d" % [k, b]
				elif rec[k].dig[b - 1] != ref.dig[b - 1]:
					res.err = "peer %d: the state's digest differs from the straight run after tick %d" % [k, b]
				else:
					res.digests += 1
					if rec[k].hash.has(b):
						if rec[k].hash[b] != ref.hash.get(b, ""):
							res.err = "peer %d: SimHash differs from the straight run after tick %d" % [k, b]
						else:
							res.hashed += 1
		if res.err == "" and live.size() == 2 and SimHash.stateHash(L.peers[0].session.S).gameplay != SimHash.stateHash(L.peers[1].session.S).gameplay:
			res.err = "the peers' final states differ"
		# No prediction was wrong, so every state either peer's AI read was the straight run's: the AI run from the straight
		# state must give the same inputs, or it reads something the state does not carry.
		if res.err == "" and aiMode and res.mispred == 0 and dropAt < 0:
			var own := _aiStraight(seed, setup, until, delay, hashEvery, [], toggles, hashAt)
			for slot in range(2):
				for t in range(until):
					if res.err == "" and int(own.log[slot][t]) != int(log[slot][t]):
						res.err = "slot %d's AI input at tick %d differs from the AI run on the straight state" % [slot, t]
			if res.err == "" and own.final != ref.final:
				res.err = "the AI's own straight run ends in another state"
			res.own = res.err == ""
	res.turns = _turnLine(rec, live, stepUs)
	for k in range(2):
		for b in rec[k].walk:
			walkPool.put(rec[k].walk[b])
	walkPool.clear()
	L.close()
	return res


## World's process caches, once every sim is disposed: the calm turn's ring jobs and preparations stay keyed by a world
## that is gone (SimCore.dispose does not drop them; a turn decided and not swapped by the end leaves its own), and the
## planet memo keeps every ring read, and the landmarks cache the last world's building gens. They are World's, not a session's, so they are counted, reported and cleared
## (as parity.gd forgets the memo) before the check counts leaked objects.
func _worldCaches() -> void:
	var jobs: int = WorldEpoch._jobs.size()
	var plans: int = WorldEpoch._plans.size()
	if jobs + plans > 0:
		print("World's calm-turn caches of disposed sims at the end: %d ring job(s), %d preparation(s) (cleared before the object count)" % [jobs, plans])
	WorldEpoch._jobs.clear()
	WorldEpoch._plans.clear()
	WorldPlanet.forget()
	WorldLandmarks.forget()   # its cache keeps the last world's building gens (S.hold.g), World's since a2a2f5a3d: 3,388 objects of a disposed sim on the trial setup
	NetBot.forgetField()


## The walls (--setup=walls, ADR 0015): before tick 0, on every run of it and in the straight run, the two start either side of the standing building
## across the line nearest the first fighter (one a sweep along the line at its foot meets side on), each a few body widths from its ends and on the
## ground, so the duel is fought round it. Not an input: the straight run's replay check passes it, as it does --near.
func _townStart(S: SimState, t: int) -> void:
	if not townStart or t != 0:
		return
	var rx: float = SimDepth.rx
	var best: int = -1
	var bd: float = INF
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if not b.alive:
			continue
		var d: float = absf(SimWrap.sdx(S.fighters[0].x, b.x))
		if d >= bd:
			continue
		var hw: float = SimBox.halfX(b)
		var x0: float = SimWrap.wrap(b.x - hw - 4.0 * rx)
		var gy: float = WorldTerrain.groundY(S, x0)
		var hit: Dictionary = WorldStructures.sweep(S, [bi], x0, gy, 0.0, SimWrap.wrap(b.x + hw + 4.0 * rx), gy, 0.0, rx, SimDepth.ry, SimDepth.rz)
		if hit.hit and String(hit.face) != "top" and String(hit.face) != "bottom":
			best = bi
			bd = d
	townBuilding = best
	if best < 0:
		_townSay("walls: no building across the line to start beside (none of %d standing is met side on by a sweep along the line at its foot); the two start where the match put them" % S.buildings.filter(func(b): return b.alive).size())
		return
	var B = S.buildings[best]
	var off: float = SimBox.halfX(B) + 3.0 * rx
	_townSay("walls: the two start either side of building %d, %.1f bh from the first fighter's place, its half width %.1f bh" % [best, bd / DirInterrupt.BH, SimBox.halfX(B) / DirInterrupt.BH])
	for k in range(2):
		var f = S.fighters[k]
		f.x = SimWrap.wrap(B.x + (-off if k == 0 else off))
		f.y = WorldTerrain.groundY(S, f.x)
		f.vx = 0.0
		f.vy = 0.0


func _townSay(line: String) -> void:
	if line != townSaid:
		townSaid = line
		print(line)


## With heaps as records on (--setup=trial or pileon): before tick fellAt and every FELL_EVERY ticks after it to fellEnd, on every run of those ticks,
## the standing house nearest the first fighter falls (WorldStructures.collapse, as World's heap_records_check fells one). Its heap record is laid in
## that tick's step, so a rollback that re-runs the tick must take the record back with the snapshot and lay it again. The straight run fells the same
## houses at the same ticks. Several, because whether a rollback re-runs a given tick is chance (one at tick 300 alone was crossed by none of 630).
func _forceFell(S: SimState, t: int) -> void:
	if fellAt < 0 or t < fellAt or t > fellEnd or (t - fellAt) % FELL_EVERY != 0:
		return
	var best = null
	var bd: float = INF
	for b in S.buildings:
		if b.alive:
			var d: float = absf(SimWrap.sdx(S.fighters[0].x, b.x))
			if d < bd:
				bd = d
				best = b
	if best != null:
		WorldStructures.collapse(S, best, S.fighters[0], "topple", best.x, 0.0)


## --turn-at: a calm turn decided before tick turnAt, on every run of it, as two_states_check's TURN_AT (and World's
## epoch_check) decide one: past the gap between turns, about the pair's midpoint, Encounter's pick of the third
## candidate at 64 columns a tick with a 2.5 degree fallback. The same write in the peers' runs and the straight run.
func _forceTurn(S: SimState, t: int) -> void:
	if t != turnAt or S.epoch == null:
		return
	var x0: float = S.fighters[0].x
	S.epoch.lastT = S.T - float(WorldEpoch.data().gapSeconds)
	WorldEpoch.ask(S, "rollback check", SimWrap.wrap(x0 + 0.5 * SimWrap.sdx(x0, S.fighters[1].x)), 1, 0)
	WorldEpoch.choose(S, 2, 64, 2.5)


## The calm turns the peers' confirmed states crossed, and the rollbacks that reached into them: "" for none. The slowest
## loopback frame (both peers' work, wall time) whose rollback ran a swap again, against the median frame: on a shared
## machine at below-normal priority, a pointer only.
func _turnLine(rec: Array, live: Array, stepUs: PackedInt32Array) -> String:
	var r0: Dictionary = rec[live[0]]
	if r0.win.is_empty() and int(r0.open) < 0:
		return ""
	var parts: Array = []
	for w in r0.win:
		parts.append(("decided %d swapped %d" % [w[0], w[1]]) if w[2] else ("decided %d cancelled %d" % [w[0], w[1]]))
	if int(r0.open) >= 0:
		parts.append("decided %d, open at the end" % int(r0.open))
	var across: int = 0   # rollbacks that ran the swap's tick again (restored before it, re-ran past it)
	var into: int = 0     # ... that restored a state inside the window (the warm reads and the preparation under way)
	var rerun: int = 0    # ... that ran any of the window's ticks again
	var slow: int = 0     # the slowest frame whose rollback ran a swap again, us
	for k in live:
		for w in rec[k].win:
			if not w[2]:
				continue
			for e in rec[k].rb:
				var s: int = int(e[0])
				var f: int = int(e[1])
				if s < int(w[1]) and f >= int(w[1]):
					across += 1
					if int(e[2]) < stepUs.size():
						slow = maxi(slow, stepUs[int(e[2])])
				if s >= int(w[0]) and s < int(w[1]):
					into += 1
				if s < int(w[1]) and f > int(w[0]):
					rerun += 1
	var sorted: Array = Array(stepUs)
	sorted.sort()
	var med: float = float(sorted[sorted.size() / 2]) / 1000.0 if not sorted.is_empty() else 0.0
	var timing: String = "" if stepUs.is_empty() else "; slowest frame re-running a swap %.1f ms (median frame %.1f ms)" % [slow / 1000.0, med]
	return "  turns: %s; rollbacks running the swap again %d, restoring inside a window %d, re-running window ticks %d%s" % [", ".join(parts), across, into, rerun, timing]


## The straight run of a logged match: the inputs of `log` ([slot] -> per tick), or with an empty log the AI itself
## (NetAiDriver on the straight state; tick t's input read after t - delay ticks, as a peer's is), with the takeovers'
## toggles ([tick, slot]: toggleAI before that tick; the slot then plays neutral). Hashes every hashEvery ticks, the last,
## and the ticks of hashAt. {dig, hash, out, log, final, replayOk, ko, exN, aliases}.
func _aiStraight(seed: int, setup: Dictionary, ticks: int, delay: int, hashEvery: int, log: Array, toggles: Array = [], hashAt: Dictionary = {}, walkAt: Dictionary = {}) -> Dictionary:
	var S := SimCore.createSim()
	var rec := SimReplay.recorder(S, seed, aiFlags, setup)
	var drivers: Array = []
	var played: Array = [[], []]
	var aiAt: Dictionary = {}   # slot -> its toggle's tick
	for e in toggles:
		aiAt[int(e[1])] = int(e[0])
	if log.is_empty():
		for k in range(2):
			drivers.append(NetAiDriver.new(k, seed, null, S))
			for t in range(delay):
				played[k].append(NetSession.NEUTRAL)
	var hashes: Dictionary = {}
	var aliases: Array = NetSnapshot.aliasAudit(S)
	var digs: Array = []
	var outs: Array = []
	var ko: int = -1
	var ti: int = 0
	var walk: Dictionary = {}   # b -> [NetDesync.firstDiffs of each peer state in walkAt[b] against this state after b ticks]
	var frozen: Dictionary = {}   # ticks whose step ran no control (SimCore.step returned false)
	for t in range(ticks):
		var ins: Array = []
		for k in range(2):
			var p: int
			if log.is_empty():
				played[k].append(drivers[k].think(S))   # the input for tick t + delay, read before tick t's switch, as a peer's driver reads its present
				p = played[k][t]
				if aiAt.has(k) and t >= int(aiAt[k]):
					p = NetSession.NEUTRAL   # the slot is the sim's AI from its takeover: its inputs are neutral
					played[k][t] = p
			else:
				p = log[k][t]
			ins.append(NetSession.intentOf(p, int(_logWords[k].get(t, 0)) if not log.is_empty() and k < _logWords.size() else 0))
		while ti < toggles.size() and int(toggles[ti][0]) == t:   # then, as NetSession._run: the takeover's switch, the test's write, the tick
			rec.toggle(int(toggles[ti][1]))
			ti += 1
		if turnAt >= 0:
			_forceTurn(S, t)
		if not rec.step(ins):
			frozen[t] = true   # no control ran this tick (hit-stop, a pausing set piece, the intro)
		if trialOn:
			NetTrial.tally(S, trialCount)
		outs.append(NetSession.outDigest(S))
		S.out.feed.clear()
		S.out.fx.clear()
		digs.append(NetDesync.digest(S))
		if (t + 1) % hashEvery == 0 or t + 1 == ticks or hashAt.has(t + 1):
			hashes[t + 1] = SimHash.stateHash(S).gameplay
		if walkAt.has(t + 1):
			walk[t + 1] = walkAt[t + 1].map(func(root): return NetDesync.firstDiffs(root, S, 4))
		if ko < 0 and SimCore.ended(S):
			ko = t + 1
		if t + 1 == ticks / 2:
			aliases += NetSnapshot.aliasAudit(S)
	aliases += NetSnapshot.aliasAudit(S)
	aliases = aliases.filter(func(a): return not READ_ONLY_SHARED.has(a))
	var rp: Dictionary = rec.finish()
	var play: Dictionary = SimReplay.play(rp)
	var final: String = hashes[ticks]
	var out := {"dig": digs, "hash": hashes, "out": outs, "log": played if log.is_empty() else log, "final": final, "replayOk": (play.ok and play.final == final) or turnAt >= 0, "ko": ko, "exN": S.dirS.exN, "aliases": aliases, "walk": walk, "frozen": frozen}
	for drv in drivers:
		drv.close()
	SimCore.dispose(S)
	return out


## The snapshot rows (cuts 2 and 3; the header says what passes): a straight run of the bots (seed) to SNAP_AT + SNAP_ON, its inputs
## logged; a second run of the same inputs to SNAP_AT, where the copies are compared and saved; SNAP_OFF ticks of other inputs; an
## in-place restore; the first inputs again to SNAP_AT + SNAP_ON. Returns what was wrong, empty when nothing. brk plants a negative
## control's break.
func _snapRows(seed: int, setup: Dictionary, brk: String = "") -> Array:
	var found: Array = []
	var inFights: bool = _twoPlayers(setup)
	var ai: Dictionary = NetLan.AI2 if inFights else {"p1": false, "p2": false}
	var log: Array = []   # per tick [p0, w0, p1, w1]
	var R := SimCore.createSim()
	SimCore.newMatch(R, seed, ai, setup)
	var bots: Array = [NetBot.new(seed, 0), NetBot.new(seed, 1)]
	for t in range(SNAP_AT + SNAP_ON):
		var e: Array = []
		for k in range(2):
			e.append(bots[k].next())
			e.append(bots[k].word)
		log.append(e)
		_snapStep(R, e, inFights)
	var hR: String = SimHash.stateHash(R).gameplay
	SimCore.dispose(R)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, ai, setup)
	for t in range(SNAP_AT):
		_snapStep(S, log[t], inFights)
	if brk == "owned alias":
		S.fighters[1].act = S.fighters[0].act
	elif brk == "owned subclass":
		var g := GDScript.new()
		g.source_code = "extends SimState.ActState\n"
		if g.reload() == OK:
			var sub = g.new()
			NetSnapshot.Copier.new().fill(S.fighters[0].act, sub)
			S.fighters[0].act = sub
	elif brk == "skip a field":
		var probe := SimState.ActState.new()
		for k in NetSnapshot.props(probe):
			if typeof(probe.get(k)) != TYPE_OBJECT and probe.get(k) != S.fighters[0].act.get(k):
				NetSnapshot.skipForTests = ["SimState.ActState", k]   # a field whose live value a new object hasn't
				break
		NetSnapshot.rebuild()
	elif brk == "in-place miss":
		NetSnapshot.missForTests = "x"
	found += NetSnapshot.aliasAudit(S).filter(func(a): return not READ_ONLY_SHARED.has(a)).map(func(a): return "aliasAudit at tick %d: %s" % [SNAP_AT, a])
	var A: NetSnapshot = NetSnapshot.take(S)
	NetSnapshot.inPlaceOff = true
	var B: NetSnapshot = NetSnapshot.take(S)
	NetSnapshot.inPlaceOff = false
	NetSnapshot.reflectOnly = true
	var C: NetSnapshot = NetSnapshot.take(S)
	NetSnapshot.reflectOnly = false
	for d in NetDesync.firstDiffs(A.root, B.root, 3):
		found.append("the new copy differs from the classic at %s" % str(d))
	for d in NetDesync.firstDiffs(C.root, B.root, 3):
		found.append("the reflective copy differs from the classic at %s" % str(d))
	var f0 = S.fighters[0]
	var other: Array = [NetBot.new(seed + 77, 0), NetBot.new(seed + 77, 1)]
	for t in range(SNAP_OFF):
		var e: Array = []
		for k in range(2):
			e.append(other[k].next())
			e.append(other[k].word)
		_snapStep(S, e, inFights)
	NetSnapshot.restore(S, A)
	for d in NetDesync.firstDiffs(S, B.root, 3):
		found.append("the in-place restore differs from the save at %s" % str(d))
	if S.fighters[0] != f0:
		found.append("the in-place restore replaced the live fighter")
	NetSnapshot.missForTests = ""
	if not NetSnapshot.skipForTests.is_empty():
		NetSnapshot.skipForTests = []
		NetSnapshot.rebuild()
	for t in range(SNAP_AT, SNAP_AT + SNAP_ON):
		_snapStep(S, log[t], inFights)
	var hS: String = SimHash.stateHash(S).gameplay
	if hS != hR:
		found.append("%d ticks after the in-place restore the gameplay hash is %s, the straight run's %s" % [SNAP_ON, hS.left(8), hR.left(8)])
	var drop := NetSnapshot.Pool.new()   # the copies' reference cycles broken, the live objects in A's map let go
	for x in [A, B, C]:
		drop.put(x)
	drop.clear()
	SimCore.dispose(S)
	return found


func _snapStep(S: SimState, e: Array, inFights: bool) -> void:
	var ins: Array = []
	if inFights:
		ins.resize(4)
	for k in range(2):
		var it = NetSession.intentOf(int(e[2 * k]), int(e[2 * k + 1]))
		if inFights:
			ins[NetSession.slotNow(S, NetLan.SLOTS2[k])] = it
		else:
			ins.append(it)
	SimCore.step(S, ins)
	S.out.feed.clear()
	S.out.fx.clear()


## One event row. {err: what was wrong, "" when nothing; line: what was crossed; differ: the re-runs that were not the straight
## run's (a tick's feed, fx or SimHash, or the event missing)}.
## brk: the negative control's restore, which keeps ev.marks.
func _eventRow(seed: int, setup: Dictionary, ev: Dictionary, brk: bool = false) -> Dictionary:
	var out := {"err": "", "line": "", "differ": 0}
	var target: int = SimHorde.seats + int(ev.place)
	var R := SimCore.createSim()
	SimCore.newMatch(R, seed, {"p1": false, "p2": false}, setup)
	var bots: Array = [NetBot.new(seed, 0), NetBot.new(seed, 1)]
	var log: Array = []    # per tick [p0, w0, p1, w1]
	var told: Array = []   # per tick [the feed and fx digest, the full SimHash]
	var at: int = -1       # the event's tick
	for t in range(EVENT_AT + EVENT_WITHIN + EVENT_AFTER):
		var e: Array = []
		for k in range(2):
			e.append(bots[k].next())
			e.append(bots[k].word)
		log.append(e)
		var r: Array = _eventStep(R, t, e, ev, target)
		told.append([r[0], r[1]])
		if at < 0 and r[2] and t >= EVENT_AT:
			at = t
	SimCore.dispose(R)
	if at < 0 or at > EVENT_AT + EVENT_WITHIN:
		out.err = "the staged event never fired in the straight run (%d ticks from tick %d)" % [EVENT_WITHIN, EVENT_AT]
		return out
	var froms: Array = []   # the ticks of the rollbacks that crossed it
	for back in EVENT_BACK:
		var from: int = at - int(back)
		var to: int = at + EVENT_AFTER
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {"p1": false, "p2": false}, setup)
		for t in range(from):
			_eventStep(S, t, log[t], ev, target)
		var pool := NetSnapshot.Pool.new()
		var snap: NetSnapshot = NetSnapshot.take(S, pool)
		var was: String = SimHash.stateHash(S).gameplay
		var first: bool = false
		for t in range(from, to):
			var r: Array = _eventStep(S, t, log[t], ev, target)
			first = first or (t == at and r[2])
			if out.err == "" and (r[0] != told[t][0] or r[1] != told[t][1]):
				out.err = "before any rollback, tick %d differs from the straight run" % t
		var marks: Array = S.fighters.map(func(f): return (ev.marks as Array).map(func(n): return f.get(n)))
		NetSnapshot.restore(S, snap, pool)
		if brk:
			for i in range(mini(marks.size(), S.fighters.size())):
				for j in range((ev.marks as Array).size()):
					S.fighters[i].set(ev.marks[j], marks[i][j])
		elif out.err == "" and SimHash.stateHash(S).gameplay != was:
			out.err = "the restore to tick %d does not give the state that was saved" % from
		var again: bool = false
		var off: bool = false
		for t in range(from, to):
			var r: Array = _eventStep(S, t, log[t], ev, target)
			again = again or (t == at and r[2])
			if r[0] != told[t][0] or r[1] != told[t][1]:
				off = true
				if out.err == "":
					out.err = "re-run from tick %d: tick %d's %s differs from the straight run" % [from, t, "feed or fx" if r[0] != told[t][0] else "full SimHash"]
		if first and again:
			froms.append(str(from))
		if off or (first and not again):
			out.differ += 1
		pool.put(snap)
		pool.clear()
		SimCore.dispose(S)
	if out.err == "" and froms.size() != EVENT_BACK.size():
		out.err = "%d of %d rollbacks crossed the event" % [froms.size(), EVENT_BACK.size()]
	out.line = "it fires on tick %d; %d rollbacks from tick %d, to %s, each crossed it, feed, fx and the full SimHash as straight" % [at, froms.size(), at + EVENT_AFTER, ", ".join(froms)]
	return out


## One tick of an event row: the staging, the step, and [the feed and fx digest, the full SimHash, whether the event fired].
func _eventStep(S: SimState, t: int, e: Array, ev: Dictionary, target: int) -> Array:
	call(ev.stage, S, t)
	SimCore.step(S, [NetSession.intentOf(int(e[0]), int(e[1])), NetSession.intentOf(int(e[2]), int(e[3]))])
	var fired: bool = S.out.fx.any(func(x): return x.type == ev.fx and int(x.target) == target)
	var dig: String = NetSession.outDigest(S)
	S.out.feed.clear()
	S.out.fx.clear()
	return [dig, SimHash.stateHash(S).gameplay, fired]


## A send into a standing body, in a Pile-On. Before tick EVENT_AT the first two places' bodies are taken off, a fresh one is
## put beside the first player and broken, so it flies (DirHorde._break, as a blow's does); two ticks on it is sent on hard
## and another is put 1.2 body heights ahead of it. The contact is the core's own (SimBodyHit), inside the tick.
func _stageBodyHit(S: SimState, t: int) -> void:
	var one: int = SimHorde.seats
	if t == EVENT_AT:
		for k in [one, one + 1]:
			if not S.fighters[k].out:
				DirHorde._away(S, k, "check")
		var A = S.fighters[0]
		_stageBody(S, one, A.x + 3.0 * DirBands.BH, A.z, 6.0)
		DirHorde._break(S, A, S.fighters[one], 2, 0)
	elif t == EVENT_AT + 2:
		var M = null   # the one just broken (DirHorde._break marks its tick), in its place or gone on in a flight slot
		for f in S.fighters:
			if DirHorde.broken(f) and DirHorde._tg(f, DirHorde.T_JS) == EVENT_AT + 1:
				M = f
		if M == null:
			return
		SimJuggle.send(S, M, EVENT_SEND, 0.0, 0.0, {"by": S.fighters[0]})   # a hard send, level: the break's own is under the least speed a hit needs (data/fight/bodyhit.json "least")
		if not S.fighters[one + 1].out:
			DirHorde._away(S, one + 1, "check")
		var T = _stageBody(S, one + 1, M.x + 1.2 * DirBands.BH, M.z, 0.0)
		T.y = M.y


## A fresh fodder body in pack place k, standing (phase 2) with toughness to spare, `up` body heights over the ground.
func _stageBody(S: SimState, k: int, x: float, z: float, up: float):
	SimHorde.fresh(S, k, String(SimHorde.packCfg(1).fighter), SimWrap.wrap(x), 0.0)
	var f = S.fighters[k]
	f.out = false
	f.z = z
	SimHorde.clearBody(f.hd)
	f.hd.kind = 1
	f.hd.worth = 99.0
	f.hd.phase = 2
	f.hd.t = S.tick + 40
	f.y = SimFighter.floorFor(S, f, f.x, f.z) + up * DirBands.BH
	S.horde.mark[k] = 0
	return f
