extends "res://sim/world/tools/check_base.gd"
## The coast kind (WorldLandmarks.coasts, coastsInView and inSight's withCoasts; Game Design rulings-2026-12-15 section 6.3). Ends on "LANDMARKS COAST: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/landmarks_coast_check.gd [-- --negative-control]
## The world is the one Rendering's inview-check read (a small planet, generator 3), the views its lenses' (docs/world/runs/landmarks-sight/cases.csv). Rows: the coasts are placed once, apart, each a shore (land and sea
## both within 700 units); their ids sit above every place and peak; coastsInView lists them as inView lists a landmark; inSight asks for them only when told to, last, and each one shown is one sees() shows; the picture
## rule bites on them (some in range of a view are hidden). The negative control takes the ground test and the frame's edge out: the last row must fail.

const CASES: String = "res://docs/world/runs/landmarks-sight/cases.csv"

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _views() -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	var lines: PackedStringArray = FileAccess.get_file_as_string(CASES).split("\n")
	var head: PackedStringArray = lines[0].split(",")
	for i in range(1, lines.size()):
		if lines[i].strip_edges() == "":
			continue
		var f: PackedStringArray = lines[i].split(",")
		var r: Dictionary = {}
		for k in range(head.size()):
			r[head[k]] = f[k]
		var key: String = "%s|%s|%s" % [r.seed, r.tick, r.view]
		if not seen.has(key):
			seen[key] = true
			out.append({"M": [float(r.Mx), float(r.My), float(r.Mz)], "N": [float(r.Nx), float(r.Ny), float(r.Nz)], "eye": float(r.eye_alt)})
	return out


func _arc(R: float, a: Array, b: Array) -> float:
	return R * acos(clampf(a[0] * b[0] + a[1] * b[1] + a[2] * b[2], -1.0, 1.0))


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "planetSize": "small"})
	var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
	var R: float = P.R
	var d: Dictionary = WorldLandmarks.data()
	if control:
		d.lens.clear = -1.0e9
		d.lens.bottomMarginDeg = -90.0
	var before: String = str(SimHash.stateHash(S).gameplay)
	var cs: Array = WorldLandmarks.coasts(P)
	var most: int = int(d.coasts.max)
	var apart: float = float(d.coasts.apart)

	var units: bool = true
	var spread: float = 1.0e9
	for i in range(cs.size()):
		var q: Array = cs[i].q
		units = units and absf(q[0] * q[0] + q[1] * q[1] + q[2] * q[2] - 1.0) < 1.0e-9
		for j in range(i):
			spread = minf(spread, _arc(R, q, cs[j].q))
	ok(cs.size() >= 8 and cs.size() <= most and units and spread >= apart - 1.0 and WorldLandmarks.coasts(P) == cs, "%d coasts (8 to %d), each a unit vector, no two nearer than %.0f (nearest %.0f), the same list on a second ask" % [cs.size(), most, apart, spread])

	var shore: int = 0
	var open_sea: int = 0
	for cst in cs:
		var q: Array = cst.q
		var a: Array = [q[1], -q[0], 0.0]
		if absf(q[2]) < 0.9 and (a[0] != 0.0 or a[1] != 0.0):
			var l: float = sqrt(a[0] * a[0] + a[1] * a[1])
			a = [a[0] / l, a[1] / l, 0.0]
		else:
			a = [0.0, q[2], -q[1]]
			var l2: float = sqrt(a[1] * a[1] + a[2] * a[2])
			a = [0.0, a[1] / l2, a[2] / l2]
		var b: Array = [q[1] * a[2] - q[2] * a[1], q[2] * a[0] - q[0] * a[2], q[0] * a[1] - q[1] * a[0]]
		var land: bool = false
		var sea: bool = false
		for k in range(16):
			var ang: float = float(k % 8) * SimMathx.PI / 4.0
			var t: float = (350.0 if k < 8 else 700.0) / R
			var ca: float = SimDetMath.cos(ang) * SimDetMath.sin(t)
			var sa: float = SimDetMath.sin(ang) * SimDetMath.sin(t)
			var ct: float = SimDetMath.cos(t)
			var p: Array = [q[0] * ct + a[0] * ca + b[0] * sa, q[1] * ct + a[1] * ca + b[1] * sa, q[2] * ct + a[2] * ca + b[2] * sa]
			var h: float = WorldField.heightBake(P, p[0], p[1], p[2])
			land = land or h >= 0.0
			sea = sea or h <= -float(d.coasts.seaBelow) * 0.5
		shore += 1 if land and sea else 0
		open_sea += 0 if land else 1
	ok(shore == cs.size() and open_sea == 0, "every coast is a shore: land and sea both within 700 units (a ring at 350 and one at 700) of %d of %d, none in open sea (%d)" % [shore, cs.size(), open_sea])

	var base: int = P.n + int(d.peaks.max)
	var ids_ok: bool = true
	var views: Array = _views()
	var listed: int = 0
	var fields_ok: bool = true
	var inRange: int = 0
	var shown: int = 0
	var rise: float = float(d.coasts.rise)
	var order_ok: bool = true
	var added_ok: bool = true
	var plain_ok: bool = true
	for v in views:
		var eye: float = v.eye
		var list: Array = WorldLandmarks.coastsInView(S, v.M, eye)
		listed += list.size()
		var inV: Array = WorldLandmarks.inView(S, v.M, eye)
		for e in list:
			fields_ok = fields_ok and e.keys() == ["kind", "id", "q", "rad", "count", "top", "seenTo", "own"] and e.kind == "coast" and absf(float(e.top) - rise) < 1.0e-9 and int(e.count) == 0
			ids_ok = ids_ok and int(e.id) >= base and int(e.id) < base + cs.size()
			for f in inV:
				ids_ok = ids_ok and int(f.id) != int(e.id)
			inRange += 1
		var plain: Array = WorldLandmarks.inSight(S, v.M, v.N, eye)
		var with: Array = WorldLandmarks.inSight(S, v.M, v.N, eye, true)
		for e in plain:
			plain_ok = plain_ok and e.kind != "coast"
		var k: int = 0
		for e in with:
			if e.kind == "coast":
				shown += 1
				added_ok = added_ok and WorldLandmarks.sees(S, v.M, v.N, eye, e).shows
				k += 1
			else:
				order_ok = order_ok and k == 0
		order_ok = order_ok and with.size() == plain.size() + k
		for i in range(plain.size()):
			order_ok = order_ok and int(plain[i].id) == int(with[i].id)
	ok(cs.size() > 0 and ids_ok and fields_ok, "coasts' ids are a planet's places (%d) plus the peaks' room (%d) plus their index, above every place and peak; coastsInView lists %d in all in the %d views as inView does (kind, top, count)" % [P.n, int(d.peaks.max), listed, views.size()])
	ok(plain_ok and order_ok and added_ok, "inSight asks for coasts only when told to; told to, it is the same list with the coasts the picture shows added last (%d shown), each one sees() shows" % shown)
	ok(inRange > 10 and shown > 0 and shown < inRange, "the picture rule bites on them: %d of the %d coasts in range of these views are shown" % [shown, inRange])

	var h0: Array = WorldLandmarks.coastsInView(S, views[0].M, views[0].eye)
	ok(str(SimHash.stateHash(S).gameplay) == before and WorldLandmarks.coastsInView(S, views[0].M, views[0].eye) == h0, "pure: the match's hash unmoved and the same list a second time")
	SimCore.dispose(S)
	WorldPin.arena()
	var H := SimCore.createSim()
	SimCore.newMatch(H, 1, {"p1": false, "p2": false}, {"horde": false, "intro": false})
	ok(WorldLandmarks.coastsInView(H, views[0].M, 500.0).is_empty() and WorldLandmarks.inSight(H, views[0].M, views[0].N, 500.0, true).is_empty(), "the hand-made world has no coast")
	SimCore.dispose(H)
	print("LANDMARKS COAST: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)
