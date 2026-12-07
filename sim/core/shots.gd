class_name SimShots
## Shots (docs/architecture/shots.md): energy blasts in flight. A shot is sim state (S.shots, hashed): it has an owner, a
## kind, a position that wraps with the planet, a power and a time to live. The director fires them (fire) and decides
## what a hit means; this module moves them and finds what they meet: each other, a fighter, the ground, the water.
##
## Three ways of travelling:
##   LINE  a straight line at the kind's speed until something stops it or its life runs out
##   SEEK  toward a fighter, arriving on a set tick whatever he does (the rush's rule): energy reaches at any range, so
##         a seeking shot is not stopped by the ground or the water between them
##   LOB   a fixed-time arc to a point
## Shots of opposing owners that meet trade: each loses the other's power, and one with none left ends. So volleys cancel
## in pairs and what is left of the bigger one lands.
## A meeting is a swept test over the tick's movement, so a fast shot never passes through a fighter or another shot.
## A fourth kind does not travel: a MINE stays where it is laid, arms, and blows when a rival comes within its trigger
## radius, a shot hits it, a blow lands on it (trip, tripNear) or another mine's blast reaches it.
## A deflected shot flies wild (deflect): an arc to a seeded spot on the ground, hitting whoever or whatever is in its way.
## A straight or lobbed shot stops at a standing building in its path (hitStructure).
## Two things are seeded, both stateless (SimRng.keyed on the match seed and the shot's id, never S.rng): the spray's aim
## and where a wild shot goes.
## Timers are whole live ticks. A shot fired this tick sits at its start until the next tick, then moves.
## Nothing here draws from S.rng. Speeds and sizes are data/fight/shots.json.
##
## The ballistic model (the combat overhaul directive, section 2, steps 1 to 3, as Game Design ruled it: docs/design/ballistic-shots.md; shots.json
## "ballistic".enabled, off on main). A shot whose kind has a row there is a body. Each live tick: gravity (a share of a launched fighter's,
## SimFighter.DROP_GRAV), then drag, then a seeker turns toward its target by at most its turnDeg, then it moves; the ground and the water stop it where
## its tick's path first meets them, and the fighters, the buildings and other shots meet it by touch (touchR, plus bodyR for a fighter) only on
## the part of that path before. No new draws.
##   SEEK  leaves on the solved lead for its target's velocity (or along the stick's line, given, with 15 degrees of help), at its row's speed (by
##         its shooter's level with speedByLevel),
##         and turns. One pass: once he is more than 90 degrees off its heading it stops seeking and flies on along its line under its gravity.
##         Each tick it turns toward his place plus leadShare of the intercept lead for his velocity now (0.7: a target who holds his course is
##         found, one who changes it late is missed). Its `left` is the ticks to arrival, worked out each tick (the director's block windows read it);
##         its life is `life`.
##   LOB   a solved arc peaking lob.apexBh body heights above the higher end, to a point, or to where a fighter will be if he keeps his velocity
##         ("lobAt"). With lob.overRoofBh (and structures on) it also passes that far over every roof between its ends whose building is no
##         taller than lob.towerLineBh, rising at most to towerLineBh plus overRoofBh over their ground (a house too close to the thrower stays
##         cover); a taller building, a tower, it doesn't rise over, and it stops the lob. It lands where it meets the ground or the water.
##   LINE  straight, with its row's gravity and drag.
## Only crater.kinds crater (the charged shot): where it meets the ground, hit or miss, and at a fighter's feet when it hits him within
## crater.atFeetWithinBh of the ground; a full one is crater.fullBh across in radius, others by their energy through World's law. A hit in the
## air, a burst at the end of its life and every other kind's landing dig none. A mine and a wild deflected shot keep their old rules (step 5).

const PATH: String = "res://data/fight/shots.json"
const LINE: int = 0
const SEEK: int = 1
const LOB: int = 2
const MINE: int = 3
const TPS: float = 60.0

static var _loaded: bool = false
static var _hash: String = ""
static var _errors: Array = []
static var cap: int = 0             # live shots at once; fire() refuses past it
static var arriveTicks: int = 0     # a SEEK shot arrives within this many ticks, however far
static var chest: float = 0.0       # a fighter's centre above his feet
static var bodyR: float = 0.0       # ... and his radius, for a shot's contact
static var kinds: Dictionary = {}   # name -> {speed (units a tick), r, power, dmg, lifeTicks, lobTicks, lobArc, mine (a Dictionary, or null)}
static var structures: bool = false # a straight or lobbed shot stops at a building its path crosses
static var scatter: bool = false    # a deflect sends the shot wild (else back at its owner)
static var defl: Dictionary = {}    # ... nearMin, nearMax, farMin, farMax, farChance, awayChance, speedMul, minTicks, arcNear, arcFar, safeTicks, backCos
static var mineCap: int = 0         # mines one fighter may have laid at once (one more fizzles his oldest)
static var mineGap: float = 0.0     # a mine cannot be laid within this of another
static var balOn: bool = false      # the ballistic model (shots.json "ballistic".enabled); off on main
static var bal: Dictionary = {}     # ... kind -> {gravity (share), drag (share of speed lost a second), turn (degrees a tick), touch, tc, ts (cos, sin of turn)}
static var balPass: bool = true     # ... seekEndsAtPass: a seeker stops seeking once he is behind it
static var balLead: float = 0.0     # ... leadShare: a seeker steers for his place plus this share of the intercept lead (0 pursuit, 1 the full lead)
static var balStanceFlat: bool = true   # ... stanceIntoFlatOut: a stance's speed factor carries into flat out (section 10: false)
static var balArrivalLife: bool = true  # ... seekLife "arrivalPlusLife": a seeker lives its solved flight time at the fire plus its kind's lifeTicks ("life": lifeTicks alone)
static var balDodgePasses: bool = true  # ... dodgeWindowPasses: the director's dodge window lets a touching shot pass (section 10: false)
static var balGround: bool = true   # ... stoppedByGround
static var balWater: bool = true    # ... stoppedByWater
static var balApex: float = 225.0   # ... lob.apexBh, in units
static var balOverRoof: float = -1.0   # ... lob.overRoofBh, in units: how far a lob passes over each roof between its ends (below 0: no rise)
static var balTowerLine: float = 0.0   # ... lob.towerLineBh, in units: a building taller than this (its own height, b.h) is a tower, which a lob
                                       # doesn't rise over
const LOB_LINE_TOL: float = 0.5        # the tower line's tolerance, in units: planet 7's tallest houses stand at exactly 750 (10 bh), its lowest
                                       # tower over the line at 751.4
static var balCrater: Dictionary = {}   # ... crater: {kinds: {kind: true}, fullE (the energy of a fullBh crater), byEnergy, atFeet (units)}
static var ballisticOverride: int = -1  # tests only: -1 the data's switch, 0 off, 1 on
const BAL_HELP_DEG: float = 15.0        # the stick's help toward the solved lead (the beam's)


# ---------------------------------------------------------------- data

static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_errors = []
	var j = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (j is Dictionary):
		_err("data/fight/shots.json is missing or not valid JSON")
		j = {}
	var h := SimHash.Hasher.new()
	h.text("shots")
	var hj = j
	var bj = j.get("ballistic") if j is Dictionary else null
	if bj is Dictionary and not (bj.get("enabled", false) == true):
		hj = j.duplicate()
		hj.erase("ballistic")   # an off switch's numbers play no part, so they stamp nothing (the golden's fightHash, a replay's data hash); on, they join the hash
	FighterData._canon(h, hj)
	_hash = h.hex()
	cap = int(_num("cap", j.get("cap"), 1.0))
	arriveTicks = int(_num("arriveTicks", j.get("arriveTicks"), 1.0))
	chest = _num("chest", j.get("chest"), 0.0)
	bodyR = _num("bodyR", j.get("bodyR"), 0.0)
	kinds = {}
	var kj = j.get("kinds", {})
	if not (kj is Dictionary) or kj.is_empty():
		_err("kinds: at least one kind is needed")
		kj = {}
	for name in kj:
		if String(name).begins_with("_"):
			continue
		var k: Dictionary = kj[name]
		var where: String = "kinds." + name + "."
		kinds[name] = {"speed": _num(where + "speed", k.get("speed"), 0.0), "r": _num(where + "r", k.get("r"), 0.0),
			"power": _num(where + "power", k.get("power"), 0.0), "dmg": _num(where + "dmg", k.get("dmg"), 0.0),
			"lifeTicks": _num(where + "lifeTicks", k.get("lifeTicks"), 1.0), "lobTicks": _num(where + "lobTicks", k.get("lobTicks", 36), 1.0),
			"lobArc": _num(where + "lobArc", k.get("lobArc", 0.0), 0.0)}
		var mj = k.get("mine")
		if mj is Dictionary:
			var md := {"tierR": [1.0, 1.0, 1.0, 1.0]}
			for key in ["trigR", "blastR", "chainR", "ownShare"]:
				md[key] = _num(where + "mine." + key, mj.get(key), 0.0)
			for key in ["armTicks", "fuseBodyTicks", "fuseShotTicks"]:
				md[key] = int(_num(where + "mine." + key, mj.get(key), 0.0))
			md.chainTicks = int(_num(where + "mine.chainTicks", mj.get("chainTicks"), 1.0))
			var tr = mj.get("tierR")
			if tr is Array and tr.size() == 4:
				for ti in range(4):
					md.tierR[ti] = _num(where + "mine.tierR", tr[ti], 0.0)
			else:
				_err(where + "mine.tierR: four numbers are needed, one per tier")
			kinds[name].mine = md
		else:
			kinds[name].mine = null
		if not ((kinds[name].speed > 0.0 or kinds[name].mine != null) and kinds[name].power > 0.0):
			_err(where + "speed and power must be above 0 (a mine needs no speed)")
	structures = j.get("structures", false) == true
	var dj = j.get("deflect", {})
	if not (dj is Dictionary):
		dj = {}
	scatter = dj.get("scatter", false) == true
	defl = {}
	for key in ["nearMin", "nearMax", "farMin", "farMax", "farChance", "awayChance", "arcNear", "arcFar", "backCos"]:
		defl[key] = _num("deflect." + key, dj.get(key, 0.0), 0.0)
	defl.speedMul = _num("deflect.speedMul", dj.get("speedMul", 1.0), 0.001)
	defl.minTicks = int(_num("deflect.minTicks", dj.get("minTicks", 1), 1.0))
	defl.safeTicks = int(_num("deflect.safeTicks", dj.get("safeTicks", 0), 0.0))
	if scatter and not (defl.nearMax >= defl.nearMin and defl.farMax >= defl.farMin and defl.nearMin > 0.0):
		_err("deflect: the distance bands must be ordered and above 0")
	mineCap = int(_num("mineCap", j.get("mineCap", 0), 0.0))
	mineGap = _num("mineGap", j.get("mineGap", 0.0), 0.0)
	_loadBallistic(j.get("ballistic", {}))


## shots.json "ballistic" (Game Design's, docs/design/ballistic-shots.md section 5). touchR falls back to the kind's r.
static func _loadBallistic(bj) -> void:
	bal = {}
	balOn = false
	balCrater = {"kinds": {}, "fullE": 0.0, "byEnergy": true, "atFeet": 0.0}
	if not (bj is Dictionary):
		return
	balOn = bj.get("enabled", false) == true
	balPass = bj.get("seekEndsAtPass", true) == true
	balLead = clampf(_num("ballistic.leadShare", bj.get("leadShare", 0.0), 0.0), 0.0, 1.0)
	balStanceFlat = bj.get("stanceIntoFlatOut", true) == true
	balDodgePasses = bj.get("dodgeWindowPasses", true) == true
	var sl: String = String(bj.get("seekLife", "arrivalPlusLife"))
	if sl != "arrivalPlusLife" and sl != "life":
		_err("ballistic.seekLife: \"arrivalPlusLife\" or \"life\"")
	balArrivalLife = sl != "life"
	balGround = bj.get("stoppedByGround", true) == true
	balWater = bj.get("stoppedByWater", true) == true
	var lj = bj.get("lob", {})
	balApex = _num("ballistic.lob.apexBh", lj.get("apexBh", 3.0) if lj is Dictionary else 3.0, 0.0) * 75.0
	if lj is Dictionary and String(lj.get("apexAbove", "higherEnd")) != "higherEnd":
		_err("ballistic.lob.apexAbove: only \"higherEnd\" is known")
	balOverRoof = -1.0
	balTowerLine = 0.0
	if lj is Dictionary and lj.has("overRoofBh"):   # Game Design, 2026-12-02: the lob passes over the roofs between, up to the tower line
		balOverRoof = _num("ballistic.lob.overRoofBh", lj.overRoofBh, 0.0) * 75.0
		balTowerLine = _num("ballistic.lob.towerLineBh", lj.get("towerLineBh"), 0.0) * 75.0
	var cj = bj.get("crater", {})
	if cj is Dictionary:
		for k in cj.get("kinds", []):
			balCrater.kinds[String(k)] = true
		var full: float = _num("ballistic.crater.fullBh", cj.get("fullBh", 2.0), 0.0) * 75.0
		balCrater.fullE = (full / WorldCrater.R_BASE) * (full / WorldCrater.R_BASE)   # World's law: R = R_BASE * sqrt(E)
		balCrater.byEnergy = cj.get("byEnergy", true) == true
		balCrater.atFeet = _num("ballistic.crater.atFeetWithinBh", cj.get("atFeetWithinBh", 1.0), 0.0) * 75.0
	var rows = bj.get("kinds", {})
	if not (rows is Dictionary):
		_err("ballistic.kinds: an object of kind rows is needed")
		return
	for name in rows:
		if String(name).begins_with("_"):
			continue
		var where: String = "ballistic.kinds." + name + "."
		if not kinds.has(name):
			_err(where + " names no shot kind")
			continue
		var r: Dictionary = rows[name]
		var turn: float = _num(where + "turnDeg", r.get("turnDeg", 0.0), 0.0)
		var rad: float = turn * SimMathx.PI / 180.0
		bal[name] = {"gravity": _num(where + "gravity", r.get("gravity", 0.0), 0.0), "drag": _num(where + "drag", r.get("drag", 0.0), 0.0),
			"turn": turn, "touch": _num(where + "touchR", r.get("touchR", kinds[name].r), 0.0), "tc": SimDetMath.cos(rad), "ts": SimDetMath.sin(rad),
			"overFlat": _num(where + "overFlat", r.get("overFlat", 0.0), 0.0)}   # a seeker's speed as a share of its shooter's flat out (0: the kind's own speed)
		if bal[name].drag >= 1.0 or turn >= 90.0:
			_err(where + "drag must be below 1 and turnDeg below 90")
	for k in balCrater.kinds:
		if not kinds.has(k):
			_err("ballistic.crater.kinds: " + k + " is no shot kind")


## The ballistic model is on (the data's switch, or a test's override).
static func ballistic() -> bool:
	_ensure()
	if ballisticOverride >= 0:
		return ballisticOverride == 1
	return balOn


## Ballistic: a kind's speed (units a tick) for shooter f. A row with overFlat flies that share of f's own flat out: the match's flat-out base
## (S.powerFlat, the setup's slider), the growth to his level, his spd, in plain stance (Game Design, section 10: bolt and arc 1.25, charged 1.55, so a
## bolt outpaces an equal rival's flat out by a quarter at every level and setting). A row without one (lob, mine, shard) keeps its kind's speed.
static func balSpeed(S: SimState, kind: String, f) -> float:
	var row: Dictionary = bal[kind]
	if float(row.overFlat) > 0.0 and f != null and S != null:
		return float(row.overFlat) * flatOut(S, f) / TPS
	return float(kinds[kind].speed)


## A fighter's own flat out, units a second: the level's top speed in plain stance (section 10), whatever stance he holds.
static func flatOut(S: SimState, f) -> float:
	return float(S.powerFlat) * SimDetMath.pow(SimPower.flatGrowth, SimPower.level(f)) * float(f.spd)


## Section 10's two rules outside the shot, read by power.gd, fighter.gd and the director: both hold as before unless the model is on and its
## data turns them off.
static func stanceIntoFlatOut() -> bool:
	return not ballistic() or balStanceFlat


static func dodgeWindowPasses() -> bool:
	return not ballistic() or balDodgePasses


## This shot flies by the ballistic model: the model on, its kind has a row, and it is not a mine or a wild deflected shot (step 5).
static func _bal(sh) -> bool:
	return ballistic() and bal.has(sh.kind) and sh.mode != MINE and not sh.wild


static func dataHash() -> String:
	_ensure()
	return _hash


static func errors() -> Array:
	_ensure()
	return _errors


static func _err(msg: String) -> void:
	_errors.append(msg)
	push_error("SimShots: " + msg)


static func _num(where: String, x, lo: float) -> float:
	if not (x is float or x is int) or float(x) < lo:
		_err(where + ": must be a number of at least " + str(lo) + ", got " + str(x))
		return lo
	return float(x)


# ---------------------------------------------------------------- firing

## A new match (sim.gd newMatch).
static func reset(S: SimState) -> void:
	_ensure()
	S.shots = []
	S.shotSeq = 0


## Fire a shot of the kind for the fighter in slot owner. o chooses how it travels and may override what the kind gives:
##   "target": slot     SEEK that fighter (it arrives within arriveTicks, at the kind's speed if that is sooner)
##   "ux", "uy"         LINE along this direction (it need not be a unit vector)
##   "px", "py"         LOB to this point
##   "power", "dmg"     the trade strength and the damage a plain hit does (the kind's own by default)
##   "group"            a number shared by the shots of one volley, so it counts once (0: none)
##   "x", "y", "z"      where it starts (the owner's centre by default)
##   "aim": slot        LINE at where that fighter's centre is now (it does not follow him)
##   "spread": slope    the spray cone: the aim is off by up to this slope either side (0.1 is about 6 degrees, 0.32 about
##                      18), by a seeded draw. A straight shot leaves along the turned direction. A seeking shot still
##                      seeks, aimed beside its target by the distance times that draw: it lands only if that is within
##                      reach of him, and otherwise passes him and flies on
##   "ground": true     a mine rests on the ground under where it is laid (else it hovers there)
## A mine kind (it has a mine block in the data) is laid, not fired: it stays put. One too near another mine (mineGap)
## is refused; one more than mineCap fizzles its owner's oldest. Mines count toward the cap.
## Returns the shot, or null when the cap is reached, the kind is unknown or a mine is too near another (the press is then
## spent without a shot).
static func fire(S: SimState, owner: int, kind: String, o: Dictionary = {}):
	_ensure()
	if not kinds.has(kind) or S.shots.size() >= cap:
		return null
	var kd: Dictionary = kinds[kind]
	var f = S.fighters[owner]
	var sh := SimState.Shot.new()
	S.shotSeq += 1
	sh.id = S.shotSeq
	sh.owner = owner
	sh.kind = kind
	sh.x = SimWrap.wrap(float(o.get("x", f.x)))
	sh.y = float(o.get("y", f.y + chest))
	sh.z = float(o.get("z", f.z))
	sh.power = float(o.get("power", kd.power))
	sh.dmg = float(o.get("dmg", kd.dmg))
	sh.group = int(o.get("group", 0))
	sh.fresh = true
	var sps: float = kd.speed * TPS   # units a second
	if ballistic() and bal.has(kind) and kd.mine == null:
		sps = balSpeed(S, kind, f) * TPS   # ballistic: its row's speed, by its shooter's level
	# the spray: a seeded draw in [-1, 1) times the slope, from the match seed and the shot's id (no stream is read)
	var off: float = 0.0
	if o.has("spread"):
		off = float(o.spread) * (SimRng.keyed(int(S.game.seed), "shot.spray", sh.id) * 2.0 - 1.0)
	if kd.mine != null:
		sh.mode = MINE
		sh.ground = o.get("ground", false) == true
		if sh.ground:
			sh.y = WorldTerrain.groundY(S, sh.x) + kd.r
		var own: Array = []
		for q in S.shots:
			if q.mode != MINE or q.dead:
				continue
			var gx: float = SimWrap.sdx(sh.x, q.x)
			var gy: float = q.y - sh.y
			if gx * gx + gy * gy < mineGap * mineGap and absf(q.z - sh.z) < mineGap:
				S.shotSeq -= 1
				return null
			if q.owner == owner:
				own.append(q)
		if own.size() >= mineCap:
			if mineCap <= 0:
				S.shotSeq -= 1
				return null
			end(S, own[0], "life")   # his oldest fizzles
		sh.left = int(kd.lifeTicks)
		sh.total = sh.left
		sh.arm = int(kd.mine.armTicks)
	elif o.has("target"):
		sh.mode = SEEK
		sh.tgt = int(o.target)
		var t = S.fighters[sh.tgt]
		var tdx: float = SimWrap.sdx(sh.x, t.x)
		var tdy: float = t.y + chest - sh.y
		sh.ax = -tdy * off   # beside the target, across the line of fire: the cone widens with the distance
		sh.ay = tdx * off
		sh.left = _seekTicks(sh, t, kd.speed)
		sh.total = sh.left
		sh.vx = (tdx + sh.ax) / (float(sh.left) / TPS)
		sh.vy = (tdy + sh.ay) / (float(sh.left) / TPS)
		if _bal(sh):
			_aimSeek(sh, t, tdx + sh.ax, tdy + sh.ay, sps, o.get("stick"))
	elif o.has("px") or (o.has("lobAt") and ballistic() and bal.has(kind)):
		sh.mode = LOB
		sh.x0 = sh.x
		sh.y0 = sh.y
		if o.has("px"):
			sh.px = SimWrap.wrap(float(o.px))
			sh.py = float(o.get("py", sh.y))
		sh.arc = kd.lobArc
		sh.left = int(kd.lobTicks)
		sh.total = sh.left
		if _bal(sh):
			if not o.has("px"):
				_aimLob(S, sh, S.fighters[int(o.lobAt)], float(o.get("landDx", 0.0)))
			_solveLob(S, sh)
	else:
		sh.mode = LINE
		var ux0: float = float(o.get("ux", f.face))
		var uy0: float = float(o.get("uy", 0.0))
		if o.has("aim"):
			var at = S.fighters[int(o.aim)]
			ux0 = SimWrap.sdx(sh.x, at.x)
			uy0 = at.y + chest - sh.y
		var ux: float = ux0 - uy0 * off   # the spray turns the direction by the slope
		var uy: float = uy0 + ux0 * off
		var d: float = SimDetMath.hypot(ux, uy)
		if d <= 0.0:
			ux = f.face
			uy = 0.0
			d = 1.0
		sh.vx = ux / d * sps
		sh.vy = uy / d * sps
		sh.left = int(kd.lifeTicks)
		sh.total = sh.left
	S.shots.append(sh)
	SimFx.shotFire(S, sh)
	return sh


## Ballistic: a seeker's launch. Along the solved lead for its target's velocity (where a shot at this speed meets him if he keeps it; his place now
## when it cannot catch him), or along the stick's line when one is given, helped onto the lead by up to 15 degrees. dx, dy: from the shot to its
## aim point on him (the spray's offset in). Its `left` is the solved flight time in ticks; its life is that plus its kind's lifeTicks (seekLife
## "arrivalPlusLife"), or lifeTicks alone ("life").
static func _aimSeek(sh, t, dx: float, dy: float, sps: float, stick) -> void:
	var ld: Array = _lead(dx, dy, float(t.vx), float(t.vy), sps)
	var lx: float = float(ld[0])
	var ly: float = float(ld[1])
	var ll: float = SimDetMath.hypot(lx, ly)
	var ux: float = lx / ll if ll > 0.0 else float(sh.vx)
	var uy: float = ly / ll if ll > 0.0 else float(sh.vy)
	if stick is Array and stick.size() == 2 and SimDetMath.hypot(float(stick[0]), float(stick[1])) > 0.0:
		var sl: float = SimDetMath.hypot(float(stick[0]), float(stick[1]))
		var sx: float = float(stick[0]) / sl
		var sy: float = float(stick[1]) / sl
		var hr: float = BAL_HELP_DEG * SimMathx.PI / 180.0
		if sx * ux + sy * uy < SimDetMath.cos(hr):   # outside the help: the stick's line, turned 15 degrees toward the lead
			var sg: float = 1.0 if sx * uy - sy * ux > 0.0 else -1.0
			var cs: float = SimDetMath.cos(hr)
			var sn: float = SimDetMath.sin(hr) * sg
			ux = sx * cs - sy * sn
			uy = sx * sn + sy * cs
	var ul: float = SimDetMath.hypot(ux, uy)
	if ul > 0.0:
		sh.vx = ux / ul * sps
		sh.vy = uy / ul * sps
	sh.left = maxi(1, int(ceil(ll / (sps / TPS)))) if ll > 0.0 else 1   # the solved flight time at the fire, in ticks
	sh.total = sh.left
	sh.life = int(kinds[sh.kind].lifeTicks) + (sh.left if balArrivalLife else 0)   # seekLife: it reaches him from any range in view (E7 under the switch), then has its kind's life to spare


## The solved lead: from a shot at speed sps (units a second) to a point (dx, dy) away that moves at (tvx, tvy), the offset to where they meet if
## both keep on; the point itself when the shot cannot catch it.
static func _lead(dx: float, dy: float, tvx: float, tvy: float, sps: float) -> Array:
	var a: float = tvx * tvx + tvy * tvy - sps * sps
	var b: float = 2.0 * (dx * tvx + dy * tvy)
	var c: float = dx * dx + dy * dy
	var tt: float = -1.0
	if absf(a) < 1e-9:
		if b < 0.0:
			tt = -c / b
	else:
		var disc: float = b * b - 4.0 * a * c
		if disc >= 0.0:
			var q: float = sqrt(disc)
			var t1: float = (-b - q) / (2.0 * a)
			var t2: float = (-b + q) / (2.0 * a)
			tt = minf(t1, t2) if minf(t1, t2) > 0.0 else maxf(t1, t2)
	if tt > 0.0:
		return [dx + tvx * tt, dy + tvy * tt]
	return [dx, dy]


## Ballistic: a lob at fighter t lands where he will be at its landing if he keeps his velocity (his chest), landDx further along x (a lean).
## The flight's time depends on the heights only (and, with lob.overRoofBh, on the roofs between), so a few rounds settle it.
static func _aimLob(S: SimState, sh, t, landDx: float) -> void:
	var g: float = SimFighter.DROP_GRAV * float(bal[sh.kind].gravity)
	var tt: float = 0.0
	for k in range(8):
		var py: float = float(t.y) + chest + float(t.vy) * tt
		if g <= 0.0:
			break
		var top: float = _lobTop(S, sh, SimWrap.wrap(float(t.x) + float(t.vx) * tt + landDx), py)
		tt = sqrt(2.0 * (top - sh.y) / g) + sqrt(2.0 * (top - py) / g)
	sh.px = SimWrap.wrap(float(t.x) + float(t.vx) * tt + landDx)
	sh.py = float(t.y) + chest + float(t.vy) * tt


## Ballistic: a lob's launch, solved so the arc under its gravity peaks at _lobTop (lob.apexBh above the higher of its two ends, or higher to
## pass over the roofs between) and comes down on its point. The flight's ticks go in `left` (and `total`); it lands where it meets the ground
## or the water; its life runs out at twice that, plus its kind's.
static func _solveLob(S: SimState, sh) -> void:
	var g: float = SimFighter.DROP_GRAV * float(bal[sh.kind].gravity)
	var dx: float = SimWrap.sdx(sh.x, sh.px)
	if g <= 0.0:   # no gravity: a straight line at its kind's speed
		var d: float = SimDetMath.hypot(dx, sh.py - sh.y)
		var sps: float = kinds[sh.kind].speed * TPS
		sh.vx = dx / d * sps if d > 0.0 else 0.0
		sh.vy = (sh.py - sh.y) / d * sps if d > 0.0 else 0.0
		sh.left = maxi(1, int(ceil(d / kinds[sh.kind].speed))) if d > 0.0 else 1
	else:
		var top: float = _lobTop(S, sh, sh.px, sh.py)
		var up: float = sqrt(2.0 * g * (top - sh.y))
		var tt: float = up / g + sqrt(2.0 * (top - sh.py) / g)   # up to the top, then down to the point
		sh.vx = dx / tt
		sh.vy = up
		sh.left = maxi(1, int(ceil(tt * TPS)))
	sh.total = sh.left
	sh.life = sh.left * 2 + int(kinds[sh.kind].lifeTicks)


## Ballistic: the top of a lob's arc from where it is to (x1, y1) (Game Design, docs/design/ballistic-shots.md, "The lob and a tower"; as built, C).
## lob.apexBh above the higher end. With lob.overRoofBh and structures on, higher if it must be to pass overRoofBh over every roof between:
##   - between: a standing building in reach of the shot's depth (WorldStructures.Z_REACH, as _building's), whose footprint at that depth (a
##     turned one's as drawn, SimBox), widened by the lob's touch, meets the stretch from here to x1, and whose own height (b.h) is no more than
##     lob.towerLineBh (LOB_LINE_TOL over it). A taller one is a tower: the lob doesn't rise over it, and _building stops it there;
##   - the arc through both ends is y(s) = y0 + a s + k s (d - s) along the throw (s from here, d the stretch, a the chord's slope), its curvature
##     k = g / (2 vx^2) = ((sqrt(top - y0) + sqrt(top - y1)) / d)^2 for a top; it's lowest over a footprint at its two edges, so each edge asks k
##     to be at least (roof + overRoofBh - y0 - a s) / (s (d - s)), and the top is y0 + (a + k d)^2 / (4 k) for the largest;
##   - it never rises above towerLineBh plus overRoofBh over the highest ground those buildings stand on: a house too close to an end, which
##     would ask for a mortar, stays cover.
## With no overRoofBh, or no building between, the same sum as ever, to the bit.
static func _lobTop(S: SimState, sh, x1: float, y1: float) -> float:
	var top: float = maxf(sh.y, y1) + maxf(balApex, 1.0)
	if balOverRoof < 0.0 or not structures or S.buildings.is_empty():
		return top
	var dx: float = SimWrap.sdx(sh.x, x1)
	var d: float = absf(dx)
	if d < 2.0:   # straight up and down: no stretch to pass over
		return top
	var sg: float = 1.0 if dx > 0.0 else -1.0
	var tr: float = float(bal[sh.kind].touch)
	var y0: float = sh.y
	var a: float = (y1 - y0) / d
	var k0: float = (sqrt(top - y0) + sqrt(top - y1)) / d
	k0 = k0 * k0
	var k: float = k0
	var cap: float = -INF
	for bi in WorldStructures.near(S, SimWrap.wrap(sh.x + dx * 0.5), d * 0.5 + tr):
		var b = S.buildings[bi]
		if not b.alive or float(b.h) > balTowerLine + LOB_LINE_TOL:
			continue   # fallen, or a tower: cover the lob doesn't rise over
		var sq: bool = SimBox.square(b)
		if absf(sh.z - b.z) - (b.d * 0.5 if sq else SimBox.halfZ(b)) > WorldStructures.Z_REACH:
			continue
		var lo: float = -(b.w * 0.5 + tr)
		var hi: float = b.w * 0.5 + tr
		if not sq:
			SimBox.span(b, sh.z, tr, tr)
			lo = SimBox.lo
			hi = SimBox.hi
		var c0: float = SimWrap.sdx(sh.x, b.x) * sg
		var e0: float = c0 + (lo if sg > 0.0 else -hi)   # its footprint along the throw
		var e1: float = c0 + (hi if sg > 0.0 else -lo)
		if e1 < 0.0 or e0 > d:
			continue
		var base: float = WorldStructures.baseY(S, b)
		var over: float = base + WorldStructures.curH(b) + balOverRoof
		cap = maxf(cap, base + balTowerLine + LOB_LINE_TOL + balOverRoof)
		var s0: float = clampf(e0, 1.0, d - 1.0)
		var s1: float = clampf(e1, 1.0, d - 1.0)
		k = maxf(k, (over - y0 - a * s0) / (s0 * (d - s0)))
		k = maxf(k, (over - y0 - a * s1) / (s1 * (d - s1)))
	if k <= k0:
		return top
	var ak: float = a + k * d
	return maxf(top, minf(y0 + ak * ak / (4.0 * k), cap))


## Whole ticks for a shot to reach fighter t at the given speed (units a tick): at least 1, at most arriveTicks.
static func _seekTicks(sh, t, speed: float) -> int:
	var dist: float = SimDetMath.hypot(SimWrap.sdx(sh.x, t.x), t.y + chest - sh.y)
	return int(clampf(ceil(dist / speed), 1.0, float(arriveTicks)))


## A perfect block or a swat deflects a shot (newOwner: the slot that deflected it). The caller reports the deflect itself
## (a shot_hit with its own outcome).
## With deflect.scatter the shot flies wild: an arc to a seeded spot on the ground, in the near band or (farChance) the far
## one, on the side away from the shooter (awayChance) or toward him, never launched within 30 degrees of the line back to
## him. It stays the shooter's (he answers for what it does), it can hit either fighter or a building on the way (the
## deflector not for safeTicks), and World's blast goes off where it lands. shot_deflect says where it is going.
## Without scatter it flies back: it becomes newOwner's and seeks its old owner, at its kind's speed.
static func deflect(S: SimState, sh, newOwner: int) -> void:
	if scatter:
		var seed: int = int(S.game.seed)
		var key: int = sh.id * 16 + (sh.deflected & 15)
		var far: bool = SimRng.keyed(seed, "shot.deflect.far", key) < defl.farChance
		var u: float = SimRng.keyed(seed, "shot.deflect.dist", key)
		var dist: float = (defl.farMin + (defl.farMax - defl.farMin) * u) if far else (defl.nearMin + (defl.nearMax - defl.nearMin) * u)
		var shooter = S.fighters[sh.owner] if sh.owner >= 0 else SimCross.shooter(S, sh)
		var tx: float = SimWrap.sdx(sh.x, shooter.x)   # the line back to the shooter
		var ty: float = shooter.y + chest - sh.y
		var tl: float = SimDetMath.hypot(tx, ty)
		var away: float = 1.0 if tx < 0.0 else (-1.0 if tx > 0.0 else -S.fighters[newOwner].face)
		var side: float = away if SimRng.keyed(seed, "shot.deflect.side", key) < defl.awayChance else -away
		# the first launch that is not back at the shooter: the drawn side, the other side, then each without the arc
		var bestC: float = 2.0
		var bSide: float = side
		var bArc: float = 0.0
		for c in range(4):
			var cs: float = side if (c & 1) == 0 else -side
			var ca: float = dist * (defl.arcFar if far else defl.arcNear) if c < 2 else 0.0
			var lx: float = cs * dist
			var ly: float = _landY(S, SimWrap.wrap(sh.x + lx)) - sh.y + 4.0 * ca
			var ll: float = SimDetMath.hypot(lx, ly)
			var cosv: float = (lx * tx + ly * ty) / (ll * tl) if ll > 0.0 and tl > 0.0 else -1.0
			if cosv < bestC:
				bestC = cosv
				bSide = cs
				bArc = ca
			if cosv <= defl.backCos:
				break
		sh.mode = LOB
		sh.tgt = -1
		sh.ax = 0.0
		sh.ay = 0.0
		sh.x0 = sh.x
		sh.y0 = sh.y
		sh.px = SimWrap.wrap(sh.x + bSide * dist)
		sh.py = _landY(S, sh.px)
		sh.arc = bArc
		sh.left = maxi(defl.minTicks, int(ceil(SimDetMath.hypot(dist, sh.py - sh.y) / (defl.speedMul * kinds[sh.kind].speed))))
		sh.total = sh.left
		sh.deflected += 1
		sh.wild = true
		sh.safe = newOwner
		sh.safeT = defl.safeTicks
		sh.passed = 0
		sh.lastB = -1
		SimFx.shotDeflect(S, sh, newOwner, float(sh.left) / TPS)
		return
	if sh.owner < 0:   # 2v2: a shot from outside goes back the way it came, his now: over there it can meet its shooter's team
		sh.owner = newOwner
		sh.from = ""
		sh.mode = LINE
		sh.tgt = -1
		sh.vx = -sh.vx
		sh.vy = -sh.vy
		sh.left = int(kinds[sh.kind].lifeTicks)
		sh.total = sh.left
		sh.deflected += 1
		sh.passed = 0
		return
	var old: int = sh.owner
	sh.owner = newOwner
	sh.mode = SEEK
	sh.tgt = old
	sh.left = _seekTicks(sh, S.fighters[old], kinds[sh.kind].speed)
	sh.total = sh.left
	sh.deflected += 1
	sh.passed = 0
	if _bal(sh):   # ballistic: sent back the way it came, it seeks its old owner by its turn rate, with a fresh life (step 5 reflects it properly)
		sh.vx = -sh.vx
		sh.vy = -sh.vy
		sh.life = int(kinds[sh.kind].lifeTicks)


## A seeking shot loses its target (a dodge, or the director's call): it flies on as a straight shot at its last
## velocity, for the kind's life, and from then on the ground and the water stop it like any straight shot.
static func release(_S: SimState, sh) -> void:
	var kd: Dictionary = kinds[sh.kind]
	if _bal(sh):   # ballistic: it flies on along its line, for what is left of its life (a straight shot's `left` is its life)
		sh.mode = LINE
		sh.tgt = -1
		sh.left = maxi(sh.life, 1)
		sh.total = maxi(sh.total, sh.left)
		return
	if SimDetMath.hypot(sh.vx, sh.vy) <= 0.0:   # released before it moved: straight ahead of its owner
		sh.vx = (_S.fighters[sh.owner] if sh.owner >= 0 else SimCross.shooter(_S, sh)).face * kd.speed * TPS
		sh.vy = 0.0
	sh.mode = LINE
	sh.tgt = -1
	sh.left = int(kd.lifeTicks)
	sh.total = sh.left


## End a shot now (the director, or a rule here). cause: hit, clash, ground, water, life, or the caller's own word.
static func end(S: SimState, sh, cause: String) -> void:
	if sh.dead:
		return
	sh.dead = true
	SimFx.shotEnd(S, sh, cause)


# ---------------------------------------------------------------- the hooks other owners fill

## A shot has met a fighter. Returns true if the shot ends there. The rule here is the plain one: its damage, and it
## ends. The director's blasts replace this body with their own (guard, the perfect block's deflect, the dodge).
## sh may be a mine (mode MINE: every fighter within its blast is offered, and the mine ends whatever is returned).
## f may be the shot's own owner (his wild shot, or his own mine's blast): that case takes the plain rule here and is not
## handed to the director, whose rule reads the owner as the attacker (a knock-back, a barrage, a finisher).
static func hitFighter(S: SimState, sh, f) -> bool:
	var own = S.fighters[sh.owner] if sh.owner >= 0 else null   # null: a shot from outside (2v2, sim/core/cross.gd)
	if f != own and (SimDir.blastRules(S) or (own == null and SimDir.blastBy(SimCross.shooter(S, sh)))):
		return SimDir.blastHit(S, sh, f)   # the director's blast rules: the dodge, the perfect block's deflect, the guard, a charge
	var dmg: float = sh.dmg
	if sh.mode == MINE and f == own:
		dmg *= kinds[sh.kind].mine.ownShare
	SimDamage.hurt(S, f, dmg, own if own != null else SimCross.shooter(S, sh), "spread", "blast", "", true)
	if S.hitstopOn:
		SimHitstop.hold(S, "light")   # a shot names its weight, or it holds nothing
	SimFx.shotHit(S, sh, f, "hit")
	return true


## A straight or lobbed shot has met a standing building (b, of S.buildings) at its position, on the building's face.
## Returns true if the shot ends there. The rule here ends it and does the building nothing; World fills in what a shot of
## this kind and power does to it (and may return false for a shot that levels the building and flies on).
static func hitStructure(S: SimState, sh, b) -> bool:
	WorldBlast.shotBuilding(S, sh.owner, sh.kind, sh.power, b, sh.x, sh.y, sh.z, sh.vx, sh.vy, WorldBlast.chargeOf(sh), outsider(S, sh))   # World: the shot's hit on the building (the wear pool, the floors, one building at most)
	return true


## Who fired a shot from outside (owner -1): its shooter, in another fight (SimCross.shooter), for World's blast to read
## his tier and make him the cause, as for his own shots there. null for a shot of the fight's own, which World reads by
## its slot. (Mines never come from outside.)
static func outsider(S: SimState, sh):
	return SimCross.shooter(S, sh) if sh.owner < 0 else null


## Set a mine off: it blows after its fuse, the shot's for cause shot and the body's for any other (delay: after that many
## ticks instead, as a chain passes). cause: fighter, shot, blow or chain;
## slot: who set it off, or -1. Returns false, and nothing happens, for a mine already set off, or one not armed yet
## (only another mine's blast sets off an unarmed mine). The director calls this for a blow landed on a mine.
static func trip(S: SimState, sh, cause: String, slot: int = -1, delay: int = -1) -> bool:
	if sh.mode != MINE or sh.dead or sh.fuse >= 0 or (sh.arm > 0 and cause != "chain"):
		return false
	var md: Dictionary = kinds[sh.kind].mine
	sh.fuse = delay if delay >= 0 else int(md.fuseShotTicks if cause == "shot" else md.fuseBodyTicks)
	SimFx.mineTrip(S, sh, cause, slot, float(sh.fuse) / TPS)
	return true


## Set off every armed mine within r of a point (a blow's contact, a blast). Returns how many.
static func tripNear(S: SimState, x: float, y: float, r: float, cause: String, slot: int = -1) -> int:
	var c: int = 0
	for sh in S.shots:
		if sh.mode != MINE or sh.dead or sh.fuse >= 0:
			continue
		var dx: float = SimWrap.sdx(x, sh.x)
		var dy: float = sh.y - y
		if dx * dx + dy * dy <= r * r and trip(S, sh, cause, slot):
			c += 1
	return c


## A mine blows: every fighter within its blast radius (grown by the owner's tier) is offered the hit (hitFighter: the plain
## rule gives its owner the owner's share), World's blast goes off at the spot, and the mines within the chain radius (the
## same at every tier) follow, nearest first, one chain delay apart.
static func _explode(S: SimState, sh) -> void:
	var md: Dictionary = kinds[sh.kind].mine
	var grow: float = md.tierR[clampi(int(S.fighters[sh.owner].tier), 1, 4) - 1]
	var rr: float = md.blastR * grow * md.blastR * grow
	if S.game.ko == null or (S.stage != null and S.stage.cross):   # 2v2: a fight with a KO keeps its standing winner
		for f in S.fighters:
			if f.state == "intro" or f.out:
				continue
			if S.hordeOn and f != S.fighters[sh.owner] and SimHorde.side(S, S.fighters.find(f)) == SimHorde.side(S, sh.owner):
				continue   # the horde: a mine's blast passes its layer's partner
			var dx: float = SimWrap.sdx(sh.x, f.x)
			var dy: float = f.y + chest - sh.y
			if dx * dx + dy * dy <= rr:
				hitFighter(S, sh, f)
		if S.stage != null and S.stage.cross:
			SimCross.blast(S, sh, rr)   # 2v2: the other fight's enemies in its blast
	hitWorld(S, sh, "mine")
	var cr: float = md.chainR * md.chainR
	var near: Array = []   # [distance squared, the mine], nearest first, ties in the order they were laid
	for q in S.shots:
		if q == sh or q.mode != MINE or q.dead or q.fuse >= 0:
			continue
		var qx: float = SimWrap.sdx(sh.x, q.x)
		var qy: float = q.y - sh.y
		var d2: float = qx * qx + qy * qy
		if d2 > cr or absf(q.z - sh.z) > md.chainR:
			continue
		var at: int = near.size()
		while at > 0 and near[at - 1][0] > d2:
			at -= 1
		near.insert(at, [d2, q])
	for n in range(near.size()):
		trip(S, near[n][1], "chain", sh.owner, int(md.chainTicks) * (n + 1))
	end(S, sh, "mine")


## Where a falling shot lands at x: the ground, or the water over it.
static func _landY(S: SimState, x: float) -> float:
	return maxf(WorldTerrain.groundY(S, x), WorldWater.surfaceAt(S, x))


## The first standing building in reach of the shot's depth (WorldStructures.Z_REACH, as for any blast) that the tick's
## movement (mx, my, ending at the shot's position) enters, or -1. The shot is moved to the crossing. A building the
## movement starts inside is not met: a shot fired from within one, or released there, flies out of it.
static func _building(S: SimState, sh, mx: float, my: float, rad: float) -> int:
	if S.buildings.is_empty():
		return -1
	var x0: float = sh.x - mx
	var y0: float = sh.y - my
	var best: int = -1
	var bt: float = 2.0
	var ylo: float = minf(y0, sh.y) - rad
	var xm: float = SimWrap.wrap(x0 + mx * 0.5)   # the middle of the movement, and its half length with the radius
	var hx: float = absf(mx) * 0.5 + rad
	var zr: float = WorldStructures.Z_REACH
	var half: float = SimConst.HALF
	for bi in WorldStructures.near(S, xm, hx):
		var b = S.buildings[bi]
		var cm: float = b.x - xm   # (the shortest arc, written out: most of the buildings near are rejected here)
		if cm > half:
			cm -= SimConst.W
		elif cm < -half:
			cm += SimConst.W
		var sq: bool = SimBox.square(b)   # turned (SimBox): its footprint as drawn; square, the same sums as ever
		var hw: float = b.w * 0.5 + rad if sq else SimBox.halfX(b) + rad
		if absf(cm) > hw + hx:
			continue
		# World's rule for a blast: the building's nearest face is within Z_REACH in depth of the shot
		if absf(sh.z - b.z) - (b.d * 0.5 if sq else SimBox.halfZ(b)) > zr or not b.alive or bi == sh.lastB:
			continue
		var lo: float = -hw   # where the shot's line at its depth is inside the footprint, from its centre (a turned one's narrower at most depths)
		var hi: float = hw
		if not sq:
			SimBox.span(b, sh.z, rad, rad)
			lo = SimBox.lo
			hi = SimBox.hi
		var cx: float = cm + mx * 0.5   # the building's centre from the segment's start
		# the segment against the box, in x and then in y (the slab test), for the time t0 it enters
		var t0: float = 0.0
		var t1: float = 1.0
		if mx > 0.0 or mx < 0.0:
			var ta: float = (cx + lo) / mx
			var tb: float = (cx + hi) / mx
			t0 = maxf(t0, minf(ta, tb))
			t1 = minf(t1, maxf(ta, tb))
		elif -cx < lo or -cx > hi:
			continue
		if t0 > t1:
			continue
		if ylo > WorldTerrain.groundY(S, b.x) + b.h + 200.0:   # well above it (World's cheap reject: the ground at its centre, its full height, a heap's worth)
			continue
		var base: float = WorldStructures.baseY(S, b)
		var top: float = base + WorldStructures.curH(b) + rad
		if my > 0.0 or my < 0.0:
			var tc: float = (base - y0) / my
			var td: float = (top - y0) / my
			t0 = maxf(t0, minf(tc, td))
			t1 = minf(t1, maxf(tc, td))
		elif y0 < base or y0 > top:
			continue
		if t0 > t1 or t0 <= 0.0:   # (t0 of 0: it starts inside this one, fired or let pass in there. Only entering counts)
			continue
		if t0 < bt:
			bt = t0
			best = bi
	if best >= 0:
		sh.x = SimWrap.wrap(x0 + mx * bt)
		sh.y = y0 + my * bt
	return best


## A shot has met the world at its position (cause: ground or water; mine for a mine's blast, which may be in the air).
## Nothing happens here beyond its end; World adds what a blast does to the ground, the water and the structures around it.
static func hitWorld(S: SimState, sh, cause: String) -> void:
	if cause == "mine":
		WorldBlast.mineBlast(S, sh.owner, sh.x, sh.y, sh.z)   # a mine's blast, on the ground or hanging in the air (the bowl fades with the height)
		return
	WorldBlast.shotHit(S, sh.owner, sh.kind, sh.x, sh.y, sh.z, sh.vx, sh.vy, cause, WorldBlast.chargeOf(sh), 1, outsider(S, sh), craterOf(S, sh, cause) if _bal(sh) else -1.0)   # World's blast on the ground, the structures and the water; cause "air" for a burst where the shot's life ran out


## Ballistic: the energy of the crater this shot digs where it ends (World's shotHit digs by it; 0 digs none). Only crater.kinds dig, and only on
## the ground. A full one's radius is crater.fullBh; byEnergy, the shot's share of a full one's damage scales the energy (a tapped heavy, a Driver
## level), and World's own tier and level factor stays on top (its craterEnergy at full charge over the kind's craterE).
static func craterOf(S: SimState, sh, cause: String) -> float:
	if cause != "ground" or not balCrater.kinds.has(sh.kind):
		return 0.0
	var share: float = 1.0
	if balCrater.byEnergy:
		share = clampf(sh.dmg / maxf(float(kinds[sh.kind].dmg) * SimDir.shotScale(), 0.000001), 0.0, 4.0)
	var f = S.fighters[sh.owner] if sh.owner >= 0 else SimCross.shooter(S, sh)
	var k: Dictionary = WorldBlast.data().get("kinds", {}).get(sh.kind, {})
	var lift: float = 1.0
	if not k.is_empty() and float(k.get("craterE", 0.0)) > 0.0 and f != null:
		lift = WorldBlast.craterEnergy(S, f, k, 1.0) / float(k.craterE)
	return float(balCrater.fullE) * share * lift


# ---------------------------------------------------------------- the step

## One live tick (SimCore.step, after the director and the beams): every shot moves, opposing shots that meet trade, a
## shot that hits a mine sets it off, and each shot is tested against the fighters, the buildings, the ground and the
## water, in the order they were fired. A mine's timers run, a rival near an armed one sets it off, and it blows.
## Ballistic shots read the near field, the ground and water the view draws, so a shot obeys what the player sees (the far
## field's coarse bake stood 30 to 40 units off it at a shore, and a bolt ran "through" water it was drawn passing over).
## Today's shots keep the far read they always had, so the golden doesn't move while the switch is off.
static func step(S: SimState, dt: float) -> void:
	var far: bool = not ballistic()
	if far:
		SimField.far()
	_stepRead(S, dt)
	if far:
		SimField.near()


static func _stepRead(S: SimState, dt: float) -> void:
	if S.shots.is_empty():
		return
	var n: int = S.shots.size()
	var mx := PackedFloat64Array()   # this tick's movement per shot (x unwrapped)
	var my := PackedFloat64Array()
	mx.resize(n)
	my.resize(n)
	var rad := PackedFloat64Array()  # each shot's radius
	rad.resize(n)
	var arrived: Array = []
	arrived.resize(n)
	var cut := PackedInt32Array()   # ballistic: what stopped the tick's path (1 the ground, 2 the water; 0 nothing)
	cut.resize(n)
	for i in range(n):
		var sh = S.shots[i]
		arrived[i] = false
		mx[i] = 0.0
		my[i] = 0.0
		rad[i] = kinds[sh.kind].r if not _bal(sh) else float(bal[sh.kind].touch)
		cut[i] = 0
		if sh.inT == S.tick:   # 2v2: come over from another fight this tick: it starts on the next
			continue
		if sh.fresh or sh.dead:   # fired this tick: it starts to move on the next
			sh.fresh = false
			continue
		if sh.mode == MINE:   # it stays put (a ground mine on the ground as it is now): its timers run
			if sh.ground:
				sh.y = WorldTerrain.groundY(S, sh.x) + rad[i]
			if sh.arm > 0:
				sh.arm -= 1
			if sh.fuse > 0:
				sh.fuse -= 1
			sh.left -= 1
			arrived[i] = sh.left <= 0
			continue
		var ox: float = sh.x
		var oy: float = sh.y
		if _bal(sh):
			var fl: Array = _fly(S, sh, dt)
			arrived[i] = bool(fl[1])
			var cu: Array = _cutPath(S, ox, oy, float(fl[0]), sh.y - oy, sh.z)   # where the tick's path first meets the ground or the water
			cut[i] = int(cu[0])
			if cut[i] != 0:
				sh.x = SimWrap.wrap(ox + float(fl[0]) * float(cu[1]))
				sh.y = oy + (sh.y - oy) * float(cu[1])
			mx[i] = SimWrap.sdx(ox, sh.x) if cut[i] != 0 else float(fl[0])
			my[i] = sh.y - oy
			continue
		if sh.mode == LINE:
			sh.x = SimWrap.wrap(sh.x + sh.vx * dt)
			sh.y += sh.vy * dt
			mx[i] = sh.vx * dt
			arrived[i] = sh.left <= 1
		elif sh.mode == SEEK:
			var t = S.fighters[sh.tgt]
			var k: float = 1.0 / float(maxi(sh.left, 1))
			var dx: float = (SimWrap.sdx(sh.x, t.x) + sh.ax) * k   # (the spray's offset: it aims beside him)
			var dy: float = (t.y + chest + sh.ay - sh.y) * k
			sh.x = SimWrap.wrap(sh.x + dx)
			sh.y += dy
			sh.vx = dx / dt
			sh.vy = dy / dt
			mx[i] = dx
			arrived[i] = sh.left <= 1
		else:
			var p: float = 1.0 - float(maxi(sh.left - 1, 0)) / float(maxi(sh.total, 1))
			var nx: float = SimWrap.wrap(sh.x0 + SimWrap.sdx(sh.x0, sh.px) * p)
			var ny: float = sh.y0 + (sh.py - sh.y0) * p + sh.arc * 4.0 * p * (1.0 - p)
			mx[i] = SimWrap.sdx(ox, nx)
			sh.vx = mx[i] / dt
			sh.vy = (ny - oy) / dt
			sh.x = nx
			sh.y = ny
			arrived[i] = sh.left <= 1
		sh.left -= 1
		my[i] = sh.y - oy
	# trades: opposing shots whose paths come within their radii this tick. Only pairs of different owners are walked
	# (each owner's shots in firing order), from the positions at the tick's start, kept in arrays for the inner loop.
	var xf: bool = S.stage != null and S.stage.cross   # 2v2: the other fight's bodies and beams too (sim/core/cross.gd)
	var gone: Array = []                                # ... and the shots that went over to it
	var mine: Array = [PackedInt32Array(), PackedInt32Array()]
	var laid := PackedInt32Array()   # the mines
	var fly := PackedInt32Array()    # every shot that is not a mine, in firing order
	var sx := PackedFloat64Array()
	var sy := PackedFloat64Array()
	sx.resize(n)
	sy.resize(n)
	for i in range(n):
		var q = S.shots[i]
		sx[i] = q.x - mx[i]
		sy[i] = q.y - my[i]
		if q.dead or q.inT == S.tick:
			continue
		if q.mode == MINE:
			laid.append(i)
			continue
		fly.append(i)
		var qo: int = q.owner if q.owner >= 0 or not xf else SimCross.slotOf(S, SimCross.teamOf(q.from))   # 2v2: a shot from outside trades as its team's
		if qo >= 0 and qo < 2:
			mine[qo].append(i)
	for i in mine[0]:
		var a = S.shots[i]
		for j in mine[1]:
			if a.dead:
				break
			var ry: float = sy[j] - sy[i]
			var vy: float = my[j] - my[i]
			var rr: float = rad[i] + rad[j]
			if absf(ry) > rr + absf(vy):
				continue   # too far apart in height to meet this tick
			var rx: float = sx[j] - sx[i]   # the shortest arc (SimWrap.sdx, written out: this is the inner loop)
			if rx > SimConst.HALF:
				rx -= SimConst.W
			elif rx < -SimConst.HALF:
				rx += SimConst.W
			var vx: float = mx[j] - mx[i]
			if absf(rx) > rr + absf(vx):
				continue
			var b = S.shots[j]
			if b.dead:
				continue
			var s: float = _closest(rx, ry, vx, vy)
			var cx: float = rx + vx * s
			var cy: float = ry + vy * s
			if cx * cx + cy * cy > rr * rr or absf(a.z - b.z) > rr:
				continue
			var p: float = minf(a.power, b.power)
			a.power -= p
			b.power -= p
			SimFx.shotClash(S, a, b, SimWrap.wrap(sx[i] + mx[i] * s + cx * 0.5), sy[i] + my[i] * s + cy * 0.5, p)
			if a.power <= 0.0:
				end(S, a, "clash")
			if b.power <= 0.0:
				end(S, b, "clash")
	# a shot that hits an armed mine, whoever fired it, sets the mine off and ends there
	for i in laid:
		var m = S.shots[i]
		if m.arm > 0 or m.fuse >= 0:
			continue
		var mr: float = rad[i]
		var mpx: float = m.x
		var mpy: float = m.y
		for j in fly:
			var ry: float = mpy - sy[j]
			var rr: float = mr + rad[j]
			if absf(ry) > rr + absf(my[j]):
				continue
			var rx: float = mpx - sx[j]
			if rx > SimConst.HALF:
				rx -= SimConst.W
			elif rx < -SimConst.HALF:
				rx += SimConst.W
			if absf(rx) > rr + absf(mx[j]):
				continue
			var q = S.shots[j]
			if q.dead:
				continue
			var s: float = _closest(-rx, -ry, mx[j], my[j])
			var cx: float = mx[j] * s - rx
			var cy: float = my[j] * s - ry
			if cx * cx + cy * cy > rr * rr or absf(m.z - q.z) > rr:
				continue
			q.x = SimWrap.wrap(sx[j] + mx[j] * s)
			q.y = sy[j] + my[j] * s
			trip(S, m, "shot", q.owner)
			end(S, q, "clash")
			break
	# fighters, then the buildings, the ground, the water and the life
	for i in range(n):
		var sh = S.shots[i]
		if sh.dead or sh.inT == S.tick:
			continue
		if sh.mode == MINE:
			if sh.fuse < 0 and sh.arm <= 0 and (S.game.ko == null or xf):
				var tr: float = kinds[sh.kind].mine.trigR
				for k in range(S.fighters.size()):
					if k == sh.owner or S.fighters[k].state == "intro" or S.fighters[k].out or (S.hordeOn and sh.owner >= 0 and SimHorde.side(S, k) == SimHorde.side(S, sh.owner)):
						continue
					var ty: float = S.fighters[k].y + chest - sh.y
					if absf(ty) > tr:
						continue
					var tx: float = SimWrap.sdx(sh.x, S.fighters[k].x)
					if tx * tx + ty * ty <= tr * tr and absf(S.fighters[k].z - sh.z) <= tr:
						trip(S, sh, "fighter", k)
						break
				if xf and sh.fuse < 0 and SimCross.trips(S, sh, tr):
					trip(S, sh, "fighter", -1)
			if sh.fuse == 0:
				_explode(S, sh)
			elif arrived[i] and sh.fuse < 0:
				end(S, sh, "life")   # it fizzles
			continue
		var safeNow: bool = sh.safeT > 0   # (a wild shot's first ticks: it cannot hit who deflected it)
		if safeNow:
			sh.safeT -= 1
		var r: float = rad[i] + bodyR
		var hitOne: bool = false
		if S.game.ko == null or xf:   # 2v2: a fight with a KO keeps its standing winner, whom a shot from outside can meet
			for k in range(S.fighters.size()):
				if (k == sh.owner and not sh.wild) or (sh.passed & (1 << k)) != 0 or (k == sh.safe and safeNow):
					continue
				if S.hordeOn and sh.owner >= 0 and k != sh.owner and SimHorde.side(S, k) == SimHorde.side(S, sh.owner):
					continue   # the horde: a shot passes a body of its shooter's side, wild or not (a deflected shot flies as its deflector's); its owner as one-on-one
				if sh.owner < 0 and not sh.wild and SimCross.teamOf(sh.from) == SimCross.team(S.fighters[k]):
					continue   # 2v2: a shot from outside passes its shooter's partner
				var f = S.fighters[k]
				if f.state == "intro" or f.out:
					continue
				var met: bool = arrived[i] and sh.mode == SEEK and sh.tgt == k and sh.ax * sh.ax + sh.ay * sh.ay <= r * r and not _bal(sh)   # (ballistic: only by touch)
				if not met:
					# the fighter's centre against the tick's segment, from the segment's start
					var fy: float = f.y + chest - (sh.y - my[i])
					if absf(fy) > r + absf(my[i]):
						continue   # too far above or below him this tick
					var fx: float = SimWrap.sdx(sh.x - mx[i], f.x)
					if absf(fx) > r + absf(mx[i]):
						continue
					var s: float = _closest(-fx, -fy, mx[i], my[i])
					var cx: float = mx[i] * s - fx
					var cy: float = my[i] * s - fy
					met = cx * cx + cy * cy <= r * r and absf(sh.z - f.z) <= r
				if met:
					hitOne = true
					var dn: int = sh.deflected
					if hitFighter(S, sh, f):
						if _bal(sh) and balCrater.kinds.has(sh.kind) and f.y - WorldTerrain.groundY(S, f.x) <= float(balCrater.atFeet):   # a crater at his feet
							WorldBlast.shotHit(S, sh.owner, sh.kind, f.x, WorldTerrain.groundY(S, f.x), sh.z, sh.vx, sh.vy, "ground", WorldBlast.chargeOf(sh), 1, outsider(S, sh), craterOf(S, sh, "ground"))
						end(S, sh, "hit")
					elif sh.deflected == dn:   # (not if he deflected it: it is already on its way, back or wild)
						sh.passed |= 1 << k   # he let it pass: it flies on, and is not offered to him again
						if sh.mode == SEEK:
							release(S, sh)
					break
		if sh.dead or hitOne:
			continue
		if xf:
			if SimCross.eaten(S, sh, rad[i]):
				end(S, sh, "clash")
				continue
			if SimCross.shot(S, sh, mx[i], my[i], r):
				gone.append(sh)   # it's gone over to the fight of the enemy it met
				continue
		if structures and (sh.mode == LINE or sh.mode == LOB or _bal(sh)):
			var hb: int = _building(S, sh, mx[i], my[i], rad[i])
			if hb >= 0:
				if hitStructure(S, sh, S.buildings[hb]):
					end(S, sh, "building")
					continue
				sh.lastB = hb   # let through: it is not offered to this building again
		if _bal(sh):
			# ballistic: the ground and the water stop it where its path met them; the end of its life bursts it in the air (no crater)
			if cut[i] == 1:
				sh.y = WorldTerrain.groundY(S, sh.x)
				hitWorld(S, sh, "ground")
				end(S, sh, "ground")
			elif cut[i] == 2:
				hitWorld(S, sh, "water")
				end(S, sh, "water")
			elif arrived[i]:
				hitWorld(S, sh, "air")
				end(S, sh, "life")
		elif sh.mode == LOB and sh.wild:
			# a wild shot lands where it meets the ground or the water, at its spot or before it
			var gy: float = WorldTerrain.groundY(S, sh.x)
			var wy: float = WorldWater.surfaceAt(S, sh.x)
			if arrived[i] or sh.y <= maxf(gy, wy):
				var wet: bool = wy > gy
				sh.y = maxf(gy, wy)
				hitWorld(S, sh, "water" if wet else "ground")
				end(S, sh, "water" if wet else "ground")
		elif sh.mode == LOB and arrived[i]:
			hitWorld(S, sh, "ground")
			end(S, sh, "ground")
		elif sh.mode == SEEK:
			if arrived[i]:
				release(S, sh)   # it reached where its target was and could not hit him: it flies on, straight
		elif sh.mode == LINE and sh.y <= WorldTerrain.groundY(S, sh.x):
			sh.y = WorldTerrain.groundY(S, sh.x)
			hitWorld(S, sh, "ground")
			end(S, sh, "ground")
		elif sh.mode == LINE and sh.y < WorldWater.surfaceAt(S, sh.x):
			hitWorld(S, sh, "water")
			end(S, sh, "water")
		elif arrived[i]:
			hitWorld(S, sh, "air")   # a shot that ran out of life bursts where it is
			end(S, sh, "life")
	var live: Array = []
	for sh in S.shots:
		if not sh.dead and (gone.is_empty() or not gone.has(sh)):
			live.append(sh)
	S.shots = live


## Ballistic: one live tick of a shot's flight (gravity, drag, a seeker's turn, then the move). Returns [this tick's movement in x (unwrapped), whether
## its time is up]. One pass: a seeker whose target is more than 90 degrees off its heading stops seeking and flies on (release).
static func _fly(S: SimState, sh, dt: float) -> Array:
	var row: Dictionary = bal[sh.kind]
	var g: float = SimFighter.DROP_GRAV * float(row.gravity)
	var vx: float = sh.vx
	var vy: float = sh.vy - g * dt
	if float(row.drag) > 0.0:
		var keep: float = SimDetMath.pow(1.0 - float(row.drag), dt)
		vx *= keep
		vy *= keep
	if sh.mode == SEEK and sh.tgt >= 0 and float(row.turn) > 0.0:
		var t = S.fighters[sh.tgt]
		var dx: float = SimWrap.sdx(sh.x, t.x) + sh.ax
		var dy: float = t.y + chest + sh.ay - sh.y
		var dot: float = vx * dx + vy * dy
		var vl: float = SimDetMath.hypot(vx, vy)
		var dl: float = SimDetMath.hypot(dx, dy)
		if (dot <= 0.0 and balPass) or vl <= 0.0 or dl <= 0.0:
			if dot <= 0.0 and dl > 0.0 and (sh.passed & (1 << sh.tgt)) == 0:
				SimFx.shotHit(S, sh, t, "dodge")   # it passed him without touching: the dodge (section 10: only then)
			release(S, sh)   # he is behind it (more than 90 degrees off its heading): it stops seeking, and never comes back
		else:
			if balLead > 0.0:   # it steers for his place plus leadShare of the lead for his velocity now (Game Design's ruling A)
				var ld: Array = _lead(dx, dy, float(t.vx), float(t.vy), vl)
				dx += (float(ld[0]) - dx) * balLead
				dy += (float(ld[1]) - dy) * balLead
				dl = SimDetMath.hypot(dx, dy)
				dot = vx * dx + vy * dy
		if sh.mode != SEEK or dl <= 0.0:
			pass
		elif dot >= float(row.tc) * vl * dl:
			vx = dx / dl * vl   # within this tick's turn: straight for it
			vy = dy / dl * vl
		else:
			var sg: float = 1.0 if vx * dy - vy * dx > 0.0 else -1.0
			var c: float = float(row.tc)
			var s: float = float(row.ts) * sg
			var nx: float = vx * c - vy * s
			vy = vx * s + vy * c
			vx = nx
	elif sh.mode == SEEK and sh.tgt >= 0:
		release(S, sh)   # a kind that cannot turn does not seek
	var mvx: float = vx * dt
	var mvy: float = vy * dt + 0.5 * g * dt * dt   # with the velocity at the tick's end, the half-step of gravity back: a constant fall is exact
	sh.vx = vx
	sh.vy = vy
	sh.x = SimWrap.wrap(sh.x + mvx)
	sh.y += mvy
	var up: bool = false
	if sh.mode == LINE:
		up = sh.left <= 1
		sh.left -= 1
	else:
		up = sh.life <= 1
		sh.life -= 1
		if sh.mode == SEEK and sh.tgt >= 0:
			var t2 = S.fighters[sh.tgt]
			var sp: float = SimDetMath.hypot(vx, vy) * dt
			var rd: float = SimDetMath.hypot(SimWrap.sdx(sh.x, t2.x) + sh.ax, t2.y + chest + sh.ay - sh.y)
			sh.left = maxi(1, int(ceil(rd / sp))) if sp > 0.0 else sh.left
		else:
			sh.left = maxi(sh.left - 1, 0)   # a lob: the solved flight's ticks still to go
	return [mvx, up]


## Ballistic: where the tick's path from (ox, oy) by (mvx, mvy) first meets the ground (stoppedByGround) or the water (stoppedByWater). The ground
## is a straight line between strip columns, so the path is tested at each column boundary it crosses and at its end, and the meeting is put where the
## line between the last sample above and the first below crosses. Returns [0 nothing, 1 the ground, 2 the water; the share of the path there].
static func _cutPath(S: SimState, ox: float, oy: float, mvx: float, mvy: float, z: float) -> Array:
	if not balGround and not balWater:
		return [0, 1.0]
	var ps: Array = []
	if mvx != 0.0:
		var c0: int = int(floor(ox / SimConst.COL))
		var c1: int = int(floor((ox + mvx) / SimConst.COL))
		if mvx > 0.0:
			for c in range(c0 + 1, c1 + 1):
				ps.append((float(c) * SimConst.COL - ox) / mvx)
		else:
			for c in range(c0, c1, -1):
				ps.append((float(c) * SimConst.COL - ox) / mvx)
	ps.append(1.0)
	var pp: float = 0.0
	var gp: float = oy - WorldTerrain.groundY(S, ox, z)
	var wp: float = oy - WorldWater.surfaceAt(S, ox)
	for q in ps:
		var pq: float = float(q)
		var x: float = SimWrap.wrap(ox + mvx * pq)
		var y: float = oy + mvy * pq
		var gq: float = y - WorldTerrain.groundY(S, x, z)
		var wq: float = y - WorldWater.surfaceAt(S, x)
		if balGround and gq <= 0.0:
			return [1, pp + (pq - pp) * gp / (gp - gq) if gp > 0.0 else pp]
		if balWater and wq < 0.0:
			return [2, pp + (pq - pp) * wp / (wp - wq) if wp >= 0.0 else pp]
		pp = pq
		gp = gq
		wp = wq
	return [0, 1.0]


## The time s in [0, 1] at which the point (rx, ry) + s (vx, vy) is nearest the origin.
static func _closest(rx: float, ry: float, vx: float, vy: float) -> float:
	var vv: float = vx * vx + vy * vy
	if vv <= 0.0:
		return 0.0
	return clampf(-(rx * vx + ry * vy) / vv, 0.0, 1.0)
