extends "res://sim/world/tools/check_base.gd"
## The broken-ground faults of docs/qa/planet-ground-audit.md as checks (EP, 2026-12-21). Each FAILS today and passes when fixed.
## Sim only, on a generation 3 planet (planet 7). Run on a tree in Orb's state (tools/orb-state.mjs), from the repo root:
##   bash tools/godot-run.sh --path <tree> --script res://qa/godot/ground_faults.gd [-- --case=tr8,tr7,cr5,sv17,cr3,cr1]
## Each case has "control" rows, which prove the method and must pass today. A case whose control fails reads INVALID, not FAIL.
## Exit code: 0 all pass, 1 a case fails or is invalid.
##   tr8  a skid or a beam across a crater floor cuts its groove                       (World)
##   tr7  a skid's trench is wider for a harder blow                                   (World)
##   cr5  after the line turns, no fight water stands on dry ground and a slide's end mound has moved with the planet (World, Simulation)
##   sv17 after the line turns, a blow fells only trees that stand where it lands      (World, Simulation)
##   cr3  deep water slows a thrown body                                               (World)
##   cr1  a hole dug far from any water stays dry                                      (World)

const SETUP: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3}
var results: Array = []
var bad_control: bool = false
var fails: int = 0


func control(c: bool, w: String) -> void:
	print("    control %s  %s" % ["ok  " if c else "BAD ", w])
	if not c:
		bad_control = true


func row(c: bool, w: String) -> void:
	print("    %s  %s" % ["pass" if c else "FAIL", w])
	if not c:
		fails += 1


func _mk() -> SimState:
	WorldClimate.useGen(3)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": true, "p2": true}, SETUP.duplicate())
	for t in range(5):
		SimCore.step(S)
	S.out.fx.clear()
	S.out.feed.clear()
	return S


func _step(S: SimState, n: int) -> void:
	for t in range(n):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()


## The planet point of strip place x, through the line as it lies now.
func _pt(S: SimState, x: float) -> Array:
	SimField.pointAt(S, x)
	return [SimField.ox, SimField.oy, SimField.oz]


## The field's ground and the store's marks at a planet point.
func _ground(S: SimState, p: Array) -> float:
	return WorldStore._fieldH(S, p[0], p[1], p[2]) + WorldStore.heightDelta(S, p[0], p[1], p[2])


func _field(S: SimState, p: Array) -> float:
	return WorldStore._fieldH(S, p[0], p[1], p[2])


func _dist(a: Array, b: Array) -> float:
	var dx: float = a[0] - b[0]
	var dy: float = a[1] - b[1]
	var dz: float = a[2] - b[2]
	return sqrt(dx * dx + dy * dy + dz * dz) * WorldGlobe._R()


func _wrapx(x: float) -> float:
	return SimWrap.wrap(x)


## A stretch of the line on land: ground in [lo, hi] at every 100 units over +-half, and as even as can be found.
func _land(S: SimState, lo: float, hi: float, half: float) -> float:
	var best: float = -1.0
	var bestSpread: float = 1.0e30
	var nc: float = float(SimConst.NC) * SimConst.COL
	var x: float = half
	while x < nc - half:
		var mn: float = 1.0e30
		var mx: float = -1.0e30
		var d: float = -half
		while d <= half and mn >= lo and mx <= hi:
			var h: float = _field(S, _pt(S, x + d))
			mn = minf(mn, h)
			mx = maxf(mx, h)
			d += 100.0
		if mn >= lo and mx <= hi and mx - mn < bestSpread:
			bestSpread = mx - mn
			best = x
		x += 700.0
	return best


## A stretch of deep sea on the line: the field's ground under -depth at every 200 units over +-half.
func _sea(S: SimState, depth: float, half: float) -> float:
	var nc: float = float(SimConst.NC) * SimConst.COL
	var x: float = half
	while x < nc - half:
		var okay: bool = true
		var d: float = -half
		while d <= half and okay:
			okay = _field(S, _pt(S, x + d)) < -depth
			d += 200.0
		if okay:
			return x
		x += 700.0
	return -1.0


# ---------------------------------------------------------------- tr8

## The drop of the ground at strip x made by `what` (a skid across it, or a beam sample on it).
func _groove(S: SimState, x: float, what: String) -> float:
	var p: Array = _pt(S, x)
	var before: float = _ground(S, p)
	if what == "skid":
		WorldCrater.carveSegment(S, _wrapx(x - 200.0), _wrapx(x + 200.0), 60.0, false, 0.0)
	else:
		WorldCrater.scorch(S, x, 1.5, "FIELD SCAR", null)
	return before - _ground(S, p)


func case_tr8() -> void:
	var S0 := _mk()
	var x: float = _land(S0, 700.0, 4000.0, 1200.0)
	control(x > 0.0, "found even high ground on the line (x %d)" % int(x))
	if x < 0.0:
		return
	for what in ["skid", "beam"]:
		var flat: float = _groove(_mk(), x, what)
		var S := _mk()
		var p: Array = _pt(S, x)
		var h0: float = _ground(S, p)
		WorldCrater.dig(S, x, 12.0, S.fighters[0], "impact")
		var bowl: float = h0 - _ground(S, p)
		var inside: float = _groove(S, x, what)
		control(flat > 10.0, "a %s on untouched ground cuts %.0f" % [what, flat])
		control(bowl > flat, "the crater there is %.0f deep, deeper than the %s" % [bowl, what])
		row(inside >= 0.9 * flat, "a %s across that crater floor cuts %.0f (needs %.0f)" % [what, inside, 0.9 * flat])


# ---------------------------------------------------------------- tr7

## A skid of the given impact speed, run through the sim's own skid effects over 600 units from x. Returns [width at half depth, depth] half way along.
func _skid(x: float, sp: float) -> Array:
	var S := _mk()
	var f = S.fighters[0]
	var by = S.fighters[1]
	var mid: float = x + 300.0
	var a: Array = _pt(S, mid - 40.0)
	var b2: Array = _pt(S, mid + 40.0)
	var m: Array = _pt(S, mid)
	var t := Vector3(b2[0] - a[0], b2[1] - a[1], b2[2] - a[2]).normalized()
	var perp := Vector3(m[0], m[1], m[2]).cross(t).normalized()
	var R: float = WorldGlobe._R()
	var pts: Array = []
	var d: float = -240.0
	while d <= 240.0:
		var q := (Vector3(m[0], m[1], m[2]) + perp * (d / R))
		var n: float = sqrt(float(q.x) * q.x + float(q.y) * q.y + float(q.z) * q.z)
		pts.append([q.x / n, q.y / n, q.z / n])
		d += 4.0
	var before: Array = pts.map(func(p): return _ground(S, p))
	f.slideE = WorldCrater.impactEnergy(sp, by.tier, S)
	f.slideD = 0.0
	f.slideAcc = 0.0
	f.z = 0.0
	var body = WorldContact.launchBody(x, 0.0, sp, 0.0, 1.0, by.tier)
	body.mode = WorldContact.SKID
	body.vN = sp
	body.vLost = 0.0
	body.dxStep = 40.0
	var xa: float = x
	while xa < x + 600.0:
		f.x = _wrapx(xa + 40.0)
		f.y = _ground(S, _pt(S, f.x))
		f.slideD += 40.0
		WorldContact._skidEffects(S, f, by, body, _wrapx(xa))
		xa += 40.0
	var drops: Array = []
	for i in range(pts.size()):
		drops.append(float(before[i]) - _ground(S, pts[i]))
	var deepest: float = 0.0
	for v in drops:
		deepest = maxf(deepest, v)
	var w: float = 0.0
	for v in drops:
		if deepest > 1.0 and v >= 0.5 * deepest:
			w += 4.0
	return [w, deepest, WorldSlide.HW0 + WorldSlide.HW_E * sqrt(f.slideE)]


func case_tr7() -> void:
	var S0 := _mk()
	var x: float = _land(S0, 700.0, 4000.0, 1200.0)
	control(x > 0.0, "found even high ground on the line (x %d)" % int(x))
	if x < 0.0:
		return
	var out: Array = []
	for sp in [1200.0, 2600.0, 5200.0]:
		var r: Array = _skid(x - 300.0, sp)
		out.append(r)
		print("    speed %d: trench %d wide, %.0f deep (the sim's own damage and dust width for this blow is %d)" % [int(sp), int(r[0]), r[1], int(2.0 * r[2])])
	control(out[0][1] > 5.0 and out[2][1] > 5.0, "all three blows cut a trench")
	control(out[2][2] >= 1.5 * out[0][2], "the three blows differ enough: the sim's own width is %d then %d" % [int(2.0 * out[0][2]), int(2.0 * out[2][2])])
	row(out[2][0] >= 1.5 * out[0][0], "the hardest blow's trench is at least 1.5 times as wide as the lightest's (%d against %d)" % [int(out[2][0]), int(out[0][0])])
	print("    (info) the drawn ground's points are 32 to 512 apart by distance, so a trench 64 wide is between them past the closest band")


# ---------------------------------------------------------------- cr5 and sv17

## Turn the line `deg` degrees about strip x `px` and step until it rests. False if the sim would not turn.
func _turn(S: SimState, deg: float, px: float) -> bool:
	if not SimSwing.ask(S, {"deg": deg, "cause": "launch", "pivotX": _wrapx(px)}):
		return false
	for t in range(900):
		_step(S, 1)
		if not S.swing.active:
			_step(S, 30)
			return true
	return false


## Columns holding a fight's water, and those of them whose ground at that planet point is dry land (field above sea, no lake or river record).
func _water(S: SimState) -> Array:
	var wet: int = 0
	var dry: int = 0
	for i in range(SimConst.NC):
		if S.water[i] > 1.0:
			wet += 1
			var p: Array = _pt(S, (float(i) + 0.5) * SimConst.COL)
			var g: float = _ground(S, p)
			if g > 20.0 and WorldField.recordWater(S, p[0], p[1], p[2], g) <= 0.0:
				dry += 1
	return [wet, dry]


func case_cr5() -> void:
	var S0 := _mk()
	var sx: float = _sea(S0, 300.0, 1500.0)
	control(sx > 0.0, "found deep sea on the line (x %d)" % int(sx))
	if sx < 0.0:
		return
	var done: bool = false
	for turn in [[60.0, 16000.0], [-60.0, 16000.0], [90.0, 30000.0], [-90.0, 30000.0], [120.0, 50000.0], [60.0, -30000.0]]:
		var S := _mk()
		WorldCrater.dig(S, sx, 40.0, S.fighters[0], "impact", 0.0, 1.0, true)
		_step(S, 5)
		var w0: Array = _water(S)
		if w0[0] == 0:
			break
		var cols0: Array = []
		for i in range(SimConst.NC):
			if S.water[i] > 1.0:
				cols0.append(i)
		if not _turn(S, turn[0], sx + turn[1]):
			continue
		var overLand: int = 0
		for i in cols0:
			if _field(S, _pt(S, (float(i) + 0.5) * SimConst.COL)) > 20.0:
				overLand += 1
		if overLand < 10:
			continue   # this turn leaves the dug columns on the sea: it could not show the fault, so try another
		var w1: Array = _water(S)
		control(w0[1] == 0, "before the turn %d columns hold the fight's water, none on dry land" % w0[0])
		control(overLand >= 10, "the turn (%d degrees) carries %d of the dug columns' places over dry land" % [int(turn[0]), overLand])
		row(w1[1] == 0, "after it, %d of the %d columns holding fight water are on dry land (needs 0; nothing draws this water)" % [w1[1], w1[0]])
		done = true
		break
	control(done, "a turn that carries the water's columns over land was found")
	# the mound at the end of a slide, made by the sim's own end of a skid (today strip ground; a planet record once World's trench park is on: both are judged)
	var x: float = _land(S0, 700.0, 4000.0, 1200.0)
	if x < 0.0:
		return
	var S2 := _mk()
	var f = S2.fighters[0]
	var by = S2.fighters[1]
	f.x = x
	f.y = WorldTerrain.groundY(S2, x)
	f.z = 0.0
	f.vx = 1200.0
	f.slideE = WorldCrater.impactEnergy(3000.0, by.tier, S2)
	f.jV0 = 3000.0
	f.slideEvt = 1.0
	f.slideAcc = 0.0
	f.slideFeet = false
	var cols: Array = []
	var g0: Array = []
	for k in range(-30, 31):
		var i: int = posmod(int(x / SimConst.COL) + k, SimConst.NC)
		cols.append(i)
		g0.append(WorldTerrain.groundY(S2, (float(i) + 0.5) * SimConst.COL))
	var body = WorldContact.launchBody(x, f.y, 1200.0, 0.0, 1.0, by.tier)
	body.mode = WorldContact.SKID
	body.end = "stop"
	body.vN = 0.0
	WorldContact._finish(S2, f, by, body)
	var mound: Array = []
	for n in range(cols.size()):
		if WorldTerrain.groundY(S2, (float(cols[n]) + 0.5) * SimConst.COL) - float(g0[n]) > 1.0:
			mound.append(_pt(S2, (float(cols[n]) + 0.5) * SimConst.COL))
	control(not mound.is_empty(), "a slide that stops leaves a mound %d columns long" % mound.size())
	if mound.is_empty():
		return
	if not _turn(S2, 60.0, x + 16000.0):
		control(false, "the line turned for the mound row")
		return
	# still there: either the planet's own store holds it, or a raised strip column now sits on that planet point
	var gone: int = 0
	for q in mound:
		var held: bool = WorldStore.heightDelta(S2, q[0], q[1], q[2]) > 1.0
		if not held:
			for i in range(SimConst.NC):
				if S2.deform[i] > 1.0 and _dist(q, _pt(S2, (float(i) + 0.5) * SimConst.COL)) < 64.0:
					held = true
					break
		if not held:
			gone += 1
	row(gone == 0, "after the turn the mound is still where it was made (%d of %d of its places have lost it)" % [gone, mound.size()])


func case_sv17() -> void:
	var S0 := _mk()
	control(S0.trees.size() > 0, "the match has %d fellable trees" % S0.trees.size())
	var done: bool = false
	var tried: int = 0
	for ti in range(0, S0.trees.size(), 7):
		if tried >= 6 or done:
			break
		var tx: float = float(S0.trees[ti].x)
		if not S0.trees[ti].alive or _field(S0, _pt(S0, tx)) < 100.0:
			continue
		tried += 1
		var S := _mk()
		var stood: Array = _pt(S, tx)   # where the tree stands, and is drawn, from the start of the match
		if not _turn(S, 60.0, tx - 16000.0):
			continue
		var p: Array = _pt(S, tx)
		var off: float = _dist(stood, p)
		if off < 3000.0 or _field(S, p) < 20.0:
			continue
		# the same blow before any turn must fell it, or the row says nothing
		var C := _mk()
		WorldCrater.dig(C, tx, 40.0, C.fighters[0], "impact", 0.0, 1.0, true)
		control(not C.trees[ti].alive, "before any turn a blow at tree %d fells it" % ti)
		WorldCrater.dig(S, tx, 40.0, S.fighters[0], "impact", 0.0, 1.0, true)
		row(S.trees[ti].alive, "after a turn, a blow %d units from where tree %d stands leaves it standing" % [int(off), ti])
		done = true
	control(done, "a tree and a turn that carry its old place off the line were found (%d tried)" % tried)


# ---------------------------------------------------------------- cr3

## A body thrown down into the sea at sx: its speed at the surface and 12 ticks later, and the deepest it got.
func _dive(sx: float, fill: bool) -> Array:
	var S := _mk()
	if fill:   # the control: the same dive where the sim holds the water per column, which is what its drag reads
		for k in range(-60, 61):
			var i: int = posmod(int(sx / SimConst.COL) + k, SimConst.NC)
			S.water[i] = maxf(0.0, -_field(S, _pt(S, (float(i) + 0.5) * SimConst.COL)))
	var f = S.fighters[0]
	f.x = sx
	f.y = 400.0
	f.vx = 200.0
	f.vy = -3000.0
	f.state = "launched"
	f.launchBy = S.fighters[1]
	f.launchT = 1.0
	f.stateT = 0.0
	f.jContacts = 0
	var wetAt: int = -1
	var v0: float = 0.0
	var v1: float = -1.0
	var low: float = 0.0
	for t in range(240):
		var before: float = sqrt(f.vx * f.vx + f.vy * f.vy)
		SimFighter.stepLaunched(S, f, SimConst.DT)
		S.tick += 1
		low = minf(low, f.y)
		if wetAt < 0 and f.y < 0.0:
			wetAt = t
			v0 = before
		if wetAt >= 0 and t == wetAt + 12:
			v1 = sqrt(f.vx * f.vx + f.vy * f.vy)
		if f.state != "launched":
			break
	if wetAt >= 0 and v1 < 0.0:
		v1 = sqrt(f.vx * f.vx + f.vy * f.vy)
	return [v0, v1, low, wetAt]   # speed at the surface, speed 12 ticks on, the deepest y, the tick he went under


func case_cr3() -> void:
	var S0 := _mk()
	var sx: float = _sea(S0, 250.0, 600.0)
	control(sx > 0.0, "found sea over 250 deep on the line (x %d)" % int(sx))
	if sx < 0.0:
		return
	var bed: float = _field(S0, _pt(S0, sx))
	var c: Array = _dive(sx, true)
	var r: Array = _dive(sx, false)
	# judged by depth: a body that hits the bed also reads "slowed", so speed alone would pass for the wrong reason
	control(c[3] >= 0 and c[2] > bed + 60.0, "where the sim counts the water, the water stops him at %d, above the bed at %d" % [int(c[2]), int(bed)])
	row(r[3] >= 0 and r[2] > bed + 60.0, "in the planet's own sea he is stopped above the bed (he goes to %d; the bed is at %d)" % [int(r[2]), int(bed)])


# ---------------------------------------------------------------- cr1

func case_cr1() -> void:
	var S0 := _mk()
	var x: float = -1.0
	var used: float = 0.0
	var nc: float = float(SimConst.NC) * SimConst.COL
	for far in [6000.0, 4000.0, 2500.0, 1500.0]:
		var t: float = far
		while t < nc - far and x < 0.0:
			var g: float = _field(S0, _pt(S0, t))
			if g > 30.0 and g < 110.0:
				var dry: bool = true
				var d: float = -far
				while d <= far and dry:
					var p: Array = _pt(S0, t + d)
					var h: float = _field(S0, p)
					dry = h > 20.0 and WorldField.recordWater(S0, p[0], p[1], p[2], h) <= 0.0
					d += 100.0
				if dry:
					x = t
					used = far
			t += 300.0
		if x >= 0.0:
			break
	control(x >= 0.0, "found low ground with no sea, lake or river within %d units on the line (x %d)" % [int(used), int(x)])
	if x < 0.0:
		return
	var S := _mk()
	var h0: float = _ground(S, _pt(S, x))
	control(WorldWater.depthAt(S, x) <= 0.0, "dry before the blow (ground %d above the sea)" % int(h0))
	WorldCrater.dig(S, x, 30.0, S.fighters[0], "impact")
	_step(S, 2)
	var g1: float = _ground(S, _pt(S, x))
	control(g1 < -5.0, "the crater's floor is %d under sea level" % int(-g1))
	row(WorldWater.depthAt(S, x) <= 0.0, "two ticks after the blow the hole holds %d of water (needs 0: nothing connects it to any water)" % int(WorldWater.depthAt(S, x)))


func _init() -> void:
	var want: PackedStringArray = ["tr8", "tr7", "cr5", "sv17", "cr3", "cr1"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			want = a.substr(7).split(",", false)
	var total: int = 0
	for c in want:
		print("  %s" % c.to_upper())
		bad_control = false
		var f0: int = fails
		call("case_" + c)
		var verdict: String = "INVALID" if bad_control else ("FAIL" if fails > f0 else "PASS")
		if verdict != "PASS":
			total += 1
		results.append("%s %s" % [c.to_upper(), verdict])
		print("  %s %s" % [c.to_upper(), verdict])
	print("GROUND FAULTS: %s" % ", ".join(results))
	end_check(1 if total > 0 else 0)
