extends SceneTree
## A body that comes down beside the fight's line lands on the ground that's drawn there, and never rises as he falls (RenderTileGround.stands; docs/rendering/pending/off-the-line). The match reads his ground on the
## line; the picture draws him where he is, on a hillside maybe 80 units higher. One real fall through the game's own main, on a new planet, and the game's own sums for all the others:
##   0. the stage: a place beside the line where the drawn ground lies 25 to 65 units higher than the match's, and he falls there to the end;
##   1. on the frame he meets the ground, and the next few, his feet are at most BAR units off the ground drawn under him;
##   2. the sums (RenderTileGround.lifted, PaneWorld.roof_share), for five lifts at four depths, through no roof and through houses 100 to 450 high: in the last tick before he hits his lift is whole;
##   3. ... and in no unit of the fall does he rise.
## Falls in a real match are judged by the same sum on the finished picture (RenderTileGround.tell_feet, a test's).
##
##   godot --headless --path . --script res://render/tools/body_fall_check.gd [-- --planet=4 --size=big --asbefore --all]   (--asbefore: the lift as it was; rows 1, 2 and 3 must fail. --all: a line a frame)

const DrawnGround = preload("res://render/tools/drawn_ground.gd")
const BAR: float = 5.0        # units (the EP, 29 December)
const RISE: float = 0.05      # ... and what counts as rising: over the last figure of the sums
const LAST: int = 19          # units over the ground: the most he falls in a tick (1,141 a second, the quickest seen)
const DEPTHS: Array = [-418.0]   # units beside the line: a fall seen on planet 4
const LIFTS: Array = [45.0]      # ... and how much higher the ground there is than on the line, as near as there's a place
const SUM_LIFTS: Array = [-60.0, 20.0, 45.0, 85.0, 130.0]   # the sums' own
const SUM_DEPTHS: Array = [0.0, -185.0, -418.0, 560.0]
const SUM_HOUSES: Array = [0.0, 100.0, 150.0, 200.0, 300.0, 450.0]   # how high the house he came through stands on its own ground; 0: none
const FROM: float = 330.0     # ... and how high over the match's ground he starts

var main: Node
var opt := {"planet": "4", "size": "big"}
var has := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() > 1:
			opt[kv[0]] = kv[1]
		else:
			has[kv[0]] = true
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true
	RenderTileGround.stands = not has.has("asbefore")
	main.start_match(7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": int(opt.planet), "touch": 3, "planetGen": 3, "planetSize": str(opt.size)})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	print("planet %s %s: %d columns, bodies stand on the drawn ground: %s, bodies met in flight: %s" % [opt.planet, opt.size, SimConst.NC, RenderTileGround.stands, S.meetOn])
	var falls: Array = _places(S)
	var bad_hit: int = 0
	var bad_rise: int = 0
	var judged: int = 0
	var asks: int = 0
	var worst: float = 0.0
	var up_most: float = 0.0
	for e in falls:
		var got: Dictionary = _fall(float(e[0]), float(e[1]))
		if got.void != "":
			print("     told: a fall at x %.0f, %.0f beside the line, says nothing: %s" % [e[0], e[1], got.void])
			continue
		judged += 1
		asks += 1 if absf(got.lift) >= 25.0 else 0
		bad_hit += 1 if got.off > BAR else 0
		bad_rise += 1 if got.rise > RISE else 0
		worst = maxf(worst, got.off)
		up_most = maxf(up_most, got.rise)
		print("     told: x %.0f, %.0f beside the line, the ground drawn there %+.0f from the match's: at the hit his feet are %.1f off it; most he rose in a frame %.1f; slowest frame of the fall %.1f units down, the match's %.1f" % [e[0], e[1], got.lift, got.off, got.rise, got.slow, got.own])
	var bad: int = 0
	bad += _row(judged >= 1 and asks >= 1, "0. the stage: %d falls judged of %d places (1 at least), %d of them where the ground differs by 25 units or more (1 at least)" % [judged, falls.size(), asks])
	bad += _row(judged > 0 and bad_hit == 0, "1. his feet on the drawn ground as he hits: %d of %d falls over %.0f units off, the worst %.1f" % [bad_hit, judged, BAR, worst])
	print("     told: he rose in %d of %d falls, by %.1f units in a frame at most" % [bad_rise, judged, up_most])
	var sum: Array = _sums()
	bad += _row(sum[0] >= 100 and sum[1] == 0, "2. the sums: his lift is whole in the last %d units before he hits: %d of %d falls over %.0f units short, the worst %.1f" % [LAST, sum[1], sum[0], BAR, sum[2]])
	bad += _row(sum[0] >= 100 and sum[3] == 0, "3. the sums: he never rises as he falls: he does in %d of %d, by %.2f units for each he falls at most; at the slowest he comes down %.2f for each" % [sum[3], sum[0], sum[4], sum[5]])
	print("BODY FALL: %d check(s) failed" % bad)
	quit(1 if bad > 0 else 0)


## The game's own sums, a unit at a time from 900 up: [falls, those over BAR short in the last tick, the worst, those that rise, the most for a unit fallen, the slowest].
func _sums() -> Array:
	var out: Array = [0, 0, 0.0, 0, 0.0, 1.0e9]
	for up_by in SUM_LIFTS:
		for z in SUM_DEPTHS:
			for house in SUM_HOUSES:
				var roof: float = float(up_by) + float(house) if float(house) > 0.0 else 0.0   # (the house stands on the ground that's drawn there)
				var was: float = INF
				var short: float = 0.0
				var up: float = 0.0
				for k in range(900, -1, -1):
					var over: float = float(k)
					var share: float = 1.0 if roof <= 0.0 else (0.0 if over > roof else PaneWorld.roof_share(roof, over))
					var drawn: float = over + RenderTileGround.lifted(float(up_by), over, float(z)) * share
					if k <= LAST:
						short = maxf(short, absf(drawn - over - float(up_by)))
					if was < INF:
						up = maxf(up, drawn - was)
						out[5] = minf(out[5], was - drawn)
					was = drawn
				out[0] += 1
				out[1] += 1 if short > BAR else 0
				out[2] = maxf(out[2], short)
				out[3] += 1 if up > RISE else 0
				out[4] = maxf(out[4], up)
	return out


func _row(good: bool, what: String) -> int:
	print("%s %s" % ["ok  " if good else "FAIL", what])
	return 0 if good else 1


## A place for every depth and lift: dry land on the line and beside it, no building near, even enough round it that the few units he drifts change nothing.
func _places(S: SimState) -> Array:
	var tf = main.pane.planet.tile_field
	var out: Array = []
	for z in DEPTHS:
		var near: int = 0   # places with a fitting height, and of them those that aren't free: said where there's none
		var best: Array = []
		for _l in LIFTS:
			best.append([1.0e9, 0.0])
		var x: float = 2000.0
		while x < SimConst.W - 2000.0:
			x += 90.0
			var g: float = WorldTerrain.groundY(S, x)
			if g < 80.0:
				continue
			var d: Vector3 = tf.dir_at(x, z, S.frame)
			var h: float = tf._sim_ground(d)
			if h < 80.0 or absf(h - g) > 260.0:
				continue
			for l in range(LIFTS.size()):
				var miss: float = absf(h - g - float(LIFTS[l]))
				if miss < 20.0 and miss < float(best[l][0]):
					near += 1
					if _free(S, tf, x, z, h):
						best[l] = [miss, x]
		var found: int = out.size()
		for b in best:
			if float(b[0]) < 1.0e8:
				out.append([float(b[1]), z])
		print("     told: %.0f beside the line: %d of %d differences of ground have a place; %d places looked at had the height" % [z, out.size() - found, LIFTS.size(), near])
	return out


func _free(S: SimState, tf, x: float, z: float, h: float) -> bool:
	for b in S.buildings:
		if absf(SimWrap.sdx(x, b.x)) < 450.0:
			return false
	for q in [[-60.0, 0.0], [60.0, 0.0], [0.0, -60.0], [0.0, 60.0]]:
		var d: Vector3 = tf.dir_at(SimWrap.wrap(x + float(q[0])), z + float(q[1]), S.frame)
		if absf(tf._sim_ground(d) - h) > 40.0 or WorldField.recordWater(S, d.x, d.y, d.z, h, null, false) > 0.0:
			return false
	return absf(WorldTerrain.groundY(S, SimWrap.wrap(x - 90.0)) - WorldTerrain.groundY(S, x)) < 40.0


## One fall: they stand there till the tiles have come, then he comes down from FROM at what the falls on planet 4 had, 126 across and 940 down a second.
func _fall(x: float, z: float) -> Dictionary:
	var S: SimState = main.host.S
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _k in range(150):
		for f in S.fighters:
			f.ai = null
			f.hp = 100000.0
			f.vx = 0.0
			f.vy = 0.0
			f.state = "free"
		A.x = SimWrap.wrap(x - 260.0)
		A.y = WorldTerrain.groundY(S, A.x)
		D.x = x
		D.z = z
		D.y = WorldTerrain.groundY(S, x)
		_frame()
	D.state = "launched"
	D.launchBy = A
	D.launchT = 1.0
	D.launchTier = 1.0
	D.launchN += 1
	D.launchSpecial = false
	D.slide = 0.0
	D.tumbleT = -1
	D.bounces = 0.0
	D.hopped = false
	D.stateT = 0.0
	D.aimB = -1
	D.jContacts = 0
	D.flightHits = 1   # as one who has met a building on the way: World lets him keep his depth (WorldBrunt.stepZ)
	D.x = x
	D.z = z
	D.y = WorldTerrain.groundY(S, x) + FROM
	D.vx = -126.0
	D.vy = -940.0
	var got := {"void": "", "lift": 0.0, "off": 0.0, "rise": 0.0, "slow": 1.0e9, "own": 0.0}
	var was: float = NAN
	var was_own: float = NAN
	var on: int = 0
	for k in range(60):
		_frame()
		var a: float = main.host.alpha()
		var wx: float = main.host.fighter_x(1, a)
		var at: float = main.host.fighter_z(1, a)
		var pose: Vector3 = main.host.fighter_pose(1, a)
		var g: float = main.host.ground_under(1, a)
		var pw = main.pane
		var tf = pw.planet.tile_field
		var mesh: Array = DrawnGround.at(S, pw, pw._tiles, tf, DrawnGround.under(pw, pw._tiles, wx, at))
		if mesh.is_empty():
			got.void = "no tile is drawn under him"
			return got
		if k >= 3 and absf(at - z) > 2.0 and on == 0:   # (the first frames are still drawn from where he stood, and there the plane's ease had him on his way home: DirPlane)
			got.void = "he drifted from there to %.0f at frame %d, %.0f over the ground, %s" % [at, k, pose.y - g, D.state]
			return got
		var high: float = float(D.y) - WorldTerrain.groundY(S, D.x, D.z)   # (the match's own, this tick: as he lands the picture still has him on the way down, between the last tick and this one)
		if k >= 3 and on == 0 and D.state != "launched" and high > 1.0:
			got.void = "his fall was ended at frame %d, %.0f over the ground in the match: he is %s" % [k, high, D.state]
			return got
		var feet: float = DrawnGround.feet(pw, 1, wx, at)
		if has.has("all"):
			print("     tick %d: %.1f over the match's ground, his feet %.1f over the drawn ground, %s" % [S.tick, pose.y - g, feet - float(mesh[0]), D.state])
		if on == 0 and pose.y - g > 1.0:
			if k >= 2 and not is_nan(was) and pose.y < was_own:   # (from the second frame on: the first is drawn between where he stood and where he starts)
				got.rise = maxf(got.rise, feet - was)
				if was - feet < got.slow:
					got.slow = was - feet
					got.own = was_own - pose.y
			was = feet
			was_own = pose.y
			continue
		if k < 3:
			continue
		if on == 0:
			got.lift = float(mesh[0]) - g
		on += 1
		got.off = maxf(got.off, absf(feet - float(mesh[0]) - maxf(pose.y - g, 0.0)))
		if on >= 4:
			return got
	got.void = "he never met the ground: %.0f over it after 60 frames, %s" % [D.y - WorldTerrain.groundY(S, D.x, D.z), D.state]
	return got


func _frame() -> void:
	main.host.film_in = [SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)
