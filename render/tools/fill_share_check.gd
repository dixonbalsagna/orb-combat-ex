extends SceneTree
## Ground wanted near the camera gets its share of a frame that's on time for the screen, and the least of one that comes late (RenderTileGround._share; docs/rendering/pending/ground-stopgap).
## Until 2026-12-27 a frame had to be under 16,667 millionths of a second for it: on a 60 Hz screen a coin toss, at 59.94 Hz never.
##   Frame times are fed in, a second of each, and the fill is run on the work clock with a tile wanted near the camera: the share the rule gives, and the work the fill did.
##   godot --headless --path . --script res://render/tools/fill_share_check.gd [-- --as-before]   (--as-before: the old rule: must fail)

const FED: int = 60
const SLACK_US: int = 700    # the fill looks at the clock every four points, and sets what stands on a tile that's done

var S: SimState
var fd: RenderTileField
var g: RenderTileGround
var at_x: float = 0.0
var fails: int = 0


func _initialize() -> void:
	RenderTileGround.on_time = not ("--as-before" in OS.get_cmdline_user_args())
	WorldClimate.useGen(3)
	S = SimCore.createSim()
	SimCore.newMatch(S, 1, {"p1": true, "p2": true}, {"horde": false, "planet": 7, "planetGen": 3, "planetSize": "medium", "touch": 3, "intro": false})
	RenderTileField.steady_fill = true
	fd = RenderTileField.new()
	fd.begin(S)
	while not fd.boot(100000):
		pass
	at_x = RenderTileField.middle_x(S) + 8000.0
	_rows()
	print("FILL SHARE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _fresh(hz: float) -> void:
	g = RenderTileGround.new(null, fd)
	g.screen_us = 1.0e6 / hz


## One frame that came dt after the last: the work the fill did, with tiles near the camera wanted that aren't there.
func _frame(dt: int) -> int:
	RenderTileField.steady_fill = false
	var share: int = g._share(dt)
	RenderTileField.steady_fill = true
	var more: Dictionary = {}   # the next four that aren't there: one may be finished on the way
	var x: float = at_x
	while more.size() < 4:
		var k: int = RenderTileField.key_at(fd.dir_at(x, 0.0, S.frame), RenderTileField.LEVELS - 1)
		if not fd.has(k):
			more[k] = true
		elif more.is_empty():
			at_x = x
		x = SimWrap.wrap(x + 100.0)
	for k in more:
		fd.want(k, 100.0 + float(more.size()))
	var t0: int = RenderTileField.clock_us()
	fd.fill(share)
	return RenderTileField.clock_us() - t0


## A second of frames like these, one after another: the least and the most the fill did, over the frames after `skip`.
func _feed(dts: Array, skip: int = 0) -> Array:
	var lo: int = 1 << 40
	var hi: int = 0
	for k in range(FED):
		var did: int = _frame(dts[k % dts.size()])
		if k >= skip:
			lo = mini(lo, did)
			hi = maxi(hi, did)
	return [lo, hi]


func _rows() -> void:
	var near: int = RenderLook.TILE_NEAR_US
	var least: int = RenderLook.TILE_FILL_US
	var whole: int = least * RenderLook.TILE_URGENT_X
	for row in [[60.0, [16600], "16,600"], [60.0, [16667], "16,667"], [60.0, [16700], "16,700"], [59.94, [16684], "16,684 (59.94 Hz)"], [60.0, [13400, 19934], "13,400 and 19,934 in turn (on time, the frame's own work uneven)"],
			[50.0, [20000], "20,000 on a 50 Hz screen"]]:
		_fresh(row[0])
		var r: Array = _feed(row[1], 8)
		_ok(r[0] >= near and r[1] <= near + SLACK_US, "on time, %s: the fill worked %d to %d a frame (%d, and at most %d over)" % [row[2], r[0], r[1], near, SLACK_US])
	_fresh(60.0)
	var late: Array = _feed([20000], 5)
	_ok(late[1] <= least + SLACK_US, "late, 20,000 on a 60 Hz screen: at most %d a frame from the sixth on (its least, %d)" % [late[1], least])
	_fresh(60.0)
	late = _feed([33333], 0)
	_ok(late[1] <= least + SLACK_US, "late, 33,333, every other refresh: at most %d a frame from the first on" % late[1])
	_fresh(144.0)
	var quick: Array = _feed([8000], 30)
	_ok(quick[0] >= whole and quick[1] <= RenderLook.TILE_FILL_MAX_US + SLACK_US, "room to spare, 8,000: %d to %d a frame, the whole share (%d) as before" % [quick[0], quick[1], whole])
	_fresh(60.0)
	_feed([16667])
	var one: int = _frame(33333)
	var after: int = 0
	while after < 200 and _frame(16667) <= least + SLACK_US:
		after += 1
	_ok(one <= least + SLACK_US and after >= RenderLook.TILE_LATE_HOLD - 1 and after < 60, "one missed refresh among frames on time: %d in that frame, and its least for %d more" % [one, after])
