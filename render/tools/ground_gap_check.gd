extends SceneTree
## No hole opens in the ground when it's dug (Orb, 2026-12-24: a wedge of ground missing beside a crater, and filled in a second later with the match paused). A crater's level floor moves the
## ground by hundreds of units on a hill, and it's in the tiles; put in the picture a tile at a time, the tiles that had it stood beside those that hadn't, and past a tile's skirt you saw through the ground.
## After each dig here every drawn frame is looked at: along each edge of the drawn tiles round it, the ground as the pane draws it (drawn_ground.gd) on the tile and on its neighbour. A step deeper than the
## skirt the higher one hangs down is a hole. At the fill's least slice with no frame room, a slow machine's, so what's half done is on screen for as long as it can be. Headless:
## 1. one crater on a hill, no tick running;
## 2. the same with the match running;
## 3. six craters on the hill, each before the ground of the last is ready;
## 4. a second, larger blow in the same place (World's new record stands for the old one);
## 5. the camera flies in while the ground is being made, so tiles come that weren't there;
## 6. a rollback takes the crater back before its ground is ready, and puts another in its place;
## 7. a trench across the hill and a crater on its end;
## 8. a crater, and the player pauses three frames later: nothing of the ground changes for two seconds, and it comes once the match goes on.
## 9. the wait: with the match running, an ordinary crater's ground and a great one's (a special's) are open as soon as their bowls are, however many tiles they reach, and the frame their tiles come in moves nothing.
## 10. nothing dug at all: a view that has just come somewhere draws the tiles it lacks from wider ones, and beside a finished tile their edges stand higher or lower by a hill's worth (the "little gaps every so often").
## And the work: the tiles of one crater are done within MOST_FRAMES frames.
## 12. the player pauses one, two and three ticks after a crater beside a house, its bowl half open: from the pause's first frame nothing given to the graphics card for the ground, the houses, the bodies or
##     the camera changes (Orb, 2026-12-24: "the landscape continued to change even though it was paused the whole time"), and once play goes on the bowl opens the rest of the way.
## 11. no long frame: while a great crater's ground is being made, more great ones and a beam's long line of digs come. All of them are the next set, and no frame does more than about its share of the work.
## 13. a crater on an old trench: from its first frame the trench is gone inside it, as in the match, and doesn't wait for the crater's tiles (a body thrown back along it had the old one open under him).
## 14. ... and a rollback that takes that crater back gives the trench back as it was.
## 15. a trench into ground whose fine tiles aren't made yet, beside ground whose are: they start as copies of a wider tile (RenderTileField._draft) and stay so while they're looked at. Nothing before this row made one.
##   godot --headless --path . --script res://render/tools/ground_gap_check.gd [-- --as-before | --floor-late | --shallow | --at-once | --trench-stays | --draft-short] [--only=1,3]   (--as-before: each tile shown as soon as it's done, in a pause too, as it was:
##   rows 1, 3, 8 and 12 must fail; --floor-late: all of a crater's tiles in one frame, but nothing of its level floor drawn till then: row 9 must fail; --shallow: every skirt as short as it was: row 10 must fail; --at-once: every waiting mark asks its tiles in one frame: row 11 must fail; --trench-stays: a trench under a new crater stays till the crater's tiles come: row 13 must fail; --draft-short: a copy's skirts as short as a finished tile's: row 15 must fail)

const Drawn = preload("res://render/tools/drawn_ground.gd")
const MOST_FRAMES: int = 50      # the tiles', at the least slice (what's seen of it is there long before: row 9)
const RAD: float = 520.0         # a hard slam's crater
const DEEP: float = 150.0
const GREAT: float = 2400.0      # ... and a special's
const OPEN_FRAMES: int = 18      # the bowl's own opening (RenderLook.TILE_BOWL_OPEN, a quarter of a second) and a frame or two
const TAKE_US: int = 16000      # ... and what a great bowl takes of a long older trench in the frame it comes: 14,808 and 15,296 by this clock in the two states, 1 to 2 ms on a desktop
const BACK_FRAMES: int = 2       # ... till a trench is there again whose crater a rollback took back
const LONG_US: int = 1900        # the most a frame's fill may take on its work clock past what it was given (RenderTileField.given_us): the piece of work it ends in
const CUT_US: int = 3000        # ... and the digs cut into every tile they cross in the frame they came, as they always were: 2,680 for one of a beam's by this clock
const SHOW_US: int = 5000        # ... and one that shows a set: every tile of it in the picture goes to the graphics card
const NEAR_ENOUGH: float = 12.0  # units: what the dug depth's byte (RenderTileField.DUG_STEP) and a tile's own points can differ by from the floor worked out at the mesh's

var main: Node
var tg: RenderTileGround
var fd: RenderTileField
var S: SimState
var fails: int = 0
var before: bool = false
var _seen: Vector2i = Vector2i(-1, -1)
var _worst: Dictionary = {}


func _initialize() -> void:
	before = "--as-before" in OS.get_cmdline_user_args()
	RenderTileField.together = not before
	RenderTileField.floor_now = not ("--floor-late" in OS.get_cmdline_user_args())
	RenderTileGround.deep_skirts = not ("--shallow" in OS.get_cmdline_user_args())
	RenderTileGround.draft_skirts = not ("--draft-short" in OS.get_cmdline_user_args())
	RenderTileField.spread = not ("--at-once" in OS.get_cmdline_user_args())
	RenderTileField.take_now = not ("--trench-stays" in OS.get_cmdline_user_args())
	RenderTileGround.pause_still = false   # (the rows that look at one crater's making run no tick; row 8 has the pause)
	RenderTileField.steady_fill = true   # the fill on its work clock: the same frames whatever else the machine is doing
	RenderTileField.steady_slice = RenderLook.TILE_FILL_US
	RenderTileField.steady_room = false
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


func _only(row: int) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			return a.trim_prefix("--only=").split(",").has(str(row))
	return true


func _frame(run: bool = false) -> void:
	main.host.paused = not run
	main.host.film_in = [SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)


func _rest() -> bool:
	return fd.at_rest()


func _settle() -> void:
	RenderTileField.steady_slice = 200000
	var quiet: int = 0
	for k in range(4000):
		_frame()
		quiet = quiet + 1 if _rest() else 0
		if quiet >= 8:
			break
	RenderTileField.steady_slice = RenderLook.TILE_FILL_US
	_ok(quiet >= 8, "the ground's work runs out")


func _near(d: Vector3, dx: float, dz: float) -> Vector3:
	var t1: Vector3 = (tg._hd - d * tg._hd.dot(d)).normalized()
	return (d + (t1 * dx + d.cross(t1) * dz) / fd.R).normalized()


func _crater(q: Vector3, r: float = RAD, deep: float = DEEP, sup: int = -1) -> int:
	return WorldStore.add(S, q.x, q.y, q.z, r, deep, 0.0, 1.0, 0, 0, S.T, 0, sup)


## The steepest dry ground a crater can lie on, in front of the camera.
func _hill() -> Vector3:
	var best := Vector3.ZERO
	var most: float = 0.0
	for dx in range(-2400, 2401, 300):
		for dz in range(-2700, 1, 300):
			var d: Vector3 = _near(tg._pv, float(dx), float(dz))
			var h: float = WorldStore._fieldH(S, d.x, d.y, d.z)
			var over: float = 0.0
			var dry: bool = h > 60.0
			for q in range(8):
				var e: Vector3 = _near(d, cos(q * PI / 4.0) * RAD, sin(q * PI / 4.0) * RAD)
				var he: float = WorldStore._fieldH(S, e.x, e.y, e.z)
				dry = dry and he > 20.0
				over = maxf(over, he - h)
			if dry and over > most:
				most = over
				best = d
	print("the hill: %.0f units above a crater's middle at its lip" % most)
	return best


## Along the drawn tiles' edges within reach of d: [holes, the largest step over its skirt, how large it is].
func _look(d: Vector3, reach: float) -> Array:
	var B: PackedFloat32Array = tg._buf
	var near: Array = []
	for q in range(tg._drawn):
		var o: int = q * 16
		var half: float = B[o + 11] * 0.5
		var c: Vector3 = Drawn._dir(Vector3(B[o], B[o + 4], B[o + 8]), Vector3(B[o + 1], B[o + 5], B[o + 9]), Vector3(B[o + 2], B[o + 6], B[o + 10]), B[o + 3] + half, B[o + 7] + half)
		if (c - d).length() * fd.R < reach + half * RenderTileField.edge():
			near.append(o)
	var kept: Dictionary = {}
	var holes: int = 0
	var worst: float = -INF
	var step: float = 0.0
	for o in near:
		var n := Vector3(B[o], B[o + 4], B[o + 8])
		var u := Vector3(B[o + 1], B[o + 5], B[o + 9])
		var v := Vector3(B[o + 2], B[o + 6], B[o + 10])
		for side in range(4):
			for g in [1.0, 6.5, 12.5, 18.5, 24.0]:
				var ends: Array = []
				for e in [-0.02, 0.02]:
					var p: Vector2 = [Vector2(-e, g), Vector2(25.0 + e, g), Vector2(g, -e), Vector2(g, 25.0 + e)][side]
					ends.append(Drawn._dir(n, u, v, B[o + 3] + p.x / 25.0 * B[o + 11], B[o + 7] + p.y / 25.0 * B[o + 11]))
				if ((ends[1] as Vector3) - d).length() * fd.R > reach:
					continue
				var a: Array = Drawn.on_tile(S, main.pane, tg, fd, o, ends[0], true, kept)
				var b: Array = []
				var on: int = -1
				for o2 in near:
					if o2 != o:
						b = Drawn.on_tile(S, main.pane, tg, fd, o2, ends[1], true, kept)
						if not b.is_empty():
							on = o2
							break
				if a.is_empty() or b.is_empty():
					continue
				var high: int = o if a[3] > b[3] else on
				var skirt: float = fposmod(B[high + 15], 16.0) * RenderLook.TILE_SKIRT_UNIT
				var gap: float = absf(a[3] - b[3])
				step = maxf(step, gap)
				worst = maxf(worst, gap - skirt)
				if gap > skirt:
					holes += 1
	return [holes, worst, step]


## Frames until the ground's work is done, each looked at. each: called with the frame's number before it, and true while it has more to do.
func _watch(what: String, d: Vector3, reach: float, run: bool, each: Callable = Callable(), most: int = 4000) -> int:
	var bad: int = 0
	var holes: int = 0
	var worst: float = 0.0
	var step: float = 0.0
	var took: int = -1
	var looked: int = 0
	_seen = Vector2i(-1, -1)
	for k in range(most):
		var more: bool = each.is_valid() and bool(each.call(k))
		_frame(run)
		var now := Vector2i(fd.version, tg._walk_v)
		if now != _seen or run:
			_seen = now
			var r: Array = _look(d, reach)
			looked += 1
			bad += 1 if r[0] > 0 else 0
			holes = maxi(holes, r[0])
			worst = maxf(worst, r[1])
			step = maxf(step, r[2])
		if not more and _rest():
			took = k + 1
			break
	_ok(took >= 0 and holes == 0, "%s: %d frames of the %d in which it changed have a hole (%d places at most, %.0f units deeper than the skirt; the largest step between two tiles %.0f), %d frames till it was done" % [what, bad, looked, holes, worst, step, took])
	return took


## The ground as drawn at places over a crater of radius r at d: its middle, half way out, its lip, and on the floor's ease past it.
func _places(d: Vector3, r: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for u in [0.0, 0.5, 0.95, 0.5 * (1.0 + WorldCraters.globeFlattenFade())]:
		for q in range(1 if u == 0.0 else 6):
			var got: Array = Drawn.at(S, main.pane, tg, fd, _near(d, cos(q * PI / 3.0) * u * r, sin(q * PI / 3.0) * u * r))
			out.append(float(got[3]) if not got.is_empty() else NAN)
	return out


## The largest difference between two of them, over the places both have.
func _far(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var m: float = 0.0
	for q in range(a.size()):
		if not (is_nan(a[q]) or is_nan(b[q])):
			m = maxf(m, absf(a[q] - b[q]))
	return m


## 9. A crater, the match running: when the ground drawn is what it will be, and what the frame its tiles come in moves.
func _wait(what: String, d: Vector3, r: float, deep: float) -> void:
	var was: PackedFloat64Array = _places(d, r)
	_crater(d, r, deep)
	var seen: Array = []
	var swaps: Array = []
	var quiet: int = 0
	for k in range(1200):
		var n: int = fd.sets
		_frame(true)
		seen.append(_places(d, r))
		if fd.sets != n and k > 0:
			swaps.append(k)
		quiet = quiet + 1 if _rest() else 0
		if quiet >= 8 and k > OPEN_FRAMES + 4:
			break
	var end: PackedFloat64Array = seen[seen.size() - 1]
	var open: int = seen.size()
	while open > 0 and _far(seen[open - 1], end) <= NEAR_ENOUGH:
		open -= 1
	var jump: float = 0.0
	for k in swaps:
		jump = maxf(jump, _far(seen[k], seen[k - 1]))
	_ok(quiet >= 8 and _far(was, end) > 0.5 * deep, "%s: the ground moves by %.0f units, its tiles are in at frame %s" % [what, _far(was, end), swaps])
	_ok(open + 1 <= OPEN_FRAMES, "... it's as it will be in %d frames (%d at most)" % [open + 1, OPEN_FRAMES])
	_ok(jump <= NEAR_ENOUGH, "... and the frame its tiles come in moves it by %.1f units (%.0f at most)" % [jump, NEAR_ENOUGH])


## 11. The longest frame, by the fill's work clock.
func _long(hill: Vector3) -> void:
	var most: int = 0
	var show: int = 0
	var at: String = ""
	var cut: int = 0
	var sets0: int = fd.sets
	var done: int = -1
	var add := func(k: int) -> void:
		if k == 0:
			_crater(hill, GREAT, 420.0)
		elif k >= 30 and k < 210 and k % 45 == 30:   # four more as great
			_crater(_near(hill, 500.0 * float(k / 45), 260.0), GREAT * (1.0 - 0.05 * float(k / 45)), 400.0)
		elif k >= 60 and k < 180 and k % 2 == 0:   # a beam's line, a dig every other tick
			var p: Vector3 = _near(hill, -1800.0 + 30.0 * float(k - 60), -200.0)
			WorldStore.add(S, p.x, p.y, p.z, 150.0, 45.0, 0.0, 1.0, 0, 0, S.T, 0)
	for k in range(6000):
		add.call(k)
		var n: int = fd.sets
		_frame(true)
		cut = maxi(cut, fd.cut_us)
		if fd.sets != n:
			show = maxi(show, fd.fill_us)
		elif fd.fill_us - maxi(fd.given_us, fd.cut_us) > most:   # (what's cut at once has its own limit)
			most = fd.fill_us - maxi(fd.given_us, fd.cut_us)
			at = "frame %d" % k
		if k > 210 and _rest():
			done = k
			break
	_ok(done > 0 and fd.sets - sets0 >= 2, "11. a great crater, four more and a beam's line while it's being made: %d sets, all in by frame %d" % [fd.sets - sets0, done])
	_ok(most <= LONG_US and show <= SHOW_US, "... the most a frame's work went past its slice %d us, at %s (%d at most), and all of one that shows a set %d (%d at most)" % [most, at, LONG_US, show, SHOW_US])
	_ok(cut <= CUT_US, "... the digs cut in the frame they came took %d us of it at most (%d at most)" % [cut, CUT_US])


func _run() -> void:
	await process_frame
	main.started = true
	main.start_match(4, {"p1": true, "p2": true}, {"planet": 4, "intro": "skip", "horde": false})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	for k in range(120):
		_frame(true)
	tg = main.pane._tiles
	fd = tg.field
	_ok(fd.field_world and WorldCraters.globeFlatten(), "the planet's own ground, with craters that level it (they only cut: %s)" % WorldCraters.globeCutOnly())
	_settle()
	var hill: Vector3 = _hill()
	_ok(hill != Vector3.ZERO, "a hill was found")
	var reach: float = 1.6 * RAD
	var first: Array = _look(hill, reach)
	_ok(first[0] == 0, "no hole before anything is dug (the largest step %.1f)" % first[2])
	var spare: Array = [S.store.duplicate(), int(S.storeN), int(S.storeHash)]
	if _only(1):
		_crater(hill)
		var took: int = _watch("1. a crater on the hill, paused", hill, reach, false)
		_ok(took > 0 and (before or took <= MOST_FRAMES), "... its ground is there in %d frames (%d at most)" % [took, MOST_FRAMES])
		_back(spare)
	if _only(2):
		_crater(hill)
		_watch("2. the same, the match running", hill, reach, true)
		_back(spare)
	if _only(3):
		var at: Array = [Vector2(0, 0), Vector2(420, 80), Vector2(-380, 160), Vector2(140, -420), Vector2(560, 420), Vector2(-120, 60)]
		_watch("3. six craters, each before the last one's ground is ready", hill, 2.4 * RAD, false, func(k: int) -> bool:
			if k % 4 == 0 and k / 4 < at.size():
				_crater(_near(hill, at[k / 4].x, at[k / 4].y), RAD * (1.0 - 0.1 * float(k / 4)), DEEP)
			return k < 4 * at.size())
		_back(spare)
	if _only(4):
		var one: int = _crater(hill)
		_settle()
		_crater(hill, RAD * 1.3, DEEP * 1.4, one)
		_watch("4. a larger blow in the same place", hill, 1.6 * 1.3 * RAD, false)
		_back(spare)
	if _only(5):
		var x: float = main.pane.view_cam_x
		for k in range(fd._keys.size()):   # the fine tiles round the hill let go: they come while the crater's ground is being made
			var key: int = fd._keys[k]
			if key >= 0 and ((key >> 3) & 7) >= 3:
				fd._layer.erase(key)
				fd._keys[k] = -1
		fd.version += 1
		tg._walk_v = -1
		_crater(hill)
		_watch("5. tiles that come while the ground is being made", hill, reach, false)
		main.pane.view_cam_x = x
		_back(spare)
	if _only(6):
		_crater(hill)
		_watch("6. a rollback that puts another crater in its place before the ground is ready", hill, 2.4 * RAD, false, func(k: int) -> bool:
			if k == 4:
				S.store = (spare[0] as PackedFloat64Array).duplicate()
				S.storeN = spare[1]
				S.storeHash = spare[2]
				_crater(_near(hill, 300.0, 120.0), RAD * 0.8)
			return k < 5)
		_back(spare)
	if _only(7):
		var had7: bool = WorldTrench.on()
		WorldTrench.setOn(true)
		var by: Vector3 = _close_by()
		var mid7: PackedVector3Array = _middle(by)
		var bare: PackedFloat64Array = _along(mid7)
		var cut7: Array = [0.0]
		_watch("7. a trench and a crater on its end", by, 2.4 * RAD, false, func(k: int) -> bool:
			if k < 20:
				var a: Vector3 = _near(by, -900.0 + 45.0 * float(k), 0.0)
				var b: Vector3 = _near(by, -855.0 + 45.0 * float(k), 0.0)
				WorldStore.addTrench(S, [a.x, a.y, a.z], [b.x, b.y, b.z], 80.0, 150.0, S.T, 0)
			elif k == 24:
				cut7[0] = _far(bare, _along(mid7))
				_crater(by)
			return k < 25)
		_ok(by != Vector3.ZERO and float(cut7[0]) > 50.0, "... there was a trench in the picture, %.0f deep" % float(cut7[0]))
		_back(spare)
		WorldTrench.setOn(had7)
	if _only(8):
		_crater(hill)
		for k in range(3):
			_frame(true)
		RenderTileGround.pause_still = not before
		_frame()   # (the pause's first frame still has a trench's end to cut)
		var at := Vector2i(fd.version, fd.walks)
		var hs: Array = fd._hs.duplicate()
		var moved: int = 0
		for k in range(120):
			_frame()
			if Vector2i(fd.version, fd.walks) != at or fd._hs != hs:
				moved += 1
				at = Vector2i(fd.version, fd.walks)
				hs = fd._hs.duplicate()
		var waits: bool = not _rest()
		RenderTileGround.pause_still = false
		_ok(moved == 0 and waits, "8. a pause right after a crater: the ground changed in %d of 120 frames (work was waiting: %s)" % [moved, waits])
		_watch("... and it comes once the match goes on", hill, reach, true)
		_back(spare)
	if _only(9):
		_wait("9. an ordinary crater", hill, RAD, DEEP)
		_back(spare)
		_wait("... a great one", hill, GREAT, 420.0)
		_back(spare)
	if _only(10):
		_stand_ins()
	if _only(11):
		_long(hill)
		_back(spare)
	if _only(12):
		for q in range(3):
			_pause(q + 1, 1.0 / 60.0, q == 0)
			_back(spare)
		_pause(1, 1.0 / 20.0, false)
		_back(spare)
	if _only(13) or _only(14):
		var had: bool = WorldTrench.on()
		WorldTrench.setOn(true)   # (so the rows run whatever the data has)
		_old_trench(_close_by(), spare)
		WorldTrench.setOn(had)
	if _only(15):   # (last: its copies stay as long as they're in view)
		var had15: bool = WorldTrench.on()
		WorldTrench.setOn(true)
		_copies(hill, spare)
		WorldTrench.setOn(had15)
	print("    %d sets shown, %d nodes worked out" % [fd.sets, fd.quick_nodes])
	print("GROUND GAP: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## What a material is given, but for its textures (the ground's are the field's own: its version) and the strip ground's far line, which the tiles' vertex stage never reads (ground.gdshaderinc fore_cap3) and which reaches their materials every 30th frame.
func _given(m: ShaderMaterial) -> Dictionary:
	var out: Dictionary = {}
	for u in m.shader.get_shader_uniform_list():
		var v = m.get_shader_parameter(u.name)
		if not (v is Object) and not String(u.name) in ["fore_low", "fore_sweep"]:
			out[String(u.name)] = v
	return out


## Everything this view shows of the ground, the houses and the bodies, and where it's seen from: name -> what it is now.
func _shown() -> Dictionary:
	var pl: PlanetView = main.pane.planet
	var out: Dictionary = {"the camera": main.pane.cam_rig.global_transform, "the ground's tiles": [fd.version, fd.walks, hash(fd._hs), hash(tg._buf.slice(0, tg._drawn * 16))], "the houses' places": hash(pl.writes)}
	for e in [["the ground's", tg.mat], ["the water's", tg.water_mat], ["the houses'", pl._bld_mat], ["the front houses'", pl._front_mat]]:
		var g: Dictionary = _given(e[1])
		for k in g:
			out["%s %s" % [e[0], k]] = g[k]
	for i in range(main.pane.fighter_views.size()):
		out["body %d" % i] = main.pane.fighter_views[i].global_transform
	return out


## The same, but for a hundredth of a unit in a place (a body's comes out a thousandth off by rounding).
func _alike(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b):
		return false
	match typeof(a):
		TYPE_TRANSFORM3D:
			return (a.origin as Vector3).distance_to(b.origin) < 0.01 and (a.basis as Basis).is_equal_approx(b.basis)
		TYPE_VECTOR4:
			return (a as Vector4).distance_to(b) < 0.01
		TYPE_VECTOR3:
			return (a as Vector3).distance_to(b) < 0.01
		TYPE_ARRAY, TYPE_PACKED_VECTOR4_ARRAY:
			if a.size() != b.size():
				return false
			for i in range(a.size()):
				if not _alike(a[i], b[i]):
					return false
			return true
	return a == b


## 12. A crater beside a house, `ticks` ticks of play in frames of dt, then a pause. in_it: the players stand in it, so its bowl is whole at once (RenderTileGround._under_feet), else beside it, and it's half open.
func _pause(ticks: int, dt: float, in_it: bool) -> void:
	var b = null
	var up: float = -1.0
	for c in S.buildings:
		if not c.alive or absf(float(c.g.z)) > 900.0 or WorldTerrain.groundY(S, float(c.g.x), float(c.g.z)) < 60.0:
			continue
		var h0: float = WorldTerrain.groundY(S, float(c.g.x), float(c.g.z))
		var tilt: float = 0.0
		for q in range(4):
			tilt = maxf(tilt, absf(WorldTerrain.groundY(S, float(c.g.x) + [400.0, -400.0, 0.0, 0.0][q], float(c.g.z) + [0.0, 0.0, 400.0, -400.0][q]) - h0))
		if tilt > up:
			up = tilt
			b = c
	if b == null:
		_ok(false, "12. a house on a slope was found")
		return
	PlanetView.record_writes = true
	RenderTileGround.pause_still = false
	for k in range(90):   # the two at its door, and the camera with them
		for i in range(2):
			var f = S.fighters[i]
			f.x = SimWrap.wrap(float(b.g.x) + (300.0 * i if in_it else -1000.0 - 200.0 * i))
			f.y = WorldTerrain.groundY(S, f.x)
		_frame(true)
	_settle()
	RenderTileGround.pause_still = not before
	_crater(fd.dir_at(float(b.g.x) + 260.0, float(b.g.z), S.frame))
	var t0: int = main.host.ticks
	while main.host.ticks < t0 + ticks:
		main.host.paused = false
		main.host.film_in = [SimIntent.new(), SimIntent.new()]
		main.frame(dt)
	main.host.paused = true
	main.frame(dt)
	var was: Dictionary = _shown()
	var half: float = tg._clock - float(tg._cb[tg._cb.size() - 1][6])
	var changed: Dictionary = {}
	for k in range(120):
		main.frame(dt)
		var now: Dictionary = _shown()
		for n in now:
			if not _alike(now[n], was.get(n)):
				changed[n] = int(changed.get(n, 0)) + 1
		was = now
	var held: float = tg._clock - float(tg._cb[tg._cb.size() - 1][6])
	RenderTileGround.pause_still = false
	_ok(was.size() > 60 and changed.is_empty() and (in_it or half < RenderLook.TILE_BOWL_OPEN) and held == half, "12. a pause %d ticks after a crater beside house %d (%.0f uneven there), at %d frames a second: the bowl %.0f%% of its way open and held, %d things looked at in each of 120 frames, changed by more than 0.01 of a unit: %s" % [main.host.ticks - t0, b.idx, up, roundi(1.0 / dt), minf(100.0 * half / RenderLook.TILE_BOWL_OPEN, 100.0), was.size(), changed if not changed.is_empty() else "none"])
	for k in range(ceili(RenderLook.TILE_BOWL_OPEN * 60.0) + 1):
		_frame(true)
	_ok(tg._clock - float(tg._cb[tg._cb.size() - 1][6]) >= RenderLook.TILE_BOWL_OPEN, "... and it opens the rest of the way once play goes on")


## 10. Nothing dug: every other tile of the finer levels isn't made yet, as when the view has just come there, so a tile drawn from points 256 or 512 units apart lies beside a finished one.
func _stand_ins() -> void:
	var gone: int = 0
	for k in range(fd._keys.size()):
		var key: int = fd._keys[k]
		var L: int = (key >> 3) & 7
		if key >= 0 and L >= 2 and ((((key >> 6) & 511) >> (L - 2)) + (((key >> 15) & 511) >> (L - 2))) % 2 == 0:
			fd._layer.erase(key)
			fd._keys[k] = -1
			gone += 1
	fd.version += 1
	tg._walk_v = -1
	RenderTileField.steady_slice = 0
	_frame()
	var r: Array = _look(tg._pv, 6000.0)
	RenderTileField.steady_slice = RenderLook.TILE_FILL_US
	_ok(gone > 0 and tg.stand_ins > 0 and r[0] == 0, "10. tiles still to come beside finished ones, nothing dug: %d holes (%d drawn from wider points; the largest step between two tiles %.0f, %.0f past the skirt)" % [r[0], tg.stand_ins, r[2], maxf(r[1], 0.0)])
	_settle()
	r = _look(tg._pv, 6000.0)
	_ok(tg.stand_ins == 0 and r[0] == 0, "... and once they're made: %d holes, %d drawn from wider points" % [r[0], tg.stand_ins])


## How far tile k's own edge stands from a copy of the wider one's at most: the step a finished tile beside a copy would show. -1 where either isn't there, or the ground is low or wet.
func _copy_step(k: int) -> float:
	var f: int = k & 7
	var L: int = (k >> 3) & 7
	var i: int = (k >> 6) & 511
	var j: int = (k >> 15) & 511
	var lay: int = int(fd._layer.get(k, -1))
	var wide: int = int(fd._layer.get(RenderTileField.key_of(f, L - 1, i >> 1, j >> 1), -1))
	if lay < 0 or wide < 0 or fd.tile_wet(lay) or fd.tile_wet(wide):
		return -1.0
	var most: float = 0.0
	for q in range(RenderTileField.CELLS + 1):
		for e in [Vector2i(0, q), Vector2i(RenderTileField.CELLS, q), Vector2i(q, 0), Vector2i(q, RenderTileField.CELLS)]:
			var own: float = fd.layer_height(lay, float(e.x) + 1.0, float(e.y) + 1.0)
			if own < 60.0:
				return -1.0
			most = maxf(most, absf(own - fd.layer_height(wide, 0.5 * float(i * RenderTileField.CELLS + e.x) - float((i >> 1) * RenderTileField.CELLS) + 1.0, 0.5 * float(j * RenderTileField.CELLS + e.y) - float((j >> 1) * RenderTileField.CELLS) + 1.0)))
	return most


## The tile of the groove's own level, drawn from its four finer ones in this view, whose copy would stand farthest from its neighbours: [key, how far].
func _worst_copy() -> Array:
	var best: int = -1
	var far: float = -1.0
	for k in fd._layer.keys():
		if ((int(k) >> 3) & 7) != RenderLook.TILE_GROOVE_LEVEL:
			continue
		var all: bool = true
		for q in range(4):
			all = all and tg._mesh_at.has(RenderTileField.key_of(int(k) & 7, RenderLook.TILE_GROOVE_LEVEL + 1, ((int(k) >> 6) & 511) * 2 + (q & 1), ((int(k) >> 15) & 511) * 2 + (q >> 1)))
		var s: float = _copy_step(k) if all else -1.0
		if s > far:
			far = s
			best = k
	return [best, far]


## 15. One tile of the groove's level and its four finer ones let go, all else finished, and a trench dug along its middle, so all five start as copies and none is missing.
func _copies(hill: Vector3, spare: Array) -> void:
	var shallow: float = RenderLook.TILE_SKIRT * RenderTileField.edge() / float(RenderTileField.level_n(RenderTileField.LEVELS - 1))
	var got: Array = _worst_copy()
	if float(got[1]) < 1.5 * shallow:   # (too even here: a crater's level floor on the hill bends it)
		_crater(hill)
		_settle()
		got = _worst_copy()
	var key: int = got[0]
	_ok(key >= 0 and float(got[1]) > shallow, "15. a place where a copy's edge would stand %.0f units from the finished ground beside it, and a finished tile's skirt hangs %.0f" % [got[1], shallow])
	if key < 0:
		_back(spare)
		return
	var f: int = key & 7
	var i: int = (key >> 6) & 511
	var j: int = (key >> 15) & 511
	var five: Array = [key]
	for q in range(4):
		five.append(RenderTileField.key_of(f, RenderLook.TILE_GROOVE_LEVEL + 1, i * 2 + (q & 1), j * 2 + (q >> 1)))
	for k in five:
		if fd._layer.has(k):
			fd._keys[int(fd._layer[k])] = -1
			fd._layer.erase(k)
	fd.version += 1
	tg._walk_v = -1
	var made: int = fd.drafts_made
	var n: int = RenderTileField.level_n(RenderLook.TILE_GROOVE_LEVEL)
	_watch("... a trench there, the tile and its four finer ones not made yet", RenderTileField.node_dir(f, n, i, j, 12, 12), 1300.0, false, func(k: int) -> bool:
		if k == 0:
			for a in range(3, 22):
				var p: Vector3 = RenderTileField.node_dir(f, n, i, j, a, 12)
				var q: Vector3 = RenderTileField.node_dir(f, n, i, j, a + 1, 12)
				WorldStore.addTrench(S, [p.x, p.y, p.z], [q.x, q.y, q.z], 80.0, 150.0, S.T, 0)
		return k < 6)   # (a trench is cut the tick after it came)
	var copies: int = 0
	for k in five:
		copies += int(fd._drafts.has(k))
	_ok(copies == 5 and tg.stand_ins == 0, "... all five are copies at the end (%d; %d made), and no tile in view is missing (%d)" % [copies, fd.drafts_made - made, tg.stand_ins])
	_back(spare)


## A dry place near the camera, all of the bowl's inside on tiles fine enough to hold a trench (the hill's own are too far off: no trench is drawn there).
func _close_by() -> Vector3:
	for dz in [-60.0, -160.0, -260.0, 60.0]:
		for dx in range(0, 1600, 80):
			for s in [1.0, -1.0]:
				var d: Vector3 = _near(tg._pv, s * float(dx), dz)
				var good: bool = true
				for q in range(-6, 7):
					var e: Vector3 = _near(d, float(q) * 0.1 * RAD, 0.0)
					var got: Array = Drawn.at(S, main.pane, tg, fd, e)
					good = good and not got.is_empty() and int(got[1]) >= RenderLook.TILE_GROOVE_LEVEL and WorldStore._fieldH(S, e.x, e.y, e.z) > 120.0
				if good:
					return d
	return Vector3.ZERO


## How far any of the places is from what it was in the other run about frame k (a bowl may open a frame sooner or later there).
func _past(a: PackedFloat64Array, other: Array, k: int) -> float:
	var m: float = 0.0
	for q in range(a.size()):
		var lo: float = INF
		var hi: float = -INF
		for e in range(maxi(k - 1, 0), mini(k + 1, other.size() - 1) + 1):
			lo = minf(lo, float(other[e][q]))
			hi = maxf(hi, float(other[e][q]))
		m = maxf(m, maxf(lo - a[q], a[q] - hi)) if not is_nan(a[q]) else INF
	return m


## A trench through where the crater will come and past both its sides.
func _dig_trench(line: PackedVector3Array) -> void:
	for k in range(line.size() - 1):
		var a: Vector3 = line[k]
		var b: Vector3 = line[k + 1]
		WorldStore.addTrench(S, [a.x, a.y, a.z], [b.x, b.y, b.z], 80.0, 150.0, S.T, 0)
		_frame(true)
	_settle()


## Places on the trench's middle, as far out as a new bowl leaves nothing of it (WorldTrench.grooveKept): found once, for the camera they're worked out by moves while the match runs.
func _middle(hill: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in range(-5, 6):
		out.append(_near(hill, float(k) * 0.11 * RAD, 0.0))
	return out


## The ground drawn at them.
func _along(at: PackedVector3Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for d in at:
		var got: Array = Drawn.at(S, main.pane, tg, fd, d)
		out.append(float(got[3]) if not got.is_empty() else NAN)
	return out


## 13 and 14. The same crater twice, on whole ground and on an old trench: frame by frame the ground inside it is the same ground.
func _old_trench(hill: Vector3, spare: Array) -> void:
	_ok(WorldTrench.cutsFromFloor() and hill != Vector3.ZERO, "13. a newer bowl takes the grooves under it, in the data, and there's near ground for it")
	var mid: PackedVector3Array = _middle(hill)
	var line := PackedVector3Array()
	for k in range(41):
		line.append(_near(hill, -900.0 + 45.0 * float(k), 0.0))
	var whole: PackedFloat64Array = _along(mid)
	_crater(hill)
	var alone: Array = []
	for k in range(OPEN_FRAMES + 4):
		_frame(true)
		alone.append(_along(mid))
	_settle()
	var end: PackedFloat64Array = _along(mid)
	_back(spare)
	_dig_trench(line)
	var open: PackedFloat64Array = _along(mid)
	var deep: float = _far(whole, open)
	var dug: Array = [S.store.duplicate(), int(S.storeN), int(S.storeHash)]
	_crater(hill)
	var most: float = 0.0
	var at: int = -1
	for k in range(alone.size()):
		_frame(true)
		var off: float = _past(_along(mid), alone, k)
		if off > most:
			most = off
			at = k
	_settle()
	var last: float = _far(_along(mid), end)
	_ok(deep > 60.0 and not is_nan(end[5]) and last <= NEAR_ENOUGH and most <= NEAR_ENOUGH, "13. a crater on an old trench %.0f deep: over its first %d frames the ground inside it is at most %.1f units from the same crater's on whole ground (frame %d; %.0f at most), and %.1f in the end" % [deep, alone.size(), most, at, NEAR_ENOUGH, last])
	S.store = (dug[0] as PackedFloat64Array).duplicate()
	S.storeN = dug[1]
	S.storeHash = dug[2]
	_settle()
	_crater(hill)
	for k in range(4):
		_frame(true)
	S.store = (dug[0] as PackedFloat64Array).duplicate()   # a rollback, before the crater's tiles are in
	S.storeN = dug[1]
	S.storeHash = dug[2]
	var back: int = -1
	for k in range(BACK_FRAMES):
		_frame(true)
		if _far(_along(mid), open) <= NEAR_ENOUGH:
			back = k + 1
			break
	_settle()
	var left: float = _far(_along(mid), open)
	_ok(back > 0 and left <= NEAR_ENOUGH, "14. ... taken back by a rollback 4 frames later: the trench is there again in %d frames (%d at most), and %.1f units from as it was in the end" % [back, BACK_FRAMES, left])
	_back(spare)
	# 15: what a great one takes of it costs the frame it comes
	_dig_trench(line)
	_crater(hill, GREAT, 420.0)
	var cut: int = fd.take_us
	_frame(true)
	cut = fd.take_us - cut
	_ok(not fd._took.is_empty() and cut <= TAKE_US, "15. a great crater on that trench, 1,800 long: taking it out of the tiles was %d us of the frame it came in (%d at most)" % [cut, TAKE_US])
	_settle()
	_back(spare)


## The ground as it was before a row.
func _back(spare: Array) -> void:
	S.store = (spare[0] as PackedFloat64Array).duplicate()
	S.storeN = spare[1]
	S.storeHash = spare[2]
	_settle()
