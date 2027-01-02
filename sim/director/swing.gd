class_name DirSwing
## The choreographer's swing (docs/world/ring-any-angle/encounter.md section 2, game-design.md sections 2, 10, 11, 13). The
## world turns behind the fighters; nothing in the fight changes. One decision, one score, against "stay" at 0: every kind
## of swing is offered at its own moment, and a swing to nothing isn't taken. The director asks and scores; SimSwing runs the
## turn and enforces the rate law. Behind data/director/swing.json enabled (false), and only on a field world (S.frame): off
## either, nothing here runs and no slot is sized.
##  - Two score functions, so the lint can tell them apart (Legal's RL-213, RL-215). _timing: whether and when; it may read
##    the named scalars in TENSION behind tension.enabled, and they move a swing earlier or later and are paid for in
##    recency. _direction: where to; it reads places, standing buildings and terrain, a fighter's care, and the hero's anguish.
##  - The nudge (section 13) is its own class, with its own scorer that reads structures only and is the same for everyone
##    (RL-216).
##  - It never starts from a press, so it can't be a dodge.
##  - The place list stands in for World's (encounter.md section 3): the planet's cities and towns plus terrain read along a
##    few bearings, with a place's standing buildings a number by kind. Wear, streets, faces and homes come with World's.
## Signs are the core's: a turn above 0 takes the heading toward the camera, heading x point.
## State: integers after the plane's on the first fighter's f.act.dirI; each player's flat-out clock in the same block of their own (_clockOf).
## A decision and its plan share one call stack, so _plan and _was hold nothing across a tick.

const PATH: String = "res://data/director/swing.json"
const TENSION: Array = ["f.anguish", "f.menace", "S.mood.v"]   # the scalars timing may read (RL-215), by name   # city-ai: names only; the meters are 0 for everyone since decision 6

const W_LAST: int = 0     # the live tick of the last big swing, plus 1
const W_JOLT: int = 1     # ... of the last small one
const W_CAUSE: int = 2    # index in CAUSES, plus 1; with brawl.shareCap on, plus 16 x the match's big swings and 65536 x its brawl ones
const W_SIZE: int = 3     # its size in degrees
const W_SIDE: int = 4     # its sign
const W_PLACE: int = 5    # the place it went to, plus 1
const W_SCORE: int = 6    # its score x 64, what a new ask has to beat
const W_FULL: int = 7     # its size x 4096
const W_PAID: int = 8     # the tension a swing spent, x 1024, paid back in recency
const W_NCAUSE: int = 9   # the cause of what's running: index in CAUSES, plus 1
const N_ON: int = 10      # a nudge: 0 none, else its place plus 1
const N_STICK: int = 11   # the stick they hold: (mx + 128) * 512 + (my + 128) * 2 + dash. A clock each, on their own integers (_clockOf)
const N_SINCE: int = 12   # the live tick they took hold of it, plus 1. The same
const N_SPENT: int = 13   # degrees x 4096 turned for this place
const N_WIN: int = 14     # the live tick the 10 s window began, plus 1
const N_WDEG: int = 15    # degrees x 4096 turned in it
const N_OFF0: int = 16    # places off the list for this flight: ids 0 to 30
const N_OFF1: int = 17    # ... 31 to 61
const N_LEAD: int = 18    # a nudge's lead: live ticks until it starts
const N_DEG: int = 19     # ... and its size x 4096
const W_PDEG: int = 20    # a launch's ask, waiting for its hit-stop to end: its size x 4096, 0 for none
const W_PPV: int = 21     # ... its pivot x 16
const W_PBY: int = 22     # ... its restBy
const W_SENDS: int = 23   # sends into a building in this town (game-design.md section 15)
const W_SENT: int = 24    # the live tick of the last one, plus 1
const W_N: int = 25

const CAUSES: Array = ["launch", "chase", "flee", "form", "brawl", "story", "jolt", "nudge", "slam", "rest", "tip"]   # (slam, then rest, then tip, last: the others keep their numbers)

static var _d = null
static var _text: String = ""
static var _force: int = -1    # tools: -1 the data's switch, 0 off, 1 on
static var _plan = null        # the pick between atLaunch and atSend, in one call stack
static var _was = null         # the frame, while a plan reads the line a swing ends on
static var _posed := PackedInt32Array()   # the buildings that plan posed, to put back
static var everyPlace: bool = false       # tools: the planet's places, built or not, to test a turn against any of them
static var fleePackForTests: bool = false # tests only (horde_check T17's negative control): a pack body asks the flee swing, as before horde-flee-swing
static var nudgePackForTests: bool = false # tests only (horde_check T17's negative control): a pack body may be the nudge's flier, as before horde-nudge
static var _builtKey: String = ""         # _builtPlaces' memo, by the world: a pure read of it, so it holds nothing the state does
static var _builtMemo := PackedByteArray()
static var _stKey := PackedFloat64Array()  # _standing's memo (Performance's second round, docs/perf/impact-stutter.md): each building's distance and
static var _stLay: Array = []             # bearing from one frame's point, a pure read of the frame and the buildings' places (which never move on the
static var _stStamp: int = 0              # planet), so the launch's look, its candidates and the jolt's lean from the same point work them out once
static var _stSeen := PackedInt32Array()
static var _stD := PackedFloat64Array()
static var _stP := PackedFloat64Array()
static var memoOff: bool = false          # tools: _standing whole on every call, the launch's look over its whole list (launch_cost_check)
static var _lm: Array = []      # brief 3: this launch's landmarks (atLaunch to atPlanned, one call stack); the planner reads it (landmarkFit)
static var _lmPv: float = 0.0   # ... the launcher's x as it was asked
static var _lmPick = null       # ... the landmark the plan fits (atPlanned to atSend)
static var _lmForce: int = -1   # tools: -1 the data's landmark switch, 0 off, 1 on
static var _joltDue: Dictionary = {}   # one tick (jolt.yieldToLaunch): a jolt atBlow asked, sent at tick's end; never kept past it


static func _ensure() -> void:
	if _d == null:
		_text = FileAccess.get_file_as_string(PATH)
		_d = JSON.parse_string(_text)
		if not (_d is Dictionary):
			_d = {}


static func cfg() -> Dictionary:
	_ensure()
	return _d


static func dataText() -> String:
	_ensure()
	return _text


static func enabled() -> bool:
	_ensure()
	return bool(_d.get("enabled", false)) if _force < 0 else _force == 1


## Tools: force the switch. -1 goes back to the data's.
static func setForce(v: int) -> void:
	_force = v


## Brief 3's landmark swing (swing.json landmark.enabled; Game Design, ring-any-angle/game-design.md sections 16 and 16a).
static func lmOn() -> bool:
	_ensure()
	return bool(_d.get("landmark", {}).get("enabled", false)) if _lmForce < 0 else _lmForce == 1


static var _warmedId: int = 0       # the last state the check below ran for (its instance id): the game's one state pays nothing more
static var _warmed: Array = []      # the world World's landmark work was done for: its planet's seed and generation, its buildings' count and the hash of their directions
## Brief 3: World's one-off landmark work (WorldLandmarks.warm: the peaks, the building lists) on the first live tick after the load, never in
## a launch. Once a world, not once a state: a check stepping two or three states of one world in turn redid it on every step, about 80 ms
## (Netcode's lan_check, 2026-12-11; World's own lists are cached by the world's records and redone only where they must be). It changes no
## answer and no state. Marked done only once the world's buildings are placed (World's own condition), so a state read before that warms later.
static func _warm(S: SimState) -> void:
	if _warmedId == S.get_instance_id():
		return
	if S.frame == null or S.bDir.size() != S.buildings.size() * 3:
		return
	_warmedId = S.get_instance_id()
	var key: Array = [S.frame.seed, S.frame.gen, S.buildings.size(), hash(S.bDir)]
	if key == _warmed:
		return
	_warmed = key
	WorldLandmarks.warm(S)


static var _loadForce: int = -1   # tools: -1 the data's switch, 0 off, 1 on


static func setLoadWarmForce(v: int) -> void:
	_loadForce = v


## The same work while the match loads (swing.json landmark.warmAtLoad): the match's job asks this once the world is laid, so the first live tick
## finds it done. On a big new planet it is the scan for the giant peaks, which a player would otherwise sit through on a still picture. No state.
static func warmAtLoad(S: SimState) -> void:
	_ensure()
	if _loadForce == 0 or (_loadForce < 0 and not bool(_d.get("landmark", {}).get("warmAtLoad", false))):
		return
	if on(S) and lmOn():
		SimField.bindStep(S)
		_warmedId = 0   # the game keeps one state for every match: its next world is warmed too
		_warm(S)


## Tools: force the landmark switch. -1 goes back to the data's.
static func setLmForce(v: int) -> void:
	_lmForce = v


## The walls (ADR 0015; rulings-2026-12-19.md section 5): a swing's own minimum, below which the core's stop-short doesn't take it (SimSwing.ask's
## "min"): a rest's (horde.json rest.swing minDeg, 45), a tip's (tip.minDeg), a nudge's and a jolt's (their leastDeg), else the least swing that runs
## (_minDeg: the landmark swing's 20 while it's on).
static func wallMin(cause: String) -> float:
	match cause:
		"rest":
			return float(_restCfg().get("minDeg", 0.0))
		"tip":
			return float(_tipCfg().get("minDeg", 0.0))
		"nudge":
			return float(cfg().get("nudge", {}).get("leastDeg", 0.0))
		"jolt":
			return float(cfg().get("jolt", {}).get("leastDeg", 0.0))
	return _minDeg()


## An ask with its walls minimum (wallMin), only with the walls on; the ask as it was with them off.
static func _walled(a: Dictionary, S: SimState, cause: String) -> Dictionary:
	if S.wallsOn:
		a["min"] = wallMin(cause)
	return a


## The least swing that runs: the landmark's floor while it is on (the directive: a swing is never subtle), else the data's.
static func _minDeg() -> float:
	return float(cfg().landmark.minDeg) if lmOn() else float(cfg().minDeg)


## The flight a launch needs for its swing to turn deg under the rate law and be at rest restTicks before contact: SimSwing.mostFor turned round.
static func _needFor(deg: float) -> float:
	var d: Dictionary = SimSwing.data()
	var lc: Dictionary = d.causes.launch
	var ptick: float = minf(float(lc.peak), float(d.flashRate)) / 60.0
	var both: float = float(lc["in"]) + float(lc["out"])
	var tk: float = deg / ptick + 0.5 * both
	if tk <= both:
		tk = sqrt(2.0 * deg * both / ptick)
	return tk / 60.0 + _restSec()


## The landmarks a launch can swing to: World's in view from the launcher's point at the pair's height, behind the fight inside Camera's
## lens (viewHalfDeg either side of straight behind), each with its turn for the way he'll fly (at least the floor) and the flight it needs.
## In order: the kinds as landmark.order has them, then the bigger skyline, the taller, the smaller turn.
static func _landmarks(S: SimState, A, D) -> Array:
	var c: Dictionary = cfg().landmark
	var fr: Dictionary = _frame(S, float(A.x))
	var M: Array = fr.M
	var T: Array = fr.T
	var N: Array = fr.N
	var side: int = 1 if float(A.face) >= 0.0 else -1
	var order: Array = c.get("order", ["city", "town", "peak"])
	var out: Array = []
	for L in WorldLandmarks.inSight(S, M, N, maxf(0.0, maxf(float(A.y), float(D.y)))):   # (what the picture shows from the lens: World 58584b237)
		var q: Array = L.q
		var phi: float = WorldPlanet.atan2f(float(q[0]) * N[0] + float(q[1]) * N[1] + float(q[2]) * N[2], float(q[0]) * T[0] + float(q[1]) * T[1] + float(q[2]) * T[2]) * 180.0 / SimMathx.PI
		if phi >= 0.0 or absf(phi + 90.0) > float(c.viewHalfDeg):
			continue   # in front of the fight (the camera's side), or outside the lens
		var turn: float = _turnFor(phi, side)
		var k: int = order.find(String(L.kind))
		if k < 0 or absf(turn) < float(c.minDeg) or absf(turn) > float(cfg().maxDeg):
			continue
		var d: float = WorldPlanet.acosf(clampf(float(q[0]) * M[0] + float(q[1]) * M[1] + float(q[2]) * M[2], -1.0, 1.0)) * SimField.R
		out.append({"id": int(L.id), "kind": String(L.kind), "turn": turn, "d": d, "rad": float(L.rad), "count": int(L.count), "top": float(L.top), "need": _needFor(absf(turn)), "k": k, "s": 100.0})
	out.sort_custom(func(a, b): return int(a.k) < int(b.k) or (int(a.k) == int(b.k) and (int(a.count) > int(b.count) or (int(a.count) == int(b.count) and (float(a.top) > float(b.top) or (float(a.top) == float(b.top) and absf(float(a.turn)) < absf(float(b.turn))))))))
	return out


## A launch candidate with no target of its own (Game Design section 16): the base kinds the planner offers anywhere, not a place it arrives
## at (DirVisit), a building it's aimed into, or ground it lands on by name.
static func _noTarget(k: Dictionary) -> bool:
	return ["UPPERCUT", "DRIVE DOWN", "CRATER SLAM", "SMASH ACROSS"].has(String(k.get("name", ""))) and not k.has("arrive") and not k.has("brunt") and not k.has("land") and not k.has("throw")   # (the throw along the ground stays on the line it was thrown on)


## The planner's fit term (section 16a; launch.json landmarkFit): a candidate with no target whose planned flight lasts at least a landmark's
## needed time gets that landmark's kind's bonus, the best landmark it fits, once. 0 with the switch off, with no landmark, or for any other.
static func landmarkFit(_S: SimState, k: Dictionary) -> float:
	if _lm.is_empty() or not lmOn() or not (k.get("p") is Dictionary) or not _noTarget(k):
		return 0.0
	var t: float = float(k.p.get("t", 0.0))
	var bonus: Dictionary = DirLaunch.data().get("landmarkFit", {}).get("bonus", {})
	for L in _lm:
		if t >= float(L.need):
			return float(bonus.get(String(L.kind), 0.0))
	return 0.0


## A field world, the switch on. Nothing else has a line to turn.
static func on(S: SimState) -> bool:
	return enabled() and S.frame != null and not SimStage.halts(S)


static var _at_b: int = -1
static func _b() -> int:
	if _at_b < 0:
		_at_b = DirPlane._base() + DirPlane.PL_N
	return _at_b


## Who keeps the swing director's memory: the match's first body. It's the line's memory, so there's one copy, whichever fight the
## swap has in S (docs/architecture/fight-swap.md); in the line's own tick S.fighters is everyone, fight 0 first.
static func _anchor(S: SimState):
	var st = S.stage
	if st == null or st.cur == SimStage.WHOLE or st.cur == 0:
		return S.fighters[0]
	return st.fights[0].fighters[0]


static func _g(S: SimState, k: int) -> int:
	return _own(_anchor(S), k)


static func _s(S: SimState, k: int, v: int) -> void:
	_setOwn(_anchor(S), k, v)


## The same block on any body's own integers: a player's flat-out clock is on theirs.
static func _own(f, k: int) -> int:
	var i: int = _b() + k
	return f.act.dirI[i] if i < f.act.dirI.size() else 0


static func _setOwn(f, k: int, v: int) -> void:
	DirPlane._size(f)
	if f.act.dirI.size() < _b() + W_N:
		f.act.dirI.resize(_b() + W_N)
	f.act.dirI[_b() + k] = v


# ---- rest ------------------------------------------------------------------------------------------------

## Why a swing can't run now ("" when it can): a beam and its tell, a struggle, a finisher, a KO, the intro, a grab's set
## piece, a tower chain (section 2; encounter.md section 2). A hit-stop is no live tick, so nothing runs in one.
static func restRule(S: SimState) -> String:
	if S.game.ko != null:
		return "ko"
	if S.intro.left > 0:
		return "intro"
	if S.game.clash != null:
		return "struggle"
	if DirArc.flying(S):
		return "meteor"
	var ex = DirBrawl.exOf(S)
	if ex != null:
		if ex.kind == "sig":
			return "beam"
		if ex.tpl == "finisher" or ex.branch == "finisher" or DirExchange.finisherPlanned(ex):
			return "finisher"
		if DirBrawl.isBrawl(ex) and DirBrawl._setPiece(ex):
			return "set piece"
	for f in S.fighters:
		if DirGrapple.holds(f):
			return "grab"
		if f.interior != null:
			return "tower"
	if DirStick.lineHeld(S):
		return "throw"
	return ""


static var holdForce: int = -1   # tools: 1 the throw's hold on, 0 off, -1 the data's


## The throw holds the line (throwHold, off): no swing starts, and one that's running eases out, from the tick a throw along the ground is let go until the body has stopped (DirStick.lineHeld).
static func throwHoldOn() -> bool:
	return holdForce == 1 if holdForce >= 0 else bool(cfg().get("throwHold", {}).get("enabled", false))


## The stick is let go for a throw: the running swing eases out from this very tick, in the usual restOut.
static func throwLetGo(S: SimState) -> void:
	var sw = S.swing
	if sw != null and sw.active and DirStick.lineHeld(S) and (not _resting(sw) or sw.ticks - sw.tau > float(cfg().restOut)):
		SimSwing.rest(S, int(cfg().restOut))


## Its blow lands. The hit-stop stops the line with everything else, and what's left of the ease mustn't come after it, under the slide: the swing ends here.
## (Not where another pair shares the line: theirs goes on, so it eases on through this pair's hit-stop.)
static func thrown(S: SimState) -> void:
	if throwHoldOn() and S.swing != null and (S.stage == null or S.stage.split):
		SimSwing.halt(S)


# ---- the place list (World's, when it lands) ---------------------------------------------------------------

static func _planet(S: SimState):
	return SimField._planet(S.frame.seed, S.frame.gen)


## The line at x: the point M, the way along the line T, and N toward the camera.
static func _frame(S: SimState, x: float) -> Dictionary:
	var fr = S.frame
	var a: float = SimWrap.sdx(fr.x0, x) / SimField.R
	var co: float = SimDetMath.cos(a)
	var si: float = SimDetMath.sin(a)
	var M: Array = [fr.px * co + fr.tx * si, fr.py * co + fr.ty * si, fr.pz * co + fr.tz * si]
	var T: Array = [fr.tx * co - fr.px * si, fr.ty * co - fr.py * si, fr.tz * co - fr.pz * si]
	return {"M": M, "T": T, "N": [T[1] * M[2] - T[2] * M[1], T[2] * M[0] - T[0] * M[2], T[0] * M[1] - T[1] * M[0]]}


## Each place within maxD of the point: its id, kind, distance, bearing from the line's forward way (degrees, (-180, 180]),
## toward the camera positive. There is no people field here, on purpose.
static func places(S: SimState, P, fr: Dictionary, maxD: float) -> Array:
	var out: Array = []
	var M: Array = fr.M
	var T: Array = fr.T
	var N: Array = fr.N
	var built: PackedByteArray = _builtPlaces(S, P)
	for i in range(P.n):
		if built[i] == 0 and not everyPlace:
			continue   # a place the match laid no buildings at is empty ground
		var q0: float = P.px[i]
		var q1: float = P.py[i]
		var q2: float = P.pz[i]
		var cm: float = q0 * M[0] + q1 * M[1] + q2 * M[2]
		var d: float = WorldPlanet.acosf(clampf(cm, -1.0, 1.0)) * SimField.R
		if d > maxD or d < 1.0:
			continue
		var phi: float = WorldPlanet.atan2f(q0 * N[0] + q1 * N[1] + q2 * N[2], q0 * T[0] + q1 * T[1] + q2 * T[2]) * 180.0 / SimMathx.PI
		out.append({"id": i, "kind": "city" if P.kind[i] == WorldPlanet.KIND_CITY else "town", "d": d, "phi": phi})
	return out


## Which places have any building laid near them, once a world: buildings don't move on the planet, so this holds for the match.
static func _builtPlaces(S: SimState, P) -> PackedByteArray:
	var key: String = str(S.frame.seed) + ":" + str(S.bDir.size()) + ":" + (str(S.bDir[0]) if S.bDir.size() > 0 else "")
	if key == _builtKey:
		return _builtMemo
	var out := PackedByteArray()
	out.resize(P.n)
	var least: float = SimDetMath.cos(float(cfg().buildings.placeNear) / SimField.R)
	var dirs: PackedFloat64Array = S.bDir
	var nb: int = dirs.size() / 3
	for i in range(P.n):
		var px: float = P.px[i]
		var py: float = P.py[i]
		var pz: float = P.pz[i]
		for step_ in [16, 1]:   # every 16th first: a place with buildings has many, so only an empty place walks them all. The same answer, in about a fiftieth of the time
			var b: int = 0
			while b < nb and out[i] == 0:
				if px * dirs[b * 3] + py * dirs[b * 3 + 1] + pz * dirs[b * 3 + 2] >= least:
					out[i] = 1
				b += step_
	_builtKey = key
	_builtMemo = out
	return out


## Each standing building within maxD of the point that may be aimed at: its distance, its bearing as places reads one, its
## index. Standing is all it reads (RL-213). The distance and bearing come from the memo when this frame has worked them out.
static func _standing(S: SimState, fr: Dictionary, maxD: float) -> Array:
	var out: Array = []
	if S.bDir.size() != S.buildings.size() * 3:
		return out
	var M: Array = fr.M
	var T: Array = fr.T
	var N: Array = fr.N
	var least: float = SimDetMath.cos(minf(maxD / SimField.R, SimMathx.PI))
	var m0: float = M[0]
	var m1: float = M[1]
	var m2: float = M[2]
	var dirs: PackedFloat64Array = S.bDir
	var nb: int = S.buildings.size()
	var stamp: int = _stFor(S, fr)
	for i in range(nb):
		var q0: float = dirs[i * 3]
		var q1: float = dirs[i * 3 + 1]
		var q2: float = dirs[i * 3 + 2]
		var cm: float = q0 * m0 + q1 * m1 + q2 * m2
		if cm < least:   # the far ones first: with buildings at every place, a walk of the records was most of a swing's offer
			continue
		var b = S.buildings[i]
		if not b.alive or WorldSettle.noTarget(b.landmark):
			continue
		if _stSeen[i] != stamp:
			_stD[i] = WorldPlanet.acosf(clampf(cm, -1.0, 1.0)) * SimField.R
			_stP[i] = WorldPlanet.atan2f(q0 * N[0] + q1 * N[1] + q2 * N[2], q0 * T[0] + q1 * T[1] + q2 * T[2]) * 180.0 / SimMathx.PI
			_stSeen[i] = stamp
		var d: float = _stD[i]
		if d < WorldBrunt.BR_MIN:
			continue
		out.append([d, _stP[i], i])
	return out


## The stamp of _standing's memo for the frame fr: the one it holds, or a new one for a new frame or another world.
static func _stFor(S: SimState, fr: Dictionary) -> int:
	var M: Array = fr.M
	var T: Array = fr.T
	var N: Array = fr.N
	var nb: int = S.buildings.size()
	var key := PackedFloat64Array([M[0], M[1], M[2], T[0], T[1], T[2], N[0], N[1], N[2]])
	var lay: Array = [int(S.frame.seed), nb, S.bDir[0] if nb > 0 else 0.0]
	if key != _stKey or lay != _stLay or _stSeen.size() != nb or memoOff:
		_stKey = key
		_stLay = lay
		if _stSeen.size() != nb or _stStamp >= 1 << 30:
			_stSeen.resize(nb)
			_stSeen.fill(0)
			_stD.resize(nb)
			_stP.resize(nb)
			_stStamp = 0
		_stStamp += 1
	return _stStamp


## Whether _standing(S, fr, maxD), read in order, has a building within minDeg of the line's way side: the same walk, stopped at
## the first such building, so the ones after it aren't worked out (a launch's look stops there more often than not).
static func _lineBuilding(S: SimState, fr: Dictionary, maxD: float, side: int, minDeg: float) -> bool:
	if S.bDir.size() != S.buildings.size() * 3:
		return false
	var M: Array = fr.M
	var T: Array = fr.T
	var N: Array = fr.N
	var least: float = SimDetMath.cos(minf(maxD / SimField.R, SimMathx.PI))
	var m0: float = M[0]
	var m1: float = M[1]
	var m2: float = M[2]
	var dirs: PackedFloat64Array = S.bDir
	var stamp: int = _stFor(S, fr)
	for i in range(S.buildings.size()):
		var q0: float = dirs[i * 3]
		var q1: float = dirs[i * 3 + 1]
		var q2: float = dirs[i * 3 + 2]
		var cm: float = q0 * m0 + q1 * m1 + q2 * m2
		if cm < least:
			continue
		var b = S.buildings[i]
		if not b.alive or WorldSettle.noTarget(b.landmark):
			continue
		if _stSeen[i] != stamp:
			_stD[i] = WorldPlanet.acosf(clampf(cm, -1.0, 1.0)) * SimField.R
			_stP[i] = WorldPlanet.atan2f(q0 * N[0] + q1 * N[1] + q2 * N[2], q0 * T[0] + q1 * T[1] + q2 * T[2]) * 180.0 / SimMathx.PI
			_stSeen[i] = stamp
		if _stD[i] < WorldBrunt.BR_MIN:
			continue
		if absf(_turnFor(_stP[i], side)) < minDeg:
			return true
	return false


## How many of the buildings stand within band of a line turned by turn, either way along it.
static func _onLine(near: Array, turn: float, band: float) -> int:
	var n: int = 0
	var inside: float = band * 0.999999
	var outside: float = band * 1.000001
	for e in near:
		var d: float = float(e[0])
		var y: float = fposmod(absf(float(e[1]) - turn), 180.0)
		y = minf(y, 180.0 - y)
		# sin of y degrees, for y up to 90, lies between y / 90 and y x pi / 180. Most are decided by that, and the sine's the costly part.
		if d * y / 90.0 > outside:
			continue
		if d * y * SimMathx.PI / 180.0 < inside:
			n += 1
		elif d * absf(SimDetMath.sin((float(e[1]) - turn) * SimMathx.PI / 180.0)) <= band:
			n += 1
	return n


## A point d units along the bearing phi from the frame's point.
static func _along(fr: Dictionary, phi: float, d: float) -> Array:
	var a: float = d / SimField.R
	var ca: float = SimDetMath.cos(a)
	var sa: float = SimDetMath.sin(a)
	var r: float = phi * SimMathx.PI / 180.0
	var cp: float = SimDetMath.cos(r)
	var sp: float = SimDetMath.sin(r)
	var M: Array = fr.M
	var T: Array = fr.T
	var N: Array = fr.N
	return [M[0] * ca + (T[0] * cp + N[0] * sp) * sa, M[1] * ca + (T[1] * cp + N[1] * sp) * sa, M[2] * ca + (T[2] * cp + N[2] * sp) * sa]


## The class of terrain at a point, by height only.
static func _terrain(P, q: Array, c: Dictionary) -> String:
	var h: float = WorldField.heightBake(P, q[0], q[1], q[2])
	if h >= float(c.highAt):
		return "high"
	if h >= float(c.ridgeAt):
		return "ridge"
	return "open" if h > 0.0 else "water"


## The bearing's turn for a line whose way `side` should meet phi: on the far side of the pivot it's the reverse way.
static func _turnFor(phi: float, side: int) -> float:
	var t: float = phi if side > 0 else phi - 180.0
	while t > 180.0:
		t -= 360.0
	while t <= -180.0:
		t += 360.0
	return t


## Who an ask's candidates are: places and terrain the line can be turned onto within cap degrees, side: the way he'll fly.
static func candidates(S: SimState, pv: float, side: int, cap: float, reach: float) -> Array:
	var c: Dictionary = cfg()
	var P = _planet(S)
	var fr: Dictionary = _frame(S, pv)
	var out: Array = []
	var minDeg: float = _minDeg()
	var kinds: Dictionary = c.get("kindScore", {})
	for pl in places(S, P, fr, reach * float(c.fit.window)):
		var t: float = _turnFor(float(pl.phi), side)
		if absf(t) > cap or absf(t) < minDeg:
			continue
		out.append({"turn": t, "id": int(pl.id), "kind": String(pl.kind), "d": float(pl.d), "far": float(pl.phi) < 0.0, "b": float(c.placeBuildings.get(pl.kind, 0.0)), "k": float(kinds.get(pl.kind, 0.0))})
	var cl: Dictionary = c.get("terrain", {})
	for b in cl.get("bearings", []):
		var t: float = float(b)
		if absf(t) > cap:
			continue
		var q: Array = _along(fr, t if side > 0 else t - 180.0, reach)
		var cls: String = _terrain(P, q, cl)
		var k: float = float(kinds.get(cls, 0.0))
		if k > 0.0:
			out.append({"turn": t, "id": -1, "kind": cls, "d": reach, "far": (t < 0.0) == (side > 0), "b": 0.0, "k": k})
	# The standing buildings (section 15): the nearest of a bearing's bucket is a place to bring onto the line, and a line that
	# keeps none leaves a town the fight is in.
	var bc: Dictionary = c.buildings
	var st: Array = _standing(S, fr, reach * float(c.fit.window))
	var nearBy: int = 0
	var keep: Array = []
	var buckets: Dictionary = {}
	for e in st:
		if float(e[0]) <= float(bc.townNear):
			nearBy += 1
		if float(e[0]) <= float(bc.keepNear):
			keep.append(e)
		var t: float = _turnFor(float(e[1]), side)
		if absf(t) > cap or absf(t) < minDeg:
			continue
		var k: int = int(floor((t + 180.0) / float(bc.bucketDeg)))
		if not buckets.has(k) or float(e[0]) < float(buckets[k][0]):
			buckets[k] = [e[0], t, e[1]]
	var keys: Array = buckets.keys()
	keys.sort()
	for k in keys:
		var e: Array = buckets[k]
		out.append({"turn": float(e[1]), "id": -1, "kind": "building", "d": float(e[0]), "far": float(e[2]) < 0.0, "b": float(c.placeBuildings.get("town", 0.0)), "k": float(kinds.get("building", 0.0)), "bld": true})
	# A town is laid along the line it was met on, so a turn in it loses what no longer stands near the line (section 15).
	var base: int = _onLine(keep, 0.0, float(bc.band)) if nearBy >= int(bc.townCount) else 0
	if base > 0 and _g(S, W_SENDS) < int(bc.sends):
		for cn in out:
			cn["lost"] = 1.0 - minf(1.0, float(_onLine(keep, float(cn.turn), float(bc.band))) / float(base))
	return out


# ---- the two scores -------------------------------------------------------------------------------------

## Whether and when (RL-215's first column). A beat's weight, the fight's state, and recency.
static func _timing(S: SimState, cause: String, A, D) -> Dictionary:
	var c: Dictionary = cfg().get("timing", {})
	var s: float = float(c.get("moment", {}).get(cause, 0.0))
	var parts: Array = [["moment", s]]
	var now: int = DirBrawl._now(S)
	var last: int = _g(S, W_LAST)
	var tn: float = _tension(S, A, D)
	if last > 0:
		var tau: float = float(c.recencySec) * (1.0 + float(_g(S, W_PAID)) / 1024.0)
		var since: float = float(now - (last - 1)) / DirData.TICKS_PER_SEC
		var rec: float = -float(c.recency) * SimDetMath.exp(-since / tau)
		s += rec
		parts.append(["recent", rec])
	if A != null and D != null:
		var low: float = minf(float(A.tier), float(D.tier))
		var tv: float = float(c.tierW) * (low - 1.0)
		var behind: float = SimWounds.vitality(D) - SimWounds.vitality(A)
		var cb: float = float(c.comebackW) * maxf(0.0, behind)
		if tv != 0.0:
			s += tv
			parts.append(["tier", tv])
		if cb != 0.0:
			s += cb
			parts.append(["comeback", cb])
	if tn != 0.0:
		var tt: float = float(c.tensionW) * tn
		s += tt
		parts.append(["tension", tt])
	return {"s": s, "parts": parts, "tn": tn}


## The named scalars, behind their own switch (RL-215 is open until QA's batch passes). 0 with it off.
static func _tension(S: SimState, A, D) -> float:
	if not bool(cfg().get("tension", {}).get("enabled", false)) or A == null or D == null:
		return 0.0
	return clampf(float(S.mood.v) / 3600.0, 0.0, 1.0)   # (decision 6, A1: the old meters steer nothing; the tension was the higher of each meter, over 200, with the mood)


## Where to (RL-215's second column). Fit, the place, personality in standing buildings, the hero's anguish, variety, lean,
## the far side of the plane, tall land coming round in front. Nothing here reads the moment's tension.
static func _direction(S: SimState, cand: Dictionary, A, side: int, reach: float, fitDeg: float, P, fr: Dictionary) -> Dictionary:
	var c: Dictionary = cfg()
	var sc: Dictionary = c.get("direction", {})
	var parts: Array = []
	var bld: bool = cand.has("bld")
	var fitD: float = 1.0 if bld else clampf(1.0 - absf(float(cand.d) - reach) / maxf(1.0, reach * float(c.fit.window)), 0.0, 1.0)   # a flight stops at the building it meets
	var fitA: float = clampf(fitDeg / maxf(1.0, absf(float(cand.turn))), 0.0, 1.0)
	var arrive: float = (float(sc.arriveBuilding) if bld else (float(sc.arrive) if int(cand.id) >= 0 else float(sc.arriveTerrain))) * fitD * fitA + float(cand.k)
	parts.append(["arrive", arrive])
	var s: float = arrive
	var bc: Dictionary = c.buildings
	var lost: float = float(cand.get("lost", 0.0))
	if lost > 0.0:
		var lv: float = float(cand.get("leaveW", bc.leave)) * lost
		s -= lv
		parts.append(["leaves", -lv])
	if not bld and int(cand.id) < 0:
		# Long with no send, standing buildings and places count for more against open ground. It comes off the ground's, not onto
		# theirs, so nothing new clears stay's 0 and no swing is added (section 15).
		var sent: int = _g(S, W_SENT)
		var dry: float = float(DirBrawl._now(S) - maxi(0, sent - 1)) / DirData.TICKS_PER_SEC - float(bc.drySec)
		if dry > 0.0:
			var dt: float = -float(bc.dry) * minf(1.0, dry / float(bc.dryRampSec))
			s += dt
			parts.append(["dry", dt])
	if A != null and not DirPlainFight.on():   # the plain fight: no care or anguish term; standing buildings count alike above (rulings-2026-12-18.md section 1)
		var b: float = float(cand.b) / float(sc.buildingRef)
		var pers: float = -float(A.care) * float(sc.care) * b
		if float(A.care) > 0.0:
			pers -= float(sc.anguish) * clampf(float(A.anguish) / 100.0, 0.0, 1.0) * b
		if pers != 0.0:
			s += pers
			parts.append(["personality", pers])
	var v: float = 0.0
	var turn: float = absf(float(cand.turn))
	if _g(S, W_LAST) > 0:
		if absf(turn - float(_g(S, W_SIZE))) <= 15.0:
			v -= float(sc.sameSize)
		if signf(float(cand.turn)) == float(_g(S, W_SIDE)):
			v -= float(sc.sameSide)
		if int(cand.id) >= 0 and _g(S, W_PLACE) == int(cand.id) + 1:
			v -= float(sc.samePlace)
	v += float(sc.biome) * _biomeRoom(S, String(cand.kind))
	if v != 0.0:
		s += v
		parts.append(["variety", v])
	if A != null and float(cand.turn) * float(A.face) > 0.0:
		var ln: float = float(sc.lean)
		s += ln
		parts.append(["lean", ln])
	if bool(cand.far):
		var bh: float = float(sc.behind)
		s += bh
		parts.append(["behind", bh])
	if P != null:
		var tall: float = _tallAhead(S, P, fr, float(cand.turn))
		if tall > 0.0:
			var tl: float = -float(sc.tall) * tall
			s += tl
			parts.append(["tall", tl])
	return {"s": s, "parts": parts}


## That biome's room: its planet share against its time share of this fight, -1 to 1. A place's kind stands for its biome.
static func _biomeRoom(S: SimState, kind: String) -> float:
	var m: Dictionary = cfg().get("kindBiome", {})
	var b: String = String(m.get(kind, ""))
	var i: int = DirLocation.BIOMES.find(b)   # city-ai: the biome list and the fight's time in each, the same for both fighters (section 4)
	var t = S.dirS.biomeT
	if i < 0 or t == null or i >= t.size():
		return 0.0
	var total: float = 0.0
	for v in t:
		total += float(v)
	if total <= 0.0:
		return 0.0
	return clampf(1.0 / float(DirLocation.BIOMES.size()) - float(t[i]) / total, -1.0, 1.0)   # city-ai: the same for both fighters


## How much a turn would bring tall land round in front of the plane: land over the line within the bound, on the near
## side once turned (Camera, camera.md section 5). 0 to 1, height only. ground: the height tall is measured from, the sea's unless one is given.
static func _tallAhead(_S: SimState, P, fr: Dictionary, turn: float, ground: float = 0.0) -> float:
	var c: Dictionary = cfg().get("tall", {})
	var over: int = 0
	var ds: Array = c.get("samples", [])
	for d in ds:
		var q: Array = _along(fr, turn + 90.0, float(d))
		if WorldField.heightBake(P, q[0], q[1], q[2]) >= float(c.height) + ground:
			over += 1
	return float(over) / float(maxi(1, ds.size()))


## Does the land in front stop a brawl's turn? With brawl.tallMore off, any tall land there does, also what stood there before the turn. On: only more of it than when the turn began.
## Both are read from where the fight is now, the turn so far taken back for the second. (A brawl's turn always starts from rest, so its plan's clock covers all of it.)
## fromFight: tall is measured from the ground under the fight, or the sea where that's higher, not from the sea.
static func _tallStops(S: SimState) -> bool:
	var P = _planet(S)
	var fr: Dictionary = _frame(S, SimSwing._pivot(S))
	var m: Dictionary = cfg().get("brawl", {}).get("tallMore", {})
	if not bool(m.get("enabled", false)):
		return _tallAhead(S, P, fr, 0.0) > 0.0
	var ground: float = 0.0
	if bool(m.get("fromFight", false)):
		ground = maxf(0.0, WorldField.heightBake(P, fr.M[0], fr.M[1], fr.M[2]))
	return _tallAhead(S, P, fr, 0.0, ground) > _tallAhead(S, P, fr, -S.swing.way * SimSwing.at(S.swing, S.swing.tau), ground)


# ---- deciding -----------------------------------------------------------------------------------------

static func _n(v: float) -> String:
	return SimMathx.fixed(v, 1)   # the same text on every platform: printf's "%.1f" rounds an exact half (a score of 22.25) up on Windows and to even on Linux and the web (Simulation's grant, 2026-11-22)


static func _sign(v: float) -> String:
	return "+" if v >= 0.0 else ""


static func _line(c: Dictionary) -> String:
	var bits: PackedStringArray = []
	for p in c.parts:
		bits.append(String(p[0]) + " " + _n(float(p[1])))
	return " + ".join(bits)


## One ask's scored candidates, best first. The score's whole: timing plus direction. Pure, for the check.
static func scored(S: SimState, cause: String, A, D, pv: float, side: int, cap: float, reach: float, fitDeg: float) -> Array:
	var tm: Dictionary = _timing(S, cause, A, D)
	var P = _planet(S)
	var fr: Dictionary = _frame(S, pv)
	var out: Array = []
	for cn in candidates(S, pv, side, cap, reach):
		if cause == "launch":
			cn["leaveW"] = float(cfg().buildings.leaveLaunch)   # section 15: landing impacts are what swings lose, so that launch lands in town
		var dr: Dictionary = _direction(S, cn, A, side, reach, fitDeg, P, fr)
		var e: Dictionary = cn.duplicate()
		e["s"] = float(tm.s) + float(dr.s)
		e["dir"] = float(dr.s)
		e["parts"] = (dr.parts as Array) + (tm.parts as Array)
		e["tn"] = tm.tn
		out.append(e)
	out.sort_custom(func(a, b): return float(a.s) > float(b.s) or (float(a.s) == float(b.s) and absf(float(a.turn)) < absf(float(b.turn))))
	return out


## The ask's feed line, taken or not, in the launch planner's format, top three including stay.
static func _explain(S: SimState, cause: String, list: Array, took: bool, pivotName: String, restsBy: int) -> void:
	var txt: String = ""
	if list.is_empty():
		txt = "nothing in reach; stay 0"
	else:
		var top: Dictionary = list[0]
		txt = _sign(float(top.turn)) + str(int(round(float(top.turn)))) + " deg to " + String(top.kind) + " " + _n(float(top.s)) + " = " + _line(top)
		if list.size() > 1:
			txt += "; next " + _sign(float(list[1].turn)) + str(int(round(float(list[1].turn)))) + " " + String(list[1].kind) + " " + _n(float(list[1].s))
		txt += "; stay 0"
		if took:
			txt += "; pivot " + pivotName + ("; rests by " + str(restsBy) if restsBy > 0 else "")
		else:
			txt += "; not taken"
	SimEvents.feed(S, "SWING " + cause, txt)


## Whether a new ask with this score may replace what's running: above what's left of its score, less a reversal term that
## grows with how far it would turn back.
static func _beats(S: SimState, score: float, turn: float) -> bool:
	var sw = S.swing
	if not sw.active:
		return true
	var full: float = absf(float(_g(S, W_FULL)) / 4096.0)
	var was: float = float(_g(S, W_SCORE)) / 64.0
	var rev: float = float(cfg().get("direction", {}).get("reversal", 0.0)) * (1.0 if signf(turn) != signf(float(sw.left)) else 0.0)
	return score > was * (absf(float(sw.left)) / maxf(1.0, full)) + rev


## Commit a pick. False if the core won't run one now (a beam in the air). With "later", the ask waits for the live tick: restBy
## counts the sim's ticks and the swing's clock only the live ones, so an ask with a hit-stop ahead of it would be out of time.
static func _take(S: SimState, cause: String, A, top: Dictionary, spec: Dictionary, pivotName: String) -> bool:
	if spec.has("later"):
		_s(S, W_PDEG, int(round(float(spec.deg) * 4096.0)))
		_s(S, W_PPV, int(round(float(spec.pivotX) * 16.0)))
		_s(S, W_PBY, int(spec.restBy))
	else:
		if S.wallsOn:
			spec["min"] = wallMin(cause)   # the walls: the core cuts it at its last clear angle, and refuses it below its own minimum
		if not _askRound(S, spec, _pointPick(S, A if cause == "launch" or cause == "slam" else null)):
			return false
	var now: int = DirBrawl._now(S)
	_s(S, W_LAST, now + 1)
	var counts: int = _g(S, W_CAUSE) & ~15
	_s(S, W_CAUSE, CAUSES.find(cause) + 1)
	if _shareOn():
		_s(S, W_CAUSE, CAUSES.find(cause) + 1 + counts + 16 + (65536 if cause == "brawl" else 0))   # the match's big swings, and its brawl ones
	_s(S, W_NCAUSE, CAUSES.find(cause) + 1)
	_s(S, W_SIZE, int(round(absf(float(spec.deg)))))
	_s(S, W_SIDE, int(signf(float(spec.deg))))
	_s(S, W_PLACE, int(top.get("id", -1)) + 1)
	_s(S, W_SCORE, int(round(float(top.s) * 64.0)))
	_s(S, W_FULL, int(round(float(spec.deg) * 4096.0)))
	_s(S, W_PAID, int(round(float(top.get("tn", 0.0)) * 1024.0)))
	if float(top.get("lost", 0.0)) >= 0.5:
		_s(S, W_SENDS, 0)   # a new town, when it finds one, starts its count again
	_cue(S, A, cause, String(top.get("kind", "")) + ("#" + str(int(top.id)) if int(top.get("id", -1)) >= 0 else ""), float(spec.deg), int(spec.get("restBy", 0)), float(spec.get("pivotX", SimSwing._pivot(S))), pivotName)
	return true


## The director's half of the core's swing_start: where it's going, and why, for the feed and the camera's intent.
static func _cue(S: SimState, A, cause: String, text: String, deg: float, rest: int, pv: float, _pivotName: String) -> void:
	SimFx.cue(S, A, "swing_place", text, cause)
	var e = S.out.fx[S.out.fx.size() - 1]
	e.amount = deg
	e.n = S.tick + int(round(float(SimClock.left(S)) * DirData.TICKS_PER_SEC)) + rest if rest > 0 else 0
	e.x = pv


## A rest already running: it has no ramp in, and asking again would only move its clock.
static func _resting(sw) -> bool:
	return sw.kind == SimSwing.RAMPED and sw.rampIn == 0.0


# ---- whom a turn goes round (game-design.md section 18 and docs/director/turning-point.md; Pile-On's horde.json turnUnder, off) ------
# Every turn goes round one player's fighter, chosen once as it's asked for, and the point moves with them on every tick, so the ground under them turns and never slides. Kept in
# Pile-On's block of each seat's integers, past the grab's and the kept press's (132 to 147, both parked): sized only with the switch on. The rules hold for any number of players on
# the line (section 18, "The same rules for any number of players"), and none of them reads a seat's number or its place in the list.

const P_WHO: int = 148   # the same on every seat (one that leaves or joins has its integers wiped: SimHorde.park, fresh): the seat the running turn goes round plus 1, 0 for none, and the last turn's the same way, four bits each (_whoBits); + 16 x the live ticks running its limits have held it under leastRate
const P_AIR: int = 149   # on each seat, with `two` on: the live ticks it has been in the air, up to airTicks
const P_HAD: int = 160   # on each seat, with `two` on: since when it has waited for the point: 2 x (the live tick it came in, or the last turn under it ended, plus 1); + 1 while the running turn is its own
const P_HIGH: int = 24   # P_WHO: a seat's third and fourth bits are from here on, past the ticks, so a match with one player in reads and hashes as it did

static var underForce: int = -1   # tools: -1 the data's switches, 0 off, 1 on with one player in, 2 with more as well
static var wrongForTests: int = 0 # tests only (rings_n_check's negative controls): 1 the last tie goes by the list's order, 2 whose turn it is has two bits, 3 every player shares one flat-out clock, 4 a turn names nobody whose ground it may not slide


static func _underCfg() -> Dictionary:
	return SimHorde.data().get("turnUnder", {})


static func underOn() -> bool:
	return bool(_underCfg().get("enabled", false)) if underForce < 0 else underForce > 0


static func underTwoOn() -> bool:
	return underOn() and (bool(_underCfg().get("two", false)) if underForce < 0 else underForce == 2)


static func _pointWord(S: SimState) -> int:
	var v: int = 0
	for q in range(SimHorde.seats):
		v = maxi(v, DirHorde._tg(S.fighters[q], P_WHO))
	return v


## who: the running turn's seat plus 1; last: the last one's; held: the ticks its limits have held it.
static func _setPointWord(S: SimState, who: int, last: int, held: int) -> void:
	var v: int = _whoBits(who, 0) | _whoBits(last, 2) | (held << 4)
	for q in range(SimHorde.seats):
		DirHorde._ts(S.fighters[q], P_WHO, v)


## A seat plus 1 in P_WHO's word (at 0 the running turn's, at 2 the last one's): two bits there and two past the ticks, room for fifteen.
static func _whoBits(n: int, at: int) -> int:
	return ((n & 3) << at) | (((n >> 2) & 3) << (P_HIGH + at))


static func _whoIn(word: int, at: int) -> int:
	return ((word >> at) & 3) | (0 if wrongForTests == 2 else ((word >> (P_HIGH + at)) & 3) << 2)


static func _heldIn(word: int) -> int:
	return (word >> 4) & ((1 << (P_HIGH - 4)) - 1)


static func _pointSeat(S: SimState) -> int:
	return _whoIn(_pointWord(S), 0) - 1


## Whom a turn asked for now goes round: a seat, or -1 for the core's own point, as every turn before (the switch off, a duel, more than one player in with `two` off). One player in: them.
## More: whoever lies on the ground first, whoever's the blow was, and of several the one with the longest still to lie; then whoever is holding stillest: all who stand, or with nobody on the ground
## everyone within `tie` units a second of the slowest, in any direction; then `by` (whose blow made the turn); then whoever has waited longest for one; then where they are (_pointPlace).
## While the world turns it never changes hands: a turn that waits for the running one's rest keeps its point.
static func _pointPick(S: SimState, by) -> int:
	if not S.hordeOn or S.stage != null or not underOn():
		return -1
	if S.swing.active:
		var h: int = _pointSeat(S)
		return h if h >= 0 and not S.fighters[h].out else -1
	var who: Array = []   # the seats it can still be: each rule leaves those it's true of, or everybody when it's true of nobody
	for q in range(SimHorde.seats):
		if not S.fighters[q].out:
			who.append(q)
	if who.is_empty():
		return -1
	if who.size() == 1:
		return who[0]
	if not underTwoOn():
		return -1
	var all: Array = who
	var some: Array = []
	for q in who:
		if _pointLying(S, S.fighters[q]):
			some.append(q)
	if not some.is_empty():
		who = _least(some, func(q): return -_pointLies(S.fighters[q]))
	some = []
	for q in who:
		if SimSwing._standing(S, S.fighters[q]):
			some.append(q)
	if some.is_empty():   # nobody on the ground: the slowest, and whoever is within `tie` of them
		var least: float = INF
		for q in who:
			least = minf(least, _pointSpeed(S.fighters[q]))
		for q in who:
			if _pointSpeed(S.fighters[q]) - least <= float(_underCfg().tie):
				some.append(q)
	who = some
	if who.size() == 1:
		return who[0]
	if by != null and who.has(S.fighters.find(by)):
		return S.fighters.find(by)
	who = _least(who, func(q): return float(_pointWait(S, S.fighters[q])))
	return who[0] if who.size() == 1 else _pointPlace(S, who, all)


## The seats with the least of a measure: one, or all who share it to the bit.
static func _least(who: Array, measure: Callable) -> Array:
	var best: float = INF
	var out: Array = []
	for q in who:
		var v: float = float(measure.call(q))
		if v < best:
			best = v
			out = [q]
		elif v == best:
			out.append(q)
	return out


## The last tie, by where they are: the one whose furthest fellow on the line (`all`) is nearest, because the others' ground then slides least; then the one furthest along the line, each two
## measured the shorter way round. Spread evenly right round the planet that can still be even: the greatest x. On the very same spot it's the same turn (it counts for all of them: _pointMine),
## and the lowest has it. Never by the seat's number: only two on one spot at one height come down to the list, and nothing in the fight tells those apart.
static func _pointPlace(S: SimState, tied: Array, all: Array) -> int:
	if wrongForTests == 1:
		return tied[0]
	var who: Array = _least(tied, func(q): return _pointFurthest(S, q, all))
	var level: Array = who
	who = _least(level, func(q): return _pointAhead(S, q, level))
	who = _least(who, func(q): return -float(S.fighters[q].x))
	return _least(who, func(q): return float(S.fighters[q].y))[0]


## How far seat q's furthest fellow is.
static func _pointFurthest(S: SimState, q: int, all: Array) -> float:
	var far: float = 0.0
	for p in all:
		far = maxf(far, absf(SimWrap.sdx(S.fighters[q].x, S.fighters[p].x)))
	return far


## How many of `who` are further along the line than seat q, by the shorter way round.
static func _pointAhead(S: SimState, q: int, who: Array) -> float:
	var n: int = 0
	for p in who:
		n += 1 if SimWrap.sdx(S.fighters[q].x, S.fighters[p].x) > 0.0 else 0
	return float(n)


## The live tick f's wait for the point began, plus 1. One who came in on this very tick, or whose own turn has only just stopped, begins now.
static func _pointWait(S: SimState, f) -> int:
	var v: int = DirHorde._tg(f, P_HAD)
	return DirBrawl._now(S) + 1 if v == 0 or (v & 1) == 1 else v >> 1


## A turn has started round seat h: it's theirs, and it counts as well for anybody on the very same spot (within a unit, where the limits see no distance either: SimSwing._limit).
static func _pointMine(S: SimState, h: int) -> void:
	if not underTwoOn():
		return
	_pointOver(S)   # (the last one can have stopped earlier on this same tick)
	for q in range(SimHorde.seats):
		var Q = S.fighters[q]
		if not Q.out and absf(SimWrap.sdx(S.fighters[h].x, Q.x)) <= 1.0:
			DirHorde._ts(Q, P_HAD, 2 * (DirBrawl._now(S) + 1) + 1)


## The turn is over: whoever it counted for waits again from now.
static func _pointOver(S: SimState) -> void:
	for q in range(SimHorde.seats):
		var Q = S.fighters[q]
		if (DirHorde._tg(Q, P_HAD) & 1) == 1:
			DirHorde._ts(Q, P_HAD, 2 * (DirBrawl._now(S) + 1))


## Knocked down and lying there: at rest on the ground after a throw, or out of body in Pile-On. One still flying, sliding or rolling isn't yet: it goes by its speed.
static func _pointLying(S: SimState, f) -> bool:
	return f.state == "down" or (f.hd.phase == 7 and SimSwing._standing(S, f) and _pointSpeed(f) <= float(_underCfg().tie))


## How long one who lies there still has to, in seconds. Out of body: until the wave is over, all of them together, so longer than anybody thrown. Thrown: what's left of the core's 0.75 s before
## they get up (SimFighter.stepFighter); dug in, those ticks first, and then the 0.35 s it leaves them.
static func _pointLies(f) -> float:
	if f.hd.phase == 7:
		return 1.0e9
	return float(f.embedT) * SimConst.DT + 0.35 if f.embedT > 0 else 0.75 - float(f.stateT)


## How fast f flies, in every direction. A rush (a lunge, a held X's flight) moves by position with no speed of its own: it counts as faster than anybody who isn't in one.
static func _pointSpeed(f) -> float:
	return 100000.0 if f.rush != null else SimDetMath.hypot(f.vx, f.vy)


## The nudge goes round whoever is flying it, whatever the order says (section 13's note, 27 December).
static func _pointFlying(S: SimState, f) -> int:
	var h: int = _pointPick(S, f)
	var k: int = S.fighters.find(f)
	return k if h >= 0 and not S.swing.active and k < SimHorde.seats else h


## Every player in but seat h, by name: under a turn round h the ground of none of them slides faster than `mostSlide` units a second (section 18). The core holds the turn to it (SimSwing.capLimit).
static func _pointOthers(S: SimState, h: int) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if not underTwoOn() or wrongForTests == 4:
		return out
	for q in range(SimHorde.seats):
		if q != h and not S.fighters[q].out:
			out.append(S.fighters[q].keys)
	return out


## Would the limits hold a turn round seat h under leastRate now: the core's own, and what the others' ground may slide? Only the others count: the point's own ground never slides.
static func _pointSlow(S: SimState, h: int) -> bool:
	var u: Dictionary = _underCfg()
	var x: float = float(S.fighters[h].x)
	return minf(SimSwing._limit(S, x), SimSwing.capLimit(S, x, _pointOthers(S, h), float(u.mostSlide))) < float(u.leastRate)


## The ask itself, round seat h (-1: as it was asked). A big turn the limits would hold under leastRate doesn't start (section 18, "a turn that's too slow").
static func _askRound(S: SimState, a: Dictionary, h: int) -> bool:
	if h < 0:
		return SimSwing.ask(S, a)
	if String(a.get("cause", "launch")) != "small" and _pointSlow(S, h):
		return false
	a["pivotX"] = float(S.fighters[h].x)
	var others: PackedStringArray = _pointOthers(S, h)
	if not others.is_empty():   # (from the turn's first tick; _pointTick names them again on every tick after)
		a["capWho"] = others
		a["capSpeed"] = float(_underCfg().mostSlide)
	var running: bool = S.swing.active   # (it takes over a turn that has its point, or waits for its rest: the same player's still)
	if not SimSwing.ask(S, a):
		return false
	if not running:
		_pointMine(S, h)
	_setPointWord(S, h + 1, _whoIn(_pointWord(S), 2), 0)
	return true


## The turn between waves waits while more than one player is on the ground, lying or standing, or less than airTicks off it (section 18, row 3): still ground under their feet comes first. With all
## but one up it goes under the one who isn't, and takes what still fits.
static func _pointWaits(S: SimState) -> bool:
	var low: int = 0
	for q in range(SimHorde.seats):
		var Q = S.fighters[q]
		if not Q.out and DirHorde._tg(Q, P_AIR) < int(_underCfg().airTicks):
			low += 1
	return low > 1


## Each live tick, after the fighters' own step: the point is where its player is now, so the next tick's turn goes round them wherever they fly, land or are thrown. (A held X's flight
## and the walls move a player after this: the point is then one tick's flight behind, which section 18 allows.) If they leave the match it stays on the
## ground where they were and the turn eases out. A big turn the limits hold under leastRate for heldTicks running eases out too.
static func _pointTick(S: SimState) -> void:
	if not S.hordeOn or S.stage != null or not underOn():
		return
	var u: Dictionary = _underCfg()
	if underTwoOn():
		for q in range(SimHorde.seats):
			var Q = S.fighters[q]
			var was: int = DirHorde._tg(Q, P_AIR)
			var air: int = 0 if Q.out or SimSwing._standing(S, Q) else mini(was + 1, int(u.airTicks))
			if air != was:
				DirHorde._ts(Q, P_AIR, air)
			if not Q.out and DirHorde._tg(Q, P_HAD) == 0:
				DirHorde._ts(Q, P_HAD, 2 * (DirBrawl._now(S) + 1))   # they've just come in: their wait starts now, so nobody jumps the queue
	var sw = S.swing
	var word: int = _pointWord(S)
	var h: int = _whoIn(word, 0) - 1
	if h < 0:
		return
	if not sw.active:
		_pointOver(S)
		_setPointWord(S, 0, h + 1, 0)   # over: remembered as the last
		return
	var P = S.fighters[h]
	if P.out:
		if not _resting(sw):
			SimSwing.rest(S, int(cfg().restOut))
		return
	sw.pivotX = P.x
	sw.pivotHeld = true
	sw.capWho = _pointOthers(S, h)   # (one who has left is off it, one who has come in is on it, and a turn that waited for this one's rest gets its names here)
	sw.capSpeed = float(u.mostSlide) if not sw.capWho.is_empty() else 0.0
	if sw.nextDeg != 0.0:
		sw.nextX = P.x
		sw.nextHeld = true
	var n: int = 0
	if sw.cause != "small" and not _resting(sw) and float(sw.rate) < float(u.leastRate):
		if float(sw.rate) < 0.98 * 60.0 * (SimSwing.at(sw, sw.tau + 1.0) - SimSwing.at(sw, sw.tau)):   # (held by a limit, not slow by its own plan)
			n = _heldIn(word) + 1
	if n >= int(u.heldTicks):
		SimSwing.rest(S, int(cfg().restOut))
		n = 0
	if n != _heldIn(word):
		_setPointWord(S, h + 1, _whoIn(word, 2), n)


## The plan reads the line a swing ends on, and every building where that line puts it, with the bake (the reader's rule).
## planOff puts it all back: nothing the state keeps changes between the two, and they share one call stack.
static func _planOn(S: SimState, fr, x: float) -> void:
	_was = S.frame
	S.frame = fr
	SimField.far()
	_posed = SimSwing.posesNear(S, x)
	SimSwing.holdPlan(fr, x, _posed)


static func _planOff(S: SimState) -> void:
	if _was == null:
		return
	SimSwing.holdPlan(null, 0.0, _posed)
	S.frame = _was
	_was = null
	SimField.near()
	SimSwing.posesOf(S, _posed)


# ---- the moments that offer a candidate ---------------------------------------------------------------------

## The ticks a landing's rest comes before contact (game-design.md section 9), in seconds.
static func _restSec() -> float:
	return float(cfg().restTicks) / DirData.TICKS_PER_SEC


## The blow's actual line at contact (Game Design, buildings.md section 10): the frame as it is now, wherever a running swing has got to,
## and before any plan's turn. DirLaunch measures the launch's cone in it.
static func actualFrame(S: SimState):
	return _was if _was != null else S.frame


## A launch's pick, or null, with its feed line.
static func _launchPick(S: SimState, A, D, force: float):
	var c: Dictionary = cfg()
	var t: float = force * float(c.fit.secPerForce)
	var reach: float = force * float(c.fit.reachPerForce) * SimPower.distScale()
	var cap: float = minf(float(c.maxDeg), SimSwing.mostFor(t - _restSec(), "launch"))
	var cone: float = float(DirLaunch.data().knockBack.get("wall", {}).get("wallCone", 0.0))
	if cone > 0.0:
		cap = minf(cap, cone)   # (Game Design, buildings.md section 10: a launch's target stays inside the cone around the blow's line, a turn of the world included)
	if cap < float(c.bigMin):
		_explain(S, "launch", [], false, "", 0)
		return null
	var side: int = 1 if float(A.face) >= 0.0 else -1
	var onLine: bool = false
	if memoOff:   # tools: the list whole, as it was
		for e in _standing(S, _frame(S, float(A.x)), reach):
			if absf(_turnFor(float(e[1]), side)) < float(c.minDeg):
				onLine = true
				break
	else:
		onLine = _lineBuilding(S, _frame(S, float(A.x)), reach, side, float(c.minDeg))
	if onLine:
		SimEvents.feed(S, "SWING launch", "a building on the line; stay 0")
		return null
	var list: Array = scored(S, "launch", A, D, float(A.x), side, cap, reach, cap)
	var took: bool = not list.is_empty() and float(list[0].s) > 0.0 and _beats(S, float(list[0].s), float(list[0].turn))
	_explain(S, "launch", list, took, "launcher", 0)
	return {"top": list[0], "t": t, "pv": float(A.x)} if took else null


## A launch, before chooseLaunch (DirMelee.launchBeat, chase's catch): pick the line; the plan runs on it. With no pick and a
## swing running, the plan runs on the line that one ends on.
static func atLaunch(S: SimState, A, D, force: float, tilt: int = 0) -> void:
	_plan = null
	_lm = []
	_lmPick = null
	if not on(S):
		return
	DirStick.throwTaken(S, D)
	if lmOn():
		# brief 3: the landmarks behind the fight go to the planner; the swing is decided by its pick (atPlanned). A stick held down keeps it here.
		if restRule(S) == "" and _flyingByChoice(S) == null and tilt != 4 and tilt != 5 and tilt != 6:   # (no force floor: the planned flight decides what fits)
			_lm = _landmarks(S, A, D)
			_lmPv = float(A.x)
		if S.swing.active:
			_planOn(S, SimSwing.frameAt(S, int(ceil(float(S.swing.ticks) - float(S.swing.tau)))), float(D.x))
		return
	if restRule(S) == "" and _flyingByChoice(S) == null and force >= float(cfg().fit.minForce):
		_plan = _launchPick(S, A, D, force)
	if _plan != null:
		var fr = S.frame.copy()
		SimSwing._applyTurn(fr, float(_plan.pv), float(_plan.top.turn))
		_planOn(S, fr, float(D.x))
	elif S.swing.active:
		_planOn(S, SimSwing.frameAt(S, int(ceil(float(S.swing.ticks) - float(S.swing.tau)))), float(D.x))


## The plan is made. A knock-back or no flight sends him nowhere: the pick is dropped.
static func atPlanned(S: SimState, best: Dictionary) -> void:
	_planOff(S)
	if lmOn():
		_lmPick = null
		if not _lm.is_empty() and best.get("p") is Dictionary and _noTarget(best):
			var t: float = float(best.p.get("t", 0.0))
			for L in _lm:
				if t >= float(L.need):
					_lmPick = {"top": L, "t": t, "pv": _lmPv}   # the first in order whose turn its flight fits
					break
		if not _lm.is_empty():
			var L0: Dictionary = _lm[0]
			SimEvents.feed(S, "SWING landmark", (String(L0.kind) + "#" + str(int(L0.id)) + " " + _sign(float(L0.turn)) + str(int(round(float(L0.turn)))) + " deg, needs " + _n(float(L0.need)) + " s") + "; " + String(best.get("name", "")) + (" flies " + _n(float(best.p.get("t", 0.0))) + " s" if best.get("p") is Dictionary else "") + ("; takes " + String(_lmPick.top.kind) + "#" + str(int(_lmPick.top.id)) if _lmPick != null else ("; aimed: no swing" if not _noTarget(best) else "; doesn't fit: no swing")))
		_lm = []
	if _plan == null:
		return
	if String(best.get("name", "")) == "KNOCK BACK" or not (best.get("p") is Dictionary) or best.has("throw"):
		_plan = null


## The send: the core starts it as the hit-stop ends, and it's at rest before contact, by the plan's own time.
static func atSend(S: SimState, A, D, best: Dictionary) -> void:
	if lmOn():
		if on(S) and String(best.get("name", "")) == "BUILDING SMASH":
			_s(S, W_SENDS, _g(S, W_SENDS) + 1)
			_s(S, W_SENT, DirBrawl._now(S) + 1)
		var lp = _lmPick
		_lmPick = null
		_plan = null
		if lp == null or not on(S):
			return   # brief 3: no landmark the pick fits: no swing (never one under the floor, never a jolt)
		var top: Dictionary = lp.top
		var p = best.get("p")
		var t: float = float(p.get("t", lp.t)) if p is Dictionary else float(lp.t)
		var restBy: int = int(round(t * DirData.TICKS_PER_SEC)) - int(cfg().restTicks)
		_take(S, "launch", A, top, {"deg": float(top.turn), "cause": "launch", "pivotX": float(lp.pv), "restBy": maxi(1, restBy), "later": true}, "launcher")
		return
	if on(S) and String(best.get("name", "")) == "BUILDING SMASH":
		_s(S, W_SENDS, _g(S, W_SENDS) + 1)
		_s(S, W_SENT, DirBrawl._now(S) + 1)
	if _plan == null:
		if on(S) and String(best.get("name", "")) != "KNOCK BACK":
			atBlow(S, A, D, 1.0)   # no big swing here: the world jolts round the launcher
		return
	var pl: Dictionary = _plan
	_plan = null
	var c: Dictionary = cfg()
	var p = best.get("p")
	var t: float = float(p.get("t", pl.t)) if p is Dictionary else float(pl.t)
	var top: Dictionary = pl.top
	var deg: float = float(top.turn)
	var fit: float = SimSwing.mostFor(t - _restSec(), "launch")
	if absf(deg) > fit:
		deg = signf(deg) * fit   # what fits: the part that doesn't is lateral miss at the place
	if absf(deg) < float(c.minDeg):
		atBlow(S, A, D, 1.0)
		return
	var restBy: int = int(round(t * DirData.TICKS_PER_SEC)) - int(c.restTicks)
	_take(S, "launch", A, top, {"deg": deg, "cause": "launch", "pivotX": float(pl.pv), "restBy": maxi(1, restBy), "later": true}, "launcher")


## A chase (DirChase._begin): the hero leads to empty ground, the villain hunts toward buildings. In the air both, so small
## later corrections are fine; the rate law slows it for anyone standing.
static func atChase(S: SimState, A, D) -> void:
	_offer(S, "chase", A, D, float(cfg().chase.sec), float(cfg().chase.reach), false)


## A form's pause (DirExchange._transforms): nothing moves, so it's the easiest place.
static func atPause(S: SimState, A) -> void:
	var c: Dictionary = cfg()
	if not on(S):
		return
	_offer(S, "form", A, DirBrawl.rivalOf(S, A), float(c.form.sec), float(c.form.reach), false)


## The rest swing (Game Design, rulings-2026-12-15.md section 1.1; data/fight/horde.json rest.swing, off on main): once in each rest between Pile-On waves the
## fight's bearing swings 45 to 135 degrees, by the swing's own score with the rest's moment, so a run crosses the planet and doesn't loop it. Asked
## each tick of the rest (DirHorde.tick, `left` its ticks still to run of `ticks`) until it runs: once the last fall's flight has ended (no body
## launched or flying), and only as big as can turn and come to rest settleSec before the next wave (the core cause's ramps: SimSwing.mostFor).
## The pivot is the player, or with two the swing law's own. Swing motion "off" and a beam refuse it in the core, as every swing.
static var _restForce: int = -1   # tools: -1 the data's rest switch, 0 off, 1 on (net/tools/trial.gd's rest_swing row)
static func restOn() -> bool:
	return bool(_restCfg().get("enabled", false)) if _restForce < 0 else _restForce == 1


## The rest swing's data: data/fight/horde.json rest.swing (Pile-On's own file, hashed only in a Pile-On match; data/director/swing.json is in
## every duel's data hash, DirData, so a key there would move main's replays with the switch off).
static func _restCfg() -> Dictionary:
	return SimHorde.data().get("rest", {}).get("swing", {})


static func setRestForce(v: int) -> void:
	_restForce = v


# ---- Pile-On's tips and the lean's pick (Game Design, rulings-2026-12-15.md sections 2.1 to 2.3) ------------------------------

static var _tipForce: int = -1   # tools: -1 the data's switch, 0 off, 1 on


## The tips' switch: data/fight/horde.json tip (Pile-On's own file, hashed only in a Pile-On match, as the rest swing's).
static func tipOn() -> bool:
	return bool(_tipCfg().get("enabled", false)) if _tipForce < 0 else _tipForce == 1


static func _tipCfg() -> Dictionary:
	return SimHorde.data().get("tip", {})


static func _leanCfg() -> Dictionary:
	return SimHorde.data().get("lean", {})


static func setTipForce(v: int) -> void:
	_tipForce = v


static var _lensForce: int = -1   # tools: -1 the data's switch, 0 off, 1 on


## The rest swing's lens (section 4.1): data/fight/horde.json rest.swing.lens.
static func lensOn() -> bool:
	if _lensForce >= 0:
		return _lensForce == 1
	return bool(_lensCfg().get("enabled", false)) and _lensPlanetOk()


## Game Design, rulings-2026-12-18.md section 9: the lens is shelved on the small planet. It acts only on a planet of at least lens.minPlanet's
## columns (data/biomes/sizes.json), and the planet is the match's setup choice (SimConst.NC, set at the match's start), so it's the same on
## every machine. "" or absent: any size; a size sizes.json doesn't name: never. A tool's force (setLensForce) stands over it.
static func _lensPlanetOk() -> bool:
	var m: String = String(_lensCfg().get("minPlanet", ""))
	if m == "":
		return true
	var row = WorldPlanetSize.data().get("sizes", {}).get(m, null)
	return row is Dictionary and SimConst.NC >= int(row.get("cols", 0))


static func _lensCfg() -> Dictionary:
	return _restCfg().get("lens", {})


static func setLensForce(v: int) -> void:
	_lensForce = v


## The shown list is kept (section 5.1) while the tips or the rest swing's lens are on, in Pile-On (DirHorde sizes its slots by it).
static func showOn() -> bool:
	return tipOn() or lensOn()


## The landmarks a reader of the shown list may count, from frame fr (_frame) at eyeAlt: World's in sight (WorldLandmarks.inView), within
## tip.sightD of the player along the ground (Game Design, rulings-2026-12-15.md section 6.1; 0, no cap: since World's sight fix the picture's own
## test decides). Whether the picture shows one is asked apart: showsAfter. The readers: the rest swing's lens picks, the tips, the shown list and
## horde_check's view read. A launch's landmark swing reads WorldLandmarks.inSight itself, with no cap.
static func reach(S: SimState, fr: Dictionary, eyeAlt: float) -> Array:
	var all: Array = WorldLandmarks.inView(S, fr.M, eyeAlt)
	var cap: float = float(_tipCfg().get("sightD", 0.0))
	if cap <= 0.0:
		return all
	var M: Array = fr.M
	var out: Array = []
	for L in all:
		var q: Array = L.q
		if WorldPlanet.acosf(clampf(float(q[0]) * M[0] + float(q[1]) * M[1] + float(q[2]) * M[2], -1.0, 1.0)) * SimField.R <= cap:
			out.append(L)
	return out


## Would the picture show landmark L (a reach entry) from the lens once the line has turned `turn` degrees, a landmark at phi then sitting at
## phi - turn (0: the lens now)? World's test (WorldLandmarks.sees, 58584b237: the curve, the ground between, the frame's bottom edge), asked of the
## turned frame's normal: T' = T cos + N sin, N' = N cos - T sin, about the same point M.
static var sightAllForTests: bool = false   # tests only (horde_check T33): every landmark in reach shows, so the cap is tested alone


static func showsAfter(S: SimState, fr: Dictionary, eyeAlt: float, L: Dictionary, turn: float) -> bool:
	return sightAllForTests or bool(seesAfter(S, fr, eyeAlt, L, turn).shows)


## ... World's whole answer ({"shows", "why", "elev"}), for the feed and the checks.
static func seesAfter(S: SimState, fr: Dictionary, eyeAlt: float, L: Dictionary, turn: float) -> Dictionary:
	var N: Array = fr.N
	if turn != 0.0:
		var a: float = turn * SimMathx.PI / 180.0
		var ca: float = SimDetMath.cos(a)
		var sa: float = SimDetMath.sin(a)
		var T: Array = fr.T
		N = [N[0] * ca - T[0] * sa, N[1] * ca - T[1] * sa, N[2] * ca - T[2] * sa]
	return WorldLandmarks.sees(S, fr.M, N, eyeAlt, L)


static func _wrap180(a: float) -> float:
	while a > 180.0:
		a -= 360.0
	while a <= -180.0:
		a += 360.0
	return a


## A unit vector's bearing in a frame: 0 along the line forward, +90 toward the camera, -90 straight behind the fight.
static func _phi(q: Array, fr: Dictionary) -> float:
	var T: Array = fr.T
	var N: Array = fr.N
	return WorldPlanet.atan2f(float(q[0]) * N[0] + float(q[1]) * N[1] + float(q[2]) * N[2], float(q[0]) * T[0] + float(q[1]) * T[1] + float(q[2]) * T[2]) * 180.0 / SimMathx.PI


## The lean's pick for fighter f flying the way `side` says (section 2.2's numbers in Pile-On): the nudge's own score (structures and land,
## never people, the same pull for everyone) over the places between nudge.nearD and nudge.farD within lean.aimDeg of the heading, leaving
## out a place steered away from (the nudge's off list, one list with the lean) and one this run has shown (DirHorde.shown, section 5.1). Best first;
## {} for none. Pure.
static func leanPick(S: SimState, f, side: int) -> Dictionary:
	var c: Dictionary = cfg().nudge
	var aim: float = float(_leanCfg().get("aimDeg", 20.0))
	var best: Dictionary = {}
	for pl in places(S, _planet(S), _frame(S, float(f.x)), float(c.farD)):
		if float(pl.d) < float(c.nearD) or _isOff(S, int(pl.id)) or (S.hordeOn and DirHorde.shown(S, int(pl.id))):
			continue
		var t: float = _turnFor(float(pl.phi), side)
		if absf(t) > aim:
			continue
		var sc: float = float(cfg().placeBuildings.get(pl.kind, 0.0)) / float(cfg().direction.buildingRef) - absf(t) * float(c.deg)
		if best.is_empty() or sc > float(best.s) or (sc == float(best.s) and int(pl.id) < int(best.id)):
			best = {"id": int(pl.id), "kind": String(pl.kind), "turn": t, "d": float(pl.d), "s": sc}
	return best


## A heavy that fells a pack body (DirHorde._fell, a seat's send): the course may tip tip.minDeg to tip.maxDeg at the impact, as a duel's jolt
## does, at least tip.minSec apart (the small class's slot, W_JOLT), by the jolt's score. Toward a building off the ring the send is aimed at,
## up to tip.roofDeg; else at the lens (_tipAim, section 5.2). It pivots on the seat. A standing partner's sweep limit clips it, and under
## jolt.leastDeg it's refused. It runs under the landmark switch too (section 2.3: in Pile-On the rest swing is the event).
## A building send's tip waits for the sent body's flight to end, its impact (section 2.1's note, 17 December): a turn while it flies moves
## the building off the line the flight was aimed along (the buildings are posed from their planet points every turning tick), and the body
## missed it. DirHorde holds it (one at a time) and calls tipLanded at the landing; tip.minSec counts from that turn. No other tip turns while
## one waits.
static func atFell(S: SimState, A, M, best: Dictionary) -> void:
	if not tipOn() or not S.hordeOn or not on(S):
		return
	var bi: int = int(best.brunt.b) if best.has("brunt") else -1
	if not DirHorde.tipWaiting(S).is_empty():
		SimEvents.feed(S, "SWING tip", "a building send is in flight; not taken")
		return
	if absf(_buildingTurn(S, A, bi)) >= float(_tipCfg().minDeg):
		DirHorde.setTipWait(S, bi, S.fighters.find(M), S.fighters.find(A))
		SimEvents.feed(S, "SWING tip", "toward the building once the body's flight ends")
		return
	_tipGo(S, A, -1)


## The sent body in slot k has landed (DirHorde.tick, before it goes away): a building tip waiting for it turns now, by the rules of the turn.
## k -1 fires one staged with no body (horde_check).
static func tipLanded(S: SimState, k: int) -> void:
	var w: Array = DirHorde.tipWaiting(S)
	if w.is_empty() or int(w[1]) != k:
		return
	DirHorde.setTipWait(S, -1, -1, -1)
	var s: int = int(w[2])
	if not tipOn() or not S.hordeOn or not on(S) or s < 0 or s >= SimHorde.seats or S.fighters[s].out:
		return
	_tipGo(S, S.fighters[s], int(w[0]))


## The turn that brings building bi off the ring straight onto it, from seat A's spot, or strip x `at` (A's facing picks the side for one on
## it); 0 for no building.
static func _buildingTurn(S: SimState, A, bi: int, at: float = NAN) -> float:
	if bi < 0 or bi >= S.buildings.size() or S.bDir.size() != S.buildings.size() * 3:
		return 0.0
	var fr: Dictionary = _frame(S, float(A.x) if is_nan(at) else at)
	var T: Array = fr.T
	var N: Array = fr.N
	var q0: float = S.bDir[3 * bi]
	var q1: float = S.bDir[3 * bi + 1]
	var q2: float = S.bDir[3 * bi + 2]
	return _turnFor(WorldPlanet.atan2f(q0 * N[0] + q1 * N[1] + q2 * N[2], q0 * T[0] + q1 * T[1] + q2 * T[2]) * 180.0 / SimMathx.PI, 1 if float(A.face) >= 0.0 else -1)


## A finished body is sliding (DirFinish.sliding; horde.json finish.line.slide, off): the tip waits until it has stopped, turnTicks at most, one at a time.
static func _slideWait(S: SimState, A, bi: int) -> bool:
	if not DirFinish.slideOn() or not DirFinish.sliding(S):
		return false
	var K = DirHorde._keeper(S)
	if DirHorde._tg(K, DirFinish.F_TURN) == 0:
		DirHorde._ts(K, DirFinish.F_TURN, _slideWord(S.fighters.find(A), bi))
		DirHorde._ts(K, DirFinish.F_TURNT, S.tick + 1)
		SimEvents.feed(S, "SWING tip", "a beaten enemy is sliding; it waits")
	return true


## That tip in one integer: its seat plus 1 in three bits, + 8 x (its building plus 1), and the seat's fourth bit past those, so the eighth player's isn't read as nobody's.
static func _slideWord(seat: int, bi: int) -> int:
	return ((seat + 1) & 7) + 8 * (bi + 1) + (((seat + 1) >> 3) << 24)


## ... and back: [the seat, the building or -1].
static func _slideRead(v: int) -> Array:
	return [((v & 7) | ((v >> 24) << 3)) - 1, ((v & 0xFFFFFF) >> 3) - 1]


static func _slideWaited(S: SimState) -> void:
	if not S.hordeOn or not DirFinish.slideOn():
		return
	var K = DirHorde._keeper(S)
	var v: int = DirHorde._tg(K, DirFinish.F_TURN)
	if v == 0:
		return
	var age: int = S.tick - (DirHorde._tg(K, DirFinish.F_TURNT) - 1)
	if DirFinish.sliding(S) and age < int(DirFinish.cfg().line.slide.turnTicks):
		return
	DirHorde._ts(K, DirFinish.F_TURN, 0)
	DirHorde._ts(K, DirFinish.F_TURNT, 0)
	var w: Array = _slideRead(v)
	var A = S.fighters[int(w[0])]
	if tipOn() and on(S) and not A.out:
		_tipGo(S, A, int(w[1]), true)


## A tip by its rules, now: toward building bi (from a building send, once its flight ended), or with bi -1 at the lens.
static func _tipGo(S: SimState, A, bi: int, waited: bool = false) -> void:
	if not waited and _slideWait(S, A, bi):
		return
	if restRule(S) != "" or S.swing.active or S.swing.motion == "off" or S.beams.size() > 0:
		return
	if underOn() and _flyingByChoice(S) != null:
		SimEvents.feed(S, "SWING tip", "a player is flying flat out by choice; not taken")
		return   # (section 18.2: only the turn between waves may start then)
	var c: Dictionary = _tipCfg()
	var j: Dictionary = cfg().jolt
	var now: int = DirBrawl._now(S)
	var last: int = _g(S, W_JOLT)
	var since: float = float(now - (last - 1)) / DirData.TICKS_PER_SEC if last > 0 else 1.0e9
	if since < float(c.minSec):
		SimEvents.feed(S, "SWING tip", _n(since) + " s since the last, under " + _n(float(c.minSec)) + "; not taken")
		return
	var score: float = float(j.base) + float(j.weightW) - (float(j.recency) * SimDetMath.exp(-since / float(j.recencySec)) if last > 0 else 0.0)
	if score <= 0.0:
		SimEvents.feed(S, "SWING tip", "score " + _n(score) + "; not taken")
		return
	var h: int = _pointPick(S, A)
	var H = S.fighters[h] if h >= 0 else A   # whom it goes round
	var pv: float = float(H.x)
	var what: String = ""
	var turn: float = 0.0
	var cap: float = float(c.maxDeg)
	if bi >= 0:
		turn = _buildingTurn(S, A, bi, pv)   # a building off the ring has a side; one on it doesn't (under minDeg, on course already)
		cap = float(c.roofDeg)
		what = "building"
	else:
		var aim: Dictionary = _tipAim(S, A, pv)
		if not aim.is_empty():
			turn = float(aim.turn)
			what = String(aim.kind)
	if what == "":
		SimEvents.feed(S, "SWING tip", "no place to tip toward; not taken")
		return
	var size: float = minf(absf(turn), cap)
	if size < float(c.minDeg):
		SimEvents.feed(S, "SWING tip", "the " + what + " is " + _n(absf(turn)) + " deg off: on course already; not taken")
		return
	for q in range(SimHorde.seats):
		var Q = S.fighters[q]
		if Q != H and not Q.out:
			size = _smallMost(S, Q, pv, size)   # nobody slides further than their own sweep limit (section 2.1; any number of players: section 18, row 4)
	if size < float(j.leastDeg):
		SimEvents.feed(S, "SWING tip", _n(size) + " deg the others allow; not taken")
		return
	var deg: float = signf(turn) * size
	var ta: Dictionary = tipAsk(deg, pv)
	if S.wallsOn:
		ta["min"] = wallMin("tip")
	if not _askRound(S, ta, h):
		return
	_s(S, W_JOLT, now + 1)
	_s(S, W_NCAUSE, CAUSES.find("tip") + 1)
	_s(S, W_FULL, int(round(deg * 4096.0)))
	_s(S, W_SCORE, int(round(score * 64.0)))
	SimEvents.feed(S, "SWING tip", _sign(deg) + _n(deg) + " deg toward the " + what + " " + _n(score) + "; pivot the seat")
	_cue(S, A, "tip", what, deg, 0, pv, "launcher")


## What's left of a small turn of `size` degrees round pv when f's own ground may slide no further than their allowance: 30 units standing, 600 in the air (swing.json sweep).
static func _smallMost(S: SimState, f, pv: float, size: float) -> float:
	var d: float = absf(SimWrap.sdx(pv, f.x))
	var allow: float = float(cfg().sweep.smallStanding) if SimSwing._standing(S, f) else float(cfg().sweep.smallAirborne)
	return minf(size, allow / d * 180.0 / SimMathx.PI) if d > 1.0 else size


## A tip's ask of the turntable (Orb's rule: camera moves ease in). tip.easeTicks above 0: the small class's smootherstep (SimSwing's SMOOTH),
## its rate rising to the peak over at least easeTicks ticks and falling over as many. The rate asked only lowers the peak, so the flash
## governor and the size ceiling still hold, and a turn they slow eases in longer. 0: the jolt's blow shape, full speed on the blow
## (0.96 degrees the first tick of an 8-degree tip), as the tips were built.
static func tipAsk(deg: float, pv: float) -> Dictionary:
	var e: float = float(_tipCfg().get("easeTicks", 0))
	if e <= 0.0:
		return {"deg": deg, "cause": "small", "blow": true, "pivotX": pv}
	var shape: float = float(SimSwing.data().small.smoothShape)   # the curve's peak over its mean: a turn of 2e ticks peaks at shape x deg / 2e a tick
	return {"deg": deg, "cause": "small", "pivotX": pv, "rate": shape * absf(deg) / (2.0 * e) * DirData.TICKS_PER_SEC}


## Where a tip aims (section 5.2): the best town or city in sight within tip.windowDeg of straight behind the fight, either side, that this run
## hasn't shown and that isn't steered away from: a city before a town, then the one fewer tips bring into the lens, then the nearer the middle.
## Its turn brings it straight behind. With none, tip.fallback: "none" (the data's, rulings-2026-12-15.md section 7.1: nothing in reach, no
## tip) or "direction" (the direction score's best in the window, as the tips were built). {} for none.
static func _tipAim(S: SimState, A, pv: float) -> Dictionary:
	var c: Dictionary = _tipCfg()
	var win: float = float(c.get("windowDeg", 60.0))
	var half: float = float(cfg().landmark.viewHalfDeg)
	var fr: Dictionary = _frame(S, pv)
	var best: Dictionary = {}
	var eyeAlt: float = maxf(0.0, float(A.y))
	for L in reach(S, fr, eyeAlt):
		var k: String = String(L.kind)
		var id: int = int(L.id)
		if (k != "city" and k != "town") or _isOff(S, id) or DirHorde.shown(S, id):
			continue
		var d: float = _wrap180(_phi(L.q, fr) + 90.0)   # the turn that brings it straight behind
		if absf(d) > win or absf(d) < float(c.minDeg) or not showsAfter(S, fr, eyeAlt, L, d):
			continue   # (and one the picture wouldn't show there isn't aimed at)
		var rank: int = 2 if k == "city" else 1
		var tips: int = int(ceil(maxf(0.0, absf(d) - half) / maxf(1.0, float(c.maxDeg))))
		if best.is_empty() or rank > int(best.rank) or (rank == int(best.rank) and (tips < int(best.tips) or (tips == int(best.tips) and (absf(d) < absf(float(best.turn)) or (absf(d) == absf(float(best.turn)) and id < int(best.id)))))):
			best = {"id": id, "kind": k, "turn": d, "rank": rank, "tips": tips}
	if not best.is_empty() or String(c.get("fallback", "none")) != "direction":
		return best
	var side: int = 1 if float(A.face) >= 0.0 else -1
	var reach: float = float(cfg().jolt.leanReach)
	var sb: float = -INF
	for cn in candidates(S, pv, side, 180.0, reach):
		var d2: float = _wrap180((float(cn.turn) if side > 0 else float(cn.turn) + 180.0) + 90.0)
		if absf(d2) > win or absf(d2) < float(c.minDeg):
			continue
		var sc: float = float(_direction(S, cn, A, side, reach, absf(float(cn.turn)), null, fr).s)
		if sc > sb:
			sb = sc
			best = {"id": int(cn.get("id", -1)), "kind": "direction", "turn": d2}
	return best


## The shown list's sample (section 5.1), every tip.showEvery live ticks in Pile-On while it's kept: a town or city within nudge.closeD of a
## seat, measured to its edge (its distance less its radius: rulings-2026-12-15.md section 7.2, a place the fight stands at is on screen), or
## a peak within closeD of its point,
## is shown; one in the lens behind the fight (inView, within landmark.viewHalfDeg of straight behind) at tip.showRuns samples running is
## shown. With two seats, either seat's view counts.
static func _showTick(S: SimState) -> void:
	if not S.hordeOn or not showOn() or DirBrawl._now(S) % int(_tipCfg().get("showEvery", 30)) != 0:
		return
	_showSample(S)


## One sample of the list, whatever the tick (_showTick's schedule; horde_check calls it directly).
static func _showSample(S: SimState) -> void:
	var half: float = float(cfg().landmark.viewHalfDeg)
	var close: float = float(cfg().nudge.closeD)
	var runs: int = int(_tipCfg().get("showRuns", 2))
	var lens: Array = []
	for k in range(SimHorde.seats):
		var f = S.fighters[k]
		if f.out:
			continue
		var fr: Dictionary = _frame(S, float(f.x))
		var M: Array = fr.M
		var eyeAlt: float = maxf(0.0, float(f.y))
		for L in reach(S, fr, eyeAlt):
			var id: int = int(L.id)
			var q: Array = L.q
			var edge: float = float(L.rad) if String(L.kind) == "city" or String(L.kind) == "town" else 0.0   # (section 7.2: a place to its edge, a peak to its point)
			if WorldPlanet.acosf(clampf(float(q[0]) * M[0] + float(q[1]) * M[1] + float(q[2]) * M[2], -1.0, 1.0)) * SimField.R - edge <= close:
				DirHorde.setShown(S, id)   # flown by, or stood at: it was on screen
				continue
			var phi: float = _phi(q, fr)
			if phi < 0.0 and absf(phi + 90.0) <= half and showsAfter(S, fr, eyeAlt, L, 0.0):   # (in the lens, and the picture shows it)
				if runs <= 1 or DirHorde.lensLast(S, id):
					DirHorde.setShown(S, id)
				if not lens.has(id):
					lens.append(id)
	DirHorde.setLensLast(S, lens)


## The rest swing's lens picks (section 4.1): for each landmark in sight from the pivot, the size between lo and hi either way that ends with
## it nearest straight behind the fight, if that's inside the lens: scored by rest.swing.lens (not yet shown, its kind, how near the middle).
## The rest takes only a pick whose landmark the run hasn't shown (section 8.2): one already shown lifts nothing, and with no unshown one in
## reach today's score runs, where variety's costs reach every size.
static var lensBlindForTests: bool = false   # tests only (horde_check T32): no landmark in reach, as on a seed with nothing in sight


static func _lensPicks(S: SimState, A, pv: float, lo: float, hi: float) -> Array:
	if lensBlindForTests:
		return []
	var lc: Dictionary = _lensCfg()
	var half: float = float(cfg().landmark.viewHalfDeg)
	var fr: Dictionary = _frame(S, pv)
	var out: Array = []
	var eyeAlt: float = maxf(0.0, float(A.y))
	for L in reach(S, fr, eyeAlt):
		var d0: float = _wrap180(_phi(L.q, fr) + 90.0)
		var got = null
		for base in [d0, d0 - 360.0, d0 + 360.0]:
			for sg in [1.0, -1.0]:
				var x: float = clampf(base, lo if sg > 0.0 else -hi, hi if sg > 0.0 else -lo)
				if absf(x - base) <= half and (got == null or absf(x - base) < float(got[1])):
					got = [x, absf(x - base)]
		if got == null or not showsAfter(S, fr, eyeAlt, L, float(got[0])):
			continue   # (no size ends with it in the lens, or the picture wouldn't show it there)
		var un: float = 0.0 if (S.hordeOn and DirHorde.shown(S, int(L.id))) else float(lc.unshown)
		var kd: float = float(lc.kinds.get(String(L.kind), 0.0))
		var ce: float = -float(lc.centre) * float(got[1]) / maxf(1.0, half)
		out.append({"turn": float(got[0]), "id": int(L.id), "kind": String(L.kind), "s": un + kd + ce, "parts": [["unshown", un], ["kind", kd], ["centre", ce]]})
	return out


## The biggest rest swing that can turn and come to rest settleSec before the next wave, `left` ticks before it (maxDeg at most; under
## minDeg: none fits). atRest's own cap, and what horde_check's section 4.2 record counts a rest could have shown.
static func restMost(left: int) -> float:
	var c: Dictionary = _restCfg()
	var settle: int = int(round(float(c.settleSec) * DirData.TICKS_PER_SEC)) + 3   # (3 ticks for the ramps' rounding)
	return minf(float(c.maxDeg), SimSwing.mostFor(float(left - settle) / DirData.TICKS_PER_SEC, String(c.cause)))


static func atRest(S: SimState, left: int, ticks: int) -> void:
	if not restOn() or not on(S) or restRule(S) != "" or S.swing.active or S.swing.motion == "off" or S.beams.size() > 0:
		return   # (the core refuses it with swing motion off or a beam out: it isn't asked, so the feed says nothing each tick)
	var c: Dictionary = _restCfg()
	if _g(S, W_LAST) - 1 >= DirBrawl._now(S) - (ticks - left):
		return   # one a rest: a big swing has run since it began
	if S.wallsOn and (ticks - left) % maxi(1, int(DirWalls.cfg().get("restEveryTicks", 1))) != 0:
		return   # the walls: a rest swing the stop-short refused (under its minimum) is asked again every walls.restEveryTicks, not every tick
	var seats: Array = []
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		if k < SimHorde.seats:
			if not f.out:
				seats.append(f)
		elif not f.out and (f.state == "launched" or f.rush != null):
			return   # a fall's flight still going
	if seats.is_empty():
		return
	var cap: float = restMost(left)
	if cap < float(c.minDeg):
		return
	var h: int = _pointPick(S, null)
	if h >= 0:
		if _pointWaits(S):
			return
		if _pointSlow(S, h):
			return   # (asked again next tick: nothing is scored for a turn that wouldn't start)
	var one: bool = seats.size() == 1 or h >= 0
	var A = S.fighters[h] if h >= 0 else seats[0]
	var pv: float = float(A.x) if one else SimSwing._pivot(S)
	var best = null
	var all: Array = []
	var last: bool = _g(S, W_LAST) > 0
	if lensOn():
		for e in _lensPicks(S, A, pv, float(c.minDeg), cap):   # section 4.1: a size that ends with a landmark in the lens; variety's soft costs choose among them
			if S.hordeOn and DirHorde.shown(S, int(e.id)):
				continue   # section 8.2: a landmark already shown lifts nothing (today's score counts it as it counts any skyline)
			var v: float = 0.0
			if last and absf(absf(float(e.turn)) - float(_g(S, W_SIZE))) < float(c.sizeBand):
				v -= float(c.sameSize)
			if last and signf(float(e.turn)) == float(_g(S, W_SIDE)):
				v -= float(c.sameSide)
			if v != 0.0:
				e["s"] = float(e.s) + v
				(e.parts as Array).append(["rest variety", v])
			all.append(e)
			if best == null or float(e.s) > float(best.s):
				best = e
		if best != null:
			all.sort_custom(func(a, b): return float(a.s) > float(b.s))
			if landOn():
				best = _landPick(S, A, pv, all, float(c.minDeg), cap, last)
			_explain(S, "rest", all, true, "fighter" if one else "pair", 0)
			var ls: Dictionary = {"deg": float(best.turn), "cause": String(c.cause)}
			if one:
				ls["pivotX"] = pv
			_take(S, "rest", A, best, ls, "fighter" if one else "pair")
			return
		all = []   # no size shows one: today's score
	for side in [1, -1]:
		for e in scored(S, "rest", A, null, pv, side, cap, float(c.reach), cap):
			if absf(float(e.turn)) < float(c.minDeg):
				continue
			e["s"] = float(e.s) + float(c.moment)   # the rest's moment (timing.moment has none: see _restCfg)
			(e.parts as Array).append(["moment", float(c.moment)])
			var v: float = 0.0   # the rest's own variety (section 1.3): a size near the last swing's, or its side again, marked down
			if last and absf(absf(float(e.turn)) - float(_g(S, W_SIZE))) < float(c.sizeBand):
				v -= float(c.sameSize)
			if last and signf(float(e.turn)) == float(_g(S, W_SIDE)):
				v -= float(c.sameSide)
			if v != 0.0:
				e["s"] = float(e.s) + v
				(e.parts as Array).append(["rest variety", v])
			all.append(e)
			if best == null or float(e.s) > float(best.s):
				best = e
	if best == null:
		return   # nothing to turn to in reach this tick
	all.sort_custom(func(a, b): return float(a.s) > float(b.s))
	if landOn():
		best = _landPick(S, A, pv, all, float(c.minDeg), cap, last)
	_explain(S, "rest", all, true, "fighter" if one else "pair", 0)
	var spec: Dictionary = {"deg": float(best.turn), "cause": String(c.cause)}
	if one:
		spec["pivotX"] = pv
	_take(S, "rest", A, best, spec, "fighter" if one else "pair")


# ---- the rest looks at the land first (horde.json rest.swing.land) ---------------------------------------

static var _landForce: int = -1   # tools: -1 the data's switch, 0 off, 1 on (net/tools/trial.gd's rest_land row)
static var landForTests: Callable = Callable()   # tests only: the height at a unit vector, in place of the planet's
static var landClearForTests: Array = []   # tests only: how far the walls let the line turn, each way
static var landTell: Callable = Callable()   # tools only (tools/rest_land_why.gd): told each choice
static var landReads: int = 0   # tests only: heights read so far
static var _landAt: Array = []        # what _landMemo was worked out for: the planet, the line and the place on it
static var _landMemo: Dictionary = {}   # the land over the line by end angle there. A pure function of _landAt, so it's a cache and no state: a rollback or the other machine gets the same


static func landOn() -> bool:
	return bool(_landCfg().get("enabled", false)) if _landForce < 0 else _landForce == 1


static func setLandForce(v: int) -> void:
	_landForce = v
	_landAt = []


static func _landCfg() -> Dictionary:
	return _restCfg().get("land", {})


## near: the state, for the closer look (land.near): the fine heights with what World built on them (pads, lots, roads), never a crater. Else the baked field.
static func _landH(P, fr: Dictionary, phi: float, d: float, near: SimState = null) -> float:
	var q: Array = _along(fr, phi, d)
	landReads += 1
	if landForTests.is_valid():
		return maxf(0.0, float(landForTests.call(q)))
	if near != null:
		return maxf(0.0, WorldField.applyRecords(near, q[0], q[1], q[2], WorldField.height(P, q[0], q[1], q[2])))
	return maxf(0.0, WorldField.heightBake(P, q[0], q[1], q[2]))


## How far the ground as generated (never dug) stands over the sight line once the line has turned `turn` degrees about x: from a lying body (land.body up) anywhere within land.side of the turn's middle to a
## nominal lens (land.up, land.out), the most of it, in body heights. 0 or less: free. x is taken on a grid of four body heights and the angle to a quarter degree, so asks from one spot are worked out once.
## near: the closer look (land.near), its place on a grid of one body height.
static func landOver(S: SimState, x: float, turn: float, near: bool = false) -> float:
	var bh: float = DirBands.BH
	var px: float = SimWrap.wrap(round(x / (4.0 * bh)) * 4.0 * bh)
	var f = S.frame
	var at: Array = [f.seed, f.gen, f.px, f.py, f.pz, f.tx, f.ty, f.tz, f.x0, px]
	if at != _landAt:
		_landAt = at
		_landMemo = {}
	var quarter: int = int(round(turn * 4.0))
	var key: int = quarter + (10000 * (1 + int(round(SimWrap.wrap(x) / bh))) if near else 0)
	if _landMemo.has(key):
		return _landMemo[key]
	var c: Dictionary = _landCfg()
	var P = _planet(S)
	var see: SimState = S if near else null
	var nc: Dictionary = c.near if near else c
	var fr: Dictionary = _frame(S, SimWrap.wrap(round(x / bh) * bh) if near else px)
	var way: float = float(quarter) / 4.0
	var shares: Array = c.at
	if near:
		shares = []
		for k in range(1, int(nc.samples) + 1):
			shares.append(0.95 * float(k * k) / float(int(nc.samples) * int(nc.samples)))
	var n: int = int(round(float(nc.side) / float(nc.every)))
	var most: float = -INF
	for i in range(-n, n + 1):
		var a: float = float(i) * float(nc.every) * bh
		var g: float = _landH(P, fr, way if a >= 0.0 else way + 180.0, absf(a), see)
		for u in shares:
			var out_: float = float(c.out) * bh * float(u)
			var phi: float = way + WorldPlanet.atan2f(out_, a) * 180.0 / SimMathx.PI
			var h: float = _landH(P, fr, phi, SimDetMath.hypot(a, out_), see) - out_ * out_ * SimMathx.PI / SimConst.W
			most = maxf(most, (h - g) / bh - (float(c.body) + (float(c.up) - float(c.body)) * float(u)))
	_landMemo[key] = most
	return most


## The rest's pick with the land asked first. all: today's candidates, best first; the first with no land over the line is it. Then land.angles even ones each way: of the free, one that still shows a landmark
## this run hasn't, then the one variety likes best. None free: the lowest land of all. With the walls each is judged where the core would stop it, within 5 degrees. The pick comes first in `all`, for the feed.
static func _landPick(S: SimState, A, pv: float, all: Array, lo: float, cap: float, last: bool) -> Dictionary:
	var c: Dictionary = _restCfg()
	var clear: Array = [cap, cap]
	if S.wallsOn:
		clear = [SimSwing.clearAngle(S, pv, cap, 1.0), SimSwing.clearAngle(S, pv, cap, -1.0)]
	if not landClearForTests.is_empty():
		clear = landClearForTests
	var best = null
	var low: float = INF
	var tries: int = int(c.land.get("near", {}).get("tries", 0))
	var tried: Array = []
	var done: bool = false
	for e in all:
		var w: float = _landEnd(S, pv, float(e.turn), lo, clear)
		(e.parts as Array).append(["land over", w])
		if w < low:
			low = w
			best = e
		if w <= 0.0 and _landTry(S, pv, e, lo, clear, tries, tried):
			best = e
			done = true
		if done or (tries > 0 and tried.size() >= tries):
			break
	if not done and (tries == 0 or tried.size() < tries):
		var free: Array = []
		var n: int = int(c.land.angles)
		for k in range(2 * n):
			var t: float = (1.0 if k < n else -1.0) * (lo + (cap - lo) * float(k % n) / float(maxi(1, n - 1)))
			var w: float = _landEnd(S, pv, t, lo, clear)
			var v: float = 0.0
			if last and absf(absf(t) - float(_g(S, W_SIZE))) < float(c.sizeBand):
				v -= float(c.sameSize)
			if last and signf(t) == float(_g(S, W_SIDE)):
				v -= float(c.sameSide)
			var e: Dictionary = {"turn": t, "id": -1, "kind": "open", "k": k, "s": float(c.moment) + v, "parts": [["moment", float(c.moment)], ["rest variety", v], ["land over", w]]}
			if w <= 0.0:
				free.append(e)
			elif w < low:
				low = w
				best = e
		if lensOn() and not lensBlindForTests and not free.is_empty():
			_landLens(S, A, pv, free)
		free.sort_custom(func(a, b): return float(a.s) > float(b.s) or (float(a.s) == float(b.s) and int(a.k) < int(b.k)))
		for e in free:
			if _landTry(S, pv, e, lo, clear, tries, tried):
				best = e
				done = true
			if done or (tries > 0 and tried.size() >= tries):
				break
	if not done and not tried.is_empty():   # each angle looked at closer has land: the least of it
		var least: Array = tried[0]
		for t in tried:
			if float(t[0]) < float(least[0]):
				least = t
		best = least[1]
	if best == null:
		best = all[0]   # the walls bar every one: today's, which the core refuses, and it's asked again
	if landTell.is_valid():
		landTell.call(S, pv, best, clear)
	all.erase(best)
	all.push_front(best)
	return best


## The land at the angle a turn would really end at; INF for one the walls would refuse.
static func _landEnd(S: SimState, pv: float, turn: float, lo: float, clear: Array, near: bool = false) -> float:
	var c: float = float(clear[0] if turn > 0.0 else clear[1])
	if c < lo:
		return INF
	return landOver(S, pv, turn if absf(turn) <= c else signf(turn) * maxf(lo, floor(c / 5.0) * 5.0), near)


## A free angle looked at closer (land.near; tries 0: never, every free one stands): whether it's still free. One nearer than near.apart degrees to an angle that failed fails with it, unread: a hill that hides one hides its neighbours, so the looks reach the other side.
static func _landTry(S: SimState, pv: float, e: Dictionary, lo: float, clear: Array, tries: int, tried: Array) -> bool:
	if tries <= 0:
		return true
	for t in tried:
		if absf(float(t[1].turn) - float(e.turn)) < float(_landCfg().near.apart):
			return false
	var w: float = _landEnd(S, pv, float(e.turn), lo, clear, true)
	(e.parts as Array).append(["land near", w])
	tried.append([w, e])
	return w <= 0.0


## A free even angle that ends with an unshown landmark in the lens scores as the lens's own picks do.
static func _landLens(S: SimState, A, pv: float, free: Array) -> void:
	var lc: Dictionary = _lensCfg()
	var half: float = float(cfg().landmark.viewHalfDeg)
	var fr: Dictionary = _frame(S, pv)
	var eyeAlt: float = maxf(0.0, float(A.y))
	var marks: Array = reach(S, fr, eyeAlt)
	for e in free:
		var most: float = -INF
		for L in marks:
			var off: float = absf(_wrap180(float(e.turn) - _phi(L.q, fr) - 90.0))
			var s: float = float(lc.unshown) + float(lc.kinds.get(String(L.kind), 0.0)) - float(lc.centre) * off / maxf(1.0, half)
			if off > half or s <= most or (S.hordeOn and DirHorde.shown(S, int(L.id))) or not showsAfter(S, fr, eyeAlt, L, float(e.turn)):
				continue
			most = s
			e["id"] = int(L.id)
			e["kind"] = String(L.kind)
		if most > -INF:
			e["s"] = float(e.s) + most
			(e.parts as Array).append(["landmark", most])


## The core's cause and its rate for one of ours: a flight an AI chose runs as a chase.
static func _coreCause(cause: String) -> String:
	return "chase" if cause == "flee" else cause


static func _offer(S: SimState, cause: String, A, D, t: float, reach: float, fixed: bool) -> bool:
	if not on(S) or restRule(S) != "" or _flyingByChoice(S) != null:
		return false
	var c: Dictionary = cfg()
	var core: String = _coreCause(cause)
	var cap: float = minf(float(c.causeMax.get(cause, c.maxDeg)), SimSwing.mostFor(t, core))
	var h: int = _pointPick(S, null)
	var pv: float = float(S.fighters[h].x) if h >= 0 else SimSwing._pivot(S)
	var side: int = 1 if float(A.face) >= 0.0 else -1
	var list: Array = scored(S, cause, A, D, pv, side, cap, reach, cap)
	var took: bool = not list.is_empty() and float(list[0].s) > 0.0 and _beats(S, float(list[0].s), float(list[0].turn))
	_explain(S, cause, list, took, "fighter" if fixed else "pair", 0)
	if not took:
		return false
	var spec: Dictionary = {"deg": float(list[0].turn), "cause": core}
	if fixed:
		spec["pivotX"] = pv
	return _take(S, cause, A, list[0], spec, "pair")


## A heavy landing (a charged blow, a launcher, a knock-back; never a light or a medium): the small class (section 10). Its
## sign is the score's, its size the blow's weight, 0 to 1. It starts on the hit-stop's release.
static func atBlow(S: SimState, A, D, weight: float) -> void:
	if not on(S) or restRule(S) != "" or _flyingByChoice(S) != null or S.swing.active or lmOn():   # (brief 3: no swing under the floor, so no jolt)
		return
	var c: Dictionary = cfg()
	var j: Dictionary = c.jolt
	if bool(j.get("yieldToLaunch", false)) and _g(S, W_PDEG) != 0:
		return   # a launch's swing is waiting for its hit-stop to end: a jolt now would start on its tick (QA: 52 of 2,395 gaps were 0 s)
	var now: int = DirBrawl._now(S)
	var last: int = _g(S, W_JOLT)
	var since: float = float(now - (last - 1)) / DirData.TICKS_PER_SEC if last > 0 else 1.0e9
	if since < float(j.minSec):
		return   # a rule, not a score: it protects the flash limit
	var w: float = clampf(weight, 0.0, 1.0)
	var size: float = float(j.minDeg) + (float(j.maxDeg) - float(j.minDeg)) * w
	var score: float = float(j.base) + float(j.weightW) * w - (float(j.recency) * SimDetMath.exp(-since / float(j.recencySec)) if last > 0 else 0.0)
	var pv: float = float(A.x)
	size = _smallMost(S, D, pv, size)
	for f in S.fighters:   # ... and every player on the line, each inside their own allowance
		if f != A and f != D and f.ai == null and not f.out:
			size = _smallMost(S, f, pv, size)
	if size < float(j.leastDeg) or score <= 0.0:
		SimEvents.feed(S, "SWING jolt", "score " + _n(score) + ", " + _n(size) + " deg; stay 0; not taken")
		return
	var sgn: float = _joltSign(S, A, D, pv)
	var deg: float = sgn * size
	if bool(j.get("yieldToLaunch", false)):
		_joltDue = {"a": S.fighters.find(A), "deg": deg, "score": score, "pv": pv}
		return   # it goes at the tick's end, unless the same blow's launch has started its own swing by then (tick)
	_joltGo(S, A, deg, score, pv)


## The world turns on impact (swing.json slam; Game Design, playable-build.md section 4): this tick's wall slams (a building that held him) and
## lodges, each a chance for a big swing toward the street behind its building. World made them in the fighters' step, before the director's.
static func _impacts(S: SimState) -> void:
	if not bool(cfg().get("slam", {}).get("enabled", false)):
		return
	for e in S.out.fx:
		var ty: String = String(e.type)
		if (ty == "building_hit" and String(e.outcome) == "wall") or ty == "lodge":
			var k: int = int(e.actor)
			if k < 0 or k >= S.fighters.size():
				continue
			var D = S.fighters[k]
			var A = D.launchBy if D.launchBy != null else DirBrawl.rivalOf(S, D)
			atImpact(S, A, D, int(e.b))


## A slam into building bi: the line eases toward the street behind it, up to slam.maxDeg, pivoting on him, at slam.rate at most. The turn is the
## street's angle to the line (WorldStructures.streetAxis alongSin), so the line comes to run down it. Nothing for a building no lot holds.
static func atImpact(S: SimState, A, D, bi: int) -> void:
	var c: Dictionary = cfg().get("slam", {})
	if not bool(c.get("enabled", false)) or not on(S) or restRule(S) != "" or _flyingByChoice(S) != null:
		return
	var ax: Dictionary = WorldStructures.streetAxis(S, bi)
	if not bool(ax.found):
		return
	var sn: float = clampf(float(ax.alongSin), -1.0, 1.0)
	var deg: float = clampf(WorldPlanet.atan2f(sn, sqrt(maxf(0.0, 1.0 - sn * sn))) * 180.0 / SimMathx.PI, -float(c.maxDeg), float(c.maxDeg))
	if absf(deg) < _minDeg() or not _beats(S, float(c.score), deg):
		return
	_take(S, "slam", A, {"turn": deg, "id": -1, "kind": "street", "s": float(c.score)}, {"deg": deg, "cause": "slam", "pivotX": float(D.x), "rate": float(c.rate)}, "contact")


## The jolt's ask, and what it leaves for the next.
static func _joltGo(S: SimState, A, deg: float, score: float, pv: float) -> void:
	var now: int = DirBrawl._now(S)
	if not _askRound(S, _walled({"deg": deg, "cause": "small", "blow": true, "pivotX": pv}, S, "jolt"), _pointPick(S, A)):
		return
	_s(S, W_JOLT, now + 1)
	_s(S, W_NCAUSE, CAUSES.find("jolt") + 1)
	_s(S, W_FULL, int(round(deg * 4096.0)))
	_s(S, W_SCORE, int(round(score * 64.0)))
	SimEvents.feed(S, "SWING jolt", _sign(deg) + _n(deg) + " deg " + _n(score) + "; stay 0; pivot launcher")
	_cue(S, A, "jolt", "", deg, 0, pv, "launcher")


## Which way a jolt leans: toward what the swing's direction score likes best in its window, else the way he was pushing.
static func _joltSign(S: SimState, A, _D, pv: float) -> float:
	var c: Dictionary = cfg()
	var side: int = 1 if float(A.face) >= 0.0 else -1
	var fr: Dictionary = _frame(S, pv)
	var best: float = -INF
	var sg: float = float(side)
	for cn in candidates(S, pv, side, float(c.jolt.leanDeg), float(c.jolt.leanReach)):
		var s: float = float(_direction(S, cn, A, side, float(c.jolt.leanReach), absf(float(cn.turn)), null, fr).s)
		if s > best:
			best = s
			sg = signf(float(cn.turn))
	return sg


# ---- the slow brawl swing, and an AI's flight ---------------------------------------------------------------

## A brawl: about once a second. Jolts come first (section 10); it's behind its own switch.
static func _brawlTick(S: SimState) -> void:
	var c: Dictionary = cfg().get("brawl", {})
	if not bool(c.get("enabled", false)):
		return
	var ex = DirBrawl.exOf(S)
	var now: int = DirBrawl._now(S)
	if ex == null or not DirBrawl.isBrawl(ex):
		return
	if S.swing.active:
		if now % int(c.tallEvery) == 0 and CAUSES[maxi(0, _g(S, W_NCAUSE) - 1)] == "brawl" and not _resting(S.swing):
			if _tallStops(S):
				SimSwing.rest(S, int(cfg().restOut))   # a state rule: it rests rather than bring tall land round in front (section 9)
		return
	if now % int(c.every) != 0:
		return
	if _shareOn():
		var cw: int = _g(S, W_CAUSE)
		var bigN: int = (cw >> 4) & 4095
		var brN: int = (cw >> 16) & 4095
		if bigN >= int(c.shareCap.after) and float(brN + 1) / float(bigN + 1) > float(c.shareCap.max):
			return   # brawl swings at their share of the match's big ones: Game Design's cap for any cause but a launch
	_offer(S, "brawl", ex.A, ex.D, float(c.sec), float(c.reach), false)


static func _shareOn() -> bool:
	return bool(cfg().get("brawl", {}).get("shareCap", {}).get("enabled", false))


## An AI flying flat out with no human holding a direction: its flight may swing at a chase's rate (section 13's last row).
static func _fleeTick(S: SimState) -> void:
	var c: Dictionary = cfg().get("flee", {})
	if not bool(c.get("enabled", false)) or S.swing.active or DirBrawl._now(S) % int(c.every) != 0:
		return
	for f in S.fighters:
		if S.hordeOn and f.hd != null and f.hd.kind != 0 and not fleePackForTests:
			continue   # a pack body never asks it: a chaser flying flat out isn't fleeing anyone, and in Pile-On the ring follows the fight you chose (Game Design, pile-on-tuning.md section 3 rule 1)
		if f.ai != null and _flat(S, f) and absf(SimWrap.sdx(f.x, DirBrawl.rivalOf(S, f).x)) > float(c.minGap):
			_offer(S, "flee", f, DirBrawl.rivalOf(S, f), float(c.sec), float(c.reach), false)
			return


# ---- the nudge (section 13) ------------------------------------------------------------------------------

## He's flat out, by choice, and his rival out of reach.
static func _flat(S: SimState, f) -> bool:
	if f.state != "free" or not f.input.dash or absf(float(f.input.mx)) < 0.5:
		return false
	return absf(float(f.vx)) >= float(cfg().nudge.flatShare) * SimFighter.flightSpeed(S, f, true)


static func _stickWord(f) -> int:
	return (int(round(float(f.input.mx) * 127.0)) + 128) * 512 + (int(round(float(f.input.my) * 127.0)) + 128) * 2 + (1 if f.input.dash else 0)


static func _stickMoved(f, was: int) -> bool:
	var dz: float = float(cfg().nudge.deadZone) * 127.0
	var mx: int = was / 512 - 128
	var my: int = ((was % 512) >> 1) - 128
	return absf(float(f.input.mx) * 127.0 - float(mx)) > dz or absf(float(f.input.my) * 127.0 - float(my)) > dz or (was & 1 == 1) != f.input.dash


## Flat out by choice, and out of their rival's reach: what the clock counts.
static func _flies(S: SimState, f) -> bool:
	return _flat(S, f) and absf(SimWrap.sdx(f.x, DirBrawl.rivalOf(S, f).x)) > float(cfg().nudge.rivalBeyond)


## Whose integers f's flat-out clock is on. A player's: their own, so nobody's stick starts another player's second again (section 18, any number of players: a clock each). A computer's flight, which
## only the nudge asks about, is on the first body's, where the one clock for everybody was: so a match whose one player is the first body reads and hashes as it did.
static func _clockOf(S: SimState, f):
	return f if f.ai == null and wrongForTests != 3 else _anchor(S)


## f has held the stick still for a whole steadySec, by their own clock.
static func _steady(S: SimState, f) -> bool:
	var since: int = _own(_clockOf(S, f), N_SINCE)
	return since > 0 and DirBrawl._now(S) - (since - 1) >= int(float(cfg().nudge.steadySec) * DirData.TICKS_PER_SEC)


## A player a whole steadySec into a flat-out flight of their own, or null: while there is one, the only swing allowed is the nudge. It's for the line they're on. Today everybody in S.fighters is on one
## line, so any of them will do.
static func _flyingByChoice(S: SimState):
	if not bool(cfg().get("nudge", {}).get("enabled", false)):
		return null
	for f in S.fighters:
		if f.ai == null and _steady(S, f) and _flat(S, f):
			return f
	return null


## Every clock, once a live tick: a player's runs while they fly flat out by choice with their rival out of reach, and stops when they don't. C: the computer whose flight the nudge takes, or null.
## True on a tick a flight ended.
static func _clocksTick(S: SimState, C) -> bool:
	var first = _anchor(S)   # (in a match of two fights it isn't always in S.fighters)
	var ended: bool = false
	if C != null:
		_clockTick(S, C)
	elif first.ai != null and _own(first, N_SINCE) != 0:
		_setOwn(first, N_SINCE, 0)
		ended = true
	for f in S.fighters:
		if f.ai == null and _flies(S, f):
			_clockTick(S, f)
		elif _own(f, N_SINCE) != 0 and (f != first or C == null):   # (with C flying, the first body's is C's)
			_setOwn(f, N_SINCE, 0)
			ended = true
	return ended


## f is flying: their clock starts, or starts again when they have moved their own stick.
static func _clockTick(S: SimState, f) -> void:
	var K = _clockOf(S, f)
	if _own(K, N_SINCE) == 0 or _stickMoved(f, _own(K, N_STICK)):
		_setOwn(K, N_STICK, _stickWord(f))
		_setOwn(K, N_SINCE, DirBrawl._now(S) + 1)


## Which fighter the nudge reads: a human flying flat out, or an AI if no human is (in Pile-On, never a pack body).
static func _flyer(S: SimState):
	var who = null
	for f in S.fighters:
		if S.hordeOn and f.hd != null and f.hd.kind != 0 and not nudgePackForTests:
			continue   # a pack body is never the flier: a chaser flying flat out doesn't turn your ring (Game Design, pile-on-tuning.md section 3 rule 1; the EP's horde-nudge)
		if _flies(S, f):
			if f.ai == null:
				return f
			who = f
	return who


## The nudge's own score: structures and terrain only, the same pull for every fighter and mode (RL-216). Best first. Each
## within limitDeg of his heading, between nearD and farD ahead. Pure, for the check.
static func nudgeList(S: SimState, x: float, heading: int) -> Array:
	var c: Dictionary = cfg().nudge
	var P = _planet(S)
	var fr: Dictionary = _frame(S, x)
	var out: Array = []
	for pl in places(S, P, fr, float(c.farD)):
		if float(pl.d) < float(c.nearD):
			continue
		var t: float = _turnFor(float(pl.phi), heading)
		if absf(t) > float(c.limitDeg) or _isOff(S, int(pl.id)):
			continue
		var s: float = float(cfg().placeBuildings.get(pl.kind, 0.0)) / float(cfg().direction.buildingRef) - absf(t) * float(c.deg)
		out.append({"id": int(pl.id), "kind": String(pl.kind), "turn": t, "d": float(pl.d), "s": s})
	out.sort_custom(func(a, b): return float(a.s) > float(b.s) or (float(a.s) == float(b.s) and int(a.id) < int(b.id)))
	return out


static func _isOff(S: SimState, id: int) -> bool:
	var k: int = N_OFF0 + id / 31
	return k <= N_OFF1 and (_g(S, k) >> (id % 31)) & 1 == 1


static func _setOff(S: SimState, id: int) -> void:
	var k: int = N_OFF0 + id / 31
	if k <= N_OFF1:
		_s(S, k, _g(S, k) | (1 << (id % 31)))


static func _nudgeEnd(S: SimState, offList: bool) -> void:
	var on_: int = _g(S, N_ON)
	if on_ > 0:
		if offList:
			_setOff(S, on_ - 1)
		_s(S, N_ON, 0)
		_s(S, N_SPENT, 0)
		_s(S, N_LEAD, 0)


## Once a live tick: every player's clock of a flight by choice (_flyingByChoice reads them), and the nudge. The clock is a player's protection (section 13 and 18.2: after a steady
## second flat out no turn of the director's starts on their line, and a running one eases out), so it runs whether the nudge does or not: it stood behind the nudge's own test, and
## with the landmark swing on nobody was ever flying by choice (Game Design, 27 December 2026).
static func _nudgeTick(S: SimState) -> void:
	var c: Dictionary = cfg().get("nudge", {})
	if not bool(c.get("enabled", false)):
		return
	var clockOnly: bool = lmOn()   # (brief 3: no swing under the floor, so no nudge)
	var now: int = DirBrawl._now(S)
	var f = _flyer(S)
	if clockOnly and f != null and f.ai != null:
		f = null   # the nudge takes the computer's flight too; the protection is a player's alone
	var ended: bool = _clocksTick(S, f if f != null and f.ai != null else null)
	if f == null:
		if ended and (_g(S, N_OFF0) != 0 or _g(S, N_OFF1) != 0):
			_s(S, N_OFF0, 0)   # the flight is over: the list starts again
			_s(S, N_OFF1, 0)
		if _g(S, N_ON) > 0:
			SimSwing.rest(S, 1)   # at 3 degrees a second the stop can't be seen
			_nudgeEnd(S, false)
		return
	if clockOnly:
		if S.swing.active and not _resting(S.swing) and _g(S, W_NCAUSE) != CAUSES.find("rest") + 1 and _flyingByChoice(S) != null:
			SimSwing.rest(S, int(cfg().restOut))   # a turn running when a flight becomes any player's own eases out; the turn between waves is the one exception (18.2)
		return
	if _own(_clockOf(S, f), N_SINCE) == now + 1:   # it has started, or started again, on this tick
		if _g(S, N_ON) > 0:
			SimSwing.rest(S, 1)   # any change to what they're holding ends it on this tick, and that place is off the list
			_nudgeEnd(S, true)
		return
	if not _steady(S, f):
		return
	if _g(S, N_WIN) == 0 or now - (_g(S, N_WIN) - 1) >= int(float(c.windowSec) * DirData.TICKS_PER_SEC):
		_s(S, N_WIN, now + 1)
		_s(S, N_WDEG, 0)
	var heading: int = 1 if float(f.vx) >= 0.0 else -1
	var lead: int = _g(S, N_LEAD)
	if lead > 0:
		_s(S, N_LEAD, lead - 1)
		if lead == 1 and not _askRound(S, _walled({"deg": float(_g(S, N_DEG)) / 4096.0, "rate": float(c.rate), "cause": "small"}, S, "nudge"), _pointFlying(S, f)):
			_nudgeEnd(S, false)
		return
	if _g(S, N_ON) > 0:
		var rd: int = int(round(float(S.swing.rate) * SimConst.DT * 4096.0))
		_s(S, N_SPENT, _g(S, N_SPENT) + rd)
		_s(S, N_WDEG, _g(S, N_WDEG) + rd)
		if not S.swing.active:
			_nudgeEnd(S, true)
		elif now % int(c.every) == 0:
			var still: bool = false
			for e in nudgeList(S, float(f.x), heading):
				if int(e.id) == _g(S, N_ON) - 1:
					still = absf(float(e.turn)) <= float(c.giveUpDeg) and float(e.d) >= float(c.closeD)
					break
			if not still or float(_g(S, N_WDEG)) / 4096.0 >= float(c.windowDeg):
				SimSwing.rest(S, int(cfg().restOut))
				_nudgeEnd(S, true)
		return
	if S.swing.active:
		if _flyingByChoice(S) != null and not _resting(S.swing):
			SimSwing.rest(S, int(cfg().restOut))   # a swing running when he takes control eases out
		return
	if now % int(c.every) != 0 or restRule(S) != "":
		return
	var list: Array = nudgeList(S, float(f.x), heading)
	if list.is_empty():
		return
	var top: Dictionary = list[0]
	var room: float = float(c.windowDeg) - float(_g(S, N_WDEG)) / 4096.0
	var deg: float = signf(float(top.turn)) * minf(minf(absf(float(top.turn)), float(c.placeDeg)), room)
	if absf(deg) < float(c.leastDeg):
		return
	_s(S, N_ON, int(top.id) + 1)
	_s(S, N_SPENT, 0)
	_s(S, W_NCAUSE, CAUSES.find("nudge") + 1)
	_s(S, W_FULL, int(round(deg * 4096.0)))
	_s(S, W_SCORE, 0)
	var o = DirBrawl.rivalOf(S, f)
	var pv: float = float(o.x) if SimSwing._standing(S, o) else SimWrap.wrap(f.x + 0.5 * SimWrap.sdx(f.x, o.x))
	if _pointFlying(S, f) >= 0:
		pv = float(f.x)
	_s(S, N_DEG, int(round(deg * 4096.0)))
	_s(S, N_LEAD, maxi(1, int(c.leadTicks)))
	SimEvents.feed(S, "SWING nudge", _sign(deg) + _n(deg) + " deg to " + String(top.kind) + "; " + ("silent" if absf(deg) < float(c.lineFrom) else "a line may play"))
	SimFx.cue(S, f, "swing_nudge", String(top.kind), "silent" if absf(deg) < float(c.lineFrom) else "line")
	var e2 = S.out.fx[S.out.fx.size() - 1]
	e2.amount = deg
	e2.x = pv


# ---- the tick -------------------------------------------------------------------------------------------


## The turn a launch has asked for and that waits for its hit-stop to end: {deg, pivotX}, {} without one. Read by the camera; it changes nothing.
static func waiting(S: SimState) -> Dictionary:
	if not on(S) or _g(S, W_PDEG) == 0:
		return {}
	return {"deg": float(_g(S, W_PDEG)) / 4096.0, "pivotX": float(_g(S, W_PPV)) / 16.0}


## Once a live tick, last in the director's update.
static func tick(S: SimState, dt: float) -> void:
	var jd: Dictionary = _joltDue
	_joltDue = {}
	if dt <= 0.0 or not on(S):
		return
	if lmOn():
		_warm(S)
	var sw = S.swing
	var waiting: int = _g(S, W_PDEG)
	if waiting != 0:
		_s(S, W_PDEG, 0)
		SimSwing.ask(S, _walled({"deg": float(waiting) / 4096.0, "cause": "launch", "pivotX": float(_g(S, W_PPV)) / 16.0, "restBy": _g(S, W_PBY)}, S, "launch"))
	if not jd.is_empty() and not (sw.active and int(sw.age) == 0 and String(sw.cause) != "small"):
		_joltGo(S, S.fighters[int(jd.a)], float(jd.deg), float(jd.score), float(jd.pv))   # no big swing started this tick: the jolt goes
	if sw.active and not _resting(sw):
		var ex = DirBrawl.exOf(S)
		if restRule(S) != "" or int(sw.age) >= int(cfg().stallTicks):   # (a swing the law has all but stopped lets the next one come)
			SimSwing.rest(S, int(cfg().restOut))
		elif ex != null and DirBrawl.isBrawl(ex) and sw.cause != "small" and sw.cause != "brawl" and float(sw.rate) > float(SimSwing.data().causes.brawl.peak):
			SimSwing.ask(S, _walled({"deg": float(sw.left), "cause": "brawl"}, S, "brawl"))   # a swing the pair has caught up with comes down to a brawl's rate
	_slideWaited(S)
	_impacts(S)
	_showTick(S)
	_nudgeTick(S)
	_fleeTick(S)
	_brawlTick(S)
	_pointTick(S)
