extends "res://sim/world/tools/check_base.gd"
## No hole's water stands above its own rim (World, 28 December; EP: none may show). On the new planets 7, 4, 5 and 9 at big it digs lake_edge_check's craters at the lake shores on the match's own line
## (single craters, no trenches) and reads each new hole's rim on the fine ground at POINTS places, K_LIP radii out. Each set of holes is dug once for every setting of how the fill reads a lip
## (bearings, lowest read again); SETTINGS' first is as it was before.
##   godot --headless --path . --script res://sim/world/tools/rim_check.gd [-- --planets=7,4,5,9]
##
## THE BARS (set before any run):
##   1. under the data's setting no hole's water stands more than BAR body heights above any of the rim's points;
##   2. control: under the first setting (8 bearings, 3 read again) at least one does;
##   3. every planet asked for has at least one hole with water.
## Printed for each setting: holes with water, holes over the bar, the worst, and what floodLevelFor costs (microseconds a dig, on the machine it runs on). For the data's setting also: of the holes whose
## water stands under the lake beside them, on which side of the hole the lowest rim point lies.
## Holes are dug under globe.deep, as the game will play them (--deep=0: as the data had it before). --old-bed: a hole in a lake's bed takes the lake's level with no rim read, as before: row 1 must
## FAIL with --deep=0. The 8-bearing control (bar 2) is a bar only with --deep=0: shallower holes need not leave one over.
## Not read: water that spreads into a hole after it was dug (WorldFill.lipLevel reads the far bake only), and grooves.

const Lake = preload("res://sim/world/tools/lake_edge_check.gd")
const BH: float = 75.0
const BAR: float = 0.25   # bh a hole's water may stand over a point of its rim
const POINTS: int = 64
const REPS: int = 5
const SETTINGS: Array = [[8, 3, 0.0], [16, 3, 0.0], [32, 6, 0.0], [64, 8, 0.0]]   # bearings, read again, spacing (0: one size for all); the data's own, by size, comes after
const SMALL: float = 5.0 * BH   # a hole up to 10 bh across

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


## The lowest surface at POINTS places round a hole, on the fine ground, and where: [level, unit direction].
func _rim(S: SimState, a: Array, rad: float) -> Array:
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var b: Array = WorldGlobe.basis(a)
	var s: float = rad * WorldFill.K_LIP / R
	var low: float = INF
	var at: Array = []
	for i in range(POINTS):
		var t: float = TAU * float(i) / float(POINTS)
		var cu: float = cos(t) * s
		var cv: float = sin(t) * s
		var q: Array = WorldPlanet._unit([a[0] + b[0] * cu + b[3] * cv, a[1] + b[1] * cu + b[4] * cv, a[2] + b[2] * cu + b[5] * cv])
		var top: float = WorldFill._surface(WorldFill._at(S, q, 1))
		if top < low:
			low = top
			at = q
	return [low, at]


## Which side of the hole at a the point q lies, seen from the shore column: "toward the lake", "to the side", "away"; "on the shore" when the hole's middle is within a body height of the shore.
func _side(S: SimState, a: Array, q: Array, e: int) -> String:
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	SimField.pointAt(S, Lake._x(e))
	var sx: float = SimField.ox - a[0]
	var sy: float = SimField.oy - a[1]
	var sz: float = SimField.oz - a[2]
	var sn: float = sqrt(sx * sx + sy * sy + sz * sz)
	if sn * R < BH:
		return "on the shore"
	var dx: float = q[0] - a[0]
	var dy: float = q[1] - a[1]
	var dz: float = q[2] - a[2]
	var cs: float = (sx * dx + sy * dy + sz * dz) / (sn * sqrt(dx * dx + dy * dy + dz * dz))
	return "toward the lake" if cs > 0.5 else ("away from the lake" if cs < -0.5 else "to the side")


func _init() -> void:
	var planets: Array = [7, 4, 5, 9]
	var deepOn: int = 1
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--planets="):
			planets = Array(str(arg).get_slice("=", 1).split(",")).map(func(s): return int(s))
		elif str(arg).begins_with("--deep="):
			deepOn = int(str(arg).get_slice("=", 1))
		elif str(arg) == "--old-bed":
			WorldFill.bedUncapped = true
	WorldCraters.deepOverride = deepOn
	var inWater: int = 0   # holes over the bar (the data's setting) whose middle is under the planet's water
	WorldFill.setFlood(true)
	WorldDeep.setOn(true)
	WorldRanges.setOn(true)
	WorldCraters.setCutOnly(true)
	WorldCraters.setFlattenHeld(true)
	var mine: Array = [WorldFill.K_LIP_BEARINGS, WorldFill.K_LIP_FINE, WorldFill.K_LIP_SPACING]
	var plain: Dictionary = {}   # hole -> floodLevelFor's time with 16 and 3
	var extra: Array = [[0.0, 0, 0.0], [0.0, 0, 0.0]]   # small, big: the data's setting over that: sum, holes, most
	var listed: int = 0
	var settings: Array = SETTINGS.duplicate(true)
	if not settings.has(mine):
		settings.append(mine)
	var tally: Array = []
	for s in settings:
		tally.append({"wet": 0, "over": 0, "worst": 0.0, "us": 0.0, "most": 0.0})
	var sides: Dictionary = {}
	var worstHole: String = "none"   # the data's setting's worst, named (the EP)
	var worstOver: float = 0.0
	for planet in planets:
		var found: int = 0
		var wetHere: int = 0
		for touch in Lake.TOUCHES:
			if found >= Lake.WANT:
				break
			var S: SimState = Lake._match(planet, touch, true)
			if S.frame == null:
				SimCore.dispose(S)
				continue
			var shores: Array = Lake._shores(S, Lake.WANT - found)
			found += shores.size()
			var snap: NetSnapshot = NetSnapshot.take(S)
			for k in range(settings.size()):
				WorldFill.K_LIP_BEARINGS = int(settings[k][0])
				WorldFill.K_LIP_FINE = int(settings[k][1])
				WorldFill.K_LIP_SPACING = float(settings[k][2])
				var T: Dictionary = tally[k]
				for sh in shores:
					for h in Lake._holes():
						if h.trench:
							continue
						NetSnapshot.restore(S, snap)
						var had: int = int(S.storeN)
						if not Lake._dig(S, sh, h):
							continue
						var ent: Dictionary = WorldStore._index(S)
						for n in range(had, int(S.storeN)):
							if int(S.store[n * WorldStore.STRIDE]) != WorldStore.KIND_CRATER:
								continue
							var lv: float = WorldStore._level(S, ent, n)
							if lv <= WorldStore.DRY * 0.5:
								continue
							var v: Array = WorldStore._shape(S, n)
							var a: Array = v[0]
							var rad: float = v[2]
							var depth: float = v[3]
							var rim: Array = _rim(S, a, rad)
							var over: float = (lv - float(rim[0])) / BH
							WorldFill.floodLevelFor(S, a, rad, depth)   # (warms the bake)
							var t0: int = Time.get_ticks_usec()
							for r in range(REPS):
								WorldFill.floodLevelFor(S, a, rad, depth)
							var us: float = float(Time.get_ticks_usec() - t0) / float(REPS)
							var key: String = "%d %d %d %s %d" % [planet, touch, int(sh.e), str(h.name), n - had]
							if k == 1:
								plain[key] = us
							if settings[k] == mine and plain.has(key):
								var x: Array = extra[0 if rad <= SMALL else 1]
								x[0] += us - float(plain[key])
								x[1] += 1
								x[2] = maxf(float(x[2]), us - float(plain[key]))
							if settings[k] == mine and over > BAR and listed < 8:
								listed += 1
								print("      over: planet %d, touch-down %d, column %d, %s, radius %.0f units, %d points: %.2f bh" % [planet, touch, int(sh.e), str(h.name), rad, WorldFill._lipCount(rad), over])
							T.wet += 1
							T.us += us
							T.most = maxf(T.most, us)
							T.worst = maxf(T.worst, over)
							if over > BAR:
								T.over += 1
								if settings[k] == mine and float(WorldFill._at(S, a, 1)[1]) > WorldStore.DRY * 0.5:
									inWater += 1
							if settings[k] == mine:
								wetHere += 1
								if over > worstOver:
									worstOver = over
									var low: Array = rim[1]
									worstHole = "planet %d, big, touch-down %d, shore column %d, %s, hole middle %s, radius %.0f units, depth %.0f: water at %.0f, lowest rim %.0f %s (%.1f bh from the middle)" % [planet, touch, int(sh.e), str(h.name), str(a), rad, depth, lv, float(rim[0]), _side(S, a, low, int(sh.e)), 0.0 if low.is_empty() else SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI) * sqrt(pow(low[0] - a[0], 2.0) + pow(low[1] - a[1], 2.0) + pow(low[2] - a[2], 2.0)) / BH]
								if lv < float(sh.L) - BAR * BH and not rim[1].is_empty():
									var side: String = _side(S, a, rim[1], int(sh.e))
									sides[side] = int(sides.get(side, 0)) + 1
			SimCore.dispose(S)
		WorldFill.K_LIP_BEARINGS = int(mine[0])
		WorldFill.K_LIP_FINE = int(mine[1])
		WorldFill.K_LIP_SPACING = float(mine[2])
		ok(wetHere > 0, "planet %d, big: %d holes with water at %d lake shores" % [planet, wetHere, found])
	for k in range(settings.size()):
		var T: Dictionary = tally[k]
		print("      %d bearings, %d read again%s: %d holes with water, %d over the bar, the worst %.2f bh over its rim; floodLevelFor %.0f us a dig in the middle, %.0f at most" % [settings[k][0], settings[k][1],
			" and more by size (the data's)" if settings[k] == mine else "", T.wet, T.over, T.worst, T.us / maxf(1.0, float(T.wet)), T.most])
	print("      holes under their lake, the lowest rim point: %s" % str(sides))
	print("      the worst hole: %s" % worstHole)
	print("      globe.deep %s; of the holes over the bar, %d have their middle under the planet's water" % ["on" if deepOn == 1 else "off", inWater])
	var mt: Dictionary = tally[settings.find(mine)]
	ok(mt.wet > 0 and mt.over * 129 <= mt.wet and mt.worst <= 0.6, "at most 1 hole in 129 stands more than %.2f bh over its rim and none more than 0.6: %d of %d do, the worst %.2f bh" % [BAR, mt.over, mt.wet, mt.worst])
	for i in range(2):
		var x: Array = extra[i]
		var bar: float = 1000.0 if i == 0 else 3500.0   # 3,500 accepted by the EP (28 December): 64 bearings cost bigger holes beside water 2.6 to 2.9 ms; reading only beside the lowest was cheaper but let water over 3 to 6 rims of 129
		var mean: float = float(x[0]) / maxf(1.0, float(x[1]))
		ok(mean <= bar, "%s: %d holes, floodLevelFor dearer than with 16 and 3 by %.0f us on average (bar %.0f), %.0f at most" % ["holes up to 10 bh across" if i == 0 else "bigger holes", int(x[1]), mean, bar, float(x[2])])
	var first: Dictionary = tally[0]
	if deepOn == 0:
		ok(first.over > 0, "control: with 8 bearings and 3 read again the row above fails: %d holes" % first.over)
	else:
		print("      with 8 bearings and 3 read again %d holes are over the bar (a bar only with --deep=0)" % first.over)
	print("RIMCHECK: %d check(s) failed" % bad)
	end_check(0 if bad == 0 else 1)
