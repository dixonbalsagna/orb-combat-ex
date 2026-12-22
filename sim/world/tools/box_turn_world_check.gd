extends "res://sim/world/tools/check_base.gd"
# World's sites on the drawn footprint (World, 2026-12-01; SimBox, docs/architecture/pending/box-turn/api.md): after a swing a building's footprint is the parallelogram the view draws, and World's
# reads (structures, brunt, wrecks, lanes, interior, landmarks) follow it. From the repo root:
#   godot --headless --path . --script res://sim/world/tools/box_turn_world_check.gd -- [--negative-control]
# Planet 7, touch 3, the line turned 30, 45, 90 and -60 degrees about the fight. Every turned building of the fight's band that the rows try, against brute force on its four drawn corners:
#   index      near() and along() find it from each corner; faceZ and dz are its nearest corner's depth
#   blocked    blockedAt, standingAt and blocked at random points: the corners' separating axes, and the chord at that depth widened by the margin
#   sweep      the earliest crossing of a random move by the body: sampled along the move (a body 0.5 smaller meets it: sweep does; 0.5 larger misses it: sweep does), the face's normal faces the move, k and sg are given
#   face       nearestFace's plan distance is the polygon's distance; wrecks' distTo the same
#   edges      WorldBrunt.nearEdge and farEdgeAt are the chord's ends at that depth
#   wall       a fighter walking into a turned wall stops at the drawn wall (stepFighter), not at the first frame's box
#   square     at a 0 degree turn every footprint is square and the reads give the square box's own sums, to the bit
# --negative-control puts every footprint back to square after the turn: the turned rows must fail.

const FIELD: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "depth": true}   # depth on: the contact rule that stops a fighter at a face
const TURNS: Array = [30.0, 45.0, 90.0, -60.0]
const BAND: float = 3000.0
const PER: int = 14             # buildings tried a turn
const POINTS: int = 40          # random points a building
const RAYS: int = 24            # random moves a building
const STEPS: int = 4000

var fails: int = 0
var neg: bool = false
var rng := RandomNumberGenerator.new()


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _new() -> SimState:
	WorldClimate.useGen(3)
	WorldPlanet.forget()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, FIELD.duplicate())
	return S


func _pivot(S: SimState) -> float:
	var a = S.fighters[0]
	return SimWrap.wrap(a.x + SimWrap.sdx(a.x, S.fighters[1].x) * 0.5)


## The drawn corners from the centre (x along the strip through sdx, z depth).
var _cache: Dictionary = {}


func _corners(b) -> Array:
	if neg and _cache.has(b.idx):
		return _cache[b.idx]
	var out: Array = []
	for p in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
		SimBox.toStrip(b, p[0] * b.w * 0.5, p[1] * b.d * 0.5)
		out.append(Vector2(SimWrap.sdx(b.x, SimBox.x), SimBox.z - b.z))
	return out


func _sat(poly: Array, px: float, pz: float, rx: float, rz: float, b) -> bool:
	var p := Vector2(SimWrap.sdx(b.x, px), pz - b.z)
	var body: Array = [p + Vector2(-rx, -rz), p + Vector2(rx, -rz), p + Vector2(rx, rz), p + Vector2(-rx, rz)]
	var axes: Array = [Vector2(1, 0), Vector2(0, 1)]
	for i in range(4):
		var e: Vector2 = poly[(i + 1) % 4] - poly[i]
		axes.append(Vector2(-e.y, e.x).normalized())
	for a in axes:
		var amin: float = INF
		var amax: float = -INF
		for q in poly:
			amin = minf(amin, q.dot(a))
			amax = maxf(amax, q.dot(a))
		var bmin: float = INF
		var bmax: float = -INF
		for q in body:
			bmin = minf(bmin, q.dot(a))
			bmax = maxf(bmax, q.dot(a))
		if bmax < amin - 1.0e-6 or bmin > amax + 1.0e-6:
			return false
	return true


func _gap(poly: Array, px: float, pz: float, b) -> float:
	var p := Vector2(SimWrap.sdx(b.x, px), pz - b.z)
	var inside: bool = true
	var sgn: float = 0.0
	for i in range(4):
		var a: Vector2 = poly[i]
		var e: Vector2 = poly[(i + 1) % 4] - a
		var cr: float = e.cross(p - a)
		if sgn == 0.0:
			sgn = signf(cr)
		elif cr * sgn < 0.0:
			inside = false
	if inside:
		return 0.0
	var best: float = INF
	for i in range(4):
		var a: Vector2 = poly[i]
		var e: Vector2 = poly[(i + 1) % 4] - a
		var t: float = clampf((p - a).dot(e) / e.dot(e), 0.0, 1.0)
		best = minf(best, (a + e * t - p).length())
	return best


## The chord of the polygon at depth zr (from the centre): [lo, hi] in x from the centre, or [] when the depth misses it.
func _chord(poly: Array, zr: float) -> Array:
	var lo: float = INF
	var hi: float = -INF
	for i in range(4):
		var a: Vector2 = poly[i]
		var c: Vector2 = poly[(i + 1) % 4]
		if (a.y - zr) * (c.y - zr) <= 0.0 and a.y != c.y:
			var x: float = a.x + (c.x - a.x) * (zr - a.y) / (c.y - a.y)
			lo = minf(lo, x)
			hi = maxf(hi, x)
	return [] if lo > hi else [lo, hi]


func _band(S: SimState, want: int) -> Array:
	var out: Array = []
	var stride: int = 1
	var cand: Array = []
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.alive and absf(b.z) <= BAND and WorldStructures.inBand(S, b.z, b.d, b.w) and b.w >= 60.0 and b.d >= 60.0 and WorldStructures.curH(b) >= 150.0 and (not SimBox.square(b) or (neg and _cache.has(b.idx))):
			cand.append(i)
	stride = maxi(1, cand.size() / want)
	var k: int = 0
	while k < cand.size() and out.size() < want:
		out.append(cand[k])
		k += stride
	return out


func _turn(deg: float) -> SimState:
	var S := _new()
	SimSwing._applyTurn(S.frame, _pivot(S), deg)
	SimSwing._poses(S, true)
	if neg:   # the drawn polygons are kept as the reference; the sim's own footprints are put back to square
		_cache.clear()
		for b in S.buildings:
			if b.alive and absf(b.z) <= BAND and not SimBox.square(b):
				_cache[b.idx] = _corners(b)
		for i in range(S.buildings.size()):
			S.bJ[i * 4] = 1.0
			S.bJ[i * 4 + 1] = 0.0
			S.bJ[i * 4 + 2] = 0.0
			S.bJ[i * 4 + 3] = 1.0
	return S


func _turned(deg: float) -> void:
	var S := _turn(deg)
	var body: Array = WorldLanes.body()
	var rx: float = body[0]
	var ry: float = body[1]
	var rz: float = body[2]
	var set: Array = _band(S, PER)
	var tag: String = "%+.0f deg" % deg
	ok(set.size() >= 4, "%s: %d turned buildings in the band to try" % [tag, set.size()])
	var badIdx: int = 0
	var badZ: int = 0
	var badBlock: int = 0
	var nBlock: int = 0
	var badStand: int = 0
	var badBlocked: int = 0
	var badSweep: int = 0
	var nSweep: int = 0
	var badNorm: int = 0
	var badKey: int = 0
	var badFace: int = 0
	var badDist: int = 0
	var badEdge: int = 0
	var worstIdx: String = ""
	for bi in set:
		var b = S.buildings[bi]
		var poly: Array = _corners(b)
		var gy: float = WorldStructures.baseY(S, b)
		var h: float = WorldStructures.curH(b)
		var ymid: float = gy + 0.5 * h
		var hx: float = 0.0
		var hz: float = 0.0
		for q in poly:
			hx = maxf(hx, absf(q.x))
			hz = maxf(hz, absf(q.y))
		# the index
		for q in poly:
			var cx: float = SimWrap.wrap(b.x + q.x)
			if not WorldStructures.near(S, cx, 0.0).has(bi):
				badIdx += 1
				worstIdx = "near from a corner of B%d" % bi
			if not WorldStructures.along(S, cx, cx, 0.5).has(bi):
				badIdx += 1
				worstIdx = "along from a corner of B%d" % bi
		if absf(WorldBrunt.faceZ(b) - (b.z - signf(b.z) * hz)) > 0.01 or absf(WorldStructures.dz(b) - maxf(0.0, absf(b.z) - hz)) > 0.01:
			badZ += 1
		# random points
		for n in range(POINTS):
			var px: float = SimWrap.wrap(b.x + rng.randf_range(-hx - 200.0, hx + 200.0))
			var pz: float = b.z + rng.randf_range(-hz - 120.0, hz + 120.0)
			if ymid - 2.0 < WorldTerrain.groundY(S, px, pz):
				continue
			var inPoly: bool = _sat(poly, px, pz, 0.0, 0.0, b)
			var ch: Array = _chord(poly, pz - b.z)
			if not ch.is_empty():
				var rel: float = SimWrap.sdx(b.x, px)
				var near_edge: float = minf(absf(rel - float(ch[0])), absf(rel - float(ch[1])))
				if absf(near_edge - 1.0) > 0.01:   # not at the margin's edge
					var want: bool = rel >= float(ch[0]) - 1.0 and rel <= float(ch[1]) + 1.0
					nBlock += 1
					# another building may block the same point: only a point with b alone near it is judged both ways
					var got: bool = WorldStructures.blockedAt(S, px, ymid, pz, 1.0)
					if want and not got:
						badBlock += 1
						_dbg("blockedAt want but not got B%d rel %.2f dz %.2f chord %s y %.1f ground %.1f" % [bi, rel, pz - b.z, str(ch), ymid, WorldTerrain.groundY(S, px, pz)])
					if got and not want and not _others(S, bi, px, pz):
						badBlock += 1
						_dbg("blockedAt got but not want B%d rel %.2f dz %.2f chord %s" % [bi, rel, pz - b.z, str(ch)])
			var shrink: bool = _sat(poly, px, pz, maxf(rx - 0.05, 0.0), maxf(rz - 0.05, 0.0), b)
			var grow: bool = _sat(poly, px, pz, rx + 0.05, rz + 0.05, b)
			var bl: int = WorldStructures.blocked(S, px, ymid, pz, rx, ry, rz)
			if (shrink and bl < 0) or (not grow and bl == bi):
				badBlocked += 1
				_dbg("blocked B%d shrink %s grow %s got %d rel %.2f dz %.2f meets %s" % [bi, str(shrink), str(grow), bl, SimWrap.sdx(b.x, px), pz - b.z, str(SimBox.meets(b, px, pz, rx, rz))])
			var st: Dictionary = WorldStructures.standingAt(S, px, ymid + 0.5 * h + 8.0, pz, rx, 6.0)
			var roof: bool = st.kind == "roof" and int(st.b) == bi
			if (_sat(poly, px, pz, maxf(rx - 0.05, 0.0), maxf(rx - 0.05, 0.0), b) and st.kind != "roof") or (not _sat(poly, px, pz, rx + 0.05, rx + 0.05, b) and roof):
				badStand += 1
				_dbg("standingAt B%d kind %s b %d rel %.2f dz %.2f" % [bi, str(st.kind), int(st.b), SimWrap.sdx(b.x, px), pz - b.z])
			# the plan distances
			var gb: float = _gap(poly, px, pz, b)
			var nf: Dictionary = WorldStructures.nearestFace(S, px, ymid, pz, 2000.0)
			if not nf.is_empty() and int(nf.b) == bi:
				if absf(float(nf.d) - gb) > 0.02 or absf(Vector2(float(nf.nx), float(nf.nz)).length() - 1.0) > 1.0e-4:
					badFace += 1
			var dd: float = WorldWrecks.distTo(S, b, px, gy - 10.0, pz)
			if S.depthOn and absf(dd - gb) > 0.02:
				badDist += 1
		# the moves
		for n in range(RAYS):
			var a0 := Vector2(rng.randf_range(-hx - 500.0, hx + 500.0), rng.randf_range(-hz - 300.0, hz + 300.0))
			var a1 := Vector2(rng.randf_range(-hx * 0.6, hx * 0.6), rng.randf_range(-hz * 0.6, hz * 0.6))
			var x0: float = SimWrap.wrap(b.x + a0.x)
			var z0: float = b.z + a0.y
			var x1: float = SimWrap.wrap(b.x + a1.x)
			var z1: float = b.z + a1.y
			var hit: Dictionary = WorldStructures.sweep(S, [bi], x0, ymid - ry, z0, x1, ymid - ry, z1, rx, ry, rz, false)
			var tS: float = -1.0
			var tG: float = -1.0
			for k in range(STEPS + 1):
				var tt: float = float(k) / float(STEPS)
				var qx: float = a0.x + (a1.x - a0.x) * tt
				var qz: float = a0.y + (a1.y - a0.y) * tt
				var qp := Vector2(qx, qz)
				if tS < 0.0 and _satRel(poly, qp, maxf(rx - 0.5, 0.0), maxf(rz - 0.5, 0.0)):
					tS = tt
				if tG < 0.0 and _satRel(poly, qp, rx + 0.5, rz + 0.5):
					tG = tt
				if tS >= 0.0 and tG >= 0.0:
					break
			nSweep += 1
			if tG < 0.0:   # the body 0.5 larger never meets it: nor does the sweep
				if hit.hit:
					badSweep += 1
			elif tS >= 0.0:   # the body 0.5 smaller meets it: the sweep does, between the two
				if not hit.hit or float(hit.t) < tG - 0.0006 or float(hit.t) > tS + 0.0006:
					badSweep += 1
			if hit.hit and float(hit.t) > 0.0 and hit.face != "top" and hit.face != "bottom":
				var nrm := Vector2(float(hit.nx), float(hit.nz))
				if absf(nrm.length() - 1.0) > 1.0e-4 or nrm.dot(a1 - a0) > 1.0e-6:
					badNorm += 1
				if not hit.has("k") or not hit.has("sg"):
					badKey += 1
		# the edges: where the body (SimDepth's half extents) first and last touches the footprint along x, at random depths and at its extreme depths (faceZ's)
		var zs: Array = [-hz, hz]
		for n in range(6):
			zs.append(rng.randf_range(-hz, hz))
		for zr in zs:
			var fl: Array = _firstLast(poly, float(zr), SimDepth.rx, SimDepth.rz)
			if fl.is_empty():
				continue
			var zq: float = b.z + float(zr)
			var wantNear: float = SimWrap.wrap(b.x + float(fl[0]) + SimDepth.rx)   # moving +x: the leading side where the body first touches; moving -x: where it last touches
			var wantFar: float = SimWrap.wrap(b.x + float(fl[1]) - SimDepth.rx)
			var wantNearN: float = SimWrap.wrap(b.x + float(fl[1]) - SimDepth.rx)
			var wantFarN: float = SimWrap.wrap(b.x + float(fl[0]) + SimDepth.rx)
			if absf(SimWrap.sdx(wantNear, WorldBrunt.nearEdge(b, 1.0, zq))) > 0.05 or absf(SimWrap.sdx(wantFar, WorldBrunt.farEdgeAt(b, 1.0, zq))) > 0.05:
				badEdge += 1
			if absf(SimWrap.sdx(wantNearN, WorldBrunt.nearEdge(b, -1.0, zq))) > 0.05 or absf(SimWrap.sdx(wantFarN, WorldBrunt.farEdgeAt(b, -1.0, zq))) > 0.05:
				badEdge += 1
	ok(badIdx == 0, "%s index: near() and along() find each building from each of its corners (%d misses%s)" % [tag, badIdx, "" if badIdx == 0 else "; " + worstIdx])
	ok(badZ == 0, "%s depth: faceZ and dz are the nearest corner's depth (%d off)" % [tag, badZ])
	ok(badBlock == 0 and nBlock > 40, "%s blockedAt: the chord at that depth widened by the margin (%d of %d off)" % [tag, badBlock, nBlock])
	ok(badBlocked == 0 and badStand == 0, "%s blocked and standingAt: the corners' separating axes (%d and %d off)" % [tag, badBlocked, badStand])
	ok(badSweep == 0 and nSweep > 40, "%s sweep: the earliest crossing of the body against a sampled walk (%d of %d off)" % [tag, badSweep, nSweep])
	ok(badNorm == 0 and badKey == 0, "%s sweep faces: the normal is a unit and faces the move, k and sg are given (%d, %d off)" % [tag, badNorm, badKey])
	ok(badFace == 0 and badDist == 0, "%s distance: nearestFace and the wrecks' distTo are the polygon's distance (%d, %d off)" % [tag, badFace, badDist])
	ok(badEdge == 0, "%s edges: nearEdge and farEdgeAt are the chord's ends (%d off)" % [tag, badEdge])
	_wall(S, set, deg)
	SimCore.dispose(S)


## Does another building's x extent at this depth, widened by the margin, hold the point (blockedAt's own rule, for the buildings other than bi)?
func _others(S: SimState, bi: int, px: float, pz: float) -> bool:
	for oi in WorldStructures.near(S, px, 1.0):
		var o = S.buildings[oi]
		if oi == bi or not o.alive or maxf(0.0, absf(pz - o.z) - SimBox.halfZ(o)) > WorldStructures.Z_REACH:
			continue
		SimBox.span(o, pz, 1.0, 0.0)
		var off: float = SimWrap.sdx(o.x, px)
		if off >= SimBox.lo - 0.01 and off <= SimBox.hi + 0.01:
			return true
	return false


var _dbgN: int = 0


func _dbg(s: String) -> void:
	_dbgN += 1
	if _dbgN <= 60:
		print("      " + s)


## The first and last x (from the centre) at which a body of half extents rx, rz, moving along x at depth zr (from the centre), meets the polygon: [] when it never does.
func _firstLast(poly: Array, zr: float, rx: float, rz: float) -> Array:
	var hx: float = 0.0
	for q in poly:
		hx = maxf(hx, absf(q.x))
	var lim: float = hx + rx + 5.0
	var first: float = INF
	var last: float = -INF
	var x: float = -lim
	var prev: bool = false
	var px: float = x
	while x <= lim:
		var m: bool = _satRel(poly, Vector2(x, zr), rx, rz)
		if m and not prev and first == INF:
			first = _bisect(poly, zr, rx, rz, px, x)
		if prev and not m:
			last = _bisect(poly, zr, rx, rz, x, px)
		prev = m
		px = x
		x += 1.0
	if first == INF:
		return []
	if last == -INF:
		last = lim
	return [first, last]


func _bisect(poly: Array, zr: float, rx: float, rz: float, outside: float, inside: float) -> float:
	var a: float = outside
	var b: float = inside
	for k in range(40):
		var m: float = 0.5 * (a + b)
		if _satRel(poly, Vector2(m, zr), rx, rz) == _satRel(poly, Vector2(b, zr), rx, rz):
			b = m
		else:
			a = m
	return 0.5 * (a + b)


func _satRel(poly: Array, p: Vector2, rx: float, rz: float) -> bool:
	var body: Array = [p + Vector2(-rx, -rz), p + Vector2(rx, -rz), p + Vector2(rx, rz), p + Vector2(-rx, rz)]
	var axes: Array = [Vector2(1, 0), Vector2(0, 1)]
	for i in range(4):
		var e: Vector2 = poly[(i + 1) % 4] - poly[i]
		axes.append(Vector2(-e.y, e.x).normalized())
	for a in axes:
		var amin: float = INF
		var amax: float = -INF
		for q in poly:
			amin = minf(amin, q.dot(a))
			amax = maxf(amax, q.dot(a))
		var bmin: float = INF
		var bmax: float = -INF
		for q in body:
			bmin = minf(bmin, q.dot(a))
			bmax = maxf(bmax, q.dot(a))
		if bmax < amin - 1.0e-6 or bmin > amax + 1.0e-6:
			return false
	return true


## A fighter walking into a turned wall is stopped by the drawn wall: all the way along his walk his body is never inside the footprint as drawn, and he does meet it (he is stopped, or slides along its slant, and may walk off its corner).
func _wall(S: SimState, set: Array, deg: float) -> void:
	var f = S.fighters[0]
	var dt: float = SimConst.DT
	var rx: float = SimDepth.rx
	var rz: float = SimDepth.rz
	var tried: int = 0
	var good: int = 0
	var inside: int = 0
	var untouched: int = 0
	var lanes: int = 0
	for bi in set:
		if tried >= 4:
			break
		var b = S.buildings[bi]
		var poly: Array = _corners(b)
		var hx: float = 0.0
		for q in poly:
			hx = maxf(hx, absf(q.x))
		if _chord(poly, 0.0).is_empty():
			continue
		var z: float = b.z
		var x: float = SimWrap.wrap(b.x - hx - 200.0)
		var base: float = WorldStructures.baseY(S, b)
		var top: float = base + WorldStructures.curH(b)
		var flat: bool = true
		for s in range(0, 11):   # the ground he walks over, from where he starts to the wall: within the building's height, so he meets the wall and not its roof
			var gx: float = WorldTerrain.groundY(S, SimWrap.wrap(x + float(s) * 30.0), z)
			if gx < base - 60.0 or gx > base + 0.4 * WorldStructures.curH(b):
				flat = false
		if not flat:
			continue
		var y0: float = WorldTerrain.groundY(S, x, z) + 20.0
		var h0: Dictionary = WorldStructures.sweep(S, WorldStructures.along(S, x, b.x, rx), x, y0, z, b.x, y0, z, rx, SimDepth.ry, rz, false)
		if not h0.hit or int(h0.b) != bi or float(h0.t) <= 0.0:   # his way to it is clear of other buildings
			continue
		f.state = "locked"
		f.rush = null
		f.x = x
		f.y = WorldTerrain.groundY(S, x, z) + 20.0
		f.z = z
		f.zT = z
		f.vx = 0.0
		f.vy = 0.0
		f.vz = 0.0
		f.vzX = 0.0
		f.stunTicks = 0
		var pen: int = 0
		var touched: bool = false
		for t in range(500):
			f.vx = 150.0
			f.vz = 0.0
			var xp: float = f.x
			var yp: float = f.y
			var zp: float = f.z
			SimFighter.stepFighter(S, f, dt)
			if absf(f.z - z) > 0.5:
				touched = true   # a wall that slides him in depth has met him
			if SimDepth.clearStreet(f.z, f.z):
				lanes += 1   # in a street lane: the contact rule sweeps there once a swing has turned the line (SimBox.lineTurned), so a lane walk is held to the same rule
			if f.y < base - 2.0 * SimDepth.ry or f.y > top:
				continue   # over its roof or under its floor: not the wall's to stop
			if _sat(poly, f.x, f.z, maxf(rx - 0.05, 0.0), maxf(rz - 0.05, 0.0), b):
				pen += 1
				if pen == 1:
					var hh: Dictionary = WorldStructures.sweep(S, WorldStructures.along(S, xp, f.x, rx), xp, yp, zp, f.x, f.y, f.z, rx, SimDepth.ry, rz, false)
					_dbg("  first inside B%d tick %d: from rel (%.3f, %.3f) y %.1f to rel (%.3f, %.3f) y %.1f; before it the gap was %.3f; sweep of that step %s; clearStreet %s; k/sg of the building fa (%.3f %.3f) fb (%.3f %.3f)" % [bi, t, SimWrap.sdx(b.x, xp), zp - b.z, yp, SimWrap.sdx(b.x, f.x), f.z - b.z, f.y, _gapBody(poly, xp, zp, rx, rz, b), str(hh), str(SimDepth.clearStreet(zp, f.z)), b.fax, b.faz, b.fbx, b.fbz])
			elif _gapBody(poly, f.x, f.z, rx, rz, b) < 0.5:
				touched = true
		tried += 1
		_dbg("wall B%d: %d ticks inside the drawn footprint, touched %s, ended at x %.1f z %.1f from its centre (hx %.1f)" % [bi, pen, str(touched), SimWrap.sdx(b.x, f.x), f.z - b.z, hx])
		if pen == 0 and touched:
			good += 1
		inside += pen
		if not touched:
			untouched += 1
	ok(tried >= 2 and good == tried, "%+.0f deg wall: a fighter walking into %d turned walls is stopped by the drawn wall: %d of them never inside it and meeting it (%d ticks inside it in all, %d never met it; %d ticks in a street lane, swept like any other)" % [deg, tried, good, inside, untouched, lanes])


## The body's box (half extents rx, rz) to the polygon, in plan: 0 touching, else the gap by growing the box until it meets.
func _gapBody(poly: Array, px: float, pz: float, rx: float, rz: float, b) -> float:
	if _sat(poly, px, pz, rx, rz, b):
		return 0.0
	var lo: float = 0.0
	var hi: float = 60.0
	for i in range(24):
		var mid: float = 0.5 * (lo + hi)
		if _sat(poly, px, pz, rx + mid, rz + mid, b):
			hi = mid
		else:
			lo = mid
	return hi


## At a 0 degree turn every footprint is square and the reads give the square box's own sums.
func _square() -> void:
	var S := _new()
	SimSwing._applyTurn(S.frame, _pivot(S), 0.0)
	SimSwing._poses(S, true)
	var off: int = 0
	for b in S.buildings:
		if not SimBox.square(b):
			off += 1
	ok(off == 0, "square: every footprint is square at a 0 degree turn (%d not)" % off)
	var bad: int = 0
	var n: int = 0
	var badSweep: int = 0
	var nSw: int = 0
	var body: Array = WorldLanes.body()
	for bi in range(0, S.buildings.size(), 7):
		var b = S.buildings[bi]
		if not b.alive or absf(b.z) > BAND:
			continue
		n += 1
		for dir in [1.0, -1.0]:
			if WorldBrunt.nearEdge(b, dir, b.z) != SimWrap.wrap(b.x - dir * b.w * 0.5) or WorldBrunt.farEdgeAt(b, dir, b.z) != SimWrap.wrap(b.x + dir * b.w * 0.5):
				bad += 1
		if WorldBrunt.faceZ(b) != (b.z - signf(b.z) * b.d * 0.5 if b.z != 0.0 else 0.0) or WorldStructures.dz(b) != maxf(0.0, absf(b.z) - b.d * 0.5):
			bad += 1
		var x: float = SimWrap.wrap(b.x + rng.randf_range(-b.w, b.w))
		var z: float = b.z + rng.randf_range(-b.d, b.d)
		var ex: float = SimWrap.sdx(x, b.x)
		var dx: float = maxf(absf(ex) - b.w * 0.5, 0.0)
		var dz: float = maxf(absf(z - b.z) - b.d * 0.5, 0.0)
		var nf: Dictionary = WorldStructures.nearestFace(S, x, WorldStructures.baseY(S, b) + 10.0, z, 5000.0)
		if not nf.is_empty() and int(nf.b) == bi and float(nf.d) != sqrt(dx * dx + dz * dz):
			bad += 1
		# an x-only move from the left, at the building's depth: the old slab's own division
		var gy: float = WorldStructures.baseY(S, b)
		var y: float = gy + 0.5 * WorldStructures.curH(b)
		var x0: float = SimWrap.wrap(b.x - b.w * 0.5 - body[0] - 150.0)
		var hit: Dictionary = WorldStructures.sweep(S, [bi], x0, y - body[1], b.z, b.x, y - body[1], b.z, body[0], body[1], body[2], false)
		nSw += 1
		var cx: float = SimWrap.sdx(x0, b.x)
		var lo0: float = cx - b.w * 0.5 - body[0]
		var want: float = (lo0 - 0.0) / SimWrap.sdx(x0, b.x)
		if not hit.hit or float(hit.t) != want or hit.face != "end" or float(hit.nx) != -1.0 or int(hit.get("k", -1)) != 0 or float(hit.get("sg", 0.0)) != -1.0:
			badSweep += 1
	ok(bad == 0 and n > 30, "square: the edges, faceZ, dz and nearestFace give the square box's sums to the bit (%d of %d buildings off)" % [bad, n])
	ok(badSweep == 0 and nSw > 30, "square: an x move into a wall is met at the old slab's t, face end, k 0, sg -1 (%d of %d off)" % [badSweep, nSw])
	SimCore.dispose(S)


func _init() -> void:
	rng.seed = 20261201
	neg = Array(OS.get_cmdline_user_args()).has("--negative-control")
	var only: float = 0.0
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--turn="):
			only = float(str(a).substr(7))
	if not neg:
		_square()
	for deg in TURNS:
		if only != 0.0 and deg != only:
			continue
		_turned(deg)
	print("BOXTURNWORLD: %d check(s) failed%s" % [fails, " (negative control)" if neg else ""])
	end_check(0)
