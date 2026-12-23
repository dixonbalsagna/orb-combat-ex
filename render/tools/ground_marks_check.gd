extends SceneTree
## Ground B, G0's plumbing (docs/rendering/ground-b-plan.md; RenderGroundMarks, ground_marks.gdshaderinc), headless, on a Pile-On on the
## planet's own ground:
## 1. off: with the switch off there is no table and the shader reads none (gm_n 0): nothing changes;
## 2. table: every row holds its store record's numbers (as 32-bit floats), its kind, a palette id the biome look knows, its seed, and a made
##    clock no later than the render's;
## 3. nearest: with more marks than rows, the rows are the nearest to the camera's ground point (a mark under a body first, as the bowls);
## 4. superseded: a crater another supersedes is left out;
## 5. rollback: the store cut back as a rollback's restore leaves it, and the same blows made again, give the same rows, made clocks included;
## 6. read only: the store's hash and count are the same after the table is read as before;
## 7. chart: gm_place's twin gives a 60-unit step within CHART_SPREAD of 60 anywhere on a face (the equal-angle cube's own spread, most at
##    its corners), no jump inside a face, a cut at the face's edge, one cell for one place; and the shader's chart reads no camera, frame or clock.
## 8. crater bands (docs/rendering/pending/crater-bands; Art's crater-wall-bands.md): the layers' table holds Art's four tones for each of the
##    table's biomes in its palette column (a city's and a village's paved), and its band depths (mountains' thin soil); the layers by depth and
##    height go as Art's rule has them; a tile node's fourth byte carries what the marks dug (or the rubble) and reads back within a step.
## 9. heaps: a fallen building and a stopped body side by side, each heap written by World's own writer: with RenderSlideHeap on the ground's points under the body's are loose earth and under the building's rubble; with it
##    off every byte is the rubble's height, as before.
## 10. a body's heap at the end of a trench (RenderSlideHeap): World's own height all along the line he slid on, still more than half as high at the trench's edge on both sides, and laid at a draft's own points.
##   godot --headless --path . --script res://render/tools/ground_marks_check.gd [-- --negative-control]
## --negative-control: one row's number spoiled after it is written, and the made clocks forgotten before the rollback: rows 2 and 5 fail (exactly 2).

const MANY: int = 80
const R: float = 160.0
const CHART_SPREAD: float = 0.45   # an equal-angle cube's: a step's length in the chart against on the ground, at worst at a face's corner (measured 0.40)

var main: Node
var negative: bool = false
var fails: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			negative = true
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


func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	i.mx = 1.0 if t % 240 < 60 else (-1.0 if t % 240 >= 120 and t % 240 < 180 else 0.0)
	if t % 50 == 0:
		i.heavy = true
	elif t % 8 == 0:
		i.light = true
	return i


func _step(n: int, t0: int) -> void:
	for t in range(n):
		main.host.film_in = [_pad(t0 + t), _pad(t0 + t + 4)]
		main.frame(1.0 / 60.0)


## gm_place's twin (ground_marks.gdshaderinc).
static func place(d: Vector3, gr: float) -> Vector3:
	var a := d.abs()
	if a.x >= a.y and a.x >= a.z:
		return Vector3(atan2(d.y, a.x) * gr, atan2(d.z, a.x) * gr, 0.0 if d.x > 0.0 else 1.0)
	if a.y >= a.z:
		return Vector3(atan2(d.z, a.y) * gr, atan2(d.x, a.y) * gr, 2.0 if d.y > 0.0 else 3.0)
	return Vector3(atan2(d.x, a.z) * gr, atan2(d.y, a.z) * gr, 4.0 if d.z > 0.0 else 5.0)


## A planet direction off pv by (x, z) units along two tangents.
static func off(pv: Vector3, x: float, z: float, gr: float) -> Vector3:
	var t: Vector3 = (Vector3.UP if absf(pv.y) < 0.9 else Vector3.RIGHT).cross(pv).normalized()
	var s: Vector3 = pv.cross(t)
	return (pv + t * (x / gr) + s * (z / gr)).normalized()


## The rows as plain numbers, to compare.
static func rows_of(m: RenderGroundMarks) -> Array:
	var out: Array = []
	for j in range(m.n):
		var r: Array = []
		for i in range(RenderGroundMarks.W * 4):
			r.append(m.rows[j * RenderGroundMarks.W * 4 + i])
		out.append(r)
	return out


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true
	# 1. off
	RenderTileGround.ground_marks = false
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	_step(30, 0)
	var tg: RenderTileGround = main.pane._tiles
	var gn = tg.mat.get_shader_parameter("gm_n")
	_ok(tg.marks == null and (gn == null or int(gn) == 0), "off: no table, and the shader reads none (gm_n %s)" % str(gn))

	RenderTileGround.ground_marks = true
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var S: SimState = main.host.S
	tg = main.pane._tiles
	_step(60, 0)
	_ok(S.hordeOn and tg.marks != null and tg.field.field_world, "a Pile-On on the planet's own ground, the table made (%d rows)" % (tg.marks.cap if tg.marks != null else 0))
	if tg.marks == null:
		print("GROUND MARKS: %d check(s) failed" % (fails + 1))
		quit(1)
		return
	var m: RenderGroundMarks = tg.marks
	var gr: float = tg.field.R
	var pv: Vector3 = tg._pv.normalized()
	# MANY craters about the camera's ground point, a crack, and a crater that supersedes the first
	var k0: int = int(S.storeN)
	var blows: Array = []
	for i in range(MANY):
		var ang: float = float(i) * 2.39996
		var rr: float = 600.0 + 90.0 * float(i)
		blows.append([off(pv, cos(ang) * rr, sin(ang) * rr, gr), R * (1.0 + 0.01 * float(i % 7)), 1.0 + float(i % 4)])
	for b in blows:
		var q: Vector3 = b[0]
		WorldStore.add(S, q.x, q.y, q.z, b[1], 50.0, 8.0, b[2], 0, 0, float(S.T), 0)
	var qa: Vector3 = off(pv, -300.0, 200.0, gr)
	var qb: Vector3 = off(pv, 300.0, 260.0, gr)
	WorldStore.addCrack(S, [qa.x, qa.y, qa.z], [qb.x, qb.y, qb.z], 0.8, 12.0, float(S.T), 0)
	var q0: Vector3 = blows[0][0]
	WorldStore.add(S, q0.x, q0.y, q0.z, R * 1.2, 60.0, 9.0, 2.0, 0, 0, float(S.T), 0, k0)
	var hash0 = S.storeHash
	var n0: int = int(S.storeN)
	_step(2, 60)
	var feet: Array = []
	for f in (SimStage.bodies(S) if S.stage != null else S.fighters):
		feet.append(tg.field.dir_at(float(f.x), float(f.z) if "z" in f else 0.0, S.frame))
	var und := func(q: Vector3, r: float) -> bool: return tg._under_feet(S, q, r)
	n0 = int(S.storeN)
	hash0 = S.storeHash
	m._due = 0
	m.update(S, tg._clock, tg._pv, feet, und, tg.field)   # chosen again here, about the camera as it stands now
	# 6. read only
	_ok(S.storeHash == hash0 and int(S.storeN) == n0, "read only: the store's hash and count are unchanged by the table (%d records)" % n0)
	if negative:
		m.rows[0] += 1.0
	# 2. table
	var bad: int = 0
	var pal_ok: bool = true
	var seen_k: Dictionary = {}
	for j in range(m.n):
		var b: int = j * RenderGroundMarks.W * 4
		var k: int = int(m.rows[b + 14])
		seen_k[k] = true
		var o: int = k * WorldStore.STRIDE
		var kind: int = int(S.store[o])
		var want: Array
		if kind == WorldStore.KIND_CRACK:
			want = [S.store[o + 1], S.store[o + 2], S.store[o + 3], S.store[o + 8], S.store[o + 4], S.store[o + 5], S.store[o + 6]]
		else:
			want = [S.store[o + 1], S.store[o + 2], S.store[o + 3], S.store[o + 4], S.store[o + 5], S.store[o + 6], S.store[o + 7]]
		for i in range(7):
			var w32: float = PackedFloat32Array([float(want[i])])[0]
			if m.rows[b + i] != w32:
				bad += 1
		if int(m.rows[b + 8]) != kind or int(m.rows[b + 12]) != RenderGroundMarks.seed_of(S.store, k) or m.rows[b + 7] > tg._clock + 1.0e-3:
			bad += 1
		var pal: int = int(m.rows[b + 9])
		if pal < 0 or pal >= 256:
			pal_ok = false
	_ok(m.n > 0 and bad == 0 and pal_ok, "table: %d rows hold their records' numbers, kinds, seeds and made clocks (%d wrong), palette ids in range %s" % [m.n, bad, str(pal_ok)])
	# 3. nearest
	var cand: Array = []
	for k in range(int(S.storeN)):
		var kind: int = int(S.store[k * WorldStore.STRIDE])
		if not RenderGroundMarks.wanted(kind) or WorldStore.superseded(S, k):
			continue
		var q: Vector3 = RenderGroundMarks.dir_of(S.store, k)
		var dd: float = tg._pv.distance_squared_to(q)
		var reach: float = 2.0 * float(S.store[k * WorldStore.STRIDE + (8 if kind == WorldStore.KIND_CRACK else 4)])
		for fd in feet:
			if (fd as Vector3).distance_to(q) * gr < reach + RenderLook.BOWL_FEET_REACH:
				dd -= 16.0
				break
		cand.append([dd, k])
	cand.sort()
	var want_k: Dictionary = {}
	for i in range(mini(cand.size(), m.cap)):
		want_k[int(cand[i][1])] = true
	var same: bool = want_k.size() == seen_k.size()
	for k in want_k:
		same = same and seen_k.has(k)
	_ok(cand.size() > m.cap and m.n == m.cap and same, "nearest: %d marks, the %d rows are the nearest (a mark under a body first): %s" % [cand.size(), m.n, str(same)])
	# 4. superseded
	_ok(WorldStore.superseded(S, k0) and not seen_k.has(k0), "superseded: crater %d, superseded by %d, is left out" % [k0, k0 + MANY + 1])
	# 5. rollback: the store cut back ten records, as a rollback's restore leaves it, and the same ten made again; the table read each time
	m._due = 0
	m.update(S, tg._clock, tg._pv, feet, und, tg.field)
	var before: Array = rows_of(m)
	var n1: int = int(S.storeN)
	var hash1: int = int(S.storeHash)
	var snap_at: int = n1 - 10
	var tail: Array = []
	for k in range(snap_at, n1):
		tail.append(S.store.slice(k * WorldStore.STRIDE, (k + 1) * WorldStore.STRIDE))
	S.store = S.store.slice(0, snap_at * WorldStore.STRIDE)
	S.storeN = snap_at
	S.storeHash = _hash_upto(S, snap_at)
	if negative:
		m._made.clear()
	m._due = 0
	m.update(S, tg._clock, tg._pv, feet, und, tg.field)
	for rec in tail:
		WorldStore._push(S, Array(rec))
	m._due = 0
	m.update(S, tg._clock, tg._pv, feet, und, tg.field)
	var after: Array = rows_of(m)
	_ok(after == before and int(S.storeHash) == hash1, "rollback: the store cut to %d records and the same %d made again: the rows are the same (%s), the hash too (%s)" % [snap_at, tail.size(), str(after == before), str(int(S.storeHash) == hash1)])
	# 7. chart
	var worst: float = 0.0
	var faces_cut: bool = true
	var steady: bool = true
	for i in range(400):
		var d: Vector3 = Vector3(sin(float(i) * 1.7) * 0.9, cos(float(i) * 0.61), sin(float(i) * 0.37 + 1.0)).normalized()
		var p: Vector3 = place(d, gr)
		var t: Vector3 = (Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).cross(d).normalized()
		var d2: Vector3 = (d + t * (60.0 / gr)).normalized()
		var p2: Vector3 = place(d2, gr)
		if p2.z == p.z:
			var moved: float = Vector2(p2.x - p.x, p2.y - p.y).length() / 60.0
			worst = maxf(worst, absf(moved - 1.0))
		var p3: Vector3 = place((d + t * (1.0 / gr)).normalized(), gr)
		if p3.z == p.z and Vector2(p3.x - p.x, p3.y - p.y).length() > 1.5:
			steady = false   # a 1-unit step moves the chart by at most 1.5: no jump inside a face
		if absf(p.x) > PI / 4.0 * gr + 0.5 or absf(p.y) > PI / 4.0 * gr + 0.5:
			faces_cut = false
		steady = steady and place(d, gr) == p
	var src: String = FileAccess.get_file_as_string("res://render/shaders/ground_marks.gdshaderinc")
	var a0: int = src.find("vec3 gm_place(vec3 d)")
	var body: String = src.substr(a0, src.find("\n}\n", a0) - a0)
	var reads_cam: bool = false
	for w in ["VIEW", "CAMERA", "INV_", "pv", "hd", "sd", "cb_now", "TIME", "strip_x", "v_px", "v_pv"]:
		if body.find(w) >= 0:
			reads_cam = true
	_ok(a0 >= 0 and worst <= CHART_SPREAD and faces_cut and steady and not reads_cam, "chart: a 60-unit step is 60 within %.0f%% (at most %.0f%%, an equal-angle cube's own spread, most at a face's corners), the face's edge cuts, one place one cell, no jump, no camera read (%s)" % [worst * 100.0, CHART_SPREAD * 100.0, str(not reads_cam)])
	# 8. crater bands: Art's table, the layers' rule, the node byte
	var cb_tex: Image = RenderCraterBands.texture().get_image()
	var cb_tb: Dictionary = RenderCraterBands.data().get("tones", {})
	var cb_bad: Array = []
	for nm in cb_tb:
		var ids: Array = [RenderBiomeLook.CITY, RenderBiomeLook.VILLAGE] if nm == "paved" else [RenderBiomeLook.id_of(String(nm))]
		for id in ids:
			if nm != "paved" and RenderBiomeLook.name_of(id) != String(nm):
				cb_bad.append("%s: no palette column" % nm)
				continue
			for j in range(4):
				var want: Color = Color(String(cb_tb[nm][j]))
				var got: Color = cb_tex.get_pixel(j, id)
				if absf(got.r - want.r) + absf(got.g - want.g) + absf(got.b - want.b) > 1.0e-4:
					cb_bad.append("%s %d" % [nm, j])
	var bm: Color = cb_tex.get_pixel(4, RenderBiomeLook.id_of("mountains"))
	var bp: Color = cb_tex.get_pixel(4, RenderBiomeLook.id_of("plains"))
	_ok(cb_bad.is_empty() and cb_tb.size() == 15 and bm.r == 24.0 and bm.g == 48.0 and bp.r == 24.0 and bp.g == 90.0, "crater bands: Art's four tones for the table's %d rows (the paved for the city and the village) in their palette columns, plains' bands 24 and 90, mountains' 24 and 48 (%s)" % [cb_tb.size(), str(cb_bad)])
	var pl: int = RenderBiomeLook.id_of("plains")
	var mo: int = RenderBiomeLook.id_of("mountains")
	var lay: Array = [RenderCraterBands.band_at(pl, 7.0, 30.0), RenderCraterBands.band_at(pl, 20.0, 30.0), RenderCraterBands.band_at(pl, 60.0, 30.0), RenderCraterBands.band_at(pl, 120.0, 30.0), RenderCraterBands.band_at(pl, 120.0, 90.0), RenderCraterBands.band_at(mo, 20.0, 30.0), RenderCraterBands.band_at(mo, 60.0, 30.0), RenderCraterBands.band_at(pl, 88.0, 30.0, 6.0)]
	_ok(lay == [-1, 0, 1, 2, 3, 0, 2, 1], "crater bands: 7 under is the ground, 20 topsoil, 60 subsoil, 120 rock A at 30 high and B at 90; mountains' 20 topsoil and 60 rock; an edge stepped up 6 keeps 88 in the subsoil (%s)" % str(lay))
	var rt: Array = []
	var bands_on: bool = RenderCraterBands.on
	RenderCraterBands.on = false   # (with RenderSlideHeap on as well the byte also tells loose earth from rubble: row 9)
	for pair in [[150.0, 0.0], [0.0, 40.0], [300.0, 12.0], [5.0, 1.5], [0.0, 0.0], [900.0, 0.0], [0.0, 900.0]]:
		var a: int = RenderTileField._mark_byte(pair[0], pair[1])
		var rub: float = (255.0 - a) * RenderTileField.RUB_STEP if a >= 128 else 0.0
		var dg: float = (128.0 - a) * RenderTileField.DUG_STEP if a < 128 else 0.0
		rt.append([a, rub, dg])
	RenderCraterBands.on = bands_on
	var held_on: Array = [RenderCraterBands.on, RenderSlideHeap.on]
	_heaps()
	_ridge()
	RenderCraterBands.on = held_on[0]
	RenderSlideHeap.on = held_on[1]
	var rt_ok: bool = absf(rt[0][1] - 150.0) <= 1.5 and rt[0][2] == 0.0 and absf(rt[1][2] - 40.0) <= 2.0 and rt[1][1] == 0.0 and absf(rt[2][2] - 12.0) <= 2.0 and rt[2][1] == 0.0
	rt_ok = rt_ok and absf(rt[3][1] - 5.0) <= 1.5 and rt[3][2] == 0.0 and rt[4][0] == 255 and rt[5][0] == 128 and rt[6][0] == 0
	_ok(rt_ok, "crater bands: a node's fourth byte reads back 150 of rubble, 40 dug, dug over rubble where both, under half a step dug as rubble, 255 for nothing, and both ends held (%s)" % str(rt))
	print("GROUND MARKS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## 9.
func _heaps() -> void:
	var S: SimState = main.host.S
	var tf: RenderTileField = main.pane._tiles.field
	var records: bool = WorldCraters.globeHeapRecords()
	WorldCraters.setHeapRecords(true)
	var b = null
	for o in S.buildings:   # the nearest to the line with nothing marked round it
		if o.alive and 3 * o.idx + 2 < S.bDir.size() and WorldStore.heightDelta(S, S.bDir[3 * o.idx], S.bDir[3 * o.idx + 1], S.bDir[3 * o.idx + 2]) == 0.0 and (b == null or absf(o.z) < absf(b.z)):
			b = o
	var n0: int = S.storeN
	var made: bool = b != null and WorldStructures._heapRecord(S, b) > 0.0 and S.storeN == n0 + 1
	var hb: int = n0 * WorldStore.STRIDE
	made = made and WorldCrater.slideHeap(S, SimWrap.wrap(b.x + 0.8 * (float(S.store[hb + 4]) + 150.0)), 1.0, 150.0, 60.0, 0.0) and S.storeN == n0 + 2
	var said: Array = []
	var good: bool = made
	for on in ([true, false] if made else []):
		RenderCraterBands.on = true
		RenderSlideHeap.on = on
		var count: Array = [0, 0, 0]   # points under the building's alone and under the body's alone, and those whose byte is wrong
		for h in range(2):
			var o: int = (n0 + h) * WorldStore.STRIDE
			var other: int = (n0 + 1 - h) * WorldStore.STRIDE
			var c := Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3])
			var k: int = RenderTileField.key_at(c, 4)
			tf._start(k)
			for q in range(RenderTileField.TEX * RenderTileField.TEX):
				var a: int = q % RenderTileField.TEX - 1
				var e: int = q / RenderTileField.TEX - 1
				var d: Vector3 = tf._point_dir(k, a, e)
				if (d - c).length() * tf.R > 0.6 * float(S.store[o + 4]) or (d - Vector3(S.store[other + 1], S.store[other + 2], S.store[other + 3])).length() * tf.R < float(S.store[other + 4]):
					continue
				var node: Array = tf._field_node(k & 7, RenderTileField.level_n(4), (k >> 6) & 511, (k >> 15) & 511, a, e)
				var byte: int = RenderTileField._mark_byte(float(node[3]), float(node[4]))
				var steps: int = clampi(int(WorldStore.rubbleAt(S, d.x, d.y, d.z) / RenderTileField.RUB_STEP + 0.5), 0, 63 if on else 127)
				count[h] += 1
				count[2] += 1 if absi(byte - (255 - steps - (64 if on and h == 1 else 0))) > (1 if on else 0) or steps == 0 else 0
			tf._job_key = -1
		good = good and count[0] > 8 and count[1] > 8 and count[2] == 0
		said.append("the switch %s: %d points under the building's heap, %d under the body's, %d wrong" % ["on" if on else "off", count[0], count[1], count[2]])
	WorldCraters.setHeapRecords(records)
	_ok(good, "heaps: a fallen building's and a stopped body's side by side: %s" % ("; ".join(said) if made else "not made"))


## 10.
func _ridge() -> void:
	var S: SimState = main.host.S
	var tf: RenderTileField = main.pane._tiles.field
	var records: bool = WorldCraters.globeHeapRecords()
	WorldCraters.setHeapRecords(true)
	RenderCraterBands.on = true
	RenderSlideHeap.on = true
	var hw: float = 140.0
	var c = null   # a place on the line with fine ground beside it that nothing has marked, for the heap's middle
	var x: float = 0.0
	for q in range(400):
		x = SimWrap.wrap(S.fighters[0].x + (1.0 if q % 2 == 0 else -1.0) * 64.0 * (q / 2))
		var d0: Vector3 = tf.dir_at(x, 0.0, S.frame)
		if tf._layer.has(RenderTileField.key_at(d0, 3)) and tf.height_at(d0) > 40.0 and WorldStore.heightDelta(S, d0.x, d0.y, d0.z) == 0.0 and WorldStore.rubbleAt(S, d0.x, d0.y, d0.z) == 0.0:
			c = d0
			break
	var said: String = "no place for it"
	var good: bool = false
	if c != null:
		var n0: int = S.storeN
		for k in range(3):   # the end of a trench, narrowing to where he stopped, 140 short of the heap's middle
			var ends: Array = []
			for by in [-365.0 + 75.0 * k, -290.0 + 75.0 * k]:
				var e: Vector3 = tf.dir_at(SimWrap.wrap(x + by), 0.0, S.frame)
				ends.append([e.x, e.y, e.z])
			WorldStore.addTrench(S, ends[0], ends[1], 60.0 - 20.0 * k, hw * (1.0 - 0.3 * k), S.T, -1)
		var cd: Vector3 = c
		WorldStore.addHeap(S, [cd.x, cd.y, cd.z], 140.0, 60.0, S.T, -1)
		var list: Array = RenderSlideHeap.of(S, tf.R)
		var b: RenderSlideHeap.Heap = list[-1] if not list.is_empty() else null
		if b != null and S.storeN == n0 + 4:
			var line: float = 0.0
			for k in range(-14, 15):
				var d: Vector3 = tf.dir_at(SimWrap.wrap(x + 10.0 * k), 0.0, S.frame)
				line = maxf(line, absf(-RenderSlideHeap.at(list, d, WorldStore.rubbleAt(S, d.x, d.y, d.z), tf.R) - WorldStore.rubbleAt(S, d.x, d.y, d.z)))
			var side: float = INF
			for w in [-1.0, 1.0]:
				var most: float = 0.0
				for k in range(-20, 21):
					var d: Vector3 = (b.at + (b.across * w * b.wide + b.fore * 10.0 * k) / tf.R).normalized()
					most = maxf(most, RenderSlideHeap.height(b, d, tf.R))
				side = minf(side, most)
			# a draft there: what lies on its own ground, less its grooves, is the ridge at its own points
			var k4: int = RenderTileField.key_at((b.at + b.across * 0.6 * b.wide / tf.R).normalized(), 4)
			var off: float = INF
			var high: int = 0
			if tf._draft(k4) or tf._drafts.has(k4):
				off = 0.0
				var slot: int = tf._layer[k4]
				for q in range(RenderTileField.TEX * RenderTileField.TEX):
					var d: Vector3 = tf._point_dir(k4, q % RenderTileField.TEX - 1, q / RenderTileField.TEX - 1)
					var want: float = maxf(0.0, -RenderSlideHeap.at(list, d, WorldStore.rubbleAt(S, d.x, d.y, d.z), tf.R))
					var g: float = tf._gs[slot][q] if not tf._gs[slot].is_empty() else 0.0
					off = maxf(off, absf(tf._hs[slot][q] - g - tf._drafts[k4][q] - want))
					high += 1 if want > 8.0 else 0
			good = absf(b.wide - hw) < 1.0 and line < 0.5 and side > 30.0 and off < 0.05 and high > 30
			said = "the trench's half width read as %.0f of %.0f; %.2f off World's own along the line; %.0f high of 60 at the trench's edge; on a draft %d points of it, %.3f off at most" % [b.wide, hw, line, side, high, off]
	WorldCraters.setHeapRecords(records)
	_ok(good, "a stopped body's heap across his trench: %s" % said)


## The store's hash over its first n records, folded as WorldStore folds them.
func _hash_upto(S: SimState, n: int) -> int:
	var h: int = 0
	for k in range(n):
		h = WorldStore._fold(h, Array(S.store.slice(k * WorldStore.STRIDE, (k + 1) * WorldStore.STRIDE)))
	return h
