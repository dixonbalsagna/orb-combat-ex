extends SceneTree
## A new ground tile made in one pass is the tile made point by point (data/render/still-ground.json onePass; docs/rendering/pending/one-pass/README.md). Headless. On each planet, tiles of all five sizes along the
## line and at lots, lakes, rivers and towns, first as the planet is, then with blows laid on it: craters on dry land, in the sea, in a lake and in a town, a trench with a lip, a burn and a heap of rubble.
##   1. same: at every point the height and the water are within SLACK, the kind of ground is the same, and the note of what the marks dug is within one step;
##   2. alone: a point read by itself with the switch on is the pass's to the bit (the part of a tile a blow touches is read that way, beside points the pass made);
##   3. stored: a tile made by the game's own road is in the store as the pass made it.
## And what each way took, for reading only.
##   godot --headless --path . --script res://render/tools/one_pass_check.gd [-- --planets=7,4,5,9] [--size=big] [--near]
## --near: what reaches a block is looked for at its middle alone: row 1 must fail.

const SLACK: float = 0.001
const TEX: int = RenderTileField.TEX

var main: Node
var fails: int = 0
var through: int = 0
var size: String = "big"
var planets: Array = [7, 4, 5, 9]
var fd: RenderTileField
var S: SimState


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planets="):
			planets = Array(a.trim_prefix("--planets=").split(",")).map(func(s: String) -> int: return int(s))
		elif a.begins_with("--size="):
			size = a.trim_prefix("--size=")
	RenderTileField.op_near = 0.0 if "--near" in OS.get_cmdline_user_args() else 1.0
	RenderTileField.steady_fill = true
	RenderTileGround.pause_still = false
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
	RenderTileField.one_pass = false
	RenderTileStore.on = false
	RenderTileField.mask2d = true   # as in every copy players get (places.json mask2d, row place_mask). Without it nearly the whole line counts as town, and no open land was found for the trench, the burn and the heap
	for p in planets:
		_one(int(p))
	_ok(through == planets.size(), "%d of %d planets looked at to the end" % [through, planets.size()])
	print("ONE PASS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


func _frame() -> void:
	main.host.paused = true
	main.host.film_in = [SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)


func _rest() -> bool:
	RenderTileField.steady_slice = 200000
	var quiet: int = 0
	for k in range(4000):
		_frame()
		quiet = quiet + 1 if fd.at_rest() else 0
		if quiet >= 8:
			break
	RenderTileField.steady_slice = RenderLook.TILE_FILL_US
	return quiet >= 8


func _one(planet: int) -> void:
	main.start_match(4, {"p1": false, "p2": false}, {"horde": false, "planet": planet, "planetSize": size, "planetGen": 3, "intro": "skip"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	for n in range(4):
		_frame()
	var name_: String = "planet %d %s" % [planet, size]
	var tg: RenderTileGround = main.pane._tiles
	if S.frame0 == null or tg == null or tg.field == null or not tg.field.field_world:
		_ok(false, "%s: this game can't play it" % name_)
		return
	fd = tg.field
	_ok(_rest(), "%s (%s): the ground's work is done; the match starts with %d mark(s), where the fighters landed" % [name_, "World's new planets" if WorldStarts.setName() == "new-planet" else "today's planets", int(S.storeN)])
	var spots: Array = []
	var x0: float = RenderTileField.middle_x(S)
	for q in range(16):
		spots.append(fd.dir_at(fposmod(x0 + SimConst.W * float(q) / 16.0, SimConst.W), -500.0, S.frame0))
	var had: Dictionary = {}
	for rec in S.fieldRecs:
		var kd: String = str(rec.k)
		if int(had.get(kd, 0)) >= 3:
			continue
		had[kd] = int(had.get(kd, 0)) + 1
		var d: Vector3 = (Vector3(rec.px, rec.py, rec.pz) if kd == "platform" else Vector3(rec.c[0], rec.c[1], rec.c[2])).normalized()
		spots.append(d)
		spots.append(_off(d, float(rec.r), 0.0))
	print("     %s: %d places, by record %s" % [name_, spots.size(), had])
	_both(spots, name_ + ", as it is", false)
	spots = _blows(name_)
	_both(spots, name_ + ", with %d marks" % int(S.storeN), true)
	through += 1


## The planet point this far to one side and the other of d.
func _off(d: Vector3, a: float, b: float) -> Vector3:
	var e: Vector3 = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	return (d + (e * a + d.cross(e) * b) / fd.R).normalized()


func _arr(d: Vector3) -> Array:
	return [float(d.x), float(d.y), float(d.z)]


## Lays one blow of each kind, and gives the places round them. No frame is drawn between, so none waits to be shown.
func _blows(name_: String) -> Array:
	var x0: float = RenderTileField.middle_x(S)
	var at: Dictionary = {"dry": null, "sea": null, "town": null, "lake": null}
	var spare = null
	for c in range(0, SimConst.NC, 7):
		var x: float = fposmod(x0 + float(c) * SimConst.COL, SimConst.W)
		var d: Vector3 = fd.dir_at(x, 0.0, S.frame0)
		var h: float = fd.height_at(d)
		var w: float = fd.place_at(x, 0.0)
		if at.town == null and w > 0.95 and h > 0.0:
			at.town = d
		elif at.sea == null and h < -60.0:
			at.sea = d
		elif at.dry == null and w == 0.0 and h > 100.0:
			at.dry = d
		elif spare == null and h > 100.0:
			spare = d
	if at.dry == null and spare != null:
		print("     %s: no open land on the line, so the blows for it are laid in a town" % name_)
		at.dry = spare
	for rec in S.fieldRecs:
		if str(rec.k) == "lake":
			at.lake = Vector3(rec.c[0], rec.c[1], rec.c[2]).normalized()
			break
	var out: Array = []
	for k in at:
		if at[k] == null:
			print("     %s: no place for a blow of the kind '%s'" % [name_, k])
			continue
		var d: Vector3 = _off(at[k], 37.0, -81.0)
		WorldStore.add(S, d.x, d.y, d.z, 310.0, 120.0, 18.0, 1.0, 0, 0, S.T, 0, -1, 0, 0.0 if k == "sea" else WorldStore.DRY)
		out.append_array([d, _off(d, 330.0, 0.0), _off(d, 0.0, -700.0)])
	if at.dry != null:
		var d: Vector3 = at.dry
		WorldStore.addTrench(S, _arr(_off(d, 900.0, 200.0)), _arr(_off(d, 1700.0, 450.0)), 45.0, 70.0, S.T, 0, 6.0)
		WorldStore.addScorch(S, _arr(_off(d, -900.0, 300.0)), 90.0, 14.0, 0.8, S.T, 0)
		WorldStore.addHeap(S, _arr(_off(d, -1500.0, -400.0)), 210.0, 70.0, S.T, 0)
		WorldStore.add(S, _off(d, 1300.0, 330.0).x, _off(d, 1300.0, 330.0).y, _off(d, 1300.0, 330.0).z, 260.0, 90.0, 14.0, 1.0, 0, 0, S.T, 0)   # over the trench
		for e in [[900.0, 200.0], [1300.0, 330.0], [1700.0, 450.0], [-900.0, 300.0], [-820.0, 300.0], [-1500.0, -400.0], [-1310.0, -400.0]]:
			out.append(_off(d, e[0], e[1]))
	return out


## One tile's arrays as the job holds them at its last point, before it's stored: [heights, water, notes, grooves, bare ground], and what it took.
func _make(k: int, pass_: bool) -> Array:
	RenderTileField.one_pass = pass_
	RenderTileField.read_all = true
	fd._start(k)
	fd._job_h = _junk()   # (the last tile's points are still in them: one that's left out would pass for made)
	fd._job_t = _junk()
	fd._job_b = _junk()
	var c := PackedByteArray()
	c.resize(TEX * TEX * 4)
	c.fill(77)
	fd._job_c = c
	var t0: int = Time.get_ticks_usec()
	if pass_:
		while not fd._rows_once(RenderTileField.clock_us(), -1):   # (the field's own clock, which counts work here and not time: by the real one it never stopped)
			stops += 1
	else:
		while fd._job_at < fd._job_n:   # (with no time given it stops at every fourth point, the last one too: before the tile's stored)
			fd._fill_job(RenderTileField.clock_us(), -1)
	var us: int = Time.get_ticks_usec() - t0
	var out: Array = [fd._job_h.duplicate(), fd._job_t.duplicate(), fd._job_c.duplicate(), fd._job_g.duplicate(), fd._job_b.duplicate(), us, fd._job_any_wet]
	fd._job_key = -1
	return out


var stops: int = 0


func _junk() -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(TEX * TEX)
	a.fill(NAN)
	return a


func _both(spots: Array, name_: String, marks: bool) -> void:
	stops = 0
	var held: int = fd._layer.size()
	var keys: Array = []
	for d in spots:
		for L in range(RenderTileField.LEVELS):
			var k: int = RenderTileField.key_at(d, L)
			if not keys.has(k):
				keys.append(k)
	var n: int = 0
	var high: float = 0.0
	var wet: float = 0.0
	var off: Array = [0, 0, 0, 0]       # points off by more than is allowed: height (with the grooves and the bare ground), water, kind, note
	var bits: int = 0
	var seen: Array = [0, 0, 0]         # points with water, with a dug note, with rubble or a groove
	var took: Array = [0, 0]
	var wets: int = 0
	var first: String = ""
	var made: Dictionary = {}           # by tile, the pass's notes and grooves
	for k in keys:
		_make(k, false)                 # (World's own lattice is worked out once: neither way pays for it)
		var a: Array = _make(k, false)
		var b: Array = _make(k, true)
		made[k] = [b[2], b[3]]
		took[0] += a[5]
		took[1] += b[5]
		wets += int(a[6] != b[6])
		var lv: int = RenderTileField.level_n((k >> 3) & 7)
		RenderTileField.one_pass = true
		fd._start(k)
		for q in range(TEX * TEX):
			n += 1
			var dh: float = maxf(absf(a[0][q] - b[0][q]), maxf(absf(a[3][q] - b[3][q]), absf(a[4][q] - b[4][q])))
			var dw: float = absf(a[1][q] - b[1][q])
			var ca: int = a[2][q * 4 + 3]
			var cb: int = b[2][q * 4 + 3]
			var all: bool = absf(a[0][q] - b[0][q]) <= SLACK and absf(a[3][q] - b[3][q]) <= SLACK and absf(a[4][q] - b[4][q]) <= SLACK   # (one that was never made is no number, and no more than SLACK off it)
			var bad: Array = [not all, not dw <= SLACK, (a[2][q * 4] & RenderTileField.KIND_BITS) != (b[2][q * 4] & RenderTileField.KIND_BITS), absi(ca - cb) > 1]
			high = maxf(high, dh)
			wet = maxf(wet, dw)
			for e in range(4):
				off[e] += int(bad[e])
			if first == "" and bad.has(true):
				first = "%d units between points, point %d of block %d: height %.4f and %.4f, water %.4f and %.4f, notes %d and %d" % [512 >> ((k >> 3) & 7), q, q / TEX / 7 * 4 + q % TEX / 7, a[0][q], b[0][q], a[1][q], b[1][q], ca, cb]
			seen[0] += int(a[1][q] != 0.0)
			seen[1] += int(ca < 128)
			seen[2] += int((ca >= 128 and ca < 255) or a[3][q] != 0.0)
			if q % 5 == 0:
				var r: Array = fd._field_node(k & 7, lv, (k >> 6) & 511, (k >> 15) & 511, q % TEX - 1, q / TEX - 1)
				var one := PackedFloat32Array([r[0], r[2], r[5], r[6]])
				bits += int(one != PackedFloat32Array([b[0][q], b[1][q], b[3][q], b[4][q]]) or int(r[1]) != (b[2][q * 4] & RenderTileField.KIND_BITS))
		fd._job_key = -1
	print("     %s: %d tiles; %d points with water, %d dug, %d in rubble or a groove; %.1f ms a tile point by point, %.1f in one pass" % [name_, keys.size(), seen[0], seen[1], seen[2], took[0] / 1000.0 / keys.size(), took[1] / 1000.0 / keys.size()])
	if marks:
		_held(made, name_)
	_ok(n > 0 and off == [0, 0, 0, 0] and wets == 0, "%s, 1. same: of %d points %d differ in height, %d in water, %d in kind, %d in the note of what was dug; %.6f and %.6f units at most%s" % [name_, n, off[0], off[1], off[2], off[3], high, wet, "" if first == "" else "; the first: " + first])
	_ok(bits == 0, "%s, 2. alone: %d points read by themselves differ from the pass's" % [name_, bits])
	_ok(fd._layer.size() == held and stops > keys.size(), "%s: none of them went into the store on the way, and the pass was stopped and went on %d times" % [name_, stops])
	_stored(keys, name_)
	RenderTileField.one_pass = false
	RenderTileField.read_all = false


## Each mark of the match: where it is, how deep, and which of the tiles looked at hold it, by their points inside its reach that carry a note or a groove. Every kind of blow has to be in one.
func _held(made: Dictionary, name_: String) -> void:
	var marks: Array = []   # [kind, its two ends, reach, depth, by tile size: points inside, points with something in them]
	var names: Dictionary = {WorldStore.KIND_CRATER: "crater", WorldStore.KIND_TRENCH: "trench", WorldStore.KIND_SCORCH: "burn", WorldStore.KIND_HEAP: "heap"}
	var st: PackedFloat64Array = S.store
	for i in range(int(S.storeN)):
		var o: int = i * WorldStore.STRIDE
		var kd: int = int(st[o])
		var a := Vector3(st[o + 1], st[o + 2], st[o + 3])
		var line: bool = kd == WorldStore.KIND_TRENCH
		marks.append([str(names.get(kd, "kind %d" % kd)), a, Vector3(st[o + 4], st[o + 5], st[o + 6]) if line else a, float(st[o + 8]) if line else float(st[o + 4]), float(st[o + 7]) if line else float(st[o + 5]), {}])
	for k in made:
		var c: PackedByteArray = made[k][0]
		var g: PackedFloat32Array = made[k][1]
		var wide: int = 512 >> ((k >> 3) & 7)
		for q in range(TEX * TEX):
			var d: Vector3 = fd._point_dir(k, q % TEX - 1, q / TEX - 1)
			for m in marks:
				if d.dot(m[1]) < 0.99:
					continue
				var on: Vector3 = Geometry3D.get_closest_point_to_segment(d * fd.R, (m[1] as Vector3) * fd.R, (m[2] as Vector3) * fd.R) if m[1] != m[2] else (m[1] as Vector3) * fd.R
				if on.distance_to(d * fd.R) >= float(m[3]):
					continue
				if not m[5].has(wide):
					m[5][wide] = [0, 0, {}]
				m[5][wide][0] += 1
				m[5][wide][1] += int(c[q * 4 + 3] != 255 or g[q] != 0.0)
				m[5][wide][2][k] = true
	var shown: Dictionary = {}
	for i in range(marks.size()):
		var m: Array = marks[i]
		var said: Array = []
		for wide in m[5]:
			said.append("%d units: %d tiles, %d points inside, %d with something" % [wide, m[5][wide][2].size(), m[5][wide][0], m[5][wide][1]])
			shown[m[0]] = int(shown.get(m[0], 0)) + int(m[5][wide][1])
		var mid: Vector3 = ((m[1] as Vector3) + (m[2] as Vector3)).normalized()
		var zs: float = asin(clampf(mid.dot(fd._s0), -1.0, 1.0)) * fd.R
		print("     mark %d, a %s at x %.0f, %.0f beside the line, %.0f wide from its middle, %.0f deep or high: %s" % [i, m[0], fposmod(float(S.frame0.x0) + atan2(mid.dot(fd._t0), mid.dot(fd._p0)) * fd.R, SimConst.W), zs, m[3], m[4], "; ".join(said) if not said.is_empty() else "in none of the tiles looked at"])
	var want: Array = ["crater", "trench", "burn"]
	if fd._heaps_now():
		want.append("heap")
	else:
		print("     %s: this data draws no heaps, so none is asked for" % name_)
	_ok(want.all(func(w: String) -> bool: return int(shown.get(w, 0)) > 0), "%s: the tiles do have the blows in them: points with something in them by kind %s" % [name_, shown])


func _stored(keys: Array, name_: String) -> void:
	var asked: int = 0
	var same: int = 0
	for k in keys:
		if fd.has(k) or asked >= 12:
			continue
		var b: Array = _make(k, true)
		var was: int = fd.reads
		fd._start(k)
		for step in range(2000):
			if fd._job_key != k:
				break
			fd._fill_job(RenderTileField.clock_us(), 200)
		fd._job_key = -1
		if not fd.has(k):
			continue
		asked += 1
		var at: Array = fd._as_shown(fd.layer_of(k))
		same += int(at[0] == b[0] and at[2] == b[2] and fd.reads - was == TEX * TEX)
	_ok(asked > 0 and same == asked, "%s, 3. stored: of %d tiles made by the game's own road %d are as the pass made them, each point read once" % [name_, asked, same])
