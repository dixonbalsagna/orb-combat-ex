class_name NetDesync
extends RefCounted
## Desync detection and reporting (docs/net/rollback.md section 7). Peers exchange a cheap digest of a confirmed state
## every NetSession.checkEvery ticks; a mismatch makes both keep the replay and their snapshot of that tick and write a
## report (writeReport): the tick, both digests, and the first differing fields a field walk finds.
##
## digest(S) is the cheap hash: the fields a divergence reaches first (the clock, the RNG, every fighter's hashed
## fields, the AI's timers and, with switches.rightStick on, the intent's second word, the director's counters, the mood and the pause, each building's and tree's damage, the shots, a field world's line, swing and planet store) and the
## terrain's per-column arrays (deform, water, scorch, rubble, crack, aftermath), through the engine's MD5, which reads
## a packed array as one block. A divergence in a field outside it is caught once it reaches
## one inside, which in this sim is the next tick or two (most state feeds the fighters or the RNG). SimHash.stateHash
## stays the full check (tests, and the replay's checkpoints).
## The digest lives in net/, not the sim: it is a network check. Its MD5 is the engine's (HashingContext), which the
## web build has too. It is not a security hash and needs not be: a peer that lies can lie about anything.
##
## The field walk (firstDiffs) compares two state graphs field by field, in property-list order, and names the paths
## that differ: "S.fighters[1].x", "S.deform[2311]". A peer can walk its own snapshot against the state its replay
## re-simulates (replayState): if they differ, this peer diverged from its own inputs (a sim bug, or memory gone bad);
## if they agree, the other peer or the platform did. Walking one peer's state against the other's needs the other's
## snapshot; the loopback has both (net/tools/desync_check.gd).

const FORMAT: String = "meridian-desync"
const V: int = 1
const TERRAIN: Array = ["deform", "water", "scorch", "rubble", "crack", "aftermath", "aftermathT"]
## SimState fields the walk skips: S.out (output), and worldId, which names the world this process built (a process
## counter, the same on both peers only by chance; not hashed).
const WALK_SKIP: Array = ["out", "worldId"]

static var aiBlind: bool = false   # tests only: the digest leaves out the AI's timers (desync_check's negative control)
static var wordBlind: bool = false # tests only: the digest leaves out the intent's second word (word_check's negative control)
static var restBlind: bool = false    # tests only: the digest leaves out the fighter fields SimHash reads beyond FIGHTER (_fighterRest), as before (desync_check's coverage control)
static var dirIBlind: bool = false    # tests only: the digest leaves out the fighters' director integers, as before they were in it (the controls)
static var fdmgBlind: bool = false    # tests only: the digest leaves out the buildings' floor damage, as before it was in it (desync_check's control)
static var marksBlind: bool = false   # tests only: the digest leaves out the buildings' marks, as before they were in it (desync_check's control)
static var streamBlind: bool = false  # tests only: the digest leaves out the beam stream, as before it was in it (desync_check's trial control)
static var spaceBlind: bool = false   # tests only: the digest leaves out the beam in space's fields, as before they were in it (desync_check's trial control)
static var swingBlind: bool = false   # tests only: the digest leaves out the line, the swing and the store (swing_check's negative control)


## The cheap confirmed-state digest (32 hex digits): every value goes into one PackedFloat64Array, strings into the
## hash as UTF-8, and the engine's MD5 reads the array and the terrain's packed arrays as blocks, so the GDScript cost is
## one append per value. Byte order is little-endian on every platform the game ships on.
static func digest(S: SimState) -> String:
	if S.stage == null:
		return _digest(S)
	var was: int = S.stage.cur   # a match of more than one fight: fight by fight (sim/core/stage.gd), from fight 0, and S holds the fight it held
	SimStage.enter(S, 0)
	var sum: String = _digest(S)
	for i in range(1, S.stage.fights.size()):
		SimStage.enter(S, i)
		sum = (sum + _digest(S)).md5_text()
	SimStage.enter(S, was)
	if S.stage.cross:   # 2v2: the hits on their way from one fight to the other
		sum = (sum + SimCross.digest(S)).md5_text()
	return sum


static func _digest(S: SimState) -> String:
	var v := PackedFloat64Array()
	var md := HashingContext.new()
	md.start(HashingContext.HASH_MD5)
	v.append(S.T); v.append(S.tick); v.append(S.rng.a); v.append(S.waterTick); v.append(S.shotSeq)
	var g := S.game
	v.append(_idx(S.fighters, g.ko)); v.append(g.koT); v.append(g.ts)
	var d := S.dirS
	v.append(d.exN); v.append(d.cool); v.append(d.stop)
	_text(md, d.lastLaunch)
	var m := S.mood
	v.append(m.t); v.append(m.v); v.append(m.band); v.append(m.act); v.append(m.beats); v.append(m.casGiven); v.append(m.lastCombo)
	var p := S.pause
	v.append(p.left); v.append(p.bank); v.append(p.acc); v.append(p.total); v.append(p.count)
	v.append(S.fighters.size())
	var word2: bool = SimInputData.right_stick_on() and not wordBlind   # as SimHash reads it: with the switch off, a digest is what it always was
	for f in S.fighters:
		_fields(v, md, f, SimHash.FIGHTER)
		if not aiBlind:
			var ai = f.ai   # the AI's timers, as SimHash reads them: a slot's AI switched on a tick late differs here first
			if ai == null:
				v.append(-1.0)
			else:
				v.append(ai.t); v.append(ai.atk); v.append(ai.sT); v.append(ai.sOff); v.append(ai.st)
		if word2:
			v.append(SimIntent.pack2(f.input))   # the word nothing may read yet is still in the state: a lost one shows here, not when the director first reads it
		if not restBlind:
			_fighterRest(v, md, S, f)
	v.append(S.buildings.size())
	if S.bound():   # the per-tick fields from the state's arrays, as SimHash reads them: a snapshot's records read the live state's (docs/architecture/packed-structures.md)
		for i in range(S.buildings.size()):
			v.append(S.bHp[i]); v.append(S.bFmask[i]); v.append(S.bPopAlive[i]); v.append(S.bFled[i]); v.append(S.bWear[i]); v.append(float(S.bAlive[i]))
			if S.bMarks[i] != 0 and not marksBlind:   # building memory (World's marks), as SimHash reads it: only where it isn't 0, so a match without marks digests as before
				v.append(float(i)); v.append(float(S.bMarks[i]))
			_fdmg(v, i, S.bFdmg[i])
	else:
		for i in range(S.buildings.size()):
			var b = S.buildings[i]
			v.append(b.hp); v.append(b.fmask); v.append(b.popAlive); v.append(b.fled); v.append(b.wear); v.append(1.0 if b.alive else 0.0)
			if b.marks != 0 and not marksBlind:
				v.append(float(i)); v.append(float(b.marks))
			_fdmg(v, i, b.fdmg)
	v.append(S.trees.size())
	if S.bound():
		for i in range(S.trees.size()):
			v.append(S.tBurn[i]); v.append(float(S.tAlive[i]))
	else:
		for t in S.trees:
			v.append(t.burn); v.append(1.0 if t.alive else 0.0)
	v.append(S.shots.size())
	for s in S.shots:
		v.append(s.x); v.append(s.y); v.append(s.left)
	v.append(S.beams.size()); v.append(S.craters.size()); v.append(S.slides.size())
	if not streamBlind:
		for b in S.beams:
			if b.segOn:   # the beam stream (sim/core/beam_seg.gd): its state and its segments, as SimHash reads them; only on a beam with segments, so a match without them digests as before
				_fields(v, md, b, SimBeamSeg.HASHED)
				v.append(b.seg.size())
				v.append_array(b.seg)
	if not spaceBlind:
		for b in S.beams:
			if b.sv > 0.0:   # the beam in space (Encounter's trial, DirBeamSpace): its front, touch and hold, as SimHash reads them; only on a trial beam, so a match without the trial digests as before
				_fields(v, md, b, SimHash.BEAM_SPACE)
	if S.powerOn:   # one energy model, as SimHash reads it
		v.append(S.powerFlat)
		v.append(S.powerTravel)
		if S.dashOn:   # the dash at any range, as SimHash reads it
			v.append(1.0)
			if S.slipOn:   # the slip's brake, as SimHash reads it
				v.append(1.0)
				for f in S.fighters:
					_fields(v, md, f, SimPower.SLIP_HASHED)
	if S.kickOn:   # the kick and the coin turn, as SimHash reads them
		for f in S.fighters:
			_fields(v, md, f.kik, SimKick.HASHED)
	if S.hordeOn:   # the horde (sim/core/horde.gd), as SimHash reads it: each body's part and its away flag, then the run; only when on, so a match without it digests as before
		for f in S.fighters:
			_fields(v, md, f.hd, SimHorde.HASHED_BODY)
			v.append(1.0 if f.out else 0.0)
		_fields(v, md, S.horde, SimHorde.HASHED_RUN)
		for x in S.horde.mix:
			v.append(float(x))
		for x in S.horde.mark:
			v.append(float(x))
		for x in S.horde.lane:
			v.append(float(x))
	if S.wellOn:   # the gravity well and the draw's arm, as SimHash reads them
		for f in S.fighters:
			_fields(v, md, f.wel, SimWell.HASHED)
		v.append(float(S.wellDraw))
	if S.frame != null and not swingBlind:   # a field world's line, swing and store, as SimHash reads them; poses derive from these, so they aren't here. Any other match digests as before
		_fields(v, md, S.frame, SimState.Frame.HASHED)
		_fields(v, md, S.swing, SimSwing.HASHED)
		v.append(S.storeN); v.append(S.storeHash >> 32); v.append(S.storeHash & 0xFFFFFFFF)
	if not dirIBlind:   # each fighter's director integers (act.dirI: stamps and counters), as SimHash reads them, after their sizes: on the planet a divergence can live only here for hundreds of ticks
		for f in S.fighters:
			v.append(float(f.act.dirI.size()))
	md.update(v.to_byte_array())
	if not dirIBlind:
		for f in S.fighters:
			if f.act.dirI.size() > 0:
				md.update(f.act.dirI.to_byte_array())
	for k in TERRAIN:
		var a = S.get(k)
		var bytes: PackedByteArray = a if a is PackedByteArray else a.to_byte_array()
		if bytes.size() > 0:
			md.update(bytes)
	return md.finish().hex_encode()


## Each fighter's fields SimHash reads beyond FIGHTER, the AI's timers and the second word (sim/core/hash.gd's fighter block), in its order. Where
## SimHash appends a value only while it is set, the digest takes it always: its numbers needn't match any older digest's (PROTO 6). The kick,
## the slip and the director's integers are read further on, as before. desync_check's coverage row changes each of these on a planet state and
## the digest must move.
const FIGHTER_REST: Array = ["launchPower", "wetT", "ctrlT", "skateV", "skateDir", "skateTv", "boon", "brink", "stunTicks", "wallZ", "rally", "rallied", "rallies",
	"rallyCool", "breathWear", "id", "sigReadyT", "limbBreaks", "brinkSetups", "brinkOpen", "brinkEx", "flightHits", "wallIn", "wallSide", "wallTurns", "turnDir", "turnB", "turnV", "hitBits", "hitLaunch"]
const ACT_HASHED: Array = ["v2", "guardSince", "dodgeTick", "dodgeCool", "burstCool", "mode", "assist", "formReady", "burstFired", "breakIn", "flow"]   # as SimHash's fighter block lists them
const RUSH_HASHED: Array = ["off", "end", "arc", "x0", "y0", "dur", "loop", "lr", "lm", "lu", "ls", "px", "py", "pz"]
const STYLE_HASHED: Array = ["bi", "filled", "label", "leaveT", "shiftAt", "runKind", "runLen", "runMax", "sigLanded"]

static func _fighterRest(v: PackedFloat64Array, md: HashingContext, S: SimState, f) -> void:
	_fields(v, md, f, FIGHTER_REST)
	var r = f.rush
	if r == null:
		v.append(-1.0)
	else:
		v.append(float(_idx(S.fighters, r.tgt)) if r.tgt != null else -2.0)
		_fields(v, md, r, RUSH_HASHED)
	v.append(float(_idx(S.fighters, f.launchBy)))
	if f.lastSeen != null:
		_fields(v, md, f.lastSeen, ["x", "y"])
	else:
		v.append(-1.0)
	_fields(v, md, f.input, SimHash.INTENT)   # the intent's first word, as SimHash reads it (its second is read above, with the stick on)
	for ri in range(4):
		v.append(float(f.wear[ri])); v.append(float(f.stage[ri]))
	if f.interior != null:
		_fields(v, md, f.interior, ["b", "dir", "E", "k", "bn", "t", "i"])
	_fields(v, md, f.act, ACT_HASHED)
	if S.brakeOn and f.brk != null:
		_fields(v, md, f.brk, SimBrake.HASHED)
	if S.skidOn and f.skd != null:
		_fields(v, md, f.skd, SimSkid.HASHED)
		_fields(v, md, f.input, SimHash.SKID_INTENT)   # the skid's two signals, as SimHash reads them
		if S.takeOffOn or S.staminaOn:
			_fields(v, md, f.skd, SimSkid.HASHED2)
	if S.staminaOn and not S.fleeOn and f.stm != null:
		_fields(v, md, f.stm, SimFlee.METER)
	if S.fleeOn and f.fle != null:
		_fields(v, md, f.fle, SimFlee.HASHED)
	if S.formsOn and f.form != null:
		_fields(v, md, f.form, SimForms.HASHED)
	if S.flightOn and f.flt != null:
		_fields(v, md, f.flt, SimFlight.HASHED)
	if S.ricOn:
		_fields(v, md, f, SimRicochet.HASHED)
	v.append(float(f.act.queue.size()))
	for rq in f.act.queue:
		for x in rq:
			v.append(float(x))
	v.append(float(f.splashed.size()))
	for x in f.splashed:
		v.append(float(x))
	var st = f.style
	if st != null:
		for arr in [st.cur, st.buckets, st.win, st.total, st.enterT, st.leftAt]:
			v.append(float(arr.size()))
			for x in arr:
				v.append(float(x))
		_fields(v, md, st, STYLE_HASHED)


## A building's floor damage, as SimHash reads it (one value a floor, allocated on the first local hit): its index, the size and the values, only
## where it isn't empty, so a match with none digests as before.
static func _fdmg(v: PackedFloat64Array, i: int, fd: PackedFloat32Array) -> void:
	if fd.is_empty() or fdmgBlind:
		return
	v.append(float(i)); v.append(float(fd.size()))
	for x in fd:
		v.append(x)


static func _fields(v: PackedFloat64Array, md: HashingContext, o: Object, keys: Array) -> void:
	for k in keys:
		var x = o.get(k)
		match typeof(x):
			TYPE_FLOAT, TYPE_INT:
				v.append(x)
			TYPE_BOOL:
				v.append(1.0 if x else 0.0)
			TYPE_STRING:
				_text(md, x)
			TYPE_NIL:
				v.append(-1.0)
			_:
				v.append(-2.0)   # an object or a container: its presence only (the field walk reads it)


static func _text(md: HashingContext, s: String) -> void:
	var b: PackedByteArray = s.to_utf8_buffer()
	b.append(0)   # a terminator, so "ab" + "" and "a" + "b" differ
	md.update(b)


static func _idx(fs: Array, f) -> float:
	return -1.0 if f == null else float(fs.find(f))


## The AI flags of a match whose every slot is a person.
static func _noAi(slots: int) -> Dictionary:
	var d: Dictionary = {}
	for k in range(slots):
		d["p%d" % (k + 1)] = false
	return d


## A replay of a session's confirmed inputs below `upto`, in SimReplay's format (v4), with no checkpoints and no final
## hash: SimReplay.play runs it, and replayState stops it at a tick. info is the match: {seed, setup, ai}.
static func replayOf(sess: NetSession, info: Dictionary, upto: int) -> Dictionary:
	var setup: Dictionary = info.get("setup", {})
	var rp := SimReplay.header(int(info.get("seed", 1)), setup, info.get("ai", _noAi(sess.players)), upto)   # SimReplay's one header (A-NET-05, the B1 review): the build that made it with the rest
	var log: Array = sess.confirmedLog(upto)
	log.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for e in log:
		var entry: Array = [e[0], int(sess.slotOf[int(e[1])]) if not sess.slotOf.is_empty() else e[1]] + SimReplay.split(e[2])   # two fights: the player's starting slot (a trade later on isn't followed here)
		if int(e[3]) != 0:
			entry.append(e[3])   # SimReplay's fifth number: the second word, where it is not 0
		rp.inputs.append(entry)
	rp.toggles = togglesOf(sess.aiFrom, rp.ai, upto, sess.slotOf)
	return rp


## A session's takeovers as a replay's toggles ([tick, slot], toggleAI before that tick, in tick order): the ones below
## `upto`, for slots that did not start as the AI (`ai` is newMatch's flags).
## With two fights (slotOf, the session's map of players to the sim's slots) a toggle names the player's starting slot, as his inputs do.
static func togglesOf(aiFrom: Dictionary, ai: Dictionary, upto: int, slotOf: Array = []) -> Array:
	var out: Array = []
	for k in aiFrom:
		if int(k) < 0 or (not slotOf.is_empty() and int(k) >= slotOf.size()):
			continue
		var slot: int = int(slotOf[int(k)]) if not slotOf.is_empty() else int(k)
		if int(aiFrom[k]) < upto and not bool(ai.get("p%d" % (slot + 1), false)):
			out.append([int(aiFrom[k]), slot])
	out.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	return out


## The state after `ticks` ticks of a replay (the caller disposes it with SimCore.dispose), or null if it does not run
## here (another format or other data).
static func replayState(rp: Dictionary, ticks: int) -> SimState:
	if SimReplay.refusal(rp) != "":   # another format, version, intent schema, build (A-NET-05) or data
		return null
	var S := SimCore.createSim()
	SimCore.newMatch(S, int(rp.seed), rp.ai, rp.get("setup", {}))
	var cur: Array = []
	cur.resize(SimStage.bodies(S).size() if S.stage != null else S.fighters.size())
	var ii: int = 0
	var ti: int = 0
	var toggles: Array = rp.get("toggles", [])
	for t in range(ticks):
		while ti < toggles.size() and int(toggles[ti][0]) == t:   # toggleAI before that tick, as SimReplay.play
			SimCore.toggleAI(S, int(toggles[ti][1]))
			ti += 1
		while ii < rp.inputs.size() and int(rp.inputs[ii][0]) == t:
			var p: int = SimReplay.join(rp.inputs[ii][2], rp.inputs[ii][3])
			var e: Array = rp.inputs[ii]
			cur[int(e[1])] = NetSession.intentOf(p, int(e[4]) if e.size() > 4 else 0) if p >= 0 else null
			ii += 1
		SimCore.step(S, cur)
		S.out.fx.clear()
		S.out.feed.clear()
	return S


## The field walk: up to `limit` paths where two states differ, each {path, a, b} with the values as text. Empty when
## they are the same. It goes breadth first, in property-list order, so an object is named by its shortest path (the
## second fighter is S.fighters[1], not S.fighters[0].launchBy) and the shallowest differences come first. S.out and
## worldId are skipped (WALK_SKIP); shared data definitions are compared by identity.
static func firstDiffs(a: SimState, b: SimState, limit: int = 8) -> Array:
	var found: Array = []
	var seen: Dictionary = {}
	var queue: Array = [[a, b, "S"]]
	seen["%d:%d" % [a.get_instance_id(), b.get_instance_id()]] = true
	var qi: int = 0
	while qi < queue.size() and found.size() < limit:
		var e: Array = queue[qi]
		qi += 1
		var x = e[0]
		var y = e[1]
		var path: String = e[2]
		var kids: Array = []   # [x, y, path] to compare
		match typeof(x):
			TYPE_OBJECT:
				for k in NetSnapshot.props(x):
					if path == "S" and WALK_SKIP.has(k):
						continue
					kids.append([x.get(k), y.get(k), path + "." + k])
			TYPE_ARRAY:
				for i in range(x.size()):
					kids.append([x[i], y[i], "%s[%d]" % [path, i]])
			TYPE_DICTIONARY:
				var ks: Array = x.keys()
				ks.sort()
				for k in ks:
					kids.append([x[k], y[k], "%s[%s]" % [path, str(k)]])
		for c in kids:
			if found.size() >= limit:
				break
			var deeper: bool = _compare(c[0], c[1], c[2], found, limit)
			if not deeper:
				continue
			if typeof(c[0]) == TYPE_OBJECT:
				var key: String = "%d:%d" % [c[0].get_instance_id(), c[1].get_instance_id()]
				if seen.has(key):
					continue
				seen[key] = true
			queue.append(c)
	return found


## Compare two values. Leaves are compared here (a difference goes into found); returns true for a pair of objects or
## containers of the same shape, whose contents the walk visits next.
static func _compare(x, y, path: String, found: Array, limit: int) -> bool:
	var tx: int = typeof(x)
	var ty: int = typeof(y)
	if tx != ty:
		found.append({"path": path, "a": _fmt(x), "b": _fmt(y)})
		return false
	match tx:
		TYPE_OBJECT:
			if x == null or y == null:
				if x != y:
					found.append({"path": path, "a": str(x), "b": str(y)})
				return false
			if x.get_script() != y.get_script():
				found.append({"path": path, "a": str(x.get_script()), "b": str(y.get_script())})
				return false
			if NetSnapshot.shared(x) or NetSnapshot.shared(y):
				# A shared record is not walked into. A generation record (BuildingGen, TreeGen: a FIELDS list) is
				# compared by its values, so the walk sees a building's district or a tree's x; read through the state's
				# own S.bG and S.tG, it is the one the state had (a past snapshot's, not a later copy on write).
				if x != y:
					var fields = x.get_script().get_script_constant_map().get("FIELDS")
					if fields is Array:
						for f in fields:
							if found.size() < limit:
								_compare(x.get(f), y.get(f), path + "." + String(f), found, limit)
				return false
			return true
		TYPE_ARRAY:
			if x.size() != y.size():
				found.append({"path": path + ".size()", "a": str(x.size()), "b": str(y.size())})
				return false
			return true
		TYPE_DICTIONARY:
			var kx: Array = x.keys()
			var ky: Array = y.keys()
			kx.sort()
			ky.sort()
			if kx != ky:
				found.append({"path": path + ".keys()", "a": str(kx), "b": str(ky)})
				return false
			return true
		TYPE_FLOAT, TYPE_INT:
			if not _same(float(x), float(y)):
				found.append({"path": path, "a": _fmt(x), "b": _fmt(y)})
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_BYTE_ARRAY:
			if x.size() != y.size():
				found.append({"path": path + ".size()", "a": str(x.size()), "b": str(y.size())})
				return false
			var bx: PackedByteArray = x if x is PackedByteArray else x.to_byte_array()
			var by: PackedByteArray = y if y is PackedByteArray else y.to_byte_array()
			if bx == by:
				return false
			for i in range(x.size()):
				if not _same(float(x[i]), float(y[i])):
					found.append({"path": "%s[%d]" % [path, i], "a": _fmt(x[i]), "b": _fmt(y[i])})
					if found.size() >= limit:
						break
		_:
			if x != y:
				found.append({"path": path, "a": str(x), "b": str(y)})
	return false


## A value as text; a float whose shortest text does not give back its bits also shows them.
static func _fmt(v) -> String:
	if typeof(v) != TYPE_FLOAT:
		return str(v)
	var t: String = str(v)
	if _same(float(t), v):
		return t
	_bx.resize(8)
	_bx.encode_double(0, v)
	return "%s (bits %08x%08x)" % [t, _bx.decode_u32(4), _bx.decode_u32(0)]


static var _bx := PackedByteArray()
static var _by := PackedByteArray()


## Bit equality (so -0.0 differs from 0.0, as the hash says, and a NaN equals the same NaN).
static func _same(p: float, q: float) -> bool:
	if _bx.size() != 8:
		_bx.resize(8)
		_by.resize(8)
	_bx.encode_double(0, p)
	_by.encode_double(0, q)
	return _bx == _by


## The report for a session's desync (NetSession.desync), as a Dictionary that JSON.stringify writes: the tick, both
## digests, the last tick both agreed on, the replay, and two field walks: this peer's snapshot of the tick against its
## replay's re-simulation ("vsReplay": empty when they agree), and, when the other peer's snapshot of the same tick is to
## hand (the loopback), against that ("vsPeer").
static func report(sess: NetSession, peerSnap: NetSnapshot = null, limit: int = 8) -> Dictionary:
	var d: Dictionary = sess.desync
	if d.is_empty():
		return {}
	var out := {"format": FORMAT, "v": V, "slot": sess.local, "tick": d.tick, "local": d.local, "remote": d.remote,
		"lastAgreed": d.lastAgreed, "frame": d.frame, "replay": d.replay, "vsReplay": [], "vsPeer": [], "replayRuns": false}
	var snap: NetSnapshot = d.snap
	var ref := replayState(d.replay, int(d.tick))
	if ref != null:
		out.replayRuns = true
		out.vsReplay = firstDiffs(ref, snap.root, limit)
		out["replayDigest"] = digest(ref)
		SimCore.dispose(ref)
	if peerSnap != null:
		out.vsPeer = firstDiffs(snap.root, peerSnap.root, limit)
	return out


## Write a report as JSON. Returns the error code (OK is 0).
static func writeReport(rep: Dictionary, path: String) -> int:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(rep, " "))
	f.close()
	return OK
