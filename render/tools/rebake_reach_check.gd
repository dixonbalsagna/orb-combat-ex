extends SceneTree
## The ground's re-bakes read only the nodes a new mark reaches (RenderTileField._reached), and the body offset's table only the columns whose ground changed
## (_off_tile). The rule rests on two things: a mark adds exactly nothing past its reach, and every mark asks for itself. So every stored tile near the marks is baked
## WHOLE again here, node by node through _field_node, and its height and water must be the stored ones within ROUND (a point worked out from the tile's bare ground, RenderTileField._quick_rows,
## or one a trench was cut into at once, _cut_nodes, is a sum of 32-bit steps; with the marks' tiles shown one at a time, as they were, bit for bit), and its country (the biome, which no mark
## changes) what it was before any mark. In a Pile-On with two players, headless:
## 1. each kind of mark World's store holds, by itself and over those before it, at three places: under the fight, at a corner where tiles of every level meet, and at
##    an edge of the planet's cube, where a tile's outer nodes are its rim's;
## 2. a rollback: records taken back, others put in their place (the same count, then fewer);
## 3. marks that land while a tile is being baked: in a re-bake, in a tile's first bake, and on a tile set aside for a nearer one; and while a set of tiles is being made to be shown together: a new crater
##    in its place, and a rollback that takes one of its marks;
## 4. less is read: fewer nodes than the marks' boxes hold, and a mark that falls between nodes stores no tile (and a tile wanted meanwhile still comes);
## 5. the table: after each of these, where no fine tile is stored, and after the line has turned by a little and by a lot, every column in reach is what reading it
##    now gives.
## 6. burns under a trench, where World's trenches are on (Orb's state): a draft over a beam's burn is the ground that was on screen, and a trench taken back off a burn is gone in the first frame.
## 9. the water of older holes: a dry one that a newer one's water runs into has it to its far side, well outside the newer one's reach, and is dry again when a rollback takes the newer one back; and a crater
##    and a trench on dry land, read as they begin to fill and half way through, have in the picture the level they end at (the match's clock runs on after, and nothing reads them again).
## 10. an older mark (a burn, a trench) beside a trench that a rollback takes back, where World's trenches are on: the trench's part of a tile is a box, and the mark reaches a corner of it alone. What the mark dug there
##    is back in the first frame, and after the re-bake. On the two sizes of tile that hold a groove, at two places it finds from the camera's ground.
## 11. a crater on a slanting trench, taken back before its tiles are made, beside an older burn with an older bowl on it that both reach only a corner of its box: what the bowl had left of the burn is as it was, in the
##    first frame and after the re-bake. (--short-give: the older grooves are looked for only as far as the crater reaches, and the bowl takes its share of the burn twice: it must fail.)
## 12. how deep the marks dug a point, as its tile notes it (RenderTileField.dug_of), is less than a third of a unit off, whatever it is, and leaves the kind of ground and the rubble as they are; the shader has the same
##    sum. A new crater's floor goes by it till its tiles are in. (--coarse-note: in whole steps of 4 units, as until 2026-12-28: it must fail, and with --hills so must the ground's move from the first frame to the tiles)
##   (--own-reach: the new mark's own reach alone is read: row 9's first must fail)
##   (--short-close: the older grooves are looked for only as far as the trench reaches: every line of row 10 must fail)
## With --heapsonly, instead of all these: 13. a heap's points worked out from the bare ground their tile keeps (RenderTileField._heap_node) are the whole read's, in heaps by themselves, over older marks, and with newer ones
##    on them; and how long each way takes. (--wrongbare, with it: that ground a unit too high: it must fail)
##    14. a heap that's the match's first mark and lands while a tile is being made for the first time is in that tile. (--marksonce, with it: what the tile notes of the marks when it's begun is all it goes by: it must fail)
## With --hills, instead of all these: craters of three sizes along the line where the game starts a match (--planet=, --size=), each on fresh ground. How many, and by how much, have ground in the picture that isn't the
##    match's: in the tiles once they're in, and between the crater's first frame and then.
##   (--loose-floor, with it or without: a crater's level floor cuts as deep as it likes beside it, as in the picture until 2026-12-28; on the new planets the match holds it to the hill's slope: they must fail)
##   godot --headless --path . --script res://render/tools/rebake_reach_check.gd [-- --negative-control]   (a mark's reach taken two fifths short: every row of 1 but the
## crack's, which moves no ground (and, with World's cut-only craters on and its trenches off, the scorch's, which moves some only where it falls beside a crater), must fail by itself: the tiles are made right before each. A fifth isn't
## enough for a crater: a tile carries only its level floor, to craters.json flattenFade 1.45 radii of the 2 its record reaches, unless a groove or a limit is there)

const Drawn = preload("res://render/tools/drawn_ground.gd")
const KINDS: Array = ["crater", "flooded crater", "crater superseded by a smaller one", "scorch", "trench", "heap", "crack"]
const UNDER: float = 10.0        # units: how far under the water a point has to stand for a row on that water to ask anything
const LIPS: Array = ["merged mark", "trench with a lip", "scar with a lip"]   # last of all: with one of them near, a tile's points are read whole (RenderTileField._quick_start), and nothing in the game makes them yet
const ROUND: float = 0.01
const ROUND_WET: float = 0.05     # ... and the water's depth, whose level is a planet direction's own
const NOTE_OFF: float = 0.32      # units: what the note of how deep the marks dug a point may be off (half a DUG_FINE, or what lies past the last of them)
const READ_SHARE: float = 0.7     # of the marks' boxes, the share of nodes read (36 in 100 in the brawl it was made for)

var main: Node
var tg: RenderTileGround
var fd: RenderTileField
var S: SimState
var rng := RandomNumberGenerator.new()
var _seen: int = -1
var fails: int = 0
var country: Dictionary = {}      # tile -> its nodes' biomes as first stored


func _initialize() -> void:
	if "--negative-control" in OS.get_cmdline_user_args():
		RenderTileField.reach_scale = 0.6
	if "--own-reach" in OS.get_cmdline_user_args():
		RenderTileField.moves_on = false
	if "--short-close" in OS.get_cmdline_user_args():
		RenderTileField.short_close = true
	if "--short-give" in OS.get_cmdline_user_args():
		RenderTileField.short_give = true
	if "--coarse-note" in OS.get_cmdline_user_args():
		RenderTileField.fine_note = false
	if "--marksonce" in OS.get_cmdline_user_args():
		RenderTileField.marks_once = true
	if "--loose-floor" in OS.get_cmdline_user_args():
		RenderTileField.floor_held = false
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


func _frame() -> void:
	main.host._marks0 = int(S.storeN)   # the marks made here are a tick old: a groove is cut into the tiles from the tick after it came (RenderTileField._late_ask), and no tick runs
	main.host.acc += SimConst.DT   # ... but the picture's own clock does: a new crater opens by it, and its tiles are shown once it has (RenderTileField._set_opened)
	tg.apply(main.host, main.pane.view_cam_x, Vector2(1280, 720))
	if fd.version != _seen:
		_seen = fd.version
		_country()


## Each tile's countries as it is first stored: called after every frame, so a tile is seen before any mark's re-bake of it can be done.
func _country() -> void:
	for k in fd._layer:
		if not country.has(k):
			var cs: PackedByteArray = fd._cs[int(fd._layer[k])]
			var own := PackedByteArray()
			own.resize(RenderTileField.TEX * RenderTileField.TEX)
			for q in range(own.size()):
				own[q] = cs[q * 4] & RenderTileField.KIND_BITS
			country[k] = own


func _idle() -> bool:
	return fd.at_rest() and fd._off_late.is_empty() and not fd._off_open and int(S.storeN) == fd._marks_n and int(S.storeHash) == fd._marks_hash


## The ground's work in hand run out, the camera still and no tick.
func _settle() -> void:
	var quiet: int = 0
	for k in range(30000):
		_frame()
		quiet = quiet + 1 if _idle() else 0
		if quiet >= 12:
			return
	_ok(false, "the ground's work runs out")


## The direction dx along the line's heading and dz across it from d, in units.
func _near(d: Vector3, dx: float, dz: float) -> Vector3:
	var t1: Vector3 = (tg._hd - d * tg._hd.dot(d)).normalized()
	return (d + (t1 * dx + d.cross(t1) * dz) / fd.R).normalized()


func _arr(d: Vector3) -> Array:
	return [d.x, d.y, d.z]


## One mark of a kind at q, of a brawl's sizes.
func _mark(kind: String, q: Vector3) -> void:
	var r: float = rng.randf_range(70.0, 260.0)
	var e: Vector3 = _near(q, rng.randf_range(-420.0, 420.0), rng.randf_range(-420.0, 420.0))
	match kind:
		"crater":
			WorldStore.add(S, q.x, q.y, q.z, r, r * 0.35, 0.2, 1.0, 0, 0, S.T, 0)
		"flooded crater":
			WorldStore.add(S, q.x, q.y, q.z, r, r * 0.5, 0.2, 1.0, 0, 0, S.T, 0, -1, 0, fd.height_at(q) + 0.1 * r)   # over the tile's own ground: a tile carries the level floor, the bowl is drawn over it
		"crater superseded by a smaller one":
			var k: int = WorldStore.add(S, q.x, q.y, q.z, r, r * 0.35, 0.2, 1.0, 0, 0, S.T, 0)
			_settle()   # drawn first: the ground it held has to come back
			_repair()
			WorldStore.add(S, q.x, q.y, q.z, r * 0.4, r * 0.1, 0.2, 1.0, 0, 0, S.T, 0, k)
		"merged mark":
			WorldStore.addMerge(S, _arr(q), r, r * 0.3, 0.2, S.T)
		"scorch":
			WorldStore.addScorch(S, _arr(q), r * 0.5, rng.randf_range(4.0, 24.0), 1.0, S.T, 0)
		"trench":
			WorldStore.addTrench(S, _arr(q), _arr(e), rng.randf_range(8.0, 40.0), rng.randf_range(24.0, 70.0), S.T, 0)
		"trench with a lip":
			WorldStore.addTrench(S, _arr(q), _arr(e), rng.randf_range(8.0, 40.0), rng.randf_range(24.0, 70.0), S.T, 0, 9.0)
		"scar with a lip":
			WorldStore.addScar(S, _arr(q), _arr(e), rng.randf_range(8.0, 40.0), rng.randf_range(24.0, 70.0), S.T, 0, 7.0)
		"heap":
			WorldStore.addHeap(S, _arr(q), r, r * 0.3, S.T, 0)
		"crack":
			WorldStore.addCrack(S, _arr(q), _arr(e), 1.0, WorldStore.CRACK_WIDTH, S.T, 0)


## The places records a to b of `store` can reach, [a direction, units round it]: this check's own measure, generous.
func _spots(store: PackedFloat64Array, a: int, b: int) -> Array:
	var out: Array = []
	for o in range(a, b):
		var p: int = o * WorldStore.STRIDE
		var kd: int = int(store[p])
		var seg: bool = kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR or kd == WorldStore.KIND_CRACK
		out.append([Vector3(store[p + 1], store[p + 2], store[p + 3]), 700.0 + (0.0 if seg else 2.0 * float(store[p + 4]))])
	return out


## Every stored tile that holds ground within reach of the spots, baked whole again and set beside the one stored.
## Adds to sum: tiles, nodes, nodes that differ, the furthest in height, and nodes under water a hole holds.
func _whole(spots: Array, sum: Dictionary) -> void:
	for k in fd._layer.keys():
		var L: int = (int(k) >> 3) & 7
		if L == 0:
			continue
		var n: int = RenderTileField.level_n(L)
		var f: int = int(k) & 7
		var i: int = (int(k) >> 6) & 511
		var j: int = (int(k) >> 15) & 511
		var w: float = RenderTileField.edge() / float(n)
		var c: Vector3 = RenderTileField.node_dir(f, n, i, j, RenderTileField.CELLS / 2, RenderTileField.CELLS / 2) * fd.R
		var near: bool = false
		for e in spots:
			if c.distance_to((e[0] as Vector3) * fd.R) < float(e[1]) + w:
				near = true
				break
		if not near:
			continue
		var lay: int = int(fd._layer[k])
		var own: PackedByteArray = country.get(k, PackedByteArray())
		fd._start(int(k))
		var bad: int = 0 if not own.is_empty() else 1
		for q in range(own.size()):
			var r: Array = fd._field_node(f, n, i, j, q % RenderTileField.TEX - 1, q / RenderTileField.TEX - 1)
			var h: float = PackedFloat32Array([r[0]])[0]
			var wet: float = PackedFloat32Array([float(r[2])])[0]
			if wet > 0.0:
				var d: Vector3 = RenderTileField.node_dir(f, n, i, j, q % RenderTileField.TEX - 1, q / RenderTileField.TEX - 1)
				sum.wet += 1 if WorldStore.waterLevelAt(S, d.x, d.y, d.z) > WorldStore.DRY * 0.5 else 0
			var wq: int = RenderTileField.wet_code(float(r[2]))
			var was: float = (fd._hs[lay] as PackedFloat32Array)[q]
			var ws: PackedFloat32Array = fd._wets[lay]
			var cs: PackedByteArray = fd._cs[lay]
			var cut: bool = float(r[5]) != 0.0 or (not (fd._gs[lay] as PackedFloat32Array).is_empty() and (fd._gs[lay] as PackedFloat32Array)[q] != 0.0)
			var near_it: bool = RenderTileField.together and RenderTileField.quick   # (worked out, not read)
			var wet_was: float = ws[q] if not ws.is_empty() else 0.0
			var wet_off: bool = absf(wet - wet_was) > ROUND_WET or absi(cs[q * 4 + 1] + 256 * cs[q * 4 + 2] - wq) > 1 if near_it else (wet != wet_was or cs[q * 4 + 1] != (wq & 255) or cs[q * 4 + 2] != (wq >> 8))
			if (h != was and not ((near_it or (cut and WorldTrench.cutsFromFloor())) and absf(h - was) < ROUND)) or wet_off or cs[q * 4] & RenderTileField.KIND_BITS != own[q]:
				bad += 1
				sum.water += 1 if wet_off else 0
				sum.kind += 1 if cs[q * 4] & RenderTileField.KIND_BITS != own[q] else 0
				if sum.where == "" or absf(h - was) > sum.worst:
					var p: Vector3 = _point(int(k), q)
					sum.where = "%s: stored %.3f, baked whole %.3f; its water %.3f, whole %.3f (a hole's level there %.1f, a lake's or river's depth %.1f); its kind of ground %d, first stored %d; deepest there: %s" % [_place(int(k), q), was, h, wet_was, wet, WorldStore.waterLevelAt(S, p.x, p.y, p.z), WorldField.recordWater(S, p.x, p.y, p.z, h, null, false), cs[q * 4] & RenderTileField.KIND_BITS, own[q], _digs(p)]
				sum.worst = maxf(sum.worst, absf(h - was))
		fd._job_key = -1
		sum.tiles += 1
		sum.nodes += RenderTileField.TEX * RenderTileField.TEX
		sum.bad += bad


## The control's: every tile baked again whole, so what a row finds wrong is its own kind's doing and not an earlier one's.
func _repair() -> void:
	if RenderTileField.reach_scale == 1.0:
		return
	RenderTileField.rebake_whole = true
	for k in fd._layer:
		if (int(k) >> 3) & 7 > 0:
			fd._ask_rebake(int(k), fd._whole(), -1, [])
	_settle()
	RenderTileField.rebake_whole = false


func _sum() -> Dictionary:
	return {"tiles": 0, "nodes": 0, "bad": 0, "worst": 0.0, "wet": 0, "where": "", "water": 0, "kind": 0}


func _say(s: Dictionary) -> String:
	return "%d nodes of %d tiles baked whole, %d differ (%d in their water, %d in their kind of ground; worst %.3f units%s)" % [s.nodes, s.tiles, s.bad, s.water, s.kind, s.worst, "" if s.where == "" else ", at " + s.where]


## Point q of tile k's layer: its direction, and its name (the node as the tile counts them, -1 to CELLS + 1).
func _point(k: int, q: int) -> Vector3:
	return fd._point_dir(k, q % RenderTileField.TEX - 1, q / RenderTileField.TEX - 1)


func _place(k: int, q: int) -> String:
	return "level %d face %d tile %d,%d node (%d,%d)" % [(k >> 3) & 7, k & 7, (k >> 6) & 511, (k >> 15) & 511, q % RenderTileField.TEX - 1, q / RenderTileField.TEX - 1]


## Which mark's groove is the deepest at d, by itself (what a newer bowl took of it left out).
func _digs(d: Vector3) -> String:
	var most: float = 0.0
	var out: String = "no groove"
	for r in range(int(S.storeN)):
		var o: int = r * WorldStore.STRIDE
		var kd: int = int(S.store[o])
		var v: float = 0.0
		if kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
			v = -WorldStore._trench(S, o, d.x, d.y, d.z, fd.R)
		elif kd == WorldStore.KIND_SCORCH:
			var u: float = 1.0 - pow((d - Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3])).length() * fd.R / float(S.store[o + 4]), 2.0)
			v = float(S.store[o + 5]) * u * u if u > 0.0 else 0.0
		if v > most:
			most = v
			out = "the %s of record %d, %.3f units" % ["burn" if kd == WorldStore.KIND_SCORCH else "trench", r, v]
	return out


## The table's columns in reach that aren't what reading them now gives (a body's own columns hold his place's read, not the middle's).
func _table() -> int:
	var bad: int = 0
	for q in range(RenderTileField.OFF_REACH):
		var col: int = posmod(fd._off_c0 + RenderTileField.OFF_N / 2 + (q + 1) / 2 * (1 if q % 2 == 0 else -1), SimConst.NC)
		if fd._body_cols.has(col):
			continue
		var idx: int = col % RenderTileField.OFF_N
		var a: float = fd._off[idx * 2]
		var g: float = fd._off[idx * 2 + 1]
		var read: bool = fd._off_col[idx] == col
		fd._off_read(col, true)
		if not read or a != fd._off[idx * 2] or g != fd._off[idx * 2 + 1]:
			bad += 1
	return bad


## The ground of every level round d, asked for and stored.
func _ground(d: Vector3) -> void:
	for L in [1, 2, 3, 4]:
		var w: float = RenderTileField.edge() / float(RenderTileField.level_n(L))
		for u in range(-2, 3):
			for v in range(-2, 3):
				var k: int = RenderTileField.key_at(_near(d, float(u) * w * 0.5, float(v) * w * 0.5), L)
				if not fd.has(k) and not fd._asked.has(k):
					fd._asked[k] = true
					fd._ask_list.append(k)
	_settle()


## The corner of a level 1 tile nearest d: a corner of a tile of every finer level too.
func _corner(d: Vector3) -> Vector3:
	var k: int = RenderTileField.key_at(d, 1)
	var best := Vector3.ZERO
	for a in [0, RenderTileField.CELLS]:
		for b in [0, RenderTileField.CELLS]:
			var c: Vector3 = RenderTileField.node_dir(k & 7, RenderTileField.level_n(1), (k >> 6) & 511, (k >> 15) & 511, a, b)
			if best == Vector3.ZERO or c.dot(d) > best.dot(d):
				best = c
	return best


## The nearest place along the line where the planet's cube turns to another face.
func _face_edge() -> Vector3:
	var x: float = main.pane.view_cam_x
	var f0: int = RenderTileField.key_at(fd.dir_at(x, 0.0, S.frame), 0) & 7
	for k in range(1, 4000):
		var d: Vector3 = fd.dir_at(SimWrap.wrap(x + float(k) * 16.0), 0.0, S.frame)
		if (RenderTileField.key_at(d, 0) & 7) != f0:
			return d
	return Vector3.ZERO


func _turn(a: float) -> void:
	var fr = S.frame
	var p := Vector3(fr.px, fr.py, fr.pz)
	var t := Vector3(fr.tx, fr.ty, fr.tz)
	var t2: Vector3 = (t * cos(a) + p.cross(t) * sin(a)).normalized()
	fr.tx = t2.x
	fr.ty = t2.y
	fr.tz = t2.z


## The match's ground round d, 25 units apart, 600 each way: further than a mark near it reaches.
func _match_round(d: Vector3) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for a in range(-24, 25):
		for b in range(-24, 25):
			var q: Vector3 = _near(d, 25.0 * float(a), 25.0 * float(b))
			out.append(WorldStore.heightDelta(S, q.x, q.y, q.z))
	return out


## Each kind of mark by itself at each place; the table's columns that were wrong.
func _each_kind(kinds: Array, places: Array) -> int:
	var table: int = 0
	for kind in kinds:
		var sum: Dictionary = _sum()
		var moved: int = 0
		var burn: bool = kind == "scorch" and WorldCraters.globeCutOnly() and not WorldTrench.cutsFromFloor()   # ... digs only where the marks there are shallower than it is: whether it moves any ground depends on the
		var idle: int = 0   # craters it falls on. So the match is asked: the tiles stored again though none of its ground moved
		for d in places:
			_repair()
			var v0: int = fd.version
			var was: PackedFloat64Array = _match_round(d) if burn else PackedFloat64Array()
			_mark(kind, _near(d, rng.randf_range(-90.0, 90.0), rng.randf_range(-90.0, 90.0)))
			_settle()
			moved += fd.version - v0
			if burn and fd.version > v0 and _match_round(d) == was:
				idle += fd.version - v0
			_whole([[d, 1300.0]], sum)
			table += _table()
		var still: bool = kind == "crack"   # moves no ground
		_ok(sum.tiles > 20 and sum.bad == 0 and idle == 0 and (burn or (moved > 0) == (not still)) and (sum.wet > 0 or kind != "flooded crater"), "%s: %s; %d tiles stored again%s%s" % [kind, _say(sum), moved,
				"; %d nodes under the holes' water" % sum.wet if kind == "flooded crater" else "", ", %d of them where it moved none of the match's ground" % idle if burn else ""])
	return table


## --heapsonly (at the top).
func _heaps(places: Array) -> void:
	RenderTileField.heaps_quick = true
	RenderTileField.heaps_both = true
	RenderTileField.heap_bare_off = 1.0 if "--wrongbare" in OS.get_cmdline_user_args() else 0.0
	fd.heap_said = [0, 0.0, 0.0, 0.0, 0, 0]
	for kind in ["crater", "trench", "heap", "heap", "crater", "heap", "flooded crater", "heap"]:
		for d in places:
			_mark(kind, _near(d, rng.randf_range(-90.0, 90.0), rng.randf_range(-90.0, 90.0)))
			_settle()
	var e: Array = fd.heap_said
	_ok(int(e[0]) > 500 and float(e[1]) <= ROUND and float(e[2]) <= ROUND_WET and float(e[3]) <= ROUND, "13. %d points in heaps (over 500) from the bare ground their tile keeps, against the same points read whole: %.4f units apart at most in height (%.4f may be), %.4f in water (%.4f), %.4f in what's noted" % [e[0], e[1], ROUND, e[2], ROUND_WET, e[3]])
	print("     told, not judged: %.1f us a point from the bare ground, %.1f read whole, on this machine" % [float(e[4]) / maxf(float(e[0]), 1.0), float(e[5]) / maxf(float(e[0]), 1.0)])


## Row 14: the match without a mark, a tile no one has seen begun, and then the first one.
func _first_heap(here: Vector3) -> void:
	S.store = PackedFloat64Array()
	S.storeN = 0
	S.storeHash = 0
	_settle()
	var slice: int = RenderTileField.steady_slice
	RenderTileField.steady_slice = 150   # so slow that the tile's still being made as the heap's set comes due, up to TILE_REBAKE_WAIT (60) frames on: at 400 it was done in 40, read again as a stored tile, and --marksonce passed
	RenderTileField.steady_room = false
	var at: Vector3 = _near(here, 0.0, 9000.0)
	var k: int = RenderTileField.key_at(at, 4)
	while fd.has(k):
		at = _near(at, 0.0, 900.0)
		k = RenderTileField.key_at(at, 4)
	fd._ask_list.append(k)
	var mid: bool = false
	for t in range(4000):
		_frame()
		if fd._job_key == k and fd._job_at > 300:
			mid = int(S.storeN) == 0
			at = RenderTileField.node_dir(k & 7, RenderTileField.level_n(4), (k >> 6) & 511, (k >> 15) & 511, 12, 5)   # among the points it has read
			_mark("heap", at)
			break
	_settle()
	RenderTileField.steady_slice = slice
	var s14: Dictionary = _sum()
	_whole(_spots(S.store, 0, S.storeN), s14)
	_ok(mid and int(S.storeN) == 1 and fd.has(k) and s14.tiles > 0 and s14.bad == 0, "14. the match's first mark, a heap, on a tile being made: %s" % _say(s14))


## --hills (at the top).
const HILL_SIZES: Array = [[260.0, 90.0, 24], [520.0, 150.0, 40], [2400.0, 420.0, 10]]   # radius, depth, how many: a blow, a hard slam, a special
const HILL_APART: float = 260.0   # units along the line from one to the next,
const HILL_SEEN: float = 8.0      # ... and a step a player can see,
const HILL_BODY: float = 37.0     # ... and one of half a body
const PX_AT: float = 2239.0       # so many units off, a unit is one pixel at 1920x1200: the lens stands nearer than that to the fight when it rests

func _hills() -> void:
	var hill_size: float = 0.0
	var planet: int = 7
	var size: String = "big"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			planet = int(a.trim_prefix("--planet="))
		elif a.begins_with("--size="):
			size = a.trim_prefix("--size=")
		elif a.begins_with("--rad="):
			hill_size = float(a.trim_prefix("--rad="))   # (one of HILL_SIZES alone)
	var setup: Dictionary = {"planet": planet, "planetGen": 3, "planetSize": size, "horde": false, "intro": "skip", "swing": "off"}   # (the kind by name: the baked starts are found by it, and the data's own is another)
	WorldStarts.data()["enabled"] = true   # (the baked starts are off in the data; on in what is played)
	setup.merge(main._start_part(WorldDefault.apply(setup.duplicate(), 4, true)))   # (as a New match does it)
	main.start_match(4, {"p1": false, "p2": false}, setup)
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	for t in range(40):
		main.host.film_in = [SimIntent.new(), SimIntent.new()]
		main.frame(1.0 / 60.0)
	tg = main.pane._tiles
	fd = tg.field
	print("     planet %d, %s, the planets' kind %d; the game's own start: %s; the match holds a level floor to the hill's slope: %s, the picture does: %s" % [planet, size, WorldClimate.genNow(),
			"yes" if setup.has("arena") else "NONE BAKED", WorldCraters.globeFlattenHeld(), RenderTileField.floor_held])
	_ok(fd.field_world and WorldClimate.genNow() >= 3 and setup.has("arena") and WorldCraters.globeFlattenHeld(), "a match on a new planet, where the game starts it, whose match holds the floors")
	var x0: float = main.pane.view_cam_x
	var px: float = main.pane.cam_rig.dist / PX_AT   # units
	print("     the lens stands %.0f units off: a pixel is %.2f units" % [main.pane.cam_rig.dist, px])
	var keep: PackedFloat64Array = S.store.duplicate()
	var keep_n: int = S.storeN
	var keep_h: int = S.storeHash
	print("     %d marks in the match before any of these" % keep_n)
	for sz in HILL_SIZES:
		var rad: float = sz[0]
		if hill_size > 0.0 and rad != hill_size:
			continue
		var named: Array = []       # the points that move most: [units, the line about it]
		var tried: int = 0
		var seen: int = 0
		var half: int = 0
		var bad: int = 0
		var most: float = 0.0
		var where: String = ""
		var moved: float = 0.0
		var moved_in: float = 0.0   # the same, where the tile read had the crater already while its floor still lay on it
		var over: int = 0           # points that move by more than a pixel
		var lens: float = 0.0
		var early: int = 0
		var steps: Array = []
		for c in range(int(sz[2])):
			var x: float = SimWrap.wrap(x0 + float((c + 1) / 2) * HILL_APART * maxf(1.0, rad / 1040.0) * (1.0 if c % 2 == 0 else -1.0))
			var d: Vector3 = fd.dir_at(x, [0.0, -220.0, 220.0][c % 3], S.frame)
			RenderTileField.steady_slice = 200000
			_ground(d)
			if WorldStore._fieldH(S, d.x, d.y, d.z) < 20.0:
				continue   # (in the sea)
			tried += 1
			RenderTileField.steady_slice = RenderLook.TILE_FILL_US   # play's own slice: the crater's first frame is drawn before any tile has it
			WorldStore.add(S, d.x, d.y, d.z, rad, sz[1], 0.0, 1.0, 0, 0, S.T, 0)
			_frame()
			var first: Dictionary = _round_it(d, rad)
			var floors: Array = fd.floors.duplicate()
			var before_: bool = not fd.floors.is_empty()
			early += 1 if before_ else 0
			RenderTileField.steady_slice = 200000
			_settle()
			var off: float = 0.0
			var at: String = ""
			for k in first:
				var hs: PackedFloat32Array = fd._hs[int(fd._layer[k])] if fd._layer.has(k) else PackedFloat32Array()
				var n: int = RenderTileField.level_n((int(k) >> 3) & 7)
				fd._start(int(k))
				for q in (first[k] if not hs.is_empty() else {}):
					var r: Array = fd._field_node(int(k) & 7, n, (int(k) >> 6) & 511, (int(k) >> 15) & 511, q % RenderTileField.TEX - 1, q / RenderTileField.TEX - 1)
					var h: float = PackedFloat32Array([r[0]])[0]
					if absf(h - hs[q]) > off:
						off = absf(h - hs[q])
						at = "%s: %.1f in the picture, %.1f in the match" % [_place(int(k), q), hs[q], h]
					if not before_:
						continue
					var by: float = absf(first[k][q][0] - hs[q])
					over += 1 if by > px else 0
					if first[k][q][2] == hs[q]:
						moved_in = maxf(moved_in, by)
					else:
						moved = maxf(moved, by)
						if by > 0.25:
							named.append([by, "%s, crater %d: from %.3f to %.3f; the tile had %.3f, its older marks dug %.3f there by its note; the match gives %.3f, its marks dug %.3f; %s" % [_place(int(k), q), c, first[k][q][0], hs[q], first[k][q][2],
									first[k][q][3], h, float(r[4]) if r.size() > 4 else NAN, _floor_said(floors, _point(int(k), q), first[k][q][2], first[k][q][3])]])
					lens = maxf(lens, absf(first[k][q][1]))
			steps.append(off)
			bad += 1 if off > ROUND else 0
			seen += 1 if off > HILL_SEEN else 0
			half += 1 if off > HILL_BODY else 0
			if off > most:
				most = off
				where = at
			fd._job_key = -1
			S.store = keep.duplicate()
			S.storeN = keep_n
			S.storeHash = keep_h
			_settle()
		steps.sort()
		named.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
		print("     %d points move by more than 0.25 units once their tiles are in; the most:" % named.size())
		for e in named.slice(0, 12):
			print("       %.3f: %s" % e)
		_ok(tried > 0 and bad == 0, "craters %.0f wide each way: %d of %d have ground in the picture that isn't the match's; %d of them by more than %.0f units, %d by more than half a body; the middle one %.1f, the most %.1f%s" % [
				rad, bad, tried, seen, HILL_SEEN, half, steps[steps.size() / 2] if not steps.is_empty() else 0.0, most, " (" + where + ")" if where != "" else ""])
		# (still ground's own bar: a pixel from one frame to the next, at the distance the lens rests at)
		_ok(early > 0 and maxf(moved, moved_in) <= px and lens < 0.05, "... from the first frame (%d of them read before their tiles were in) to the tiles the ground moves by %.3f units at most, and by %.3f where the tile had the crater already: %.1f pixels (1 allowed), over one at %d points; the vertex stage's own sum is %.3f off at most" % [
				early, moved, moved_in, maxf(moved, moved_in) / px, over, lens])


## What the new craters' level floors ask of a point of height h whose older marks dug it dug: how many radii out it lies, the floor's height, its share there, the most it may move the ground.
func _floor_said(floors: Array, p: Vector3, h: float, dug: float) -> String:
	var out: PackedStringArray = []
	for e in floors:
		var u: float = (p - (e[1] as Vector3)).length() * float(e[2])
		var w: float = 1.0 - clampf((u - 1.0) / (WorldCraters.globeFlattenFade() - 1.0), 0.0, 1.0)
		out.append("%.4f radii out, floor at %.3f, share %.4f, asks %.3f, may move it %.3f" % [u, e[3], w * w * (3.0 - 2.0 * w), w * w * (3.0 - 2.0 * w) * minf(0.0, float(e[3]) - h - dug),
				RenderTileField.floor_most(e[5], p - (e[1] as Vector3), u, fd.R / float(e[2])) if e[5] != null else INF])
	return "; ".join(out) if not out.is_empty() else "no new floor"


## The points of the tiles there are within a crater's level floor's reach: tile -> {point: [the height in this frame, with the new floors on it; how far the vertex stage's sum, by the material's numbers, is from it; the tile's own height]}.
func _round_it(d: Vector3, rad: float) -> Dictionary:
	var out: Dictionary = {}
	var reach: float = 1.02 * WorldCraters.globeFlattenFade() * rad
	for k in fd._layer:
		var L: int = (int(k) >> 3) & 7
		if L == 0:
			continue
		var n: int = RenderTileField.level_n(L)
		var c: Vector3 = RenderTileField.node_dir(int(k) & 7, n, (int(k) >> 6) & 511, (int(k) >> 15) & 511, RenderTileField.CELLS / 2, RenderTileField.CELLS / 2)
		if (c - d).length() * fd.R > reach + RenderTileField.edge() / float(n):
			continue
		var lay: int = int(fd._layer[k])
		var got: Dictionary = {}
		for q in range(RenderTileField.TEX * RenderTileField.TEX):
			var p: Vector3 = _point(int(k), q)
			if (p - d).length() * fd.R > reach:
				continue
			var h: float = (fd._hs[lay] as PackedFloat32Array)[q]
			var dug: float = RenderTileField.dug_of(fd._cs[lay], q)
			got[q] = [h + fd.floor_lift(p, h, dug, true), fd.floor_lift(p, h, dug, false) - Drawn.floors(tg, p, h, dug), h, dug]
		if not got.is_empty():
			out[k] = got
	return out


## Row 12: every depth to the note's end, a hundredth of a unit apart, by itself and over one that was there.
func _note() -> void:
	var most: float = 0.0
	var at: float = 0.0
	var kinds: int = 0
	var fourth: int = 0
	var c := PackedByteArray([0, 7, 9, 255])
	var fresh := PackedByteArray([0, 7, 9, 255])
	var last: float = 0.0
	var deeper: float = 0.0   # the same, dug a little deeper each time (as a groove cut over the tile's own)
	var less: float = 0.0     # ... and filled a little each time, from the deepest up
	for e in range(51201):
		var dug: float = 0.01 * float(e)
		var kind: int = e % 17
		fresh[0] = kind | (e % 8) << 5   # (whatever was noted there before)
		fresh[3] = RenderTileField._mark_byte(0.0, dug)
		RenderTileField._fine_note(fresh, 0, dug)
		if absf(RenderTileField.dug_of(fresh, 0) - dug) > most:
			most = absf(RenderTileField.dug_of(fresh, 0) - dug)
			at = dug
		kinds += 1 if fresh[0] & RenderTileField.KIND_BITS != kind or fresh[1] != 7 or fresh[2] != 9 else 0
		fourth += 1 if fresh[3] != (128 - clampi(int(dug / 4.0 + 0.5), 1, 128) if dug > 2.0 else 255) or RenderTileField.dug_of(fresh, 0) != Drawn.dug(fresh.decode_u32(0)) else 0
		RenderTileField._dug_deeper(c, 0, dug)
		deeper = maxf(deeper, absf(RenderTileField.dug_of(c, 0) - dug))
		last = dug
	kinds += 1 if c[0] & RenderTileField.KIND_BITS != 0 or c[1] != 7 or c[2] != 9 else 0
	RenderTileField._dug_deeper(c, 0, 0.5 * last)
	deeper = maxf(deeper, absf(RenderTileField.dug_of(c, 0) - last))   # (one less deep changes nothing)
	for e in range(1, 5000):   # (once each: what one filling is off is kept, so they aren't chained)
		var from: float = 0.1 * float(e)
		fresh[3] = RenderTileField._mark_byte(0.0, from)
		RenderTileField._fine_note(fresh, 0, from)
		RenderTileField._less_dug(fresh, 0, 0.4 * from)
		less = maxf(less, absf(RenderTileField.dug_of(fresh, 0) - 0.6 * from))
	var rubble := PackedByteArray([12, 0, 0, RenderTileField._mark_byte(30.0, 1.5)])
	var had: int = rubble[3]
	RenderTileField._fine_note(rubble, 0, 1.5)
	RenderTileField._dug_deeper(rubble, 0, 1.9)
	_ok(most < NOTE_OFF and deeper < NOTE_OFF and less < 2.0 * NOTE_OFF, "a tile's note of how deep its marks dug a point is %.3f units off at most (at %.2f deep), %.3f when it's dug deeper bit by bit, %.3f when some of it is filled" % [most, at, deeper, less])
	_ok(kinds == 0 and fourth == 0 and rubble[3] == had and rubble[0] & RenderTileField.KIND_BITS == 12 and RenderTileField.dug_of(PackedByteArray([16, 3, 4, 255]), 0) == 0.0,
			"... it leaves the kind of ground, the water and the fourth byte as they are (%d and %d of 51,201 not), and the rubble over a shallow one (%d, %d before)" % [kinds, fourth, rubble[3], had])
	var body: String = FileAccess.get_file_as_string("res://render/shaders/tile_read.gdshaderinc")
	_ok(body.contains("return v.a < 128.0 ? (128.0 - v.a) * 4.0 + (f > 3.0 ? f - 8.0 : f) * 0.5625 : f * 0.28125;") and body.contains("* 255.0 + 0.5) & 31;") and RenderTileField.DUG_STEP == 4.0
			and RenderTileField.DUG_FINE == 0.5625 and RenderTileField.DUG_SMALL == 0.28125 and RenderTileField.KIND_BITS == 31, "... and the shader reads it by the same numbers")


func _run() -> void:
	await process_frame
	_note()
	RenderTileField.steady_fill = true   # the fill on its work clock: the same bakes whatever else the machine is doing
	if "--hills" in OS.get_cmdline_user_args():
		_hills()
		print("REBAKE REACH: %d check(s) failed" % fails)
		quit(1 if fails > 0 else 0)
		return
	rng.seed = 23
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	S = main.host.S
	for t in range(40):
		main.host.film_in = [SimIntent.new(), SimIntent.new()]
		main.frame(1.0 / 60.0)
	tg = main.pane._tiles
	fd = tg.field
	WorldFill.setFlood(true)   # holes hold water (water.json flood, off as shipped): a tile carries that too
	_ok(S.hordeOn and fd.field_world and S.storeN < 8, "a Pile-On on the planet's own ground, hardly marked (%d marks)" % S.storeN)
	_settle()
	var here: Vector3 = tg._pv
	var corner: Vector3 = _corner(here)
	var face: Vector3 = _face_edge()
	_ok(face != Vector3.ZERO, "the line crosses an edge of the cube")
	for d in [corner, face]:
		_ground(d)
	var boxes: int = fd.rebake_boxes
	var reads: int = fd.rebake_nodes
	if "--heapsonly" in OS.get_cmdline_user_args():
		_heaps([here, corner, face])
		_first_heap(here)
		print("REBAKE REACH: %d check(s) failed" % fails)
		quit(1 if fails > 0 else 0)
		return
	# 1. every kind
	var table: int = _each_kind(KINDS, [here, corner, face])
	_ok(table == 0, "the table: every column in reach right after each mark (%d not)" % table)
	var share: float = float(fd.rebake_nodes - reads) / maxf(float(fd.rebake_boxes - boxes), 1.0)
	_ok(share < READ_SHARE, "less is read: %d of the %d nodes in the marks' boxes (%.0f in 100)" % [fd.rebake_nodes - reads, fd.rebake_boxes - boxes, 100.0 * share])
	# 2. a rollback
	var keep: PackedFloat64Array = S.store.duplicate()
	var keep_n: int = S.storeN
	var keep_h: int = S.storeHash
	for same in [true, false]:
		for k in range(3):
			_mark(["crater", "trench", "scorch"][k], _near([here, corner, face][k], 500.0, -60.0))
		_settle()
		var gone: PackedFloat64Array = S.store.duplicate()
		var gone_n: int = S.storeN
		S.store = keep.duplicate()
		S.storeN = keep_n
		S.storeHash = keep_h
		if same:
			for k in range(3):
				_mark(["crater", "trench", "scorch"][k], _near([here, corner, face][k], -500.0, 60.0))
		_settle()
		var sum: Dictionary = _sum()
		_whole(_spots(gone, keep_n, gone_n), sum)
		_whole(_spots(S.store, keep_n, S.storeN), sum)
		var tb: int = _table()
		_ok(sum.tiles > 20 and sum.bad == 0 and tb == 0, "a rollback, %s: %s; %d columns of the table wrong" % ["three records with three others in their place" if same else "three records and nothing in their place", _say(sum), tb])
	# 3. a mark that lands mid-bake
	RenderTileField.steady_slice = 400
	RenderTileField.steady_room = false
	var n1: int = S.storeN
	_mark_big(here)
	var cut: bool = false
	for k in range(4000):
		_frame()
		if fd._job_part and fd._job_reads > 60 and fd._job_at < fd._job_n * 3 / 4:
			_mark("trench", here)
			_mark("crater", _near(here, 140.0, 90.0))
			cut = true
			break
	_settle()
	var s3: Dictionary = _sum()
	_whole(_spots(S.store, n1, S.storeN), s3)
	_ok(cut and s3.tiles > 10 and s3.bad == 0, "marks that land in a re-bake: %s" % _say(s3))
	var fresh: Vector3 = _near(here, 0.0, 9000.0)
	var fk: int = RenderTileField.key_at(fresh, 4)
	while fd.has(fk):
		fresh = _near(fresh, 0.0, 900.0)
		fk = RenderTileField.key_at(fresh, 4)
	fd._ask_list.append(fk)
	n1 = S.storeN
	cut = false
	for k in range(4000):
		_frame()
		if fd._job_key == fk and fd._job_at > 300:
			fresh = RenderTileField.node_dir(fk & 7, RenderTileField.level_n(4), (fk >> 6) & 511, (fk >> 15) & 511, 12, 5)   # among the nodes it has read
			_mark("crater", fresh)
			_mark("trench", fresh)
			cut = true
			break
	_settle()
	s3 = _sum()
	_whole(_spots(S.store, n1, S.storeN), s3)
	_ok(cut and fd.has(fk) and s3.tiles > 0 and s3.bad == 0, "marks that land in a tile's first bake: %s" % _say(s3))
	if RenderTileField.together:
		for how in ["a smaller crater in the first one's place, and a trench", "a rollback that takes a crater of the set and puts another record in its place"]:
			var roll: bool = how.begins_with("a rollback")
			var had: PackedFloat64Array = S.store.duplicate()
			var had_n: int = S.storeN
			var had_h: int = S.storeHash
			n1 = S.storeN
			var at3: Vector3 = _near(face, 0.0, 200.0 if roll else 0.0)
			var one: int = WorldStore.add(S, at3.x, at3.y, at3.z, 420.0, 110.0, 0.2, 1.0, 0, 0, S.T, 0)
			if roll:
				_mark("crater", _near(at3, 160.0, -90.0))
			var gone3: PackedFloat64Array = S.store.duplicate()
			var gone3_n: int = S.storeN
			var mid: bool = false
			for k in range(4000):
				_frame()
				if fd._set_open and fd._set_recs.has(one) and fd._ready.size() > 2 and not fd._rebake.is_empty():
					mid = true
					break
			if roll:
				S.store = had.duplicate()
				S.storeN = had_n
				S.storeHash = had_h
				_mark("scorch", _near(at3, -200.0, 0.0))
			else:
				WorldStore.add(S, at3.x, at3.y, at3.z, 180.0, 40.0, 0.2, 1.0, 0, 0, S.T, 0, one)
				_mark("trench", _near(at3, -120.0, 80.0))
			_settle()
			s3 = _sum()
			_whole(_spots(gone3, n1, gone3_n), s3)
			_whole(_spots(S.store, n1, S.storeN), s3)
			_ok(mid and s3.tiles > 20 and s3.bad == 0, "while a set is being made, %s: %s" % [how, _say(s3)])
	else:
		var foot: Vector3 = fd.dir_at(float(S.fighters[0].x), 0.0, S.frame)
		n1 = S.storeN
		_mark_big(face)
		var held: int = -1
		for k in range(6000):
			_frame()
			if held < 0 and fd._job_part and not fd._job_due and fd._job_reads > 40 and fd._job_at < fd._job_n * 3 / 4:
				_mark("crater", foot)
				held = 0
			elif held == 0 and not fd._held.is_empty():
				_mark("trench", face)
				_mark("crater", _near(face, -120.0, 80.0))
				held = 1
				break
		_settle()
		s3 = _sum()
		_whole(_spots(S.store, n1, S.storeN), s3)
		_ok(held == 1 and s3.tiles > 20 and s3.bad == 0, "marks that land on a tile set aside for a nearer one: %s" % _say(s3))
	var tb3: int = _table()
	_ok(tb3 == 0, "the table after marks mid-bake (%d columns wrong)" % tb3)
	RenderTileField.steady_slice = RenderLook.TILE_FILL_STEADY_US
	RenderTileField.steady_room = true
	# 4. a mark between nodes: on a column's edge, where the table reads, no node within its reach at any level
	var spots: Array = []
	var c0: int = int(floor(main.pane.view_cam_x / SimConst.COL))
	for k in range(0, 180):
		var col: int = posmod(c0 + (k + 1) / 2 * (1 if k % 2 == 0 else -1), SimConst.NC)
		if not fd._body_cols.has(col) and not fd._body_cols.has(posmod(col - 1, SimConst.NC)) and _clear(fd.dir_at(float(col) * SimConst.COL, 0.0, S.frame), 9.0) and _bare(fd.dir_at(float(col) * SimConst.COL, 0.0, S.frame)):
			spots.append(col)
			if spots.size() == 2:
				break
	var v4: int = fd.version
	var r4: int = fd.rebakes
	if spots.size() == 2:
		var at: int = spots[0]
		var q4: Vector3 = fd.dir_at(float(at) * SimConst.COL, 0.0, S.frame)
		var g4: float = fd._off[at % RenderTileField.OFF_N * 2 + 1]
		WorldStore.addScorch(S, _arr(q4), 7.0, 20.0, 1.0, S.T, 0)
		_settle()
		var tb4: int = _table()
		# (a burn cut in at once, data/render/still-ground.json burns with World's trenches on, needs no re-bake at all: 2026-12-28)
		var at_once: bool = RenderTileField.burn_now and WorldTrench.cutsFromFloor()
		_ok((fd.rebakes == r4 if at_once else fd.rebakes > r4) and fd.version == v4, "a mark between nodes, burns %s: %d re-bakes, no tile stored again (%d)" % ["cut in at once, so none are asked for" if at_once else "read with the tiles", fd.rebakes - r4, fd.version - v4])
		_ok(fd._off[at % RenderTileField.OFF_N * 2 + 1] != g4 and tb4 == 0, "... and the table has it: the ground stood on there moved %.2f units (%d columns wrong)" % [fd._off[at % RenderTileField.OFF_N * 2 + 1] - g4, tb4])
		# ... and what a pane wanted while such a re-bake took the frame is asked for again, the camera still and no tile stored to bring it back
		var k4: int = RenderTileField.key_at(tg._pv, 4)
		var lay: int = fd.layer_of(k4)
		RenderTileField.steady_slice = 1
		RenderTileField.steady_room = false
		q4 = fd.dir_at(float(spots[1]) * SimConst.COL, 0.0, S.frame)
		var now4: bool = RenderTileField.burn_now
		RenderTileField.burn_now = false   # (this row needs a re-bake under way, and a burn left to the tiles is the mark that asks for one)
		WorldStore.addScorch(S, _arr(q4), 7.0, 20.0, 1.0, S.T, 0)
		var went: int = 0       # frames since the mark
		var began: int = -1     # ... when its re-bake was under way
		while began < 0 and went < 600:
			_frame()
			went += 1
			if fd._job_key >= 0 and fd._job_part:
				began = went
		var stage: bool = lay >= 0 and began >= 0 and fd.layer_of(k4) == lay and fd._job_key != k4
		var asked: int = -1
		var put_off: bool = false
		if stage:   # only now is the tile gone, and the pane wants it in a frame the re-bake has
			fd._layer.erase(k4)
			fd._keys[lay] = -1
			tg._walk_v = -1
			_frame()
			went += 1
			asked = went
			put_off = not fd.has(k4) and fd._job_key != k4 and int(fd._held.get("k", -1)) != k4
		_ok(put_off, "a tile wanted while a re-bake runs is put off, burns waiting: %s" % (("the re-bake began at frame %d after the mark, the tile was asked for at frame %d and %s" % [began, asked, "not begun" if put_off else ("was there at once" if fd.has(k4) else "was begun at once")]) if stage else ("no stage: " + ("the tile under the camera isn't stored" if lay < 0 else ("no re-bake in %d frames" % went if began < 0 else "the re-bake is that tile's own, or took its place")))))
		RenderTileField.steady_slice = RenderLook.TILE_FILL_STEADY_US
		RenderTileField.steady_room = true
		var came: int = went if stage and fd.has(k4) else -1
		while stage and came < 0 and went < 3000:
			_frame()
			went += 1
			if fd.has(k4):
				came = went
		_ok(put_off and came >= 0, "... and it still comes, the camera still: %s" % ("no stage" if not put_off else ("at frame %d, %d frames after it was asked for" % [came, came - asked] if came >= 0 else "not by frame %d, %d frames after it was asked for" % [went, went - asked])))
		_settle()
		RenderTileField.burn_now = now4
	else:
		_ok(false, "two places between nodes were found")
	# 5. a place along the line where no tile finer than the planet's coarsest is stored (and none is let come): no re-bake brings a mark's columns
	var cam: float = main.pane.view_cam_x
	RenderTileField.steady_slice = 0
	RenderTileField.steady_room = false
	main.pane.view_cam_x = SimWrap.wrap(cam + SimConst.W * 0.4)
	for k in range(40):
		_frame()
	var q5: Vector3 = fd.dir_at(main.pane.view_cam_x, 0.0, S.frame)
	var bare: bool = true
	for L in [1, 2, 3, 4]:
		bare = bare and not fd.has(RenderTileField.key_at(q5, L))
	var c5: int = posmod(int(floor(main.pane.view_cam_x / SimConst.COL)), SimConst.NC) % RenderTileField.OFF_N * 2 + 1
	var g5: float = fd._off[c5]
	var e5: Vector3 = fd.dir_at(main.pane.view_cam_x + 300.0, 0.0, S.frame)
	WorldStore.addTrench(S, _arr(q5), _arr(e5), 30.0, 40.0, S.T, 0)
	for k in range(40):
		_frame()
	var tb5: int = _table()
	_ok(bare and fd._off[c5] != g5 and tb5 == 0, "a trench where no finer tile is: the table has it, the ground stood on moved %.2f units (%d columns wrong)" % [fd._off[c5] - g5, tb5])
	RenderTileField.steady_slice = RenderLook.TILE_FILL_STEADY_US
	RenderTileField.steady_room = true
	main.pane.view_cam_x = cam
	_settle()
	# 6. the line turns
	for a in [0.00012, 0.3]:
		_turn(a)
		_settle()
		var tb6: int = _table()
		_ok(tb6 == 0, "the line turned by %.5f radians: the table is its own again (%d columns wrong)" % [a, tb6])
	if WorldTrench.cutsFromFloor():
		_burns()
		for dz in [3500.0, -3500.0]:
			var side: Vector3 = _near(tg._pv, 0.0, dz)
			_ground(side)
			for L in range(RenderLook.TILE_GROOVE_LEVEL, RenderTileField.LEVELS):
				for older in ["burn", "trench"]:
					_beside(RenderTileField.key_at(side, L), older)
				_given_back(RenderTileField.key_at(side, L))
	else:
		print("rows 6, 10 and 11 (burns under a trench, a mark beside one, a crater taken back on one) not run: by the older groove rule nothing is cut into the tiles at once, so there is no draft and no closing (RenderTileField._cuts_in); they run in Orb's state")
	_older_water(_near(here, 1500.0, -700.0))
	var tb7: int = _each_kind(LIPS, [here, corner, face])
	_ok(tb7 == 0, "the table after those (%d columns wrong)" % tb7)
	_in_a_lake(_near(here, 1500.0, -700.0))   # (last: what it leaves would be in every row after it)
	print("REBAKE REACH: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## The ground as the match has it at d, the hits in it.
func _stands(d: Vector3) -> float:
	return fd.height_at(d) + WorldStore.bowlsAt(S, d.x, d.y, d.z)


## Ground for a hole filled by hand: no lake, river or sea within its reach, even, high enough that the hole stays over the sea, and no mark near. ZERO if there's none round about.
## (Until 29 December 2026 the places were fixed, from the older worlds: on the new planets one lay in a lake and two on a hillside, where the match lets the water run down to the next hole.)
## It looks near first and then further, for ground that differs by 60 units at most within 410 of it, and allows more only where there's none; it says what it took.
func _dry(about: Vector3) -> Vector3:
	for e in [[60.0, 300.0], [60.0, 600.0], [100.0, 300.0], [100.0, 600.0], [160.0, 300.0], [160.0, 600.0]]:
		for q in range(625):
			var d: Vector3 = _near(about, float(e[1]) * float(q % 25 - 12), float(e[1]) * float(q / 25 - 12))
			var mid: float = fd._sim_ground(d)
			if mid < 200.0:   # (the deepest of the holes is 180)
				continue
			var good: bool = true
			for r in range(int(S.storeN)):
				var o: int = r * WorldStore.STRIDE
				good = good and (d - Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3])).length() * fd.R > 1100.0
			var most: float = 0.0
			for a in range(24):
				if not good:
					break
				var c: Vector3 = _near(d, (150.0 + 130.0 * float(a / 8)) * cos(float(a) * PI / 4.0), (150.0 + 130.0 * float(a / 8)) * sin(float(a) * PI / 4.0))
				var h: float = fd._sim_ground(c)
				most = maxf(most, absf(h - mid))
				good = most < float(e[0]) and WorldField.recordWater(S, c.x, c.y, c.z, h, null, false) <= 0.0
			if good and WorldField.recordWater(S, d.x, d.y, d.z, mid, null, false) <= 0.0:
				print("     told: dry ground %.0f units off, %.0f high; within 410 of it the ground differs by up to %.0f (allowed here: %.0f)" % [(d - about).length() * fd.R, mid, most, e[0]])
				return d
	return Vector3.ZERO


## A crater in a lake's bed, with the level the match gives such a hole (WorldFill.floodLevelFor): the picture's water stays at the lake's level, and what's stored is what's baked whole.
func _in_a_lake(about: Vector3) -> void:
	var at := Vector3.ZERO
	var deep: float = 0.0
	for q in range(1681):
		var d: Vector3 = _near(about, 200.0 * float(q % 41 - 20), 200.0 * float(q / 41 - 20))
		var h: float = fd._sim_ground(d)
		var w: float = WorldField.recordWater(S, d.x, d.y, d.z, h, null, false)
		if h > 0.0 and w > 15.0 and w < 80.0:
			at = d
			deep = h + w
			break
	if at == Vector3.ZERO:
		print("     told: no lake within 4,000 units, so no crater in one was tried")
		return
	_ground(at)
	_settle()
	var n0: int = S.storeN
	var was: float = fd.water_top(at)
	var lv: float = WorldFill.floodLevelFor(S, _arr(at), 170.0, 120.0)
	WorldStore.add(S, at.x, at.y, at.z, 170.0, 120.0, 0.0, 1.0, 0, 0, S.T, 0, -1, 0, lv)
	_settle()
	S.T += 1000.0
	var top: float = fd.water_top(at)
	var sum: Dictionary = _sum()
	_whole(_spots(S.store, n0, S.storeN), sum)
	S.T -= 1000.0
	_ok(absf(was - deep) < 1.0 and absf(top - deep) < 1.0 and sum.tiles > 5 and sum.bad == 0, "a crater in a lake whose water stands at %.1f: the picture has it at %.1f before and %.1f after; the match gives the hole the level %.1f; %s" % [deep, was, top, lv, _say(sum)])


## 9. (at the top)
func _older_water(at: Vector3) -> void:
	var round_it: Vector3 = at
	at = _dry(round_it)
	_ok(at != Vector3.ZERO, "even, dry ground for a hole filled by hand")
	if at == Vector3.ZERO:
		return
	_ground(at)
	_settle()
	var n0: int = S.storeN
	var g: float = fd.height_at(at)
	WorldStore.add(S, at.x, at.y, at.z, 200.0, 180.0, 0.0, 1.0, 0, 0, S.T, 0)   # dry
	_settle()
	var far: Vector3 = _near(at, -70.0, 0.0)   # on the side away from the one to come, and outside its reach of 320; low enough in the bowl to stand under the water once the two pools have joined and sunk
	var was: float = fd.water_top(far)
	var keep: PackedFloat64Array = S.store.duplicate()
	var keep_n: int = S.storeN
	var keep_h: int = S.storeHash
	var b: Vector3 = _near(at, 260.0, 0.0)
	WorldStore.add(S, b.x, b.y, b.z, 160.0, 150.0, 0.0, 1.0, 0, 0, S.T, 0, -1, 0, g - 10.0)
	_settle()
	var lv: float = WorldStore.waterLevelAt(S, far.x, far.y, far.z)
	var top: float = fd.water_top(far)
	var deep: float = lv - _stands(far)
	var sum: Dictionary = _sum()
	_whole(_spots(S.store, n0, S.storeN), sum)
	_ok(was < -1.0e8 and lv > WorldStore.DRY * 0.5 and deep >= UNDER and absf(top - lv) < 1.0 and sum.tiles > 5 and sum.bad == 0, "an older hole that a newer one fills, 330 units from the newer one: World has the water at %.1f, %.1f over the ground there (%.0f at least), the picture at %.1f (none before: %s); %s" % [lv, deep, UNDER, top, was < -1.0e8, _say(sum)])
	S.store = keep
	S.storeN = keep_n
	S.storeHash = keep_h
	_settle()
	top = fd.water_top(far)
	sum = _sum()
	_whole([[at, 1300.0]], sum)
	_ok(top < -1.0e8 and sum.tiles > 5 and sum.bad == 0, "... and dry again when a rollback takes the newer one back: %s; %s" % ["none" if top < -1.0e8 else "the picture still has it at %.1f" % top, _say(sum)])
	# read as it begins to fill, and half way: the clock runs on after, and nothing asks for the tile again
	for trench in [false, true]:
		for part in [0.02, 0.5]:
			var t0: float = S.T
			var c: Vector3 = _dry(round_it)   # (clear of every mark before it, and on even ground: on a hillside a pool drains into the next one down, and one dug in a lake by hand has two levels)
			if c == Vector3.ZERO:
				_ok(false, "even, dry ground for a %s filled by hand" % ("trench" if trench else "crater"))
				continue
			_ground(c)
			_settle()
			n0 = S.storeN
			var to: float = fd.height_at(c) - 5.0   # dry land, the water a little under its brink
			if trench:
				WorldStore.addTrench(S, _arr(c), _arr(_near(c, 200.0, 0.0)), 90.0, 60.0, S.T, 0, 0.0, to)
			else:
				WorldStore.add(S, c.x, c.y, c.z, 170.0, 120.0, 0.0, 1.0, 0, 0, S.T, 0, -1, 0, to)
			var up: Array = WorldStore.rising(S)
			var secs: float = float(up[up.size() - 1].secs) if not up.is_empty() else 0.0
			S.T += part * secs
			_settle()
			S.T += 1000.0
			var seen: float = fd.water_top(c)
			var ends: float = WorldStore.waterLevelAt(S, c.x, c.y, c.z)
			deep = ends - _stands(c)
			sum = _sum()
			_whole(_spots(S.store, n0, S.storeN), sum)
			S.T = t0
			_ok(secs > 0.0 and ends > WorldStore.DRY * 0.5 and deep >= UNDER and absf(seen - ends) < 1.0 and sum.tiles > 5 and sum.bad == 0, "a %s on dry land, read %.0f in 100 of the way through its %.1f seconds of filling: the picture has its water at %.1f, it ends at %.1f, %.1f over the ground there; %s" % ["trench" if trench else "crater", 100.0 * part, secs, seen, ends, deep, _say(sum)])


## 7. a draft (the finer tile a trench opens before it's made, RenderTileField._draft) starts as the ground on screen: at every point the height of the wider tile it's a copy of, a beam's burn and all. From a tile too
##    coarse to hold the burn it hasn't the burn either, as nothing on screen had. And a point of either, read again as a new mark's re-bake reads it, is the point as it stands, with a trench across it: but for what the
##    wider tile's triangles cut off a burn (a unit or two) or off a bowl's edge in it (some 13; the whole draft is copied again a few frames later).
## 8. a trench a rollback takes back off a burn: the ground it had, in the first frame (the re-bake comes some 30 frames later).
func _burns() -> void:
	for how in ["", " with a newer bowl on its side", ", from a tile too coarse for it"]:
		var d: Vector3 = _near(tg._pv, 0.0, {"": 7000.0, " with a newer bowl on its side": -7000.0}.get(how, 14000.0))
		_ground(d)
		WorldStore.addScorch(S, _arr(d), 460.0, 92.0, 1.0, S.T, 0)
		if how.begins_with(" with"):
			var e: Vector3 = _near(d, 200.0, 0.0)
			WorldStore.add(S, e.x, e.y, e.z, 260.0, 60.0, 0.2, 1.0, 0, 0, S.T, 0)
		_settle()
		var k: int = RenderTileField.key_at(d, 4)
		var from: int = 2 if how.begins_with(",") else 3
		# on the tile made whole
		if from == 3 and fd.has(k):
			var was: PackedFloat32Array = (fd._hs[int(fd._layer[k])] as PackedFloat32Array).duplicate()
			var keep: PackedFloat64Array = S.store.duplicate()
			var keep_n: int = S.storeN
			var keep_h: int = S.storeHash
			WorldStore.addTrench(S, _arr(_near(d, -300.0, 0.0)), _arr(_near(d, 300.0, 0.0)), 100.0, 150.0, S.T, 0)
			_settle()
			var cut: float = _apart(fd._hs[int(fd._layer[k])], was)
			S.store = keep
			S.storeN = keep_n
			S.storeHash = keep_h
			_frame()
			var left: float = _apart(fd._hs[int(fd._layer[k])], was)
			_ok(cut > 5.0 and left < 0.05, "a trench taken back off a burn%s: the ground it cut by up to %.0f is back in the first frame, %.2f units off at most" % [how, cut, left])
			_settle()
		for L in range(from + 1, 5):
			var kl: int = RenderTileField.key_at(d, L)
			if fd.has(kl):
				fd._keys[int(fd._layer[kl])] = -1
				fd._layer.erase(kl)
		var made: bool = fd.has(RenderTileField.key_at(d, from)) and fd._draft(k)
		if not made:
			_ok(false, "a draft over a burn%s was made" % how)
			continue
		var h: PackedFloat32Array = fd._hs[int(fd._layer[k])]
		var wide := PackedFloat32Array()
		var dug: float = 0.0
		for q in range(h.size()):
			var at: Vector3 = RenderTileField.node_dir(k & 7, RenderTileField.level_n(4), (k >> 6) & 511, (k >> 15) & 511, q % RenderTileField.TEX - 1, q / RenderTileField.TEX - 1)
			wide.append(fd.height_at(at, from))
			dug = maxf(dug, fd.dug_there())
		var off: float = _apart(h, wide)
		_ok(off < 0.05 and (dug > 20.0) == (from == 3), "a draft over a burn%s: %.2f units off the ground that was on screen; the burn is %.0f deep there" % [how, off, dug])
		WorldStore.addTrench(S, _arr(_near(d, -300.0, 0.0)), _arr(_near(d, 300.0, 0.0)), 100.0, 150.0, S.T, 0)
		fd._draft(k)
		h = fd._hs[int(fd._layer[k])]
		var again := PackedFloat32Array()
		fd._job_key = k
		fd._job_c = (fd._cs[int(fd._layer[k])] as PackedByteArray).duplicate()
		for q in range(h.size()):
			again.append(fd._draft_node(RenderTileField.node_dir(k & 7, RenderTileField.level_n(4), (k >> 6) & 511, (k >> 15) & 511, q % RenderTileField.TEX - 1, q / RenderTileField.TEX - 1), q)[0])
		fd._job_key = -1
		_ok(_apart(h, wide) > 20.0 and _apart(h, again) < (20.0 if how.begins_with(" with") else (3.0 if from == 3 else 0.05)), "... with a trench across it, its points read again: %.2f units off" % _apart(h, again))


## 10. (at the top) The trench runs from corner to corner of a square of the tile's points (the shorter way: near a corner of the cube a tile leans), so two corners of its box lie far beside it. The older mark starts at the farther
##     one, or past it, and at least BESIDE units clear of all that the trench's own ends reach from its middle: only the box touches it. The store is as it was afterwards.
const BESIDE: float = 4.0
const BESIDE_WIDE: float = 100.0   # ... the older mark's half width,
const BESIDE_DEEP: float = 24.0    # ... and depth: 17 units and more of it at the box's corner, wherever the tile is

func _beside(k: int, older: String) -> void:
	var keep: PackedFloat64Array = S.store.duplicate()
	var keep_n: int = S.storeN
	var keep_h: int = S.storeHash
	var half: float = 30.0
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var mid := Vector3.ZERO
	var c := Vector3.ZERO    # the corner of the box,
	var q: int = 0           # ... its point,
	var far: float = 0.0     # ... how far it is from the trench's middle,
	var own: float = 0.0     # ... and how far from there the trench itself reaches
	for slant in [false, true]:
		var a1: Vector3 = fd._point_dir(k, 9, 15 if slant else 9)
		var b1: Vector3 = fd._point_dir(k, 15, 9 if slant else 15)
		var m1: Vector3 = (a1 + b1).normalized()
		var own1: float = maxf((a1 - m1).length(), (b1 - m1).length()) * fd.R + half
		var rc: PackedInt32Array = fd._reach_rect(k, fd._reach_ring(a1, b1, half))
		for p in ([rc[1] * RenderTileField.TEX + rc[0], rc[3] * RenderTileField.TEX + rc[2]] if slant else [rc[3] * RenderTileField.TEX + rc[0], rc[1] * RenderTileField.TEX + rc[2]]):
			var c1: Vector3 = _point(k, p)
			var far1: float = (c1 - m1).length() * fd.R
			if q == 0 or far1 - own1 > far - own:
				a = a1
				b = b1
				mid = m1
				c = c1
				q = p
				far = far1
				own = own1
	var out: Vector3 = (c - mid * c.dot(mid)).normalized()
	var from: float = maxf(own + BESIDE_WIDE + BESIDE, far)
	var e: Vector3 = (mid + out * from / fd.R).normalized()
	if older == "burn":
		WorldStore.addScorch(S, _arr(e), BESIDE_WIDE, BESIDE_DEEP, 1.0, S.T, 0)
	else:
		WorldStore.addTrench(S, _arr(e), _arr((mid + out * (from + 2.0 * BESIDE_WIDE) / fd.R).normalized()), BESIDE_DEEP, BESIDE_WIDE, S.T, 0)
	_settle()
	if not fd.has(k) or (fd._gs[int(fd._layer[k])] as PackedFloat32Array).is_empty():
		_ok(false, "a trench taken back beside an older %s: %s holds the older one first" % [older, _place(k, q)])
	else:
		var was: PackedFloat32Array = (fd._hs[int(fd._layer[k])] as PackedFloat32Array).duplicate()
		var dug: float = -(fd._gs[int(fd._layer[k])] as PackedFloat32Array)[q]
		var had: PackedFloat64Array = S.store.duplicate()
		var had_n: int = S.storeN
		var had_h: int = S.storeHash
		WorldStore.addTrench(S, _arr(a), _arr(b), 30.0, half, S.T, 0)
		_settle()
		var cut: float = _apart(fd._hs[int(fd._layer[k])], was)
		S.store = had
		S.storeN = had_n
		S.storeHash = had_h
		_frame()
		var first: float = _apart(fd._hs[int(fd._layer[k])], was)
		_settle()
		var sum: Dictionary = _sum()
		_whole([[mid, 900.0]], sum)
		_ok(dug > 10.0 and cut > 5.0 and first < 0.05 and sum.tiles > 5 and sum.bad == 0, "a trench taken back beside an older %s, which dug %.2f units at %s, a corner of its box %.0f units from its middle (it reaches %.0f itself): %.3f units off at most in the first frame; then %s" % [older, dug, _place(k, q), far, own, first, _say(sum)])
	S.store = keep
	S.storeN = keep_n
	S.storeHash = keep_h
	_settle()


## 11. (at the top) The burn and the bowl on it lie round the corner of the crater's box farthest from its middle; the trench runs between the two corners beside that one, through the middle.
const GIVE: float = 400.0          # the crater's radius,
const GIVE_BURN: float = 100.0     # ... the burn's, which must not reach the crater,
const GIVE_BOWL: float = 260.0     # ... and the older bowl's at least, which must (as much larger as the corner lies further off: on the wider tiles this one never reached the crater, and the row asked nothing)

func _given_back(k: int) -> void:
	var keep: PackedFloat64Array = S.store.duplicate()
	var keep_n: int = S.storeN
	var keep_h: int = S.storeHash
	var mid: Vector3 = fd._point_dir(k, 12, 12)
	var rc: PackedInt32Array = fd._reach_rect(k, fd._reach_ring(mid, mid, GIVE))
	var ends: Array = [Vector2i(rc[0], rc[1]), Vector2i(rc[2], rc[1]), Vector2i(rc[2], rc[3]), Vector2i(rc[0], rc[3])]
	var best: int = 0
	var far: float = 0.0
	for e in range(4):
		var off: float = (_point(k, ends[e].y * RenderTileField.TEX + ends[e].x) - mid).length() * fd.R
		if off > far:
			far = off
			best = e
	var at: int = ends[best].y * RenderTileField.TEX + ends[best].x
	var c: Vector3 = _point(k, at)
	var a: Vector3 = _point(k, ends[(best + 1) % 4].y * RenderTileField.TEX + ends[(best + 1) % 4].x)
	var b: Vector3 = _point(k, ends[(best + 3) % 4].y * RenderTileField.TEX + ends[(best + 3) % 4].x)
	# (the burn stands clear of the crater, and the bowl's middle so far off the corner that it takes about half of what the burn dug there)
	var out: Vector3 = (c - mid * c.dot(mid)).normalized()
	var burn: Vector3 = (mid + out * maxf(far, GIVE + GIVE_BURN + BESIDE) / fd.R).normalized()
	var aside: float = 0.5 * (1.0 + WorldTrench._eraseFrom)
	var bowl: float = GIVE_BOWL
	while Vector2(far, aside * bowl).length() > GIVE + bowl - BESIDE and bowl < 4.0 * GIVE:
		bowl += 10.0
	var on: Vector3 = (c + mid.cross(out).normalized() * aside * bowl / fd.R).normalized()
	WorldStore.addScorch(S, _arr(burn), GIVE_BURN, 40.0, 1.0, S.T, 0)
	WorldStore.add(S, on.x, on.y, on.z, bowl, 60.0, 0.0, 1.0, 0, 0, S.T, 0)
	WorldStore.addTrench(S, _arr(a), _arr(b), 60.0, 80.0, S.T, 0)
	_settle()
	var had: PackedFloat64Array = S.store.duplicate()
	var had_n: int = S.storeN
	var had_h: int = S.storeHash
	if not fd.has(k) or (fd._gs[int(fd._layer[k])] as PackedFloat32Array).is_empty():
		_ok(false, "a crater taken back on a trench: %s holds the older grooves first" % _place(k, at))
	else:
		var was: PackedFloat32Array = (fd._hs[int(fd._layer[k])] as PackedFloat32Array).duplicate()
		var left: float = -(fd._gs[int(fd._layer[k])] as PackedFloat32Array)[at]
		var whole: float = 40.0 * pow(maxf(0.0, 1.0 - ((c - burn) * fd.R / GIVE_BURN).length_squared()), 2.0)
		RenderTileField.steady_slice = 0   # none of the crater's own tiles is made before it's taken back
		WorldStore.add(S, mid.x, mid.y, mid.z, GIVE, 90.0, 0.0, 1.0, 0, 0, S.T, 0)
		_frame()
		var took: float = _apart(fd._hs[int(fd._layer[k])], was)
		S.store = had
		S.storeN = had_n
		S.storeHash = had_h
		_frame()
		var first: float = _apart(fd._hs[int(fd._layer[k])], was)
		RenderTileField.steady_slice = RenderLook.TILE_FILL_STEADY_US
		_settle()
		var sum: Dictionary = _sum()
		_whole([[mid, 900.0]], sum)
		_ok(whole > 10.0 and left > 0.2 * whole and left < 0.8 * whole and (c - on).length() * fd.R < bowl and (c - mid).length() * fd.R > GIVE and (on - mid).length() * fd.R < GIVE + bowl,
				"a crater taken back on a trench, at %s: at the corner of its box %.0f units from its middle (it reaches %.0f) an older bowl, %.0f wide each way and %.0f from it, had left %.1f of a burn's %.1f units" % [_place(k, at), far, GIVE, bowl, (on - mid).length() * fd.R, left, whole])
		_ok(took > 20.0 and first < 0.05 and sum.tiles > 5 and sum.bad == 0, "... it took up to %.1f units of the trench in its first frame; taken back, the ground is %.3f units off at most in the first frame; then %s" % [took, first, _say(sum)])
	S.store = keep
	S.storeN = keep_n
	S.storeHash = keep_h
	_settle()


## The most two readings of a tile's own points differ.
func _apart(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var most: float = 0.0
	for v in range(1, RenderTileField.CELLS + 2):
		for q in range(v * RenderTileField.TEX + 1, v * RenderTileField.TEX + RenderTileField.CELLS + 2):
			most = maxf(most, absf(a[q] - b[q]))
	return most


func _mark_big(d: Vector3) -> void:
	WorldStore.add(S, d.x, d.y, d.z, 420.0, 110.0, 0.2, 1.0, 0, 0, S.T, 0)


## No node of any stored level within r of d.
func _clear(d: Vector3, r: float) -> bool:
	for L in [1, 2, 3, 4]:
		var n: int = RenderTileField.level_n(L)
		var k: int = RenderTileField.key_at(d, L)
		for a in range(RenderTileField.CELLS + 1):
			for b in range(RenderTileField.CELLS + 1):
				if RenderTileField.node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, a, b).distance_to(d) * fd.R < r:
					return false
	return true


## No mark at d yet (of a bowl and a groove the deeper is the one that's cut).
func _bare(d: Vector3) -> bool:
	var p: PackedFloat64Array = WorldStore.parts(S, d.x, d.y, d.z)
	return p[0] == 0.0 and p[1] == 0.0
