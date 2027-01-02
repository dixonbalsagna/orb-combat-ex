extends SceneTree
## near-ground (docs/camera/near-ground-view.md): the view is never from under the land. Staged land on the real rig, each row beside the rig with the switch
## off, which must show the fault. Nothing here writes the sim but the bodies' places, on matches of its own.
##   godot --headless --path . --script res://render/camera/tests/near_ground_check.gd [-- --fights=N]
## --fights=N: N computer matches as well, counted with the switch off and on (a reading, not a row).

const Read = preload("res://render/camera/tests/near_ground_read.gd")
const VW: float = 1280.0
const VH: float = 720.0
const Y0: float = 1000.0      # the staged country's height

var fails: int = 0
var checks: int = 0
var land: Callable            # (x, z) -> height over Y0, on the staged planet
var theta: float = 0.0        # the world's turn
var pivot: float = 0.0
var moving: PackedFloat64Array = PackedFloat64Array()   # the frame, where a row turns the world round a fighter who flies
var sw: Dictionary = {}
var next: Dictionary = {}     # the turn a launch has asked for, before it starts


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)


func _rest() -> PackedFloat64Array:
	return PackedFloat64Array([1.0, 0.0, 0.0, 0.0, 1.0, 0.0, pivot])


func _frame(_S = null) -> PackedFloat64Array:
	if not moving.is_empty():
		return moving
	return CamPlaces.turned(_rest(), theta)


func _swing(_S = null) -> Dictionary:
	return sw


func _next(_S = null) -> Dictionary:
	return next


## The staged land at x and z on frame f: turned back to the rest frame's own x and z, so a turn carries it round.
func _land_at(_S, f: PackedFloat64Array, x: float, z: float) -> float:
	if not moving.is_empty():   # (by its place on the planet: the point has moved. Near the start only, where a flat map holds)
		var q: PackedFloat64Array = CamPlaces.on_line(f, x)
		var sv: Vector3 = CamPlaces.side(f)
		var c: float = cos(z / CamPlaces.radius())
		var s: float = sin(z / CamPlaces.radius())
		var at: Vector2 = CamPlaces.view_of(_rest(), pivot, [q[0] * c + sv.x * s, q[1] * c + sv.y * s, q[2] * c + sv.z * s])
		return Y0 + float(land.call(at.x, at.y))
	var a: float = CamPlaces.turn_between(_rest(), f)
	var dx: float = SimWrap.sdx(pivot, x)
	return Y0 + float(land.call(dx * cos(a) - z * sin(a), dx * sin(a) + z * cos(a)))


func _match() -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false})
	S.dt = SplitRig.DT
	for _t in range(30):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
	return S


func _rig(S: SimState, on: bool) -> SplitRig:
	var r := SplitRig.new()
	r.near_ground = on
	r.height_tilt = false
	r.landscape = false
	r.angles = false
	r.reset(S, VW, VH)
	return r


func _place(S: SimState, i: int, x: float, up: float = 0.0, vx: float = 0.0) -> void:
	var f = S.fighters[i]
	f.x = SimWrap.wrap(pivot + x)
	f.y = Y0 + up
	f.vx = vx


## Plays `ticks` with bodies(t) placing them, on both rigs: [off, on], each {tally, turns: how often the tilt turned round, most: the most it reached, jolt, step}
func _play(ticks: int, bodies: Callable, from: int = 60) -> Array:
	var S: SimState = _match()
	pivot = S.fighters[0].x
	theta = 0.0
	moving = PackedFloat64Array()
	sw = {}
	next = {}
	bodies.call(S, 0)
	var out: Array = []
	for on in [false, true]:
		out.append({"rig": _rig(S, on), "tally": Read.tally(), "halves": [Read.tally(), Read.tally()], "turns": 0, "dir": 0, "most": -90.0, "step": 0.0, "acc": 0.0, "last": [], "place": 0.0, "size": 0.0, "at": [], "frames": []})
	for t in range(ticks):
		bodies.call(S, t)
		for o in out:
			o.rig.step(S, VW, VH, [])
			var fr: SplitFrame = o.rig.current()
			for i in range(2):
				if fr.shows(i):
					var r: Dictionary = Read.read(S, fr, i)
					if t >= from:
						Read.add(o.tally, r)
						Read.add(o.halves[i], r)
			var p: float = fr.pitch_of(0)
			if not o.last.is_empty():
				var d: float = p - float(o.last[0])
				o.step = maxf(o.step, absf(d))
				o.acc = maxf(o.acc, absf(d - float(o.last[1])))
				var way: int = 0 if absf(d) < 0.005 else int(signf(d))   # (0.3 degrees a second: under that nobody sees it move)
				if way != 0 and way != int(o.dir):
					o.turns += 1
					o.dir = way
				o.last = [p, d]
			else:
				o.last = [p, 0.0]
			o.most = maxf(o.most, p)
			o.at.append([fr.pitch_of(0), fr.pitch_of(1), fr.sep])
		# where the bodies stand and how tall they're drawn, off against on
		var a: SplitFrame = out[0].rig.current()
		var b: SplitFrame = out[1].rig.current()
		if t >= from and a.sep <= 0.001 and b.sep <= 0.001:
			for i in range(2):
				var f = S.fighters[i]
				var pa: Vector2 = a.screen_pos(0, f.x, f.y + CamParams.CHEST)
				var pb: Vector2 = b.screen_pos(0, f.x, f.y + CamParams.CHEST)
				out[1].place = maxf(out[1].place, (pa - pb).length() / VW)
				var ha: float = pa.y - a.screen_pos(0, f.x, f.y + CamParams.CHEST + 30.0).y
				var hb: float = pb.y - b.screen_pos(0, f.x, f.y + CamParams.CHEST + 30.0).y
				out[1].size = maxf(out[1].size, absf(hb / maxf(ha, 0.001) - 1.0))
	return out


func _say(what: String, o: Array) -> void:
	for k in range(2):
		print("%s, %s: %s; most tilt %.1f, turns %d, step %.3f a tick" % [what, "off" if k == 0 else "on", Read.line(o[k].tally), o[k].most, o[k].turns, o[k].step])


## What every row holds the new camera to: no jolt (0.02 degrees a tick is 0.0004 of the width), and the fighters where they were.
func _calm(what: String, o: Dictionary) -> void:
	_ok(o.step <= (CamParams.NG_UP + 0.5) * SplitRig.DT, "%s: the tilt moved %.3f degrees in a tick" % [what, o.step])
	_ok(o.acc <= 0.02, "%s: the tilt's pace changed by %.4f in a tick" % [what, o.acc])
	_ok(o.place <= 0.03, "%s: a fighter stands %.3f of the width from where they stood" % [what, o.place])
	_ok(o.size <= 0.03, "%s: a fighter is drawn %.1f%% another size" % [what, 100.0 * o.size])


func _stand(S: SimState, _t: int) -> void:
	_place(S, 0, -150.0)
	_place(S, 1, 150.0)


func _run_at(v: float) -> Callable:
	return func(S: SimState, t: int) -> void:
		_place(S, 0, -150.0 + v * t / 60.0, 0.0, v)
		_place(S, 1, 150.0 + v * t / 60.0, 0.0, v)


func _initialize() -> void:
	CamPlaces.frame_source = Callable(self, "_frame")
	CamPlaces.swing_source = Callable(self, "_swing")
	CamPlaces.swing_next_source = Callable(self, "_next")
	CamPlaces.land_top_source = Callable(self, "_land_at")
	_open_country()
	_a_bank()
	_a_bank_ahead()
	_hills()
	_halves()
	_a_turn()
	_a_turn_under_a_fighter()
	_too_high()
	_low_shot()
	_again()
	CamPlaces.frame_source = Callable()
	CamPlaces.swing_source = Callable()
	CamPlaces.swing_next_source = Callable()
	CamPlaces.land_top_source = Callable()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fights="):
			_fights(int(a.trim_prefix("--fights=")))
	if fails == 0:
		print("near_ground_check: %d checks passed" % checks)
	else:
		print("near_ground_check: %d of %d checks FAILED" % [fails, checks])
	quit(1 if fails > 0 else 0)


## Flat open country, standing, running, and high up: the picture is today's to the bit.
func _open_country() -> void:
	land = func(_x: float, _z: float) -> float: return 0.0
	for row in [["standing", _stand], ["running", _run_at(3000.0)], ["high up", func(S: SimState, _t: int) -> void:
			_place(S, 0, -150.0, 4000.0)
			_place(S, 1, 150.0, 4000.0)]]:
		var o: Array = _play(240, row[1])
		var same: bool = true
		for t in range(o[0].at.size()):
			same = same and o[0].at[t] == o[1].at[t]
		_ok(same, "open country, %s: the picture isn't today's (most tilt %.3f)" % [row[0], o[1].most])
		_ok(o[1].tally.low == 0, "open country, %s: the rule finds %d pictures at fault" % [row[0], o[1].tally.low])


## A bank two body heights high, halfway to the lens and on past it.
func _a_bank() -> void:
	land = func(_x: float, z: float) -> float: return 150.0 * smoothstep(500.0, 800.0, z)
	var o: Array = _play(360, _stand, 240)
	_say("a bank", o)
	_ok(o[0].tally.near > 0 and o[0].tally.slab > 0.0, "a bank: with the switch off the rule finds nothing (it must: this is the fault)")
	_ok(o[1].tally.low == 0, "a bank: the lens is too near the land in %d pictures" % o[1].tally.low)
	_ok(o[1].tally.slab == 0.0, "a bank: land in the nearer half is still pressed")
	_ok(o[1].turns <= 1, "a bank: the tilt turned round %d times for land that stands still" % o[1].turns)
	_calm("a bank", o[1])


## The same bank, met at a run and at a dash: the lens is up when it comes, not after.
func _a_bank_ahead() -> void:
	land = func(x: float, z: float) -> float: return 150.0 * smoothstep(9000.0, 9400.0, x) * smoothstep(500.0, 800.0, z)
	for v in [1500.0, 3000.0, 5000.0]:
		var o: Array = _play(int(60.0 * 13000.0 / v), _run_at(v), 60)
		_say("a bank ahead at %d" % int(v), o)
		_ok(o[0].tally.low > 0, "a bank ahead at %d: with the switch off the rule finds nothing" % int(v))
		_ok(o[1].tally.low == 0, "a bank ahead at %d: the lens is too near the land in %d pictures" % [int(v), o[1].tally.low])
		_ok(o[1].turns <= 1, "a bank ahead at %d: the tilt turned round %d times" % [int(v), o[1].turns])
		_calm("a bank ahead at %d" % int(v), o[1])


## A long dash over hills of different heights: up once, and it stays. A restless view makes people sick (the EP's first condition).
func _hills() -> void:
	land = func(x: float, z: float) -> float: return (130.0 + 60.0 * sin(x / 2700.0)) * maxf(0.0, sin(x / 480.0)) * smoothstep(300.0, 700.0, z)
	for v in [1500.0, 5000.0]:
		var o: Array = _play(1200, _run_at(v), 120)
		_say("hills at %d" % int(v), o)
		_ok(o[1].turns <= 2, "hills at %d: the lens went up and down %d times in 20 seconds" % [int(v), o[1].turns])
		_ok(o[1].tally.low * 50 <= o[1].tally.n, "hills at %d: the lens is too near the land in %d of %d pictures" % [int(v), o[1].tally.low, o[1].tally.n])
		_calm("hills at %d" % int(v), o[1])


## Two far apart, a bank in front of one of them: that half rises and the other stays.
func _halves() -> void:
	land = func(x: float, z: float) -> float: return 200.0 * smoothstep(9000.0, 10000.0, x) * smoothstep(400.0, 700.0, z)
	var o: Array = _play(420, func(S: SimState, t: int) -> void:
		_place(S, 0, 0.0)
		_place(S, 1, minf(300.0 + 60.0 * t, 14000.0)), 330)
	_say("halves", o)
	var last: Array = o[1].at[-1]
	_ok(float(last[2]) >= 0.999, "halves: the split isn't open")
	var hi: int = 1
	_ok(float(last[hi]) > 2.0, "halves: the half with the bank tips %.2f" % float(last[hi]))
	_ok(absf(float(last[1 - hi]) - float(o[0].at[-1][1 - hi])) < 0.05, "halves: the other half moved too, by %.2f" % (float(last[1 - hi]) - float(o[0].at[-1][1 - hi])))
	_ok(o[1].halves[hi].low == 0, "halves: the lens is too near the land in %d pictures" % o[1].halves[hi].low)
	_calm("halves", o[1])


## The world turns 90 degrees and brings a hill round to the lens: it counts before it arrives.
func _a_turn() -> void:
	land = func(x: float, z: float) -> float: return 150.0 * smoothstep(500.0, 800.0, absf(x)) * (1.0 - smoothstep(200.0, 700.0, absf(z)))
	for side in [1.0, -1.0]:
		var o: Array = _play(300, func(S: SimState, t: int) -> void:
			_stand(S, t)
			var k: float = clampf((t - 120) / 90.0, 0.0, 1.0)
			theta = side * deg_to_rad(90.0) * smoothstep(0.0, 1.0, k)
			sw = {"cause": "launch", "toGo": side * deg_to_rad(90.0) - theta} if t >= 120 and k < 1.0 else {}
			next = {"deg": side * deg_to_rad(90.0), "x": pivot} if t >= 112 and t < 120 else {}, 120)   # (known from the blow; the shortest pause of a finish is 8 ticks)
		_say("a turn", o)
		_ok(o[0].tally.low > 0, "a turn: with the switch off the rule finds nothing")
		_ok(o[1].tally.low * 4 <= o[0].tally.low, "a turn: the lens is too near the land in %d pictures, against %d" % [o[1].tally.low, o[0].tally.low])
		_ok(o[1].turns <= 2, "a turn: the tilt turned round %d times" % o[1].turns)
		_calm("a turn", o[1])


## The turning point under one fighter and moving with them (docs/director/turning-point.md), the other 1,000 units off: 90 degrees at 30 a second. Their ground
## slides at 520 units a second, so the hill comes round to their side of the lens fast. Once with the first standing, once flying.
func _a_turn_under_a_fighter() -> void:
	for v in [0.0, 800.0]:
		if v == 0.0:
			land = func(x: float, _z: float) -> float: return 200.0 * smoothstep(400.0, 700.0, -x)
		else:
			# (they fly a quarter circle of 1,530 units; the hill stands where the turn has carried the lens by its end)
			land = func(x: float, z: float) -> float: return 200.0 * smoothstep(1350.0, 1650.0, z) * (1.0 - smoothstep(700.0, 1000.0, x))
		var left: Array = [deg_to_rad(90.0)]
		var o: Array = _play(420, func(S: SimState, t: int) -> void:
			var go: bool = t >= 120 and float(left[0]) > 0.0
			var gone: float = v * maxf(t - 119, 0) / 60.0
			if t < 120:
				moving = _rest()
			else:
				var a: float = minf(deg_to_rad(30.0) / 60.0, float(left[0]))
				moving = CamPlaces.ahead(moving, a, deg_to_rad(30.0), v, 1.0 / 60.0)
				left[0] = float(left[0]) - a
			_place(S, 0, gone, 0.0, v if t >= 120 else 0.0)
			_place(S, 1, 1000.0 + gone, 0.0, v if t >= 120 else 0.0)
			sw = {"cause": "chase", "toGo": float(left[0]), "rate": deg_to_rad(30.0)} if go and float(left[0]) > 1.0e-9 else {}, 120)
		var what: String = "a turn under a fighter %s" % ("standing" if v == 0.0 else "flying")
		_say(what, o)
		_ok(absf(CamPlaces.turn_between(_rest(), moving)) > 1.0, "%s: the world didn't turn" % what)
		_ok(o[0].tally.low > 0, "%s: with the switch off the rule finds nothing" % what)
		_ok(o[1].tally.low * 4 <= o[0].tally.low, "%s: the lens is too near the land in %d pictures, against %d" % [what, o[1].tally.low, o[0].tally.low])
		_ok(o[1].turns <= 2, "%s: the tilt turned round %d times" % [what, o[1].turns])
		_calm(what, o[1])
	moving = PackedFloat64Array()


## A cliff no tilt clears: it goes to its most and stays there, and what's left is counted, not hidden.
func _too_high() -> void:
	land = func(_x: float, z: float) -> float: return 1500.0 * smoothstep(500.0, 800.0, z)
	var o: Array = _play(420, _stand, 300)
	_say("a cliff", o)
	_ok(absf(o[1].most - CamParams.NG_CAP) < 0.2, "a cliff: the most tilt is %.2f" % o[1].most)
	_ok(o[1].tally.slab > 0.0, "a cliff: nothing is counted as pressed (it must be: the land is over the lens)")
	_calm("a cliff", o[1])


## A low shot near the ground is refused, and high up it's taken as before.
func _low_shot() -> void:
	land = func(_x: float, _z: float) -> float: return 0.0
	for row in [[0.0, false], [2000.0, true]]:
		var up: float = row[0]
		var o: Array = _play(120, func(S: SimState, _t: int) -> void:
			_place(S, 0, -150.0, up)
			_place(S, 1, 150.0, up))
		var r: SplitRig = o[1].rig
		for deg in [CamParams.SCAPE_PITCH, CamParams.ANGLE_LOW]:
			var got: float = r._ng_low(deg)
			_ok((got == deg) if row[1] else (got > -1.0), "a low shot of %.0f at %.0f up came out at %.2f" % [deg, up, got])
			_ok(o[0].rig._ng_low(deg) == deg, "a low shot with the switch off came out at %.2f" % o[0].rig._ng_low(deg))


## A second match on the same rig starts level: nothing asked in the last one is carried over.
func _again() -> void:
	moving = PackedFloat64Array()
	land = func(_x: float, z: float) -> float: return 150.0 * smoothstep(500.0, 800.0, z)
	var o: Array = _play(240, _stand)
	var r: SplitRig = o[1].rig
	_ok(r.current().pitch_of(0) > 1.0, "again: the first match never tipped")
	land = func(_x: float, _z: float) -> float: return 0.0
	var S: SimState = _match()
	_stand(S, 0)
	r.reset(S, VW, VH)
	var most: float = 0.0
	for _t in range(120):
		r.step(S, VW, VH, [])
		most = maxf(most, absf(r.current().pitch_of(0)))
	_ok(most == 0.0, "again: the second match starts tipped by %.2f" % most)


## Computer matches on the data's own planet, the same fight on both rigs. A reading.
func _fights(n: int) -> void:
	var sum: Array = [Read.tally(), Read.tally()]
	var turns: Array = [0, 0]
	var secs: float = 0.0
	for k in range(n):
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, 100 + k, {"p1": true, "p2": true}, {"horde": false})
		S.dt = SplitRig.DT
		if S.frame == null:
			print("fights: no planet to read (the strip's ground)")
			return
		var rigs: Array = []
		for on in [false, true]:
			var r := SplitRig.new()
			r.near_ground = on
			r.reset(S, VW, VH)
			rigs.append([r, 0.0, 0, 0.0])
		for t in range(3600):
			SimCore.step(S)
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			for q in range(2):
				var r: SplitRig = rigs[q][0]
				r.step(S, VW, VH, ev)
				var fr: SplitFrame = r.current()
				var p: float = fr.pitch_of(0)
				var d: float = p - float(rigs[q][1])
				var way: int = 0 if absf(d) < 0.005 else int(signf(d))
				if way != 0 and way != int(rigs[q][2]):
					turns[q] += 1
					rigs[q][2] = way
				rigs[q][1] = p
				if t % 10 == 0 and not r.intro_active:
					for i in range(2):
						if fr.shows(i):
							Read.add(sum[q], Read.read(S, fr, i))
			secs += SplitRig.DT
			if SimCore.ended(S):
				break
	for q in range(2):
		print("fights, %s: %s; the tilt turned round %.1f times a minute" % ["off" if q == 0 else "on", Read.line(sum[q]), 60.0 * turns[q] / maxf(secs, 1.0)])
