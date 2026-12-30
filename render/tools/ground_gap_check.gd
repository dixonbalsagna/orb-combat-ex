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
##     That's what's judged of the wait (the EP, 2026-12-28): unfinished ground in the picture for longer than the hole's own opening. How long the tiles themselves take, 55 to 59 frames on the big planets, is printed by row 1 and
##     judged by nobody: till they're in, the vertex stage draws the ground as they will have it.
## 12. the player pauses one, two and three ticks after a crater beside a house, its bowl half open: from the pause's first frame nothing given to the graphics card for the ground, the houses, the bodies or
##     the camera changes (Orb, 2026-12-24: "the landscape continued to change even though it was paused the whole time"), and once play goes on the bowl opens the rest of the way.
## 11. no long frame: while a great crater's ground is being made, more great ones and a beam's long line of digs come. All of them are the next set, and no frame does more than about its share of the work.
## 13. a crater on an old trench: from its first frame the trench is gone inside it, as in the match, and doesn't wait for the crater's tiles (a body thrown back along it had the old one open under him).
## 14. ... and a rollback that takes that crater back gives the trench back as it was.
## 17. what a slide's new trench costs in the frame it's dug, by the machine's own clock: the same frames as today and with closed edges, turn about in one run, the least of REAL_RUNS each. No frame with a new
##     piece of trench may be more than REAL_MORE_US dearer (the EP's bar, 2026-12-28). Only with --only=17, on a machine that does nothing else. (--cut-each: a groove worked out again for every copy of its tile.)
##     It's read against today's own frames run a second time, and prints where a frame's time goes, part by part.
## 18. the short way with the edges (RenderTileRims.lean: only those a groove reaches, and what touches a tile worked out when the tile is made) leaves every tile the same, to the bit. (--whole-edges: the other rows by the long way.
##     --one-bit: one point of one tile a hundredth of a unit off in one frame of the last run: its second line must fail.)
##     (It turns the closed edges on itself, whatever the command says.)
## 23. the same slide twice with the closed edges OFF, the ground as players get it: the same to the bit in every tile, after every frame. (--laid-aside: each run lays the trench's pieces
##     a hundredth of a unit further along than the one before: rows 18 and 23 must fail.)
## 19. a crater dug under a fighter who stands there, and under one who's coming down on the place: in no frame are his feet, as drawn, under the ground as drawn. A bowl is whole at once under a body that stands in it, and
##     opens over a quarter of a second under one in the air; this is what says whether that's soon enough. (--bury: a body may be drawn under the ground, as before RenderTileGround.above.)
## 16. row 12 while the planet turns. Only with --only=16. In the rows above the planet doesn't turn by itself (--turning: it may, as in play).
##   godot --headless --path . --script res://render/tools/ground_gap_check.gd [-- --as-before | --floor-late | --shallow | --at-once | --trench-stays] [--fighting] [--only=1,3]   (--as-before: each tile shown as soon as it's done, in a pause too, as it was:
##   rows 1, 3, 8 and 12 must fail; --floor-late: all of a crater's tiles in one frame, but nothing of its level floor drawn till then: row 9 must fail; --no-skirts: no skirt hangs from any tile: row 10 must fail (closed edges off); --shallow: every skirt as short as it was: row 10 fails only where two tiles stand further apart than that; --at-once: every waiting mark asks its tiles in one frame: row 11 must fail; --trench-stays: a trench under a new crater stays till the crater's tiles come: row 13 must fail)
## --planet=<4> and --size=<medium or big>: another planet than 4, and its size (none named: the one a match has by itself). The first line says which it was.
## Nobody plays (2026-12-28): the two hang in the air where they were put. Until then the computer fought with both of them all through the rows, and on 2026-12-28 one was sent along the ground through row 13's
## place, dug a trench of his own there and stood in the crater as it came, which is then drawn open at once (RenderTileGround._under_feet). --fighting: the two fight on, as they did.

const Drawn = preload("res://render/tools/drawn_ground.gd")
const AIR: float = 260.0         # so high over the ground the two hang while nobody plays: no crater is under their feet (RenderLook.BOWL_FEET_LIFT)
const STUCK: int = 400           # row 5: a tile is about 40 frames at the least slice, so none for ten tiles' time is ground that isn't coming
const HILL_LEAST: float = 200.0  # units: a gentler hill has no edge for a hole to show at, and the rows would pass on anything
const HILL_SEEN: int = 10         # ... and of the 19 places over a crater on it, so many in the picture (row 9 is judged by them)
const HILL_TRIES: int = 12       # hillsides looked at along the line, if there's none where the match starts
const RAD: float = 520.0         # a hard slam's crater
const DEEP: float = 150.0
const GREAT: float = 2400.0      # ... and a special's
const FEET_BLOWS: Array = [["a blow's crater", 260.0, 90.0], ["a hard slam's", RAD, DEEP], ["a special's", GREAT, 420.0]]
const FEET_FALLS: Array = [["standing", 0.0, 0.0], ["100 over it, going down at 300 a second", 100.0, -300.0], ["100 over it, at 900", 100.0, -900.0], ["100 over it, at 2,500", 100.0, -2500.0], ["300 over it, at 2,500", 300.0, -2500.0]]
const FEET_UNDER: float = 1.0     # units: feet deeper than this under the drawn ground are under it
const FEET_FRAMES: int = 45
const OPEN_FRAMES: int = 18      # the bowl's own opening (RenderLook.TILE_BOWL_OPEN, a quarter of a second) and a frame or two
const TAKE_US: int = 16000      # ... and what a great bowl takes of a long older trench in the frame it comes: 14,808 and 15,296 by this clock in the two states, 1 to 2 ms on a desktop
const BACK_FRAMES: int = 2       # ... till a trench is there again whose crater a rollback took back
const LONG_US: int = 1900        # the most a frame's fill may take on its work clock past what it was given (RenderTileField.given_us): the piece of work it ends in
const REAL_RUNS: int = 7         # row 17: how often each way is run,
const FLAT_OUT: float = 60.0     # row 18: units a frame, a body thrown at full speed
const REAL_MORE_US: int = 1000   # ... and how much dearer than today a frame with a new piece of trench may be, measured
const SHOW_US: int = 5000        # ... and one that shows a set: every tile of it in the picture goes to the graphics card
const NEAR_ENOUGH: float = 12.0  # units: what the dug depth's byte (RenderTileField.DUG_STEP) and a tile's own points can differ by from the floor worked out at the mesh's

var main: Node
var tg: RenderTileGround
var fd: RenderTileField
var S: SimState
var fails: int = 0
var before: bool = false
var stands: bool = true          # --adrift: rows 9 and 13 look from wherever the rows before left the two, as they did
var planet: int = 4
var size: String = ""             # "": none named
var fights: bool = false         # --fighting, and with the planet turning: the computer plays both, as in the rows until 2026-12-28
var _stood: Array = []           # where the two stood when the rows began (_stand)
var _hill_shown: int = -1
var _hill_high: float = 0.0      # how high the ground _hill() found stands over a crater there
var _seen: Vector2i = Vector2i(-1, -1)
var _worst: Dictionary = {}
var _levels: Dictionary = {}     # what _along read, by its hash -> the level of the tile under each place


func _initialize() -> void:
	before = "--as-before" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			planet = int(a.trim_prefix("--planet="))
		elif a.begins_with("--size="):
			size = a.trim_prefix("--size=")
	RenderTileGround.above = not ("--bury" in OS.get_cmdline_user_args())
	stands = not ("--adrift" in OS.get_cmdline_user_args())
	fights = "--fighting" in OS.get_cmdline_user_args() or "--turning" in OS.get_cmdline_user_args()
	RenderTileField.together = not before
	RenderTileField.floor_now = not ("--floor-late" in OS.get_cmdline_user_args())
	RenderTileGround.deep_skirts = not ("--shallow" in OS.get_cmdline_user_args())
	RenderTileField.spread = not ("--at-once" in OS.get_cmdline_user_args())
	RenderTileField.take_now = not ("--trench-stays" in OS.get_cmdline_user_args())
	RenderTileField.cut_once = not ("--cut-each" in OS.get_cmdline_user_args())
	RenderTileRims.lean = not ("--whole-edges" in OS.get_cmdline_user_args())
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
	if run and not fights and not _stood.is_empty():
		_pin()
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


## Both bodies where they stood when the rows began, and the camera with them. The match runs in some rows, so without this a row looks where an earlier one left them: the place it digs can be out of the picture, or
## one of them stands in the crater in one run and not in the other, and a body's own crater is open at once (RenderTileGround._under_feet).
func _stand() -> void:
	for k in range(90):
		_pin()
		_frame(true)
	_settle()


## ... held there for the next frame: the match runs, and the camera stays.
func _pin() -> void:
	for i in range(_stood.size()):
		S.fighters[i].x = _stood[i].x
		S.fighters[i].y = _stood[i].y
		if not fights:
			S.fighters[i].y = maxf(_stood[i].y, WorldTerrain.groundY(S, _stood[i].x) + AIR)
			S.fighters[i].vx = 0.0
			S.fighters[i].vy = 0.0


## Where they are now, along the line from where they stood, and how many of the places aren't in the picture: said beside a row.
func _where(at: PackedFloat64Array) -> String:
	var out: PackedStringArray = []
	for i in range(_stood.size()):
		var f = S.fighters[i]
		out.append("%.0f (%s, %.0f above the ground, going %.0f along and %.0f up a second)" % [SimWrap.sdx(_stood[i].x, float(f.x)), str(f.state), float(f.y) - WorldTerrain.groundY(S, float(f.x), float(f.z)), float(f.vx), float(f.vy)])
	var none: int = 0
	for v in at:
		none += 1 if is_nan(v) else 0
	return "the two %s along from where they stood, %d of %d places out of the picture" % [" and ".join(out), none, at.size()]


func _near(d: Vector3, dx: float, dz: float) -> Vector3:
	var t1: Vector3 = (tg._hd - d * tg._hd.dot(d)).normalized()
	return (d + (t1 * dx + d.cross(t1) * dz) / fd.R).normalized()


func _crater(q: Vector3, r: float = RAD, deep: float = DEEP, sup: int = -1) -> int:
	return WorldStore.add(S, q.x, q.y, q.z, r, deep, 0.0, 1.0, 0, 0, S.T, 0, sup)


## The dry hillside, steep enough for the rows, that most of a crater on it would be in the picture; of two alike, the steeper.
func _hill() -> Vector3:
	var best := Vector3.ZERO
	var most: float = 0.0
	var shown: int = -1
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
			if not dry or over < HILL_LEAST:
				continue
			var on: int = 0
			for v in _places(d, RAD):
				on += 0 if is_nan(v) else 1
			if on > shown or (on == shown and over > most):
				shown = on
				most = over
				best = d
	print("the hill: %.0f units above a crater's middle at its lip, %d of 19 places over it in the picture" % [most, shown])
	_hill_high = most
	_hill_shown = shown
	return best


func _hill_good() -> bool:
	return _hill_high >= HILL_LEAST and (_hill_shown >= HILL_SEEN or not stands)


## The match can start by the sea, with no such hillside in the picture: then the two are put where there is one, the nearest along their line first, and the camera goes with them.
func _go_to_hill() -> Vector3:
	var x0: float = _stood[0].x
	var from: Array = _stood.duplicate()
	var tries: int = 0
	for k in range(1, int(SimConst.W / 600.0)):
		var by: float = 600.0 * float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)
		var f: Array = fd.frame_at(SimWrap.wrap(x0 + by), S.frame)
		var steep: bool = false
		for dz in [-600.0, -1500.0, -2400.0]:
			var d: Vector3 = ((f[0] as Vector3) + (f[0] as Vector3).cross(f[1]) * dz / fd.R).normalized()
			var t1: Vector3 = ((f[1] as Vector3) - d * d.dot(f[1])).normalized()
			var h: float = WorldStore._fieldH(S, d.x, d.y, d.z)
			var over: float = 0.0
			var dry: bool = h > 60.0
			for q in range(8):
				var e: Vector3 = (d + (t1 * cos(q * PI / 4.0) + d.cross(t1) * sin(q * PI / 4.0)) * RAD / fd.R).normalized()
				var he: float = WorldStore._fieldH(S, e.x, e.y, e.z)
				dry = dry and he > 20.0
				over = maxf(over, he - h)
			steep = steep or (dry and over >= HILL_LEAST)
		for i in range(from.size()):
			var x: float = SimWrap.wrap(from[i].x + by)
			var y: float = WorldTerrain.groundY(S, x)
			steep = steep and y > 20.0
			_stood[i] = Vector2(x, y)
		if not steep:
			continue
		tries += 1
		if tries > HILL_TRIES:
			break
		_stand()
		var hill: Vector3 = _hill()
		if _hill_good():
			print("     no hillside in the picture where the match starts: the two were put %.0f further along the line" % by)
			return hill
	return Vector3.ZERO


## Along the drawn tiles' edges within reach of d: [holes, the largest step over its skirt, how large it is].
func _look(d: Vector3, reach: float) -> Array:
	var B: PackedFloat32Array = tg._buf
	var near: Array = []
	for q in range(tg._drawn):
		var o: int = q * 16
		var half: float = B[o + 11] * 0.5
		var c: Vector3 = Drawn._dir(Vector3(B[o], B[o + 4], B[o + 8]), Vector3(B[o + 1], B[o + 5], B[o + 9]), Drawn.third(B, o), B[o + 3] + half, B[o + 7] + half)
		if (c - d).length() * fd.R < reach + half * RenderTileField.edge():
			near.append(o)
	var kept: Dictionary = {}
	var holes: int = 0
	var worst: float = -INF
	var step: float = 0.0
	for o in near:
		var n := Vector3(B[o], B[o + 4], B[o + 8])
		var u := Vector3(B[o + 1], B[o + 5], B[o + 9])
		var v := Drawn.third(B, o)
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
## stuck: over 0, it also ends once nothing has come for that many frames though work is waiting (a long list of tiles takes as long as it takes; ground that never comes is a fault).
func _watch(what: String, d: Vector3, reach: float, run: bool, each: Callable = Callable(), most: int = 4000, stuck: int = 0) -> int:
	var bad: int = 0
	var holes: int = 0
	var worst: float = 0.0
	var step: float = 0.0
	var took: int = -1
	var looked: int = 0
	var last: int = 0
	var still: int = 0
	_seen = Vector2i(-1, -1)
	for k in range(most):
		var more: bool = each.is_valid() and bool(each.call(k))
		_frame(run)
		var now := Vector2i(fd.version, tg._walk_v)
		if now != _seen:
			last = k
		still = maxi(still, k - last)
		if stuck > 0 and k - last > stuck and not _rest():
			break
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
	if stuck > 0:
		print("     the longest wait for the next tile was %d frames (%d at most), %d tiles still to come" % [still, stuck, fd._wanted.size() + fd._ask_list.size()])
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


## How many of the places aren't in the picture.
func _gone(a: PackedFloat64Array) -> int:
	var n: int = 0
	for v in a:
		n += 1 if is_nan(v) else 0
	return n


## The largest difference between two of them, over the places both have.
func _far(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var m: float = 0.0
	for q in range(a.size()):
		if not (is_nan(a[q]) or is_nan(b[q])):
			m = maxf(m, absf(a[q] - b[q]))
	return m


## 9. A crater, the match running: when the ground drawn is what it will be, and what the frame its tiles come in moves.
func _wait(what: String, d: Vector3, r: float, deep: float) -> void:
	if stands:
		_stand()
	var was: PackedFloat64Array = _places(d, r)
	print("     ", _where(was))
	_crater(d, r, deep)
	var seen: Array = []
	var swaps: Array = []
	var quiet: int = 0
	for k in range(1200):
		var n: int = fd.sets
		if stands:
			_pin()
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
	print("     at its end ", _where(end))
	_ok(quiet >= 8 and _far(was, end) > 0.5 * deep, "%s: the ground moves by %.0f units, its tiles are in at frame %s" % [what, _far(was, end), swaps])
	_ok(open + 1 <= OPEN_FRAMES, "... unfinished ground is in the picture for %d frames (%d at most: the hole's own opening)" % [open + 1, OPEN_FRAMES])
	_ok(jump <= NEAR_ENOUGH, "... and the frame its tiles come in moves it by %.1f units (%.0f at most)" % [jump, NEAR_ENOUGH])


## 11. The longest frame, by the fill's work clock.
func _long(hill: Vector3) -> void:
	var most: int = 0
	var show: int = 0
	var at: String = ""
	var cut: int = 0
	var sets0: int = fd.sets
	var done: int = -1
	if stands:
		_stand()
	# (what's cut in the frame it comes is a groove, not a bowl, and only the finer tiles hold one: until 2026-12-28 the row dug bowls alone, so that limit held for nothing)
	var near: Vector3 = _close_by()
	var had: bool = WorldTrench.on()
	WorldTrench.setOn(true)
	RenderTileField.cut_tell = true
	var parts: Dictionary = {}
	var cut_at: int = -1
	var add := func(k: int) -> void:
		if k == 0:
			_crater(hill, GREAT, 420.0)
		elif k >= 30 and k < 210 and k % 45 == 30:   # four more as great
			_crater(_near(hill, 500.0 * float(k / 45), 260.0), GREAT * (1.0 - 0.05 * float(k / 45)), 400.0)
		elif k >= 60 and k < 180 and k % 2 == 0:   # a beam's line, a dig every other tick
			var p: Vector3 = _near(hill, -1800.0 + 30.0 * float(k - 60), -200.0)
			WorldStore.add(S, p.x, p.y, p.z, 150.0, 45.0, 0.0, 1.0, 0, 0, S.T, 0)
			if near != Vector3.ZERO:   # ... and a slide's trench beside the fight, piece by piece
				var a: Vector3 = _near(near, -900.0 + 15.0 * float(k - 60), 0.0)
				var b: Vector3 = _near(near, -900.0 + 15.0 * float(k - 58), 0.0)
				WorldStore.addTrench(S, [a.x, a.y, a.z], [b.x, b.y, b.z], 80.0, 150.0, S.T, 0)
	for k in range(6000):
		add.call(k)
		var n: int = fd.sets
		_frame(true)
		if fd.cut_us > cut:
			cut = fd.cut_us
			cut_at = k
			parts = fd.cut_parts
		if fd.sets != n:
			show = maxi(show, fd.fill_us)
		elif fd.fill_us - maxi(fd.given_us, fd.cut_us) > most:   # (what's cut at once has its own limit)
			most = fd.fill_us - maxi(fd.given_us, fd.cut_us)
			at = "frame %d" % k
		if k > 210 and _rest():
			done = k
			break
	if done < 0:
		print("     after 6000 frames there's still this to come: %d tiles to make again, %d held, %d asked for, %d wanted, %d waiting to be shown%s%s" % [fd._rebake.size(), fd._held.size(), fd._ask_list.size(), fd._wanted.size(), fd._pending.size(),
				", one half made" if fd._job_key >= 0 else "", ", a set open" if fd._set_open else ""])
		for k in range(6000, 24000):
			_frame(true)
			if _rest():
				print("     ... and it was all in by frame %d" % k)
				break
	_ok(done > 0 and fd.sets - sets0 >= 2, "11. a great crater, four more and a beam's line while it's being made: %d sets, all in by frame %d" % [fd.sets - sets0, done])
	_ok(most <= LONG_US and show <= SHOW_US, "... the most a frame's work went past its slice %d us, at %s (%d at most), and all of one that shows a set %d (%d at most)" % [most, at, LONG_US, show, SHOW_US])
	WorldTrench.setOn(had)
	RenderTileField.cut_tell = false
	_ok(cut > 0, "... the grooves are cut in the frame they came%s" % ("" if near != Vector3.ZERO else "; no ground near enough to hold a trench was found"))
	print("     they took %d of it at most, COUNTED, not measured: %d for each point a groove is tried on (not judged, the EP, 2026-12-28: row 17 measures what a frame costs)" % [cut, RenderLook.TILE_STEADY_CUT_US])
	print("     that was in frame %d: %s" % [cut_at, _said(parts)])


func _said(parts: Dictionary) -> String:
	var out: PackedStringArray = []
	for what in parts:
		out.append("%s %d (%d times)" % [what, parts[what][0], parts[what][1]])
	return ", ".join(out) if not out.is_empty() else "nothing was cut"


## 17. A slide of 45 frames along 1,800 units beside the fight: two pieces a frame, 20 units each and 300 wide, and nine in the frame it stops (what trench.json's slides dig); alone, and while a great crater's
## ground is being made. The whole frame is timed: the match, the ground, the picture's own sums (headless: no graphics card in it). The pieces are laid by hand: what the match itself does for a slide isn't in it.
## Five ways, turn about: no slide; today's; today's AGAIN (what the measure makes of nothing: no figure here is worth more than that one); closed edges as they were (every edge of a tile gone over, what touches it
## worked out at the first blow); closed edges now. Of each frame the least of the runs.
const REAL_WAYS: Array = ["no slide", "today", "today again", "closed edges, the long way", "closed edges"]

func _real_way(w: int, once: bool) -> void:
	RenderTileGround.rims = w >= 3
	RenderTileField.cut_once = once and w >= 3
	RenderTileRims.lean = w != 3


func _real(hill: Vector3, spare: Array) -> void:
	var near: Vector3 = _close_by()
	_ok(near != Vector3.ZERO, "17. ground beside the fight that holds a trench")
	if near == Vector3.ZERO:
		return
	var had: bool = WorldTrench.on()
	var once: bool = RenderTileField.cut_once
	var lean: bool = RenderTileRims.lean
	WorldTrench.setOn(true)
	RenderTileField.cut_tell = true
	RenderFrameParts.on = true
	var known: Dictionary = {}   # what touches each tile, as the closed edges of now have it from the frames in which the tiles were made
	for busy in [false, true]:
		var from: int = 30 if busy else 4
		var long: int = from + 60
		var least: Array = []
		var parts: Array = []        # by way and frame: part -> the least of the runs
		for w in range(REAL_WAYS.size()):
			least.append([])
			parts.append([])
			for k in range(long):
				least[w].append(1 << 40)
				parts[w].append({})
		for turn in range(REAL_WAYS.size() * (REAL_RUNS + 1)):   # (the first of each isn't counted: the scripts and the tables warm up)
			var w: int = turn % REAL_WAYS.size()
			_real_way(w, once)
			if w == 4:
				RenderTileRims._rounds = known
			_back(spare)
			if w == 3:
				RenderTileRims._rounds = {}   # (it had them from the first blow on: here in every run, or the least would leave that out)
			for k in range(long):
				if busy and k == 0:
					_crater(hill, GREAT, 420.0)
				var q0: int = 2 * (k - from)
				for q in range(q0, q0 + (2 if k < from + 45 else 9) if w > 0 and k >= from and k <= from + 45 else q0):
					var a: Vector3 = _near(near, -900.0 + 20.0 * float(q), 0.0)
					var b: Vector3 = _near(near, -900.0 + 20.0 * float(q + 1), 0.0)
					WorldStore.addTrench(S, [a.x, a.y, a.z], [b.x, b.y, b.z], 80.0, 150.0, S.T, 0)
				RenderFrameParts.us = {}
				var t0: int = Time.get_ticks_usec()
				_frame(true)
				var us: int = Time.get_ticks_usec() - t0
				if turn < REAL_WAYS.size():
					continue
				least[w][k] = mini(least[w][k], us)
				var p: Dictionary = RenderFrameParts.us
				p["... of it the match's own step"] = int(main.host.tick_usec)
				p["... grooves, all of them"] = fd.cut_real_us
				var top: int = 0
				for what in p:
					if not (str(what).begins_with("-") or str(what).begins_with("...")):
						top += int(p[what])
				p["what no part holds"] = us - top
				for what in p:
					parts[w][k][what] = mini(int(parts[w][k].get(what, 1 << 40)), int(p[what]))
		var name: String = "a slide's trench%s" % (" while a great crater's ground is being made" if busy else "")
		var frames: Array = range(from, from + 46)
		var none: Array = _against(least[1], least[2], frames)
		_ok(none[0] <= REAL_MORE_US, "17. %s, MEASURED on this machine: can it be read at all? today's against today's again, the frame that got dearer the most got %d us dearer (%d at most, or nothing below counts); the five most %s; the middle one %d; the whole slide %d" % [
				name, none[0], REAL_MORE_US, none[1], none[2], none[3]])
		for w in [3, 4]:
			var got: Array = _against(least[1], least[w], frames)
			var said: String = "%s: the frame that got dearer the most got %d us dearer than today's (%d at most), %d frames after the slide began; the five most %s; the middle one %d; the whole slide %d" % [
					REAL_WAYS[w], got[0], REAL_MORE_US, got[4] - from, got[1], got[2], got[3]]
			if w == 4:
				_ok(got[0] <= REAL_MORE_US, "17. ... " + said)
			else:
				print("     " + said)
		var cost: Array = _against(least[0], least[1], frames)
		print("     what a slide costs today, against the same frames without one: %d us at most, the middle one %d, the whole slide %d" % [cost[0], cost[2], cost[3]])
		print("     the parts of a frame, us, each the middle one of the slide's 46 and its dearest (a line with a dash is inside THE GROUND):")
		var whats: Array = parts[4][from + 1].keys()
		whats.append("ALL")
		for what in whats:
			var line: PackedStringArray = []
			for w in range(REAL_WAYS.size()):
				var of: Array = []
				for k in frames:
					of.append(least[w][k] if what == "ALL" else int(parts[w][k].get(what, 0)))
				of.sort()
				line.append("%s %d / %d" % [REAL_WAYS[w], of[23], of[45]])
			print("       %-42s %s" % [what, "; ".join(line)])
	RenderFrameParts.on = false
	RenderFrameParts.us = {}
	RenderTileField.cut_tell = false
	RenderTileField.cut_once = once
	RenderTileRims.lean = lean
	RenderTileGround.rims = "--rims" in OS.get_cmdline_user_args()
	WorldTrench.setOn(had)
	_back(spare)


## b's frames against a's: [the most one got dearer, the five most, the middle one, all of them together, which frame it was].
func _against(a: Array, b: Array, frames: Array) -> Array:
	var by: Array = []
	var all: int = 0
	var at: int = frames[0]
	for k in frames:
		by.append(int(b[k]) - int(a[k]))
		all += int(b[k]) - int(a[k])
		if int(b[k]) - int(a[k]) > int(b[at]) - int(a[at]):
			at = k
	by.sort()
	var top: Array = by.slice(-5)
	top.reverse()
	return [by[-1], top, by[by.size() / 2], all, at]


func _in_picture(key: int) -> bool:
	for keys in fd._live.values():
		if keys.has(key):
			return true
	return false


## Row 18's two runs, frame by frame: [the frames whose ground differs, what differs]. Ground differs where a tile both runs hold isn't the same to the bit, or a tile the picture uses is there in one of them alone. A tile
## out of the picture that only one of them still keeps is said, and not counted: which of those are kept goes by where the camera has been before.
func _two_runs(a: Array, b: Array, a_ends: Array, b_ends: Array) -> Array:
	var bad: int = 0
	var first: int = -1
	var tiles: Dictionary = {}      # both have it, and it differs -> how many frames
	var parts: Array = [0, 0, 0, 0]
	var alone: Dictionary = {}      # only one has it, in the picture
	var kept: Dictionary = {}       # ... and out of it
	for k in range(a.size()):
		var other: bool = false
		for key in a[k]:
			var u: Array = a[k][key]
			if not b[k].has(key):
				if u[4]:
					alone[key] = true
					other = true
				else:
					kept[key] = true
				continue
			var v: Array = b[k][key]
			var same: bool = true
			for q in range(4):
				if u[q] != v[q]:
					parts[q] += 1
					same = false
			if not same:
				tiles[key] = int(tiles.get(key, 0)) + 1
				other = true
		for key in b[k]:
			if not a[k].has(key):
				if b[k][key][4]:
					alone[key] = true
					other = true
				else:
					kept[key] = true
		if other:
			bad += 1
			first = k if first < 0 else first
	for e in range(2):
		var worst: Array = [0.0, 0.0, 0.0, 0.0]
		var points: int = 0
		var where: int = -1
		for key in a_ends[e]:
			if b_ends[e].has(key):
				for q in range(4):
					var x: Variant = a_ends[e][key][q]
					var y: Variant = b_ends[e][key][q]
					if x.size() != y.size():
						worst[q] = INF
						continue
					for p in range(x.size()):
						var d: float = absf(float(x[p]) - float(y[p]))
						points += 1 if d > 0.0 and q == 0 else 0
						if q == 0 and d > worst[0]:
							where = key
						worst[q] = maxf(worst[q], d)
		if worst.max() > 0.0:
			print("     in the %s frame: %d points stand otherwise, by %.6f units at most (level %d, %s); the grooves by %.6f at most, the ground's kind and shade by %.0f, the water by %.6f (inf: one run has it and the other none)" % [
					["first", "last"][e], points, worst[0], (where >> 3) & 7 if where >= 0 else -1, "in the picture" if where >= 0 and _in_picture(where) else "out of it or none", worst[1], worst[2], worst[3]])
	return [bad, "%d tiles that both have differ%s, %d in the picture that one lacks, %d out of the picture that one no longer keeps%s" % [
			tiles.size(), " (height %d times, grooves %d, kind %d, water %d)" % parts if not tiles.is_empty() else "", alone.size(), kept.size(), "; first in frame %d" % first if first >= 0 else ""]]


## 18. The short way with the edges (RenderTileRims.lean) leaves the same ground as the long one, to the bit, in every tile after every frame of a slide that a great crater falls into; and what working out ahead costs and holds.
## edges false: row 23, the long way twice with the closed edges off, and nothing more.
func _lean(hill: Vector3, spare: Array, edges: bool = true) -> void:
	var near: Vector3 = _close_by()
	var had: bool = WorldTrench.on()
	var lean: bool = RenderTileRims.lean
	WorldTrench.setOn(true)
	RenderTileGround.rims = edges
	var aside: float = 0.01 if "--laid-aside" in OS.get_cmdline_user_args() else 0.0
	var runs: Array = []
	var ends: Array = []   # the ground itself, in each run's first frame and its last
	var bits: int = 0
	var laid: Array = []   # the pieces' ends, worked out once: from frame to frame the camera still comes to rest, and what's laid by it lay a ten-thousandth of a unit elsewhere in each run
	for q in range(181 if near != Vector3.ZERO else 0):
		var e: Vector3 = _near(near, -900.0 + 20.0 * float(q), 0.4 * float(q))
		laid.append([e.x, e.y, e.z])
	for w in range(4 if edges else 3):   # one that isn't counted (the tiles of the first run come afresh); the long way, the long way again (the row's own steadiness), the short one
		RenderTileRims.lean = w == 3
		_back(spare)
		var got: Array = []
		var whole: Array = []
		for k in range(110):
			if k == 20:
				_crater(hill, GREAT, 420.0)
			if k == 60:
				_crater(near, RAD, DEEP)
			for q in range(2 * k, 2 * k + (2 if near != Vector3.ZERO and k < 90 else 0)):
				if aside > 0.0:
					for e in [q, q + 1]:
						var at: Vector3 = _near(near, -900.0 + 20.0 * float(e) + aside * float(w), 0.4 * float(e))
						laid[e] = [at.x, at.y, at.z]
				WorldStore.addTrench(S, laid[q], laid[q + 1], 80.0, 150.0, S.T, 0)
			_frame(true)
			if w == 3 and k == 50 and "--one-bit" in OS.get_cmdline_user_args():
				for q in fd._layer:
					if _in_picture(q):
						fd._hs[int(fd._layer[q])][0] += 0.01
						break
			var all: Dictionary = {}   # tile -> [its ground's four parts, whether the picture uses it]
			var full: Dictionary = {}
			for key in fd._layer:
				var lay: int = int(fd._layer[key])
				all[key] = [hash(fd._hs[lay]), hash(fd._gs[lay]), hash(fd._cs[lay]), hash(fd._wets[lay]), _in_picture(key)]
				bits += 1 if w == 3 else 0
				if k == 0 or k == 109:
					full[key] = [fd._hs[lay].duplicate(), fd._gs[lay].duplicate(), fd._cs[lay].duplicate(), fd._wets[lay].duplicate()]
			got.append(all)
			if not full.is_empty():
				whole.append(full)
		runs.append(got)
		ends.append(whole)
	var steady: Array = _two_runs(runs[1], runs[2], ends[1], ends[2])
	if not edges:
		var dug: int = 0   # tiles the slide and its craters changed: with none, "the same" would say nothing
		for key in runs[1][0]:
			dug += 1 if runs[1][109].has(key) and runs[1][109][key][0] != runs[1][0][key][0] else 0
		_ok(near != Vector3.ZERO and dug >= 3 and not RenderTileGround.rims and steady[0] == 0, "23. the same slide twice with the closed edges off: %d of %d frames have other ground, by every bit of every tile (%d tiles dug by the end, 3 at least); %s" % [steady[0], runs[1].size(), dug, steady[1]])
		RenderTileRims.lean = lean
		RenderTileGround.rims = "--rims" in OS.get_cmdline_user_args()
		WorldTrench.setOn(had)
		_back(spare)
		return
	var off: Array = _two_runs(runs[2], runs[3], ends[2], ends[3])
	_ok(near != Vector3.ZERO and steady[0] == 0, "18. with closed edges on, a slide of 90 frames over the tiles' edges, a great crater and another in the middle of it, twice the same way: %d of %d frames have other ground; %s" % [steady[0], runs[0].size(), steady[1]])
	_ok(off[0] == 0 and bits > 1000, "... and with only the edges a groove reaches gone over: %d of %d frames have other ground, by every bit of every tile (%d looked at); %s" % [off[0], runs[0].size(), bits, off[1]])
	# what it costs ahead, and holds
	RenderTileRims.lean = true
	var keys: Array = fd._layer.keys()
	RenderTileRims._rounds = {}
	var m0: int = OS.get_static_memory_usage()
	var one: Array = []
	for key in keys:
		var t0: int = Time.get_ticks_usec()
		RenderTileRims._round(int(key))
		one.append(Time.get_ticks_usec() - t0)
	var m1: int = OS.get_static_memory_usage()
	one.sort()
	var each: float = float(m1 - m0) / float(maxi(keys.size(), 1))
	print("     what touches a tile: %d us to work out in the middle, %d at most, %d of them a frame; %.1f thousand bytes each, %.1f million for the %d tiles there are and %.1f for the %d kept at most" % [
			one[one.size() / 2], one[-1], RenderLook.TILE_ROUNDS, each / 1000.0, float(m1 - m0) / 1.0e6, keys.size(), each * float(RenderLook.TILE_ROUNDS_KEPT) / 1.0e6, RenderLook.TILE_ROUNDS_KEPT])
	# and flat out over new ground: 300 frames, the ground's own work in each, the long way and the short one
	var x0: float = _stood[0].x if not _stood.is_empty() else S.fighters[0].x
	var stood: Array = _stood.duplicate()
	for w in range(2):
		RenderTileRims.lean = w == 1
		var work: Array = []
		var ahead: Array = []
		for k in range(300):
			for i in range(_stood.size()):
				_stood[i] = Vector2(SimWrap.wrap(stood[i].x + FLAT_OUT * float(k + 1 + 300 * w)), stood[i].y)
			_frame(true)
			ahead.append(RenderTileRims.ahead_us)
			work.append(RenderTileRims.ahead_us + RenderTileRims.seal_us)
		work.sort()
		ahead.sort()
		print("     flat out over new ground, %.0f units a frame, %s: the edges' work %d us in the middle and %d at most, of it ahead of time %d and %d" % [FLAT_OUT, ["the long way", "the short way"][w], work[150], work[299], ahead[150], ahead[299]])
	_stood = stood
	RenderTileRims.lean = lean
	RenderTileGround.rims = "--rims" in OS.get_cmdline_user_args()
	WorldTrench.setOn(had)
	if stands:
		_stand()
	_back(spare)


func _run() -> void:
	await process_frame
	main.started = true
	# (the planet doesn't turn by itself, or two runs of one row stand at different houses: row 16 turns it)
	var setup: Dictionary = {"planet": planet, "intro": "skip", "horde": false, "swing": "full" if "--turning" in OS.get_cmdline_user_args() else "off"}
	if size != "":
		setup["planetSize"] = size
	main.start_match(4, {"p1": fights, "p2": fights}, setup)
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	RenderTileGround.rims = RenderTileGround.rims or "--rims" in OS.get_cmdline_user_args()   # (a tile is never drawn from wider points then: row 10 has only the holes to look for)
	for k in range(120):
		_frame(true)
	tg = main.pane._tiles
	fd = tg.field
	print("     run on planet %d, %s: %.0f units from its middle to the sea, %d wide tiles to a side, the planets' kind %d" % [planet, size if size != "" else "no size named", SimField.R, RenderTileField.LEVEL0, WorldClimate.genNow()])
	print("     run with: closed edges %s, swingLine %s, %s" % ["on" if RenderTileGround.rims else "off", "on" if RenderTileGround.swing_line else "off", "the computer playing both" if fights else "nobody playing"])
	_ok(fd.field_world and WorldCraters.globeFlatten(), "the planet's own ground, with craters that level it (they only cut: %s)" % WorldCraters.globeCutOnly())
	_settle()
	for f in S.fighters:
		_stood.append(Vector2(f.x, f.y))
	if stands:
		_stand()   # (the hill is looked for from where the camera comes to rest, or the rows dig out of its picture)
	var hill: Vector3 = _hill()
	if stands and not _hill_good():
		hill = _go_to_hill()
	if not _hill_good():
		_ok(false, "no dry hillside of %.0f units to be seen anywhere along the line: nothing here can be checked on this planet, and no row was run" % HILL_LEAST)
		print("GROUND GAP: %d check(s) failed" % fails)
		quit(1)
		return
	_ok(true, "a hill was found: %.0f units (%.0f at least)" % [_hill_high, HILL_LEAST])
	var reach: float = 1.6 * RAD
	var first: Array = _look(hill, reach)
	_ok(first[0] == 0, "no hole before anything is dug (the largest step %.1f)" % first[2])
	var spare: Array = [S.store.duplicate(), int(S.storeN), int(S.storeHash)]
	if _only(1):
		_crater(hill)
		var took: int = _watch("1. a crater on the hill, paused", hill, reach, false)
		_ok(took > 0, "... its tiles come")
		print("     its tiles are in after %d frames at the least slice (not judged: what's seen till then is row 9)" % took)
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
		_let_go()   # the fine tiles round the hill: they come while the crater's ground is being made
		_crater(hill)
		_watch("5. tiles that come while the ground is being made", hill, reach, false, Callable(), 20000, STUCK)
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
		if stands:
			_stand()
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
	if "--only=19" in OS.get_cmdline_user_args():
		_feet(spare)
	if "--only=16" in OS.get_cmdline_user_args():   # (only when it's asked for: nobody has said yet what it must show)
		_pause(2, 1.0 / 60.0, false, true)
		S.swing.motion = "off"
		_back(spare)
	if "--only=17" in OS.get_cmdline_user_args():
		_real(hill, spare)
	if _only(18):
		_lean(hill, spare)
	if _only(23):
		_lean(hill, spare, false)
	if _only(13) or _only(14):
		var had: bool = WorldTrench.on()
		WorldTrench.setOn(true)   # (so the rows run whatever the data has)
		if stands:
			_stand()   # (row 12 leaves the two at a house: the place is looked for from where the row will look at it)
		_old_trench(_close_by(), spare)
		WorldTrench.setOn(had)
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


## How far apart two of them are, for the line that says what changed.
func _how_far(a: Variant, b: Variant) -> String:
	if typeof(a) != typeof(b):
		return "not there before"
	match typeof(a):
		TYPE_FLOAT, TYPE_INT:
			return "%.6f" % absf(float(a) - float(b))
		TYPE_TRANSFORM3D:
			return "%.4f units" % (a.origin as Vector3).distance_to(b.origin)
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4:
			return "%.4f" % (a - b).length()
		TYPE_ARRAY, TYPE_PACKED_VECTOR4_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_FLOAT32_ARRAY:
			for i in range(mini(a.size(), b.size())):
				if not _alike(a[i], b[i]):
					return "%s in its place %d" % [_how_far(a[i], b[i]), i]
			return "%d places more" % (a.size() - b.size())
	return "%s, not %s" % [a, b]


## The planet's direction at a place in the view's own chart (RenderTileGround.chart the other way round): x along the line, y toward the lens.
func _dir_of(p: Vector2) -> Vector3:
	var l: float = p.length()
	if l < 1.0e-6:
		return tg._pv
	var q: float = l / tg._reff
	return tg._pv * cos(q) + (tg._hd * p.x + tg._sd * p.y) * (sin(q) / l)


## The ground as it's drawn at 60 places between the fight's line and the lens: [its height, how many pixels a unit is there at 1,200 lines].
func _front() -> Array:
	var out: Array = []
	var rig = main.pane.cam_rig
	for a in range(5):
		for b in range(12):
			var z: float = rig.dist * (0.05 + 0.15 * float(a))
			var x: float = rig.half_width(main.pane.get_viewport().get_visible_rect().size.x) * (float(b) / 5.5 - 1.0) * (1.0 - z / rig.dist)
			var h: float = tg.surface_at(S, _dir_of(Vector2(x, z)))
			out.append([0.0 if is_nan(h) else h, 600.0 / tan(deg_to_rad(rig.fov * 0.5)) / maxf(rig.dist - z, 100.0)])
	return out


## 12. A crater beside a house, `ticks` ticks of play in frames of dt, then a pause. in_it: the crater comes under them, and their feet may not be in the drawn ground in the pause, else beside it, and it's half open.
func _pause(ticks: int, dt: float, in_it: bool, turning: bool = false) -> void:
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
	var keep: Array = _stood   # (or _frame puts them back where the rows began, a long way from this house: so it was from gap-rows-4 till 2026-12-28)
	_stood = []
	for k in range(90):   # the two at its door, and the camera with them
		for i in range(2):
			var f = S.fighters[i]
			f.x = SimWrap.wrap(float(b.g.x) + (300.0 * i if in_it else -1000.0 - 200.0 * i))
			f.y = WorldTerrain.groundY(S, f.x)
		_frame(true)
	_settle()
	RenderTileGround.pause_still = not before
	if turning:
		S.swing.motion = "full"
		_ok(SimSwing.ask(S, DirSwing.tipAsk(70.0, float(S.fighters[0].x))), "16. the match turns the planet")
		for k in range(20):
			_frame(true)
	_crater(fd.dir_at(float(b.g.x) + 260.0, clampf(float(b.g.z), -300.0, 300.0) if in_it else float(b.g.z), S.frame))   # (under their feet, however far from the line the house stands)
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
	var by: Dictionary = {}
	var in_turn: bool = S.swing != null and S.swing.active
	var land: Array = _front()
	var most: float = 0.0
	var when: int = -1
	var under: Array = [0, 0.0, 0]   # the two in the crater: the readings with feet under the drawn ground, how deep at most, and those with no ground in the picture there
	for k in range(120):
		main.frame(dt)
		for i in range(2 if in_it else 0):
			var u: Array = _under_him(i)
			if is_nan(u[1]):
				under[2] += 1
			elif u[1] - u[0] > FEET_UNDER:
				under[0] += 1
				under[1] = maxf(under[1], u[1] - u[0])
		var front: Array = _front()
		for q in range(front.size()):
			var px: float = absf(front[q][0] - land[q][0]) * front[q][1]
			if px > most:
				most = px
				when = k + 1
		land = front
		var now: Dictionary = _shown()
		for n in now:
			if not _alike(now[n], was.get(n)):
				changed[n] = int(changed.get(n, 0)) + 1
				by[n] = "frame %d, by %s" % [k + 1, _how_far(now[n], was.get(n))] if not by.has(n) else by[n]
		was = now
	for n in by:
		print("     %s: first in %s of the pause" % [n, by[n]])
	print("     the ground from the line to the lens moved by at most %.2f pixels at 1,200 lines in one of those frames%s (its line is read %s)" % [most, "" if when < 0 else ", in frame %d" % when,
			"in every frame of a turn" if RenderTileGround.swing_line else "every %d frames in a turn: swingLine is off" % RenderLook.TILE_PROFILE_FRAMES])
	var held: float = tg._clock - float(tg._cb[tg._cb.size() - 1][6])
	RenderTileGround.pause_still = false
	var far: float = maxf(absf(SimWrap.sdx(float(b.g.x), float(S.fighters[0].x))), absf(SimWrap.sdx(float(b.g.x), float(S.fighters[1].x))))
	_ok(far <= 2400.0, "... the two stand %.0f along from that house at most (2400 allowed)" % far)
	_ok(in_turn or not turning, "... and the planet %s" % ("was still turning as the pause came" if in_turn else "wasn't turning"))
	_ok(was.size() > 60 and changed.is_empty() and (in_it or half < RenderLook.TILE_BOWL_OPEN) and held == half, "%d. a pause %d ticks after a crater beside house %d (%.0f uneven there), at %d frames a second: the bowl %.0f%% of its way open and held, %d things looked at in each of 120 frames, the planet %s, changed (places by more than 0.01 of a unit, numbers at all): %s" % [16 if turning else 12, main.host.ticks - t0, b.idx, up, roundi(1.0 / dt), minf(100.0 * half / RenderLook.TILE_BOWL_OPEN, 100.0), was.size(), "turning" if in_turn else "still", changed if not changed.is_empty() else "none"])
	if in_it:   # (till 2026-12-28 the row asked for a bowl that's whole at once here. It is under a body that stands in it, and opens under one in the air: what's seen is whether his feet are in the ground)
		_ok(under[0] == 0 and under[2] == 0, "... and in that pause nobody's feet are under the drawn ground: %d of 240 readings, %.1f units at most (%d with no ground in the picture there)" % [under[0], under[1], under[2]])
	for k in range(ceili(RenderLook.TILE_BOWL_OPEN * 60.0) + 1):
		_frame(true)
	_ok(tg._clock - float(tg._cb[tg._cb.size() - 1][6]) >= RenderLook.TILE_BOWL_OPEN, "... and it opens the rest of the way once play goes on")
	_stood = keep


## 19. Whose feet are under the drawn ground after a crater under him, how deep and for how many frames.
func _feet(spare: Array) -> void:
	for blow in FEET_BLOWS:
		var rad: float = blow[1]
		var worst: float = 0.0
		var whose: String = "none"
		var frames: int = 0
		var least: float = INF    # how far the drawn ground went down under him, in the case where it went least
		var gone: int = 0
		for fall in FEET_FALLS:
			var keep: Array = _stood
			if stands:
				_stand()
			_stood = []   # (nobody is held in place from here)
			var f = S.fighters[0]
			var x0: float = keep[0].x if not keep.is_empty() else float(f.x)
			for k in range(8):   # he stands, or hangs, till the crater comes
				f.x = x0
				f.y = WorldTerrain.groundY(S, x0) + float(fall[1])
				f.vx = 0.0
				f.vy = 0.0
				_frame(true)
			f.x = x0
			f.y = WorldTerrain.groundY(S, x0) + float(fall[1])
			f.vy = float(fall[2])
			var g0: float = _under_him(0)[1]
			_crater(fd.dir_at(x0, float(f.z) if "z" in f else 0.0, S.frame), rad, float(blow[2]))
			var low: float = g0
			var deep: float = 0.0
			var late: int = 0
			for k in range(FEET_FRAMES):
				_frame(true)
				var u: Array = _under_him(0)
				if is_nan(u[1]):
					gone += 1
					continue
				low = minf(low, u[1])
				if u[1] - u[0] > FEET_UNDER:
					late += 1
					deep = maxf(deep, u[1] - u[0])
			least = minf(least, g0 - low)
			frames += late
			print("     %s, %s: his feet under the drawn ground in %d of %d frames, %.1f units at most; the ground went down %.0f under him; he ends %s, %.0f over the match's ground" % [blow[0], fall[0], late, FEET_FRAMES, deep, g0 - low,
					str(f.state), float(f.y) - WorldTerrain.groundY(S, float(f.x))])
			if deep > worst:
				worst = deep
				whose = fall[0]
			_stood = keep
			_back(spare)
		_ok(gone == 0 and least > 0.5 * float(blow[2]), "19. %s under him: the ground he's over is in the picture in every frame (%d without it) and goes down %.0f units at least" % [blow[0], gone, least])
		_ok(frames == 0, "... and his feet are never under it: %d frames, %.1f units at most (%s)" % [frames, worst, whose])


## The first of the two as drawn: [how high his feet are, how high the ground is there].
func _under_him(i: int) -> Array:
	var v = main.pane.fighter_views[i]
	var wx: float = SimWrap.wrap(main.pane.view_cam_x + v.position.x)
	var at: Array = Drawn.at(S, main.pane, tg, fd, Drawn.under(main.pane, tg, wx, v.depth))
	return [Drawn.feet(main.pane, i, wx, v.depth), float(at[0]) if not at.is_empty() else NAN]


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
	if "--no-skirts" in OS.get_cmdline_user_args():
		for o in range(15, tg._drawn * 16, 16):   # (the level stays, the skirt goes: RenderTileGround's own words)
			tg._buf[o] = floorf(tg._buf[o] / 16.0) * 16.0
	var r: Array = _look(tg._pv, 6000.0)
	RenderTileField.steady_slice = RenderLook.TILE_FILL_US
	_ok(gone > 0 and (tg.stand_ins > 0 or RenderTileGround.rims) and r[0] == 0, "10. tiles still to come beside finished ones, nothing dug: %d holes (%d drawn from wider points; the largest step between two tiles %.0f, %.0f past the skirt)" % [r[0], tg.stand_ins, r[2], maxf(r[1], 0.0)])
	_settle()
	r = _look(tg._pv, 6000.0)
	_ok(tg.stand_ins == 0 and r[0] == 0, "... and once they're made: %d holes, %d drawn from wider points" % [r[0], tg.stand_ins])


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
	var lev := PackedInt32Array()   # the level of the tile each was read on
	for d in at:
		var got: Array = Drawn.at(S, main.pane, tg, fd, d)
		out.append(float(got[3]) if not got.is_empty() else NAN)
		lev.append(int(got[1]) if not got.is_empty() else -1)
	_levels[hash(out)] = lev
	return out


## The records from number `from` on that this row didn't put there: the match runs in it, and a body that lands digs too. own: a kind that's the row's.
func _others(from: int, what: String, own: int = -1) -> int:
	var n: int = 0
	for k in range(from, int(S.storeN)):
		var o: int = k * WorldStore.STRIDE
		var kd: int = int(S.store[o])
		var line_: bool = kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR   # (a groove's depth and half width stand elsewhere in its record than a crater's: a body's own trench is one of these too, so the kind alone doesn't say whose it is)
		var deep: float = S.store[o + 7] if line_ else S.store[o + 5]
		var wide: float = S.store[o + 8] if line_ else S.store[o + 4]
		if kd == own and is_equal_approx(deep, 80.0) and is_equal_approx(wide, 150.0):
			continue
		n += 1
		if n <= 6:
			print("     dug %s, and not by the row: kind %d, %.0f wide to a side, %.0f deep, by %d" % [what, kd, wide, deep, int(S.store[o + (10 if line_ else 11)])])
	return n


func _plain(at: PackedFloat64Array) -> String:
	var out: PackedStringArray = []
	for v in at:
		out.append("%.0f" % v)
	return " ".join(out) + (" (levels %s)" % str(Array(_levels[hash(at)])) if _levels.has(hash(at)) else "")


## The fine tiles are let go, and made again as the view asks for them.
func _let_go() -> void:
	for k in range(fd._keys.size()):
		var key: int = fd._keys[k]
		if key >= 0 and ((key >> 3) & 7) >= 3:
			fd._layer.erase(key)
			fd._keys[k] = -1
	fd.version += 1
	tg._walk_v = -1


## How long the newest bowl has been opening, in seconds; -1 with none.
func _opening() -> float:
	return tg._clock - float(tg._cb[tg._cb.size() - 1][6]) if not tg._cb.is_empty() else -1.0


## 13 and 14. The same crater twice, on whole ground and on an old trench: frame by frame the ground inside it is the same ground.
func _old_trench(hill: Vector3, spare: Array) -> void:
	_ok(WorldTrench.cutsFromFloor() and hill != Vector3.ZERO, "13. a newer bowl takes the grooves under it, in the data, and there's near ground for it")
	if hill == Vector3.ZERO:
		print("     rows 13 to 15 weren't run: no ground near enough to hold a trench")
		return
	var mid: PackedVector3Array = _middle(hill)
	var line := PackedVector3Array()
	for k in range(41):
		line.append(_near(hill, -900.0 + 45.0 * float(k), 0.0))
	if stands:
		_stand()
	var whole: PackedFloat64Array = _along(mid)
	print("     on whole ground: ", _where(whole))
	if is_nan(whole[5]):
		_ok(false, "13. the crater's middle isn't in the picture: rows 13 to 15 weren't run")
		return
	_let_go()
	_settle()
	var anew: PackedFloat64Array = _along(mid)
	var stale: float = _far(whole, anew)
	if stale > 1.0:
		print("     as the rows before left it: %s; made anew: %s" % [_plain(whole), _plain(anew)])
	_ok(stale <= 1.0, "13. the ground the rows before left there, taken back to where nothing was dug, is the ground as it's made anew, within %.1f units (1 at most)" % stale)
	whole = anew
	var had: int = int(S.storeN)
	_crater(hill)
	var alone: Array = []
	var clock0: Array = []   # how long the newest bowl has been opening, and the sets shown, at each of these frames
	for k in range(OPEN_FRAMES + 4):
		_frame(true)
		alone.append(_along(mid))
		clock0.append([_opening(), fd.sets])
	_settle()
	var end: PackedFloat64Array = _along(mid)
	var others: int = _others(had + 1, "while the crater on whole ground opened")
	_back(spare)
	had = int(S.storeN)
	_dig_trench(line)
	others += _others(had, "while the trench was dug", WorldStore.KIND_TRENCH)
	var open: PackedFloat64Array = _along(mid)
	var deep: float = _far(whole, open)
	var dug: Array = [S.store.duplicate(), int(S.storeN), int(S.storeHash)]
	had = int(S.storeN)
	if stands:
		_stand()
	others += _others(had, "while the two were put back")
	print("     on the trench: ", _where(_along(mid)))
	had = int(S.storeN)
	_crater(hill)
	var most: float = 0.0
	var at: int = -1
	var clock1: Array = []
	var then: PackedFloat64Array = open
	for k in range(alone.size()):
		_frame(true)
		clock1.append([_opening(), fd.sets])
		var here: PackedFloat64Array = _along(mid)
		var off: float = _past(here, alone, k)
		if off > most:
			most = off
			at = k
			then = here
	_settle()
	var now: PackedFloat64Array = _along(mid)
	var last: float = _far(now, end)
	others += _others(had + 1, "while the crater on the trench opened")
	if most > NEAR_ENOUGH or last > NEAR_ENOUGH:
		if at >= 0:
			print("     at frame %d the bowl had been opening for %.3f s on the trench and %.3f on whole ground, with %d and %d sets shown since its first frame; the ground there: %s against %s" % [at, clock1[at][0], clock0[at][0],
					clock1[at][1] - clock1[0][1], clock0[at][1] - clock0[0][1], _plain(then), _plain(alone[at])])
		print("     along the trench, whole ground: %s; the trench: %s; the crater on whole ground: %s; on the trench: %s" % [_plain(whole), _plain(open), _plain(end), _plain(now)])
	_ok(others == 0, "... and nothing but the row's own digs is in the ground there (%d others)" % others)
	var out_: int = _gone(whole) + _gone(open) + _gone(end) + _gone(now)
	_ok(out_ == 0, "... and every place along it was in the picture each time (%d weren't)" % out_)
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
	# no tick has run since: the host's count of the marks the last tick began with is still the run's before, and the next run's first piece of trench would pass for an old one and be cut a tick early (RenderTileField.new_from)
	main.host._marks0 = int(S.storeN)
	main.host._marks1 = int(S.storeN)
	_settle()
