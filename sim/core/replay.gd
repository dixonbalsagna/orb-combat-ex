class_name SimReplay
extends RefCounted
## Replays: a seed, the AI flags and the intents the host passed to step() reproduce a match bit for bit. The GDScript
## twin of replay.js, format v4 (intent version 4). A replay is plain JSON-able data:
##   {format, v, intent, data, seed, setup, ai, ticks, inputs, toggles, checkpoints, final}
##   intent       SimIntent.VERSION: the intent schema the inputs are packed in. Another version is refused.
##   build        buildId(): the build that made it (A-NET-05), written only by a build with a stamp. A replay from
##                another build is refused before its first tick, with both ids for the sentence a player reads.
## Every writer builds the header with header() (the recorder, the LAN save, the page's black box, the report hook).
##   data         dataHash(): the combat data and the roster data the match ran on (S4, D1a). It plays back only on the
##                same data.
##   setup        newMatch's setup (D1a): {"slots", "names", "flip"}, {} for the default match. Up to five slots
##                (one versus many); "ai" then names p3 to p5 too.
##   inputs       [tick, slot, low, high], only where a slot's intent changed from its previous one: SimIntent.pack(), one
##                integer for the whole record, written as two numbers (split: its low 32 bits, and the bits above
##                them), because a JSON number is exact only below 2^53 and the record may grow past that. Both are null
##                for no intent. With switches.rightStick on, an entry whose second word is not 0 carries it as a fifth number
##                (SimIntent.pack2, 31 bits), and the header's data says the switch was on. Off, no entry has one.
##   toggles      [tick, slot]: toggleAI before that tick
##   checkpoints  [tick, gameplay hash] every CHECK_EVERY ticks; final: the gameplay hash at the end
## Intents, not raw keys, are recorded, so a replay does not depend on the key mapping or the layout. The recorder steps
## the sim with the canonical form of each intent (SimIntent.canon: the stick on its 1 / 127 grid), so what it records
## is exactly what was played.
## v1 (replay.js) had a `sim` modes field; v2 stored each intent as a dictionary of eight fields; v3 stored the packed
## intent as one number.

const FORMAT: String = "meridian-replay"
const V: int = 4
const LOW_BITS: int = 32             # a packed intent's low part in a replay's entry ...
const LOW_MASK: int = 0xFFFFFFFF
const HIGH_MAX: int = 0x7FFFFFFF     # ... and the most its high part can be (63 bits in all: a packed intent is never negative)
const CHECK_EVERY: int = 60
const BUILD_FILE: String = "res://build_info.json"   # the stamp Tools' build tools write into an exported build

static var _bid = null              # this build's id, read once (a check may set it, and set it back to null)
static var blindBuild: bool = false # tests only: the build check left out

var S: SimState
var replay: Dictionary
var _last: Array = []   # the last packed intent per slot; -1 for none (null)
var _last2: Array = []  # the last second word per slot; always 0 with switches.rightStick off


## Start recording a match: runs newMatch(S, seed, ai). Use rec.step and rec.toggle instead of SimCore.step and toggleAI.
static func recorder(S_: SimState, seed: int, ai: Dictionary = {}, setup: Dictionary = {}) -> SimReplay:
	SimCore.newMatch(S_, seed, ai, setup)
	var rec := SimReplay.new()
	rec.S = S_
	var all: Array = SimStage.bodies(S_) if S_.stage != null else S_.fighters   # two fights: all four slots
	rec.replay = header(seed, setup, {"p1": all[0].ai != null, "p2": all[1].ai != null})
	for k in range(2, all.size()):   # one versus many, or two fights: the bodies past the pair (a 1v1's header is as it was)
		rec.replay.ai["p%d" % (k + 1)] = all[k].ai != null
	for k in range(all.size()):
		rec._last.append(-1)
		rec._last2.append(0)
	return rec


## One recorded step. inputs: [SimIntent or null, ...] a slot, or null, as for SimCore.step. The sim is stepped with
## each intent's canonical form. An AI body's intent is the AI's, and nothing of his is recorded.
func step(inputs = null) -> bool:
	var cur: Array = []
	cur.resize(_last.size())
	var word2: bool = SimInputData.right_stick_on()
	for k in range(_last.size()):
		var i = inputs[k] if inputs != null and k < inputs.size() else null
		var p: int = SimIntent.pack(i) if i != null else -1
		var w: int = SimIntent.pack2(i) if word2 and i != null else 0
		if i != null:
			cur[k] = SimIntent.unpack(p)
			if w != 0:
				SimIntent.unpack2(w, cur[k])
		if p != _last[k] or w != _last2[k]:
			_last[k] = p
			_last2[k] = w
			var entry: Array = [replay.ticks, k] + split(p)
			if w != 0:
				entry.append(w)
			replay.inputs.append(entry)
	var r: bool = SimCore.step(S, cur if inputs != null else null)
	replay.ticks += 1
	if replay.ticks % CHECK_EVERY == 0:
		replay.checkpoints.append([replay.ticks, SimHash.stateHash(S).gameplay])
	return r


## A packed intent as the two numbers an entry stores: [its low 32 bits, the bits above]; [null, null] for none (p < 0).
static func split(p: int) -> Array:
	if p < 0:
		return [null, null]
	return [p & LOW_MASK, p >> LOW_BITS]


## The packed intent of an entry's two numbers: -1 for none (both null), -2 if they are not the two parts of one (not
## whole numbers, or out of range, or only one of them null).
static func join(lo, hi) -> int:
	if lo == null and hi == null:
		return -1
	if not ((lo is float or lo is int) and (hi is float or hi is int)):
		return -2
	var a: float = float(lo)
	var b: float = float(hi)
	if a != floor(a) or b != floor(b) or a < 0.0 or b < 0.0 or a > float(LOW_MASK) or b > float(HIGH_MAX):
		return -2
	return int(a) | (int(b) << LOW_BITS)


func toggle(idx: int) -> void:
	replay.toggles.append([replay.ticks, idx])
	SimCore.toggleAI(S, idx)


func finish() -> Dictionary:
	replay.final = SimHash.stateHash(S).gameplay
	return replay


## A replay's header, the one every writer uses (the B1 review: the recorder, Netcode's LAN save, the page's black box and
## the report hook, so none can drift): format, version, intent schema, the data hash of its setup, the seed, a copy of the
## setup and of the AI flags (the state the match was started in), the ticks so far, empty lists, and the build that made
## it when this build has a stamp (A-NET-05). Nothing about the match's play is in it yet.
static func header(seed: int, setup: Dictionary, ai: Dictionary, ticks: int = 0) -> Dictionary:
	var su: Dictionary = WorldDefault.apply(setup, seed, true)   # the world the match plays (A-WORLD-01, as SimCore.beginMatch applies it): a replay names its planet
	var rp := {"format": FORMAT, "v": V, "intent": SimIntent.VERSION, "data": dataHash(su), "seed": seed, "setup": su.duplicate(true),
		"ai": ai.duplicate(), "ticks": ticks, "inputs": [], "toggles": [], "checkpoints": [], "final": ""}
	if int(rp.setup.get("places", SimHorde.placesData)) == SimHorde.placesData:   # a saved match names its enemy places only when they aren't the data's
		rp.setup.erase("places")
	if buildId() != "":
		rp["build"] = buildId()   # a tree with no stamp writes nothing, so its replays are as they were
	return rp


## The id of the build this is (A-NET-05): the stamp in res://build_info.json, which Tools' build tools write into an
## exported build: its "id" if it names one (the page's: the commit and the build's cache key), else "<commit> <date>". The
## date is the COMMIT's (write-build-info.mjs, preview.mjs, stack-preview.mjs), so two builds of one commit with the same
## inputs share an id; different data is still refused by the data hash, but different patched code at one commit is not.
## A tree with no stamp (a dev tree, CI, a check) is "".
static func buildId() -> String:
	if _bid == null:
		_bid = ""
		if FileAccess.file_exists(BUILD_FILE):
			var j = JSON.parse_string(FileAccess.get_file_as_string(BUILD_FILE))
			if j is Dictionary:
				if String(j.get("id", "")) != "":
					_bid = String(j.id)
				elif String(j.get("commit", "")) != "":
					_bid = (String(j.commit) + " " + String(j.get("date", ""))).strip_edges()
	return _bid


## A replay's header against this build: "" when it may run; "format" for another format, version or intent schema;
## "build" when another build made it, or a build with no stamp did and this one has one (a stamped build can't tell
## such a file's code from its own). The build is asked before the version, so a later build's file is named as
## another build's. home is this build's id: buildId() unless a check names one.
static func _head(rp: Dictionary, home = null) -> String:
	if rp.get("format", "") != FORMAT:
		return "format"
	if not blindBuild and String(rp.get("build", "")) != (buildId() if home == null else String(home)):
		return "build"
	if int(rp.get("v", 0)) != V or int(rp.get("intent", 0)) != SimIntent.VERSION:
		return "format"
	return ""


## Whether a replay plays here, from its header alone (for a host that checks replays itself: the LAN save's
## replayState, the page's black box): "" when it does, else play()'s reason, "format", "build" or "data". Nothing runs.
static func refusal(rp: Dictionary, home = null) -> String:
	var why: String = _head(rp, home)
	if why != "":
		return why
	return "data" if rp.get("data", "") != dataHash(rp.get("setup", {})) else ""


## Re-run a replay and verify it. Returns {ok, firstBadTick (-1 if ok), reason, final}. reason is "" when ok; "build" when
## another build made it (A-NET-05; not run), with "build" (the replay's id, "" for a build with no stamp) and "home" (this
## build's) for the sentence a player reads, which is UI's; "format" for another format, version or intent schema, or an
## input that is not a valid packed intent (not run); "data" when it was recorded on other data (not run); "checkpoint" or
## "final" otherwise. home: as _head's.
static func play(rp: Dictionary, home = null) -> Dictionary:
	var refuse := {"ok": false, "firstBadTick": -1, "reason": "format", "final": ""}
	var why: String = _head(rp, home)
	if why == "build":
		return {"ok": false, "firstBadTick": -1, "reason": "build", "final": "", "build": String(rp.get("build", "")), "home": buildId() if home == null else String(home)}
	if why != "":
		return refuse
	var packed: Array = []
	var word2: bool = SimInputData.right_stick_on()
	for inp in rp.get("inputs", []):
		if not (inp is Array) or not (inp.size() == 4 or (word2 and inp.size() == 5)):
			return refuse
		var it = null
		var p: int = join(inp[2], inp[3])
		if p != -1:
			it = SimIntent.unpack(p) if p >= 0 else null
			if it == null:
				return refuse
		if inp.size() == 5:
			if it == null or not (inp[4] is float or inp[4] is int) or float(inp[4]) != floor(float(inp[4])) or not SimIntent.unpack2(int(inp[4]), it):
				return refuse
		packed.append(it)
	if rp.get("data", "") != dataHash(rp.get("setup", {})):
		return {"ok": false, "firstBadTick": -1, "reason": "data", "final": ""}
	var S_ := SimCore.createSim()
	SimCore.newMatch(S_, int(rp.seed), rp.ai, rp.get("setup", {}))
	var checks := {}
	for c in rp.checkpoints:
		checks[int(c[0])] = c[1]
	var cur: Array = []
	var slots: int = SimStage.slotCount(S_)
	cur.resize(slots)
	for inp in rp.get("inputs", []):
		if int(inp[1]) < 0 or int(inp[1]) >= slots:   # a slot the match does not have
			SimCore.dispose(S_)
			return refuse
	var ii: int = 0
	var ti: int = 0
	var out := {"ok": true, "firstBadTick": -1, "reason": "", "final": ""}
	for t in range(int(rp.ticks)):
		while ti < rp.toggles.size() and int(rp.toggles[ti][0]) == t:
			SimCore.toggleAI(S_, int(rp.toggles[ti][1]))
			ti += 1
		while ii < rp.inputs.size() and int(rp.inputs[ii][0]) == t:
			cur[int(rp.inputs[ii][1])] = packed[ii]
			ii += 1
		SimCore.step(S_, cur)
		if checks.has(t + 1) and checks[t + 1] != SimHash.stateHash(S_).gameplay:
			out = {"ok": false, "firstBadTick": t + 1, "reason": "checkpoint", "final": ""}
			break
		S_.out.fx.clear()   # playback is its own host: it drains the event and feed lists
		S_.out.feed.clear()
	out.final = SimHash.stateHash(S_).gameplay
	if out.ok and rp.final != "" and out.final != rp.final:
		out = {"ok": false, "firstBadTick": int(rp.ticks), "reason": "final", "final": out.final}
	SimCore.dispose(S_)
	return out


## The data a replay depends on: Combat's data (DirData), the roster (FighterData) and the fight's mood and style data
## (SimMood, M1), one hash.
## setup is the match's: the fighters its slots name are folded in, one hash each, and nobody else; its planet's data,
## when it names a planet.
static func dataHash(setup: Dictionary = {}) -> String:
	setup = WorldDefault.apply(setup, 0, true)   # a setup that names no planet is hashed as the world it plays (the fixed planet: it never draws), so the header and the LAN handshake fold its data; in arena mode, as given
	var h := SimHash.Hasher.new()
	h.text(DirData.dataHash())
	h.text(SimMood.dataHash())
	h.text(SimPause.dataHash())   # Q10: data/fight/pause.json
	h.text(SimIntro.dataHash())   # the intro phase: data/fight/intro.json
	h.text(SimShots.dataHash())   # shots: data/fight/shots.json
	h.text(WorldContact.dataHash())   # World's ground contact: data/biomes/contact.json
	h.text(WorldSettle.dataHash())    # World's settlements and lanes: data/biomes/settlements.json, lanes.json
	h.text(WorldBlast.dataHash())     # World's shot blast: data/biomes/blast.json
	h.text(WorldStructures.stagesHash())   # World's building stages: data/biomes/stages.json
	h.text("biomes.craters")   # World's craters: data/biomes/craters.json, whole, its module on or off: the globe block, the meteor's crater, the impact tiers and the struggle's meeting are read either way (WorldContact folds it again while the module is on)
	FighterData._canon(h, WorldCraters.parsed())
	if SimStage.fightsOf(setup) == 2 and setup.get("rings", SimRings.enabled()) == true:   # two rings: data/fight/rings.json, only for a match of two fights with them on
		h.text(SimRings.dataHash())
	if setup.get("meet", SimMeet.enabled()) == true:   # the projectile meeting: data/fight/meet.json, only for a match with it on
		h.text(SimMeet.dataHash())
	if setup.get("pair", SimPair.enabled()) == true:   # two bodies held together: data/fight/pair.json, only for a match with them on
		h.text(SimPair.dataHash())
	if setup.get("horde", SimHorde.enabled()) == true and setup.get("bodyHit", SimBodyHit.enabled()) == true:   # bodies hit bodies: data/fight/bodyhit.json, only for a horde match with it on
		h.text(SimBodyHit.dataHash())
	if SimDepth.enabled() or setup.get("walls", SimDepth.walls()) == true:   # fighters in depth: data/combat/depth.json, once its switch is on (a match with depth off reads none of it), or with the walls on (ADR 0015: the contact reads its margin)
		h.text(SimDepth.dataHash())
	if setup.has("boons"):   # the run's rare boons: data/fight/boons.json, only for a setup that names one
		h.text(SimBoons.dataHash())
	if setup.get("brake", SimBrake.enabled()) == true:   # the air brake: data/fight/brake.json, only for a match with it on
		h.text(SimBrake.dataHash())
	if setup.get("skid", SimSkid.enabled()) == true:   # the skid's ways out: data/fight/skid.json (with the brake's, which it reads), only for a match with them on
		h.text(SimSkid.dataHash())
	if setup.get("flee", SimFlee.enabled()) == true:   # the flee rules and the wind: data/fight/vitals.json, only for a match with them on
		h.text(SimFlee.dataHash())
	elif setup.get("skid", SimSkid.enabled()) == true and setup.get("stamina", SimSkid.staminaEnabled()) == true:   # the skid's stamina reads vitals.json's numbers with the flee rules off too
		h.text(SimFlee.dataHash())
	if setup.get("beamSeg", SimBeamSeg.defaultOn()) == true:   # the beam stream: data/fight/beamseg.json, only for a match with it on (with the beam trial, by default)
		h.text(SimBeamSeg.dataHash())
	if setup.get("power", SimPower.enabled()) == true:   # one energy model: data/fight/power.json, only for a match with it on
		h.text(SimPower.dataHash())
	if setup.get("horde", SimHorde.enabled()) == true:   # the horde: data/fight/horde.json, only for a match with it on
		h.text(SimHorde.dataHash())
	if setup.get("kick", SimKick.enabled()) == true:   # the kick and the coin turn: data/fight/kick.json, only for a match with them on
		h.text(SimKick.dataHash())
	if setup.get("walk", SimWalk.enabled()) == true:   # the walk's climb limit: data/fight/walk.json, only for a match with it on
		h.text(SimWalk.dataHash())
	if setup.get("well", SimWell.enabled()) == true:   # the gravity well: data/fight/well.json, only for a match with it on
		h.text(SimWell.dataHash())
		if setup.get("power", SimPower.enabled()) != true:
			h.text(SimPower.dataHash())   # the snap's speed reads power.json's flat out and level even with the energy model off
	if setup.get("flight", SimFlight.enabled()) == true:   # the launch's curve: data/fight/flight.json, only for a match with it on
		h.text(SimFlight.dataHash())
	if setup.get("ricochet", SimRicochet.enabled()) == true or (setup.get("horde", SimHorde.enabled()) == true and setup.get("juggle", SimJuggle.enabled()) == true):   # the ricochet's glance: data/fight/ricochet.json, only for a match with it on (or the juggle, whose rebound reads its line and row)
		h.text(SimRicochet.dataHash())
	if setup.get("hitstop", SimHitstop.enabled()) == true or setup.get("hitstopBudget", SimHitstop.anyEnabled()) == true:   # hit-stop by weight: data/fight/hitstop.json, only for a match with it on
		h.text(SimHitstop.dataHash())
	if SimStage.fightsOf(setup) == 2 and setup.get("cross", SimCross.enabled()) == true:   # 2v2's hits across fights: data/fight/cross.json, only for a match of two fights with it on
		h.text(SimCross.dataHash())
	if setup.get("forms", SimForms.enabled()) == true:   # forms: data/fight/forms.json and each fighter's forms.json, only for a match with them on
		h.text(SimForms.dataHash())
		if setup.get("power", SimPower.enabled()) != true:   # ... and Witness's masses, power.json's absorb (WorldBrunt.massOf, CD-05), when the energy model hasn't folded it above
			h.text(SimPower.dataHash())
	if setup.has("wear"):   # a campaign stage's place state: World lays it by data/biomes/campaign.json's bands (campaign-core.md)
		h.text(WorldCampaign.dataHash())
	h.text(WorldBrunt.dataHash())          # World's brunt ladder and lodge: data/biomes/brunt.json
	if setup.has("planet"):   # a planet's world: World's planet data, by the generation this setup plays (WorldClimate.genFor: never the one in force, for a header is made before a match)
		var nc0: int = SimConst.PLANET_NC
		SimConst.setPlanet(WorldPlanetSize.colsOf(setup))   # the planet's size the setup plays (World's sizes.json): a header is made, and checked, at the match's own size whatever the host's static holds (it is put back below)
		var dials0: Array = WorldDials.use(setup)   # the planet dials the setup names (data/biomes/dials.json; none: the data hash as before)
		if setup.has("planetSize"):   # ... and the size table, for a setup that names a size (an unnamed one, medium, hashes as before)
			h.text("planetSize")
			FighterData._canon(h, WorldPlanetSize.hashData())   # the table without `offered`: un-hiding a held size moves no replay's header (World's hold, 2026-11-23)
		var gen: int = WorldClimate.genFor(setup)
		if gen >= 3:   # a field world: the swing's data, the bake's hash and 64 seeded canonical nodes, so a build that computes them differently is refused at the handshake
			h.text(SimField.dataHash())
			h.text(SimField.keyHash(int(setup.planet), gen))
			if setup.get("horde", SimHorde.enabled()) == true or DirSwing.lmOn():   # World's landmarks in sight (data/biomes/landmarks.json: WorldLandmarks' sight, peaks and lens) shape play on a field world:
				h.text("landmarks")                                              # Pile-On's rest swing, tips and shown list, and the launch's landmark swing in any match. A duel with that swing off reads none of it
				FighterData._canon(h, WorldLandmarks.data())
		h.text(WorldPlanet.dataHash(gen))
		if gen >= 2 and WorldDensity.enabled():   # a gen 2 ring's buildings follow data/biomes/density.json while its switch is on
			h.text(WorldDensity.dataHash())
		if gen >= 2:   # a gen 2 ring's water, trees and landings: which valleys hold lakes, and the ground's table (World's answer: docs/world/lake-floor.md)
			h.text(WorldLakes.dataHash())
			h.text(WorldGround.dataHash())
		if WorldEpoch.enabled(setup):   # when and how the ring turns, on either generation: only rings.json's turn block, for the rest picks a run's ring before the setup exists
			h.text("rings.turn")
			FighterData._canon(h, WorldRingPick.cfg().turn)
		WorldDials.restore(dials0)
		SimConst.setPlanet(nc0)
	if SimInputData.right_stick_on():   # the intent's second word is in the hash and the entries: a replay made with the switch on plays only with it on, and the other way round (a match with it off reads none of it)
		h.text("rightStick")
	if setup.has("pushMode"):   # each player's push in a beam struggle (DirBeam.pushModes): both ends of a link must agree
		h.text("pushMode")
		h.text(str(setup.pushMode))
	var lvl: String = DirAI.levelOf(setup)   # the computer's level, a setup key (the start menu's Easy or Hard); nothing for the data's own level, so no earlier replay's hash moves
	if lvl != "":
		h.text("aiLevel")
		h.text(lvl)
	# the fighters in its slots, one hash each (FighterData.hashOf): a change to a fighter who is not in the match, the
	# training dummy's say, leaves the replay alone. The default pairing is the roster's first two.
	for id in setup.get("slots", FighterData.order().slice(0, 2)):
		h.text(String(id))
		h.text(FighterData.hashOf(String(id)))
	return h.hex()
