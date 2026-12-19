extends SceneTree
## The flattened crater against Orb's rule (craters inside craters dig down from the old floor; nothing is lifted). Records written straight to the store on a hillside; ground read as the field plus the store.

var S: SimState
var x0: float
var z0: float = 0.0


func _q(dx: float, dz: float) -> Array:
	SimField.placeIn(S.frame, SimWrap.wrap(x0 + dx), z0 + dz)
	return [SimField.ox, SimField.oy, SimField.oz]


func _base(q: Array) -> float:
	return WorldStore._fieldH(S, q[0], q[1], q[2])


func _h(dx: float, dz: float) -> float:
	var q: Array = _q(dx, dz)
	return _base(q) + WorldStore.heightDelta(S, q[0], q[1], q[2])


func _grid(cx: float, cz: float, r: float) -> Array:
	var out: Array = []
	var n: int = 24
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var dx: float = r * float(i) / float(n)
			var dz: float = r * float(j) / float(n)
			if dx * dx + dz * dz <= r * r:
				out.append([cx + dx, cz + dz])
	return out


func _add(dx: float, dz: float, r: float, depth: float, rim: float) -> void:
	var q: Array = _q(dx, dz)
	WorldStore.add(S, q[0], q[1], q[2], r, depth, rim, 4.0, 0, 0, 0.0, 0)


func _fresh() -> void:
	S = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "planetSize": "small"})


func _init() -> void:
	_fresh()
	# the steepest 1,200-unit stretch of the line that stands well above the sea
	var best: float = 0.0
	var at: float = 0.0
	var x: float = 0.0
	while x < SimConst.W:
		x0 = x
		var a: float = _base(_q(-600.0, 0.0))
		var b: float = _base(_q(600.0, 0.0))
		var m: float = _base(_q(0.0, 0.0))
		if minf(minf(a, b), m) > 300.0 and absf(b - a) > best and absf(b - a) < 700.0:
			best = absf(b - a)
			at = x
		x += 200.0
	x0 = at
	var up: float = 1.0 if _base(_q(600.0, 0.0)) > _base(_q(-600.0, 0.0)) else -1.0
	print("SLOPE at x=%.0f: %.0f units of rise over 1,200 (centre %.0f above the sea)" % [at, best, _base(_q(0.0, 0.0))])
	var R: float = 600.0
	for flat in [true, false]:
		for bx in [0.45, -0.45, 0.0]:
			_fresh()
			x0 = at
			WorldCraters.setFlatten(flat)
			var g0: Array = _grid(0.0, 0.0, R * 1.45)
			var before: Array = []
			for p in g0:
				before.append(_h(p[0], p[1]))
			_add(0.0, 0.0, R, 150.0, 40.0)
			var lift1: float = 0.0
			var n1: int = 0
			var inside: int = 0
			for i in range(g0.size()):
				var p = g0[i]
				if p[0] * p[0] + p[1] * p[1] < (0.7 * R) * (0.7 * R):   # inside the bowl, away from the rim
					inside += 1
					var d: float = _h(p[0], p[1]) - before[i]
					if d > 1.0:
						n1 += 1
						lift1 = maxf(lift1, d)
			# a small blow inside the first, uphill, downhill or at the middle
			var cx: float = up * bx * R
			var rs: float = 200.0
			var g1: Array = _grid(cx, 0.0, rs * 1.45)
			var mid: Array = []
			for p in g1:
				mid.append(_h(p[0], p[1]))
			var floor_before: float = _h(cx, 0.0)
			_add(cx, 0.0, rs, 60.0, 16.0)
			var lift2: float = 0.0
			var n2: int = 0
			for i in range(g1.size()):
				var d2: float = _h(g1[i][0], g1[i][1]) - mid[i]
				if d2 > 1.0:
					n2 += 1
					lift2 = maxf(lift2, d2)
			print("C flatten=%s small=%s | first blow: %d of %d bowl points raised, by up to %.0f | second: %d of %d points raised, by up to %.0f; its middle went down %.0f (its own depth 60)" % [flat, "uphill" if bx > 0.0 else ("downhill" if bx < 0.0 else "middle"), n1, inside, lift1, n2, g1.size(), lift2, floor_before - _h(cx, 0.0)])
	quit()
