extends SceneTree
## A beam's burn is a groove the match digs in one tick. The tiles have it in the frame it comes, as they have a trench (RenderTileField._cuts_in), and nothing moves there after (Rendering, 2026-12-28;
## docs/rendering/pending/burns-now/README.md). World's trenches are on here whatever the data says, as in the game's own state: with them off the match lays a groove another way and burns wait as before.
## On dry ground with no mark on it, the ground's work held to the least slice play gives it (TILE_FILL_US, in counted work, so every machine reads the same) and with no more of it for what is near the camera, as on a
## machine with no room in its frame; and a great crater's tiles are in the making a way off when the burn comes, as in a fight. (Until 2026-12-28, evening, the burn had six times the slice to itself here and was there in a
## frame though it waited.)
## 1. one burn as wide and deep as a great beam's: the frames till every point of the tiles there is the match's ground to half a pixel, and in how many steps it got there. Six frames at most, one step.
## 2. three in one tick, crossing each other: each within six frames.
## 3. nothing moves there afterwards, however long the ground's work goes on.
## 4. taken back by a rollback, the ground is as it was in the first frame.
## 5. a newer bowl on a burn takes its share of it: once all is done the tiles are the match's ground.
##   godot --headless --path . --script res://render/tools/burn_ground_check.gd [-- --burnwaits]   (burns wait for a set of tiles, as until 2026-12-28: rows 1 and 4 must fail)

const WIDE: float = 330.0   # units: half a burn's width
const DEEP: float = 45.0
const FAR_CRATER: float = 1600.0
const BAR: int = 6          # frames, the EP's (28 December)
const LONG: int = 90        # frames looked at
const PX_AT: float = 2239.0 # the lens this many units off, a unit is a pixel at 1920x1200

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


func _bare(d: Vector3) -> bool:
	var p: PackedFloat64Array = WorldStore.parts(S, d.x, d.y, d.z)
	return p[0] == 0.0 and p[1] == 0.0


## The points of the finest two sizes of tile within a reach of the places: [tile, point].
func _points(at: Array, reach: float) -> Array:
	var out: Array = []
	for k in fd._layer:
		var L: int = (int(k) >> 3) & 7
		if L < RenderLook.TILE_GROOVE_LEVEL:
			continue
		var c: Vector3 = RenderTileField.node_dir(int(k) & 7, RenderTileField.level_n(L), (int(k) >> 6) & 511, (int(k) >> 15) & 511, RenderTileField.CELLS / 2, RenderTileField.CELLS / 2)
		if at.all(func(d: Vector3) -> bool: return (c - d).length() * fd.R > reach + RenderTileField.edge() / float(RenderTileField.level_n(L))):
			continue
		for b in range(1, 27):
			for a in range(1, 27):
				var p: Vector3 = fd._point_dir(int(k), a - 1, b - 1)
				if at.any(func(d: Vector3) -> bool: return (p - d).length() * fd.R <= reach):
					out.append([int(k), b * RenderTileField.TEX + a])
	return out


func _drawn(pts: Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for e in pts:
		out.append(float(fd._hs[int(fd._layer[e[0]])][e[1]]) if fd._layer.has(e[0]) else NAN)
	return out


## What the tiles should have: the ground they had with no mark on it, and what the match's marks dig there now, less the bowls (the vertex stage lays those).
func _match(pts: Array, clean: PackedFloat64Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for i in range(pts.size()):
		var e: Array = pts[i]
		var d: Vector3 = fd._point_dir(e[0], int(e[1]) % RenderTileField.TEX - 1, int(e[1]) / RenderTileField.TEX - 1)
		out.append(clean[i] + WorldStore.heightDelta(S, d.x, d.y, d.z) - WorldStore.bowlsAt(S, d.x, d.y, d.z))
	return out


static func _most(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var most: float = 0.0
	for i in range(a.size()):
		most = maxf(most, absf(a[i] - b[i]) if not (is_nan(a[i]) or is_nan(b[i])) else INF)
	return most


## Frames on after a mark came: [the frame from which all is within `near` of the match (LONG: never), in how many frames anything moved by more, how far off it was at the start, the most it moved after it was there].
func _follow(pts: Array, was: PackedFloat64Array, near: float) -> Array:
	var want: PackedFloat64Array = _match(pts, was)
	var dug: float = _most(was, want)
	var there: int = LONG
	var steps: int = 0
	var after: float = 0.0
	var last: PackedFloat64Array = was
	for k in range(LONG):
		_frame()
		var now: PackedFloat64Array = _drawn(pts)
		var by: float = _most(last, now)
		steps += 1 if by > near else 0
		if there < LONG:
			after = maxf(after, by)
		elif _most(now, want) <= near:
			there = k
		last = now
	return [there, steps, dug, after]


func _burn(d: Vector3) -> void:
	WorldStore.addScorch(S, [d.x, d.y, d.z], WIDE, DEEP, 1.0, S.T, 0)


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true
	RenderTileField.burn_now = "--burnwaits" not in OS.get_cmdline_user_args()   # (whatever the data says: render/core/main.gd has read that by now)
	WorldTrench.setOn(true)
	WorldCraters.setCutOnly(true)
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	S = main.host.S
	for t in range(40):
		main.host.film_in = [SimIntent.new(), SimIntent.new()]
		main.frame(1.0 / 60.0)
	tg = main.pane._tiles
	fd = tg.field
	_frame()
	_settle()
	var px: float = main.pane.cam_rig.dist / PX_AT
	var at := Vector3.ZERO
	for q in range(60):   # (dry ground with no mark on it)
		var d: Vector3 = _near(tg._pv, 500.0 * float((q % 12 + 1) / 2) * (1.0 if q % 2 == 0 else -1.0), -500.0 * float(q / 12))
		var good: bool = true
		for a in range(9):
			var e: Vector3 = d if a == 8 else _near(d, 900.0 * cos(float(a) * PI / 4.0), 900.0 * sin(float(a) * PI / 4.0))
			good = good and WorldStore._fieldH(S, e.x, e.y, e.z) > 150.0 and _bare(e)
		if good:
			at = d
			break
	_ok(at != Vector3.ZERO, "there is dry ground with no mark on it")
	if at == Vector3.ZERO:
		return _end()
	RenderTileField.steady_slice = RenderLook.TILE_FILL_US
	RenderTileField.steady_room = false
	print("burns at once: %s; trenches on: %s, laid from the floor: %s; the ground's slice %d counted us, more for what is near: %s; half a pixel is %.2f units" % [RenderTileField.burn_now, WorldTrench.on(), WorldTrench.cutsFromFloor(), RenderTileField.steady_slice, RenderTileField.steady_room, 0.5 * px])
	var three: Array = [_near(at, -260.0, 40.0), _near(at, 30.0, -60.0), _near(at, 300.0, 50.0)]
	var one: Array = _points([at], WIDE * 1.02)
	var bare: PackedFloat64Array = _drawn(one)
	_ok(one.size() > 200 and _most(bare, _match(one, bare)) < 0.05, "... and nothing digs there before the burn (%d points)" % one.size())
	var off: Vector3 = _near(at, 0.0, -FAR_CRATER)
	WorldStore.add(S, off.x, off.y, off.z, 400.0, 120.0, 0.0, 1.0, 0, 0, S.T, 0)
	for k in range(2):
		_frame()
	_ok(not fd.at_rest() and _most(_drawn(one), bare) < 0.05, "... a crater %.0f off has its tiles in the making, and moves nothing here" % FAR_CRATER)
	var keep: PackedFloat64Array = S.store.duplicate()
	var keep_n: int = S.storeN
	var keep_h: int = S.storeHash
	_burn(at)
	var r: Array = _follow(one, bare, 0.5 * px)
	_ok(float(r[2]) > 0.8 * DEEP and int(r[0]) <= BAR and int(r[1]) == 1, "1. a burn %.0f wide each way, %.1f deep at its points: the tiles have it %s, in %d step(s) (%d frames at most, one step)" % [WIDE, r[2], "in frame %d" % r[0] if int(r[0]) < LONG else "not in %d frames" % LONG, r[1], BAR])
	_settle()
	_ok(float(r[3]) < 0.05 and _most(_drawn(one), _match(one, bare)) < 0.05, "3. nothing moves there after (%.3f units at most in the frames looked at, %.3f off the match once all is done)" % [r[3], _most(_drawn(one), _match(one, bare))])
	S.store = keep.duplicate()
	S.storeN = keep_n
	S.storeHash = keep_h
	_frame()
	_ok(_most(_drawn(one), bare) < 0.05, "4. taken back by a rollback, the ground is as it was in the first frame (%.3f units off at most)" % _most(_drawn(one), bare))
	_settle()
	var all: Array = _points(three, WIDE * 1.02)
	var was: PackedFloat64Array = _drawn(all)
	for d in three:
		_burn(d)
	_ok(int(S.storeN) == keep_n + 3, "... three burns in one tick are three marks (%d)" % (int(S.storeN) - keep_n))
	r = _follow(all, was, 0.5 * px)
	_ok(int(r[0]) <= BAR and float(r[2]) > 0.8 * DEEP, "2. three burns in one tick: the tiles have them all %s (%d at most), %d points" % ["in frame %d" % r[0] if int(r[0]) < LONG else "not in %d frames" % LONG, BAR, all.size()])
	WorldStore.add(S, at.x, at.y, at.z, 240.0, 80.0, 0.0, 1.0, 0, 0, S.T, 0)
	_settle()
	_ok(_most(_drawn(all), _match(all, was)) < 0.05, "5. a newer bowl on them: once all is done the tiles are the match's ground (%.3f units off at most)" % _most(_drawn(all), _match(all, was)))
	_end()


func _end() -> void:
	print("BURN GROUND: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
