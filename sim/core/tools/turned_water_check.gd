extends SceneTree
## Water kept by column goes with the line's ground (data/fight/swing.json waterFollows; a setup's "waterFollows").
## The fault, 1 January 2027: after the line had turned, a dig refilled columns from the start line's list of lakes, so a lake stood
## over dry land and shots burst on it. Both settings run. Off is today: it must show the fault, and what is real is compared with it.
var fails: int = 0
var was: Dictionary = {}   # the switch off: what each real water read after its dig
var windows: int = 0   # the flow windows open a few ticks into the last turn


func _ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _x(i: int) -> float:
	return (float(i) + 0.5) * SimConst.COL


func _ground(S: SimState, i: int) -> float:
	return WorldTerrain.groundY(S, _x(i))


func _depth(S: SimState, i: int) -> float:
	return WorldWater.depthAt(S, _x(i))


func _own(S: SimState, i: int) -> float:   # the planet's own water there, which is what the picture draws
	return SimField.nativeDepth(S, i, WorldTerrain.lowD(S)[i])


func _far(S: SimState, i: int) -> bool:
	return absf(SimWrap.sdx(S.fighters[0].x, _x(i))) > 3000.0 and absf(SimWrap.sdx(S.fighters[1].x, _x(i))) > 3000.0


func _count(S: SimState, x: float) -> int:
	var n: int = 0
	for e in S.out.fx:
		if e.type == "splash" and absf(SimWrap.sdx(x, e.x)) < 1500.0:
			n += 1
	S.out.fx.clear()
	return n


## A charged shot from height y over column i: [splashes, how far it flew along the line in its first 12 ticks].
func _shot(S: SimState, i: int, y: float, ux: float, uy: float) -> Array:
	S.shots.clear()
	S.out.fx.clear()
	var sh = SimShots.fire(S, 0, "charged", {"x": _x(i), "y": y, "z": 0.0, "ux": ux, "uy": uy})
	if sh == null:
		return [-1, 0.0]
	var n: int = 0
	var far: float = 0.0
	for k in range(180):
		SimCore.step(S)
		n += _count(S, _x(i))
		if k < 12 and S.shots.has(sh):
			far = maxf(far, absf(SimWrap.sdx(_x(i), sh.x)))
		if S.shots.is_empty():
			break
	return [n, far]


## The second fighter, sent down from height y over column i: the splashes it makes. He is put back afterwards.
func _fall(S: SimState, i: int, y: float) -> int:
	var f = S.fighters[1]
	var was_x: float = f.x
	var was_y: float = f.y
	S.out.fx.clear()
	f.launchBy = S.fighters[0]
	f.launchT = 1.0
	f.launchPower = 1.0
	f.launchSpecial = false
	f.state = "launched"
	f.stateT = 0.0
	f.hp = 1.0e9
	f.x = _x(i)
	f.y = y
	f.z = 0.0
	f.vx = 0.0
	f.vy = -600.0
	f.slide = 0.0
	f.bounces = 0.0
	f.wet = false
	f.aimB = -1
	f.splashed = PackedInt32Array()
	var n: int = 0
	for k in range(120):
		SimCore.step(S)
		n += _count(S, _x(i))
		if n > 0 or f.state != "launched":
			break
	f.state = "free"
	f.stateT = 0.0
	f.x = was_x
	f.y = was_y
	f.vx = 0.0
	f.vy = 0.0
	f.slide = 0.0
	f.wet = false
	for k in range(30):
		SimCore.step(S)
	S.out.fx.clear()
	return n


func _turn(S: SimState, deg: float) -> bool:
	if not SimSwing.ask(S, {"deg": deg, "cause": "launch"}):
		return false
	for k in range(2000):
		SimCore.step(S)
		if k == 3 or (k < 3 and not S.swing.active):
			windows = S.waterWin.size()
		if not S.swing.active:
			return true
	return false


func _kept(S: SimState) -> int:
	var n: int = 0
	for i in range(SimConst.NC):
		n += 1 if S.water[i] > 0.0 else 0
	return n


func _dig(S: SimState, i: int) -> void:
	WorldCrater.dig(S, _x(i), WorldCrater.impactEnergy(1200.0, 2.0), S.fighters[0], "impact")


## A dig in the bed of a real water. With the switch on the surface stays where it was and the depth is the planet's own (what
## the picture draws); where both settings are right (the start line's deep column), the two are the same. Off only prints.
func _bed(S: SimState, on: bool, key: String, i: int, what: String, asBefore: bool) -> void:
	var g0: float = _ground(S, i)
	var level: float = g0 + _depth(S, i)
	_dig(S, i)
	var g1: float = _ground(S, i)
	var d: float = _depth(S, i)
	_ok(g1 < g0 - 5.0, "%s: the dig took %.0f off the bed (column %d)" % [what, g0 - g1, i])
	if not on:
		was[key] = d
		print("      today: %s: %.0f deep, the planet's own %.0f, surface %.0f (was %.0f)" % [what, d, _own(S, i), g1 + d, level])
		return
	_ok(absf(g1 + d - level) < 5.0 and absf(d - _own(S, i)) < 0.5, "%s: %.0f deep, the surface still at %.0f (was %.0f), the planet's own %.0f" % [what, d, g1 + d, level, _own(S, i)])
	if asBefore:
		_ok(was.has(key) and absf(float(was[key]) - d) < 5.0, "%s: the depth it had with the switch off (%.1f, off %.1f)" % [what, d, float(was.get(key, -1.0))])


## The columns round a dig in a lake that hold another depth by column than the planet has there.
func _wrong(S: SimState, i: int) -> int:
	var n: int = 0
	for k in range(-60, 61):
		var c: int = posmod(i + k, SimConst.NC)
		if S.water[c] > 0.0 and absf(S.water[c] - _own(S, c)) > 0.5:
			n += 1
	return n


func _run(on: bool) -> void:
	var S := SimState.new()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 5, "planetGen": 3, "planetSize": "big", "waterFollows": on})
	print("--- waterFollows %s" % ("on" if S.waterFollowsOn else "off"))
	_ok(S.waterFollowsOn == on and S.frame != null, "the match reads the switch, on a field world")
	if SimSwing.data().get("waterFollows") != true:
		_ok(SimSwing.data().get("waterFollows") == false, "main's data has it off")
	else:
		print("      not asked: the data has the switch on")
	var lk = []
	var deep: int = -1
	var most: float = 150.0
	for l in S.planetRing.get("lakes", []):
		for k in range(int(l[3])):
			var i: int = posmod(int(l[0]) + k, SimConst.NC)
			if _far(S, i) and _ground(S, i) > WorldWater.SEA_LEVEL + 100.0 and _own(S, i) > most:
				most = _own(S, i)
				deep = i
				lk = l
	var sea: int = -1
	for i in range(0, SimConst.NC, 7):
		if _far(S, i) and _ground(S, i) < WorldWater.SEA_LEVEL - 300.0:
			sea = i
			break
	_ok(deep >= 0 and sea >= 0, "a real lake (column %d, %.0f deep) and sea (column %d) on the start line" % [deep, most, sea])
	if deep < 0 or sea < 0:
		return
	var s: Array = _shot(S, deep, _ground(S, deep) + _depth(S, deep) + 150.0, 0.05, -1.0)
	_ok(s[0] == 1, "start line, a shot into the lake: one splash (%d)" % s[0])
	var n: int = _fall(S, deep, _ground(S, deep) + _depth(S, deep) + 200.0)
	_ok(n >= 1, "start line, a body falling into the lake splashes (%d)" % n)
	var inC: int = deep
	while _depth(S, posmod(inC + 1, SimConst.NC)) >= 150.0 and inC - deep < int(lk[3]):
		inC += 1
	var outC: int = inC + 1
	while _depth(S, posmod(outC, SimConst.NC)) > 0.0 and outC - inC < 60:
		outC += 1
	inC = posmod(inC, SimConst.NC)
	outC = posmod(outC, SimConst.NC)
	var shore: String = "      the shore, column=the match's depth/the planet's own:"
	for c in range(inC - 1, inC + 4):
		shore += " %d=%.0f/%.0f" % [posmod(c, SimConst.NC), _depth(S, posmod(c, SimConst.NC)), _own(S, posmod(c, SimConst.NC))]
	print(shore)
	SimShots.ballisticOverride = 0   # the edge rows aim at one column: curving shots off for these two, whatever the data says
	s = _shot(S, inC, _ground(S, inC) + _depth(S, inC) + 150.0, 0.0, -1.0)   # straight down: it stays over the column it names
	_ok(s[0] == 1, "just inside the lake's edge (column %d, %.0f deep): one splash (%d)" % [inC, _depth(S, inC), s[0]])
	var dryThere: bool = _depth(S, outC) <= 0.0   # before the blast, which can dig the shore under the lake
	s = _shot(S, outC, _ground(S, outC) + 150.0, 0.0, -1.0)
	SimShots.ballisticOverride = -1
	if on:
		_ok(dryThere and was.get("shore", -1) == s[0], "just outside it (column %d, dry): as today (%d splash, off %d: a blast this near reaches the water)" % [outC, s[0], int(was.get("shore", -1))])
	else:
		was["shore"] = s[0]
	var away: int = posmod(outC + 8, SimConst.NC)
	s = _shot(S, away, _ground(S, away) + 150.0, 0.05, -1.0)
	_ok(_depth(S, away) <= 0.0 and s[0] == 0, "eight columns further out (column %d, dry): none (%d)" % [away, s[0]])
	_bed(S, on, "lake0", deep, "start line, the lake", true)
	var w: int = _wrong(S, deep)
	if on:
		_ok(w == 0, "start line, round that dig every column holds the planet's own water or none (%d do not)" % w)
	else:
		print("      today: start line, %d columns round that dig hold another depth than the planet has there" % w)
	_bed(S, on, "sea0", sea, "start line, the sea", true)
	S.waterWin.append([sea, 60, 0, 0])   # a flow window open at the turn, as a hole by a shore would leave one
	var held: int = _kept(S)
	if held > 0:
		_ok(held > 0, "before the turn water is kept by column (%d), with a flow window open (%d)" % [held, S.waterWin.size()])
	else:
		print("      not asked: the digs on this planet keep no water by column, so the old fault cannot be set up")
	_ok(_turn(S, 2.0), "the line turns 2 degrees")
	held = _kept(S)
	if on or held > 0:
		_ok((held == 0) == on, "after the turn %d columns keep water (off keeps the old ground's; on none)" % held)
	_ok((windows == 0) == on, "a few ticks into the turn %d flows are open (off keeps them; on none)" % windows)
	var lake2: int = -1
	var sea2: int = -1
	most = 100.0
	for i in range(SimConst.NC):
		if _far(S, i) and _ground(S, i) > WorldWater.SEA_LEVEL + 100.0 and _own(S, i) > most:
			most = _own(S, i)
			lake2 = i
	for i in range(0, SimConst.NC, 7):
		if _far(S, i) and _ground(S, i) < WorldWater.SEA_LEVEL - 300.0:
			sea2 = i
			break
	_ok(lake2 >= 0 and sea2 >= 0, "turned line: a real lake (column %d, %.0f deep) and sea (column %d)" % [lake2, most, sea2])
	if lake2 >= 0:
		n = _fall(S, lake2, _ground(S, lake2) + _depth(S, lake2) + 200.0)
		_ok(n >= 1, "turned line, a body falling into the lake splashes (%d)" % n)
		s = _shot(S, lake2, _ground(S, lake2) + _depth(S, lake2) + 150.0, 0.05, -1.0)
		_ok(s[0] == 1, "turned line, a shot into the lake: one splash (%d)" % s[0])
		_bed(S, on, "lake1", lake2, "turned line, the lake", false)
		w = _wrong(S, lake2)
		if on:
			_ok(w == 0, "turned line, round that dig every column holds the planet's own water or none (%d do not)" % w)
		else:
			print("      today: turned line, %d columns round that dig hold another depth than the planet has there" % w)
	if sea2 >= 0:
		_bed(S, on, "sea1", sea2, "turned line, the sea", false)
	var dry: int = -1
	var turned: float = 2.0
	for a in range(8):
		if not _turn(S, 25.0):
			break
		turned += 25.0
		for k in range(int(lk[3])):
			var i: int = posmod(int(lk[0]) + k, SimConst.NC)
			if _far(S, i) and _ground(S, i) > WorldWater.SEA_LEVEL + 100.0 and float(lk[2]) - _ground(S, i) > 400.0 and _own(S, i) <= 0.0:
				dry = i
				break
		if dry >= 0:
			break
	_ok(dry >= 0, "the line turned %.0f degrees; column %d of the old list's lake is dry land now (ground %.0f, the list's level %.0f)" % [turned, dry, _ground(S, dry) if dry >= 0 else 0.0, float(lk[2])])
	if dry < 0:
		return
	_dig(S, dry)
	var over: float = _depth(S, dry)
	s = _shot(S, dry, _ground(S, dry) + 150.0, 1.0, 0.3)
	if on:
		_ok(over <= 0.0 and s[0] == 0 and s[1] > 150.0, "dug dry land on the turned line: no water (%.0f), the shot flies (%.0f along, %d splash)" % [over, s[1], s[0]])
	else:
		if on or held > 0:
			_ok(over > 200.0 and s[0] >= 1, "TODAY, switch off: %.0f of water over dry land and the shot bursts (%d splash, %.0f along)" % [over, s[0], s[1]])
	n = _fall(S, dry, _ground(S, dry) + _depth(S, dry) + 200.0)
	if on or held > 0:
		_ok((n == 0) == on, "a body falling there: %d splash (off splashes on nothing; on none)" % n)


func _wait(S: SimState, ticks: int) -> void:
	for t in range(ticks):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()


func _overDry(S: SimState) -> int:   # columns with water standing on land above the sea where the planet has none of its own
	var n: int = 0
	for c in range(SimConst.NC):
		if _depth(S, c) > 1.0 and _ground(S, c) > WorldWater.SEA_LEVEL + 1.0 and _own(S, c) <= 0.0:
			n += 1
	return n


## The sea in a hole at the shore, through turns of the line and back (water_follows; a crater's sea water is written by column).
func _shore() -> void:
	var S := SimState.new()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 5, "planetGen": 3, "planetSize": "big", "waterFollows": true})
	var hole: int = -1
	var tries: int = 0
	for i in range(SimConst.NC):
		var g: float = _ground(S, i)
		if tries < 8 and _far(S, i) and _depth(S, i) <= 0.0 and g > WorldWater.SEA_LEVEL + 5.0 and g < WorldWater.SEA_LEVEL + 90.0 and (_depth(S, posmod(i - 30, SimConst.NC)) > 50.0 or _depth(S, posmod(i + 30, SimConst.NC)) > 50.0):
			tries += 1
			for n in range(4):
				_dig(S, i)
			_wait(S, 900)
			if _depth(S, i) > 20.0:
				hole = i
				break
	_ok(hole >= 0, "a hole dug at the shore that the sea fills (column %d, %d tried)" % [hole, tries])
	if hole < 0:
		return
	var was: float = _depth(S, hole)
	var bed: float = _ground(S, hole)
	var lost: int = 0
	var dry: int = _overDry(S)
	for deg in [30.0, 90.0, -90.0, -30.0]:
		_ok(_turn(S, deg), "the line turns %.0f degrees" % deg)
		_wait(S, 60)
		dry += _overDry(S)
		if absf(_ground(S, hole) - bed) < 2.0:   # the hole is on this line
			lost += 1 if _depth(S, hole) <= 0.5 * was else 0
	_ok(absf(_ground(S, hole) - bed) < 2.0, "the line came back to the hole (bed %.1f, was %.1f)" % [_ground(S, hole), bed])
	_ok(lost == 0 and _depth(S, hole) > 0.5 * was, "the hole holds its water each time it is on the line (%.0f of %.0f at the end, lost %d times)" % [_depth(S, hole), was, lost])
	_ok(dry == 0, "no water stood over dry land (%d columns, summed over the lines)" % dry)
	# The sea in a hole below sea level is worked out from the ground each time it is read (SimField.nativeDepth), so no turn can
	# lose it: the rows above guard that. What a turn can lose is water that only the strip holds (S.water), so that is the control.
	var high: int = -1
	for i in range(SimConst.NC):
		if _far(S, i) and _ground(S, i) > WorldWater.SEA_LEVEL + 400.0 and _depth(S, i) <= 0.0:
			high = i
			break
	_ok(high >= 0, "a dry column well above the sea, for the control (column %d)" % high)
	if high >= 0:
		_dig(S, high)
		S.water[high] = 60.0
		var put: float = _depth(S, high)
		_ok(_turn(S, 30.0) and _turn(S, -30.0), "the line turns away and back for the control")
		_ok(put >= 50.0 and _depth(S, high) <= 0.5 * put, "CONTROL, water only the strip holds does not come back from a turn (%.0f, then %.0f)" % [put, _depth(S, high)])
	SimCore.dispose(S)


func _init() -> void:
	_run(false)
	_run(true)
	_shore()
	print("TURNED WATER: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
