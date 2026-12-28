extends SceneTree
## The same picture for less work in one frame (Rendering, 2026-12-27; docs/rendering/beam-frames.md). Headless. Three rows:
##   1. scars: with records that come, go (a rollback), change in place and belong to a new match, two views have the runs, cracks, beam craters and table a whole reading gives, bit for bit,
##      and between them read each new record once;
##   2. line: the sight line's rows are what looking at every point of every window gives, bit for bit;
##   3. names: the settings the tiles take from the strip's shaders are the list as it was asked for each time.
##   godot --headless --path . --script res://render/tools/beam_frames_check.gd [-- --as-was] [--planet=7] [--seed=12345]
## --as-was: every record again for each view, as until 2026-12-27: row 1 must fail.
## The times it prints are for reading, not for passing.

const STEPS: int = 400

var main: Node
var opt := {"planet": "7", "seed": "12345"}
var as_was: bool = false
var bad: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() > 1:
			opt[kv[0]] = kv[1]
		elif kv[0] == "as-was":
			as_was = true
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _row(ok: bool, text: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", text])
	bad += int(not ok)


## One made record, as WorldStore holds it: `kind`, a place near (lon, lat) and numbers in the ranges the sim writes.
func _record(rng: RandomNumberGenerator, at: Array, t: float) -> PackedFloat64Array:
	var r := PackedFloat64Array()
	r.resize(WorldStore.STRIDE)
	var kind: int = [WorldStore.KIND_SCORCH, WorldStore.KIND_SCORCH, WorldStore.KIND_SCORCH, WorldStore.KIND_CRACK, WorldStore.KIND_CRATER][rng.randi() % 5]
	var ow: int = rng.randi() % 3
	if rng.randf() < 0.06:
		at[ow] = Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
	var step: Vector3 = (at[ow] as Vector3).cross(Vector3(0.3, 0.8, 0.5)).normalized() * (30.0 * SimConst.WS / SimField.R)
	at[ow] = ((at[ow] as Vector3) + step).normalized()
	var q: Vector3 = at[ow]
	r[0] = kind
	r[1] = q.x
	r[2] = q.y
	r[3] = q.z
	if kind == WorldStore.KIND_CRACK:
		var b: Vector3 = (q + step * 20.0).normalized()
		r[4] = b.x
		r[5] = b.y
		r[6] = b.z
		r[7] = rng.randf()
		r[8] = rng.randf_range(5.0, 60.0)
		r[9] = t
	else:
		r[4] = rng.randf_range(80.0, 700.0)
		r[5] = rng.randf_range(10.0, 200.0)
		r[6] = rng.randf()
		r[7] = t if kind == WorldStore.KIND_SCORCH else rng.randf_range(1.0, 12.0)
		r[8] = float(ow) if kind == WorldStore.KIND_SCORCH else t
		r[10] = rng.randi() % 2 if kind == WorldStore.KIND_CRATER else 0
	return r


func _same(a: RenderGroundScars, b: RenderGroundScars) -> bool:
	return a.arcs == b.arcs and a.cracks == b.cracks and a.beam_craters == b.beam_craters and a.counts == b.counts and a.buf == b.buf


func _scars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var S := SimState.new()
	var views: Array = [RenderGroundScars.new(), RenderGroundScars.new()]
	var ref := RenderGroundScars.new()
	var at: Array = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var t: float = 0.0
	var apart: int = 0
	var came: int = 0
	var back: int = 0
	var changed: int = 0
	var fresh: int = 0
	var again: int = 0            # records a rollback, a change in place or a new match makes them read again
	var reads: int = 0
	var most: int = 0
	var us := [0, 0]
	var runs: Object = null
	for i in range(STEPS):
		t += rng.randf_range(0.02, 0.5)
		var n: int = int(S.storeN)
		var what: float = rng.randf()
		if what < 0.04 and n > 10:   # a rollback, and other records in their place
			n -= rng.randi_range(1, 8)
			back += 1
			again += n
		elif what < 0.07 and n > 10:   # a record deepened where it lies
			var k: int = rng.randi() % n
			S.store[k * WorldStore.STRIDE + 6] = rng.randf()
			changed += 1
			again += n
		elif what < 0.08:   # a new match
			S = SimState.new()
			n = 0
			fresh += 1
		var st: PackedFloat64Array = S.store.slice(0, n * WorldStore.STRIDE)
		for k in range(rng.randi_range(0, 4)):
			st.append_array(_record(rng, at, t))
			n += 1
			came += 1
		S.store = st
		S.storeN = n
		S.storeHash = hash(st)
		most = maxi(most, n)
		var cam: Vector3 = ((at[rng.randi() % 3] as Vector3) + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.05).normalized()
		RenderGroundScars.whole = as_was
		var t0: int = Time.get_ticks_usec()
		for v in views:
			v.update(S, cam, t)
		us[1] += Time.get_ticks_usec() - t0
		if not is_same(views[0]._runs, runs) or as_was:
			runs = views[0]._runs
			reads += runs.read
		else:
			reads += runs.read - int(runs.get_meta("had", 0))
		runs.set_meta("had", runs.read)
		RenderGroundScars.whole = true
		t0 = Time.get_ticks_usec()
		ref.update(S, cam, t)
		us[0] += Time.get_ticks_usec() - t0
		RenderGroundScars.whole = false
		for v in views:
			apart += int(not _same(v, ref))
	print("     two views' scars, a step: %.0f us with every record again for each, %.0f us now" % [2.0 * float(us[0]) / STEPS, float(us[1]) / STEPS])
	_row(apart == 0 and came > 500 and back > 5 and changed > 3 and fresh > 0 and most > 60 and reads <= came + again and is_same(views[0]._runs, views[1]._runs),
			"scars: %d records in %d steps (at most %d at once), %d rollbacks, %d changed in place, %d new matches: %d of %d views not as a whole reading; %d records read (%d new, %d again after a change)" % [
			came, STEPS, most, back, changed, fresh, apart, STEPS * 2, reads, came, again])


func _line() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var off: int = 0
	var seen: int = 0
	var us := [0, 0]
	for n in [64, 128, 17, 5]:
		for nr in range(1, 8):
			for go in range(6):
				var prof := PackedFloat32Array()
				for k in range(n):
					prof.append(rng.randf_range(-800.0, 2400.0) if go % 2 == 0 else 100.0 * floorf(rng.randf() * 4.0))
				var got := PackedFloat32Array()
				got.resize(n * nr)
				var want: PackedFloat32Array = got.duplicate()
				var t0: int = Time.get_ticks_usec()
				RenderTileGround.line_rows(prof, n, nr, got)
				us[1] += Time.get_ticks_usec() - t0
				t0 = Time.get_ticks_usec()
				for k in range(n):
					want[k] = prof[k]
				for r in range(1, nr):
					var w: int = 1 << (r - 1)
					for k in range(n):
						var lo: float = prof[k]
						for q in range(maxi(k - w, 0), mini(k + w, n - 1) + 1):
							lo = minf(lo, prof[q])
						want[r * n + k] = lo
				us[0] += Time.get_ticks_usec() - t0
				off += int(got != want)
				seen += 1
	print("     the line's rows: %.0f us a line looking at every point of every window, %.0f us now" % [float(us[0]) / seen, float(us[1]) / seen])
	_row(seen > 100 and off == 0, "line: %d lines of 5 to 128 points and 1 to 7 rows, %d not as every point of every window gives" % [seen, off])


func _names() -> void:
	var shaders: Array = [main.pane.planet._terrain_mat.shader, main.pane.planet._water_mat.shader]
	var off: int = 0
	var seen: int = 0
	var left: int = 0
	var us := [0, 0]
	for sh in shaders:
		var t0: int = Time.get_ticks_usec()
		var want: Array = []
		for u in sh.get_shader_uniform_list():
			if u.name in RenderTileGround.COPY_NOT:
				left += 1
			else:
				want.append(u.name)
		us[0] += Time.get_ticks_usec() - t0
		t0 = Time.get_ticks_usec()
		var got: Array = RenderTileGround.copy_names(sh)
		us[1] += Time.get_ticks_usec() - t0
		off += int(got != want)
		seen += want.size()
	print("     the names of the settings: %d us asked of the shaders, %d us now" % us)
	_row(seen > 40 and left > 0 and off == 0, "names: %d settings the tiles take and %d they don't, %d of %d shaders' lists not as asked for afresh" % [seen, left, off, shaders.size()])


func _run() -> void:
	await process_frame
	main.started = true
	main.start_match(int(opt.seed), {"p1": true, "p2": true}, {"horde": false, "intro": false, "planet": int(opt.planet), "touch": 3, "planetGen": 3, "planetSize": "medium"})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	for k in range(5):
		main.frame(1.0 / 60.0)
	_scars()
	_line()
	_names()
	print("BEAM FRAMES: %d check(s) failed" % bad)
	quit(1 if bad > 0 else 0)
