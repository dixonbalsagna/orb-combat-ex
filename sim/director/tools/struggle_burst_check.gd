extends SceneTree
## The struggle's burst (interrupts.json beamStruggle.burst; Combat, docs/combat/pending/struggle-end; sim/director/beam.gd _fling, _slideBack):
## a beam struggle that ends on time goes off where the point stands and throws them.
##   seen: at every place the point can stand, the blast, the throw and the ending are one tick; the loser is launched and goes at least
##     4 body heights, further than the winner, and further the nearer the point is to him;
##   won: the winner is never launched, faces him, and is free on that tick; X pressed in the blow's freeze is a chase on the first tick after it;
##   even: both are launched, and as far as each other;
##   low: one on the ground under the other, the point over him, still goes across, and isn't driven into the ground where he stands. On level ground the row
##     finds for itself: thrown into a steep hillside he lands on it, a few body heights off, with World's small crater (the old blast took the hill away first). How low he is counts from the ground as it was, not from the bottom of the blast's own hole;
##   finisher: won against a fighter who is open on the brink, it still starts the winner's finisher, and the finisher plays to its end;
##   crater: with World's meeting crater on as well, one blast and never two;
##   through: pushed all the way into the loser, the winner's beam runs on through him, and the point goes off on him (--through runs only this);
##   same: with it on or off, the same struggles have the same winners at the same price, and off nobody is thrown;
##   again: a match between computers with it on, twice, is one hash;
##   run: when the last window closes the point breaks through to a body height from the loser over run.ticks ticks and goes off there (even, it stands); a press on
##     the window's last tick still counts, and nothing pressed after it does: flick, let-go or guard; who won, the price and the throw are by the point as pushing closed;
##   freeze: after a run the blow holds the fight run.freezeTicks ticks, won or even;
##   rewind: a match taken back into the middle of the run, as a network match is, plays on to the same state.
##   godot --headless --path . --script res://sim/director/tools/struggle_burst_check.gd [-- --table]

const BH: float = 75.0
var _bad: int = 0
var _long: int = 45   # how many ticks after the ending _end goes on


func _ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		_bad += 1


## Two fighters dx body heights apart (D above A by dy), `up` over the ground, in a struggle that is made to end on time with the point at `mid`.
## Returns what the ending did and where they were 45 ticks on. press: the winner presses X on the tick after it.
func _end(mid: float, dx: float, dy: float, up: float, tier: float = 1.0, press: bool = false, brink: bool = false, open: bool = false) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"intro": false, "v2": [true, true], "horde": false})
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _k in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	var place: Array = _level(S) if open else [A.x, 0.0]
	if open and float(place[0]) >= 0.0:
		A.x = place[0]
	D.x = SimWrap.wrap(A.x + dx * BH)
	var g: float = maxf(WorldTerrain.groundY(S, A.x, A.z), WorldTerrain.groundY(S, D.x, D.z))
	A.y = g + up * BH
	D.y = A.y + dy * BH
	for f in S.fighters:
		f.ai = null
		f.ki = 100.0
		f.hp = 100000.0
		f.tier = tier
		f.vx = 0.0
		f.vy = 0.0
	var ex = DirExchange.newEx(A, D, "sig")
	A.state = "locked"
	D.state = "locked"
	DirExchange.install(S, ex)
	DirBeam.startClash(S, ex, "", 0.0)
	for _k in range(20):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	var rb = DirBeam._struggleBeat(ex)
	rb.args.bs.mid = mid
	S.game.clash.mid = mid
	rb.args.bs.t0 = ex.t - float(int(DirBeam._bs().pulses) * int(DirBeam._bs().pulseTicks) + int(DirBeam._bs().surgeTicks) - 1) / 60.0   # the last tick of the last window is next
	var W = A if mid > 0.5 else D
	var L = D if mid > 0.5 else A
	if _wide > 0.0:
		var h := SimState.Beam.new()
		h.A = W; h.ox = W.x; h.oy = W.y + 38.0; h.ux = 1.0; h.uy = 0.0; h.len = 1.0; h.p = 1.0; h.stopAt = 0.0; h.life = 99.0; h.hw = _wide; h.clashing = true
		S.beams.append(h)
	if brink:
		L.wear[SimWounds.CORE] = int(L.wd.stageAt[2])   # the core broken, as a match breaks it
		SimWounds.updateStages(S, L)
		L.brinkOpen = true
		L.brinkEx = -5
	var r := {"tick": -1, "blast": -1, "late": 0, "how": "", "source": "", "go": [0.0, 0.0], "launched": [false, false], "free": -1, "face": 0.0, "cool": -1.0, "acts": -1, "fires": 0, "hits": [], "fin": false, "ended": false, "frozen": 0, "leave": [], "path": [], "rise": place[1], "sank": 0.0}
	S.out.fx.clear()
	var p0: Array = []
	var owed: bool = press   # the winner's X, held over the freeze as the game's own input does (it goes on a tick the match runs)
	var ran: int = 0
	for t in range(900 if brink else 35 + _long):
		var i := SimIntent.new()
		if owed and int(r.tick) >= 0:
			i.light = true
			i.lightHeld = true
		p0 = [[A.x, A.y], [D.x, D.y]] if int(r.tick) < 0 else p0
		var holes: int = S.craters.size()
		var bed: float = WorldTerrain.groundY(S, L.x)
		var met: int = L.flightHits
		var live: bool = SimCore.step(S, [i, SimIntent.new()] if W == A else [SimIntent.new(), i])
		if live and int(r.tick) >= 0:
			ran += 1
			owed = owed and not i.light
			(r.path as Array).append(_at(S, p0))
		elif int(r.tick) >= 0:
			r.frozen = int(r.frozen) + 1
			if ran == 0:
				r["own"] = int(r.get("own", 0)) + 1   # the ending's own stop: until the match first runs again
			else:
				(r.get_or_add("later", []) as Array).append(ran)   # another stop, after so many ticks the match ran
		var boom: bool = false
		for e in S.out.fx:
			if e.type == "fire":
				boom = true
				r.fires = int(r.fires) + 1
			elif e.type == "cue" and String(e.kind) == "beam_end":
				r.tick = S.tick
				r.how = String(e.text)
				r.source = String(e.source)
			elif e.type == "building_hit" and int(e.actor) == S.fighters.find(L):
				(r.hits as Array).append("building %d of %d floors, %s, he brings %.2f of what it takes" % [int(e.b), int(S.buildings[int(e.b)].floors), String(e.text), float(e.amount)])
		if int(L.flightHits) > met and (r.hits as Array).is_empty():   # met the way main's data has it, which tells no name
			(r.hits as Array).append("a building")
		if boom and int(r.blast) < 0:
			r.blast = S.tick
		if int(r.tick) == S.tick:
			r["beam"] = _beam_out(S, W, p0)
			r["holes"] = S.craters.size() - holes
			r.leave = [A.vx, A.vy, D.vx, D.vy]
			r.sank = (bed - WorldTerrain.groundY(S, L.x)) / BH   # the hole under the loser, before he has moved
			r.launched = [A.state == "launched", D.state == "launched"]
			r.face = W.face * SimMathx.jsign(SimWrap.sdx(W.x, L.x))
			r.cool = S.dirS.cool
			r.fin = S.dirS.ex != null and DirExchange.finisherPlanned(S.dirS.ex)
		if int(r.tick) >= 0:
			for o in S.beams:
				if o.A == W and o.life < 50.0:   # the one that goes on (_through's stand-in for the struggle's lives longer)
					r["last"] = 1 + int(r.get("own", 0)) + ran   # the picture, 1 the first after the struggle
					(r.get_or_add("drawn", []) as Array).append(_drawn(o, int(r.last)))
					if o.t > 0.4 and not r.has("tail"):   # BeamView.tail_at: from here its tail leaves the hand
						r["tail"] = int(r.last)
			if int(r.free) < 0 and W.state == "free":
				r.free = S.tick
			if press and int(r.acts) < 0 and S.out.fx.any(func(e): return e.type == "cue" and String(e.kind) == "chase" and String(e.text) == "start" and int(e.actor) == S.fighters.find(W)):
				r.acts = ran
			for k in range(2):
				var f = S.fighters[k]
				r.go[k] = maxf(float(r.go[k]), SimDetMath.hypot(SimWrap.sdx(float(p0[k][0]), f.x), f.y - float(p0[k][1])) / BH)
			if boom and S.tick > int(r.tick) and S.tick <= int(r.tick) + 12:
				r.late = int(r.late) + 1
			if brink and S.dirS.ex == null:
				r.ended = true
				r["pause"] = S.dirS.cool
				r["held"] = S.game.ko == null
				break
			if not brink and S.tick >= int(r.tick) + _long:
				break
		S.out.fx.clear()
		S.out.feed.clear()
	r["win"] = S.fighters.find(W)
	r["side"] = absf(SimWrap.sdx(float(p0[1 - int(r.win)][0]), L.x)) / BH
	SimCore.dispose(S)
	return r


func _init() -> void:
	SimInputData.load_and_apply()
	if OS.get_cmdline_user_args().has("--through"):
		DirBeam.burstForce = 1
		_through()
		_drawn_out()
		print("STRUGGLE BURST, through: %d check(s) failed" % _bad)
		quit(1 if _bad > 0 else 0)
		return
	if OS.get_cmdline_user_args().has("--table"):
		_table()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("--finisher"):
		DirBeam.burstForce = 1
		_finisher()
		quit(1 if _bad > 0 else 0)
		return
	for bt in [false, true]:   # main's struggle, and the beam trial's
		DirBeamSpace.setForce(1 if bt else -1)
		DirBeam.burstForce = 1
		var nm: String = "the trial's struggle" if bt else "main's struggle"
		var band: float = float(DirBeam._bs().drawBand)
		_seen(nm, band)
		_even(nm, band)
		_low(nm)
	_finisher()
	_crater()
	_through()
	_drawn_out()
	_same()
	_again()
	_run()
	_rewind()
	DirBeam.burstForce = -1
	print("STRUGGLE BURST: %d check(s) failed" % _bad)
	quit(1 if _bad > 0 else 0)


func _seen(nm: String, band: float) -> void:
	var one: Array = []
	var small: Array = []
	var won: Array = []
	var grows: bool = true
	var says: Array = []
	for sd in [1.0, -1.0]:
		var before: float = 0.0
		for lead in [band + 0.01, 0.15, 0.25, 0.35, 0.45]:
			var r: Dictionary = _end(0.5 + sd * lead, 16.0, 0.0, 12.0)
			var w: int = int(r.win)
			var at: String = "%.2f" % (0.5 + sd * lead)
			if r.how != "time" or r.source != "burst" or int(r.blast) != int(r.tick) or int(r.late) > 0 or not bool(r.launched[1 - w]):
				one.append([at, r.how, r.source, r.blast, r.tick, r.late, r.launched])
			if float(r.go[1 - w]) < 4.0 or float(r.go[1 - w]) <= float(r.go[w]) + 1.0:
				small.append([at, r.go])
			if bool(r.launched[w]) or int(r.free) != int(r.tick) or float(r.face) <= 0.0 or float(r.cool) > 0.0:
				won.append([at, r.launched, r.free, r.tick, r.face, r.cool])
			grows = grows and float(r.go[1 - w]) >= before - 0.05
			before = float(r.go[1 - w])
			if sd > 0.0:
				says.append("%s: %.1f and %.1f" % [at, float(r.go[1 - w]), float(r.go[w])])
	_ok(one.is_empty(), "%s, seen: ten places the point can stand, each a blast, a throw and an ending in one tick, and no second blast (wrong: %s)" % [nm, str(one)])
	_ok(small.is_empty() and grows, "%s, seen: the loser goes at least 4 body heights, further than the winner, and further the nearer the point is (loser and winner by point: %s; wrong: %s)" % [nm, ", ".join(says), str(small)])
	_ok(won.is_empty(), "%s, won: the winner is never launched, faces him, and is free on that tick with no pause on his next press (wrong: %s)" % [nm, str(won)])
	var pr: Dictionary = _end(0.7, 16.0, 0.0, 12.0, 1.0, true)
	_ok(int(pr.acts) >= 1 and int(pr.acts) <= 2, "%s, won: X pressed as it goes off is a chase after the loser on the first tick the match runs again (%d)" % [nm, int(pr.acts)])


func _even(nm: String, band: float) -> void:
	var bad: Array = []
	var far: Array = []
	for m in [0.5, 0.5 + band * 0.5, 0.5 - band * 0.5]:
		var r: Dictionary = _end(m, 16.0, 0.0, 12.0)
		far = r.go
		if r.how != "detonate" or r.source != "burst" or int(r.blast) != int(r.tick) or not bool(r.launched[0]) or not bool(r.launched[1]) or absf(float(r.go[0]) - float(r.go[1])) > 0.1 * float(r.go[0]) or float(r.go[0]) < 4.0:
			bad.append([m, r.how, r.launched, r.go])
	_ok(bad.is_empty(), "%s, even: both are launched, as far as each other (%.1f and %.1f body heights; wrong: %s)" % [nm, float(far[0]), float(far[1]), str(bad)])


## The level dry places on this world, the levelest first: [x, how many body heights the ground rises and falls over 16 each way]. Looked for once: every match here is on the same world.
## Which one is clear of buildings is not asked here: a sent body also meets a house that stands behind the line (brunt.json reachBH), so _low flies there and moves on when a loser meets one.
static var _places: Array = []
static var _spot: Array = []

func _level(S: SimState) -> Array:
	if not _spot.is_empty():
		return _spot
	for i in range(int(SimConst.W / 300.0)):
		var x: float = float(i) * 300.0
		var lo: float = 1.0e9
		var hi: float = -1.0e9
		var good: bool = true
		for k in range(-16, 17):
			var at: float = SimWrap.wrap(x + float(k) * BH)
			var h: float = WorldTerrain.groundY(S, at)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			if WorldWater.surfaceAt(S, at) >= h or (hi - lo) / BH > 2.0:
				good = false
				break
		if good and not S.buildings.any(func(b): return b.alive and absf(b.z) < 4.0 * BH and absf(SimWrap.sdx(x, b.x)) < 18.0 * BH + b.w):   # plainly on the line: not worth a flight
			_places.append([x, (hi - lo) / BH])
	_places.sort_custom(func(a, b): return float(a[1]) < float(b[1]) or (float(a[1]) == float(b[1]) and float(a[0]) < float(b[0])))
	_spot = [-1.0, 1.0e9] if _places.is_empty() else _places.pop_front()
	return _spot


## One above the other, or the loser low: he goes across, not into the ground under him.
func _low(nm: String) -> void:
	var bad: Array = []
	var says: Array = []
	var met: Array = []
	var left: Array = []   # the places he met a building at
	for _try in range(12):
		bad = []
		says = []
		met = []
		for c in [[0.3, 0.0, 12.0, 0.0], [0.3, 6.0, 12.0, 0.0], [0.3, 0.7, 9.0, 1.0], [0.7, 0.0, -12.0, 14.0], [0.3, 12.0, 0.0, 0.0]]:
			var r: Dictionary = _end(float(c[0]), float(c[1]), float(c[2]), float(c[3]), 1.0, false, false, true)
			says.append("%.1f" % float(r.side))
			met.append_array(r.hits)
			if float(r.side) < 3.5 or not bool(r.launched[1 - int(r.win)]):
				bad.append([c, r.side, r.go, r.launched])
		if met.is_empty():
			break
		var x0: float = float(_spot[0])
		left.append("%.0f: %s" % [x0, String(met[0])])
		_places = _places.filter(func(p): return absf(SimWrap.sdx(x0, float(p[0]))) > 16.0 * BH)   # the same building stands by the places next to it
		if _places.is_empty():
			break
		_spot = _places.pop_front()
	_ok(met.is_empty() and float(_spot[1]) <= 2.0, "%s, low: they stand where the ground is level and no loser meets a building (at %.0f it rises and falls %.1f body heights over 32; at most 2; places left for a building: %s)" % [nm, float(_spot[0]), float(_spot[1]), str(left)])
	_ok(bad.is_empty(), "%s, low: under or over the other, or standing on the ground, the loser still goes across (%s body heights; wrong: %s)" % [nm, ", ".join(says), str(bad)])
	var way: Dictionary = DirBeam._bs().burst.way
	var had: Array = [way.down, way.lowBh]
	way.down = 1.0
	way.lowBh = 0.0
	var c0: Dictionary = _end(0.7, 0.0, -12.0, 14.0, 1.0, false, false, true)
	way.down = had[0]
	way.lowBh = had[1]
	_ok(float(c0.side) < 3.5 and (c0.hits as Array).is_empty(), "%s, low, the control: thrown straight along the beams' line he's driven into the ground under him, and no building stops him (%.1f body heights across; met: %s)" % [nm, float(c0.side), str(c0.hits)])
	# the blast's own hole: under lowBh over the ground as it was he goes up and across, whatever is dug under him, by World's crater or by the old blast
	var was = WorldStruggleMeet.block().get("enabled", false)
	var low: Array = []
	var down: Array = []
	var dug: Array = [0.0, 0.0]
	var bhs: float = float(DirBeam._bs().burst.way.lowBh)
	var climb := func(r: Dictionary) -> float: return snappedf(rad_to_deg(WorldPlanet.atan2f(float(r.leave[3]), absf(float(r.leave[2])))), 0.1)
	for on in [false, true]:
		WorldStruggleMeet.block()["enabled"] = on
		for h in [bhs - 0.1, bhs - 0.4]:
			var r: Dictionary = _end(0.7, 0.0, -12.0, 12.0 + h, 3.0, false, false, true)
			dug[int(on)] = maxf(float(dug[int(on)]), float(r.sank) - (bhs - h))
			low.append(climb.call(r))
		down.append(climb.call(_end(0.7, 0.0, -12.0, 12.0 + bhs + 0.5, 3.0, false, false, true)))
	WorldStruggleMeet.block()["enabled"] = was
	_ok(low.min() > 0.0 and float(dug[1]) > 0.0, "%s, low, the hole: just under %.0f body heights he leaves upward, %s degrees without World's crater and with it, though the hole puts him over that height (by %.2f and %.2f)" % [nm, bhs, str(low), float(dug[0]), float(dug[1])])
	_ok(down.max() < 0.0, "%s, low, the hole's control: half a body height over that he leaves the other way, a little down (%s)" % [nm, str(down)])


func _finisher() -> void:
	DirBeamSpace.setForce(1)
	var r: Dictionary = _end(0.7, 16.0, 0.0, 12.0, 1.0, false, true)
	_ok(int(r.blast) == int(r.tick) and int(r.tick) >= 0 and bool(r.launched[1]) and bool(r.fin) and bool(r.ended), "finisher: won against a fighter open on the brink, the blast and the throw come first and the winner's finisher still plays to its end (blast %d, end %d, thrown %s, finisher %s, ended %s)" % [int(r.blast), int(r.tick), str(r.launched[1]), str(r.fin), str(r.ended)])
	# the burst has no pause after it, but a finisher it started has: a loser who holds on isn't struck on the tick it ends
	var c: Dictionary = DirData.contest()
	var was: float = float(c.floor)
	c.floor = 1.0   # he is sure to hold on
	var h: Dictionary = _end(0.7, 16.0, 0.0, 12.0, 1.0, false, true)
	c.floor = was
	_ok(bool(h.ended) and bool(h.get("held", false)) and float(h.get("pause", 0.0)) > 0.0, "finisher: the loser holds on, and the winner has the pause every finisher has after it (held on %s, %.2f s; %.2f s in the match above)" % [str(h.get("held", false)), float(h.get("pause", 0.0)), float(r.get("pause", 0.0))])


## Above 0: the winner's beam in the struggle is this wide (_through; _end starts a struggle without the beams that met).
var _wide: float = 0.0


## The winner's own beam on the tick the struggle ends: [degrees between its line and the struggle's, how far past the loser it reaches and how far short of
## him its front stands (body heights), the seconds it has left]; empty without one.
func _beam_out(S: SimState, W, p0: Array) -> Array:
	var b = null
	for o in S.beams:
		if o.A == W:
			b = o
	if b == null:
		return []
	var w: int = S.fighters.find(W)
	var dx: float = SimWrap.sdx(float(p0[w][0]), float(p0[1 - w][0]))
	var dy: float = float(p0[1 - w][1]) - float(p0[w][1])
	var far: float = maxf(SimDetMath.hypot(dx, dy), 1.0)
	var along: Callable = func(s: float) -> float: return ((SimWrap.sdx(float(p0[w][0]), b.ox) + b.ux * s) * dx + (b.oy - 38.0 - float(p0[w][1]) + b.uy * s) * dy) / far
	return [rad_to_deg(acos(clampf((b.ux * dx + b.uy * dy) / far, -1.0, 1.0))), (float(along.call(b.len)) - far) / BH, (far - float(along.call(b.p * b.len))) / BH, b.life - b.t, b.hw]


## Pushed all the way (the point on the loser, 1 or 0): with World's meeting crater off, as the game is, and on. The beam and the word for the blast are two faults, so they are two rows.
func _through() -> void:
	DirBeamSpace.setForce(1)
	var was = WorldStruggleMeet.block().get("enabled", false)
	var beam: Array = [[], []]
	var word: Array = [[], []]
	var holes: Array = [[], []]
	var shut: Array = []
	var still: Array = []
	var after: Array = []
	_wide = DirBeamSpace.half(3)
	for on in 2:
		WorldStruggleMeet.block()["enabled"] = on == 1
		for c in [[1.0, 11.0, 0.0, 3.0], [0.0, 11.0, 0.0, 3.0], [1.0, 18.0, 2.0, 6.0]]:
			var r: Dictionary = _end(float(c[0]), float(c[1]), float(c[2]), float(c[3]))
			var b: Array = r.get("beam", [])
			(beam[on] as Array).append(b.map(func(v): return snappedf(float(v), 0.01)))
			shut.append([int(r.get("tail", -9)), int(r.get("last", -1))])
			(word[on] as Array).append("%s %s" % [r.how, r.source])
			(holes[on] as Array).append(int(r.get("holes", -1)))
			still.append(int(r.get("own", 0)))
			after.append("%s %s" % [str(r.get("later", [])), str(r.hits)])
	var th: Dictionary = DirBeam._bs().burst.through
	DirBeam._bs().burst["through"] = {"life": 0.42, "ticks": 0}
	var c0: Dictionary = _end(1.0, 11.0, 0.0, 3.0)
	var cut: Array = [int(c0.get("tail", -9)), int(c0.get("last", -1))]
	DirBeam._bs().burst["through"] = th
	WorldStruggleMeet.block()["enabled"] = was
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx/burst.json"))
	var cloud: int = int(look.get("gone_tick", 26))   # VFX's: the picture the last of the cloud is seen in
	var full: float = _wide
	_wide = 0.0
	var good: Callable = func(b: Array) -> bool: return b.size() == 5 and float(b[0]) < 3.0 and float(b[1]) > 1.0
	_ok((beam[0] as Array).all(good), "through, the control: without World's crater the winner's beam runs along the struggle's line and on past the loser (degrees off it, body heights past him, front short of him, seconds left: %s)" % str(beam[0]))
	_ok((beam[1] as Array).all(good) and (beam[1] as Array).all(func(b): return float(b[2]) < 1.0), "through, the beam: with World's crater it does the same, its front already at the loser, so nothing on the way is dug twice (%s)" % str(beam[1]))
	_ok((word[0] + word[1]).all(func(t): return t == "overwhelmed burst"), "through, the word: the ending says it goes off, which is what opens the blast and ends the clash's air (off %s, on %s)" % [str(word[0]), str(word[1])])
	_ok((beam[0] + beam[1]).all(func(b): return (b as Array).size() == 5 and float(b[4]) >= 0.8 * full), "through, the width: it goes on at least 0.8 as wide as the winner's beam in the struggle (%.0f; %s)" % [full, str((beam[0] + beam[1]).map(func(b): return b[4] if (b as Array).size() == 5 else -1.0))])
	var ends: Callable = func(c: Array) -> bool: return int(c[1]) - int(c[0]) in range(2, 8) and absi(int(c[1]) - cloud) <= 2
	_ok(shut.all(ends), "through, the end: its tail leaves the hand and it is gone within 3 to 8 pictures, within 2 of the last of the cloud (%d), at any distance (first and last picture of the closing, a later stop's own ticks left out: %s)" % [cloud, str(shut)])
	_ok(not ends.call(cut), "through, the end's control: a life of 0.42 alone, no older for his being near, is told apart (%s)" % str(cut))
	var stop: int = int(DirBeam._bs().burst.run.freezeTicks)
	_ok(still.all(func(n): return absi(int(n) - stop) <= 1), "through, the stop: the match stands still about as long as at a win with a break-through, and the loser leaves (%d ticks; %s; other stops in the 45 ticks after, by the ticks the match had run, and what he met: %s)" % [stop, str(still), str(after)])
	print("  through, holes dug on that tick (a figure, no row): without World's crater %s, with it %s" % [str(holes[0]), str(holes[1])])


## A beam of the winner's as it is painted (render/core/beam_view.gd): [the picture, its strength with Rendering's throughRunsOut on, and off, how far its tail is from the hand and
## how far out its front is (body heights), whether BeamView takes it for the one that goes on].
func _drawn(o, pic: int) -> Array:
	var was: bool = BeamView.runs_out
	BeamView.runs_out = true
	var on: float = BeamView.strength(o.t, o.life, 0.0, BeamView.whole_s(o))
	BeamView.runs_out = false
	var off: float = BeamView.strength(o.t, o.life, 0.0, BeamView.whole_s(o))
	BeamView.runs_out = was
	return [pic, on, off, BeamView.tail_at(o) / BH, float(o.p) * float(o.len) / BH, BeamView.goes_through(o)]


## The beam that goes on, from a struggle played to its end, against docs/design/struggle-endings.md, bar 2: in every picture from 2 to 20 it runs from the hand to past the far edge of the
## cloud, and it ends within 4 pictures of the cloud. Rendering's throughRunsOut only changes how strongly it is painted, so that is what tells it on from off.
## (render/tools/after_check.gd has the same switch on beams it makes itself.)
func _drawn_out() -> void:
	var cloud_r: float = 2.8   # the cloud's radius at its widest, body heights (counted on the film of 29 December)
	DirBeamSpace.setForce(1)
	var meet = WorldStruggleMeet.block().get("enabled", false)
	WorldStruggleMeet.block()["enabled"] = true
	var force: int = DirBeam.burstForce
	DirBeam.burstForce = 1
	_wide = DirBeamSpace.half(3)
	print("  drawn, the switches as this check sets them: burstForce 1, DirBeamSpace 1, struggleMeet true, throughRunsOut on and off for every picture (the data says %s)" % str(BeamView.runs_out_data()))
	var cases: Array = [["the first seat wins", 1.0, 11.0, 0.0, 3.0], ["the second seat wins", 0.0, 11.0, 0.0, 3.0], ["far apart", 1.0, 18.0, 2.0, 6.0]]
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx/burst.json"))
	var cloud: int = int(look.get("gone_tick", 26))
	var weakest: Callable = func(run: Array, col: int) -> float:
		var least: float = 1.0
		for d in run:
			if int(d[0]) >= 2 and int(d[0]) <= 20:
				least = minf(least, float(d[col]))
		return least
	var good_on: Array = []
	var good_off: Array = []
	var ends: Array = []
	var said: Array = []
	for c in cases:
		var run: Array = _end(float(c[1]), float(c[2]), float(c[3]), float(c[4])).get("drawn", [])
		var pics: Dictionary = {}
		var out: bool = true   # from the hand to past the far edge of the cloud, in every picture from 2 to 20
		var far: float = SimDetMath.hypot(float(c[2]), float(c[3])) + cloud_r
		var tail: int = -1
		var last: int = -1
		var front: float = 0.0
		for d in run:
			if int(d[0]) >= 2 and int(d[0]) <= 20:
				pics[int(d[0])] = true
				out = out and float(d[3]) <= 0.0 and float(d[4]) >= far and d[5] == true
			if tail < 0 and float(d[3]) > 0.0:
				tail = int(d[0])
			if float(d[1]) > 0.0:
				last = int(d[0])
			front = maxf(front, float(d[4]))
		var on: float = weakest.call(run, 1)
		var off: float = weakest.call(run, 2)
		good_on.append(out and pics.size() == 19 and on >= 0.999)
		good_off.append(out and pics.size() == 19 and off >= 0.999)
		ends.append(last)
		said.append("%s: %d of 19 pictures there, from the hand to past the cloud in all of them %s; at its weakest %.2f of its strength with the switch on, %.2f with it off; its tail leaves the hand at %d, it is last seen at %d, its front gets %.0f body heights out, %.0f past where the loser was hit" % [
			str(c[0]), pics.size(), "yes" if out else "NO", on, off, tail, last, front, front - far + cloud_r])
	for line in said:
		print("  drawn, " + line)
	_ok(good_on.all(func(g): return g), "drawn, the switch on: in every picture from 2 to 20 the winner's beam runs from the hand to past the cloud at full strength, from either seat and far apart %s" % str(good_on))
	_ok(good_off.all(func(g): return not g), "drawn, the control: with throughRunsOut off the same beams fail that row, every one %s" % str(good_off))
	_ok(ends.all(func(n): return int(n) > 0 and absi(int(n) - cloud) <= 4), "drawn, the end: it is last seen within 4 pictures of the last of the cloud (%d; %s)" % [cloud, str(ends)])
	var by_time: Array = []
	var same: bool = true
	for mid in [0.7, 0.3]:
		var r: Dictionary = _end(float(mid), 11.0, 0.0, 3.0)
		var run: Array = r.get("drawn", [])
		same = same and String(r.how) == "time" and run.all(func(d): return d[5] == false and d[1] == d[2])
		by_time.append("%s, seat %d wins: %d pictures with a beam of his, %d of them taken for one that goes on" % [str(r.how), int(r.win) + 1, run.size(), run.filter(func(d): return d[5] == true).size()])
	_ok(same, "drawn, a struggle that ends by time: no beam goes on, and the switch changes nothing (%s)" % str(by_time))
	_long = 240
	var free: Array = [[], []]   # the ticks until the winner may act again: today's ending, and this one
	for k in 2:
		DirBeam.burstForce = k
		for mid in [1.0, 0.0]:
			var r: Dictionary = _end(float(mid), 11.0, 0.0, 3.0)
			(free[k] as Array).append(int(r.free) - int(r.tick) if int(r.free) >= 0 else -1)
	_long = 45
	_ok(range(2).all(func(i): return int(free[0][i]) > 0 and int(free[1][i]) > 0 and int(free[1][i]) <= int(free[0][i])), "drawn, the winner's hands: free again no later than after today's ending (ticks from the ending, each seat: today %s, now %s; -1: not within 240)" % [str(free[0]), str(free[1])])
	DirBeam.burstForce = force
	WorldStruggleMeet.block()["enabled"] = meet
	_wide = 0.0


## With World's meeting crater on (data/biomes/craters.json struggleMeet), it is the blast's damage and this is its look: still one blast, and the same throw.
func _crater() -> void:
	DirBeamSpace.setForce(1)
	var a: Dictionary = _end(0.7, 16.0, 0.0, 6.0)
	var was = WorldStruggleMeet.block().get("enabled", false)
	WorldStruggleMeet.block()["enabled"] = true
	var on: bool = WorldStruggleMeet.on()
	var b: Dictionary = _end(0.7, 16.0, 0.0, 6.0)
	var c: Dictionary = _end(0.5, 16.0, 0.0, 6.0)
	WorldStruggleMeet.block()["enabled"] = was
	_ok(on and int(a.fires) == 1 and int(b.fires) == 1 and int(c.fires) == 1 and int(b.blast) == int(b.tick) and int(b.late) == 0, "with World's meeting crater on there is still one blast, on the same tick (blasts %d without it, %d with it, %d at a tie)" % [int(a.fires), int(b.fires), int(c.fires)])
	# the crater never reaches into the throw. How far he is a set time after the blast isn't the measure: without the crater the old blast holds the match a tick longer, so he has flown a tick less by then.
	var d: Dictionary = _end(0.5, 16.0, 0.0, 6.0)      # even, without the crater
	var other: Dictionary = _end(0.75, 16.0, 0.0, 6.0)
	var won: Array = _same_throw(a, b)
	var tie: Array = _same_throw(d, c)
	var seen: Array = _same_throw(a, other)
	_ok(bool(won[0]) and bool(tie[0]) and not bool(seen[0]), "... and the same throw: he leaves as fast and the same way, and is at the same place on each tick the match runs until he comes down (won: %d ticks compared, %.4f body heights and %.4f in speed apart; even: %d, %.4f, %.4f; the control, the point elsewhere: %.2f and %.1f). The freeze is %d ticks without the crater and %d with it" % [int(won[1]), float(won[2]), float(won[3]), int(tie[1]), float(tie[2]), float(tie[3]), float(seen[2]), float(seen[3]), int(a.frozen), int(b.frozen)])


## Struggles against the medium computer, fought out by a player who holds and pushes on some of the beats: on and off, the same winners and price.
func _same() -> void:
	DirBeamSpace.setForce(1)
	var got: Array = []
	var flew: Array = [0, 0]
	for on in [0, 1]:
		DirBeam.burstForce = on
		var rows: Array = []
		for sd in range(1, 13):
			DirAI.level = "medium"
			var S := SimCore.createSim()
			SimCore.newMatch(S, sd, {"p1": false, "p2": true}, {"intro": false, "v2": [true, true], "horde": false})
			var A = S.fighters[0]
			var D = S.fighters[1]
			for f in S.fighters:
				f.hp = 100000.0
				f.ki = 100.0
			for _k in range(5):
				SimCore.step(S, [SimIntent.new(), null])
			D.x = SimWrap.wrap(A.x + 1200.0)
			A.y = maxf(WorldTerrain.groundY(S, A.x, A.z), WorldTerrain.groundY(S, D.x, D.z)) + 700.0
			D.y = A.y
			var ex = DirExchange.newEx(A, D, "sig")
			A.state = "locked"
			D.state = "locked"
			DirExchange.install(S, ex)
			DirBeam.startClash(S, ex, "", 0.0)
			var toward: int = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, D.x) >= 0.0 else SimStrikeRead.LEFT
			var flick: Array = []
			for t in range(400):
				var i := SimIntent.new()
				i.rsDir = toward
				i.rsHeld = true
				i.rsStart = t == 0 or flick.has(S.tick + 1)
				var hp: Array = [A.hp, D.hp]
				SimCore.step(S, [i, null])
				var over: bool = false
				for e in S.out.fx:
					if e.type == "cue" and String(e.kind) == "beam_pulse" and SimRng.keyed(sd, "check.beat", int(e.k)) < 0.6:
						flick.append(S.tick + 4)
					elif e.type == "cue" and String(e.kind) == "beam_end":
						rows.append([sd, String(e.text), int(e.actor), snappedf(hp[0] - A.hp, 0.1), snappedf(hp[1] - D.hp, 0.1)])
						flew[on] += int(A.state == "launched") + int(D.state == "launched") if String(e.text) != "overwhelmed" else 0
						over = true
				S.out.fx.clear()
				S.out.feed.clear()
				if over:
					break
			SimCore.dispose(S)
		got.append(rows)
	_ok((got[0] as Array).size() == 12 and str(got[0]) == str(got[1]), "same: 12 struggles against the medium computer have the same endings, winners and price with it on and off (off %s, on %s)" % [str(got[0]), str(got[1])])
	_ok(int(flew[0]) == 0 and int(flew[1]) >= 8, "same, the control: off, nobody is thrown when time runs out (%d); on, they are (%d)" % [int(flew[0]), int(flew[1])])


func _again() -> void:
	DirBeamSpace.setForce(1)
	DirBeam.burstForce = 1
	DirAI.level = "medium"
	var hs: Array = []
	var n: int = 0
	for _r in range(2):
		var S := SimCore.createSim()
		SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"intro": false, "v2": [true, true], "horde": false})
		var next: int = 60
		for t in range(5000):
			if t >= next and S.dirS.ex == null and S.fighters[0].state == "free" and S.fighters[1].state == "free" and S.game.ko == null:
				next = t + 700   # a struggle set between them, and the match goes on from however it ends
				for f in S.fighters:
					f.ki = 100.0
					f.state = "locked"
				var ex = DirExchange.newEx(S.fighters[0], S.fighters[1], "sig")
				DirExchange.install(S, ex)
				DirBeam.startClash(S, ex, "", 0.0)
			SimCore.step(S, null)
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "beam_end" and String(e.source) == "burst":
					n += 1
			S.out.fx.clear()
			S.out.feed.clear()
		hs.append(str(SimHash.stateHash(S)))
		SimCore.dispose(S)
	_ok(hs[0] == hs[1] and n >= 4, "again: a match between computers with %d bursts in it, played twice, is one hash" % (n / 2))


## Where the two are, body heights from where they stood as it went off, and whether each has the ground under his feet: [ax, ay, dx, dy, a down, d down].
func _at(S: SimState, p0: Array) -> Array:
	var o: Array = []
	for k in range(2):
		var f = S.fighters[k]
		o.append(SimWrap.sdx(float(p0[k][0]), f.x) / BH)
		o.append((f.y - float(p0[k][1])) / BH)
	for k in range(2):
		var f = S.fighters[k]
		o.append(f.y - WorldTerrain.groundY(S, f.x, f.z) < 5.0)
	return o


## Is it the same throw? The speed and the way each leaves with, and where each is, tick by tick the match ran (a freeze holds the clock, so it isn't counted), until
## either has come down in either of the two (there the ground may differ: a crater). [same, ticks compared, the widest difference in body heights, the leaving speeds' difference]
func _same_throw(a: Dictionary, b: Dictionary) -> Array:
	if (a.leave as Array).size() != 4 or (b.leave as Array).size() != 4:
		return [false, 0, -1.0, -1.0]
	var dv: float = 0.0
	for k in range(4):
		dv = maxf(dv, absf(float(a.leave[k]) - float(b.leave[k])))
	var wide: float = 0.0
	var n: int = 0
	for t in range(mini((a.path as Array).size(), (b.path as Array).size())):
		var p: Array = a.path[t]
		var q: Array = b.path[t]
		if p[4] or p[5] or q[4] or q[5]:
			break
		for k in range(4):
			wide = maxf(wide, absf(float(p[k]) - float(q[k])))
		n += 1
	return [dv < 0.001 and wide < 0.001 and n >= 20, n, wide, dv]


## One struggle from its start to a few ticks past its blast, the point set as its last window opens. dx body heights apart. plan: [tick from the window's last (0), what]
## pressed by the second fighter, who is losing or even: "flick", "away", "guard". level: both power bars held where they are, so two struggles of different
## lengths throw with the same power (a send's speed is by the bar, and it fills on every live tick). Returns the point tick by tick, the cues and the ending.
func _fight(mid: float, dx: float, plan: Array, ticks: int = -1, freeze: int = -1, level: bool = false) -> Dictionary:
	var ru: Dictionary = DirBeam._bs().burst.run
	var was: Array = [ru.ticks, ru.freezeTicks]
	ru.ticks = ticks if ticks >= 0 else ru.ticks
	ru.freezeTicks = freeze if freeze >= 0 else ru.freezeTicks
	var S := SimCore.createSim()
	var face: bool = plan.any(func(p): return p[1] in ["block", "tap"])   # these two are the face buttons' let-go and push
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"intro": false, "v2": [true, true], "horde": false, "pushMode": "face" if face else "stick"})
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _k in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	D.x = SimWrap.wrap(A.x + dx * BH)
	A.y = maxf(WorldTerrain.groundY(S, A.x, A.z), WorldTerrain.groundY(S, D.x, D.z)) + 12.0 * BH
	D.y = A.y
	for f in S.fighters:
		f.ai = null
		f.ki = 100.0
		f.hp = 100000.0
		f.vx = 0.0
		f.vy = 0.0
		f.state = "locked"
	var ex = DirExchange.newEx(A, D, "sig")
	DirExchange.install(S, ex)
	DirBeam.startClash(S, ex, "", 0.0)
	var bs: Dictionary = DirBeam._bs()
	var shut: int = int(bs.pulses) * int(bs.pulseTicks) + int(bs.surgeTicks)
	var out := {"mids": [], "close": {}, "end": {}, "closeRel": -1, "endRel": -1, "surges": 0, "strays": 0, "frozen": 0, "hurt": 0.0, "leave": [], "path": [], "kept": 0}
	var p0: Array = []
	var toward: int = SimStrikeRead.LEFT if SimWrap.sdx(A.x, D.x) >= 0.0 else SimStrikeRead.RIGHT
	var away: int = SimStrikeRead.RIGHT if toward == SimStrikeRead.LEFT else SimStrikeRead.LEFT
	for rel in range(1, shut + int(ru.ticks) + 60):
		if rel == shut - int(bs.surgeTicks) - 1:
			DirBeam._struggleBeat(ex).args.bs.mid = mid
			S.game.clash.mid = mid
		var i := SimIntent.new()
		for p in plan:
			if rel - shut >= int(p[0]) and rel - shut <= int(p[0]) + 2:
				var first: bool = rel - shut == int(p[0])
				if p[1] == "block":
					i.guard = true
					i.guardPress = first
					i.context = first
					i.contextHeld = true
				elif p[1] == "tap":
					i.light = first
					i.lightHeld = true
				else:
					i.rsDir = toward if p[1] == "flick" else away
					i.rsHeld = true
					i.rsStart = first
		var hp: float = D.hp
		p0 = [[A.x, A.y], [D.x, D.y]] if int(out.endRel) < 0 else p0
		if level and int(out.endRel) < 0:
			A.power = 0.0
			D.power = 0.0
		var live: bool = SimCore.step(S, [SimIntent.new(), i])
		if int(out.endRel) >= 0 and not live:
			out.frozen = int(out.frozen) + 1
		elif int(out.endRel) >= 0:
			(out.path as Array).append(_at(S, p0))
		for e in S.out.fx:
			if e.type != "cue":
				continue
			if String(e.kind) == "beam_close":
				out.close = {"who": int(e.actor), "text": String(e.text), "mid": float(e.amount), "n": int(e.n) - S.tick}
				out.closeRel = rel
			elif String(e.kind) == "beam_end":
				out.end = {"who": int(e.actor), "text": String(e.text), "x": float(e.x), "mid": float(e.amount), "source": String(e.source)}
				out.endRel = rel
				out.hurt = snappedf(hp - D.hp, 0.01)
				out.leave = [A.vx, A.vy, D.vx, D.vy]
			elif String(e.kind) == "beam_surge" and rel >= shut - 1 and int(e.actor) == 1:
				out.surges = int(out.surges) + 1
			elif String(e.kind) == "beam_stray" and rel >= shut - 1 and int(e.actor) == 1:
				out.strays = int(out.strays) + 1
		if S.game.clash != null and rel >= shut:
			out.mids.append(float(S.game.clash.mid))
			out.kept = float(DirBeam._struggleBeat(ex).args.bs.mid)
		S.out.fx.clear()
		S.out.feed.clear()
		if int(out.endRel) >= 0 and rel > int(out.endRel) + 40:
			break
	out["shut"] = shut
	SimCore.dispose(S)
	ru.ticks = was[0]
	ru.freezeTicks = was[1]
	return out


func _run() -> void:
	var was = WorldStruggleMeet.block().get("enabled", false)
	WorldStruggleMeet.block()["enabled"] = true
	DirBeam.burstForce = 1
	for bt in [false, true]:
		DirBeamSpace.setForce(1 if bt else -1)
		var nm: String = "the trial's struggle" if bt else "main's struggle"
		var ru: Dictionary = DirBeam._bs().burst.run
		var n: int = int(ru.ticks)
		var bad: Array = []
		var says: Array = []
		for c in [[0.62, 16.0], [0.75, 16.0], [0.75, 40.0], [0.3, 40.0], [0.9, 6.0], [0.95, 4.0]]:
			var r: Dictionary = _fight(float(c[0]), float(c[1]), [])
			var up: bool = float(c[0]) > 0.5
			var goal: float = maxf(absf(float(c[0]) - 0.5), 0.5 - float(ru.shortBh) / float(c[1]))
			var steps: bool = (r.mids as Array).size() == n + 1
			for k in range(1, (r.mids as Array).size()):
				steps = steps and (float(r.mids[k]) - float(r.mids[k - 1])) * (1.0 if up else -1.0) >= (0.0 if goal <= absf(float(c[0]) - 0.5) else 0.0001)
			var last: float = absf(float(r.mids[-1]) - 0.5) if not (r.mids as Array).is_empty() else -1.0
			says.append("%.2f at %d: %.3f" % [float(c[0]), int(c[1]), float(r.mids[-1]) if not (r.mids as Array).is_empty() else -1.0])
			if not steps or absf(last - goal) > 0.001 or int(r.closeRel) != int(r.shut) + 1 or int(r.endRel) != int(r.shut) + n + 1 or String(r.close.get("text", "")) != "win" or int(r.close.get("who", -1)) != (0 if up else 1) \
					or int(r.close.get("n", -1)) != n or absf(float(r.end.get("x", -1.0)) - float(r.mids[-1])) > 0.0001 or absf(float(r.end.get("mid", -1.0)) - float(c[0])) > 0.0001 or absf(float(r.kept) - float(c[0])) > 0.0001:
				bad.append([c, r.mids, r.close, r.end, r.closeRel, r.endRel, r.shut])
		_ok(bad.is_empty() and n > 0, "%s, run: the point breaks through to a body height from the loser, %d ticks from the close to the blast, and goes off there; who won is by the point as it closed (%s; wrong: %s)" % [nm, n, ", ".join(says), str(bad)])
		var even: Dictionary = _fight(0.5, 16.0, [])
		_ok((even.mids as Array).size() == n + 1 and (even.mids as Array).all(func(m): return absf(float(m) - 0.5) < 0.0001) and String(even.close.get("text", "")) == "even" and int(even.close.get("who", 9)) == -1 and String(even.end.get("text", "")) == "detonate" and int(even.endRel) == int(even.shut) + n + 1,
			"%s, run: even, it stands where it is for the same %d ticks (%s, %s)" % [nm, n, str(even.close), str(even.end)])
		var free: Dictionary = _fight(0.6, 16.0, [])
		var same: Array = []
		var told: Array = []
		for w in ["flick", "away", "tap", "block"]:
			for at in [1, 4, n]:
				var r: Dictionary = _fight(0.6, 16.0, [[at, w]])
				if str([r.mids, r.end, r.hurt, r.endRel, r.surges, r.strays]) != str([free.mids, free.end, free.hurt, free.endRel, 0, 0]):
					same.append([w, at, r.end, r.hurt, r.endRel, r.surges, r.strays])
			var just: Dictionary = _fight(0.6, 16.0, [[-1, w]])   # the control: a tick before the window ends each of them does something
			told.append(int(just.surges) + int(just.strays) > 0 if w in ["flick", "tap"] else String(just.end.get("source", "")) == "letgo")
		_ok(same.is_empty() and told == [true, true, true, true], "%s, run: a flick, a let-go, a face button or a guard pressed after the close changes nothing and isn't answered (twelve tried; wrong: %s); a tick before the window ends each one counts (%s)" % [nm, str(same), str(told)])
		var late: Dictionary = _fight(0.6, 16.0, [[-1, "flick"]])
		_ok(int(late.surges) == 1 and float(late.end.get("mid", 1.0)) < 0.55, "%s, run, the control: the same flick at the end of the window still pushes (%d surge, the point %.2f from 0.60)" % [nm, int(late.surges), float(late.end.get("mid", -1.0))])
		var old: Dictionary = _fight(0.75, 16.0, [], 0, -1, true)
		var ran: Dictionary = _fight(0.75, 16.0, [], -1, -1, true)
		var alike: Array = _same_throw(old, ran)
		var fills: Array = _same_throw(_fight(0.75, 16.0, [], 0), _fight(0.75, 16.0, []))   # the control: the bars left to fill, the run's extra ticks are in the speed
		_ok(int(old.endRel) == int(old.shut) + 1 and (old.close as Dictionary).is_empty() and absf(float(old.end.get("x", -1.0)) - 0.75) < 0.0001 and is_equal_approx(float(old.hurt), float(ran.hurt)) and float(ran.hurt) > 0.0 and bool(alike[0]) and not bool(fills[0]) and float(fills[3]) < 0.1,
			"%s, run: with 0 ticks it goes off where it stands on the next tick, and the price and the throw are the same with the run, at the same power (%.2f and %.2f; %d ticks of flight compared, %.4f body heights and %.4f in speed apart; the control, the power bars filling through the run's %d ticks: %.4f)" % [nm, float(old.hurt), float(ran.hurt), int(alike[1]), float(alike[2]), float(alike[3]), int(ru.ticks), float(fills[3])])
		_ok(int(ran.frozen) == int(ru.freezeTicks) and int(even.frozen) == int(ru.freezeTicks) and int(old.frozen) == 8, "%s, freeze: %d ticks after a run, won and even (%d and %d); without the run the old 8 (%d)" % [nm, int(ru.freezeTicks), int(ran.frozen), int(even.frozen), int(old.frozen)])
	WorldStruggleMeet.block()["enabled"] = was


## A struggle on the tick its last window closes, the point at `mid`.
func _closing(mid: float) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"intro": false, "v2": [true, true], "horde": false})
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _k in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	D.x = SimWrap.wrap(A.x + 16.0 * BH)
	A.y = maxf(WorldTerrain.groundY(S, A.x, A.z), WorldTerrain.groundY(S, D.x, D.z)) + 6.0 * BH
	D.y = A.y
	for f in S.fighters:
		f.ai = null
		f.ki = 100.0
		f.hp = 100000.0
		f.state = "locked"
	var ex = DirExchange.newEx(A, D, "sig")
	DirExchange.install(S, ex)
	DirBeam.startClash(S, ex, "", 0.0)
	for _k in range(400):
		_blank(S)
		var rb = DirBeam._struggleBeat(ex)
		if rb == null or rb.args.bs.has("run"):
			break
		rb.args.bs.mid = mid
		S.game.clash.mid = mid
	return S


## One tick with nobody pressing: its struggle cues.
func _blank(S: SimState) -> String:
	SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	var cues: String = ""
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) in ["beam_close", "beam_end"]:
			cues += "%s %s;" % [e.kind, e.text]
	S.out.fx.clear()
	S.out.feed.clear()
	return cues


## Kept in the run and taken back to it, as a network match is, the fight goes on to the same state and the same cues, though another struggle with the other winner has run
## in between: what the run keeps is all in the match's own state.
func _rewind() -> void:
	var was = WorldStruggleMeet.block().get("enabled", false)
	WorldStruggleMeet.block()["enabled"] = true
	DirBeam.burstForce = 1
	DirBeamSpace.setForce(1)
	var bad: Array = []
	var tried: int = 0
	var n: int = int(DirBeam._bs().burst.run.ticks)
	for mid in [0.7, 0.5]:
		for at in [0, 1, 4, n]:   # 0: the tick pushing closes, before the point has moved; n: the last before the blast
			var S: SimState = _closing(float(mid))
			for _k in range(at):
				_blank(S)
			var snap := NetSnapshot.take(S)
			var got: Array = []
			for pas in range(2):
				if pas == 1:
					var O: SimState = _closing(0.25)
					for _k in range(at + 3):
						_blank(O)
					SimCore.dispose(O)
					NetSnapshot.restore(S, snap)
				var cues: String = ""
				for _k in range(60):
					cues += _blank(S)
				got.append([str(SimHash.stateHash(S)).md5_text(), cues])
			var ends: String = "beam_end time;" if float(mid) > 0.6 else "beam_end detonate;"
			tried += int(String(got[0][1]).contains(ends))
			if str(got[0]) != str(got[1]) or String(got[0][1]).contains("beam_close") != (at == 0):
				bad.append([mid, at, got])
			SimCore.dispose(S)
	_ok(bad.is_empty() and tried == 8, "rewind: kept between the close and the blast (%d tries, won and even) and taken back there after another fight, it plays on to the same state and the same cues (wrong: %s)" % [tried, str(bad)])
	WorldStruggleMeet.block()["enabled"] = was


## The throws by the point, the tier and how far apart they are, for the numbers.
func _table() -> void:
	DirBeamSpace.setForce(1)
	DirBeam.burstForce = 1
	for tier in [1.0, 2.0, 3.0, 4.0]:
		for dx in [3.0, 16.0]:
			var s: Array = []
			for m in [0.5, 0.54, 0.6, 0.65, 0.7, 0.8, 0.95]:
				var r: Dictionary = _end(m, dx, 0.0, 8.0, tier)
				s.append("%.2f: %.1f / %.1f" % [m, float(r.go[1]), float(r.go[0])])
			print("TABLE tier %d, %d apart (loser / winner): %s" % [int(tier), int(dx), ", ".join(s)])
