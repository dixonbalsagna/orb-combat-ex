extends SceneTree
## The throw (stick.json fullSend.groundThrow, off; Game Design, docs/design/rulings-2026-12-22.md section 4; QA's rows TH-1 and TH-2 in
## docs/qa/throw-acceptance.md): the right stick toward, really held to its top stage and let go, on a rival who does nothing.
##   - on, the rival standing: sent along the ground at tiers 1 to 4, ten times each: DRIVE DOWN, on the ground within six ticks,
##     no bounce there. Open places with 45 bh ahead under 16 degrees, both seats, both ways, the three fighters the data has in turn. (Hops off the trench they cut are
##     World's trench's, said and not judged.)
##   - on, a tenth of a bh under the height limit (groundThrow.upBh): along the ground. A tenth over it: across, as today (TH-2)
##   - on, from 1 bh up to the limit where that is over 1, every tier: along the ground, no bounce at the touch, and with World's trench on the middle slide within 10% of
##     the same throw's from the ground and none more than 20% off (section 9). With it off the lengths are only said
##   - on, right stick down on a rival 1.5 bh up: the same match to the bit as with the switch off (its line stays airBh)
##   - on, a rival lying down or staggered: along the ground too (section 4's table)
##   - on, a rival just thrown who hasn't been up and in control since: across, never thrown again (section 7)
##   - on, one side flies after the other and throws again and again for 60 s, the other pressing nothing: a tick in control between every two throws
##   - on, a building ahead that the send across would take: within 10 bh: into it, and it gets there wherever the same press
##     does with the switch off; from 11: along the ground
##   - on, buried: never thrown, and as with the switch off. Popped up in a brawl: across
##   - on, on slopes, all four tiers: 20 degrees to the ground ahead as it lies when they leave (the world may be turning), never less than 5 or more than 45
##     below level. The same with the world turning behind them, every tier
##   - on, everything else is the same match to the bit as with the switch off: a flick, a short hold, up, down and away at the top, B
##     tapped and held, a taunt, computer against computer, Pile-On; a full B wins over the stick; the same throw twice is the same match
##   - control, the switch off: the same presses never go along the ground by the throw (their cue says across)
##   - on, up and down at the top are as they were: the same launch with the switch on and off
##   godot --headless --path . --script res://sim/director/tools/ground_throw_check.gd [-- --ci]
## --ci: three throws a tier. Every throw prints its line. Ends on the verdict line.

const BH: float = 75.0
const WHO: Array = ["PROTAGONIST", "RIVAL", "REFERENCE"]   # every fighter the data has
var fails: int = 0
var spots: Array = []   # [x, the way]


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _init() -> void:
	var ci: bool = "--ci" in OS.get_cmdline_user_args()
	var each: int = 3 if ci else 10
	var n: int = 0
	DirStick.throwForce = 1
	for tier in range(1, 5):
		var good: int = 0
		var got: int = 0
		var hops: int = 0
		var far: Array = []
		for k in range(each):
			var r: Dictionary = _throw(k, tier, 0.0, SimStrikeRead.RIGHT, n)
			n += 1
			_line(r)
			got += 1 if r.sent else 0
			good += 1 if r.sent and r.fam == "throw" and r.plan == "DRIVE DOWN" and r.touched and r.touch <= 6 and r.early == 0 and r.slid > 0.0 else 0
			hops = maxi(hops, int(r.lifted))
			far.append(r.slid / BH)
		far.sort()
		ok(got == each and good == each, "tier %d: %d of %d full holds toward a standing rival go along the ground (%d landed; the slide %.1f to %.1f bh, median %.1f; off the ground again for %d ticks at most)" % [tier, good, each, got, far[0], far[-1], far[far.size() / 2], hops])
	_heights(each)
	_fromUp(each)
	_town(ci)
	for lie in ["down", "stun", "thrown", "popped"]:
		var got: int = 0
		var want: String = "across" if lie == "thrown" or lie == "popped" else "throw"
		if lie == "down":
			DirInterrupt.setGrabChargeForce(1)   # a press beside a rival who's down is a hold only with this on; without it they're hit at once, as today
		for k in range(each):
			var r: Dictionary = _throw(k, 1 + k % 4, 0.0, SimStrikeRead.RIGHT, 150 + k, lie)
			_line(r)
			got += 1 if r.sent and r.fam == want else 0
		DirInterrupt.setGrabChargeForce(-1)
		ok(got == each, "%s: %d of %d go %s" % [{"down": "lying down", "stun": "staggered", "thrown": "just thrown and not up and in control since", "popped": "popped up in a brawl, half a body height high at most"}[lie], got, each, "across" if want == "across" else "along the ground"])
	_buried(each)
	_missed()
	_slopes(ci)
	_loop()
	_same(ci)
	DirStick.throwForce = 0
	var off: int = 0
	var landed: int = 0
	for tier in range(1, 5):
		for k in range(2 if ci else 5):
			var r: Dictionary = _throw(k, tier, 0.0, SimStrikeRead.RIGHT, 200 + k)
			_line(r)
			landed += 1 if r.sent else 0
			off += 1 if r.fam == "across" else 0
	ok(landed > 0 and off == landed, "control, the switch off: %d of %d go by the send across" % [off, landed])
	var high: Array = []
	for on in [0, 1]:
		DirStick.throwForce = on
		high.append(_throw(1, 3, 1.5, SimStrikeRead.DOWN, 310))
	ok(high[0].sent and high[0].hash == high[1].hash, "held down on a rival 1.5 bh up: the same match with the switch on and off (%s, %s)" % [high[0].fam, high[0].plan])
	for d in [SimStrikeRead.UP, SimStrikeRead.DOWN]:
		var a: Array = []
		for on in [0, 1]:
			DirStick.throwForce = on
			var r: Dictionary = _throw(1, 3, 0.0, d, 300)
			a.append(r)
		ok(a[0].sent and a[0].hash == a[1].hash, "held %s: the same match with the switch on and off (%s)" % ["up" if d == SimStrikeRead.UP else "down", a[0].plan])
	DirStick.throwForce = -1
	print("GROUND THROW: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## TH-2: just under the limit (groundThrow.upBh, read from the data: the rows are right at whatever it is) along the ground, just over it across.
func _heights(each: int) -> void:
	var lim: float = float(DirStick.cfg().fullSend.groundThrow.upBh)
	print("      a rival up to %.1f bh over the ground counts as on it" % lim)
	for up in [lim - 0.1, lim + 0.1]:
		var want: String = "throw" if up < lim else "across"
		var hit: int = 0
		for k in range(each):
			var r: Dictionary = _throw(k, 1 + k % 4, up, SimStrikeRead.RIGHT, 100 + k)
			_line(r)
			hit += 1 if r.sent and r.fam == want and absf(r.alt - up) < 0.05 else 0
		ok(hit == each, "%.1f bh over the ground: %d of %d go %s" % [up, hit, each, "along it" if want == "throw" else "across"])
	for pair in [[lim - 0.1, lim + 0.2, "throw"], [lim + 0.2, lim - 0.1, "throw"], [lim + 0.2, lim + 0.2, "across"]]:   # on the ground as the stick is let go, or as the blow lands (docs/controls/the-throw-press.md). A small rise: the blow lands a tick after the release, and one that lifts them 2 bh in that tick is out of its reach
		var hit: int = 0
		for k in range(each):
			var r: Dictionary = _throw(k, 1 + k % 4, pair[0], SimStrikeRead.RIGHT, 120 + k, "", 95.0, pair[1])
			_line(r)
			hit += 1 if r.sent and r.fam == pair[2] and absf(r.altLet - pair[0]) < 0.05 and absf(r.alt - pair[1]) < 0.05 else 0
		ok(hit == each, "%.1f bh over the ground as the stick is let go, %.1f as the blow lands: %d of %d go %s" % [pair[0], pair[1], hit, each, "along it" if pair[2] == "throw" else "across"])


func _line(r: Dictionary) -> void:
	print("      seed %d seat %d %s tier %d %s x %.0f slope %+.1f, %.2f bh up: held %d, %s, %s | first touch %s, bounces %d, off the ground after it %d ticks, slid %.1f bh, ended %s" % [r.seed, r.seat, r.who, r.tier, "right" if r.way > 0.0 else "left", r.x, r.slope, r.alt, r.held, r.fam if r.sent else "NOT SENT", r.plan, str(r.touch), r.bounces, r.lifted, r.slid / BH, r.end])
	if r.wallAt != 0.0:
		print("      near wall %.1f bh from the thrower as the stick is let go, %.1f as the blow lands" % [r.wall, r.wallAt])


## The body heights from A to the near wall of the building a town place names, measured as the planner's cone is; 0 elsewhere.
func _wall(S: SimState, A, sp: Array) -> float:
	return DirLaunch._coneAt(S, A, int(sp[2]), float(sp[1]), 0.0, DirSwing.actualFrame(S))[2] / BH if sp.size() >= 3 else 0.0


## Places with a building's near wall `wall` body heights ahead of the thrower and the rival `gap` units ahead: dry, the building inside the planner's cone from
## there and from the rival, and no other inside it nearer than that.
func _places(wall: float, gap: float) -> Array:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true]})
	var at: Array = []
	var A = S.fighters[0]
	var fr = DirSwing.actualFrame(S)
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if not b.alive or absf(b.z) > 600.0:
			continue
		for way in [1.0, -1.0]:
			A.x = SimWrap.wrap(b.x - way * 1500.0)
			A.x = SimWrap.wrap(A.x + way * (DirLaunch._coneAt(S, A, bi, way, 0.0, fr)[0] - wall * BH))
			var w: PackedFloat64Array = DirLaunch._coneAt(S, A, bi, way, 0.0, fr)
			var from: float = A.x
			var x: float = SimWrap.wrap(from + way * gap)
			if absf(w[2] / BH - wall) > 0.7 or not DirLaunch._inConeDeg(20.0, w) or WorldTerrain.seaAt(S, x) or WorldWater.surfaceAt(S, x) > WorldTerrain.groundY(S, x) + 1.0:
				continue
			var alone: bool = true
			for qi in range(S.buildings.size()):
				var q = S.buildings[qi]
				if qi == bi or not q.alive or absf(q.z) > 1200.0 or absf(SimWrap.sdx(from, q.x)) > (wall + 8.0) * BH:
					continue
				var u: PackedFloat64Array = DirLaunch._coneAt(S, A, qi, way, 0.0, fr)
				if u[0] > -q.w and DirLaunch._inConeDeg(20.0, u) and u[2] < (wall + 0.3) * BH:
					alone = false
					break
			A.x = x
			if alone and DirLaunch._inConeDeg(20.0, DirLaunch._coneAt(S, A, bi, way, 0.0, fr)):
				at.append([x, way, bi])
			A.x = from
	SimCore.dispose(S)
	return at


## TH-3 as ruled (rulings-2026-12-22.md section 8, item 3): the near wall within buildingBh of the thrower as the stick is let go, and only then, takes the foe.
## The same building from 9 bh and from 11, at places where the throw off takes that building from both. Let go at 11 and carried in to 9 before the blow lands:
## still along the ground. Controls: the limit at 0 from 9, and at 15 from 11.
func _town(ci: bool) -> void:
	var want: int = 3 if ci else 10
	var at: Array = _places(9.0, 95.0)
	var own: Array = spots
	var c: Dictionary = DirStick.cfg().fullSend.groundThrow
	var keep: float = float(c.buildingBh)
	var n: int = 0
	var seen: int = 0
	var near: Array = [0, 0, 0, 0.0, 0, 0]  # into it, reaching it, along the ground with the limit at 0, the furthest wall as the stick is let go, reaching it with the switch off, of those with it on too
	var far: Array = [0, 0, 0, 99.0, 0]     # along the ground, the slide meeting it, into it with the limit at 15, the nearest wall as the stick is let go, along the ground when carried in
	var ways: Dictionary = {}
	for i in range(0, at.size(), 1 if ci else maxi(1, at.size() / (want * 25))):
		if n >= want:
			break
		seen += 1
		var b: int = int(at[i][2])
		var way: float = float(at[i][1])
		var back: Array = [SimWrap.wrap(float(at[i][0]) - way * 2.0 * BH), way, b]
		var tier: int = 1 + n % 4
		DirStick.throwForce = 0
		var both: bool = true
		var off: bool = false   # with the switch off the same press reaches it
		for sp in [at[i], back]:
			spots = [sp]
			var was: Dictionary = _throw(n, tier, 0.0, SimStrikeRead.RIGHT, 400 + n)
			both = both and was.sent and was.plan == "BUILDING SMASH" and was.b == b
			off = was.hit == b if sp == at[i] else off
		DirStick.throwForce = 1
		if not both:
			continue
		spots = [at[i]]
		var r: Dictionary = _throw(n, tier, 0.0, SimStrikeRead.RIGHT, 400 + n)
		_line(r)
		c.buildingBh = 0.0
		var none: Dictionary = _throw(n, tier, 0.0, SimStrikeRead.RIGHT, 400 + n)
		c.buildingBh = keep
		spots = [back]
		var q: Dictionary = _throw(n, tier, 0.0, SimStrikeRead.RIGHT, 400 + n)
		_line(q)
		var moved: Dictionary = _throw(n, tier, 0.0, SimStrikeRead.RIGHT, 400 + n, "", 95.0, NAN, 2.0 * BH)
		_line(moved)
		c.buildingBh = 15.0
		var wide: Dictionary = _throw(n, tier, 0.0, SimStrikeRead.RIGHT, 400 + n)
		c.buildingBh = keep
		n += 1
		ways[way] = true
		near[0] += 1 if r.sent and r.fam == "throw" and r.plan == "BUILDING SMASH" and r.b == b else 0
		near[1] += 1 if r.hit == b else 0
		near[4] += 1 if off else 0
		near[5] += 1 if off and r.hit == b else 0
		near[2] += 1 if none.fam == "throw" and none.plan == "DRIVE DOWN" else 0
		near[3] = maxf(near[3], r.wall)
		far[0] += 1 if q.sent and q.fam == "throw" and q.plan == "DRIVE DOWN" else 0
		far[1] += 1 if q.plan == "DRIVE DOWN" and q.hit == b else 0
		far[2] += 1 if wide.plan == "BUILDING SMASH" and wide.b == b else 0
		far[3] = minf(far[3], q.wall)
		far[4] += 1 if moved.fam == "throw" and moved.plan == "DRIVE DOWN" and moved.wall > keep and moved.wallAt < keep else 0
	spots = own
	if n < want:
		print("      %d buildings asked for, %d found that can be tried from both 9 and 11 bh (3 is enough when every one holds: the Executive Producer, 22 December)" % [want, n])
	ok(n >= 3 and near[0] == n and near[5] == near[4] and near[4] > 0 and near[3] < keep, "let go with the near wall at %.1f bh: %d of %d are sent into that building; %d reach it, among them every one of the %d that reach it with the switch off (%d places tried of %d, %d way(s))" % [near[3], near[0], n, near[1], near[4], seen, at.size(), ways.size()])
	ok(n > 0 and far[0] == n and far[3] > keep, "the same buildings from %.1f bh: %d of %d go along the ground (%d slide into the building)" % [far[3], far[0], n, far[1]])
	ok(n > 0 and far[4] == n, "let go from there and carried in under %.0f bh before the blow lands: %d of %d still go along the ground" % [keep, far[4], n])
	ok(n > 0 and near[2] == n and far[2] == n, "controls: with the limit at 0, %d of %d go along the ground from 9 bh; with it at 15, %d of %d go into it from 11" % [near[2], n, far[2], n])


## Open places, both ways in turn, 1,500 units apart: 45 bh ahead with no building, no sea, lake or river, and no 256 units steeper than 16 degrees (Combat's
## probe's search, docs/combat/runs/the-throw: planet 7 has six). Ends the run when there are none.
func _spots(S: SimState) -> void:
	var steep: float = tan(deg_to_rad(16.0)) * 256.0
	for i in range(int(SimConst.W / 80.0)):
		if spots.size() >= 10:
			break
		var x: float = SimWrap.wrap(float(i) * 80.0)
		var d: float = 1.0 if spots.size() % 2 == 0 else -1.0
		if not spots.is_empty() and absf(SimWrap.sdx(float(spots[-1][0]), x)) <= 1500.0:
			continue
		if _open(S, x, d, steep):
			spots.append([x, d])
	print("      the places: %s" % ", ".join(spots.map(func(s): return "%.0f %s" % [s[0], "right" if s[1] > 0.0 else "left"])))
	if spots.is_empty():
		fails += 1
		print("FAIL  no open place on this planet: nothing can be thrown")
		print("GROUND THROW: %d check(s) failed" % fails)
		OS.kill(OS.get_process_id())   # (quit() waits for a frame, and this is still the first)


func _open(S: SimState, x: float, d: float, steep: float) -> bool:
	if not WorldStructures.along(S, SimWrap.wrap(minf(x - d * 300.0, x + d * 3500.0)), SimWrap.wrap(maxf(x - d * 300.0, x + d * 3500.0)), 10.0).is_empty():
		return false
	for k in range(-4, 108):
		var xk: float = SimWrap.wrap(x + d * 32.0 * float(k))
		var g: float = WorldTerrain.groundY(S, xk)
		if WorldTerrain.seaAt(S, xk) or WorldWater.surfaceAt(S, xk) > g + 1.0 or absf(g - WorldTerrain.groundY(S, SimWrap.wrap(xk - d * 256.0))) > steep:
			return false
	return true


## Seat 0 flies to seat 1 and holds toward it to the top, over and over for 60 s; seat 1 presses nothing.
func _loop() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 61, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true], "slots": ["PROTAGONIST", "RIVAL"]})
	var A = S.fighters[0]
	var D = S.fighters[1]
	var held: int = -1
	var throws: int = 0
	var sends: int = 0
	var bare: int = 0
	var up: bool = true
	for t in range(3600):
		for f in S.fighters:
			f.ai = null
			f.hp = 100000.0
			f.tier = 3.0
		A.ki = 100.0
		var i := SimIntent.new()
		var dx: float = SimWrap.sdx(A.x, D.x)
		var top: bool = DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT) and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 if DirBeamMove.strikeOn() else held >= 60
		if held < 0 and absf(dx) < 130.0 and absf(D.y - A.y) < 60.0 and D.state != "launched":
			held = 0
			i.rsStart = true
		if held >= 0:
			i.rsDir = SimStrikeRead.RIGHT if dx >= 0.0 else SimStrikeRead.LEFT
			i.rsLevel = 3 if held >= 60 else 0
			i.rsRelease = held > 2 and top or held > 240
			i.rsHeld = not i.rsRelease
			held = held + 1 if not i.rsRelease else -1
		else:
			i.mx = signf(dx) if absf(dx) > 90.0 else 0.0
			i.my = clampf((D.y - A.y) / 200.0, -1.0, 1.0)
			i.dash = absf(dx) > 1500.0
		SimCore.step(S, [i, SimIntent.new()])
		up = up or (D.stunTicks <= 0 and (D.state == "free" or (D.state == "locked" and S.dirS.ex != null and DirBrawl.isBrawl(S.dirS.ex) and DirBrawl._free(S, D))))
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "stick_full_send" and int(e.actor) == 0:
				sends += 1
				if String(e.source) == "throw":
					throws += 1
					bare += 0 if up else 1
				up = false
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	ok(throws >= 5 and bare == 0, "again and again for 60 s: %d throws of %d full holds, %d with no tick in control since the last" % [throws, sends, bare])


func _throw(k: int, tier: int, up: float, dir: int, sd: int, lying: String = "", gap: float = 95.0, rise: float = NAN, carry: float = 0.0, turn: float = 0.0, gone: float = 0.0) -> Dictionary:
	var S := SimCore.createSim()
	var seat: int = k % 2
	var who: String = WHO[k % 3]
	var slots: Array = [who, WHO[(k + 1) % 3]] if seat == 0 else [WHO[(k + 1) % 3], who]
	SimCore.newMatch(S, 11 + sd, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true], "slots": slots})
	if spots.is_empty():
		_spots(S)
	var sp: Array = spots[(k + k / spots.size()) % spots.size()]   # every place in turn
	var way: float = float(sp[1])
	var A = S.fighters[seat]
	var D = S.fighters[1 - seat]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
		f.ki = 100.0
	A.tier = float(tier)
	D.x = float(sp[0])
	A.x = SimWrap.wrap(D.x - way * gap)
	var r: Dictionary = {"turning": false, "endAhead": 0.0, "seed": 11 + sd, "seat": seat, "who": who, "tier": tier, "way": way, "x": D.x, "slope": 0.0, "alt": 0.0, "held": 0, "sent": false, "fam": "", "plan": "", "b": -1, "hit": -1, "touched": false, "touch": -1, "bounces": 0, "lifted": 0, "slid": 0.0, "end": "", "hash": "", "altLet": 0.0, "wall": 0.0, "wallAt": 0.0, "ang": 0.0, "early": 0, "ahead": 0.0}
	var g: float = WorldTerrain.groundY(S, D.x)
	r.slope = rad_to_deg(atan((WorldTerrain.groundY(S, D.x + way * 20.0 * BH) - g) / (20.0 * BH)))
	var letGo: int = -1
	var at0: float = float(sp[0])
	for t in range(400):
		if D.state != "launched":   # both kept where they stand until the blow lands (the ground is what's read)
			if carry != 0.0 and letGo >= 0 and t == letGo + 1:   # both carried toward the wall between the release and the blow
				at0 = SimWrap.wrap(at0 + way * carry)
				g = WorldTerrain.groundY(S, at0)
				A.x = SimWrap.wrap(A.x + way * carry)
			if gone != 0.0 and letGo >= 0 and t == letGo + 1:   # the rival alone, out of reach before the blow lands
				at0 = SimWrap.wrap(at0 + way * gone)
				g = WorldTerrain.groundY(S, at0)
			if turn != 0.0:   # the world turns behind them from the release: the ground they stand on is the line's as it is now, and the line it ends on is another
				if t == letGo + 1:
					SimSwing.ask(S, {"deg": turn, "cause": "launch"})
				g = WorldTerrain.groundY(S, at0)
				r.turning = S.swing.active
				if S.swing.active:
					DirSwing._planOn(S, SimSwing.frameAt(S, int(ceil(float(S.swing.ticks) - float(S.swing.tau)))), at0)
					r.endAhead = _ahead(S, at0, way)
					DirSwing._planOff(S)
			D.x = at0
			D.y = g + (up if letGo < 0 or is_nan(rise) else rise) * BH
			D.vx = 0.0
			D.vy = 0.0
			A.vx = 0.0
			A.vy = 0.0
			A.ki = 100.0
			if lying == "down" or lying == "buried":
				if D.state != "locked":   # (until the blow's exchange has them: both are held in it as it lands)
					D.state = "down"
					D.stateT = 0.0
					if lying == "buried":
						D.embedT = 60
			elif lying == "popped":
				DirBrawl._ls(D, DirBrawl.LA_POP_UNTIL, S.tick + 30)
			elif lying != "":
				D.stunTicks = maxi(D.stunTicks, 2)   # no tick in control
				if lying == "thrown":
					DirHorde._ts(D, DirHorde.T_TW, S.tick + 1)
		if t == 0:
			A.y = D.y
		if letGo < 0 and t > 2 and (DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT) and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 if DirBeamMove.strikeOn() else t >= 60):
			letGo = t
			r.held = t
			r.altLet = (D.y - g) / BH
			r.wall = _wall(S, A, sp)
		var i := SimIntent.new()
		if letGo < 0 or t == letGo:
			i.rsDir = dir if dir != SimStrikeRead.RIGHT else (SimStrikeRead.RIGHT if way > 0.0 else SimStrikeRead.LEFT)
			i.rsLevel = 3 if t >= 60 or letGo >= 0 else 0
			i.rsStart = t == 0
			i.rsHeld = letGo < 0
			i.rsRelease = t == letGo
		var ins: Array = [null, null]
		ins[seat] = i
		ins[1 - seat] = SimIntent.new()
		r.alt = (D.y - g) / BH if not r.sent else r.alt
		r.wallAt = _wall(S, A, sp) if not r.sent else r.wallAt
		SimCore.step(S, ins)
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "stick_full_send" and int(e.actor) == seat:
				r.sent = true
				r.fam = String(e.source)
			if String(e.type) == "launch_plan" and int(e.target) == 1 - seat and r.sent and r.plan == "":
				r.plan = String(e.chosen)
				for part in String(e.text).split("|"):
					if part.begins_with(r.plan + "#"):
						r.b = int(part.substr(r.plan.length() + 1).split(" ")[0])
						break
		S.out.fx.clear()
		S.out.feed.clear()
		r.wasKept = r.get("wasKept", false) or DirHorde._tg(A, DirHorde.T_US) == 1
		if r.sent and D.state == "launched":
			break
	if r.sent and D.state == "launched":
		r.ahead = _ahead(S, D.x, way)   # the ground ahead of where they leave from
		r.ang = rad_to_deg(atan2(-D.vy, D.vx / maxf(0.001, D.launchT) * way))   # below level, as they leave
		var tx: float = NAN
		for t in range(600):
			SimCore.step(S, [SimIntent.new(), SimIntent.new()])
			for e in S.out.fx:
				if String(e.type) == "building_hit" and int(e.actor) == 1 - seat and r.hit < 0:
					r.hit = int(e.b)
			S.out.fx.clear()
			S.out.feed.clear()
			if D.state != "launched":
				r.end = String(D.state)
				break
			r.bounces = maxi(r.bounces, int(D.bounces))
			if not r.touched or t - r.touch <= 10:
				r.early = r.bounces
			if D.jContacts > 0 or D.slide != 0.0:
				if not r.touched:
					r.touched = true
					r.touch = t
					tx = D.x
				elif D.y - WorldTerrain.groundY(S, D.x, D.z) > 6.0:
					r.lifted += 1
		if r.touched:
			r.slid = absf(SimWrap.sdx(tx, D.x))
	r.kept = DirHorde._tg(A, DirHorde.T_UX) != 0 or DirHorde._tg(A, DirHorde.T_US) != 0
	var h = SimHash.stateHash(S)
	r.hash = str(h.hash) if h is Dictionary and h.has("hash") else str(h)
	SimCore.dispose(S)
	return r


## From 1 bh up to the limit (rulings-2026-12-22.md section 9; nothing to do where the limit is 1): along the ground, no bounce at the touch, and the slide as long as the same throw's from the ground.
## Each tier's middle throw within 10% and no single throw more than 20% off (the Executive Producer, 22 December); every pair over 10% is said. The length is judged only with World's trench on and keeping bodies down
## (data/biomes/trench.json enabled, body.stayDown), which is what the ruling is for: on the old trench they hop, and the hops decide how far they get.
func _fromUp(each: int) -> void:
	var lim: float = float(DirStick.cfg().fullSend.groundThrow.upBh)
	if lim <= 1.1:
		return
	var tr = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/trench.json")) if FileAccess.file_exists("res://data/biomes/trench.json") else null
	var down: bool = tr is Dictionary and bool(tr.get("enabled", false)) and bool(tr.get("body", {}).get("stayDown", tr.get("stayDown", false)))
	for tier in range(1, 5):
		var good: int = 0
		var out: int = 0
		var ratio: Array = []
		for k in range(each):
			var up: float = 1.05 + (lim - 1.1) * k / maxf(1.0, each - 1.0)
			var low: Dictionary = _throw(k, tier, 0.0, SimStrikeRead.RIGHT, 800 + k)
			var r: Dictionary = _throw(k, tier, up, SimStrikeRead.RIGHT, 800 + k)
			_line(r)
			var q: float = r.slid / maxf(1.0, low.slid)
			print("      from %.2f bh up it slides %.1f bh, from the ground %.1f: %.2f of it" % [up, r.slid / BH, low.slid / BH, q])
			ratio.append(q)
			good += 1 if r.sent and r.fam == "throw" and r.plan == "DRIVE DOWN" and r.touched and r.early == 0 else 0
			out += 1 if absf(q - 1.0) > 0.1 else 0
		ratio.sort()
		var mid: float = (ratio[(ratio.size() - 1) / 2] + ratio[ratio.size() / 2]) * 0.5
		ok(good == each and (not down or (absf(mid - 1.0) <= 0.1 and ratio[0] >= 0.8 and ratio[-1] <= 1.2)), "from 1 to %.1f bh up, tier %d: %d of %d go along the ground with no bounce; the slide is %.2f of the same throw's from the ground (%.2f to %.2f; %d of %d more than 10%% apart%s)" % [lim, tier, good, each, mid, ratio[0], ratio[-1], out, each, "" if down else "; the length is not judged, there's no trench that keeps them down"])


## A blow that lands on nobody (the rival is 40 bh further off by then) leaves nothing behind of what the release kept: neither that they were on the ground nor where the thrower
## stood. Tier 1, and of eight presses only the ones that did miss: a hold of stage 2 or more carries the thrower to the rival however far they are.
func _missed() -> void:
	var miss: int = 0
	var clean: int = 0
	for k in range(8):
		var r: Dictionary = _throw(k, 1, 0.0, SimStrikeRead.RIGHT, 400 + k, "", 95.0, NAN, 0.0, 0.0, 40.0 * BH)
		_line(r)
		miss += 1 if not r.sent and r.wasKept else 0
		clean += 1 if not r.sent and r.wasKept and not r.kept else 0
	ok(miss >= 3 and clean == miss, "a blow that misses: %d of %d forget that the rival was on the ground as the stick was let go" % [clean, miss])


## Buried in a crater: never the throw, and what the press does is what it does with the switch off.
func _buried(each: int) -> void:
	var same: int = 0
	var thrown: int = 0
	var sent: int = 0
	for k in range(each):
		var two: Array = []
		for on in [1, 0]:
			DirStick.throwForce = on
			two.append(_throw(k, 1 + k % 4, 0.0, SimStrikeRead.RIGHT, 170 + k, "buried"))
		_line(two[0])
		thrown += 1 if two[0].fam == "throw" else 0
		sent += 1 if two[0].sent else 0
		same += 1 if two[0].sent == two[1].sent and two[0].fam == two[1].fam and two[0].plan == two[1].plan and absf(two[0].slid - two[1].slid) < 0.001 else 0
	DirStick.throwForce = 1
	ok(thrown == 0 and same == each, "buried: %d of %d thrown along the ground; %d the same as with the switch off (%d sent by the full hold)" % [thrown, each, same, sent])


## The ground's rise ahead of x the way of `way`, degrees, over the run the throw reads.
func _ahead(S: SimState, x: float, way: float) -> float:
	var over: float = float(DirStick.cfg().fullSend.groundThrow.slopeBh) * BH
	return rad_to_deg(atan((WorldTerrain.groundY(S, SimWrap.wrap(x + way * over)) - WorldTerrain.groundY(S, x)) / over))


## The angle, on slopes: 20 degrees to the ground ahead, and between 5 and 45 below level whatever the ground does. Then the same with the world turning
## behind them as the blow lands, both ways, at every tier: it goes by the ground as it lies, not the line the turn ends on (22 December: it read that one).
func _slopes(ci: bool) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true]})
	var gt: Dictionary = DirStick.cfg().fullSend.groundThrow
	var run: float = float(gt.slopeBh) * BH
	var own: Array = spots
	var bins: Array = [-35.0, -20.0, -10.0, -5.0, 0.0, 5.0, 10.0, 14.0, 25.0]   # the ground ahead: rising is positive
	var at: Array = []
	for b in bins:
		var best: Array = []
		var off: float = 3.0
		var x: float = 0.0
		while x < SimConst.W:
			for way in [1.0, -1.0]:
				var a: float = rad_to_deg(atan((WorldTerrain.groundY(S, SimWrap.wrap(x + way * run)) - WorldTerrain.groundY(S, x)) / run))
				if absf(a - b) < off and not WorldTerrain.seaAt(S, x) and S.buildings.all(func(q): return not q.alive or absf(q.z) > 500.0 or absf(SimWrap.sdx(x, q.x)) > 12.0 * BH):
					off = absf(a - b)
					best = [x, way, a]
			x += 100.0
		if not best.is_empty():
			at.append(best)
	SimCore.dispose(S)
	var good: int = 0
	var worst: float = 0.0
	var n: int = 0
	for q in at:
		for tier in ([2, 4] if ci else [1, 2, 3, 4]):
			spots = [[q[0], q[1]]]
			var r: Dictionary = _throw(n, tier, 0.0, SimStrikeRead.RIGHT, 500 + n)
			var want: float = clampf(float(gt.deg) - r.ahead, float(gt.fromLevel[0]), float(gt.fromLevel[1]))
			print("      the ground ahead %+.1f degrees, tier %d: %s, leaves %.1f below level (%.1f wanted), slid %.1f bh" % [r.ahead, tier, r.plan if r.sent else "NOT SENT", r.ang, want, r.slid / BH])
			good += 1 if r.sent and r.plan == "DRIVE DOWN" and absf(r.ang - want) < 1.0 else 0
			worst = maxf(worst, absf(r.ang - want))
			n += 1
	ok(at.size() >= 6 and good == n, "the angle on %d slopes from %+.0f to %+.0f degrees: %d of %d within 1 degree of 20 to the ground (the worst %.1f off)" % [at.size(), at[0][2] if not at.is_empty() else 0.0, at[-1][2] if not at.is_empty() else 0.0, good, n, worst])
	var hits: int = 0
	var told: int = 0    # the world was turning, and the line it ends on would have given another angle by over 3 degrees
	var tells: Dictionary = {}
	var all: int = 0
	var far: float = 0.0
	DirSwing.holdForce = 0   # (with swing.json throwHold on nothing turns behind them: throw_hold_check)
	for tier in [1, 2, 3, 4]:
		for q in (at if not ci else [at[2], at[at.size() - 3]]):
			for turn in ([60.0] if ci else [60.0, -60.0]):
				spots = [[q[0], q[1]]]
				var r: Dictionary = _throw(all, tier, 0.0, SimStrikeRead.RIGHT, 700 + all, "", 95.0, NAN, 0.0, turn)
				var want: float = clampf(float(gt.deg) - r.ahead, float(gt.fromLevel[0]), float(gt.fromLevel[1]))
				var wrong: float = clampf(float(gt.deg) - r.endAhead, float(gt.fromLevel[0]), float(gt.fromLevel[1]))
				print("      the world turning %+.0f (%s), tier %d: the ground ahead %+.1f, on the line it ends on %+.1f: %s, leaves %.1f below level (%.1f wanted)" % [turn, "yes" if r.turning else "NO", tier, r.ahead, r.endAhead, r.plan if r.sent else "NOT SENT", r.ang, want])
				hits += 1 if r.turning and r.sent and r.plan == "DRIVE DOWN" and absf(r.ang - want) < 1.0 else 0
				if r.turning and absf(want - wrong) > 3.0:
					told += 1
					tells[tier] = true
				far = maxf(far, absf(r.ang - want))
				all += 1
	DirSwing.holdForce = -1
	spots = own
	ok(hits == all and tells.size() == 4, "the world turning as the blow lands, tiers 1 to 4: %d of %d within 1 degree of 20 to the ground as it lies (the worst %.1f off); in %d of them the line it ends on would give another angle, at %d tiers" % [hits, all, far, told, tells.size()])


## One match with a scripted seat 0 in reach of a rival who does nothing. [its hash, its full-send cues, the first launch's plan and speed, whether it was Pile-On]
func _press(what: String, seed: int, ticks: int, horde: bool = false) -> Array:
	var S := SimCore.createSim()
	var bots: bool = what == "bots"
	var su: Dictionary = {"intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "slots": ["PROTAGONIST", "RIVAL"]}
	su["horde"] = horde
	if not bots:
		su["v2"] = [true, not horde]
	SimCore.newMatch(S, seed, {"p1": bots, "p2": bots or horde}, su)
	var A = S.fighters[0]
	var D = S.fighters[1]
	if not bots and not horde:
		D.x = float(spots[0][0])
		A.x = SimWrap.wrap(D.x - 95.0)
		for f in [A, D]:
			f.y = WorldTerrain.groundY(S, f.x)
	var cues: Array = []
	var first: String = ""
	for t in range(ticks):
		var ins: Array = [SimIntent.new(), SimIntent.new()]
		if not bots:
			A.ki = 100.0
			var i: SimIntent = ins[0]
			var right: bool = SimWrap.sdx(A.x, D.x) >= 0.0
			var way: int = SimStrikeRead.RIGHT if right else SimStrikeRead.LEFT
			var hold: Array = {"flick": [0, 3, way], "short hold": [0, 20, way], "away to the top": [0, 200, SimStrikeRead.LEFT if right else SimStrikeRead.RIGHT], "up to the top": [0, 200, SimStrikeRead.UP], "down to the top": [0, 200, SimStrikeRead.DOWN], "B held, then the stick": [70, 270, way]}.get(what, [-1, -1, 0])
			var k: int = t
			if horde:
				hold = [0, 200, way]
				k = t % 260
			if int(hold[0]) >= 0 and k >= int(hold[0]) and k <= int(hold[1]):
				i.rsDir = int(hold[2])
				i.rsStart = k == int(hold[0])
				i.rsRelease = k == int(hold[1])
				i.rsHeld = not i.rsRelease
				i.rsLevel = 3 if k - int(hold[0]) >= 60 else 0
			if what == "Y tapped":
				i.heavy = t == 0
				i.heavyHeld = t < 4
			elif what == "B tapped":
				i.sig = t == 0
				i.sigHeld = t < 4
			elif what == "B held" or what == "B held, then the stick":
				i.sig = t == 0
				i.sigHeld = t < 240
			elif what == "taunt":
				i.taunt = 1 if t == 0 else 0
		SimCore.step(S, ins if not bots else [null, null])
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "stick_full_send":
				cues.append(String(e.source))
			if String(e.type) == "launch_plan" and int(e.target) == 1 and first == "":
				first = "%s %.3f %.3f" % [String(e.chosen), D.vx, D.vy]
		S.out.fx.clear()
		S.out.feed.clear()
	var h: String = str(SimHash.stateHash(S))
	var pack: bool = S.hordeOn
	SimCore.dispose(S)
	return [h, cues, first, pack]


## Everything else is as it was: the same match to the bit with the switch on and off.
func _same(ci: bool) -> void:
	for what in ["flick", "short hold", "away to the top", "up to the top", "down to the top", "Y tapped", "B tapped", "B held", "taunt"]:
		var got: Array = []
		for on in [1, 0]:
			DirStick.throwForce = on
			got.append(_press(what, 71, 420))
		ok(got[0][0] == got[1][0] and not got[0][1].has("throw"), "%s: the same match with the switch on and off (first launch: %s)" % [what, got[0][2] if got[0][2] != "" else "none"])
	var b: Array = []
	for on in [1, 0]:
		DirStick.throwForce = on
		b.append(_press("B held, then the stick", 72, 420))
	ok(b[0][1] == b[1][1] and not b[0][1].has("throw") and b[0][2] == b[1][2] and b[0][2] != "", "a full B with the stick pushed toward under it: B's send, the same on and off (%s)" % b[0][2])
	for seed in ([81] if ci else [81, 82, 83]):
		var a: Array = []
		for on in [1, 0]:
			DirStick.throwForce = on
			a.append(_press("bots", seed, 1800 if ci else 3600))
		ok(a[0][0] == a[1][0], "computer against computer, seed %d: the same match with the switch on and off" % seed)
	var h: Array = []
	for on in [1, 0]:
		DirStick.throwForce = on
		h.append(_press("pile-on", 91, 1300, true))
	ok(h[0][0] == h[1][0] and h[0][3] and not h[0][1].has("throw"), "Pile-On, a seat holding toward to the top again and again: the same with the switch on and off")
	DirStick.throwForce = 1
	var c: Array = [_throw(3, 3, 0.0, SimStrikeRead.RIGHT, 600), _throw(3, 3, 0.0, SimStrikeRead.RIGHT, 600)]
	ok(c[0].fam == "throw" and c[0].hash == c[1].hash, "the same throw twice: the same match to the bit")
