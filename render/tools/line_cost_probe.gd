extends SceneTree
## What the near ground's line costs while the planet turns: today's sight line and the ramp (RenderNearRamp), in the same turn, on the same machine, in one run. A reading: it can't fail, and it changes nothing.
## Today's line is read inside the frame, so the probe has it read once more after the frame, alike, and times that. The ramp times itself, and each of its parts. Then what one more held line costs, by itself.
## Headless nothing goes to a card: what the table's way there costs, and what a held line costs the card at each corner of the ground, isn't in here.
##   godot --headless --path . --script res://render/tools/line_cost_probe.gd [-- --planets=7,4] [--size=big] [--deg=70]

const FRAMES: int = 240

var main: Node
var tg: RenderTileGround
var S: SimState
var planets: Array = [7, 4]
var size: String = "big"
var deg: float = 70.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planets="):
			planets = Array(a.trim_prefix("--planets=").split(",")).map(func(s: String) -> int: return int(s))
		elif a.begins_with("--size="):
			size = a.trim_prefix("--size=")
		elif a.begins_with("--deg="):
			deg = float(a.trim_prefix("--deg="))
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _frame() -> void:
	main.host.paused = false
	main.host.film_in = [SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)


func _start(planet: int) -> void:
	main.started = true
	main.start_match(4, {"p1": true, "p2": true}, {"planet": planet, "planetSize": size, "planetGen": 3, "intro": "skip", "horde": false})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	for k in range(180):
		_frame()
	tg = main.pane._tiles


## The same line read again as the frame has just read it: microseconds.
func _today() -> int:
	var t0: int = Time.get_ticks_usec()
	tg._profile(S, main.pane.view_cam_x, tg._prof_w, tg._turn_u if tg._turn else NAN)
	return Time.get_ticks_usec() - t0


func _say(what: String, us: Array) -> void:
	if us.is_empty():
		print("   %s: nothing timed" % what)
		return
	us.sort()
	var sum: int = 0
	for v in us:
		sum += int(v)
	print("   %s: %.2f ms a frame on average, %.2f in the middle, %.2f for one in twenty, %.2f at most, over %d frames" % [what, sum / 1000.0 / us.size(), us[us.size() / 2] / 1000.0, us[us.size() * 19 / 20] / 1000.0,
			us[-1] / 1000.0, us.size()])


## The ramp's parts, on average and in its worst three frames.
func _parts(all: Array) -> void:
	if all.is_empty():
		return
	const WHAT: Array = ["reading ahead from the match", "points from the tiles", "their heights now", "the rows", "handing over"]
	var sum: Array = [0, 0, 0, 0, 0]
	var tiles: int = 0
	var own: int = 0
	for e in all:
		for q in range(5):
			sum[q] += int(e[1][q])
		tiles += int(e[2])
		own += int(e[3])
	var say: Array = []
	for q in range(5):
		say.append("%s %.3f" % [WHAT[q], sum[q] / 1000.0 / all.size()])
	print("      its parts on average, ms: %s; a frame reads %.1f points from the tiles and %.1f from the match" % [", ".join(say), float(tiles) / all.size(), float(own) / all.size()])
	var by: Array = []
	for i in range(all.size()):
		by.append([-int(all[i][0]), i])
	by.sort()
	for k in range(mini(3, by.size())):
		var e: Array = all[by[k][1]]
		print("      its worst, number %d: frame %d of the turn, %.2f ms: %s; %d points from the tiles, %d from the match" % [k + 1, by[k][1] + 1, e[0] / 1000.0,
				", ".join(range(5).map(func(q: int) -> String: return "%s %.3f" % [WHAT[q], int(e[1][q]) / 1000.0])), e[2], e[3]])


## What the lines a turn left cost, 0 to 4 of them: the table put together once, and a place's held height asked for once.
func _held_cost() -> void:
	var ramp: RenderNearRamp = tg.ramp
	if ramp == null:
		return
	var had: Array = ramp.held.duplicate()
	var out: Array = []
	for n in range(5):
		ramp.held = []
		for k in range(n):
			var l := RenderNearRamp.Line.new()
			l.p = ramp.line.p
			l.h = ramp.line.h
			l.s = ramp.line.s
			l.u = ramp.line.u
			l.lo = ramp.line.lo
			l.hi = ramp.line.hi
			l.rows = ramp.line.rows.duplicate()
			l.dug = ramp.line.dug
			l.raw = l.bytes()
			ramp.held.append(l)
		ramp._send(n)
		var t0: int = Time.get_ticks_usec()
		for k in range(200):
			ramp._send(n)
		var sent: float = (Time.get_ticks_usec() - t0) / 200.0
		t0 = Time.get_ticks_usec()
		for k in range(1000):
			ramp.hold(1.0e9, tg._dir_of(Vector2(float(k % 40) * 20.0 - 400.0, 100.0 + float(k / 40) * 60.0)), tg._pv, tg._hd, tg._sd, tg.field.R)
		out.append("%d: %.0f and %.1f" % [n, sent, (Time.get_ticks_usec() - t0) / 1000.0])
	ramp.held = had
	ramp._send()
	print("      held lines, millionths of a second for the table and for one place asked: " + "; ".join(out))


func _run() -> void:
	await process_frame
	var t0: int = Time.get_ticks_usec()
	var sum: float = 0.0
	for k in range(1000000):
		sum += sin(float(k))
	print("LINE COST, a fixed sum on this machine: %.0f ms (%.3f)" % [(Time.get_ticks_usec() - t0) / 1000.0, sum])
	for planet in planets:
		for ramped in [false, true]:
			RenderNearRamp.on = ramped
			_start(planet)
			print("LINE COST, planet %d %s (%s ground, %.0f round), a turn of %.0f degrees, %s" % [planet, size, "the planet's own" if tg.field.field_world else "NOT the planet's own", TAU * tg.field.R, deg,
					"the ramp" if ramped else "today's sight line"])
			var asked: bool = SimSwing.ask(S, DirSwing.tipAsk(deg, float(S.fighters[0].x)))
			var us: Array = []
			var parts: Array = []   # [all of it, its five parts, points read from the tiles, points read from the match]
			for k in range(FRAMES):
				var had: Array = [tg.ramp.tiles_read, tg.ramp.reads] if tg.ramp != null else [0, 0]
				_frame()
				if S.swing != null and S.swing.active:
					us.append(tg.ramp.usec if ramped and tg.ramp != null else _today())
					if ramped and tg.ramp != null:
						parts.append([tg.ramp.usec, tg.ramp.parts.duplicate(), tg.ramp.tiles_read - int(had[0]), tg.ramp.reads - int(had[1])])
				elif not us.is_empty():
					break
			if not asked:
				print("   the match refused the turn")
			_say("in the turn", us)
			if ramped:
				_parts(parts)
				_held_cost()
	quit(0)
