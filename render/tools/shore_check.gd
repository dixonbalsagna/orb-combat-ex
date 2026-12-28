extends SceneTree
## Where two kinds of ground meet on the tile ground (RenderGroundBorders; docs/rendering/pending/shore-sand): no sea floor on a beach, and borders as wide on every tile. Headless, so no shader runs:
## this holds a twin, line for line, of the shader's choice of ground (ground_borders.gdshaderinc, terrain.gdshaderinc, tile_vertex.gdshaderinc) and asks it at places between the tiles' own points.
##   numbers: the twin's constants stand in the shader's text; every tile's place on the card and its level come back from the one number they're sent in; the pane's material has both switches;
## then on each planet, over the widest tiles all round it and finer ones made here at some of its shores and at other borders:
##   1. dry: no place at or over the sea's level takes the sea floor's colour, alone or in a border's band; how many did before is printed, and by how much the highest of them stood over the water;
##      under: nor does any down to SHORE under it, and there the ground is sand;
##   2. deep: every place that lies deeper keeps the kinds it had;
##   3. finest: on the finest tiles a border without sea floor is the same as today at every place, and with the shore left alone so is every other;
##   4. width: on every size of tile a straight border's band is 14 units wide, give or take 2.
##   godot --headless --path . --script res://render/tools/shore_check.gd [-- --planets=7,4,5,9] [--size=big] [--as-before | --deep-too] [--new-planets]
## --as-before: both switches off: rows 1 and 4 must fail. --deep-too: sand at every depth: row 2 must fail, and nothing else. The last line is "SHORE: n check(s) failed".
## --new-planets: it fails unless World's new planets are on (the trial row planet_change).
## Not looked at: ground a fight has dug or heaped, the far land's colours, the edges between two sizes of tile.
## Units here are a tile's own: a point is 32 of them from the next on the finest tiles, 512 on the widest. On the ground that's 0.7 to 1 of it, by where on its face of the cube a tile lies, today as after.

const TEX: int = RenderTileField.TEX
const CELLS: int = RenderTileField.CELLS
const SEA: int = 0
const SAND: int = 12
const SHORE: float = 75.0         # Art's number: a body's height
const DEEPEST: float = 1.0e9      # --deep-too
const GRID: int = 4               # places a side between four points, near a border,
const GRID_SEA: int = 2           # ... and where all of them round it are sea floor
const PICKS: int = 8              # shores, and other borders, finer tiles are made at
const BORDERS: int = 24           # straight borders measured on a size of tile, at most,
const A_TILE: int = 4             # ... of them on one tile,
const LEAST: int = 4              # ... and at least
const WIDE: float = 14.0          # units,
const WIDE_TOL: float = 2.0       # ... the average's, and one border's: its swing runs with the way across or against it, by up to a sixth
const ONE_TOL: float = 4.0
const STEPS: int = 256            # places looked at across a border

var main: Node
var fails: int = 0
var as_before: bool = false
var deep_too: bool = false
var size: String = "big"          # the size players get
var planets: Array = [7, 4, 5, 9]
var fd: RenderTileField

# the tile in hand (_take)
var _lay: int = 0
var _lv: int = 0
var _hs := PackedFloat32Array()   # its points' heights before the fight dug any,
var _ks := PackedInt32Array()     # ... their kinds of ground,
var _ds := PackedVector3Array()   # ... and their directions on the planet, in 128s of units (v_q)
# what _at says of a place: its two kinds, how they mix, its height
var _a: int = 0
var _b: int = 0
var _f: float = 0.0
var _h: float = 0.0


func _initialize() -> void:
	as_before = OS.get_cmdline_user_args().has("--as-before")
	deep_too = OS.get_cmdline_user_args().has("--deep-too")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planets="):
			planets = Array(a.trim_prefix("--planets=").split(",")).map(func(s: String) -> int: return int(s))
		elif a.begins_with("--size="):
			size = a.trim_prefix("--size=")
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _run() -> void:
	await process_frame
	_numbers()
	for p in planets:
		_one(int(p))
	print("SHORE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## The switches as this run has them: the shore, and the edge e.
func _sh() -> float:
	return 0.0 if as_before else (DEEPEST if deep_too else SHORE)


func _ed(e: int) -> int:
	return 0 if as_before else e


func _numbers() -> void:
	_ok(RenderBiomeLook.FINE.find("ocean") == SEA and RenderBiomeLook.FINE.find("beach") == SAND, "numbers: sea floor is the palette's column %d and the beach %d, as the shader has them" % [RenderBiomeLook.FINE.find("ocean"), RenderBiomeLook.FINE.find("beach")])
	var body: String = FileAccess.get_file_as_string("res://render/shaders/terrain.gdshaderinc")
	var rule: String = FileAccess.get_file_as_string("res://render/shaders/ground_borders.gdshaderinc")
	var gone: PackedStringArray = []
	for w in ["* 0.33;", "float u_o = 0.95;", "u_k = exp2(float(u_lv - 4));", "* 0.33 * u_k;", "u_o = 0.5 + 0.45 * u_k;", "kb_contour(u_w, 0.225 * u_k,", "if (shore > 0.0 && v_h0 > -shore) {",
			"v_ba = v_ba == KIND_SEA ? KIND_SAND : v_ba;", "v_bb = v_bb == KIND_SEA ? KIND_SAND : v_bb;", "u_deep = shore > 0.0 ? v_h0 : u_deep;"]:
		if not body.contains(w):
			gone.append(w)
	for w in ["const int KIND_SEA = %d;" % SEA, "const int KIND_SAND = %d;" % SAND, "most - next < reach * length(g)"]:
		if not rule.contains(w):
			gone.append(w)
	var points: String = FileAccess.get_file_as_string("res://render/shaders/tile_vertex.gdshaderinc")
	for w in ["v_h0 += (ia < 128.0 ? (128.0 - ia) * 4.0 : 0.0) - min(fl_l, 0.0) + max(v_dent, 0.0);", "v_layer = float(own_layer) + (kind_edge > 0 ? floor(INSTANCE_CUSTOM.a / 16.0) / 16.0 : 0.0);", "pid = KIND_SAND;",
			"#include \"res://render/shaders/ground_borders.gdshaderinc\""]:
		if not points.contains(w):
			gone.append(w)
	_ok(gone.is_empty(), "numbers: the shader still has the lines this check repeats%s" % ("" if gone.is_empty() else "; gone: " + ", ".join(gone)))
	var sent := PackedFloat32Array([0.0])   # (32 bits, as the card has it)
	var lost: int = 0
	for lay in range(RenderTileField.POOL):
		for lv in range(RenderTileField.LEVELS):
			sent[0] = float(lay) + float(lv) / 16.0
			var la: int = int(sent[0] + 0.5)
			if la != lay or int((sent[0] - float(la)) * 16.0 + 0.5) != lv:
				lost += 1
	_ok(lost == 0, "numbers: a tile's place on the card and its level come back from one number, %d of %d lost" % [lost, RenderTileField.POOL * RenderTileField.LEVELS])
	lost = 0
	for lay in range(32768, 65536):   # a kept tile's (tile_read.gdshaderinc tile_kept_layer): the largest such numbers, so the coarsest steps between them
		for lv in range(RenderTileField.LEVELS):
			sent[0] = float(lay) + float(lv) / 16.0
			var la: int = int(sent[0] + 0.5)
			if la != lay or int((sent[0] - float(la)) * 16.0 + 0.5) != lv:
				lost += 1
	_ok(lost == 0, "numbers: ... and so do a kept tile's, %d of %d lost" % [lost, 32768 * RenderTileField.LEVELS])


func _one(planet: int) -> void:
	var t0: int = Time.get_ticks_msec()
	RenderGroundBorders.shore = 0.0 if as_before else SHORE
	RenderGroundBorders.edge = _ed(2)
	main.start_match(1, {"p1": false, "p2": false}, {"horde": false, "planet": planet, "planetSize": size, "touch": 3, "planetGen": RenderTileGround.gen, "intro": "skip"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	var tg: RenderTileGround = null
	for n in range(10):
		main.frame(1.0 / 60.0)
		tg = main.pane._tiles
		if tg != null and tg.mat != null:
			break
	var name_: String = "planet %d %s" % [planet, size]
	if main.host.S.frame == null or tg == null or tg.mat == null:
		_ok(false, "%s: this game can't play it" % name_)
		return
	fd = tg.field
	print("     %s: the planets' kind %d, %s" % [name_, WorldClimate.genNow(), "World's new ones" if WorldStarts.setName() == "new-planet" else "TODAY'S, NOT World's new ones"])
	_ok(WorldStarts.setName() == "new-planet" or not ("--new-planets" in OS.get_cmdline_user_args()), "%s: the planets that were asked for" % name_)
	var has_shore: Variant = tg.mat.get_shader_parameter("shore")
	var has_edge: Variant = tg.mat.get_shader_parameter("kind_edge")
	_ok(has_shore != null and has_edge != null and is_equal_approx(float(has_shore), RenderGroundBorders.shore) and int(has_edge) == RenderGroundBorders.edge, "%s, numbers: the ground's material has shore %s and kind_edge %s" % [name_, str(has_shore), str(has_edge)])
	_ok(_finer(), "%s: finer tiles made at its shores and other borders" % name_)
	var by := PackedInt32Array([0, 0, 0, 0, 0])
	for k in fd._layer.keys():
		by[(int(k) >> 3) & 7] += 1
	print("     %s: tiles of points 512, 256, 128, 64 and 32 units apart: %d, %d, %d, %d, %d" % [name_, by[0], by[1], by[2], by[3], by[4]])
	_shores(name_)
	_finest(name_)
	_widths(name_)
	print("     %s: %.1f s" % [name_, float(Time.get_ticks_msec() - t0) / 1000.0])


# ===================================================================== the shader's twin

func _tri(x: float) -> float:
	var v: float = x * 0.37
	return absf((v - floorf(v)) * 2.0 - 1.0) * 2.0 - 1.0


## A stored tile in hand. Drawn from its own points and not on its way to the next size, each of its corners lies on a point: the vertex stage's v_uv is the place in the points.
func _take(k: int) -> void:
	_lay = int(fd._layer[k])
	_lv = (k >> 3) & 7
	var hs: PackedFloat32Array = fd._hs[_lay]
	_hs = hs.duplicate()   # (the field keeps its own)
	var cs: PackedByteArray = fd._cs[_lay]
	_ks.resize(TEX * TEX)
	_ds.resize(TEX * TEX)
	for b in range(TEX):
		for a in range(TEX):
			var q: int = b * TEX + a
			_ks[q] = cs[q * 4] & RenderTileField.KIND_BITS
			var dug: int = cs[q * 4 + 3]
			if dug < 128:
				_hs[q] += float(128 - dug) * RenderTileField.DUG_STEP
			_ds[q] = fd._point_dir(k, a - 1, b - 1) * (fd.R / 128.0)


## The ground at the place gx, gy in the tile's points (1 to CELLS + 1 is what's drawn), with these switches.
func _at(gx: float, gy: float, sh: float, ed: int) -> void:
	# the vertex stage, over the mesh's own two triangles
	var i: int = clampi(int(gx), 0, TEX - 2)
	var j: int = clampi(int(gy), 0, TEX - 2)
	var x: float = gx - float(i)
	var y: float = gy - float(j)
	var q: int = j * TEX + i
	var d: Vector3
	if x + y <= 1.0:
		_h = _hs[q] + x * (_hs[q + 1] - _hs[q]) + y * (_hs[q + TEX] - _hs[q])
		d = _ds[q] + (_ds[q + 1] - _ds[q]) * x + (_ds[q + TEX] - _ds[q]) * y
	else:
		_h = _hs[q + TEX + 1] + (1.0 - x) * (_hs[q + TEX] - _hs[q + TEX + 1]) + (1.0 - y) * (_hs[q + 1] - _hs[q + TEX + 1])
		d = _ds[q + TEX + 1] + (_ds[q + TEX] - _ds[q + TEX + 1]) * (1.0 - x) + (_ds[q + 1] - _ds[q + TEX + 1]) * (1.0 - y)
	var v_layer: float = float(_lay) + (float(_lv) / 16.0 if ed > 0 else 0.0)
	# the fragment
	var tx: float = _tri(d.y + 0.7 * d.z)
	var ty: float = _tri(d.x + 0.6 * d.z)
	var wx: float = gx + tx * 0.33
	var wy: float = gy + ty * 0.33
	var o: float = 0.95
	var k: float = 1.0
	var la: int = int(v_layer + 0.5)
	var lv: int = int((v_layer - float(la)) * 16.0 + 0.5) if ed > 0 else 4
	if lv < 4:
		k = pow(2.0, float(lv - 4))
		wx = gx + tx * 0.33 * k
		wy = gy + ty * 0.33 * k
		o = 0.5 + 0.45 * k
	if ed > 1 and lv < 4:
		_contour(wx, wy, 0.225 * k)
	else:
		_a = _ks[clampi(int(floorf(wy + 0.5)), 0, TEX - 1) * TEX + clampi(int(floorf(wx + 0.5)), 0, TEX - 1)]
		_b = _ks[clampi(int(floorf(wy + o)), 0, TEX - 1) * TEX + clampi(int(floorf(wx + o)), 0, TEX - 1)]
		_f = 0.0 if _a == _b else 0.5
	if sh > 0.0 and _h > -sh:
		_a = SAND if _a == SEA else _a
		_b = SAND if _b == SEA else _b
		_f = 0.0 if _a == _b else _f


## kb_contour.
func _contour(ux: float, uy: float, reach: float) -> void:
	var i: int = clampi(int(floorf(ux)), 0, TEX - 2)
	var j: int = clampi(int(floorf(uy)), 0, TEX - 2)
	var tx: float = clampf(ux - float(i), 0.0, 1.0)
	var ty: float = clampf(uy - float(j), 0.0, 1.0)
	var q: int = j * TEX + i
	var kx: int = _ks[q]
	var ky: int = _ks[q + 1]
	var kz: int = _ks[q + TEX]
	var kw: int = _ks[q + TEX + 1]
	_a = kx
	_b = kx
	_f = 0.0
	if ky == kx and kz == kx and kw == kx:
		return
	var vx: float = (1.0 - tx) * (1.0 - ty)
	var vy: float = tx * (1.0 - ty)
	var vz: float = (1.0 - tx) * ty
	var vw: float = tx * ty
	var sx: float = vx + (vy if ky == kx else 0.0) + (vz if kz == kx else 0.0) + (vw if kw == kx else 0.0)
	var sy: float = vy + (vx if kx == ky else 0.0) + (vz if kz == ky else 0.0) + (vw if kw == ky else 0.0)
	var sz: float = vz + (vx if kx == kz else 0.0) + (vy if ky == kz else 0.0) + (vw if kw == kz else 0.0)
	var sw: float = vw + (vx if kx == kw else 0.0) + (vy if ky == kw else 0.0) + (vz if kz == kw else 0.0)
	var most: float = sx
	if sy > most:
		most = sy
		_a = ky
	if sz > most:
		most = sz
		_a = kz
	if sw > most:
		most = sw
		_a = kw
	_b = _a
	var next: float = -1.0
	if kx != _a and sx > next:
		next = sx
		_b = kx
	if ky != _a and sy > next:
		next = sy
		_b = ky
	if kz != _a and sz > next:
		next = sz
		_b = kz
	if kw != _a and sw > next:
		next = sw
		_b = kw
	var dx: float = _lead(kx)
	var dy: float = _lead(ky)
	var dz: float = _lead(kz)
	var dw: float = _lead(kw)
	var g := Vector2(lerpf(dy - dx, dw - dz, ty), lerpf(dz - dx, dw - dy, tx))
	if most - next < reach * g.length():
		_f = 0.5
		var lo: int = mini(_a, _b)
		_b = maxi(_a, _b)
		_a = lo
	else:
		_b = _a


## A corner of kind k in the first's lead over the second.
func _lead(k: int) -> float:
	return (1.0 if k == _a else 0.0) - (1.0 if k == _b else 0.0)


# ===================================================================== the tiles

## The kinds a stored tile's points have, a bit each.
func _mask(k: int) -> int:
	var cs: PackedByteArray = fd._cs[int(fd._layer[k])]
	var m: int = 0
	for q in range(TEX * TEX):
		m |= 1 << (cs[q * 4] & RenderTileField.KIND_BITS)
	return m


## ... and those a place between the points i, j and the next can ask (the tile in hand): today's band looks up to two points on.
func _near(i: int, j: int) -> int:
	var m: int = 0
	for b in range(j, mini(j + 3, TEX)):
		for a in range(i, mini(i + 3, TEX)):
			m |= 1 << _ks[b * TEX + a]
	return m


func _two(m: int) -> bool:
	return (m & (m - 1)) != 0


## A border on stored tile k, the one nearest its middle: halfway between two points of different kinds, one of them sea floor or neither. Vector3.ZERO: none.
func _border_in(k: int, sea: bool) -> Vector3:
	var cs: PackedByteArray = fd._cs[int(fd._layer[k])]
	var best := Vector3.ZERO
	var least: int = 1 << 30
	for b in range(2, TEX - 3):
		for a in range(2, TEX - 3):
			var q: int = b * TEX + a
			var here: int = cs[q * 4] & RenderTileField.KIND_BITS
			var right: int = cs[(q + 1) * 4] & RenderTileField.KIND_BITS
			var on: int = cs[(q + TEX) * 4] & RenderTileField.KIND_BITS
			var off: int = (2 * a - TEX) * (2 * a - TEX) + (2 * b - TEX) * (2 * b - TEX)
			if off >= least:
				continue
			if right != here and (right == SEA or here == SEA) == sea:
				least = off
				best = (fd._point_dir(k, a - 1, b - 1) + fd._point_dir(k, a, b - 1)).normalized()
			elif on != here and (on == SEA or here == SEA) == sea:
				least = off
				best = (fd._point_dir(k, a - 1, b - 1) + fd._point_dir(k, a - 1, b)).normalized()
	return best


## These tiles made, by the game's own fill. False: they didn't come.
func _make(keys: Array) -> bool:
	for n in range(4000):
		var left: int = 0
		for k in keys:
			fd.want(int(k), 0.0)
			left += 0 if fd.has(int(k)) else 1
		if left == 0:
			return true
		fd.fill(100000)
	return false


## Finer tiles where the widest show a border: PICKS shores and PICKS others, spread round the planet. The two finest sizes are asked for where the 128-unit tile has it: a kind is World's, read every 128 units.
func _finer() -> bool:
	var wide: Array = fd._layer.keys().filter(func(k: int) -> bool: return ((k >> 3) & 7) == 0)
	wide.sort()
	var good: bool = true
	for sea in [true, false]:
		var at: Array = []
		for k in wide:
			var d: Vector3 = _border_in(int(k), sea)
			if d != Vector3.ZERO:
				at.append(d)
		var mid: Array = []
		var fine: Array = []
		for n in range(mini(PICKS, at.size())):
			var d: Vector3 = at[n * at.size() / mini(PICKS, at.size())]
			for lv in [1, 2]:
				mid.append(RenderTileField.key_at(d, lv))
		good = _make(mid) and good
		for k in mid:
			if ((int(k) >> 3) & 7) != 2 or not fd.has(int(k)):
				continue
			var d: Vector3 = _border_in(int(k), sea)
			if d != Vector3.ZERO:
				for lv in [3, 4]:
					fine.append(RenderTileField.key_at(d, lv))
		good = _make(fine) and good
	return good


# ===================================================================== the rows

func _shores(name_: String) -> void:
	var tiles: int = 0
	var dry: int = 0          # places at or over the sea's level; those that took the sea floor before, the highest of them; those that do now
	var before: int = 0
	var before_most: float = 0.0
	var now: int = 0
	var now_most: float = 0.0
	var under: int = 0        # ... from there down to SHORE
	var under_now: int = 0
	var deep: int = 0         # ... deeper; those with sea floor; those whose kinds changed
	var deep_sea: int = 0
	var deep_off: int = 0
	var beside: Dictionary = {}   # the land beside the places that were sea floor and are sand: its kinds -> places
	for key in fd._layer.keys():
		var k: int = int(key)
		var m: int = _mask(k)
		if (m & 1) == 0 or m == 1:
			continue
		_take(k)
		tiles += 1
		for j in range(1, CELLS + 1):
			for i in range(1, CELLS + 1):
				var c: int = _near(i, j)
				if (c & 1) == 0:
					continue
				var q: int = j * TEX + i
				if c == 1 and maxf(maxf(_hs[q], _hs[q + 1]), maxf(_hs[q + TEX], _hs[q + TEX + 1])) <= -SHORE:
					continue
				var n: int = GRID_SEA if c == 1 else GRID
				var turned: int = 0
				for s in range(n * n):
					var x: float = float(i) + (float(s % n) + 0.5) / float(n)
					var y: float = float(j) + (float(s / n) + 0.5) / float(n)
					_at(x, y, 0.0, 0)
					var had: bool = _a == SEA or _b == SEA
					var h: float = _h
					if h > -SHORE:
						turned += 1 if had else 0
						if h >= 0.0:
							dry += 1
							if had:
								before += 1
								before_most = maxf(before_most, h)
						else:
							under += 1
						for e in range(3):
							_at(x, y, _sh(), _ed(e))
							if _a != SEA and _b != SEA:
								continue
							if h >= 0.0:
								now += 1
								now_most = maxf(now_most, h)
							else:
								under_now += 1
						continue
					deep += 1
					deep_sea += 1 if had else 0
					for e in range(3):
						_at(x, y, 0.0, _ed(e))
						var a0: int = _a
						var b0: int = _b
						var f0: float = _f
						_at(x, y, _sh(), _ed(e))
						if _a != a0 or _b != b0 or _f != f0:
							deep_off += 1
				if turned > 0:
					beside[c & ~1] = int(beside.get(c & ~1, 0)) + turned
	_ok(dry > 0 and before > 0 and now == 0, "%s, 1. dry: %d places at or over the sea's level by sea floor, on %d tiles: %d took its colour before, up to %.1f units over the water; now %d of 3 x %d do%s" % [name_, dry, tiles, before, before_most, now, dry, "" if now == 0 else ", up to %.1f units over it" % now_most])
	_ok(under > 0 and under_now == 0, "%s, 1. under: %d places down to %.0f units under it: now %d of 3 x %d take the sea floor's colour" % [name_, under, SHORE, under_now, under])
	_ok(deep_sea > 0 and deep_off == 0, "%s, 2. deep: %d places deeper than that, %d of them with sea floor: %d of 3 x %d changed kind" % [name_, deep, deep_sea, deep_off, deep])
	var told: Array = beside.keys()
	told.sort_custom(func(p: int, r: int) -> bool: return int(beside[p]) > int(beside[r]))
	var words: PackedStringArray = []
	for c in told.slice(0, 8):
		var names: PackedStringArray = []
		for id in range(1, RenderBiomeLook.COUNT):
			if (int(c) >> id) & 1:
				names.append(RenderBiomeLook.name_of(id))
		words.append("%s %d" % ["nothing but sea floor" if names.is_empty() else " and ".join(names), int(beside[c])])
	print("     %s: what lies beside the places that turned from sea floor to sand (Art's to look at where it's no beach): %s" % [name_, "; ".join(words)])


func _finest(name_: String) -> void:
	var land: int = 0
	var band: int = 0
	var sea: int = 0
	var off: int = 0
	for key in fd._layer.keys():
		var k: int = int(key)
		if ((k >> 3) & 7) != 4 or not _two(_mask(k)):
			continue
		_take(k)
		for j in range(1, CELLS + 1):
			for i in range(1, CELLS + 1):
				var c: int = _near(i, j)
				if not _two(c):
					continue
				var has_sea: bool = (c & 1) != 0
				for s in range(GRID * GRID):
					var x: float = float(i) + (float(s % GRID) + 0.5) / float(GRID)
					var y: float = float(j) + (float(s / GRID) + 0.5) / float(GRID)
					_at(x, y, 0.0, 0)
					var a0: int = _a
					var b0: int = _b
					var f0: float = _f
					if has_sea:
						sea += 1
					else:
						land += 1
						band += 1 if f0 > 0.0 else 0
					for e in range(3):
						_at(x, y, 0.0 if has_sea else _sh(), _ed(e))
						if _a != a0 or _b != b0 or _f != f0:
							off += 1
	_ok(band > 0 and off == 0, "%s, 3. finest: on the finest tiles %d places at borders without sea floor (%d in the band), and %d by sea floor with the shore left alone: %d differ from today" % [name_, land, band, sea, off])


## Kind of the point c along the way across a border, r along the border.
func _kind(c: int, r: int, turned: bool) -> int:
	return _ks[c * TEX + r] if turned else _ks[r * TEX + c]


## A border runs straight between the points c and c + 1, over three points of its length and two to each side of it.
func _straight(c: int, r: int, turned: bool) -> bool:
	var a: int = _kind(c, r, turned)
	var b: int = _kind(c + 1, r, turned)
	if a == b:
		return false
	for n in range(-1, 2):
		if _kind(c - 1, r + n, turned) != a or _kind(c, r + n, turned) != a or _kind(c + 1, r + n, turned) != b or _kind(c + 2, r + n, turned) != b:
			return false
	return true


## The band's width there, units.
func _across(c: int, r: int, turned: bool, ed: int) -> float:
	var reach: float = 1.0 if ed == 0 else pow(2.0, float(_lv - 4))   # how far to each side of the middle the band can lie, in points
	var step: float = 2.0 * reach / float(STEPS)
	var on: int = 0
	for s in range(STEPS):
		var u: float = float(c) + 0.5 - reach + (float(s) + 0.5) * step
		if turned:
			_at(float(r), u, 0.0, ed)
		else:
			_at(u, float(r), 0.0, ed)
		on += 1 if _f > 0.0 else 0
	return float(on) * step * float(512 >> _lv)


func _widths(name_: String) -> void:
	var got: Array = []   # by the tiles' size, then the edge: borders, their widths' sum, the least, the most
	for lv in range(RenderTileField.LEVELS):
		got.append([[0, 0.0, 1.0e9, 0.0], [0, 0.0, 1.0e9, 0.0], [0, 0.0, 1.0e9, 0.0]])
	for key in fd._layer.keys():
		var k: int = int(key)
		var lv: int = (k >> 3) & 7
		if int(got[lv][0][0]) >= BORDERS or not _two(_mask(k)):
			continue
		_take(k)
		var here: int = 0
		for turned in [false, true]:
			for r in range(3, 25, 3):
				if here >= A_TILE:
					break
				for c in range(2, 25):
					if not _straight(c, r, turned):
						continue
					here += 1
					for e in range(3):
						var w: float = _across(c, r, turned, _ed(e))
						var g: Array = got[lv][e]
						g[0] += 1
						g[1] += w
						g[2] = minf(g[2], w)
						g[3] = maxf(g[3], w)
					break
	for lv in range(RenderTileField.LEVELS):
		var n: int = int(got[lv][0][0])
		var good: bool = n >= LEAST
		var words: PackedStringArray = []
		for e in range(3):
			var g: Array = got[lv][e]
			var mean: float = float(g[1]) / maxf(float(n), 1.0)
			if e > 0:
				good = good and absf(mean - WIDE) <= WIDE_TOL and float(g[2]) >= WIDE - ONE_TOL and float(g[3]) <= WIDE + ONE_TOL
			words.append("%s %.1f (%.1f to %.1f)" % ["today" if e == 0 else "edge %d" % e, mean, float(g[2]) if n > 0 else 0.0, float(g[3])])
		_ok(good, "%s, 4. width: points %d units apart, %d straight borders, the band's width in units: %s" % [name_, 512 >> lv, n, ", ".join(words)])
