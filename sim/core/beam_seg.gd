class_name SimBeamSeg
extends RefCounted
## The beam as a stream of segments (brief 6 of the combat overhaul; docs/ep/proposals/combat-overhaul-directive.md section 2 row 4 and
## section 1 "Touch is damage"), for the beam in space (Encounter's trial, DirBeamSpace, interrupts.json beamPlays.space).
##
## Each live tick the muzzle (the beam's origin: the shooter is planted for the hold) emits one segment that flies straight at the front's
## speed (b.sv a tick) along the beam's aim of that tick. The beam is the chain of those segments, oldest (the front) first, emitted for the
## hold (b.holdT ticks). A segment is spent when it has flown the stage's reach or enters the ground; the chain never holds more than
## maxSegments (60) or the hold. The shooter may turn the aim at a capped rate (turnDegPerSec: plain 24, top stage 12): the right stick's
## sector (rsAim; 0, the stick at rest, holds the course), or, for the computer, toward its rival. Each segment keeps the direction it left
## with, so a turned beam bends.
##
## A body is inside when it is within the beam's half-width (plus the trial's body radius) of the chain: of the piece between any two
## segments emitted one after the other, or of the way a lone segment flew this tick (a snap's one segment jumps 100 to 300 units a tick,
## wider than its touch, so its point alone would pass a body unseen). The front has reached him once the front is as far out as he is, on
## his side.
## Two fronts that close within both half-widths during a tick, or a front inside the other beam (the trial's lit meets), start the struggle
## where they met; the beams then hold still, cut at the meeting place.
##
## The carve (stream-carve, the EP's brief of 2026-11-30 after QA's wave 1 re-read: with the stream on, buildings fallen a match went from 121
## to 55). The stream carves the ground and what stands on it as the trial's straight beam does, by its rules and numbers (DirBeam's samples,
## on its grid of 36 x WS), along the bent path: every segment carves its own flight, sampled as the straight beam's front is. Past the stop
## the carve carries on to the old beam's length at the old beam's pace (DirBeam._carveOn's carve.through), from the first segment the ground
## or its reach spends, along the newest spent segment's line only (Game Design's ruling (b), docs/design/wave1-balance-read.md section 6
## item 6): a newer spent segment takes the carry-on over, and the line before stops where it got to; so a turned stream's carry-on is one line,
## not a fan, and a held stream's is the straight beam's. A place is carved once a beam: a cell of the grid by its column of the ring and its height over
## the untouched ground (everything at or under that ground one cell), carved by the first segment that reaches it and by that one alone after.
## So a steady stream carves its line once, as the straight beam does, and a turned one also the places its bend sweeps. Its front still
## samples every tick where it flies, as before: over a place already carved, for the groove and the looks only (the dust, sparks, splash and
## fire at a held stream's impact, every tick), not to hurt the buildings there again.
##
## The switch: on whenever the beam trial is (DirBeamSpace.on, read through SimDir.beamTrialOn; Game Design, wave1-balance-read.md section 7 item 5, 2026-12-01: the stream
## is part of the trial, and its default when the trial's), or by data/fight/beamseg.json "enabled" (off), kept for tests and probes; SimCore.newMatch
## copies it into S.beamSegOn (defaultOn) unless the setup has its own "beamSeg". Off, nothing here runs: no beam has segments, nothing more is hashed, and the file is not in a replay's data hash. Float64, the
## sim's own trig, no draw from S.rng.

const FILE: String = "res://data/fight/beamseg.json"
const STRIDE: int = 5   # a segment in Beam.seg: x and y from the origin (the shortest arc), its velocity a tick, its emission index
const CHEST: float = 36.0
const GRID: float = 36.0 * SimConst.WS   # the carve's grid: DirBeam's sample step along a beam, and a cell's width and height
const PACE: float = 0.22   # the old beam's whole line in 0.22 s: the carry-on runs at it, as DirBeam._carveOn's
const THRU: int = 5   # Beam.segThru, the carry-on: the newest spent segment's emission index, its line (x, y), the distance it stopped at; the beam's time at the first spend
const ROWS: int = 4096   # a cell's key: its column x ROWS + its row (0 at or under the untouched ground; then one a GRID of height)
## A beam's stream state the gameplay hash reads (with Beam.seg, segCell and segThru), only on a beam with segments (hash.gd).
const HASHED: Array = ["segK", "segT", "aimX", "aimY", "emitLeft", "segTop", "fpx", "fpy", "segCarved"]

static var _d = null
static var _hash: String = ""
static var _errors: Array = []
static var on_: bool = false
static var maxSeg: int = 60
static var turnPlain: float = 24.0
static var turnTop: float = 12.0


static func _ensure() -> void:
	if _d != null:
		return
	_errors = []
	var h := SimHash.Hasher.new()
	var j = FighterData._load(FILE, "fight/beamseg.json") if FileAccess.file_exists(FILE) else null
	if not (j is Dictionary):
		_err("missing, or not an object")
		_d = {}
		_hash = h.hex()
		return
	_d = j
	h.text("fight/beamseg.json")
	FighterData._canon(h, j)
	_hash = h.hex()
	if not (j.get("enabled") is bool):
		_err("enabled must be true or false")
	on_ = j.get("enabled") == true
	maxSeg = int(_num("maxSegments", j.get("maxSegments"), 1.0, 60.0))
	var tj = j.get("turnDegPerSec", {})
	if not (tj is Dictionary):
		_err("turnDegPerSec must be an object")
		tj = {}
	turnPlain = _num("turnDegPerSec.plain", tj.get("plain"), 0.0, 360.0)
	turnTop = _num("turnDegPerSec.top", tj.get("top"), 0.0, 360.0)


static func enabled() -> bool:
	_ensure()
	return on_


## A match's stream when its setup names none: on with the beam trial (SimDir.beamTrialOn, by the director's path, so loading the core
## doesn't compile the director), or by this file's own switch. SimCore.newMatch and the replay's data hash both read it, so a match and its
## header agree.
static func defaultOn() -> bool:
	return enabled() or SimDir.beamTrialOn()


static func dataHash() -> String:
	_ensure()
	return _hash


static func errors() -> Array:
	_ensure()
	return _errors


## Tests only: read the file again on the next call.
static func reload() -> void:
	_d = null


## A beam in space just fired (DirBeamSpace.fire, while S.beamSegOn): its aim, its first segment at the muzzle, the hold's emissions to come.
## top: the move's top stage (the slower turn). Its life runs until every segment is spent (step ends it).
static func start(S: SimState, b, aimx: float, aimy: float, top: bool) -> void:
	_ensure()
	b.segOn = true
	b.aimX = aimx
	b.aimY = aimy
	b.segTop = top
	b.seg = PackedFloat64Array()
	b.segK = 0
	b.segT = 0
	b.emitLeft = maxi(1, b.holdT)
	b.len = maxf(b.reachS, 1.0)   # p is the front's distance out of the reach (the view's straight fallback: origin + u p len is the front)
	b.p = 0.0
	b.fpx = 0.0
	b.fpy = 0.0
	b.segCell = {}
	b.segCarved = 0
	b.segThru = PackedFloat64Array()
	_emit(b)
	b.life = (float(b.holdT) + ceil(b.reachS / maxf(b.sv, 1.0)) + 2.0) * SimConst.DT


static func _emit(b) -> void:
	b.seg.append(0.0)
	b.seg.append(0.0)
	b.seg.append(b.aimX * b.sv)
	b.seg.append(b.aimY * b.sv)
	b.seg.append(float(b.segK))
	b.segK += 1
	b.emitLeft -= 1


static func count(b) -> int:
	return b.seg.size() / STRIDE


## The front (the oldest segment alive): [x, y, ux, uy] from the origin, or [] when none is.
static func front(b) -> Array:
	if b.seg.size() < STRIDE:
		return []
	var vx: float = b.seg[2]
	var vy: float = b.seg[3]
	var L: float = maxf(SimDetMath.hypot(vx, vy), 1e-9)
	return [b.seg[0], b.seg[1], vx / L, vy / L]


## Each live tick (DirBeam.beamStep, for a beam with segments): turn the aim, fly the segments, spend those past the reach or in the ground,
## emit, keep the cap. Returns where the stream carves this tick: along every segment's flight, from where it was, a point each GRID (one a
## tick, as the straight beam's front is sampled, at the speeds it flies), each [x (wrapped), y, uy (its slope), hurt]: hurt true where the
## stream may carve (_claim); the front's points where it may not come too, hurt false (the groove and the looks, not the buildings again).
## A segment the ground or its reach spends takes the carry-on over (_spent, carveOn). A beam in a struggle holds still. With every segment
## spent and the hold over, the beam's life ends.
static func step(S: SimState, b) -> Array:
	if b.clashing:
		return []
	b.segT += 1   # this step's number: a segment emitted on step k has flown (segT - k) steps (one emission a step while pouring)
	var n: int = count(b)
	var out: Array = []
	b.fpx = b.seg[0] if n > 0 else 0.0
	b.fpy = b.seg[1] if n > 0 else 0.0
	if b.emitLeft > 0:
		_turn(S, b)
	var keep := PackedFloat64Array()
	for j in range(n):
		var o: int = j * STRIDE
		var x0: float = b.seg[o]
		var y0: float = b.seg[o + 1]
		var x: float = x0 + b.seg[o + 2]
		var y: float = y0 + b.seg[o + 3]
		b.seg[o] = x
		b.seg[o + 1] = y
		var flown: float = (float(b.segT) - b.seg[o + 4]) * b.sv
		var gone: bool = flown > b.reachS + 1e-6 or b.oy + y < WorldTerrain.groundY(S, SimWrap.wrap(b.ox + x))
		var ex: float = x
		var ey: float = y
		if gone:
			var c: float = _cut(S, b, x0, y0, x, y)   # where on this tick's flight it went under (the ground stops it where it enters)
			ex = x0 + (x - x0) * c
			ey = y0 + (y - y0) * c
		var L: float = maxf(SimDetMath.hypot(b.seg[o + 2], b.seg[o + 3]), 1e-9)
		var k: int = int(b.seg[o + 4])
		var uy: float = b.seg[o + 3] / L
		var fx: float = ex - x0
		var fy: float = ey - y0
		var fl: float = SimDetMath.hypot(fx, fy)
		var s: float = 0.0
		while s < fl:
			var c2: float = s / maxf(fl, 1e-9)
			var px: float = SimWrap.wrap(b.ox + x0 + fx * c2)
			var py: float = b.oy + y0 + fy * c2
			if _claim(S, b, px, py, k):
				out.append([px, py, uy, true])
			elif j == 0:
				out.append([px, py, uy, false])   # the front (the oldest at this step's start) over a carved place: its looks every tick, as before
			s += GRID
		if gone:
			_spent(b, k, b.seg[o + 2] / L, uy, minf(SimDetMath.hypot(ex, ey), b.reachS))
		else:
			for q in range(STRIDE):
				keep.append(b.seg[o + q])
	b.seg = keep
	if b.emitLeft > 0:
		_emit(b)
	while count(b) > maxSeg:
		b.seg = b.seg.slice(STRIDE)   # the cap: the oldest goes first
	var fr: Array = front(b)
	if fr.size() > 0:
		var d: float = SimDetMath.hypot(float(fr[0]), float(fr[1]))
		b.p = SimMathx.jmin(1.0, d / maxf(b.len, 1.0))
		if d > 1e-6:
			b.ux = float(fr[0]) / d
			b.uy = float(fr[1]) / d   # the beam's line, for the view's fallback and the launch at its end: toward its front
	elif b.emitLeft <= 0:
		b.life = b.t - SimConst.DT * 0.5   # every segment spent and the hold over: the beam ends this tick
	return out


## Tests only (beam_segments_check): an Array collects every carry-on point carveOn carves, [x, y, its line's emission index]; null, nothing.
static var trace = null


## Segment k, whose line is (ux, uy), was spent at distance d: it takes the carry-on over (Game Design's ruling (b)). The carry-on keeps the
## time it began (the first spend), so it goes on at its pace, now along this line; the line before stops where it got to.
static func _spent(b, k: int, ux: float, uy: float, d: float) -> void:
	var t0: float = b.segThru[4] if b.segThru.size() >= THRU else b.t
	b.segThru = PackedFloat64Array([float(k), ux, uy, d, t0])


## The stream's carry-on (DirBeam._streamOn, while the trial's carve.through is on and the beam hasn't stopped on a body): this tick's part of
## it, along the newest spent segment's line from where that one stopped toward lo (the old beam's length, as DirBeam._carveOn reads it), the
## share of the way the time since the first spend gives at PACE, on the grid along its line, as _carveOn runs the straight beam's; only where
## the stream may carve (_claim). Returns the points, each [x (wrapped), y, uy].
static func carveOn(S: SimState, b, lo: float, dt: float) -> Array:
	var out: Array = []
	if b.segThru.size() < THRU:
		return out
	var d: float = b.segThru[3]
	if lo <= d:
		return out
	var k: int = int(b.segThru[0])
	var ux: float = b.segThru[1]
	var uy: float = b.segThru[2]
	var t0: float = b.segThru[4]
	var sc: float = ceil((d + (lo - d) * clampf((b.t - dt - t0) / PACE, 0.0, 1.0)) / GRID) * GRID
	var ce: float = d + (lo - d) * clampf((b.t - t0) / PACE, 0.0, 1.0)
	while sc < ce:
		var px: float = SimWrap.wrap(b.ox + ux * sc)
		var py: float = b.oy + uy * sc
		if _claim(S, b, px, py, k):
			out.append([px, py, uy])
			if trace != null:
				trace.append([px, py, k])
		sc += GRID
	return out


## May segment k carve at (x wrapped, y)? Its cell is its column of the ring (GRID wide) and its height over the untouched ground (GRID a row;
## everything at or under that ground is row 0, so what is under one place is that place). The first segment that reaches a cell carves it,
## and only that one carves there again (its own flight's samples, as the straight beam's): a steady stream carves its line once.
static func _claim(S: SimState, b, x: float, y: float, k: int) -> bool:
	var h: float = y - _base(S, x)
	var row: int = 0 if h <= 0.0 else mini(ROWS - 1, 1 + int(floor(h / GRID)))
	var key: int = int(floor(x / GRID)) * ROWS + row
	var own = b.segCell.get(key, -1)
	if own == -1:
		b.segCell[key] = k
		b.segCarved += 1
		return true
	return int(own) == k


## The untouched ground at x (wrapped): the strip's base, as WorldTerrain.groundY reads it without the deformation, so a carve doesn't move
## a cell.
static func _base(S: SimState, x: float) -> float:
	var c: float = x / SimConst.COL
	var fi: float = floor(c)
	var i: int = int(fi)
	var a: float = WorldTerrain.baseAt(S, i)
	return a + (WorldTerrain.baseAt(S, (i + 1) % SimConst.NC) - a) * (c - fi)


## The share of the flight from (x0, y0) to (x1, y1) (from the origin) where it first went under the ground, in 8 steps.
static func _cut(S: SimState, b, x0: float, y0: float, x1: float, y1: float) -> float:
	for k in range(1, 9):
		var c: float = float(k) / 8.0
		var x: float = x0 + (x1 - x0) * c
		var y: float = y0 + (y1 - y0) * c
		if b.oy + y < WorldTerrain.groundY(S, SimWrap.wrap(b.ox + x)):
			return float(k - 1) / 8.0
	return 1.0


## The shooter's steer: toward the right stick's sector (0 holds the course), or for the computer toward its rival's chest; at most the
## stage's rate a tick.
static func _turn(S: SimState, b) -> void:
	var A = b.A
	var tx: float = 0.0
	var ty: float = 0.0
	if A.ai != null:
		var o = SimFlee.rival(S, A)
		if o == null:
			return
		tx = SimWrap.sdx(b.ox, o.x)
		ty = (o.y + CHEST) - b.oy
	else:
		var a: int = int(A.input.rsAim) if A.input != null else 0
		if a == 0:
			return
		var r: float = float(a) * 11.25 * SimMathx.PI / 180.0
		tx = SimDetMath.cos(r)
		ty = SimDetMath.sin(r)
	var L: float = SimDetMath.hypot(tx, ty)
	if L <= 1e-9:
		return
	tx /= L
	ty /= L
	var rate: float = (turnTop if b.segTop else turnPlain) * SimMathx.PI / 180.0 * SimConst.DT
	var c: float = SimDetMath.cos(rate)
	var dot: float = b.aimX * tx + b.aimY * ty
	if dot >= c:
		b.aimX = tx
		b.aimY = ty
		return
	var s: float = SimDetMath.sin(rate)
	if b.aimX * ty - b.aimY * tx < 0.0:
		s = -s
	var nx: float = b.aimX * c - b.aimY * s
	var ny: float = b.aimX * s + b.aimY * c
	var nL: float = SimDetMath.hypot(nx, ny)
	b.aimX = nx / nL
	b.aimY = ny / nL


## The distance from (px, py) (from the origin) to the chain: the nearest of its pieces (two segments emitted one after the other) and its
## lone segments, each as the way it flew this tick (a segment emitted this step, still at the muzzle, as its point). Read right after
## step (DirBeamSpace.touch, DirHorde.beamTouch). INF with none.
static func dist(b, px: float, py: float) -> float:
	var n: int = count(b)
	var best: float = INF
	for j in range(n):
		var o: int = j * STRIDE
		var ax: float = b.seg[o]
		var ay: float = b.seg[o + 1]
		var linked: bool = false
		if j + 1 < n and b.seg[o + STRIDE + 4] == b.seg[o + 4] + 1.0:
			linked = true
			best = minf(best, _toPiece(px, py, ax, ay, b.seg[o + STRIDE], b.seg[o + STRIDE + 1]))
		var prev: bool = j > 0 and b.seg[o + 4] == b.seg[o - STRIDE + 4] + 1.0
		if not linked and not prev:
			if float(b.segT) - b.seg[o + 4] >= 1.0:   # flown: the way it flew this tick, from where it was (its velocity is fixed, so that's one step back)
				best = minf(best, _toPiece(px, py, ax - b.seg[o + 2], ay - b.seg[o + 3], ax, ay))
			else:
				best = minf(best, SimDetMath.hypot(px - ax, py - ay))
	return best


static func _toPiece(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
	var dx: float = bx - ax
	var dy: float = by - ay
	var L2: float = dx * dx + dy * dy
	var t: float = 0.0
	if L2 > 0.0:
		t = SimMathx.jclamp(((px - ax) * dx + (py - ay) * dy) / L2, 0.0, 1.0)
	return SimDetMath.hypot(px - (ax + dx * t), py - (ay + dy * t))


## Has the front reached (px, py) (from the origin): along the front's own line, as far out as he is, and he is ahead of the muzzle (the
## trial's test, along the beam).
static func reached(b, px: float, py: float) -> bool:
	var fr: Array = front(b)
	if fr.is_empty():
		return false
	var ux: float = float(fr[2])
	var uy: float = float(fr[3])
	var him: float = px * ux + py * uy
	return him > 0.0 and float(fr[0]) * ux + float(fr[1]) * uy >= him


## Is f's beam still pouring (a beam of his with segments and emissions to come)? While it is, his right stick steers it, not a new
## request (DirStick.tick).
static func steers(S: SimState, f) -> bool:
	if not S.beamSegOn:
		return false
	for b in S.beams:
		if b.A == f and b.segOn and b.emitLeft > 0 and not b.clashing:
			return true
	return false


## Two beams with segments (bD's origin at gx, gy from bA's): where their fronts met this tick, as the share of the way from bA's hands
## (0) to bD's (1) of the meeting place along the line between the hands, or -1 when they didn't. They meet when the fronts came within
## hw (both half-widths) of each other during the tick's flight, or, with lit, when a front is within hw of the other beam's chain.
static func meetMid(bA, bD, gx: float, gy: float, hw: float, lit: bool) -> float:
	var fa: Array = front(bA)
	var fd: Array = front(bD)
	if fa.is_empty() or fd.is_empty():
		return -1.0
	var ax1: float = float(fa[0])
	var ay1: float = float(fa[1])
	var dx1: float = gx + float(fd[0])
	var dy1: float = gy + float(fd[1])
	var ax0: float = bA.fpx
	var ay0: float = bA.fpy
	var dx0: float = gx + bD.fpx
	var dy0: float = gy + bD.fpy
	# the closest the two fronts came during the tick (each flies straight), and where
	var rx: float = ax0 - dx0
	var ry: float = ay0 - dy0
	var vx: float = (ax1 - ax0) - (dx1 - dx0)
	var vy: float = (ay1 - ay0) - (dy1 - dy0)
	var vv: float = vx * vx + vy * vy
	var t: float = 1.0
	if vv > 0.0:
		t = SimMathx.jclamp(-(rx * vx + ry * vy) / vv, 0.0, 1.0)
	var met: bool = false
	var mx: float = 0.0
	var my: float = 0.0
	if SimDetMath.hypot(rx + vx * t, ry + vy * t) <= hw:
		met = true
		var pax: float = ax0 + (ax1 - ax0) * t
		var pay: float = ay0 + (ay1 - ay0) * t
		var pdx: float = dx0 + (dx1 - dx0) * t
		var pdy: float = dy0 + (dy1 - dy0) * t
		mx = (pax + pdx) * 0.5
		my = (pay + pdy) * 0.5
	elif lit:
		if dist(bD, ax1 - gx, ay1 - gy) <= hw:
			met = true
			mx = ax1
			my = ay1
		elif dist(bA, dx1, dy1) <= hw:
			met = true
			mx = dx1
			my = dy1
	if not met:
		return -1.0
	var da: float = SimDetMath.hypot(mx, my)
	var dd: float = SimDetMath.hypot(mx - gx, my - gy)
	return da / maxf(da + dd, 1e-9)


## A struggle has the beam: it holds still, cut at `upto` from its hands (its segments farther out are dropped).
static func clip(b, upto: float) -> void:
	var keep := PackedFloat64Array()
	for j in range(count(b)):
		var o: int = j * STRIDE
		if SimDetMath.hypot(b.seg[o], b.seg[o + 1]) <= upto + 1e-6:
			for q in range(STRIDE):
				keep.append(b.seg[o + q])
	b.seg = keep
	b.emitLeft = 0


static func _num(where: String, x, lo: float, hi: float) -> float:
	if not (x is float or x is int) or float(x) < lo or float(x) > hi:
		_err(where + ": a number from %s to %s" % [str(lo), str(hi)])
		return lo
	return float(x)


static func _err(msg: String) -> void:
	_errors.append("fight/beamseg.json: " + msg)
	if not FighterData.quiet:
		push_error("SimBeamSeg: fight/beamseg.json: " + msg)
