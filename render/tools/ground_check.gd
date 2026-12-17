extends SceneTree
## Ground check: the drawn ground against the sim's (render/core/ground_field.gd). It runs real matches through the
## full scene, one tick per frame, and every CHECK_EVERY ticks checks:
## 1. data: the rows the GPU holds are the sim's bytes: S.base, S.deform, S.scorch and S.water, bit for bit;
## 2. slice: the band's fighter-plane row reads S.deform directly, so the ground drawn there is base + deform exactly;
##    the bowl formula that draws every other row, evaluated at z = 0, is within SLICE_TOL of it, so the rows beside
##    the fighter plane join it without a step;
## 3. rebuild: a fresh GroundField rebuilt from state alone (as for a replay seek or a snapshot restore) holds the same
##    crater lists, residual and crater data as the one the renderer kept up to date frame by frame.
## 4. span: both materials that draw the ground (terrain and water) hold RenderLook.FORE_SPAN, the columns either side
##    over which the foreground rule reads the fighter plane's lowest ground; and RenderLook.FORE_FAR and the ground
##    mesh's stride depths (RenderLook.STRIDES), by which it gives way to the plane's lowest ground in view near the
##    lens. The pane's reading of that lowest ground is set, is what the materials hold, is no higher than the plane's
##    highest ground within three times its reach (it eases), and its top (with water) is no lower than its ground.
## 5. clock: both materials that draw the ground (terrain and water) hold this tick's match time, so a new crater opens
##    by its age in both, and RenderLook.CRATER_OPEN_S, the time it takes.
## Then, on a staged state, a crater on the wrap seam (x = 0) must be mirror-symmetric across it at every depth.
## And rubble heaps in depth (Orb's ridges, 2026-12-14; docs/world/ridges.md), on a staged state with a fallen building of
## each row: a heap's depth range is the footprint of the fallen buildings that leave one (rows up to
## WorldStructures.RUBBLE_ROW_MAX), never a deeper row's and never stretched to the plane; at every depth row the drawn heap
## is no taller than the plane's, no steeper in depth than WorldStructures.RUBBLE_SLOPE, and gone past its mounds (no
## ridge); its share on the plane is exactly 1; and both ground materials hold RenderLook.RUBBLE_FALL.
## Also checks the mesh: every column has exactly one top-grid vertex on z = 0, flagged exact.
##   godot --headless --path . --script res://render/tools/ground_check.gd [-- --seeds=4,12345,7 --ticks=5400]

const CHECK_EVERY := 120
const SLICE_TOL := 0.01

var seeds: Array = [4, 12345, 7]
var max_ticks: int = 5400
var main: Node
var fails: Array = []
var checks: int = 0
var worst_slice: float = 0.0
var craters_seen: int = 0
var furrows_seen: int = 0
var wet_max: int = 0
var burnt_max: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(s): return int(s))
		elif a.begins_with("--ticks="):
			max_ticks = int(a.substr(8))
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	main.strip_ground = true   # the old strip ground: this check's rules are the strip world's (A-RENDER-01's classing run)
	vpn.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_check_mesh()
	for seed in seeds:
		main.start_match(seed, {"p1": true, "p2": true}, main._match_setup(seed).merged({"horde": false}))   # a duel: a setup that names no "horde" plays a Pile-On in Orb's state
		var S: SimState = main.host.S
		while main.host.ticks < max_ticks and not (S.game.ko != null and S.game.koT > 3.0):
			main.frame(1.0 / 60.0)
			if main.host.ticks % CHECK_EVERY == 0:
				_check(S, "seed %d tick %d" % [seed, main.host.ticks])
		_check(S, "seed %d end (tick %d)" % [seed, main.host.ticks])
		craters_seen += S.craters.size()
		for c in S.craters:
			if c.skid != 0.0:
				furrows_seen += 1
	_check_seam()
	_check_heaps()
	print("Ground check  %d checks over seeds %s" % [checks, seeds])
	print("craters %d (furrows %d), most wet columns %d, most burnt columns %d" % [craters_seen, furrows_seen, wet_max, burnt_max])
	print("slice: fighter-plane row = S.deform bit for bit; bowl formula at z = 0 within %.6f (limit %.2f)" % [worst_slice, SLICE_TOL])
	print("full rebuilds during play: %d (a new match each)" % main.planet.ground.full_rebuilds)
	if fails.is_empty():
		print("\nground check passed")
	else:
		for f in fails.slice(0, 20):
			print("FAIL  " + f)
		print("\nground check FAILED (%d)" % fails.size())
	quit(0 if fails.is_empty() else 1)


## Every column of the planet has exactly one exact-row (fighter-plane) vertex in each near-tier chunk that covers it,
## and every column is covered.
func _check_mesh() -> void:
	var covered: Dictionary = {}
	var meshes: Array = main.planet.terrain_meshes()
	for mi in range(main.planet.near_chunks()):
		var arr: Array = meshes[mi].surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
		var per_col: Dictionary = {}
		for k in range(v.size()):
			if uv2[k].x > 0.5 and uv2[k].y > 0.5 and uv2[k].y < 1.5:
				if v[k].z != 0.0 or uv[k].y < 0.5:
					fails.append("mesh: an exact-row vertex at z %.1f (follows height %s)" % [v[k].z, uv[k].y > 0.5])
				per_col[int(uv[k].x)] = per_col.get(int(uv[k].x), 0) + 1
		for c in per_col:
			covered[c] = true
			if per_col[c] != 1:
				fails.append("mesh: chunk %d column %d has %d exact-row vertices" % [mi, c, per_col[c]])
	for i in range(SimConst.NC + 1):
		if not covered.has(i):
			fails.append("mesh: column %d has no exact-row vertex" % i)
			break


func _check(S: SimState, label: String) -> void:
	checks += 1
	var gfld: GroundField = main.planet.ground
	for r in [[GroundField.ROW_BASE, S.base, "base"], [GroundField.ROW_DEFORM, S.deform, "deform"], [GroundField.ROW_SCORCH, S.scorch, "scorch"], [GroundField.ROW_WATER, S.water, "water"]]:
		if gfld.row_bytes(r[0]) != r[1].to_byte_array():
			fails.append("%s: the GPU's %s row differs from the sim's" % [label, r[2]])
	for i in range(SimConst.NC):
		var d: float = absf(gfld.offset_at(S, i, float(i) * SimConst.COL, 0.0) - S.deform[i])
		worst_slice = maxf(worst_slice, d)
		if d > SLICE_TOL:
			fails.append("%s: column %d, the bowl formula at z = 0 is %.4f off deform" % [label, i, d])
			break
	var fresh := GroundField.new()
	fresh.tile_field = gfld.tile_field   # as the kept one: on the tile ground a crater the store holds is held in both
	fresh.rebuild(S)
	if fresh.lists != gfld.lists or fresh.g != gfld.g or fresh.cdata != gfld.cdata:
		fails.append("%s: a rebuild from state differs from the kept-up-to-date field (lists %s, residual %s, craters %s)" % [label, fresh.lists == gfld.lists, fresh.g == gfld.g, fresh.cdata == gfld.cdata])
	var strides := Vector3(RenderLook.STRIDES[0][0], RenderLook.STRIDES[1][0], RenderLook.STRIDES[2][0])
	var pw: PaneWorld = main.pane
	for m in [main.planet._terrain_mat, main.planet._water_mat]:
		if float(m.get_shader_parameter("fore_span")) != float(RenderLook.FORE_SPAN):
			fails.append("%s: a ground material's foreground span is %s, not RenderLook.FORE_SPAN" % [label, str(m.get_shader_parameter("fore_span"))])
			break
		if Vector2(m.get_shader_parameter("fore_far")) != RenderLook.FORE_FAR or Vector3(m.get_shader_parameter("fore_strides")) != strides:
			fails.append("%s: a ground material's FORE_FAR or stride depths are not RenderLook's" % label)
			break
		if Vector2(m.get_shader_parameter("fore_low")) != pw.fore_low:
			fails.append("%s: a ground material's lowest ground in view is not the pane's (%s, %s)" % [label, str(m.get_shader_parameter("fore_low")), str(pw.fore_low)])
			break
	var reach: float = 3.0 * RenderLook.FORE_LOW_REACH * pw.cam_rig.half_width(main.get_viewport().get_visible_rect().size.x)
	var hi: float = -INF
	for c in range(int(floor((pw.view_cam_x - reach) / SimConst.COL)), int(ceil((pw.view_cam_x + reach) / SimConst.COL)) + 1):
		var i: int = posmod(c, SimConst.NC)
		hi = maxf(hi, S.base[i] + S.deform[i])
	if is_nan(pw.fore_low.x) or pw.fore_low.x > hi + 0.01 or pw.fore_low.y < pw.fore_low.x - 0.001:
		fails.append("%s: the pane's lowest ground in view (%s) is unset, above the plane's highest ground there (%.1f), or its top is lower than its ground" % [label, str(pw.fore_low), hi])
	for m in [main.planet._terrain_mat, main.planet._water_mat]:
		if float(m.get_shader_parameter("crater_now")) != S.T or float(m.get_shader_parameter("crater_open_s")) != RenderLook.CRATER_OPEN_S:
			fails.append("%s: a ground material's crater clock (%s against %.3f) or opening time is not the game's" % [label, str(m.get_shader_parameter("crater_now")), S.T])
			break
	var wet: int = 0
	var burnt: int = 0
	for i in range(SimConst.NC):
		if S.water[i] >= 0.5 and S.base[i] >= -30.0:
			wet += 1
		if S.scorch[i] > 0.0:
			burnt += 1
	wet_max = maxi(wet_max, wet)
	burnt_max = maxi(burnt_max, burnt)


## A crater dug exactly on the seam must read the same on both sides of it, at every depth of the band.
func _check_seam() -> void:
	main.start_match(3, {"p1": true, "p2": true}, main._match_setup(3).merged({"horde": false}))
	var S: SimState = main.host.S
	WorldCrater.dig(S, 0.0, 12.0, null, "impact", 0.0, 1.0)
	S.out.fx.clear()
	var gfld := GroundField.new()
	gfld.rebuild(S)
	var worst: float = 0.0
	for z in PlanetView.ground_rows().filter(func(q): return q >= RenderLook.Z_TERRAIN_BACK):
		if z == 0.0:
			continue
		for d in [1.0, 5.0, 15.0, 25.0, 40.0].map(func(n): return n * SimConst.COL):   # whole columns, so base cancels
			var a: float = gfld.ground_at(S, SimConst.W - d, z) - S.base[int((SimConst.W - d) / SimConst.COL)]
			var b: float = gfld.ground_at(S, d, z) - S.base[int(d / SimConst.COL)]
			worst = maxf(worst, absf(a - b))
	print("seam crater: largest left/right difference in the bowl across the seam %.6f units" % worst)
	if worst > 0.01:
		fails.append("seam: a crater on x = 0 is %.4f asymmetric across the seam" % worst)


## Rubble heaps in depth: a fallen row-1 building that leaves its heap, with a fallen deeper building over the same columns
## that leaves none, on a staged state. Its range is its own footprint; the deeper building stretches nothing; at every
## depth the heap is no taller than on the plane, no steeper than the sim's heap slope, and gone past its two mounds.
func _check_heaps() -> void:
	main.start_match(3, {"p1": true, "p2": true}, main._match_setup(3).merged({"horde": false}))
	var S: SimState = main.host.S
	# a row-1 building with no other building of a heap-leaving row over its heap's columns, and a deeper one over them
	# (a standing building of any row pins its columns, WorldStructures.pinned, so every one over them comes down first)
	var b1 = null
	var b2 = null
	var over: Array = []
	for a in S.buildings:
		if not a.alive or a.row > WorldStructures.RUBBLE_ROW_MAX or a.row < 1.0:
			continue
		over.clear()
		var near_row: bool = false
		var deep = null
		for o in S.buildings:
			if o == a or not o.alive or absf(SimWrap.sdx(a.x, o.x)) > WorldStructures.RUBBLE_SPILL * a.w + 0.5 * o.w + 3.0 * SimConst.COL:
				continue
			if o.row <= WorldStructures.RUBBLE_ROW_MAX:
				near_row = true
				break
			over.append(o)
			if deep == null and absf(SimWrap.sdx(a.x, o.x)) < 0.5 * a.w:
				deep = o
		if not near_row and deep != null:
			b1 = a
			b2 = deep
			break
	if b1 == null:
		fails.append("heaps: no row-1 building with a deeper one behind it and no other near one to stage on seed 3")
		return
	for o in over:
		o.alive = false
	b1.alive = false
	WorldStructures._heapRow(S, b1, false)
	S.out.fx.clear()
	var gfld := GroundField.new()
	gfld.rebuild(S)
	var lo1: float = b1.z - b1.d * 0.5
	var hi1: float = b1.z + b1.d * 0.5
	var cols: int = 0
	var bad_range: int = 0
	var worst_tall: float = 0.0
	var worst_slope: float = 0.0
	var worst_past: float = 0.0
	var plane_off: int = 0
	var worst_full: float = 0.0   # the depth over which a column's heap keeps 90% of its height, over what two mounds allow
	var tallest: float = 0.0
	var step: float = 4.0
	for i in range(SimConst.NC):
		var r: float = S.rubble[i]
		if r <= 0.0:
			continue
		cols += 1
		tallest = maxf(tallest, r)
		var lo: float = gfld.rub_lo[i]
		var hi: float = gfld.rub_hi[i]
		if absf(lo - lo1) > 0.01 or absf(hi - hi1) > 0.01:   # (the rows are 32-bit)
			bad_range += 1
		if GroundField.heap(0.0, r, lo, hi) != 1.0:
			plane_off += 1
		var fall: float = maxf(RenderLook.RUBBLE_FALL.x * r, RenderLook.RUBBLE_FALL.y)
		var reach: float = maxf(hi - lo, fall)
		var full: float = 0.0
		var prev: float = r * GroundField.heap(-1500.0, r, lo, hi)
		var z: float = -1500.0 + step
		while z <= 1500.0:
			var h: float = r * GroundField.heap(z, r, lo, hi)
			worst_tall = maxf(worst_tall, h - r)
			worst_slope = maxf(worst_slope, absf(h - prev) / step)
			if absf(z) >= fall and absf(z - 0.5 * (lo + hi)) >= reach:
				worst_past = maxf(worst_past, h)
			if h >= 0.9 * r:
				full += step
			prev = h
			z += step
		# a mound (1 - u^2)^2 keeps 90% of its height over 0.453 of its spread (each side's u <= 0.2265): a strip keeps it all the way
		worst_full = maxf(worst_full, full / (0.46 * (reach + fall) + 2.0 * step))
	print("heaps: row-1 building %d (z %.0f, d %.0f) with row-%d building %d behind it (%d deeper ones brought down): %d heap columns, tallest %.1f; ranges not its footprint %d, plane share not 1 %d; most over the plane's height %.4f, steepest in depth %.3f (limit %.2f), most past the mounds %.4f, longest full-height run %.2f of two mounds' (limit 1)" % [S.buildings.find(b1), b1.z, b1.d, int(b2.row), S.buildings.find(b2), over.size(), cols, tallest, bad_range, plane_off, worst_tall, worst_slope, WorldStructures.RUBBLE_SLOPE, worst_past, worst_full])
	if cols == 0:
		fails.append("heaps: the staged building left no heap")
	if bad_range > 0:
		fails.append("heaps: %d heap columns' depth range is not the row-1 footprint [%.0f, %.0f] (stretched to the plane, or by the deeper building)" % [bad_range, lo1, hi1])
	if plane_off > 0:
		fails.append("heaps: %d columns' heap share on the plane is not exactly 1" % plane_off)
	if worst_tall > 0.0 or worst_slope > WorldStructures.RUBBLE_SLOPE * 1.02 or worst_past > 0.0 or worst_full > 1.0:
		fails.append("heaps: drawn in depth, a heap rises %.4f over the plane's, climbs %.3f a unit (limit %.2f), stands %.4f past its mounds, or keeps its full height %.2f times as deep as two mounds would (a ridge)" % [worst_tall, worst_slope, WorldStructures.RUBBLE_SLOPE, worst_past, worst_full])
	for m in [main.planet._terrain_mat, main.planet._water_mat]:
		if Vector2(m.get_shader_parameter("rubble_fall")) != RenderLook.RUBBLE_FALL:
			fails.append("heaps: a ground material's rubble fall is %s, not RenderLook.RUBBLE_FALL" % str(m.get_shader_parameter("rubble_fall")))
			break
