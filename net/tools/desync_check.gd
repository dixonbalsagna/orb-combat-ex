extends SceneTree
## Desync detection's check (docs/net/rollback.md section 7). Two peers over the loopback (net/loopback.gd), run as a
## game runs them (not in verify mode), exchange a checkpoint digest every --every ticks. Passes (exit 0) only if:
##   - clean runs, every profile: no desync is reported, every checkpoint both peers confirmed equals the straight run's
##     digest at that tick, and the peers agreed on all but the last few checkpoints;
##   - injected divergence: one peer's state is changed once, at a tick that is not a checkpoint, by each of a set of
##     injections (one RNG bit, one ulp of a fighter's x, a building's hp, a building's marks (its memory), a building's floor damage, a terrain column, the mood's casualty count,
##     the director's cool-down, or on the planet its stop timer, which the cool-down's reset doesn't touch). Both peers report a desync at the first checkpoint after it, with the last agreed
##     checkpoint the one before, the two digests crossed, and a report (NetDesync.report) whose field walk finds the
##     difference against the other peer and against the divergent peer's own replay, and none on the clean peer's
##     replay. The reports are written to --out. An injection the sim itself erases before the checkpoint (a fighter's
##     x that a landing or a snap overwrites: the divergent peer's full SimHash there equals the straight run's) has
##     nothing to detect and counts as healed; each injection must be detected in at least one run.
##   - every event the sim sends goes through a tick's digest (NetSession.outDigest, what the net checks compare of a tick's
##     feed and fx): its type has a row in SimHash.FX_FIELDS and each field the row names moves the digest (_events).
## --ai-timers plays P2 as the sim's own AI and instead injects a change to each of its timers on the tick before a
## checkpoint, so nothing else can differ yet: both peers must report a desync at that checkpoint, with the same report.
## With --negative-control the digest leaves out the timers (NetDesync.aiBlind) and every injection must be missed there.
## --negative-control breaks the detector twice and passes only if the check catches both: a blind detector (digests
## exchanged but never compared) must miss the injections, and a stale one (a checkpoint keeps its first run's digest,
## a guess, rather than its last) must raise a false alarm on every clean run where a re-run changed a checkpoint's state.
##   godot --headless --path . --script res://net/tools/desync_check.gd -- [--seeds=1,2] [--ticks=900] [--every=60]
##     [--profiles=lan,p80j,...|all] [--setup=default|features|planet|field|kick|fights2|together] [--delay=2] [--out=user://desync] [--negative-control]
## fights2 and together are two fights with a player in each (slots 0 and 2, the sim's AI in 1 and 3), hits across them off and on (NetLan's --lan-2v2 and --lan-2v2-together).
##     [--ai-timers] [--right-stick]
## --setup=trial plays with every trial switch on, as Orb's trial build has them (net/tools/trial.gd). It counts the streams, grabs and
## ballistic shots in the straight runs and fails if a kind never happened. Its injections are the trial's (TRIAL_INJECT; the others
## are the other setups' rows), each two ticks before a checkpoint where what it changes is there then and at the checkpoint.
## Its negative control plays only the trial's own rows: a stream-blind and a space-blind digest, which must miss the stream's and
## the trial beam's change (the other rows are the default and field setups' controls).
## --seeds=auto (with --setup=trial) picks the seed itself and prints it: the first from 1 whose straight run gives every trial
## injection a tick, keeps each injection's change to its checkpoint, and has one of each event (_pickSeed). The same commit
## always picks the same seed; a change to the fight's flow can move it, and the line says which seeds it passed over and why.
## --right-stick turns switches.rightStick on in this process: the bots throw strikes, the word is on the wire, in the hash and in the digest.

const SETUPS: Dictionary = {
	"default": {},
	"features": {"v2": [true, true], "forms": true, "brake": true, "flight": true, "hitstop": true, "ricochet": true},
	"planet": {"planet": 7, "touch": 3, "planetGen": 3},
	"field": {"planet": 7, "touch": 1, "planetGen": 3, "intro": false},
	"kick": {"kick": true},
	"lan": NetLan.SETUP,   # the LAN 1v1 exactly as the folder plays it (the energy model on, travel 1.5)
	"fights2": NetLan.SETUP2,
	"together": NetLan.SETUP2X,
	"trial": NetTrial.SETUP,   # Orb's trial switches, all on (net/tools/trial.gd)
}

## name -> the change, made to the divergent peer's state after every run of the injection tick.
var INJECT: Dictionary = {
	"rng": func(S: SimState) -> void: S.rng.a ^= 1,
	"fighter_x": func(S: SimState) -> void: S.fighters[1].x = S.fighters[1].x + absf(S.fighters[1].x) * 2.220446049250313e-16 + 5e-324,
	"building_hp": func(S: SimState) -> void: _firstAlive(S).hp -= 1.0,
	"building_marks": func(S: SimState) -> void: _firstAlive(S).marks += 1,   # building memory: SimHash had it, the digest now does too
	"building_fdmg": func(S: SimState) -> void: _floorHit(_firstAlive(S)),   # floor damage: SimHash had it, the digest now does too
	"terrain": func(S: SimState) -> void: S.deform[S.deform.size() / 3] += 0.001,
	"mood": func(S: SimState) -> void: S.mood.casGiven += 1,
	"director": func(S: SimState) -> void: S.dirS.cool += 1e-6,
}

## The stand-in's N-2: every fighter field SimHash reads (its fighter block) moves the digest. A match on this setup with the bots to tick 300, so
## the rush, the style and the act's state are live; then each field of fighter 1 is changed once, the digest compared with the untouched one,
## and put back. Returns {n, moved, still: the fields that didn't move it}.
func _coverage(seed: int, setup: Dictionary) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, aiFlags, setup)
	var bots: Array = [NetBot.new(seed, 0), NetBot.new(seed, 1)]
	for t in range(300):
		var ins: Array = []
		for k in range(S.fighters.size()):
			ins.append(NetSession.intentOf(bots[k].next(), bots[k].word) if k < 2 else SimIntent.unpack(NetSession.NEUTRAL))
		SimCore.step(S, ins)
		S.out.feed.clear(); S.out.fx.clear()
	var f = S.fighters[1]
	var base: String = NetDesync.digest(S)
	var out := {"n": 0, "moved": 0, "still": []}
	var tryField := func(name: String, o: Object, k: String) -> void:
		if o == null:
			return
		var was = o.get(k)
		var now = _bumped(was)
		if now == null:
			return
		o.set(k, now)
		out.n = int(out.n) + 1
		if NetDesync.digest(S) != base:
			out.moved = int(out.moved) + 1
		else:
			out.still.append(name)
		o.set(k, was)
	for k in NetDesync.FIGHTER_REST:
		tryField.call(k, f, k)
	if f.rush != null:
		for k in NetDesync.RUSH_HASHED:
			tryField.call("rush." + k, f.rush, k)
	tryField.call("lastSeen.x", f.lastSeen, "x")
	for k in ["mx", "light", "guard"]:
		tryField.call("input." + k, f.input, k)
	for k in NetDesync.ACT_HASHED:
		tryField.call("act." + k, f.act, k)
	if S.brakeOn and f.brk != null:
		for k in SimBrake.HASHED:
			tryField.call("brk." + k, f.brk, k)
	if S.fleeOn and f.fle != null:
		for k in SimFlee.HASHED:
			tryField.call("fle." + k, f.fle, k)
	if S.wellOn and f.wel != null:   # the gravity well (SimWell.HASHED, read with the well on)
		for k in SimWell.HASHED:
			tryField.call("wel." + k, f.wel, k)
	if S.formsOn and f.form != null:
		for k in SimForms.HASHED:
			tryField.call("form." + k, f.form, k)
	if S.flightOn and f.flt != null:
		for k in SimFlight.HASHED:
			tryField.call("flt." + k, f.flt, k)
	if S.ricOn:
		for k in SimRicochet.HASHED:
			tryField.call("ric." + k, f, k)
	if f.style != null:
		for k in NetDesync.STYLE_HASHED:
			tryField.call("style." + k, f.style, k)
	for pair in [["wear[0]", f.wear], ["stage[0]", f.stage]]:   # an element of an array: changed and put back the same way
		var arr: Array = pair[1]
		var was0 = arr[0]
		arr[0] = int(was0) + 1
		out.n = int(out.n) + 1
		if NetDesync.digest(S) != base:
			out.moved = int(out.moved) + 1
		else:
			out.still.append(pair[0])
		arr[0] = was0
	f.splashed.append(1.0)
	out.n = int(out.n) + 1
	if NetDesync.digest(S) != base:
		out.moved = int(out.moved) + 1
	else:
		out.still.append("splashed")
	f.splashed.remove_at(f.splashed.size() - 1)
	SimCore.dispose(S)
	return out


## Every event the sim sends, one of each through NetSession.outDigest. A type with no row in SimHash.FX_FIELDS is a script error there and its event
## drops out of the digest, so such a type is named and not sent through. The types: every literal name SimFx is given in the sim's sources, every row
## of the table (a few are sent by a name held in a variable), and extra (the negative control's). Returns {types: how many, bad: what is wrong}.
static func _events(extra: Array = []) -> Dictionary:
	var sends := RegEx.create_from_string("(?:_ev|contactEvent|swingEvent)\\(S, \"([A-Za-z_0-9]+)\"")
	var types: Dictionary = {}
	for d in ["res://sim/core/", "res://sim/world/", "res://sim/director/"]:
		for p in _scripts(d):
			for m in sends.search_all(FileAccess.get_file_as_string(p)):
				types[m.get_string(1)] = true
	for t in SimHash.FX_FIELDS.keys() + extra:
		types[t] = true
	var S := SimCore.createSim()
	var bad: Array = []
	for t in types:
		if not SimHash.FX_FIELDS.has(t):
			bad.append("%s has no row in SimHash.FX_FIELDS" % t)
			continue
		var e := SimState.FxEvent.new()
		e.type = t
		S.out.fx.clear()
		S.out.fx.append(e)
		var base: String = NetSession.outDigest(S)
		if base == "":
			bad.append("%s gives no digest" % t)
		for k in SimHash.FX_FIELDS[t]:
			if not k in e:
				bad.append("%s: an event has no field %s" % [t, k])
				continue
			var was = e.get(k)
			e.set(k, _bumped(was))
			if NetSession.outDigest(S) == base:
				bad.append("%s: %s does not move the digest" % [t, k])
			e.set(k, was)
	S.out.fx.clear()
	SimCore.dispose(S)
	return {"types": types.size(), "bad": bad}


## Every script under dir (ending in a slash).
static func _scripts(dir: String) -> Array:
	var out: Array = []
	for n in DirAccess.get_files_at(dir):
		if n.ends_with(".gd"):
			out.append(dir + n)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + d + "/"))
	return out


## A field's value changed once, by its type; null for an object or a container (not changed here).
static func _bumped(x):
	match typeof(x):
		TYPE_FLOAT:
			return x + 0.5
		TYPE_INT:
			return x + 1
		TYPE_BOOL:
			return not x
		TYPE_STRING:
			return x + "x"
		TYPE_STRING_NAME:
			return StringName(String(x) + "x")
	return null


## Whether a match on this setup is on the planet (a field world, with a frame): the default since the planet flip, and the planet setups.
static func _fieldWorld(seed: int, su: Dictionary) -> bool:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": true, "p2": true}, su)
	var on: bool = S.frame != null
	SimCore.dispose(S)
	return on


## Whether a match on this setup plays the energy model: the data's switch, or the setup's "power".
static func _powerOn(seed: int, su: Dictionary) -> bool:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": true, "p2": true}, su)
	var on: bool = S.powerOn
	SimCore.dispose(S)
	return on


## name -> the change to P2's AI, for --ai-timers (the timers NetDesync.digest reads).
var AI_INJECT: Dictionary = {
	"ai_t": func(S: SimState) -> void: S.fighters[1].ai.t += 1e-6,
	"ai_atk": func(S: SimState) -> void: S.fighters[1].ai.atk += 1e-6,
	"ai_sT": func(S: SimState) -> void: S.fighters[1].ai.sT += 1e-6,
	"ai_sOff": func(S: SimState) -> void: S.fighters[1].ai.sOff += 1e-6,
	"ai_st": func(S: SimState) -> void: S.fighters[1].ai.st = float((int(S.fighters[1].ai.st) + 1) % 3),
}

var failures: int = 0
var outDir: String = "user://desync"
var trialOn: bool = false   # --setup=trial
const TRIAL_INJECT: Array = ["stream", "beam_space", "ballistic", "flee_wind"]   # --setup=trial's injections
const TRIAL_BLIND: Dictionary = {"stream": "stream-blind", "beam_space": "space-blind"}   # its negative control's digests without them, by the injection each must miss
var trialCount: Dictionary = {}   # its events in the straight runs (NetTrial.tally)
const SEED_PICK_MAX: int = 96   # --seeds=auto tries seeds 1 to this (24 until s473, whose matches have fewer grabs: no seed of 1 to 24 covered the trial)
var aiFlags: Dictionary = {"p1": false, "p2": false}


## One more point of damage on a building's lowest floor, written as the world writes floors: a new array (a snapshot shares the old one),
## one value a floor.
## The injections the main run plays: every one, or with --setup=trial only the trial's (the rest are the other setups' rows; the
## negative control still reads building_marks and building_fdmg by name).
func _injections() -> Array:
	return INJECT.keys().filter(func(k): return not trialOn or TRIAL_INJECT.has(k))


static func _floorHit(b) -> void:
	var fd := PackedFloat32Array()
	if b.fdmg.size() == int(b.floors):
		fd = b.fdmg.duplicate()
	else:
		fd.resize(maxi(1, int(b.floors)))
		fd.fill(0.0)
	fd[0] += 1.0
	b.fdmg = fd


## --setup=trial's injections: the first beam that is a stream with segments, and the first ballistic shot alive (null: none).
static func _liveStream(S: SimState):
	for b in S.beams:
		if b.get("segOn") == true and b.seg.size() >= SimBeamSeg.STRIDE:
			return b
	return null


static func _liveSpace(S: SimState):   # the first beam in space (a trial beam: sv > 0)
	for b in S.beams:
		if b.sv > 0.0:
			return b
	return null


## The digest without one of the trial's beam readings (the negative control's rows), as it was before it read it.
static func _trialBlind(inj: String, on: bool) -> void:
	match inj:
		"stream":
			NetDesync.streamBlind = on
		"beam_space":
			NetDesync.spaceBlind = on


static func _liveShot(S: SimState):
	for s in S.shots:
		if SimShots.ballistic() and SimShots.bal.has(s.kind) and not s.dead:
			return s
	return null


## --setup=trial: each injection's tick, from tick 2 * every and with a checkpoint still to come. A stream or a fighter's flee state:
## two ticks before the first checkpoint where it is there both then and at the checkpoint, so the change reaches the checkpoint
## and a beam that ends first can't heal it. A ballistic shot lives a few ticks (the bots' charged shots 1 to 5), so none spans a
## checkpoint: its first live tick, where the injection turns it back. t is the tick just run, as the session's perturb counts.
static func _nearCheck(S: SimState, t: int, ticks: int, every: int, at: Dictionary, live: Dictionary) -> void:
	var now: Dictionary = {}
	for k in at:
		now[k] = _trialThing(S, k)
	live[t] = now
	live.erase(t - 3)
	if t < 2 * every or t >= ticks - every:
		return
	if at.has("ballistic") and int(at.ballistic) < 0 and int(now.ballistic) != 0 and (t + 1) % every != 0:
		at.ballistic = t
	if (t + 1) % every != 0 or not live.has(t - 2):
		return
	for k in at:
		if k != "ballistic" and int(at[k]) < 0 and int(live[t - 2][k]) != 0 and int(live[t - 2][k]) == int(now[k]):
			at[k] = t - 2


## The instance id of what trial injection k changes now (0: nothing; 1 for a fighter's flee state).
static func _trialThing(S: SimState, k: String) -> int:
	match k:
		"stream":
			var b = _liveStream(S)
			return b.get_instance_id() if b != null else 0
		"ballistic":
			var s = _liveShot(S)
			return s.get_instance_id() if s != null else 0
		"beam_space":
			var bs = _liveSpace(S)
			return bs.get_instance_id() if bs != null else 0
		"flee_wind":
			return 1 if S.fleeOn and S.fighters[1].fle != null else 0
	return 0


static func _firstAlive(S: SimState):
	for b in S.buildings:
		if b.alive:
			return b
	return S.buildings[0]


func _init() -> void:
	var seeds: Array = [1, 2]
	var seedAuto: bool = false
	var ticks: int = 900
	var every: int = 60
	var profiles: Array = NetLoopback.PROFILES.keys()
	var setupName: String = "default"
	var delay: int = 2
	var negative: bool = false
	var aiTimers: bool = false
	for a in OS.get_cmdline_user_args():
		if a == "--seeds=auto":
			seedAuto = true
		elif a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(s): return int(s))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--every="):
			every = maxi(1, int(a.substr(8)))
		elif a.begins_with("--profiles=") and a.substr(11) != "all":
			profiles = Array(a.substr(11).split(","))
		elif a.begins_with("--setup="):
			setupName = a.substr(8)
		elif a.begins_with("--delay="):
			delay = int(a.substr(8))
		elif a.begins_with("--out="):
			outDir = a.substr(6)
		elif a == "--negative-control":
			negative = true
		elif a == "--ai-timers":
			aiTimers = true
		elif a == "--right-stick":
			NetBot.setRightStick(true)
	DirAccess.make_dir_recursive_absolute(outDir)
	var setup: Dictionary = SETUPS[setupName]
	if not setup.has("horde"):   # a one-on-one: a setup that names no "horde" is a Pile-On in Orb's state (sim/core/sim.gd reads data/fight/horde.json), and these test the duel
		setup = setup.duplicate(true)
		setup["horde"] = false
	if setupName == "trial":   # Orb's trial switches (net/tools/trial.gd): the per-match ones are in the setup, the rest forced here
		var why: String = NetTrial.apply(true)
		if why != "":
			print("FAIL  " + why)
			quit(1)
			return
		trialOn = true
		NetBot.trial = true   # more A presses, so grabs happen (the bots don't read the state)
		INJECT["stream"] = func(S: SimState) -> void: _liveStream(S).seg[_liveStream(S).seg.size() - SimBeamSeg.STRIDE] += 0.001   # the newest segment's x: the stream's own state, which the digest now reads
		INJECT["beam_space"] = func(S: SimState) -> void: _liveSpace(S).reachS += 0.001   # a trial beam's reach (SimHash.BEAM_SPACE): set when it fires, then read only by a stream's segment at the end of its reach, so the change stays in the beam's own fields
		INJECT["ballistic"] = func(S: SimState) -> void:   # a ballistic shot turned back: it lives a few ticks, so the change reaches the checkpoint through what it hits
			var sh = _liveShot(S)
			sh.vx = -sh.vx
			sh.vy = -sh.vy
		INJECT["flee_wind"] = func(S: SimState) -> void: S.fighters[1].fle.wind -= 0.001   # flee's wind (SimFlee.HASHED, read with the flee rules on)
	if seedAuto:
		if not trialOn:
			print("FAIL  --seeds=auto picks a seed for --setup=trial only")
			quit(1)
			return
		var pick: int = _pickSeed(setup, ticks, every, delay)
		if pick < 0:
			quit(1)
			return
		seeds = [pick]
	if setupName == "kick":   # its state is in the digest only while on, so its injection is only for this setup
		INJECT["kick"] = func(S: SimState) -> void: S.fighters[1].kik.t1 += 1
		INJECT.erase("fighter_x")   # flyers heal an ulp of x before the next checkpoint on every seed tried (four), so it would test nothing here; the default setup keeps it
		NetBot.flyer = true
		var kc: Array = NetBot.flyerCount(seeds[0], setup)
		print("kick: a straight 600 ticks has %d kicks and %d plants" % kc)
		if kc[0] < 5 or kc[1] < 3:
			print("FAIL  --setup=kick tests nothing unless the bots kick")
			quit(1)
			return
	if INJECT.has("fighter_x") and not setup.has("fights") and _powerOn(seeds[0], setup):   # a match with the energy model (the LAN setups, and every setup once the data has it on: GW1a): x heals, so his health
		INJECT.erase("fighter_x")
		INJECT["fighter_hp"] = func(S: SimState) -> void: S.fighters[1].hp -= 1.0
	if INJECT.has("director") and _fieldWorld(seeds[0], setup):   # on the planet the cool-down resets before the next checkpoint (healed by 240, seed 1); the stop timer keeps a change of the same size
		INJECT["director"] = func(S: SimState) -> void: S.dirS.stop += 1e-6
	if setup.has("fights"):
		aiFlags = NetLan.AI2
		if setup.get("outside", false) and not NetLan.outsideKeyed():
			DirOutside.setForce(1)   # the together setup's blows from outside (Simulation's per-setup key does it once it's in)
		INJECT.erase("fighter_x")   # an ulp of fight 0's x heals here as on the field: the other fight's own stream stands in for a fighter's change
		INJECT["other_fight"] = func(S: SimState) -> void: S.stage.fights[1].rng.a ^= 1
	print("Orb Combat EX desync check   Godot %s   setup %s   %d ticks   checkpoint every %d   delay %d" % [Engine.get_version_info().string, setupName, ticks, every, delay])
	if trialOn:
		print(NetTrial.line())
	if aiTimers:
		_aiTimers(seeds, ticks, every, delay, profiles, negative)
		return
	if negative:
		_negative(seeds, setup, ticks, every, delay, profiles)
		return
	var ev := _events()
	print("  %s events: %d types the sim sends, one of each through a tick's digest (NetSession.outDigest)%s" % ["ok  " if ev.bad.is_empty() else "FAIL", ev.types, "" if ev.bad.is_empty() else " (%s)" % "; ".join(PackedStringArray(ev.bad))])
	if not ev.bad.is_empty() or int(ev.types) < 100:
		failures += 1
	if not setup.has("fights"):   # the stand-in's N-2: every fighter field SimHash reads moves the digest (one fight's fighters; the two-fight setups read the same function)
		var cov := _coverage(seeds[0], setup)
		print("  %s coverage: %d of %d fighter fields SimHash reads move the digest%s" % ["ok  " if cov.still.is_empty() else "FAIL", cov.moved, cov.n, "" if cov.still.is_empty() else " (not: %s)" % str(cov.still)])
		if not cov.still.is_empty() or int(cov.n) < 40:
			failures += 1
	var objects0: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var runs: int = 0
	var checks: int = 0
	var detected: Dictionary = {}   # injection -> runs where it was detected (not healed)
	for seed in seeds:
		var ref := _straight(seed, setup, ticks, every, delay)
		print("seed %d  straight: %d checkpoints, digest %.0f us mean, SimHash.stateHash %.0f us" % [seed, ref.digest.size(), ref.usDigest, ref.usFull])
		for pname in profiles:
			var res := _run(seed, setup, ticks, every, delay, pname, ref, "", -1, "")
			runs += 1
			checks += int(res.matched)
			print("  %s clean   %-6s  checkpoints matched %3d  rollbacks %4d  %s" % ["ok  " if res.err == "" else "FAIL", pname, res.matched, res.rollbacks, res.err])
			if res.err != "":
				failures += 1
		var x0: int = ticks / 3 + 7   # not a checkpoint
		for inj in _injections():
			var x: int = int(ref.at.get(inj, x0))   # a trial injection: its own tick (_nearCheck)
			if x < 0:
				print("  FAIL %-11s seed %d: nothing for it to change in the straight run" % [inj, seed])
				failures += 1
				continue
			for pname in profiles:
				var res := _run(seed, setup, ticks, every, delay, pname, ref, inj, x, "")
				runs += 1
				if res.err == "" and not res.healed:
					detected[inj] = int(detected.get(inj, 0)) + 1
				print("  %s %-11s %-6s  %s" % ["ok  " if res.err == "" else "FAIL", inj, pname, res.err if res.err != "" else res.note])
				if res.err != "":
					failures += 1
	for inj in _injections():
		if int(detected.get(inj, 0)) == 0:
			print("FAIL  injection %s healed every time: it tested nothing" % inj)
			failures += 1
	NetBot.forgetField()
	WorldPlanet.forget()
	WorldLandmarks.forget()   # the landmark swing's cache keeps the last world's building gens (about 3,050 objects in Orb's state): World's, capped, not a leak
	var objects1: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	print("objects alive before %d, after %d" % [objects0, objects1])
	if objects1 > objects0 + 50:
		print("FAIL  runs leak objects (%d more)" % (objects1 - objects0))
		failures += 1
	if runs == 0:
		failures += 1
	if trialOn:
		print(NetTrial.summary(trialCount))
		var miss: Array = NetTrial.missing(trialCount)
		if not miss.is_empty():
			print("FAIL  --setup=trial tested no %s: none happened in the straight runs" % ", ".join(miss))
			failures += 1
	print("%s  %d runs, %d checkpoints matched, %d failure(s)" % ["PASS" if failures == 0 else "FAIL", runs, checks, failures])
	quit(0 if failures == 0 else 1)


func _negative(seeds: Array, setup: Dictionary, ticks: int, every: int, delay: int, profiles: Array) -> void:
	if trialOn:   # only the trial's own rows: the rest are the default and field setups' controls, as the trial's main run plays only its own injections
		var tc: Array = _trialNegative(seeds, setup, ticks, every, delay, profiles)
		_negativeEnd(tc[0], tc[1])
		return
	var caught: int = 0
	var missed: int = 0
	for seed in seeds:
		var ref := _straight(seed, setup, ticks, every, delay)
		for pname in profiles:
			for inj in ["rng", "building_hp"]:
				var res := _run(seed, setup, ticks, every, delay, pname, ref, inj, ticks / 3 + 7, "blind")
				print("  %s blind %-11s %-6s  %s" % ["caught" if res.err != "" else "MISSED", inj, pname, res.err])
				if res.err != "":
					caught += 1
				else:
					missed += 1
			if pname == "lan":
				continue   # lan never predicts, so a stale checkpoint is never a guess
			var st := _run(seed, setup, ticks, every, delay, pname, ref, "", -1, "stale")
			if st.crossed == 0:
				print("  skip   stale %-6s  no re-run changed a checkpoint's state: the stale guesses were right" % pname)
				continue
			print("  %s stale %-6s  %s" % ["caught" if st.err != "" else "MISSED", pname, st.err])
			if st.err != "":
				caught += 1
			else:
				missed += 1
	if not setup.has("fights"):
		NetDesync.restBlind = true   # the digest without the fighter fields beyond FIGHTER, as it was: the coverage row must find fields that don't move it
		var covB := _coverage(seeds[0], setup)
		NetDesync.restBlind = false
		print("  %s rest-blind digest: %d of %d fighter fields don't move it" % ["caught" if not covB.still.is_empty() else "MISSED", covB.still.size(), covB.n])
		if not covB.still.is_empty():
			caught += 1
		else:
			missed += 1
	NetDesync.marksBlind = true   # the digest without the buildings' marks, as it was: a marks-only divergence must pass it, and the check must say so
	for seed in seeds:
		var refM := _straight(seed, setup, ticks, every, delay)
		for pname in profiles:
			var rm := _run(seed, setup, ticks, every, delay, pname, refM, "building_marks", ticks / 3 + 7, "")
			print("  %s marks-blind digest %-6s  %s" % ["caught" if rm.err != "" else "MISSED", pname, rm.err])
			if rm.err != "":
				caught += 1
			else:
				missed += 1
	NetDesync.marksBlind = false
	NetDesync.fdmgBlind = true   # the digest without the buildings' floor damage, as it was: a floor-only divergence must pass it, and the check must say so
	for seed in seeds:
		var refF := _straight(seed, setup, ticks, every, delay)
		for pname in profiles:
			var rf := _run(seed, setup, ticks, every, delay, pname, refF, "building_fdmg", ticks / 3 + 7, "")
			print("  %s floor-blind digest %-6s  %s" % ["caught" if rf.err != "" else "MISSED", pname, rf.err])
			if rf.err != "":
				caught += 1
			else:
				missed += 1
	NetDesync.fdmgBlind = false
	var none: Array = _events(["no_such_event"]).bad.filter(func(b): return String(b).begins_with("no_such_event "))   # a type with no row must be named
	print("  %s a type the sim's table lacks  %s" % ["caught" if not none.is_empty() else "MISSED", "" if none.is_empty() else none[0]])
	if not none.is_empty():
		caught += 1
	else:
		missed += 1
	_negativeEnd(caught, missed)


## --setup=trial's negative control: the digest without the beam stream, then without the beam in space, as it was. A divergence
## only there must pass it, and the check must say so. Returns [caught, missed].
func _trialNegative(seeds: Array, setup: Dictionary, ticks: int, every: int, delay: int, profiles: Array) -> Array:
	var caught: int = 0
	var missed: int = 0
	for inj in TRIAL_BLIND:
		_trialBlind(inj, true)
		var label: String = TRIAL_BLIND[inj]
		for seed in seeds:
			var refS := _straight(seed, setup, ticks, every, delay)
			var xs: int = int(refS.at.get(inj, -1))
			if xs < 0:
				print("  MISSED %s digest: seed %d has no %s across a checkpoint" % [label, seed, inj])
				missed += 1
				continue
			for pname in profiles:
				var rs := _run(seed, setup, ticks, every, delay, pname, refS, inj, xs, "")
				print("  %s %s digest %-6s  %s" % ["caught" if rs.err != "" else "MISSED", label, pname, rs.err])
				if rs.err != "":
					caught += 1
				else:
					missed += 1
		_trialBlind(inj, false)
	return [caught, missed]


func _negativeEnd(caught: int, missed: int) -> void:
	print("%s  negative control: %d break(s) caught, %d missed" % ["PASS" if missed == 0 and caught > 0 else "FAIL", caught, missed])
	quit(0 if missed == 0 and caught > 0 else 1)


## --ai-timers: P2 is the sim's AI, and each of its timers changes on the tick before a checkpoint.
func _aiTimers(seeds: Array, ticks: int, every: int, delay: int, profiles: Array, negative: bool) -> void:
	aiFlags = {"p1": false, "p2": true}
	var setup: Dictionary = {"v2": [true, true], "horde": false}   # (a one-on-one in every state)
	var x: int = (ticks / 3 / every) * every + every - 1
	NetDesync.aiBlind = negative
	var caught: int = 0
	var missed: int = 0
	for seed in seeds:
		var ref := _straight(seed, setup, ticks, every, delay)
		for pname in profiles:
			if not negative:
				var clean := _run(seed, setup, ticks, every, delay, pname, ref, "", -1, "")
				print("  %s clean         %-6s  checkpoints matched %3d  rollbacks %4d  %s" % ["ok  " if clean.err == "" else "FAIL", pname, clean.matched, clean.rollbacks, clean.err])
				failures += 1 if clean.err != "" else 0
			for inj in AI_INJECT:
				var res := _run(seed, setup, ticks, every, delay, pname, ref, inj, x, "")
				if negative:
					caught += 1 if res.err != "" else 0
					missed += 0 if res.err != "" else 1
					print("  %s blind %-7s %-6s  %s" % ["caught" if res.err != "" else "MISSED", inj, pname, res.err])
				else:
					failures += 0 if res.err == "" and not res.healed else 1
					print("  %s %-13s %-6s  %s" % ["ok  " if res.err == "" and not res.healed else "FAIL", inj, pname, res.err if res.err != "" else res.note])
	if negative:
		print("%s  AI timers negative control: %d break(s) caught, %d missed" % ["PASS" if missed == 0 and caught > 0 else "FAIL", caught, missed])
		quit(0 if missed == 0 and caught > 0 else 1)
		return
	print("%s  AI timers: %d failure(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(0 if failures == 0 else 1)


## --seeds=auto: the first seed from 1 whose straight run has a tick for every trial injection (_nearCheck), one of each event the
## trial needs (NetTrial.missing), and no injection whose change heals by its checkpoint (_heals). Prints the seed, and each seed it
## passed over with why. -1 (and a FAIL line) if none of 1 to SEED_PICK_MAX does.
func _pickSeed(setup: Dictionary, ticks: int, every: int, delay: int) -> int:
	var passed: Array = []
	var t0: int = Time.get_ticks_msec()
	for seed in range(1, SEED_PICK_MAX + 1):
		trialCount = {}
		var ref := _straight(seed, setup, ticks, every, delay)
		var no: Array = NetTrial.missing(trialCount)
		var why: String = "no %s" % ", ".join(no) if not no.is_empty() else ""
		if why == "":
			for inj in TRIAL_INJECT:
				var x: int = int(ref.at.get(inj, -1))
				if x < 0:
					why = "nothing for %s to change" % inj
					break
				if _heals(seed, setup, every, delay, ref, inj, x):
					why = "%s heals by its checkpoint" % inj
					break
		if why == "":
			trialCount = {}
			print("seed pick: seed %d, at %d ticks and a checkpoint every %d, in %.1f s (%s)" % [seed, ticks, every, (Time.get_ticks_msec() - t0) / 1000.0, "the first tried" if passed.is_empty() else "passed over " + "; ".join(passed)])
			return seed
		passed.append("%d: %s" % [seed, why])
	trialCount = {}
	print("FAIL  --seeds=auto: no seed of 1 to %d covers the trial at %d ticks and a checkpoint every %d (%s)" % [SEED_PICK_MAX, ticks, every, "; ".join(passed)])
	return -1


## A straight run with injection inj made after tick x, as the session's perturb makes it: is its state back to the plain straight
## run's (SimHash) at the first checkpoint after? Then the change heals before anything can catch it, and the seed tests nothing there.
func _heals(seed: int, setup: Dictionary, every: int, delay: int, ref: Dictionary, inj: String, x: int) -> bool:
	var c: int = (x / every + 1) * every
	if not ref.full.has(c):
		return false
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, aiFlags, setup)
	var bots: Array = [NetBot.new(seed, 0), NetBot.new(seed, 1)]
	var slots: Array = NetLan.SLOTS2 if setup.has("fights") else [0, 1]
	for t in range(c):
		var ins: Array = []
		ins.resize(4 if setup.has("fights") else 2)
		for k in range(2):
			ins[slots[k]] = SimIntent.unpack(NetSession.NEUTRAL) if t < delay else NetSession.intentOf(bots[k].next(), bots[k].word)
		SimCore.step(S, ins)
		if t == x:
			INJECT[inj].call(S)
		S.out.feed.clear()
		S.out.fx.clear()
	var same: bool = SimHash.stateHash(S).gameplay == ref.full[c]
	SimCore.dispose(S)
	return same


## The straight run: the bots' inputs with no network, the digest at every checkpoint. {digest: tick -> digest, usDigest,
## usFull}.
func _straight(seed: int, setup: Dictionary, ticks: int, every: int, delay: int) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, aiFlags, setup)
	var bots: Array = [NetBot.new(seed, 0), NetBot.new(seed, 1)]
	var slots: Array = NetLan.SLOTS2 if setup.has("fights") else [0, 1]
	var dig: Dictionary = {}
	var full: Dictionary = {}
	var us: int = 0
	var at: Dictionary = {}   # --setup=trial: injection -> its tick (_nearCheck; -1: none found)
	var live: Dictionary = {}   # ... what each injection would change, over the last ticks
	if trialOn:
		for k in TRIAL_INJECT:
			at[k] = -1
	for t in range(ticks + 1):
		if t > 0 and t % every == 0:
			var t0: int = Time.get_ticks_usec()
			dig[t] = NetDesync.digest(S)
			us += Time.get_ticks_usec() - t0
			full[t] = SimHash.stateHash(S).gameplay
		if t == ticks:
			break
		var ins: Array = []
		ins.resize(4 if setup.has("fights") else 2)
		for k in range(2):
			ins[slots[k]] = SimIntent.unpack(NetSession.NEUTRAL) if t < delay else NetSession.intentOf(bots[k].next(), bots[k].word)
		SimCore.step(S, ins)
		if trialOn:
			NetTrial.tally(S, trialCount)
			_nearCheck(S, t, ticks, every, at, live)
		S.out.feed.clear()
		S.out.fx.clear()
	var t1: int = Time.get_ticks_usec()
	SimHash.stateHash(S)
	var usFull: int = Time.get_ticks_usec() - t1
	SimCore.dispose(S)
	return {"digest": dig, "full": full, "usDigest": float(us) / maxf(1.0, float(dig.size())), "usFull": float(usFull), "at": at}


## One loopback run. inj: an INJECT name (peer 1 diverges after tick x) or "". brk: "", "blind" or "stale".
func _run(seed: int, setup: Dictionary, ticks: int, every: int, delay: int, pname: String, ref: Dictionary, inj: String, x: int, brk: String) -> Dictionary:
	var profile: Dictionary = NetLoopback.PROFILES[pname]
	var L := NetLoopback.make(seed, setup, profile, delay, seed, seed * 37 + int(profile.ping) + 3, false, aiFlags)
	var res := {"err": "", "note": "", "matched": 0, "rollbacks": 0, "crossed": 0, "healed": false}
	var info := {"seed": seed, "setup": setup, "ai": aiFlags}
	for k in range(2):
		var sess: NetSession = L.peers[k].session
		sess.checkEvery = every
		sess.matchInfo = info
		if setup.has("fights"):
			sess.slotOf = NetLan.SLOTS2
		sess.chkCompare = brk != "blind"
		sess.chkStale = brk == "stale"
		sess.onCheck = func(b: int, d: String) -> void:
			if inj == "" and brk == "" and res.err == "" and ref.digest.has(b) and d != ref.digest[b]:
				res.err = "peer %d: checkpoint %d's digest differs from the straight run's" % [k, b]
	var at: Dictionary = {}   # the divergent peer's full SimHash at the checkpoint after the injection, from its last run
	var want: int = (x / every + 1) * every
	if inj != "":
		var f: Callable = INJECT[inj] if INJECT.has(inj) else AI_INJECT[inj]
		L.peers[1].session.perturb = func(S_: SimState, t: int) -> void:
			if t == x:
				f.call(S_)
			if t == want - 1:
				at["h"] = SimHash.stateHash(S_).gameplay
	if not L.run(ticks):
		res.err = "did not confirm %d ticks" % ticks
	var s0: NetSession = L.peers[0].session
	var s1: NetSession = L.peers[1].session
	for sess in [s0, s1]:
		res.rollbacks += sess.rollbacks
		res.crossed += sess.chkStaleWrong
	res.matched = mini(s0.checksMatched, s1.checksMatched)
	if res.err == "":
		if inj == "":
			if not s0.desync.is_empty() or not s1.desync.is_empty():
				var dd: Dictionary = s0.desync if not s0.desync.is_empty() else s1.desync
				res.err = "false alarm: desync at checkpoint %d" % dd.tick
			elif brk == "" and res.matched < ticks / every - 3:
				res.err = "only %d checkpoints agreed of %d" % [res.matched, ticks / every]
		else:
			if s0.desync.is_empty() and s1.desync.is_empty() and at.get("h", "") == ref.full.get(want, "-"):
				res.note = "healed: the state equals the straight run's again by checkpoint %d (SimHash), nothing to detect" % want
				res.healed = true
				L.close()
				return res
			res.err = _judge(s0, s1, x, every, inj, seed, pname)
			if res.err == "":
				res.note = "desync at %d (agreed to %d): %s" % [s1.desync.tick, s1.desync.lastAgreed, _lastNote]
	L.close()
	return res


var _lastNote: String = ""


func _judge(s0: NetSession, s1: NetSession, x: int, every: int, inj: String, seed: int, pname: String) -> String:
	var want: int = (x / every + 1) * every
	if s0.desync.is_empty() or s1.desync.is_empty():
		return "divergence missed (peer 0 %s, peer 1 %s)" % ["saw it" if not s0.desync.is_empty() else "did not", "saw it" if not s1.desync.is_empty() else "did not"]
	var a: Dictionary = s0.desync
	var b: Dictionary = s1.desync
	if int(a.tick) != want or int(b.tick) != want:
		return "desync reported at %d and %d, expected %d" % [a.tick, b.tick, want]
	if int(a.lastAgreed) != want - every or int(b.lastAgreed) != want - every:
		return "last agreed %d and %d, expected %d" % [a.lastAgreed, b.lastAgreed, want - every]
	if a.local != b.remote or a.remote != b.local:
		return "the two reports' digests do not cross"
	var r1 := NetDesync.report(s1, s0.desync.snap)
	var r0 := NetDesync.report(s0, s1.desync.snap)
	if not r1.replayRuns or not r0.replayRuns:
		return "a report's replay does not run"
	if r1.vsPeer.is_empty() or r0.vsPeer.is_empty():
		return "the field walk found no difference between the peers"
	if r1.vsReplay.is_empty():
		return "the divergent peer's walk against its replay found nothing"
	if not r0.vsReplay.is_empty():
		return "the clean peer differs from its own replay at %s" % r0.vsReplay[0].path
	if r0.replayDigest != r0.local:
		return "the clean peer's replay digest differs from its checkpoint"
	for r in [r0, r1]:
		var path: String = "%s/seed%d-%s-%s-peer%d.json" % [outDir, seed, inj, pname, r.slot]
		if NetDesync.writeReport(r, path) != OK:
			return "could not write %s" % path
	_lastNote = "first field %s (%s vs %s), %d field(s) listed" % [r1.vsReplay[0].path, r1.vsReplay[0].b, r1.vsReplay[0].a, r1.vsReplay.size()]
	return ""
