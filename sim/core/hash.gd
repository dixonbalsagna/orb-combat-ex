class_name SimHash
## Canonical state walk and hash: the twin of hash.js. It emits the same values in the same order, with the same type
## tags, so a GDScript state and a JS state hash identically exactly when they are identical bit for bit.

const MASK: int = 0xFFFFFFFF
const FIGHTER: Array = ["name", "role", "col", "aura", "hair", "care", "dmgMul", "spd", "maxhp", "sigName", "hp", "x", "y", "vx", "vy", "face", "ki", "power", "tier", "stance", "state", "stateT",
	"hidden", "hideT", "hiddenFor", "menace", "anguish", "ambush", "rot", "spin", "bounces", "lastAtkT", "hurtT", "keys", "beamCharge", "wet", "ambushUntil", "dPrev",
	"menaceSeen", "menaceQuiet", "hasAnguish", "hasMenace", "launchT", "slide", "slideX0", "slideD", "slideE", "slideDmg", "slideAcc", "slideEvt", "launchSpecial", "launchTier", "hopped", "aimB", "aimX0", "aimZ0", "aimZ1", "aimD", "chainEvt", "z", "zT", "zWay", "jContacts", "jT", "jV0", "tumbleT", "contactT", "launchN", "jLips", "lastStandUsed", "lastStandLeft", "embedT", "embedCool", "slideFeet",
	"canHide", "lockBackT", "exT", "dropT", "breathT", "heldMx", "heldMy"]
## Intent v2 (I1): the v2 fields in the record's order, then today's dash, charge and stance until I3, then the agency fields.
const INTENT: Array = ["mx", "my", "guard", "guardPress", "dodge", "sprint", "power", "powerPress", "powerTap", "mode", "light", "heavy", "sig", "upgrade", "special", "context", "transform", "dash", "charge", "stance", "lightHeld", "heavyHeld", "taunt", "waited", "stanceMask", "contextHeld", "sigHeld"]
const SKID_INTENT: Array = ["brakeHeld", "brakeLetGo"]   # read only while S.skidOn (the skid's two signals)
const BUILDING: Array = ["x", "w", "h", "maxhp", "hp", "alive", "kind", "pop", "seed", "popAlive", "z", "d", "row", "fled", "floors", "fmask", "wear", "district", "shape", "landmark"]
const SHOT: Array = ["id", "owner", "kind", "mode", "x", "y", "z", "vx", "vy", "tgt", "left", "total", "x0", "y0", "px", "py", "power", "dmg", "group", "deflected", "fresh", "dead", "passed", "ax", "ay", "arc", "lastB", "wild", "safe", "safeT", "arm", "fuse", "ground"]
const TREE: Array = ["x", "h", "alive", "burn"]
const BEAM: Array = ["ox", "oy", "ux", "uy", "len", "p", "t", "life", "w", "variant", "col", "pw", "struck", "sf", "cap", "levelled", "oz", "zs"]
## The beam in space (Encounter's trial, DirBeamSpace): its front, its touch and its hold, hashed only on a trial beam (sv > 0).
const BEAM_SPACE: Array = ["sv", "hw", "stage", "touched", "dealt", "whole", "holdT", "hitAny", "passed", "clashing", "off", "reachS"]
const SLIDE: Array = ["x0", "x1", "hw", "depth", "energy", "t", "owner", "surface", "pop", "z0", "z1"]
const CRATER: Array = ["x", "y", "r", "depth", "rim", "energy", "cause", "owner", "t", "skid", "sdepth", "special"]
const PART: Array = ["type", "x", "y", "vx", "vy", "life", "age", "grav", "drag", "size", "col", "r", "gr", "face"]
const FLOAT: Array = ["x", "y", "txt", "t", "col"]


## Two 32-bit lanes over the raw IEEE-754 bits of every value (hash.js Hasher). Lanes are kept unsigned.
class Hasher:
	var a: int = 0x811c9dc5
	var b: int = 0x9e3779b9
	var _buf := PackedByteArray()

	func _init() -> void:
		_buf.resize(8)

	func u(w: int) -> void:
		a = SimRng.imul((a ^ w) & MASK, 16777619)
		var x: int = SimRng.imul(((b ^ w) + 0x7f4a7c15) & MASK, 0x85ebca6b)
		b = (x ^ (x >> 13)) & MASK

	func num(x: float) -> void:
		_buf.encode_double(0, x)
		u(_buf.decode_u32(0))
		u(_buf.decode_u32(4))

	func text(s: String) -> void:
		for i in range(s.length()):
			u(s.unicode_at(i))   # the sim's strings are all in the BMP, where code points are UTF-16 units
		u(0xff)

	func hex() -> String:
		return "%08x%08x" % [a, b]


static func _idx(fs: Array, f) -> float:
	return -1.0 if f == null else float(fs.find(f))


static func _obj(out: Array, o, fields: Array) -> void:
	if o == null:
		out.append(null)
		return
	for k in fields:
		out.append(o.get(k))


static func _args(out: Array, v) -> void:
	if v is Array:   # a beam struggle's beat carries its presses as lists: the count, then each
		out.append(float(v.size()))
		for x in v:
			_args(out, x)
		return
	if not (v is Dictionary):
		out.append(v)
		return
	var keys: Array = v.keys()
	keys.sort()
	out.append(float(keys.size()))
	for k in keys:
		out.append(k)
		_args(out, v[k])


## hash.js collect() for the GDScript state. lane is "gameplay" (the sim S) or "presentation" (the cosmetic view V).
static func collect(S: SimState, lane: String, beatDetail: bool = true, V: SimFxView = null) -> Array:
	var out: Array = []
	var fs: Array = S.fighters
	if lane == "presentation":
		out.append(V.shake if V != null else 0.0)
		_obj(out, V.banner if V != null else null, ["text", "col", "t", "dur"])
		var floats: Array = V.floats if V != null else []
		var parts: Array = V.parts if V != null else []
		out.append(float(floats.size()))
		for f in floats:
			_obj(out, f, FLOAT)
		out.append(float(parts.size()))
		for p in parts:
			_obj(out, p, PART)
		return out
	out.append(S.T)
	out.append(float(S.tick))
	out.append(float(S.rng.state_i32()))
	var word2: bool = SimInputData.right_stick_on()   # the intent's second word: read only with switches.rightStick on, so a match without it hashes as before
	var g := S.game
	out.append(_idx(fs, g.ko))
	_obj(out, g, ["koT", "ts", "seed", "timeCap"])
	_obj(out, S.mood, ["t", "sec", "v", "band", "cand", "candT", "act", "beats", "onceMask", "cause", "aggression", "crowd", "casGiven", "lastCombo", "breaks"])
	_obj(out, S.pause, ["left", "kind", "version", "actor", "bank", "acc", "sinceEnd", "seen", "total", "count"])   # Q10
	out.append(S.depthOn)   # fight lanes (L0)
	if S.wallsOn:   # ADR 0015, buildings collide: only when on, so a match with it off hashes as before
		out.append(true)
	if S.wayOverOn:   # the turn up a wall: only when on
		out.append(3.0)
	if S.meetOn:   # the projectile meeting: only when on
		out.append(2.0)
	if S.powerOn:   # one energy model (on in the data since sprint A1): only when on, so a match with it off hashes as before
		out.append(S.powerFlat)
		out.append(S.powerTravel)
		if S.dashOn:   # the dash at any range: only when on, so a match without it hashes as before
			out.append(1.0)
			if S.slipOn:   # the slip's brake: only when on
				out.append(1.0)
	if S.cata != null:   # the catastrophe's state: only once a blast cloud set it, so a match without one hashes as before
		_obj(out, S.cata, ["ash", "ashFrom", "ashTo", "ashLeft"])
	if S.hs != null:   # the freeze budget (hit-stop by weight, or the budget on any table): only when on, so a match without it hashes as before
		_obj(out, S.hs, ["i", "n", "sum"])
		for v in S.hs.sec:
			out.append(float(v))
	_obj(out, S.intro, ["left", "t", "landed", "scenario", "first", "gap", "picks", "clock", "dug"])   # the intro phase
	if S.startAir > 0.0:   # a start in the air, which the entrance's ticks read: only then, so every other match hashes as before
		out.append(S.startAir)
	if g.clash != null:
		out.append(_idx(fs, g.clash.A))
		out.append(_idx(fs, g.clash.D))
		_obj(out, g.clash, ["t0", "dur", "aw"])
		if float(g.clash.mid) >= 0.0:
			_obj(out, g.clash, ["mid"])   # a beam struggle's meeting point (a clash with no struggle hashes as before)
	else:
		out.append(null)
	var d := S.dirS
	_obj(out, d, ["cool", "stop", "lastLaunch", "sinceBrunt", "lastBrunt"])
	out.append(d.lastLaunch2)
	out.append(float(d.exN))
	out.append(float(d.biomeT.size())); for v in d.biomeT: out.append(v)   # location variety
	out.append(float(d.craterT.size())); for v in d.craterT: out.append(v)   # Encounter's slice (a) (granted line)
	var ex = d.ex
	if ex != null:
		out.append(_idx(fs, ex.A))
		out.append(_idx(fs, ex.D))
		_obj(out, ex, ["kind", "t", "combo", "tag", "windowStart", "cancel", "sA", "sD", "loser", "z"])
		out.append(float(ex.n))
		out.append(ex.tpl); out.append(ex.branch)
		out.append(float(ex.cripR)); out.append(float(ex.cripA)); out.append(float(ex.cripV)); out.append(float(ex.startBattered)); out.append(float(ex.startBrink))
		_obj(out, ex.ext, ["start", "until"])
		out.append(float(ex.beats.size()))
		for b in ex.beats:
			_obj(out, b, ["t", "done"])
			if beatDetail:
				out.append(b.op)
				_args(out, b.args)
	else:
		out.append(null)
	for f in fs:
		_obj(out, f, FIGHTER)
		if float(f.launchPower) != 1.0:
			out.append(f.launchPower)   # a launcher's power, hashed only while a launch carries one
		if int(f.wetT) != 0:
			out.append(f.wetT)   # World's surfacing rule: hashed only while a body is under
		if int(f.ctrlT) != -1:
			out.append(f.ctrlT)   # World's skate (ruling 12): hashed only while a skid carries a control tick or a skate runs
		if float(f.skateV) > 0.0:
			out.append(f.skateV)
			out.append(f.skateDir)
			out.append(f.skateTv)
		if f.boon != "":
			out.append(f.boon)   # the run's rare boon, only when the setup names one
		var r = f.rush
		if r != null and r.over:   # only when set, so a match without the switch hashes as before
			out.append("over")
		if r == null:
			out.append(null)
		elif r.tgt != null:
			out.append("tgt"); out.append(_idx(fs, r.tgt)); out.append(r.off); out.append(r.end)
			out.append(r.arc); out.append(r.x0); out.append(r.y0); out.append(r.dur)
			if S.frame != null:
				out.append(r.ly)   # the rush's own height: read only on a field world (rush-drop-cap)
			if r.loop != 0:   # a loop round its target (SimFighter.loopRush; none in a match that doesn't ask for one)
				out.append(float(r.loop)); out.append(r.lr); out.append(r.lm); out.append(r.lu); out.append(r.ls)
		else:
			out.append("pt"); out.append(r.px); out.append(r.py); out.append(r.end); out.append(r.pz)
			out.append(r.arc); out.append(r.x0); out.append(r.y0); out.append(r.dur)
			if S.frame != null:
				out.append(r.ly)
			if S.meetOn and not S.wallsOn:   # read only there (sim/director/walls.gd): a send meets buildings, a fighter's own move doesn't
				out.append(1.0 if r.send else 0.0)
		out.append(_idx(fs, f.launchBy))
		_obj(out, f.ai, ["t", "atk", "sT", "sOff", "st"])
		_obj(out, f.lastSeen, ["x", "y"])
		_obj(out, f.input, INTENT)
		if word2:
			out.append(float(SimIntent.pack2(f.input)))
		for ri in range(4):
			out.append(float(f.wear[ri]))
		for ri in range(4):
			out.append(float(f.stage[ri]))
		out.append(f.brink)
		out.append(float(f.stunTicks))
		if f.wallZ != 0:
			out.append(float(f.wallZ))   # World: the wall's depth hold (only with brunt.json wallDepthHold on, so a match without it hashes as before)
		if f.wallIn != 0:   # the way out of a building (SimFighter.wayOut): only while he is inside one, with the walls on
			out.append(float(f.wallIn)); out.append(float(f.wallSide)); out.append(float(f.wallTurns))
		if f.turnDir != 0:   # the turn up a wall (SimFighter.wallTurn): only while one runs
			out.append(float(f.turnDir)); out.append(float(f.turnB)); out.append(f.turnV)
		out.append(f.rally); out.append(float(f.rallied)); out.append(float(f.rallies)); out.append(float(f.rallyCool))
		out.append(float(f.breathWear)); out.append(f.id)
		out.append(f.sigReadyT)
		out.append(float(f.limbBreaks))
		out.append(float(f.brinkSetups)); out.append(f.brinkOpen); out.append(float(f.brinkEx))
		out.append(float(f.flightHits))
		if f.interior != null:   # World's chain inside a tower (world/interior.gd): only while it runs, so a match without it hashes as before
			_obj(out, f.interior, ["b", "dir", "E", "k", "bn", "t", "i"])
		var act = f.act
		_obj(out, act, ["v2", "guardSince", "dodgeTick", "dodgeCool", "burstCool", "mode", "assist", "formReady", "burstFired", "breakIn", "flow"])
		if S.brakeOn:   # the air brake: only when on, so a match without it hashes as before
			_obj(out, f.brk, SimBrake.HASHED)
		if S.skidOn:   # the skid's ways out: only when on, so a match without them hashes as before
			_obj(out, f.skd, SimSkid.HASHED)
			_obj(out, f.input, SKID_INTENT)
			if S.takeOffOn or S.staminaOn:   # its step 2: only when a part of it is on, so step 1 hashes as before
				_obj(out, f.skd, SimSkid.HASHED2)
		if S.fleeOn:   # the flee rules and the wind: only when on, so a match without them hashes as before
			_obj(out, f.fle, SimFlee.HASHED)
		if S.staminaOn and not S.fleeOn:   # the skid's own stamina meter: only when it is the one in use
			_obj(out, f.stm, SimFlee.METER)
		if S.hordeOn:   # the horde: only when on, so a match without it hashes as before
			_obj(out, f.hd, SimHorde.HASHED_BODY)
			out.append(1.0 if f.out else 0.0)
			if S.jugOn:   # the pack's juggle: only when on
				if f.jug != null:
					_obj(out, f.jug, SimJuggle.HASHED)
				else:
					out.append(-1.0)
		if S.pairOn:   # held pairs: only when on
			if f.pr != null:
				_obj(out, f.pr, SimPair.HASHED)
			else:
				out.append(-1.0)
		if S.bodyHitOn:   # bodies hit bodies: only when on
			out.append(float(f.hitBits))
			out.append(float(f.hitLaunch))
		if S.meetOn:   # the projectile meeting: only when on, so a match with it off hashes as before
			out.append(float(f.meetRun))
			if f.meetB >= 0:   # a face held (one contact is one meeting)
				out.append(float(f.meetB))
				out.append(float(f.meetFace))
			if f.jug != null:
				out.append(float(f.jug.hold))
				for v in f.jug.passed:
					out.append(float(v))
		if S.kickOn:   # the kick: only when on, so a match without it hashes as before
			_obj(out, f.kik, SimKick.HASHED)
			out.append(S.kickInstant); out.append(float(S.kickClimb))
		if S.wellOn:   # the gravity well: only when on, so a match without it hashes as before
			_obj(out, f.wel, SimWell.HASHED)
			out.append(float(S.wellDraw))
		if S.formsOn:   # forms: only when on, so a match without them hashes as before
			_obj(out, f.form, SimForms.HASHED)
		if S.flightOn:   # the launch's curve: only when on
			_obj(out, f.flt, SimFlight.HASHED)
		if S.ricOn:   # the ricochet's row: only when on
			_obj(out, f, SimRicochet.HASHED)
		if S.slipOn:   # the slip's brake: only when on
			_obj(out, f, SimPower.SLIP_HASHED)
		out.append(float(act.dirI.size())); for v in act.dirI: out.append(float(v))   # the director's per-fighter integers
		out.append(float(act.queue.size()))
		for rq in act.queue:
			for x in rq:
				out.append(float(x))
		out.append(float(f.splashed.size()))
		for v in f.splashed:
			out.append(float(v))
		var st = f.style
		if st != null:
			for arr in [st.cur, st.buckets, st.win, st.total, st.enterT, st.leftAt]:
				for x in arr:
					out.append(float(x))
			_obj(out, st, ["bi", "filled", "label", "leaveT", "shiftAt", "runKind", "runLen", "runMax", "sigLanded"])
	if S.hordeOn:   # the horde's run: only when on
		if S.hordePlaces != SimHorde.PLACES:
			out.append(float(S.hordePlaces))
		_obj(out, S.horde, SimHorde.HASHED_RUN)
		if SimHorde.hostWaves():
			out.append(float(S.horde.count))   # the host's wave count, only while play.hostWaves is on
		if S.jugOn:
			out.append(1.0)   # the juggle's switch, only when on
		for v in S.horde.mix: out.append(float(v))
		for v in S.horde.mark: out.append(float(v))
		for v in S.horde.lane: out.append(float(v))
	_obj(out, S.world, ["pop0", "mass0", "massLost", "casualties", "structuresLost", "craters", "slides", "evacuated", "cbSec", "cbSum", "maxTier", "evtKind", "evtLeft", "evtToken", "evtDead", "evtEvac", "tokenSeq", "heavyX", "heavyT", "stateT"])
	# present and peopleLeft are set at the stage's start and never change mid-match
	if S.world.farMask != 0:
		out.append(float(S.world.farMask & 0xFFFFFFFF))   # the far places posed (World's plans.farPeople), only when any is: two words, since one float keeps 53 bits
		out.append(float(S.world.farMask >> 32))
	if S.world.present != S.world.pop0:
		out.append(S.world.present)   # a stage's people present, only when it differs from the arena's (a versus hash is as it was)
	if S.world.peopleLeft >= 0.0:
		out.append(S.world.peopleLeft)
	for v in S.world.cbBuckets:
		out.append(v)
	out.append(float(S.buildings.size()))
	var freePop: float = 0.0   # the people in those: World's far places wake and lose them with nothing else touched
	if S.bFirst > 0:
		out.append(float(S.bFirst))
	var bound: bool = S.bound()   # the per-tick fields from the state's arrays (a snapshot's records read the live state's), in the same order
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if i >= S.bFirst and S.bFirst > 0:
			if bound and pristine(S, i):
				freePop += S.bPopAlive[i]
				continue   # a free building nothing has touched is its plan's, and the plan is in the match key. 3,800 of them were 7 times the hash
			out.append(float(i))
		if bound:
			for k in BUILDING:
				match k:
					"hp": out.append(S.bHp[i])
					"alive": out.append(S.bAlive[i] != 0)
					"popAlive": out.append(S.bPopAlive[i])
					"fled": out.append(S.bFled[i])
					"fmask": out.append(S.bFmask[i])
					"wear": out.append(S.bWear[i])
					_: out.append(S.bG[i].get(k))   # the generation fields from the state's own record (a past snapshot's, not a later copy on write: the calm turn renumbers districts)
		else:
			_obj(out, b, BUILDING)
		var fd: PackedFloat32Array = S.bFdmg[i] if bound else b.fdmg
		out.append(float(fd.size()))   # floor damage: empty for a building never hit locally
		for v in fd:
			out.append(v)
		var mk: int = S.bMarks[i] if bound else b.marks
		if mk != 0:
			out.append(float(mk))   # World: repeats escalate (only with brunt.json repeatMarks above 0)
		var tk: float = S.bTaken[i] if bound else b.taken
		if tk != 0.0:
			out.append(tk)   # the projectile meeting: what it has absorbed (only ever set with the meet on)
	if S.bFirst > 0:
		out.append(freePop)
	out.append(1.0 if S.contactOn else 0.0)   # World's ground contact (G2)
	if S.epoch != null:   # World's calm-moment turn: only a match that can turn hashes it, so a match without it hashes as before. The count, the last turn's time, the drift, whether a turn is decided
		out.append(float(S.epoch.n)); out.append(S.epoch.lastT); out.append(S.epoch.drift)   # (and its bearing and pivot column), and the hash of the ring's slice: the world the match is on
		out.append(1.0 if S.epoch.next != null else 0.0)
		if S.epoch.next != null:
			out.append(S.epoch.next.bearing); out.append(float(S.epoch.next.pc)); out.append(float(WorldEpoch.warmAngles(S).size()))   # and how many of its rings are read: when a swap may happen
			out.append(float(S.epoch.next.k)); out.append(S.epoch.next.fb)   # and how it is warmed (the columns a tick, the second ring's bearing)
		out.append(float(S.epoch.sh))
	if S.frame != null:   # a field world's line and swing (sim/core/swing.gd): only on one, so any other match hashes as before. Poses aren't here: they derive from the frame and the plan
		_obj(out, S.frame, SimState.Frame.HASHED)
		_obj(out, S.swing, SimSwing.HASHED)
		if S.wallsOn:
			out.append(S.swing.nextMin)   # the walls' cut for a waiting swing: only with them on
		if not S.swing.capWho.is_empty():   # a turn that holds players to a ground speed: only while one does, so every other match hashes as before
			out.append(S.swing.capSpeed)
			out.append(float(S.swing.capWho.size()))
			for k in S.swing.capWho:
				out.append(k)
		out.append(float(S.storeN)); out.append(float(S.storeHash >> 32)); out.append(float(S.storeHash & 0xFFFFFFFF))   # World's planet store: its length and running hash (two lanes: a float64 holds neither whole)
	out.append(float(S.trees.size()))
	for i in range(S.trees.size()):
		var t = S.trees[i]
		if bound:
			out.append(S.tG[i].x); out.append(S.tG[i].h); out.append(S.tAlive[i] != 0); out.append(S.tBurn[i])   # TREE's order; x and h from the state's own generation record
		else:
			_obj(out, t, TREE)
	out.append(float(S.shotSeq)); out.append(float(S.shots.size()))   # shots in flight (sim/core/shots.gd)
	for sh in S.shots:
		_obj(out, sh, SHOT)
		if sh.inT >= 0:   # 2v2: a shot from outside (none in any other match)
			out.append(sh.from)
			out.append(float(sh.inT))
	out.append(float(S.beams.size()))
	for b in S.beams:
		out.append(_idx(fs, b.A))
		_obj(out, b, BEAM)
		if b.segOn:   # the beam stream (sim/core/beam_seg.gd): only on a beam with segments, so a match without them hashes as before
			_obj(out, b, SimBeamSeg.HASHED)
			out.append(float(b.seg.size()))
			for v in b.seg:
				out.append(v)
			out.append(float(b.segCell.size()))   # stream-carve: the places it has carved (cell, segment) in the order carved, then its spent segments carving on
			for key in b.segCell:
				out.append(float(key))
				out.append(float(b.segCell[key]))
			out.append(float(b.segThru.size()))
			for v in b.segThru:
				out.append(v)
		if b.cross != 0 or b.first != "" or b.stopAt >= 0.0:   # 2v2: the other fight's bodies it has met (none in any other match)
			out.append(float(b.cross))
			out.append(b.first)
			out.append(b.stopAt)
		if b.sv > 0.0:   # the beam in space: only on a trial beam, so a match without the trial hashes as before
			_obj(out, b, BEAM_SPACE)
		if b.touchX >= 0.0:   # beam_reach: only with the switch on
			out.append(b.touchX)
			out.append(b.touchZ)
	for i in range(S.deform.size()):
		out.append(S.deform[i])
	if S.depthOn:   # T: the depth rows (their non-zero columns), only when depth is on, so a match without depth hashes as before
		for arrs in [S.deformZ, S.rubbleZ]:
			for k in range(arrs.size()):
				var row: PackedFloat32Array = arrs[k]
				var nzr: Array = []
				for i in range(row.size()):
					if row[i] != 0.0:
						nzr.append(i)
				out.append(float(nzr.size()))
				for i in nzr:
					out.append(float(i)); out.append(row[i])
		# D1: the depth step's own state, only when depth is on: each fighter's two velocities in depth and his rush's
		# offset, then the director's line, carry, wait and sidestep
		for f in fs:
			out.append(f.vz); out.append(f.vzX); out.append(f.rush.offZ if f.rush != null else 0.0)
		_obj(out, d, ["lineSin", "lineSide", "carryZ", "homeWait", "sideT", "sideWay"])
	# Water and scorch: only the non-zero columns, as (index, value) pairs, so the vectors stay small.
	var nz: Array = []
	for i in range(S.water.size()):
		if S.water[i] != 0.0:
			nz.append(i)
	out.append(float(nz.size()))
	for i in nz:
		out.append(float(i)); out.append(S.water[i])
	nz = []
	for i in range(S.scorch.size()):
		if S.scorch[i] != 0.0:
			nz.append(i)
	out.append(float(nz.size()))
	for i in nz:
		out.append(float(i)); out.append(S.scorch[i])
	nz = []
	for i in range(S.crack.size()):
		if S.crack[i] != 0.0:
			nz.append(i)
	out.append(float(nz.size()))
	for i in nz:
		out.append(float(i)); out.append(S.crack[i])
	for arr in [S.rubble, S.world.lotAcc]:
		nz = []
		for i in range(arr.size()):
			if arr[i] != 0.0:
				nz.append(i)
		out.append(float(nz.size()))
		for i in nz:
			out.append(float(i)); out.append(arr[i])
	out.append(float(S.slides.size()))
	for c in S.slides:
		_obj(out, c, SLIDE)
	out.append(S.waterTick)
	out.append(float(S.craters.size()))
	for c in S.craters:
		_obj(out, c, CRATER)
	out.append(float(S.waterWin.size()))
	for w in S.waterWin:
		for v in w:
			out.append(float(v))
	if S.aftermath.size() > 0:   # a beam's aftermath (world/after.gd), only with the switch on: the non-zero columns as (column, kind, expiry), then the jobs; two zeros when nothing is set
		nz = []
		for i in range(S.aftermath.size()):
			if S.aftermath[i] != 0 or S.aftermathT[i] != 0:
				nz.append(i)
		out.append(float(nz.size()))
		for i in nz:
			out.append(float(i)); out.append(float(S.aftermath[i])); out.append(float(S.aftermathT[i]))
		out.append(float(S.aftermathJobs.size()))
		for w in S.aftermathJobs:
			out.append(float(w.size()))
			for v in w:
				out.append(float(v))
	return out


## hash.js hashValues(): tag every value by type, numbers by their float64 bits.
static func hashValues(vals: Array) -> String:
	var h := Hasher.new()
	for v in vals:
		match typeof(v):
			TYPE_FLOAT:
				h.u(1); h.num(v)
			TYPE_INT:
				h.u(1); h.num(float(v))
			TYPE_STRING:
				h.u(2); h.text(v)
			TYPE_BOOL:
				h.u(4 if v else 3)
			TYPE_NIL:
				h.u(5)
			_:
				push_error("hashValues: unexpected value type %d" % typeof(v))
	return h.hex()


## hash.js stateHash(S): the sim state.
## A building as it was laid, by the fields that change in a match, but for its people: the hash adds those up.
static func pristine(S: SimState, i: int) -> bool:
	var g = S.bG[i]
	return S.bHp[i] == g.maxhp and S.bAlive[i] != 0 and S.bFmask[i] == (1 << int(g.floors)) - 1 and S.bWear[i] == 0 and S.bTaken[i] == 0.0 and S.bFled[i] == 0.0 and S.bMarks[i] == 0 and S.bFdmg[i].is_empty()


static func stateHash(S: SimState) -> Dictionary:
	if S.stage != null:
		return {"gameplay": hashValues(SimStage.collect(S))}
	return {"gameplay": hashValues(collect(S, "gameplay"))}


## hash.js viewHash(S, V): a cosmetic view.
static func viewHash(S: SimState, V: SimFxView) -> String:
	return hashValues(collect(S, "presentation", true, V))


## hash.js FX_FIELDS and hashFx: fold fx events into a Hasher, fields in the canonical order of their type.
const FX_FIELDS: Dictionary = {
	"spark": ["x", "y", "n", "col", "spd", "z"], "ring": ["x", "y", "gr", "col", "life", "r0", "z"], "debris": ["x", "y", "n", "col", "spd", "z"],
	"dust": ["x", "y", "n", "col", "z"], "splash": ["x", "y", "n", "z"], "fire": ["x", "y", "n", "z"], "after": ["x", "y", "life", "col", "face", "z"],
	"charge": ["x", "y", "col", "ground", "z"], "beamSplash": ["x", "z"], "damage": ["x", "y", "amount", "col", "attacker", "victim", "region", "kind", "number", "z", "mode", "weight"], "banner": ["text", "col", "dur"],
	"crater": ["x", "y", "r", "depth", "energy", "cause", "rim", "skid", "owner", "special"], "crater_refused": ["x", "y", "z", "r", "depth", "energy", "cause"], "scorch": ["x", "y", "w", "power", "variant", "owner", "z"],
	"slide": ["x", "x1", "w", "depth", "energy", "variant", "owner", "pop", "z", "z1"], "slide_dust": ["x", "y", "spd", "w", "variant", "n", "z"], "skim": ["x", "y", "spd", "n", "z"], "evacuate": ["b", "x", "n", "cx", "reason", "owner", "dest", "floor"], "launch_depth": ["x", "y", "x1", "y1", "z", "b", "dur", "n", "owner", "victim"], "chain_link": ["from", "to", "x", "y", "z", "x1", "y1", "z1", "dur", "link", "owner", "victim"], "floor_hit": ["b", "floor", "n", "outcome", "ratio", "x", "y", "z", "ux", "uy", "kind", "owner", "victim"], "building_stage": ["b", "from", "to", "x", "y", "z", "w", "h", "kind", "cx", "owner", "n"], "lodge": ["actor", "b", "x", "y", "z", "hold", "n", "owner", "victim"], "floors_fall": ["b", "from", "to", "n", "x", "z", "w"], "building_fall": ["b", "x", "y", "w", "depth", "mode", "delay", "cx", "rubble", "n", "landmark"], "collateral_state": ["room", "budget", "left", "over"],
	"shake": ["k", "x", "z"], "tick": ["dt", "frozen"],
	"region_stage": ["actor", "region", "stage"], "rally": ["actor", "region", "kind"], "limb_break": ["actor", "victim", "region"], "region_broken": ["actor", "region"], "brink_enter": ["actor"], "brink_exit": ["actor"], "brink_open": ["actor", "target", "kind", "text"], "brink_close": ["actor", "kind"],
	"mood_band": ["kind", "amount", "n"], "act_change": ["n", "kind"], "style_label": ["actor", "kind", "text"], "crowd_state": ["kind"], "building_hit": ["actor", "x", "n", "b", "y", "z", "amount", "ratio", "outcome", "link", "spd", "keep", "ux", "uy", "kind", "w", "h", "owner", "victim"],
	"kick": ["actor", "x", "y", "amount"], "coin_plant": ["actor", "x", "y"],
	"tier_up": ["actor", "tier", "onGround"], "transform_ready": ["actor", "tier", "source"], "ricochet": ["actor", "kind", "text", "x", "y", "ux", "uy", "amount", "n"], "blast_cloud": ["actor", "x", "y", "amount", "n"], "flight": ["actor", "text", "kind", "amount", "n", "t"], "air_brake": ["actor", "text", "kind", "amount", "ux", "uy"], "skid": ["actor", "text", "kind", "amount", "ux", "x", "y", "z", "n", "dur"], "form_hold": ["actor", "n", "dur", "amount"], "form_release": ["actor", "n", "amount", "dur", "k", "tier"], "form_step": ["actor", "k", "kind", "tier", "amount", "text", "source"], "transform": ["actor", "tier", "source", "dur", "version", "gather"], "beam_outcome": ["actor", "target", "kind"], "pause_start": ["kind", "actor", "version", "dur"], "pause_end": ["kind"], "knockback": ["victim", "attacker", "kind", "amount", "dur", "n", "x", "y", "z"], "exchange_end": ["actor", "kind"], "flow": ["actor", "n"],
	"embed": ["actor", "x", "y", "z", "depth", "r", "energy", "dur", "n"], "shot_fire": ["actor", "kind", "id", "x", "y", "z", "target", "spd", "amount", "link", "ux", "uy"], "shot_hit": ["actor", "victim", "kind", "id", "x", "y", "z", "amount", "outcome", "link"],
	"shot_clash": ["id", "b", "x", "y", "z", "amount"], "shot_deflect": ["id", "actor", "kind", "x", "y", "z", "x1", "y1", "dur"], "mine_trip": ["id", "actor", "kind", "x", "y", "z", "dur"], "shot_end": ["id", "kind", "x", "y", "z", "cause"], "last_stand_ready": ["actor", "dur"], "last_stand_end": ["actor", "kind"], "intro_start": ["dur", "delay", "kind", "actor", "n", "text"], "intro_beat": ["actor", "kind", "dur"], "intro_line": ["actor", "kind", "variant", "stance", "angle", "event", "p"], "intro_gesture": ["actor", "kind", "text"], "entrance_fall": ["actor", "x", "y", "z", "y1", "dur", "mode"], "entrance_land": ["actor", "x", "y", "z", "y1", "r"], "staredown_start": ["dur"], "clock_start": ["kind"], "hide_start": ["actor", "cover"], "found": ["actor"], "ko": ["winner", "loser"],
	"decisive": ["winner", "loser", "kind"], "finisher_start": ["actor", "target", "dur"], "finisher_contest": ["target", "chance", "survived"],
	"attack": ["actor", "target", "kind", "defStance", "template", "ambush"], "parry": ["actor", "target"], "chain_end": ["actor", "n"],
	"ambush": ["actor", "target"], "lock_lost": ["actor", "target"], "launch_plan": ["actor", "target", "text", "chosen"],
	"window_open": ["actor", "kind", "dur", "n"], "clash_draw": ["actor", "target"], "hazard_telegraph": ["actor", "source", "eta", "x"],
	"body_hit": ["actor", "target", "x", "y", "z", "amount", "attacker", "kind"],
	"searching": ["actor", "target", "x", "kind"], "danger": ["actor", "source", "eta"],
	"launch": ["actor", "target", "amount", "face", "ux", "uy", "n"], "rush": ["actor", "target", "n"],
	"drop_start": ["actor", "dur", "x", "y", "z"], "drop_land": ["actor", "x", "y", "z"], "drop_end": ["actor", "kind", "x", "y", "z"],
	"wall_meet": ["actor", "x", "y", "z", "n", "amount"],
	"left_ground": ["actor", "x", "y", "z", "spd", "n", "cause", "vx", "vy", "slope", "contacts", "dur"], "bounce": ["actor", "x", "y", "z", "spd", "n", "k", "keep", "vn", "vt", "surface", "sina", "slope", "contacts", "dur"],
	"land": ["actor", "x", "y", "z", "spd", "n", "kind", "sina", "slope", "surface", "vn", "vt", "contacts", "dur"], "tumble_end": ["actor", "x", "y", "z", "spd", "n", "kind", "contacts", "dur"],
	"journey_end": ["actor", "x", "y", "z", "spd", "n", "kind", "contacts", "lips", "nb", "dur"],
	"arena_turn": ["n", "x", "amount", "k"], "water_fill": ["x", "y", "n", "r", "spd", "k", "amount", "dur", "cause"], "water_wave": ["x", "y", "n", "r", "spd", "amount", "dur"], "water_level": ["x", "y", "y1", "n", "r", "amount", "dur", "cause", "z"], "water_douse": ["x", "w", "n"], "interior_contact": ["actor", "x", "y", "z", "spd", "n", "b", "floor", "kind", "nx", "ny", "vn", "vt", "keep", "punch", "k", "stop"], "interior_end": ["actor", "x", "y", "z", "spd", "n", "b", "end", "contacts", "t"],
	"swing_start": ["kind", "amount", "dur"], "swing_rest": ["kind", "dur"], "cue": ["actor", "kind", "text", "source"], "struggle_press": ["actor", "kind", "n"],
}


static func hashFx(h: Hasher, events: Array) -> void:
	for e in events:
		if e.type == "cue" and e.kind == "cam_intent":
			continue   # the camera feed (Encounter's camintent.gd): a plan for the view, read-only, outside the light digest
		h.text(e.type)
		for k in FX_FIELDS[e.type]:
			var v = e.get(k)
			match typeof(v):
				TYPE_FLOAT:
					h.num(v)
				TYPE_INT:
					h.num(float(v))
				TYPE_STRING:
					h.text(v)
				TYPE_BOOL:
					h.u(4 if v else 3)
