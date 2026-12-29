extends SceneTree
## A crater's set and the copies in it (RenderTileField._draft, _draft_keep; docs/rendering/pending/copies-keep/README.md). The grooves in a copy were all cut again for a crater, 12 of the 22 and 28 frames two craters of a match took to
## be shown; and a heap the wider tile has no note of (over a groove, or under 1.5 units high) had the whole copy taken from the wider one again, up to 16.7 units off at the hand-over.
##   0. the stage: copies in the picture with trenches and a burn in them, and bowls that take grooves in their own frame;
##   1. a crater falls on them: no groove is cut again;
##   2. the ground, how deep it says it was dug and its grooves are what cutting them all again gives;
##   3. a heap over the trenches, then a crater beside it: no copy is copied again;
##   4. a kept copy works out the crater's floor only where it reaches, and its ground is to the last figure what working it out at every point gives.
##
##   godot --headless --path . --script res://render/tools/copies_set_check.gd [-- --asbefore | --onemissing]   (rows 1 and 3 must fail; one of the points it reaches left out: row 4 must)

const WIDE: float = 240.0   # units: how far round the place copies are looked for, as in copies_keep_check
## A depth's note is kept in whole DUG_STEPs and up to three DUG_FINE either way, so the values it can have lie DUG_FINE apart, and where two whole steps meet a little more. Two ways of getting at one depth may end on neighbours.
const NOTE_STEP: float = maxf(RenderTileField.DUG_FINE, RenderTileField.DUG_STEP - 6.0 * RenderTileField.DUG_FINE)
const NOTE_OFF: float = maxf(0.5 * RenderTileField.DUG_FINE, 0.5 * RenderTileField.DUG_STEP - 3.0 * RenderTileField.DUG_FINE)   # ... and so far off is one written once, from the depth itself
const SAME: float = 0.05    # ... what two ways of adding up the same numbers may be apart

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


func _copies(d: Vector3) -> Array:
	var out: Array = []
	for k in fd._drafts:
		var L: int = (int(k) >> 3) & 7
		var n: int = RenderTileField.level_n(L)
		var c: Vector3 = RenderTileGround._center(int(k) & 7, n, (int(k) >> 6) & 511, int(k) >> 15)
		if (c - d).length() * fd.R < WIDE + 0.5 * RenderTileField.edge() / float(n) and fd._looked_at(int(k)):
			out.append(int(k))
	return out


func _arr(d: Vector3) -> Array:
	return [d.x, d.y, d.z]


## The mark just dug at store place n0, until the tiles have it: frames.
func _shown() -> int:
	var at: int = int(S.storeN) - 1
	var frames: int = 0
	while frames < 400:
		_frame()
		frames += 1
		if frames > 1 and not fd._hide_all.has(at) and not fd._pending.has(at):
			break
	_settle()
	return frames


## A crater falls. [grooves cut again for it, frames till the tiles have it, key -> [its heights, its bytes, its grooves]]
func _blow(d: Vector3, keys: Array) -> Array:
	var cuts: int = fd.crater_cuts
	WorldStore.add(S, d.x, d.y, d.z, WIDE, 80.0, 0.0, 1.0, 0, 0, S.T, 0)
	var frames: int = _shown()
	var out: Dictionary = {}
	for k in keys:
		if fd._drafts.has(k):
			var lay: int = fd._layer[k]
			out[k] = [(fd._hs[lay] as PackedFloat32Array).duplicate(), (fd._cs[lay] as PackedByteArray).duplicate(), (fd._gs[lay] as PackedFloat32Array).duplicate()]
	return [fd.crater_cuts - cuts, frames, out]


func _run() -> void:
	await process_frame
	var again: bool = "--asbefore" in OS.get_cmdline_user_args()
	RenderTileField.steady_fill = true
	RenderTileField.take_now = true
	WorldTrench.setOn(true)
	WorldCraters.setCutOnly(true)
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": 4, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	S = main.host.S
	for t in range(40):
		main.host.film_in = [SimIntent.new(), SimIntent.new()]
		main.frame(1.0 / 60.0)
	tg = main.pane._tiles
	fd = tg.field
	_settle()
	var best: Vector3 = Vector3.ZERO
	for q in range(400):
		var d: Vector3 = _near(tg._pv, 90.0 * float(q % 20) - 900.0, 90.0 * float(q / 20) - 900.0)
		var k: int = RenderTileField.key_at(d, RenderTileField.LEVELS - 1)
		if fd._layer.has(k) and fd._looked_at(k) and range(8).all(func(a: int) -> bool: return _own(_near(d, 400.0 * cos(float(a) * PI / 4.0), 400.0 * sin(float(a) * PI / 4.0))) > 100.0):
			best = d
			break
	_ok(best != Vector3.ZERO, "0. the stage: dry ground in the picture, on the finest tiles")
	if best != Vector3.ZERO:
		for k in fd._layer.keys():
			if (int(k) >> 3) & 7 == RenderTileField.LEVELS - 1 and int(fd._layer[k]) < RenderTileField.POOL and fd._looked_at(int(k)) and (RenderTileGround._center(int(k) & 7, RenderTileField.level_n(RenderTileField.LEVELS - 1), (int(k) >> 6) & 511, int(k) >> 15) - best).length() * fd.R < 1500.0:
				fd._draft(int(k))
		_settle()
		for t in range(6):   # trenches side by side, a burn across them
			WorldStore.addTrench(S, _arr(_near(best, -300.0, 70.0 * float(t) - 175.0)), _arr(_near(best, 300.0, 70.0 * float(t) - 150.0)), 24.0, 40.0, S.T, 0)
		WorldStore.addScar(S, _arr(_near(best, -80.0, -300.0)), _arr(_near(best, 60.0, 300.0)), 14.0, 40.0, S.T, 0, 0.0)
		_settle()
		var keys: Array = _copies(best)
		var cut: int = 0
		for k in keys:
			var g: PackedFloat32Array = fd._gs[fd._layer[k]]
			for q in range(g.size()):
				cut += 1 if g[q] < -1.0 else 0
		_ok(keys.size() > 0 and cut > 50, "0. the stage: %d copies in the picture, %d of their points in a trench or the burn (over 50)" % [keys.size(), cut])
		var n0: int = S.storeN
		var h0: int = S.storeHash
		var store0: PackedFloat64Array = S.store.duplicate()
		_ok(WorldTrench.cutsFromFloor(), "0. the stage: a new bowl takes the grooves under it in its own frame")
		var got: Array = []
		RenderTileField.grooves_keep = true
		RenderTileField.copies_keep = false
		for old in [again, true]:
			RenderTileField.keep_as_before = old
			got.append(_blow(best, keys))
			S.store = store0.duplicate()
			S.storeN = n0
			S.storeHash = h0
			_settle()
		_ok(int(got[0][0]) == 0 and int(got[1][0]) > 0, "1. a crater falls: %d grooves cut again in the copies (0), %d the old way (more than 0). Told, not judged: the tiles have it after %d frames, %d the old way" % [got[0][0], got[1][0], got[0][1], got[1][1]])
		var off: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
		var both: int = 0
		for k in keys:
			if not (got[0][2] as Dictionary).has(k) or not (got[1][2] as Dictionary).has(k):
				continue
			both += 1
			var a: Array = got[0][2][k]
			var b: Array = got[1][2][k]
			for q in range(RenderTileField.TEX * RenderTileField.TEX):
				off[0] = maxf(off[0], absf(a[0][q] - b[0][q]))
				off[1] = maxf(off[1], absf(RenderTileField.dug_of(a[1], q) - RenderTileField.dug_of(b[1], q)))
				off[2] = maxf(off[2], absf((a[2][q] if a[2].size() > q else 0.0) - (b[2][q] if b[2].size() > q else 0.0)))
				for w in range(2):   # each way's note against the groove it has there itself
					var own: PackedFloat32Array = [a, b][w][2]
					off[3 + w] = maxf(off[3 + w], absf(RenderTileField.dug_of([a, b][w][1], q) + (own[q] if own.size() > q else 0.0)))
		_ok(both == keys.size() and off[0] <= SAME and off[1] <= NOTE_STEP + 0.001 and off[3] <= NOTE_OFF + 0.001 and off[2] <= SAME, "2. the same ground both ways, in %d of %d copies: %.4f units apart at most in height, %.4f in its grooves (%.2f may be), %.4f between the notes of how deep it was dug (%.4f, one step of how they're kept); a note against its own groove %.4f at most (%.4f), cut again %.4f" % [both, keys.size(), off[0], off[2], SAME, off[1], NOTE_STEP, off[3], NOTE_OFF, off[4]])
		RenderTileField.copies_keep = true
		RenderTileField.keep_as_before = again
		var kept: int = fd.copies_kept
		var anew: int = fd.copies_again
		WorldStore.addHeap(S, _arr(best), 200.0, 60.0, S.T, 0)
		_shown()
		var by: Vector3 = _near(best, 0.7 * WIDE, 0.2 * WIDE)
		WorldStore.add(S, by.x, by.y, by.z, WIDE, 80.0, 0.0, 1.0, 0, 0, S.T, 0)
		_shown()
		_ok(fd.copies_kept - kept > 1 and fd.copies_again == anew, "3. a heap over the trenches, then a crater beside it: %d times a copy kept its ground (over 1), %d times it was copied again (0)" % [fd.copies_kept - kept, fd.copies_again - anew])
		RenderTileField.keep_as_before = false
		var way: Array = []
		for mode in [2 if "--onemissing" in OS.get_cmdline_user_args() else 0, 1]:
			S.store = store0.duplicate()
			S.storeN = n0
			S.storeHash = h0
			_settle()
			RenderTileField.keep_floor = mode
			var p0: int = fd.floor_points
			var k0: int = fd.copies_kept
			var b0: Array = _blow(best, keys)
			way.append([b0[2], fd.floor_points - p0, fd.copies_kept - k0, b0[1]])
		RenderTileField.keep_floor = 0
		var apart: float = 0.0
		var same_n: int = 0
		for k in keys:
			if (way[0][0] as Dictionary).has(k) and (way[1][0] as Dictionary).has(k):
				same_n += 1
				for q in range(RenderTileField.TEX * RenderTileField.TEX):
					apart = maxf(apart, absf(way[0][0][k][0][q] - way[1][0][k][0][q]))
					apart = maxf(apart, absf(RenderTileField.dug_of(way[0][0][k][1], q) - RenderTileField.dug_of(way[1][0][k][1], q)))
		_ok(same_n == keys.size() and way[0][2] > 0 and way[0][2] == way[1][2] and way[0][1] > 0 and way[0][1] < way[1][1] and apart == 0.0, "4. the floor only where the crater reaches: %d points against %d, in %d copies kept against %d; their ground %.6f units apart at most (0), %d of %d copies looked at. Told, not judged: %d frames against %d" % [way[0][1], way[1][1], way[0][2], way[1][2], apart, same_n, keys.size(), way[0][3], way[1][3]])
	print("COPIES SET: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
