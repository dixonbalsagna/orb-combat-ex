extends SceneTree
## A tile of ground that's a copy of a wider one takes a new crater's level floor at its own points (RenderTileField.copies_keep; docs/rendering/pending/copies-keep/README.md). It was copied again from the wider tile,
## which runs straight where the floor bends, and the ground moved up to 33 units a quarter of a second after the blow. No trench, burn or heap here: craters on a hill, over copies in the picture.
##   0. the stage: copies in the picture under the crater, whose floor bends between the wider tile's points;
##   1. when the tiles take the crater over, no point inside a copy moves (its outermost ones may: told, not judged);
##   2. walked all along their edges, the copies lie on the wider tile's own lines, and two copies side by side at one height: nothing opens;
##   3. a second, deeper crater over the first: the same two;
##   4. both taken back by a rollback: the copies are what they were before the first.
##
##   godot --headless --path . --script res://render/tools/copies_keep_check.gd [-- --copiedagain]   (as before: row 1 must fail) [-- --looseedge]   (row 2 must fail)

const WIDE: float = 240.0   # units: the crater's radius
const BAR: float = 0.6      # ... what a depth's note may be off (RenderTileField.NOTE_ROOM): under a pixel from 1,350 units off
const SHUT: float = 0.05    # ... an opening at an edge that nobody can see
const BENDS: float = 3.0    # ... the least the floor must bend between two of the wider tile's points, or this proves nothing

var main: Node
var tg: RenderTileGround
var fd: RenderTileField
var S: SimState
var fails: int = 0


func _initialize() -> void:
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	fails += 0 if cond else 1


func _frame() -> void:
	main.host._marks0 = int(S.storeN)
	main.host.acc += SimConst.DT
	tg.apply(main.host, main.pane.view_cam_x, Vector2(1280, 720))


func _settle() -> void:
	var slice: int = RenderTileField.steady_slice
	RenderTileField.steady_slice = 200000
	var quiet: int = 0
	for k in range(30000):
		_frame()
		quiet = quiet + 1 if fd.at_rest() and fd._off_late.is_empty() and not fd._off_open and int(S.storeN) == fd._marks_n and int(S.storeHash) == fd._marks_hash else 0
		if quiet >= 12:
			break
	RenderTileField.steady_slice = slice
	if quiet < 12:
		_ok(false, "the ground's work runs out")


func _near(d: Vector3, dx: float, dz: float) -> Vector3:
	var t1: Vector3 = (tg._hd - d * tg._hd.dot(d)).normalized()
	return (d + (t1 * dx + d.cross(t1) * dz) / fd.R).normalized()


func _own(d: Vector3) -> float:
	return WorldStore._fieldH(S, d.x, d.y, d.z)


## The copies that a crater round d reaches with its middle part, those in the picture.
func _copies(d: Vector3) -> Array:
	var out: Array = []
	for k in fd._drafts:
		var L: int = (int(k) >> 3) & 7
		var n: int = RenderTileField.level_n(L)
		var c: Vector3 = RenderTileGround._center(int(k) & 7, n, (int(k) >> 6) & 511, int(k) >> 15)
		if (c - d).length() * fd.R < WIDE + 0.5 * RenderTileField.edge() / float(n) and fd._looked_at(int(k)):
			out.append(int(k))
	return out


## The finest tiles in the picture round d, each made a copy where it can be one.
func _make_copies(d: Vector3) -> void:
	for k in fd._layer.keys():
		if (int(k) >> 3) & 7 == RenderTileField.LEVELS - 1 and int(fd._layer[k]) < RenderTileField.POOL and fd._looked_at(int(k)) and (RenderTileGround._center(int(k) & 7, RenderTileField.level_n(RenderTileField.LEVELS - 1), (int(k) >> 6) & 511, int(k) >> 15) - d).length() * fd.R < 1500.0:
			fd._draft(int(k))


## Do two of these copies share an edge?
func _meet(keys: Array) -> bool:
	for a in keys:
		for b in keys:
			if int(a) & 63 == int(b) & 63 and absi(((int(a) >> 6) & 511) - ((int(b) >> 6) & 511)) + absi((int(a) >> 15) - (int(b) >> 15)) == 1:
				return true
	return false


## Each of a copy's points as it's drawn, the new craters open: what the tile has, and what the card's floors make of it.
func _drawn(k: int) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var lay: int = fd._layer[k]
	for b in range(1, RenderTileField.CELLS + 2):
		for a in range(1, RenderTileField.CELLS + 2):
			var q: int = b * RenderTileField.TEX + a
			var h: float = fd._hs[lay][q]
			out.append(h + (fd.floor_lift(fd._point_dir(k, a - 1, b - 1), h, RenderTileField.dug_of(fd._cs[lay], q), true) if not fd.floors.is_empty() else 0.0))
	return out


func _rim(q: int) -> bool:
	var n: int = RenderTileField.CELLS + 1
	return q % n == 0 or q % n == n - 1 or q / n == 0 or q / n == n - 1


## One crater: dug, seen on the copies in its first frames, and again once the tiles have it. [the most a point inside a copy moved, the most one on its edge did, how far the floor bends between two points, copies lost]
func _blow(d: Vector3, rad: float, deep: float, keys: Array) -> Array:
	WorldStore.add(S, d.x, d.y, d.z, rad, deep, 0.0, 1.0, 0, 0, S.T, 0)
	var at: int = int(S.storeN) - 1
	for t in range(8):
		_frame()
		if fd.floors.any(func(e: Array) -> bool: return int(e[0]) == at):
			break
	_ok(fd.floors.any(func(e: Array) -> bool: return int(e[0]) == at), "0. the stage: the card draws the crater's floor before the tiles have it")
	var was: Dictionary = {}
	var bend: float = 0.0
	var n: int = RenderTileField.CELLS + 1
	for k in keys:
		var h: PackedFloat64Array = _drawn(k)
		was[k] = h
		var lay: int = fd._layer[k]
		for q in range(n * n):
			if not _rim(q):
				var l: Array = [-1, 0, 1].map(func(s: int) -> float: return h[q + s] - float(fd._hs[lay][(q / n + 1) * RenderTileField.TEX + q % n + s + 1]))
				bend = maxf(bend, absf(l[1] - 0.5 * (l[0] + l[2])))
	_settle()
	var inside: float = 0.0
	var edge: float = 0.0
	var lost: int = 0
	for k in keys:
		if not fd._drafts.has(k):
			lost += 1
			continue
		var h: PackedFloat64Array = _drawn(k)
		for q in range(n * n):
			var by: float = absf(h[q] - was[k][q])
			if _rim(q):
				edge = maxf(edge, by)
			else:
				inside = maxf(inside, by)
	return [inside, edge, bend, lost]


## Along all four edges of every copy: [the most it stands off the wider tile's own lines, the most two copies stand apart where they meet, points walked, points where two meet].
func _walk(keys: Array) -> Array:
	var off: float = 0.0
	var apart: float = 0.0
	var walked: int = 0
	var meet: int = 0
	var seen: Dictionary = {}
	var n: int = RenderTileField.CELLS
	for k in keys:
		if not fd._drafts.has(k):
			continue
		var wk: int = fd._copy_of(k)
		if not fd._layer.has(wk):
			continue
		var wh: PackedFloat32Array = fd._hs[fd._layer[wk]]
		var up: int = ((k >> 3) & 7) - ((wk >> 3) & 7)
		var part: float = 1.0 / float(1 << up)
		for b in range(n + 1):
			for a in range(n + 1):
				if a != 0 and a != n and b != 0 and b != n:
					continue
				var h: float = fd._hs[fd._layer[k]][(b + 1) * RenderTileField.TEX + a + 1]
				var ga: float = float(((k >> 6) & 511) * n + a) * part - float(((wk >> 6) & 511) * n) + 1.0
				var gb: float = float(((k >> 15) & 511) * n + b) * part - float(((wk >> 15) & 511) * n) + 1.0
				var q: int = int(gb) * RenderTileField.TEX + int(ga)
				var fa: float = ga - floorf(ga)
				var fb: float = gb - floorf(gb)
				var T1: int = RenderTileField.TEX
				var y: float = wh[q] + fa * (wh[q + 1] - wh[q]) + fb * (wh[q + T1] - wh[q])
				if fa + fb > 1.0:
					y = wh[q + T1 + 1] + (1.0 - fa) * (wh[q + T1] - wh[q + T1 + 1]) + (1.0 - fb) * (wh[q + 1] - wh[q + T1 + 1])
				off = maxf(off, absf(h - y))
				walked += 1
				var at: Vector3i = Vector3i((fd._point_dir(k, a, b) * fd.R * 4.0).round())   # (a quarter of a unit: points lie 32 apart)
				if seen.has(at) and seen[at][0] != k:
					meet += 1
					apart = maxf(apart, absf(h - float(seen[at][1])))
				seen[at] = [k, h]
	return [off, apart, walked, meet]


func _run() -> void:
	await process_frame
	var words: PackedStringArray = OS.get_cmdline_user_args()
	RenderTileField.steady_fill = true
	WorldTrench.setOn(true)
	WorldCraters.setCutOnly(true)
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": 4, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	RenderTileField.copies_keep = "--copiedagain" not in words   # (whatever the data says: render/core/main.gd has read that by now)
	RenderTileField.copies_loose = "--looseedge" in words
	S = main.host.S
	for t in range(40):
		main.host.film_in = [SimIntent.new(), SimIntent.new()]
		main.frame(1.0 / 60.0)
	tg = main.pane._tiles
	fd = tg.field
	_settle()
	# the steepest dry place in the picture where the finest tiles stand
	var best: Vector3 = Vector3.ZERO
	var steep: float = -1.0
	var hills: Array = []   # [units up and down, its number, the place]
	for q in range(400):
		var d: Vector3 = _near(tg._pv, 90.0 * float(q % 20) - 900.0, 90.0 * float(q / 20) - 900.0)
		var k: int = RenderTileField.key_at(d, RenderTileField.LEVELS - 1)
		if not fd._layer.has(k) or not fd._looked_at(k):
			continue
		var lo: float = INF
		var hi: float = -INF
		for a in range(8):
			var e: Vector3 = _near(d, 1.2 * WIDE * cos(float(a) * PI / 4.0), 1.2 * WIDE * sin(float(a) * PI / 4.0))
			lo = minf(lo, _own(e))
			hi = maxf(hi, _own(e))
		if lo > 100.0:
			hills.append([hi - lo, q, d])
	# ... and where two copies meet: a tile with water in it can't be one while wet_copies is off (RenderTileField._draft), and the steepest place may have a single one then
	hills.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	for e in hills:
		_make_copies(e[2])
		if _meet(_copies(e[2])):
			steep = e[0]
			best = e[2]
			print("COPIES KEEP: the stage is hill %d of %d by steepness, copies with water %s" % [hills.find(e) + 1, hills.size(), "allowed" if RenderTileField.copies_wet else "not allowed"])
			break
	_ok(best != Vector3.ZERO, "0. the stage: a hill in the picture, on the finest tiles, where two copies meet")
	if best != Vector3.ZERO:
		_settle()
		var keys: Array = _copies(best)
		var first: Dictionary = {}
		for k in keys:
			first[k] = _drawn(k)
		var n0: int = S.storeN
		var h0: int = S.storeHash
		var store0: PackedFloat64Array = S.store.duplicate()
		print("COPIES KEEP: %s, %d copies in the picture under the crater, %.0f units up and down round it" % ["on" if RenderTileField.copies_keep else "OFF", keys.size(), steep])
		for blow in [["1", best, WIDE, 80.0], ["3", _near(best, 0.7 * WIDE, 0.2 * WIDE), WIDE, 140.0]]:
			var m: Array = _blow(blow[1], blow[2], blow[3], keys)
			_ok(keys.size() > 1 and m[2] >= BENDS and m[3] == 0, "0. the stage for %s: %d copies, all still copies after it (%d not), the floor bends by %.1f units between two points (%.0f at least)" % [blow[0], keys.size(), m[3], m[2], BENDS])
			_ok(m[0] <= BAR, "%s. the tiles take the crater over: a point inside a copy moves %.2f units at most (%.1f may be); told, not judged: %.2f on its edges" % [blow[0], m[0], BAR, m[1]])
			var w: Array = _walk(keys)
			_ok(w[2] > 100 and w[3] > 10 and w[0] <= SHUT and w[1] <= SHUT, "%s. along the edges: %d points at most %.3f units off the wider tile's lines, %d where two copies meet at most %.3f apart (%.2f may be)" % ["2" if blow[0] == "1" else "3", w[2], w[0], w[3], w[1], SHUT])
		print("     told: %d times a copy kept its ground, %d times it was copied again" % [fd.copies_kept, fd.copies_again])
		S.store = store0
		S.storeN = n0
		S.storeHash = h0
		_settle()
		var back: float = 0.0
		for k in keys:
			if fd._drafts.has(k):
				var h: PackedFloat64Array = _drawn(k)
				for q in range(h.size()):
					back = maxf(back, absf(h[q] - first[k][q]))
		_ok(back <= 0.01, "4. a rollback takes both back: the copies are what they were, %.4f units off at most" % back)
	print("COPIES KEEP: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
