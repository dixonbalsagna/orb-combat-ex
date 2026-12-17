extends SceneTree
## Building footprints as drawn after a swing (SimBox; docs/architecture/pending/box-turn/plan.md):
##   godot --headless --path . --script res://sim/core/tools/box_turn_check.gd [-- --negative-control]
## 1. Square: at a field match's start, and after the line is re-anchored at rest (a 0 degree turn), every footprint is exactly square, and
##    every SimBox read gives the square box's own sums, to the bit, on random points.
## 2. Turned: the line turned 15, 30, 45, 90 and -60 degrees about the fight. Every building in the fight's band: its footprint is the drawn
##    one (its first-frame rectangle, each corner carried through the planet into the line as it is now, as bend.gdshaderinc draws it): the
##    turn of its ends within 0.05 degrees, its centre within 0.5, its corners within CORNER_TOL. Square (the negative control) parts them by
##    tens of units.
## 3. The turned box's reads against brute force: meets (the corners' separating axes), gap (the polygon's distance), span and cross (sampled
##    along the line), pushOut (out, and along its axis only).
## 4. A rollback across a turn puts the footprints back.
## 5. footIn, a footprint in another frame, reads what a pose there sets, to the bit.
## 6. edge and farEdge, with the body's extents: no jump at a turned footprint's extreme depth, and where a sampled body's box meets it.
## 7. In a street lane after a swing, a fighter walking into a turned wall stops at the drawn wall (with World's box-turn-world park).
## Ends on the verdict line.

const FIELD: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3}   # one on one, as written: in Orb's state the data's default is a Pile-On
const TURNS: Array = [15.0, 30.0, 45.0, 90.0, -60.0]
const BAND: float = 3000.0          # the fight's band in depth: the buildings a fight reads
const CORNER_TOL: float = 0.01      # of its longer side: the footprint is the map's at its centre, and across a big one far round the planet the curve bends the drawn one by a few units
const SAMPLES: int = 4000

var fails: int = 0
var neg: bool = false
var rng := RandomNumberGenerator.new()


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


func _new() -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, FIELD.duplicate())
	return S


func _pivot(S: SimState) -> float:
	var a = S.fighters[0]
	return SimWrap.wrap(a.x + SimWrap.sdx(a.x, S.fighters[1].x) * 0.5)


## Every footprint exactly square?
func _allSquare(S: SimState) -> int:
	var off: int = 0
	for b in S.buildings:
		if not SimBox.square(b) or b.fax != 1.0 or b.faz != 0.0 or b.fbx != 0.0 or b.fbz != 1.0:
			off += 1
	return off


## 1. Square: the turn and the reads, to the bit.
func _square() -> void:
	var S := _new()
	ok(S.frame != null and S.bJ.size() == S.buildings.size() * 4 and S.buildings.size() > 0, "a field match: %d buildings, each with a footprint" % S.buildings.size())
	ok(_allSquare(S) == 0, "at the start every building is square (%d not)" % _allSquare(S))
	SimSwing._applyTurn(S.frame, SimWrap.wrap(S.frame.x0 + 7000.0), 0.0)   # the line re-anchored at rest: the same line, its numbers' last bits not
	SimSwing._poses(S, true)
	ok(_allSquare(S) == 0, "re-anchored at rest, every building is still exactly square (%d not)" % _allSquare(S))
	var diff: Dictionary = {}
	var n: int = S.buildings.size()
	for k in range(SAMPLES):
		var b = S.buildings[rng.randi_range(0, n - 1)]
		var px: float = SimWrap.wrap(b.x + rng.randf_range(-1500.0, 1500.0))
		var pz: float = b.z + rng.randf_range(-1500.0, 1500.0)
		var rx: float = rng.randf_range(0.0, 80.0)
		var rz: float = rng.randf_range(0.0, 80.0)
		var dir: float = 1.0 if rng.randf() < 0.5 else -1.0
		_same(diff, "halfX", SimBox.halfX(b), b.w * 0.5)
		_same(diff, "halfZ", SimBox.halfZ(b), b.d * 0.5)
		SimBox.local(b, px, pz)
		_same(diff, "local u", SimBox.u, SimWrap.sdx(b.x, px))
		_same(diff, "local v", SimBox.v, pz - b.z)
		_same(diff, "meets", SimBox.meets(b, px, pz, rx, rz), absf(SimWrap.sdx(px, b.x)) <= b.w * 0.5 + rx and absf(pz - b.z) <= b.d * 0.5 + rz)
		var gx: float = maxf(absf(SimWrap.sdx(px, b.x)) - b.w * 0.5, 0.0)   # WorldStructures.nearestFace's
		var gz: float = maxf(absf(pz - b.z) - b.d * 0.5, 0.0)
		_same(diff, "gap", SimBox.gap(b, px, pz), sqrt(gx * gx + gz * gz))
		_same(diff, "edge", SimBox.edge(b, pz, dir), SimWrap.wrap(b.x - dir * b.w * 0.5))
		_same(diff, "far edge", SimBox.farEdge(b, pz, dir), SimWrap.wrap(b.x + dir * b.w * 0.5))
		SimBox.span(b, pz, rx, rz)
		_same(diff, "span", [SimBox.lo, SimBox.hi], [-(b.w * 0.5 + rx), b.w * 0.5 + rx])
		SimBox.pushOut(b, 0, dir, px, pz, rx, rz, SimDepth.SKIN)
		_same(diff, "push out an end", [SimBox.x, SimBox.z], [SimWrap.wrap(b.x + dir * (b.w * 0.5 + rx + SimDepth.SKIN)), pz])
		SimBox.pushOut(b, 1, dir, px, pz, rx, rz, SimDepth.SKIN)
		_same(diff, "push out a front", [SimBox.x, SimBox.z], [px, b.z + dir * (b.d * 0.5 + rz + SimDepth.SKIN)])
		SimBox.axis(b, 0, rx, rz)
		_same(diff, "axis 0", [SimBox.nx, SimBox.nz, SimBox.hw], [1.0, 0.0, b.w * 0.5 + rx])
		SimBox.toStrip(b, px - b.x, pz)
		_same(diff, "to strip", [SimBox.x, SimBox.z], [SimWrap.wrap(b.x + (px - b.x)), b.z + pz])
		_same(diff, "axes", SimBox.axes(b), 2)
	var bad: Array = diff.keys()
	ok(bad.is_empty(), "square, every read is the square box's own sums to the bit, on %d random points (%s)" % [SAMPLES, "all the same" if bad.is_empty() else "differ: " + str(diff)])
	SimCore.dispose(S)


func _same(diff: Dictionary, what: String, got, want) -> void:
	if typeof(got) != typeof(want) or got != want:
		diff[what] = int(diff.get(what, 0)) + 1


## The drawn box's corner (su, sv) of building b in the line as it is now: its first-frame rectangle carried through the planet. Sets out [x, z].
func _drawn(S: SimState, b, su: float, sv: float) -> Array:
	SimField.placeIn(S.frame0, float(b.g.x) + su * b.w * 0.5, float(b.g.z) + sv * b.d * 0.5)
	SimField.stripIn(S.frame, SimField.ox, SimField.oy, SimField.oz)
	return [SimField.sx, SimField.sz]


## 2. Turned: the sim's box against the drawn box.
func _turned() -> void:
	for deg in TURNS:
		var S := _new()
		var px: float = _pivot(S)
		SimSwing._applyTurn(S.frame, px, deg)
		SimSwing._poses(S, true)
		var nb: int = 0
		var worstAng: float = 0.0
		var worstC: float = 0.0
		var worstCorner: float = 0.0
		var worstRel: float = 0.0
		var cornerGaps: Array = []
		var squareGaps: Array = []
		var worstSize: float = 0.0
		for b in S.buildings:
			if absf(b.z) > BAND or not b.alive:
				continue
			nb += 1
			var e0: Array = _drawn(S, b, -1.0, 0.0)
			var e1: Array = _drawn(S, b, 1.0, 0.0)
			var ang: float = rad_to_deg(atan2(e1[1] - e0[1], SimWrap.sdx(e0[0], e1[0])))
			var simAng: float = rad_to_deg(atan2(b.faz, b.fax))
			worstAng = maxf(worstAng, absf(wrapf(ang - simAng, -180.0, 180.0)))
			var c0: Array = _drawn(S, b, 0.0, 0.0)
			worstC = maxf(worstC, Vector2(SimWrap.sdx(b.x, c0[0]), c0[1] - b.z).length())
			worstSize = maxf(worstSize, absf(Vector2(SimWrap.sdx(e0[0], e1[0]), e1[1] - e0[1]).length() - b.w))
			var g: float = 0.0
			var g0: float = 0.0
			for su in [-1.0, 1.0]:
				for sv in [-1.0, 1.0]:
					var d: Array = _drawn(S, b, su, sv)
					SimBox.toStrip(b, su * b.w * 0.5, sv * b.d * 0.5)
					var sx: float = SimBox.x
					var sz: float = SimBox.z
					if neg:   # the negative control: the turn ignored, the box square to the line as it is now
						sx = SimWrap.wrap(b.x + su * b.w * 0.5)
						sz = b.z + sv * b.d * 0.5
					g = maxf(g, Vector2(SimWrap.sdx(sx, d[0]), d[1] - sz).length())
					g0 = maxf(g0, Vector2(SimWrap.sdx(SimWrap.wrap(b.x + su * b.w * 0.5), d[0]), d[1] - (b.z + sv * b.d * 0.5)).length())
			cornerGaps.append(g)
			squareGaps.append(g0)
			worstCorner = maxf(worstCorner, g)
			worstRel = maxf(worstRel, g / maxf(b.w, b.d))
		cornerGaps.sort()
		squareGaps.sort()
		var med: float = cornerGaps[cornerGaps.size() / 2] if nb > 0 else 0.0
		var med0: float = squareGaps[squareGaps.size() / 2] if nb > 0 else 0.0
		print("turn %.0f: %d buildings in the band; its ends' turn off by at most %.4f deg; centre %.3f; corners median %.2f, worst %.2f (the drawn width differs from w by up to %.1f: the first frame's latitude); square, they'd part by median %.1f, worst %.1f" % [deg, nb, worstAng, worstC, med, worstCorner, worstSize, med0, squareGaps[squareGaps.size() - 1] if nb > 0 else 0.0])
		ok(nb > 0, "turn %.0f: buildings in the band (%d)" % [deg, nb])
		if not neg:
			ok(worstAng < 0.05, "turn %.0f: each footprint's ends turn as the drawn one's (worst %.4f deg)" % [deg, worstAng])
			ok(worstC < 0.5, "turn %.0f: each centre is the drawn one's (worst %.3f)" % [deg, worstC])
		ok(worstRel < CORNER_TOL, "turn %.0f: each footprint's corners are the drawn ones within %.0f%% of its longer side (worst %.2f%%; in units worst %.2f, median %.2f)" % [deg, CORNER_TOL * 100.0, worstRel * 100.0, worstCorner, med])
		if deg == 30.0 and not neg:
			_brute(S)
			_edges(S)
			_rollback(S)
			_footIn(S)
		SimCore.dispose(S)


## 3. The turned box's reads against brute force, on buildings in the band.
func _brute(S: SimState) -> void:
	var list: Array = []
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if absf(b.z) <= BAND and b.alive and not SimBox.square(b):
			list.append(i)
	ok(list.size() > 20, "turned buildings to test against brute force (%d)" % list.size())
	if list.is_empty():
		return
	var badMeet: int = 0
	var badGap: int = 0
	var worstGap: float = 0.0
	var badSpan: int = 0
	var worstSpan: float = 0.0
	var spans: int = 0
	var badCross: int = 0
	var crosses: int = 0
	var badPush: int = 0
	var pushes: int = 0
	for k in range(SAMPLES):
		var b = S.buildings[list[rng.randi_range(0, list.size() - 1)]]
		var reach: float = SimBox.halfDiag(b.w, b.d) + 150.0
		var px: float = SimWrap.wrap(b.x + rng.randf_range(-reach, reach))
		var pz: float = b.z + rng.randf_range(-reach, reach)
		var rx: float = rng.randf_range(0.0, 60.0)
		var rz: float = rng.randf_range(0.0, 60.0)
		var poly: Array = _corners(b)
		if SimBox.meets(b, px, pz, rx, rz) != _satBrute(poly, px, pz, rx, rz, b):
			badMeet += 1
		var gb: float = _gapBrute(poly, px, pz, b)
		var gm: float = SimBox.gap(b, px, pz)
		worstGap = maxf(worstGap, absf(gm - gb))
		if absf(gm - gb) > 1.0e-3:   # (the brute force is in Vector2, float32)
			badGap += 1
		if k % 32 == 0:   # span: the line at pz, sampled every 0.25
			spans += 1
			var met: bool = SimBox.span(b, pz, rx, rz)
			var lo: float = SimBox.lo
			var hi: float = SimBox.hi
			var first: float = INF
			var last: float = -INF
			var t: float = -reach - rx - 10.0
			while t <= reach + rx + 10.0:
				if _satBrute(poly, SimWrap.wrap(b.x + t), pz, rx, rz, b):
					first = minf(first, t)
					last = maxf(last, t)
				t += 0.25
			if met != (first <= last):
				badSpan += 1
			elif met:
				var e: float = maxf(absf(first - lo), absf(last - hi))
				worstSpan = maxf(worstSpan, e)
				if e > 0.3:
					badSpan += 1
		if k % 32 == 1:   # cross: a move from outside, sampled 2000 times along it
			if SimBox.meets(b, px, pz, rx, rz):
				continue
			crosses += 1
			var ddx: float = rng.randf_range(-2.0, 2.0) * reach
			var ddz: float = rng.randf_range(-2.0, 2.0) * reach
			var hit: bool = SimBox.cross(b, px, pz, ddx, ddz, rx, rz)
			var tb: float = -1.0
			for j in range(2001):
				var tt: float = float(j) / 2000.0
				if _satBrute(poly, SimWrap.wrap(px + ddx * tt), pz + ddz * tt, rx, rz, b):
					tb = tt
					break
			if hit != (tb >= 0.0):
				if not (hit and (SimBox.t0 > 0.9995 or SimBox.t1 - SimBox.t0 < 0.0005)) and not (not hit and tb > 0.9995):   # (a graze between two samples, or at the move's end: the sampling's, not the test's)
					badCross += 1
			elif hit and absf(SimBox.t0 - tb) > 0.0006:
				badCross += 1
		if k % 8 == 2:   # pushOut: a body inside, out by its least penetration
			if not SimBox.meets(b, px, pz, rx, rz):
				continue
			pushes += 1
			SimBox.pen(b, px, pz, rx, rz)
			var kk: int = SimBox.k
			var sgn: float = SimBox.sg
			SimBox.pushOut(b, kk, sgn, px, pz, rx, rz, 0.5)
			var ox: float = SimBox.x
			var oz: float = SimBox.z
			SimBox.normal(b, kk, sgn)
			var fnx: float = SimBox.nx   # (copied: the next SimBox call writes the outputs)
			var fnz: float = SimBox.nz
			var mx: float = SimWrap.sdx(px, ox)
			var mz: float = oz - pz
			var side: float = absf(mx * fnz - mz * fnx)   # the move's part across the normal
			if SimBox.meets(b, ox, oz, rx, rz) or side > 1.0e-6 or not SimBox.meets(b, SimWrap.wrap(ox - fnx * 0.6), oz - fnz * 0.6, rx, rz):
				badPush += 1
	ok(badMeet == 0, "meets is the corners' separating axes (%d of %d differ)" % [badMeet, SAMPLES])
	ok(badGap == 0, "gap is the distance to the drawn polygon (%d off, worst %.6f)" % [badGap, worstGap])
	ok(badSpan == 0 and spans > 0, "span is where the line meets it, sampled every 0.25 (%d of %d off, worst %.3f)" % [badSpan, spans, worstSpan])
	ok(badCross == 0 and crosses > 0, "cross enters where a move sampled 2000 times first meets it (%d of %d off)" % [badCross, crosses])
	ok(badPush == 0 and pushes > 0, "pushOut puts a body inside out, along the face's normal only, skin past it: 0.6 back is inside again (%d of %d off)" % [badPush, pushes])


## The footprint's four corners, from its centre (Vector2 is float32: small numbers).
func _corners(b) -> Array:
	var out: Array = []
	for p in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
		SimBox.toStrip(b, p[0] * b.w * 0.5, p[1] * b.d * 0.5)
		out.append(Vector2(SimWrap.sdx(b.x, SimBox.x), SimBox.z - b.z))
	return out


## A body's box (half extents rx, rz) at (px, pz) against the polygon: the separating axes of the polygon's edges and the strip's.
func _satBrute(poly: Array, px: float, pz: float, rx: float, rz: float, b) -> bool:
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
		if bmax < amin - 1.0e-7 or bmin > amax + 1.0e-7:
			return false
	return true


## A point's distance to the polygon: 0 inside, else the nearest edge.
func _gapBrute(poly: Array, px: float, pz: float, b) -> float:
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


## 6. edge and farEdge read where the body (SimDepth's half extents) meets a turned footprint: no jump at its extreme depth (WorldBrunt.faceZ's,
## where a bare line touches only a corner: Encounter's review), and the same as a body's box sampled along the line.
func _edges(S: SimState) -> void:
	SimDepth._ensure()
	var rx: float = SimDepth.rx
	var rz: float = SimDepth.rz
	var n: int = 0
	var jumps: int = 0
	var worstJump: float = 0.0
	var bare: int = 0
	var bareN: int = 0
	var bareGaps: Array = []
	var off: int = 0
	var worstOff: float = 0.0
	var sampled: int = 0
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if absf(b.z) > BAND or SimBox.square(b) or not b.alive:
			continue
		n += 1
		var hz: float = SimBox.halfZ(b)
		for side in [-1.0, 1.0]:
			var zx: float = b.z + side * hz   # an extreme depth: a corner of the footprint, no more
			for dir in [-1.0, 1.0]:
				var e0: float = SimBox.edge(b, zx, dir)
				for nudge in [-1.0e-7, 1.0e-7]:
					var j: float = absf(SimWrap.sdx(e0, SimBox.edge(b, zx + nudge * maxf(1.0, absf(zx)), dir)))
					worstJump = maxf(worstJump, j)
					if j > 0.01:
						jumps += 1
				var f0: float = SimBox.farEdge(b, zx, dir)
				if absf(SimWrap.sdx(f0, SimBox.farEdge(b, zx + 1.0e-7 * maxf(1.0, absf(zx)), dir))) > 0.01:
					jumps += 1
				bareN += 1
				var inMet: bool = SimBox.span(b, zx - side * 1.0e-6, 0.0, 0.0)   # a bare line just inside: the corner
				var inX: float = SimBox.lo if dir > 0.0 else SimBox.hi
				if not SimBox.span(b, zx, 0.0, 0.0):   # ... and at the extreme: met by rounding, or the bounding box
					bare += 1
					if inMet:
						bareGaps.append(absf((SimBox.lo if dir > 0.0 else SimBox.hi) - inX))
		if n % 3 == 0 and sampled < 150:   # against a body's box sampled every 0.25 along the line, at a random depth it can touch
			sampled += 1
			var poly: Array = _corners(b)
			var z: float = b.z + rng.randf_range(-(hz + rz) + 1.0, hz + rz - 1.0)
			var reach: float = SimBox.halfDiag(b.w, b.d) + rx + 10.0
			for dir in [-1.0, 1.0]:
				var first: float = INF
				var last: float = -INF
				var t: float = -reach
				while t <= reach:
					if _satBrute(poly, SimWrap.wrap(b.x + t), z, rx, rz, b):
						first = minf(first, t)
						last = maxf(last, t)
					t += 0.25
				if first > last:
					continue
				var want: float = (first + rx) if dir > 0.0 else (last - rx)   # its leading side where the box first touches
				var got: float = SimWrap.sdx(b.x, SimBox.edge(b, z, dir))
				var e: float = absf(got - want)
				worstOff = maxf(worstOff, e)
				if e > 0.3:
					off += 1
	bareGaps.sort()
	print("edges: %d turned buildings; a bare line at an extreme depth misses by rounding in %d of %d reads, its bounding-box answer then a median %.0f, at most %.0f from the corner (Encounter's finding); edge and farEdge, with the body: worst jump %.6f" % [n, bare, bareN, bareGaps[bareGaps.size() / 2] if bareGaps.size() > 0 else 0.0, bareGaps[bareGaps.size() - 1] if bareGaps.size() > 0 else 0.0, worstJump])
	ok(n > 0 and jumps == 0, "edge and farEdge don't jump at a turned footprint's extreme depth, where a bare line touches only a corner (%d reads; %d jump, worst %.6f)" % [bareN * 3, jumps, worstJump])
	ok(sampled > 0 and off == 0, "edge is where a body's box sampled along the line first meets it, its leading side (%d buildings, %d off, worst %.3f)" % [sampled, off, worstOff])


## 7. A street lane after a swing (World's BOXTURNWORLD finding, 2026-12-01): a turned building's drawn footprint can lie over a lane, and the
## contact rule's lane shortcut (SimDepth.clearStreet) holds only while the line is the first frame's. A fighter set in a lane, at a depth
## where a turned footprint reaches into it, walks along x into it (stepFighter, depth on; World's sweep): never inside the drawn footprint,
## and he meets it. Needs World's box-turn-world park (its turned sweep).
func _lanes() -> void:
	SimDepth._ensure()
	var rx: float = SimDepth.rx
	var rz: float = SimDepth.rz
	var tried: int = 0
	var good: int = 0
	var inside: int = 0
	for deg in [30.0, 45.0]:
		var S := SimCore.createSim()
		var su: Dictionary = FIELD.duplicate()
		su["depth"] = true
		SimCore.newMatch(S, 77, {"p1": false, "p2": false}, su)
		var px: float = _pivot(S)
		SimSwing._applyTurn(S.frame, px, deg)
		SimSwing._poses(S, true)
		var f = S.fighters[0]
		var dt: float = SimConst.DT
		var walks: int = 0
		for bi in range(S.buildings.size()):
			if walks >= 4:
				break
			var b = S.buildings[bi]
			if not b.alive or SimBox.square(b) or absf(SimWrap.sdx(px, b.x)) > 20000.0:
				continue
			var lz: float = NAN   # a depth in a street lane where the drawn footprint reaches
			for l in SimDepth.lanes:
				var hi: float = float(l[0]) - rz - SimDepth.SKIN - 1.0
				var lo: float = float(l[1]) + rz + SimDepth.SKIN + 1.0
				var z: float = clampf(b.z, lo, hi)
				if lo <= hi and SimBox.span(b, z, 0.0, 0.0):
					lz = z
					break
			if is_nan(lz) or not SimDepth.clearStreet(lz, lz):
				continue
			var x: float = SimWrap.wrap(b.x - SimBox.halfX(b) - 200.0)
			var base: float = WorldStructures.baseY(S, b)
			var flat: bool = true
			for s in range(0, 11):   # (the ground to the wall within its height: he meets the wall, not its roof)
				var gx: float = WorldTerrain.groundY(S, SimWrap.wrap(x + float(s) * 30.0), lz)
				if gx < base - 60.0 or gx > base + 0.4 * WorldStructures.curH(b):
					flat = false
			if not flat:
				continue
			var y0: float = WorldTerrain.groundY(S, x, lz) + 20.0
			var h0: Dictionary = WorldStructures.sweep(S, WorldStructures.along(S, x, b.x, rx), x, y0, lz, b.x, y0, lz, rx, SimDepth.ry, rz, false)
			if not h0.hit or int(h0.b) != bi or float(h0.t) <= 0.0:   # his way to it is clear of other buildings
				continue
			walks += 1
			tried += 1
			var poly: Array = _corners(b)
			f.state = "locked"
			f.rush = null
			f.x = x
			f.y = y0
			f.z = lz
			f.zT = lz
			f.vx = 0.0
			f.vy = 0.0
			f.vz = 0.0
			f.vzX = 0.0
			f.stunTicks = 0
			var pen: int = 0
			var touched: bool = false
			var top: float = base + WorldStructures.curH(b)
			for k in range(500):
				f.vx = 150.0
				f.vz = 0.0
				SimFighter.stepFighter(S, f, dt)
				if f.y < base - 2.0 * SimDepth.ry or f.y > top:
					continue
				if _satBrute(poly, f.x, f.z, maxf(rx - 0.05, 0.0), maxf(rz - 0.05, 0.0), b):
					pen += 1
				elif _satBrute(poly, f.x, f.z, rx + 0.5, rz + 0.5, b) or absf(f.z - lz) > 0.5:
					touched = true
			inside += pen
			if pen == 0 and touched:
				good += 1
			print("lane walk, %.0f deg, B%d from depth %.0f (in a lane): %d ticks inside the drawn footprint, met it %s, ended %.1f along and %.1f in depth from its centre" % [deg, bi, lz, pen, str(touched), SimWrap.sdx(b.x, f.x), f.z - b.z])
		SimCore.dispose(S)
	ok(tried >= 2 and good == tried, "in a street lane after a swing, a fighter walking into a turned wall is stopped by the drawn wall: %d of %d never inside it and meeting it (%d ticks inside in all)" % [good, tried, inside])


## 5. footIn reads a building's footprint in another frame (a plan's line) exactly as a pose there would set it, and writes nothing.
func _footIn(S: SimState) -> void:
	var px: float = _pivot(S)
	var fr = S.frame.copy()
	SimSwing._applyTurn(fr, px, 20.0)
	var j0: PackedFloat64Array = S.bJ.duplicate()
	var got: Dictionary = {}
	for i in range(S.buildings.size()):
		if absf(S.buildings[i].z) > BAND:
			continue
		var sq: bool = SimBox.footIn(S, fr, i)
		got[i] = [sq, SimBox._fax, SimBox._faz, SimBox._fbx, SimBox._fbz, SimBox.halfZLoaded()]
	var wrote: bool = S.bJ != j0
	SimSwing._applyTurn(S.frame, px, 20.0)
	SimSwing._poses(S, true)
	var off: int = 0
	for i in got:
		var b = S.buildings[i]
		var g: Array = got[i]
		var want: Array = [SimBox.square(b), b.fax, b.faz, b.fbx, b.fbz, SimBox.halfZ(b)]
		if not g[0]:
			if g != want:
				off += 1
		elif not want[0]:
			off += 1
	ok(not wrote and off == 0 and got.size() > 0, "footIn reads a footprint in another frame as a pose there sets it, to the bit, and writes nothing (%d buildings, %d differ, wrote %s)" % [got.size(), off, str(wrote)])


## 4. A rollback across a turn: a snapshot, another 20 degrees, the restore. The footprints are what they were.
func _rollback(S: SimState) -> void:
	var j0: PackedFloat64Array = S.bJ.duplicate()
	var snap: NetSnapshot = NetSnapshot.take(S)
	SimSwing._applyTurn(S.frame, _pivot(S), 20.0)
	SimSwing._poses(S, true)
	var moved: bool = S.bJ != j0
	NetSnapshot.restore(S, snap)
	var back: int = 0
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.fax != j0[i * 4] or b.faz != j0[i * 4 + 1] or b.fbx != j0[i * 4 + 2] or b.fbz != j0[i * 4 + 3]:
			back += 1
	ok(moved and back == 0, "a rollback across a turn puts every footprint back (moved %s, %d differ)" % [str(moved), back])


func _init() -> void:
	rng.seed = 20261201
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			neg = true
	if neg:
		_turned()
		print("BOX TURN negative control: %d check(s) failed (it must fail the corner rows)" % fails)
		quit(0 if fails >= TURNS.size() else 1)
		return
	_square()
	_turned()
	_lanes()
	print("BOX TURN: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
