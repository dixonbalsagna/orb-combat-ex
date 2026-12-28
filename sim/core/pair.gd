class_name SimPair
extends RefCounted
## Two bodies held together: the grab's pair (docs/architecture/pair.md; Game Design's docs/design/the-open-hand.md section 2; Encounter's
## docs/director/open-hand-build.md). Who takes and who lets go is the director's. The core flies the pair from one point, once a tick, after the fighters move and before
## the bodies meet, and says what it met. The holder's state stays "free" and only his own flight is skipped, as the take-off's climb stands in for it; the held one's is
## skipped the same way. The pair's velocity is the holder's, written on the held one too. Float64, no draw from S.rng, no director names.
## Data: data/fight/pair.json. Its switch, or a match's setup ("pair"), turns it on (S.pairOn); off, nothing here runs and a match is the same to the bit.

const FILE: String = "res://data/fight/pair.json"
const HOLDER: int = 1
const HELD: int = 2
const MET_NONE: int = 0
const MET_GROUND: int = 1
const MET_WALL: int = 2      # a building on the line
const MET_HOUSE: int = 3     # one of the front row, which the held one would go through as a sent body does (WorldBrunt.reachHit)
const HASHED: Array = ["role", "other", "t", "mx", "my", "dx", "dy", "dz", "keep", "met", "metVx", "metVy", "skip", "skim"]
const REST: float = 0.001    # a stick under this is at rest
const UP: float = 0.25       # a stick this far up leaves the ground
const DROP: float = 4.0      # a skimming pair follows ground that falls no faster than one and a half times its own run, and this much

static var _d = null
static var _hash: String = ""
static var _on: bool = false
static var _gap: float = 34.0      # the data's numbers, read once (units; speeds are units a second)
static var _ticks: int = 6
static var _lift: float = 22.5
static var _push: float = 44.0
static var _drive: float = 430.0
static var _dash: float = 1750.0
static var _struck: float = 900.0
static var _most: float = 225.0
static var blind: int = 0          # tests only (pair_check --negative-control): 1, the gap is never closed


static func _ensure() -> void:
	if _d != null:
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	use(j if j is Dictionary else {})


## Takes these numbers (the file's; a check may hand its own, and hands the file's back with reload).
static func use(d: Dictionary) -> void:
	_d = d
	var h := SimHash.Hasher.new()
	h.text("pair")
	FighterData._canon(h, d)
	_hash = h.hex()
	_on = d.get("enabled", false) == true
	_gap = float(d.get("gap", 34.0))
	_ticks = maxi(1, int(d.get("gapTicks", 6)))
	_lift = float(d.get("lift", 22.5))
	_push = float(d.get("push", 44.0))
	_drive = float(d.get("drive", 430.0))
	_dash = float(d.get("dash", 1750.0))
	_struck = float(d.get("struck", 900.0))
	_most = float(d.get("mostPerTick", 225.0))


static func reload() -> void:
	_d = null


## The data's switch. A match's setup may set its own ("pair": true or false).
static func enabled() -> bool:
	_ensure()
	return _on


static func dataHash() -> String:
	_ensure()
	return _hash


## A new match: nobody holds anybody.
static func setup(S: SimState) -> void:
	_ensure()
	for f in S.fighters:
		f.pr = null


## ===================================================================== the director's part

## `holder` takes `held` and the pair sets off at (vx, vy), which the director works out. Both must be on their feet ("free", no rush) and in no pair. False:
## nothing happened.
static func take(S: SimState, holder, held, vx: float, vy: float) -> bool:
	if not S.pairOn or _over(S) or holder == null or held == null or holder == held or not _can(holder) or not _can(held):
		return false
	var h: int = S.fighters.find(holder)
	var e: int = S.fighters.find(held)
	if h < 0 or e < 0:
		return false
	_ensure()
	var p := SimState.PairState.new()
	p.role = HOLDER
	p.other = e
	p.dx = SimWrap.sdx(holder.x, held.x)
	p.dy = held.y - holder.y
	p.dz = held.z - holder.z
	p.mx = SimWrap.wrap(holder.x + p.dx * 0.5)
	p.my = holder.y + p.dy * 0.5
	p.keep = SimDetMath.hypot(vx, vy)
	p.skim = 1 if _grounded(S, holder) and _grounded(S, held) else 0
	var q := SimState.PairState.new()
	q.role = HELD
	q.other = h
	holder.pr = p
	held.pr = q
	var side: float = _side(holder, p.dx)
	holder.face = side   # the two face each other to the release; a body caught from behind is turned
	held.face = -side
	for f in [holder, held]:
		SimFighter.wallTurnDrop(f)   # a climb up a wall, a landing's skate and a take-off's climb are over: the pair places him
		_give(S, f, vx, vy)
		f.skateV = 0.0
		if f.skd != null:
			f.skd.flyT = 0
	return true


## The pair is over: both keep its velocity, where the last step left them, clear of the ground and the walls. stop: the holder is left at rest (a throw at a wall).
static func end(S: SimState, holder, stop: bool = false) -> bool:
	if holder == null or holder.pr == null or holder.pr.role != HOLDER:
		return false
	_drop(S, holder)
	if stop:
		holder.vx = 0.0
		holder.vy = 0.0
	return true


## Whether f holds somebody. The core ends a pair itself when another system takes either body (a launch, a knock-down, a rush, leaving the field, the KO):
## ask this each tick and tidy what goes with the hold.
static func holding(f) -> bool:
	return f.pr != null and f.pr.role == HOLDER


static func held(f) -> bool:
	return f.pr != null and f.pr.role == HELD


## The other body of f's pair, or null.
static func partner(S: SimState, f):
	return null if f.pr == null else _at(S, f.pr.other)


## What the holder's pair met on this tick's step (MET_...), and the velocity it met it with. Reported once: the pair hasn't moved that tick, so a body let go now
## meets it on its own flight. Held on to, the pair slides along the ground or wall on the next tick, or passes the house.
static func met(f) -> int:
	return f.pr.met if holding(f) else MET_NONE


static func metVelocity(f) -> PackedFloat64Array:
	return PackedFloat64Array([f.pr.metVx, f.pr.metVy]) if holding(f) else PackedFloat64Array([0.0, 0.0])


## ===================================================================== the step

## Once a live tick, after the fighters' loop: every pair flies.
static func step(S: SimState, dt: float) -> void:
	_ensure()
	prune(S)
	for f in S.fighters:
		if holding(f):
			_fly(S, f, _at(S, f.pr.other), dt)


## A hold is over once its two are no longer a pair, either has left "free", is rushing or is out, or the match or the Pile-On's run is over. Asked before the
## fighters move as well, so that a body left behind by a hit flies its own way on that same tick, and again before the pairs fly.
static func prune(S: SimState) -> void:
	for f in S.fighters:
		if f.pr == null:
			continue
		var o = _at(S, f.pr.other)
		if o == null or o.pr == null or o.pr.role == f.pr.role or _at(S, o.pr.other) != f:
			f.pr = null   # half a pair is none
		elif f.pr.role == HOLDER and (_over(S) or f.out or o.out or f.state != "free" or o.state != "free" or f.rush != null or o.rush != null):
			_drop(S, f)


## One pair, one tick: the holder's stick, the two placed about one point, then what's in the way (the ground and its lift, the buildings on the line, and for the
## held one the front row). At the data's "struck" speed or more, straight into it, the pair reports it and stays put this tick.
static func _fly(S: SimState, h, e, dt: float) -> void:
	var p = h.pr
	var was: int = p.met
	var quiet: bool = was != MET_NONE   # reported last tick and still held: this tick it slides, or passes
	p.met = MET_NONE
	var side: float = _side(h, p.dx)
	h.face = side
	e.face = -side
	var vx: float = h.vx
	var vy: float = h.vy
	var i: SimIntent = h.input
	var k: float = dt / SimConst.DT
	var rise: bool = h.stunTicks <= 0 and i.my > UP
	if h.stunTicks <= 0:   # the stick pushes; at rest it pushes the way he faces
		var ax: float = i.mx
		var ay: float = i.my
		var m: float = SimDetMath.hypot(ax, ay)
		if m < REST:
			ax = side
			ay = 0.0
		elif m > 1.0:
			ax /= m
			ay /= m
		var before: float = SimDetMath.hypot(vx, vy)
		vx += ax * _push * k
		vy += ay * _push * k
		var lim: float = maxf(maxf(_dash if i.dash else _drive, p.keep), before)   # the stick takes it to the drive and no further; a pair that's faster keeps it
		var now: float = SimDetMath.hypot(vx, vy)
		if now > lim:
			vx *= lim / now
			vy *= lim / now
	if rise:
		p.skim = 0
	elif p.skim == 1:
		vy = 0.0   # skimming: the ground gives the height
	var sp: float = SimDetMath.hypot(vx, vy)
	if sp * dt > _most:   # both in view: so far in one tick and no further
		vx *= _most / (sp * dt)
		vy *= _most / (sp * dt)
	p.t += 1
	var a: float = 0.0 if blind == 1 else minf(1.0, float(p.t) / float(_ticks))
	var ox: float = p.dx + (side * _gap - p.dx) * a   # the held one from the holder: to the gap, level and on the holder's line
	var oy: float = p.dy * (1.0 - a)
	var oz: float = p.dz * (1.0 - a)
	var mx: float = p.mx + vx * dt
	var my: float = p.my + vy * dt
	var bodies: Array = [[h, -0.5, h.z], [e, 0.5, h.z + oz]]
	var met: int = MET_NONE
	var slid: bool = false

	# the ground, or the water's floor: both ride at one height, so the higher floor lifts both; a skimming pair follows it down too
	var up: float = -INF   # how far under its floor the lower of the two would be (below 0: the least clearance)
	var slope: float = 0.0
	for b in bodies:
		var f = b[0]
		var bx: float = SimWrap.wrap(mx + ox * float(b[1]))
		var need: float = SimFighter.floorFor(S, f, bx, float(b[2]), f.y, f.x, f.z) + _lift * a - (my + oy * float(b[1]))
		if need > up:
			up = need
			slope = 0.0 if need <= 0.0 else (SimFighter.floorFor(S, f, SimWrap.wrap(bx + SimConst.COL), float(b[2]), f.y, f.x, f.z) - SimFighter.floorFor(S, f, SimWrap.wrap(bx - SimConst.COL), float(b[2]), f.y, f.x, f.z)) / (2.0 * SimConst.COL)
	if up > 0.0:
		var ln: float = SimDetMath.hypot(slope, 1.0)
		var into: float = (vx * slope - vy) / ln   # straight into the slope
		if into >= _struck and not quiet:
			met = MET_GROUND
		else:
			my += up
			if into > 0.0 and (p.skim == 0 or into >= _struck):   # it comes down on the ground, or was told and is held on to: what was straight into it is gone
				vx -= into * slope / ln
				vy += into / ln
				slid = true
			if not rise:
				p.skim = 1
				vy = 0.0
	elif p.skim == 1 and up < 0.0:
		if -up <= absf(vx) * dt * 1.5 + DROP:
			my += up
		else:
			p.skim = 0   # the ground falls away: it flies on level

	# buildings on the line, as a free fighter meets them
	if met == MET_NONE and S.wallsOn:
		for pass_ in range(2):
			var touched: bool = false
			for b in bodies:
				var f = b[0]
				var x1: float = SimWrap.wrap(mx + ox * float(b[1]))
				var y1: float = my + oy * float(b[1])
				var list: Array = WorldStructures.along(S, f.x, x1, SimDepth.rx)
				if list.is_empty():
					continue
				var w: Dictionary = WorldStructures.sweep(S, list, f.x, f.y, float(b[2]), x1, y1, float(b[2]), SimDepth.rx, SimDepth.ry, SimDepth.rz, true)
				if not w.hit:
					continue
				var nx: float = 0.0
				var ny: float = 0.0
				if String(w.face) == "top":
					ny = 1.0
				elif String(w.face) == "bottom":
					ny = -1.0
				else:
					var out: float = float(w.get("nx", 0.0))
					if out == 0.0:
						out = -SimWrap.sdx(f.x, x1)
					nx = 1.0 if out > 0.0 else -1.0
				var into: float = -(vx * nx + vy * ny)
				if into >= _struck and not quiet:
					met = MET_WALL
					break
				if nx != 0.0:   # a skin clear of the face, and the rest of the step along it
					mx += SimWrap.sdx(x1, SimWrap.wrap(float(w.x) + nx * SimDepth.SKIN))
				else:
					my += float(w.y) + ny * SimDepth.SKIN - y1
				if into > 0.0:
					vx += into * nx
					vy += into * ny
					slid = true
				touched = true
			if met != MET_NONE or not touched:
				break

	# the front row: a house he'd pass in front of on screen, asked of World as for a sent body
	var house: int = -1
	if met == MET_NONE and S.meetOn and was != MET_HOUSE:   # told of a house last tick: this tick passes whatever stands there, or two could hold it between them
		var x1: float = SimWrap.wrap(mx + ox * 0.5)
		var list: Array = WorldStructures.along(S, e.x, x1, float(WorldLanes.body()[0]) + 64.0)
		var gone: int = p.skip
		if gone >= 0:
			list = list.filter(func(n): return n != gone)
		if not list.is_empty():
			var r: Dictionary = WorldBrunt.reachHit(S, e, list, {"hit": false}, e.x, e.y, x1, my + oy * 0.5, false, vx, vy, h)
			if r.hit:
				var rx: float = float(r.get("nx", 0.0))
				var rz: float = float(r.get("nz", 0.0))
				var rl: float = SimDetMath.hypot(rx, rz)
				var into: float = absf(vx) if rl <= 0.0 else -vx * rx / rl
				if into >= _struck:
					met = MET_HOUSE
					house = int(r.b)

	if met != MET_NONE:   # it hasn't moved: the director's to let go, with the velocity it met it with
		p.met = met
		p.metVx = vx
		p.metVy = vy
		if met == MET_HOUSE:
			p.skip = house
	else:
		var top: float = maxf(my - oy * 0.5, my + oy * 0.5) - SimConst.CEILING
		if top > 0.0:
			my -= top
			vy = minf(vy, 0.0)
		p.mx = SimWrap.wrap(mx)
		p.my = my
		h.x = SimWrap.wrap(p.mx - ox * 0.5)
		h.y = p.my - oy * 0.5
		e.x = SimWrap.wrap(p.mx + ox * 0.5)
		e.y = p.my + oy * 0.5
		e.z = h.z + oz
		if slid:
			p.keep = minf(p.keep, SimDetMath.hypot(vx, vy))   # speed a wall or the ground took isn't the stick's to give back
	_give(S, h, vx, vy)
	_give(S, e, vx, vy)


## ===================================================================== the small ones

static func _over(S: SimState) -> bool:
	return S.game.ko != null or (S.hordeOn and S.horde.over != 0)


static func _can(f) -> bool:
	return not f.out and f.pr == null and f.state == "free" and f.rush == null


## On its feet, or as near as the pair's own height over the ground.
static func _grounded(S: SimState, f) -> bool:
	return f.y <= SimFighter.floorFor(S, f, f.x, f.z) + _lift


static func _at(S: SimState, slot: int):
	return S.fighters[slot] if slot >= 0 and slot < S.fighters.size() else null


## The way from the holder to the held one (1 or -1): as it was at the catch, or the way he faced on one spot.
static func _side(h, dx: float) -> float:
	if dx != 0.0:
		return 1.0 if dx > 0.0 else -1.0
	return 1.0 if h.face >= 0.0 else -1.0


static func _give(S: SimState, f, vx: float, vy: float) -> void:
	f.vx = vx
	f.vy = vy
	if S.depthOn:
		f.vz = 0.0
		f.vzX = 0.0


static func _drop(S: SimState, h) -> void:
	var e = _at(S, h.pr.other)
	if e != null and e.pr != null and e.pr.role == HELD and _at(S, e.pr.other) == h:
		e.pr = null
	h.pr = null
