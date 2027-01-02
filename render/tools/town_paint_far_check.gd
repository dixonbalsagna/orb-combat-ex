extends SceneTree
## The streets painted in the towns the match's first line doesn't run through (RenderTownPaint; render/shaders/town_paint.gdshaderinc), headless: what's sent to the shader is read back and painted by a
## twin of it here. By planet, with the towns' extra street width (town_room) off and on:
##   0  how many towns; how many of them each tile has, by the tile's size, all over the planet and among the tiles drawn
##   1  whatever a town paints lies in tiles that have it in their list, at every size of tile
##   2  each painted street's edges are the ones its houses were laid by, to half a unit (World's WorldTownStreets.edge)
##   3  no road and no kerb line under a wall, and every road at least the narrowest allowed
##   4  after 12 ticks it's the same one, and made again from World's table it comes out the same to the bit
##   godot --headless --path . --script res://render/tools/town_paint_far_check.gd [-- --planets=7,4,5,9]
## Controls: --short-lists (the towns' circles a fifth too small for the lists) fails 1; --no-width (the twin leaves the extra width out) fails 2 with town_room on; --wide-road (Art's widths
## whether they fit or not) fails 3.

const SLACK: float = 0.5
const TICKS: int = 12

var main: Node = null
var planets: Array = [7, 4, 5, 9]
var words: PackedStringArray
var fails: int = 0
var through: int = 0


func _initialize() -> void:
	words = OS.get_cmdline_user_args()
	for a in words:
		if a.begins_with("--planets="):
			planets = Array(a.trim_prefix("--planets=").split(",")).map(func(s: String) -> int: return int(s))
	RenderTileField.steady_fill = true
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
	RenderTileGround.street_laid = true
	WorldTownStreets.setOn(true)
	for wide in [false, true]:
		WorldTownRoom.setOn(wide)
		for p in planets:
			_one(int(p), wide)
	_ok(through == planets.size() * 2, "%d of %d matches looked at to the end" % [through, planets.size() * 2])
	print("TOWN PAINT FAR: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


func _frame(run: bool) -> void:
	main.host.paused = not run
	main.host.film_in = [SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)


var tp: RenderTownPaint
var mat: ShaderMaterial
var sts: Array
var looks: Array
var least: float
var R: float
var l0: int


func _one(planet: int, wide: bool) -> void:
	var name_: String = "planet %d big, town_room %s" % [planet, "on" if wide else "off"]
	main.start_match(4, {"p1": false, "p2": false}, {"horde": false, "planet": planet, "planetSize": "big", "planetGen": 3, "intro": "skip"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	for n in range(3):
		_frame(false)
	var S: SimState = main.host.S
	var tg: RenderTileGround = main.pane._tiles
	var tab: PackedFloat32Array = WorldTownStreets.table(S)
	if tg == null or tg.town == null or tg.town.n == 0 or tab.is_empty():
		_ok(false, "%s: no town's paint was sent (World's table: %d numbers)" % [name_, tab.size()])
		return
	tp = tg.town
	var sent: RenderTownPaint = tp
	mat = tg.mat
	sts = mat.get_shader_parameter("tp_street")
	looks = mat.get_shader_parameter("tp_look")
	least = mat.get_shader_parameter("tp_least")
	R = tg.field.R
	l0 = RenderTileField.LEVEL0
	_ok(int(mat.get_shader_parameter("tp_n")) == int(tab[1]) and absf(R - tab[7]) < 0.01, "%s: %d towns sent, %d different lists, %.1f ms, a picture of %d by %d" % [name_, tp.n, tp.lists, tp.made_us / 1000.0, tp.tex.get_width(), tp.tex.get_height()])
	_count(tg)
	if "--short-lists" in words:
		var small: PackedFloat32Array = tab.duplicate()
		for t in range(tp.n):
			small[int(tab[5]) + 16 * t + 3] *= 0.8
		var got: RenderTownPaint = RenderTownPaint.make(small, l0, R)
		tp = got
	_lists(tab, name_)
	_edges(tab, name_)
	_walls(S, name_)
	tp = sent
	for n in range(TICKS):
		_frame(true)
	var again: RenderTownPaint = RenderTownPaint.make(WorldTownStreets.table(main.host.S), l0, R)
	_ok(is_same(tg.town, sent) and main.host.S.tick > 0 and again.floats == sent.floats, "%s, 4. after %d ticks it's the same paint, and made again it's the same to the bit" % [name_, main.host.S.tick])
	through += 1


func _f(i: int) -> float:
	return tp.floats[i]


## The towns of a tile (its face, how many such tiles to one of the widest, its place), as tp_list_of and tp_paint read them.
func _towns_of(f: int, q: int, i: int, j: int) -> PackedInt32Array:
	while q > RenderTownPaint.FINEST:
		q /= 2
		i /= 2
		j /= 2
	var num: int = int(_f(tp.at.w * 4 + 2 * l0 * l0 * (q * q - 1) + (f * l0 * q + j) * l0 * q + i) + 0.5)
	var out := PackedInt32Array()
	if num > 0:
		var head: int = (tp.at.z + num - 1) * 4
		for k in range(int(_f(head) + 0.5)):
			out.append(int(_f(head + 1 + k) + 0.5))
	return out


func _count(tg: RenderTileGround) -> void:
	for L in range(4):
		var by: Dictionary = {}
		var n: int = l0 << L
		for f in range(6):
			for j in range(n):
				for i in range(n):
					var m: int = _towns_of(f, 1 << L, i, j).size()
					by[m] = int(by.get(m, 0)) + 1
		print("     tiles %d units wide, by how many towns they have: %s" % [roundi(RenderTileField.edge() / n), _said(by)])
	var drawn: Dictionary = {}
	for d in range(tg._drawn):
		var o: int = d * 16
		var nx := Vector3(tg._buf[o], tg._buf[o + 4], tg._buf[o + 8])
		var place := Vector3(tg._buf[o + 3], tg._buf[o + 7], tg._buf[o + 11])
		var f: int = 0
		for g in range(6):
			if (RenderTileField.FACES[g][0] as Vector3).dot(nx) > 0.5:
				f = g
		var m: int = _towns_of(f, roundi(2.0 / place.z) / l0, roundi((place.x + 1.0) / place.z), roundi((place.y + 1.0) / place.z)).size()
		drawn[m] = int(drawn.get(m, 0)) + 1
	print("     the %d tiles drawn at the start: %s" % [tg._drawn, _said(drawn)])


func _said(by: Dictionary) -> String:
	var ks: Array = by.keys()
	ks.sort()
	return ", ".join(ks.map(func(k: int) -> String: return "%d have %d" % [by[k], k]))


## The planet direction at (u, v) of town t, the contract's mapping the other way.
func _dir(tab: PackedFloat32Array, t: int, u: float, v: float) -> Vector3:
	var o: int = int(tab[5]) + 16 * t
	var far: float = sqrt(u * u + v * v)
	var c := Vector3(tab[o], tab[o + 1], tab[o + 2])
	if far < 1.0e-6:
		return c
	return (c * cos(far / R) + (Vector3(tab[o + 4], tab[o + 5], tab[o + 6]) * u + Vector3(tab[o + 8], tab[o + 9], tab[o + 10]) * v) / far * sin(far / R)).normalized()


func _lists(tab: PackedFloat32Array, name_: String) -> void:
	var seen: int = 0
	var miss: int = 0
	for t in range(int(tab[1])):
		var o: int = int(tab[5]) + 16 * t
		for b in range(int(tab[o + 13])):
			var e: int = int(tab[6]) + 8 * (int(tab[o + 12]) + b)
			for u in [tab[e + 1], lerpf(tab[e + 1], tab[e + 2], 0.25), 0.5 * (tab[e + 1] + tab[e + 2]), tab[e + 2]]:
				for v in [tab[e + 6], 0.5 * (tab[e + 6] + tab[e + 7]), tab[e + 7]]:
					var d: Vector3 = _dir(tab, t, u, tab[e] + v)
					for L in range(RenderTileField.LEVELS):
						var k: int = RenderTileField.key_at(d, L)
						seen += 1
						miss += int(not _towns_of(k & 7, 1 << L, (k >> 6) & 511, (k >> 15) & 511).has(t))
	_ok(seen > 0 and miss == 0, "%s, 1. of %d painted places, each at five sizes of tile, %d lie in a tile that hasn't their town" % [name_, seen, miss])


## A town's street as the twin has it: [top, bottom, middle, half the road, the kerb line].
func _street(k: int, ex: float, look: int) -> PackedFloat32Array:
	var st: PackedFloat32Array = RenderTownPaint.street(sts[k], k, 0.0 if "--no-width" in words else ex, looks[look], least)
	if "--wide-road" in words:
		st[3] = (looks[look] as Vector4).x
	return st


func _edges(tab: PackedFloat32Array, name_: String) -> void:
	var most: float = 0.0
	var wide: float = 0.0
	var roads: Dictionary = {}
	for t in range(int(tab[1])):
		var o: int = int(tab[5]) + 16 * t
		wide = maxf(wide, tab[o + 15])
		var look: int = clampi(int(tab[o + 7] + 0.5), 0, 2)
		for k in range(3):
			var st: PackedFloat32Array = _street(k, tab[o + 15], look)
			most = maxf(most, maxf(absf(st[0] - WorldTownStreets.edge(tab, o, k, 0)), absf(st[1] - WorldTownStreets.edge(tab, o, k, 1))))
			if k == 0:
				var r: int = roundi(2.0 * st[3])
				var nm: String = "%s %d" % [RenderTownPaint.LOOKS[look], r]
				roads[nm] = int(roads.get(nm, 0)) + 1
	_ok(most <= SLACK, "%s, 2. the painted streets' edges lie %.3f units off the houses' at most; the widest extra is %.0f units; roads by look: %s" % [name_, most, wide, ", ".join(roads.keys().map(func(n: String) -> String: return "%s wide in %d" % [n, roads[n]]))])


## What the shader paints at a direction: 0 nothing, 1 paving, 2 a kerb's line, 3 a road (tp_paint's twin).
func _rank(d: Vector3) -> int:
	var k: int = RenderTileField.key_at(d, RenderTileField.LEVELS - 1)
	var rank: int = 0
	for t in _towns_of(k & 7, 1 << (RenderTileField.LEVELS - 1), (k >> 6) & 511, (k >> 15) & 511):
		var o: int = (tp.at.x + 4 * t) * 4
		var e: Vector3 = (d - Vector3(_f(o), _f(o + 1), _f(o + 2))) * R
		if e.length_squared() > _f(o + 3) * _f(o + 3):
			continue
		var p := Vector2(e.dot(Vector3(_f(o + 4), _f(o + 5), _f(o + 6))), e.dot(Vector3(_f(o + 8), _f(o + 9), _f(o + 10))))
		var s: float = p.length() / R
		if s > 1.0e-9:
			p *= asin(minf(s, 1.0)) / s
		var look: int = clampi(int(_f(o + 7) + 0.5), 0, 2)
		for b in range(int(_f(o + 13) + 0.5)):
			var g: int = (tp.at.y + 2 * (int(_f(o + 12) + 0.5) + b)) * 4
			var v: float = p.y - _f(g)
			if p.x < _f(g + 1) or p.x > _f(g + 2) or v > _f(g + 6) or v < _f(g + 7):
				continue
			var mask: int = int(_f(g + 3) + 0.5)
			rank = maxi(rank, 1)
			for q in range(3):
				var st: PackedFloat32Array = _street(q, _f(o + 15), look)
				if (mask >> q) & 1 == 0 or v > st[0] or v < st[1]:
					continue
				var off: float = v - st[2]
				var over: float = absf(off) - st[3]
				var kerb: float = st[4]
				if q == 1 and off > 0.0 and mask & 8:
					over -= kerb
					kerb = 0.0
				rank = maxi(rank, 3 if over <= 0.0 else (2 if over <= kerb else 1))
	return rank


func _walls(S: SimState, name_: String) -> void:
	var far: int = int(S.get_meta(WorldTownStreets.NOTE).firstFar)
	var on: Array = [0, 0, 0, 0]
	var houses: int = 0
	var bare: int = 0
	for b in S.buildings:
		if b.district < far:
			continue
		houses += 1
		var worst: int = 0
		for du in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			for dv in [-0.5, 0.0, 0.5]:
				SimField.placeIn(S.frame0, b.x + du * b.w, b.z + dv * maxf(b.d - 2.0 * SLACK, 1.0))
				worst = maxi(worst, _rank(Vector3(SimField.ox, SimField.oy, SimField.oz)))
		on[worst] += 1
		bare += int(worst == 0)
	_ok(houses > 0 and on[2] + on[3] == 0 and 2.0 * least >= 95.0, "%s, 3. of %d houses off the first line %d stand on a road, %d on a kerb's line, %d on paving alone, %d on no paint at all; the narrowest road allowed is %.0f units" % [name_, houses, on[3], on[2], on[1], bare, 2.0 * least])
