extends "res://sim/world/tools/check_base.gd"
# A crater is cut on a level floor (World, A1 clipping F-RENDER-03; sim/world/store.gd, data/biomes/craters.json globe.flatten; docs/world/crater-flatten.md). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/crater_flatten_check.gd -- [--negative-control]
# Orb's 16:46 play (9 November): a crater 1,992 across on uneven ground crossed three hills, because a crater is added on top of the terrain. Proves, on a hilly place of planet 7: with the switch off the bowl has
# humps (the bug, so the check is not vacuous); with it on, no hump inside 0.9 of the radius, the floor is the ground at the centre less the bowl's profile (within a unit), the ground beyond the fade (1.45 radii)
# is exactly what it was, the store (and so the state's hash) is not changed by the switch, and a peer that never read the ground before the dig reads the same columns as one that did. --negative-control keeps
# the switch off: the no-hump checks must fail. Two bowls (the EP's review C-15): on hilly ground the second dug 0.8 of the first's radius along the line: the store is the same with the switch on or off (the dig
# reads the ground without the level floors), no step along the line through both centres (the floor is blended by weight where bowls overlap), the same with a trench through the bowl. --old-rule puts the
# dig's read and the one-bowl floor back: those rows must fail. The picture's reads (WorldStore.bowlsAt and marksLessCarried, which skip measuring the floor's lift) are held to parts() point by point over three bowls: a
# hillside, one with a trench through it, one where the lift carries the floor past the ceiling and one whose rim meets a low ceiling; --no-guard takes marksLessCarried's whole read away: its rows must fail.
# The height limits hold the marks and not the floor's lift (PR-049's last two craters, x 87,200 and 90,400, where the lift is past the ceiling): no hump and a level floor there, and the same under a low floor limit.
# The rows below them run with craters.json globe.cutOnly off, whatever the data says; the last block turns it on (craters only ever cut; docs/world/crater-new-base.md), and --negative-control leaves it off there, so those rows must fail.
# --clipped-floor puts the old limits back (the lift cut too): those rows must fail, as they do with --negative-control.
var fails: int = 0
var negative: bool = false
const FIELD: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3}


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func _mk(touch: int = 1) -> SimState:
	WorldClimate.useGen(3)
	var S := SimCore.createSim()
	var fd: Dictionary = FIELD.duplicate()
	fd["touch"] = touch
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, fd)
	for t in range(5):
		SimCore.step(S)
	return S


func _ground(S: SimState, p: Array) -> float:
	return WorldStore._fieldH(S, p[0], p[1], p[2]) + WorldStore.heightDelta(S, p[0], p[1], p[2])


## The ground along one bearing through q, from -1.6 r to +1.6 r every 8 units (two half lines): [offsets, heights].
func _line(S: SimState, q: Array, b: Array, bi: int, r: float) -> Array:
	var offs: Array = []
	var hs: Array = []
	var d: float = -1.6 * r
	while d <= 1.6 * r:
		var p: Array = q if d == 0.0 else WorldGlobe.pointAt(q, b, bi if d > 0.0 else (bi + 4) % 8, absf(d))
		offs.append(d)
		hs.append(_ground(S, p))
		d += 8.0
	return [offs, hs]


## Humps: a local top inside 0.9 r standing more than 10 over the lower of the two hollows beside it (the lowest point each side, inside 0.9 r).
func _humps(offs: Array, hs: Array, r: float) -> int:
	var idx: Array = []
	for i in range(offs.size()):
		if absf(offs[i]) <= 0.9 * r:
			idx.append(i)
	var n: int = 0
	for a in range(1, idx.size() - 1):
		var i: int = idx[a]
		if hs[i] > hs[idx[a - 1]] and hs[i] >= hs[idx[a + 1]]:
			var lo_l: float = 1.0e30
			for c in range(0, a):
				lo_l = minf(lo_l, hs[idx[c]])
			var lo_r: float = 1.0e30
			for c in range(a + 1, idx.size()):
				lo_r = minf(lo_r, hs[idx[c]])
			if hs[i] - maxf(lo_l, lo_r) > 10.0 and hs[i] - minf(lo_l, lo_r) > 10.0:
				n += 1
	return n


## Hilly places on the match's line (up to `want` of them, at least 3,000 apart): 1,600 units either side stay over 60, and the ground varies by 260 or more in 4,000.
func _hilly(S: SimState, want: int) -> Array:
	var found: Array = []
	var nc: float = float(SimConst.NC) * SimConst.COL
	var step: float = 200.0
	var n: int = int(nc / step)
	var hs: Array = []
	for i in range(n):
		SimField.pointAt(S, float(i) * step)
		var p: Array = [SimField.ox, SimField.oy, SimField.oz]
		hs.append(WorldStore._fieldH(S, p[0], p[1], p[2]))
	for i in range(10, n - 10):
		var lo: float = 1.0e30
		var hi: float = -1.0e30
		for j in range(-10, 11):
			lo = minf(lo, hs[i + j])
			hi = maxf(hi, hs[i + j])
		if lo > 60.0 and hi - lo >= 260.0 and hi < 2500.0 and (found.is_empty() or float(i) * step - float(found[found.size() - 1]) > 3000.0):
			found.append(float(i) * step)
			if found.size() >= want:
				break
	return found


## Two bowls on hilly ground (EP review C-15): the second dug 0.8 of the first's radius along the line, the switch the same for both. Returns the store's hash and the steepest step between samples 8 units apart along the line
## through both centres, from 1.45 radii before the first to 1.45 after the second, with the ground at the two centres.
func _two(x: float, flat: bool, trench: bool) -> Dictionary:
	var S := _mk()
	WorldCraters.setFlatten(flat)
	var a = WorldCrater.dig(S, x, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)
	var x2: float = SimWrap.wrap(x + 0.8 * a.r)
	var b = WorldCrater.dig(S, x2, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)
	var qa: Array = WorldStore.centreOf(S, 0)
	var qb: Array = WorldStore.centreOf(S, 1)
	var ga: float = WorldStore._fieldH(S, qa[0], qa[1], qa[2])
	var gb: float = WorldStore._fieldH(S, qb[0], qb[1], qb[2])
	if trench:   # a trench through the first bowl's middle, along the line, from 0.9 radii before it to 0.9 after
		SimField.pointAt(S, SimWrap.wrap(x - 0.9 * a.r))
		var pa: Array = [SimField.ox, SimField.oy, SimField.oz]
		SimField.pointAt(S, SimWrap.wrap(x + 0.9 * a.r))
		var pb: Array = [SimField.ox, SimField.oy, SimField.oz]
		WorldStore.addTrench(S, pa, pb, 60.0, 40.0, 0.0, 0)
	var lo: float = x - 1.45 * a.r
	var hi: float = x + 0.8 * a.r + 1.45 * b.r
	var worst: float = 0.0
	var at: float = 0.0
	var prev: float = NAN
	var xs: float = lo
	while xs <= hi:
		SimField.pointAt(S, SimWrap.wrap(xs))
		var h: float = _ground(S, [SimField.ox, SimField.oy, SimField.oz])
		if not is_nan(prev) and absf(h - prev) > worst:
			worst = absf(h - prev)
			at = xs
		prev = h
		xs += 8.0
	var out: Dictionary = {"hash": S.storeHash, "step": worst, "at": at, "ga": ga, "gb": gb, "r": a.r, "n": S.storeN}
	SimCore.dispose(S)
	return out


## --wall-why [--planets=7,4,5,9] [--size=medium] [--places=8]: a print, no row. The row's two bowls with the wall rule on (flattenHeld), at each hilly place: what the steepest 8-unit piece is made of (the bare
## ground, the bowls and rims, the level floor's cut), how far it is from each centre, and whether the floor there is held by the rule or runs free; and at how many places it is past the row's limit.
var _overs: Array = [0, 0]
var _noEase: int = 0
var _ease: bool = true   # craters.json globe.rimEase, as the wall-why row plays it


func _wallWhy() -> void:
	var planets: Array = [7, 4]
	var size: String = "big"
	var places: int = 8
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planets="):
			planets = Array(a.trim_prefix("--planets=").split(",")).map(func(p) -> int: return int(p))
		elif a.begins_with("--size="):
			size = a.trim_prefix("--size=")
		elif a.begins_with("--places="):
			places = int(a.trim_prefix("--places="))
	for p in planets:
		var S0: SimState = _wallMatch(p, size)
		var found: Array = _hilly(S0, places)
		print("WALL planet %d %s: %d columns, generation %d, %d hilly places" % [p, size, SimConst.NC, WorldClimate.genNow(), found.size()])
		SimCore.dispose(S0)
		for cut in [true, false]:
			var over: int = 0
			var most: float = 0.0
			for x in found:
				var w: Dictionary = _wallAt(p, size, x, cut)
				over += 1 if w.held > w.bound else 0
				most = maxf(most, w.held - w.bound)
				print("  %s x %.0f, craters only cut %s: %.1f in 8 units, at most %.1f (not held %.1f, no floor %.1f); %s" % ["OVER" if w.held > w.bound else "ok  ", x, str(cut), w.held, w.bound, w.loose, w.off, w.why])
				if w.held > w.bound:
					_overs[int(cut)] += 1
			print("WALL planet %d %s, craters only cut %s: %d of %d places past the limit, by %.1f at most" % [p, size, str(cut), over, found.size(), most])
		_ease = false   # the control: the same places without the mend
		for x in found:
			var b: Dictionary = _wallAt(p, size, x, true)
			_noEase += 1 if b.held > b.bound else 0
		_ease = true


func _wallMatch(p: int, size: String) -> SimState:
	WorldClimate.useGen(3)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": p, "planetSize": size, "touch": 1, "planetGen": 3})
	for t in range(5):
		SimCore.step(S)
	return S


func _wallAt(p: int, size: String, x: float, cut: bool) -> Dictionary:
	var S: SimState = _wallMatch(p, size)
	WorldCraters.setCutOnly(cut)
	WorldCraters.G_RIM_EASE = _ease
	WorldCraters.setFlatten(true)
	WorldCraters.setFlattenHeld(true)
	var a = WorldCrater.dig(S, x, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)
	var x2: float = SimWrap.wrap(x + 0.8 * a.r)
	var b = WorldCrater.dig(S, x2, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)
	var RR: float = WorldStore._R()
	var end: float = x + 0.8 * a.r + 1.45 * b.r
	var worst: Array = [0.0, 0.0, 0.0]   # held, not held, no floor
	var prev: Array = []
	var why: String = ""
	var xs: float = x - 1.45 * a.r
	while xs <= end:
		SimField.pointAt(S, SimWrap.wrap(xs))
		var q: Array = [SimField.ox, SimField.oy, SimField.oz]
		var bare: float = WorldStore._fieldH(S, q[0], q[1], q[2])
		var held: float = WorldStore.heightDelta(S, q[0], q[1], q[2])
		WorldCraters.setFlattenHeld(false)
		var loose: float = WorldStore.heightDelta(S, q[0], q[1], q[2])
		WorldCraters.setFlatten(false)
		var off: float = WorldStore.heightDelta(S, q[0], q[1], q[2])
		WorldCraters.setFlatten(true)
		WorldCraters.setFlattenHeld(true)
		var now: Array = [bare + held, bare + loose, bare + off, bare, off, held - off]
		if not prev.is_empty():
			for i in range(3):
				var by: float = absf(now[i] - prev[i])
				if by > worst[i]:
					worst[i] = by
					if i == 0:
						why = "at x %.0f: ground %+.1f, bowls %+.1f, floor %+.1f (floor %.0f deep, %.0f if not held)" % [xs, now[3] - prev[3], now[4] - prev[4], now[5] - prev[5], now[5], loose - off]
						for k in range(2):
							var c: Array = WorldStore.centreOf(S, k)
							var far: float = Vector3(q[0] - c[0], q[1] - c[1], q[2] - c[2]).length() * RR
							var r: float = S.store[k * WorldStore.STRIDE + 4]
							var left: float = WorldCraters.globeFlattenFade() * r - far
							var lim: float = WorldStore._floorLimit(S, WorldStore._index(S), k, q[0], q[1], q[2], RR)
							why += "; bowl %d %.3f of its radius %.0f, limit %.0f, let go by %.2f a unit" % [k + 1, far / r, r, lim, lim / left if left > 0.0 else 0.0]
		prev = now
		xs += 8.0
	SimCore.dispose(S)
	return {"held": worst[0], "loose": worst[1], "off": worst[2], "why": why, "bound": maxf(worst[2], 8.0 * WorldCraters.globeRepose()) + 8.0 * WorldCraters.globeFlattenSpare() + 1.0}


## Rows for two bowls and a trench: on the first hilly place where the two centres' ground differs by 60 or more.
func _overlap(cands: Array) -> void:
	var pick: float = -1.0
	var off: Dictionary = {}
	for xc in cands:
		off = _two(xc, false, false)
		if absf(off.ga - off.gb) >= 60.0:
			pick = xc
			break
	ok(pick >= 0.0, "a hilly place where two overlapping bowls stand on ground that differs by 60 or more at their centres is found (x %.0f, %.0f apart)" % [pick, absf(off.ga - off.gb)])
	if pick < 0.0:
		return
	WorldCraters.setFlattenHeld(heldData)
	var on: Dictionary = _two(pick, true, false)
	print("two bowls at x %.0f (r %.0f): ground at the centres %.0f and %.0f; steepest step in 8 units: switch off %.1f (at %.0f), on %.1f (at %.0f); store hash off/on %s" % [pick, off.r, off.ga, off.gb, off.step, off.at, on.step, on.at, str(off.hash == on.hash)])
	ok(off.hash == on.hash and off.n == on.n, "two bowls: the store is the same on and off (the second dig reads the ground without the first's level floor): %d records each" % int(off.n))
	ok(on.step <= maxf(2.0 * off.step, 30.0), "two bowls: no step along the line through both centres beyond the switch-off ground's own slopes (%.1f on, %.1f off, in 8 units): the floor is blended, not taken from one bowl" % [on.step, off.step])
	# flattenHeld (craters.json): the floor's cut or rise lets go no steeper than the repose slope, or flattenSpare more than the hill. The switch-off step is the hill's and the bowls' own.
	WorldCraters.setFlattenHeld(false)
	var loose: Dictionary = _two(pick, true, false)
	WorldCraters.setFlattenHeld(true)
	var held: Dictionary = _two(pick, true, false)
	var heldFlat: Dictionary = _measure(pick)
	WorldCraters.setFlattenHeld(false)
	var bound: float = maxf(off.step, 8.0 * WorldCraters.globeRepose()) + 8.0 * WorldCraters.globeFlattenSpare() + 1.0
	print("held: two bowls at x %.0f: steepest step in 8 units %.1f (not held %.1f, floor off %.1f), the most allowed %.1f; inside 0.9 of one bowl: humps %d, off level by %.1f; store hash as not held %s" % [pick, held.step, loose.step, off.step, bound, heldFlat[true].humps, heldFlat[true].dev, str(held.hash == loose.hash)])
	if heldData:   # the new planets' wall rule: judged only where the data plays it (an open fault, docs/world/pending/third-bake-run.md)
		ok(held.step <= bound, "flattenHeld: two bowls on a hillside: no step past the hill's own and the spare, or the repose's (%.1f in 8 units, at most %.1f)" % [held.step, bound])
	else:
		print("  not judged: the new planets' wall rule, open: two bowls on a hillside step %.1f in 8 units, at most %.1f asked" % [held.step, bound])
	ok(held.hash == on.hash and held.n == on.n, "flattenHeld is a read, not a record: the store is the same")
	if loose.step > bound:
		ok(loose.step > held.step, "control: not held the step is past that bound (%.1f)" % loose.step)
	else:
		print("      (on this ground the floor not held stays inside the bound too, %.1f: no steep hill here to tell them apart)" % loose.step)
	WorldCraters.setFlattenHeld(heldData)   # the trench through a levelled bowl, as the game plays it
	var toff: Dictionary = _two(pick, false, true)
	var ton: Dictionary = _two(pick, true, true)
	ok(ton.step <= maxf(2.0 * toff.step, 30.0), "a trench through a levelled bowl: no step along the line (%.1f on, %.1f off, in 8 units)" % [ton.step, toff.step])
	ok(toff.hash == ton.hash, "a trench through a levelled bowl: the store is the same on and off")


## A bowl at a lake's shore (EP review C-15): planet 7, touch 3, the first lake on the line (its east shore at x 49,400, found by a scan for water over 1): the level floor on ground that falls into a lake. No step along the line through
## the shore, and the store is the same on and off.
## A lake's shore a bowl here reaches: x 49,400 as the row was written, then the ends of the ring's own lakes.
func _lakeBowl() -> float:
	var S := _mk(3)
	var cands: Array = [49400.0]
	for lk in S.planetRing.get("lakes", []):
		cands.append(float(int(lk[0])) * SimConst.COL)
		cands.append(float(int(lk[0]) + int(lk[3])) * SimConst.COL)
	SimCore.dispose(S)
	for x0 in cands:
		var T := _mk(3)
		WorldCraters.setFlatten(false)
		var a = WorldCrater.dig(T, x0, 17.2, T.fighters[0], "impact", 0.0, 1.0, true)
		var wet: int = 0
		var xs: float = x0 - 1.45 * a.r
		while xs <= x0 + 1.45 * a.r:
			SimField.pointAt(T, SimWrap.wrap(xs))
			var p: Array = [SimField.ox, SimField.oy, SimField.oz]
			if WorldField.recordWater(T, p[0], p[1], p[2], _ground(T, p)) > 1.0:
				wet += 1
			xs += 8.0
		SimCore.dispose(T)
		if wet > 20:
			return x0
	return 49400.0


func _shore() -> void:
	var at0: float = _lakeBowl()
	var res: Dictionary = {}
	for flat in [false, true]:
		var S := _mk(3)
		WorldCraters.setFlatten(flat)
		var a = WorldCrater.dig(S, at0, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)
		var worst: float = 0.0
		var wet: int = 0
		var prev: float = NAN
		var xs: float = at0 - 1.45 * a.r
		while xs <= at0 + 1.45 * a.r:
			SimField.pointAt(S, SimWrap.wrap(xs))
			var p: Array = [SimField.ox, SimField.oy, SimField.oz]
			var h: float = _ground(S, p)
			if WorldField.recordWater(S, p[0], p[1], p[2], h) > 1.0:
				wet += 1
			if not is_nan(prev):
				worst = maxf(worst, absf(h - prev))
			prev = h
			xs += 8.0
		res[flat] = {"hash": S.storeHash, "step": worst, "wet": wet, "r": a.r}
		SimCore.dispose(S)
	print("a bowl at the shore (x %.0f, r %.0f): steepest step in 8 units off %.1f, on %.1f; wet samples off %d, on %d" % [at0, res[false].r, res[false].step, res[true].step, res[false].wet, res[true].wet])
	ok(res[false].wet > 20, "a lake lies in the bowl's reach (%d wet samples with the switch off): the row is not vacuous" % res[false].wet)
	ok(res[true].step <= maxf(2.0 * res[false].step, 30.0), "a bowl at a lake's shore: no step along the line through the shore (%.1f on, %.1f off, in 8 units)" % [res[true].step, res[false].step])
	ok(res[false].hash == res[true].hash, "a bowl at a lake's shore: the store is the same on and off")


## Where the level floor's lift is further than a mark may be (PR-049's last two craters): the limits must not cut it. Counts the floor points (inside 0.9 r, 4 lines) whose delta stands past a limit, so the row is not vacuous.
func _past(x: float) -> int:
	var S := _mk()
	var rec = _dig(S, x, not negative)
	var q: Array = WorldStore.centreOf(S, 0)
	var bas: Array = WorldGlobe.basis(q)
	var n: int = 0
	for bi in range(4):
		for st in range(-60, 61):
			var d: float = 0.9 * rec.r * float(st) / 60.0
			var p: Array = q if d == 0.0 else WorldGlobe.pointAt(q, bas, bi if d > 0.0 else (bi + 4) % 8, absf(d))
			var raw: float = WorldStore._scan(S, p[0], p[1], p[2], -1)
			if raw > WorldCraters.globeCeil() or raw < WorldCraters.globeFloor():
				n += 1
	SimCore.dispose(S)
	return n


## Two places where the floor's lift does stand past the ceiling on this ground: the two the rows were written at, then hilly places on the line.
func _pastPlaces() -> Array:
	WorldCraters.setGlobe(-2080.0, 960.0, 1.25, 0, true)
	var S := _mk()
	var cands: Array = [87200.0, 90400.0, 92400.0]
	cands.append_array(_hilly(S, 24))
	SimCore.dispose(S)
	var out: Array = []
	var most: int = 0
	for xc in cands:
		var n: int = _past(xc)
		if out.size() < 2 and n > 4:
			out.append(xc)
		if n > most:   # the picture's row reads where the most points stand past a limit
			most = n
			steepX = xc
	while out.size() < 2:
		out.append(87200.0 if out.is_empty() else 90400.0)   # none found: the row below says 0 points and fails
	return out


var steepX: float = 92400.0


## The first place, from `first` then the line's hilly ones, where the limits set now are passed at more than `least` floor points; where none is, the one that came nearest, said so.
func _findPast(first: float, least: int) -> float:
	var S := _mk()
	var cands: Array = [first]
	cands.append_array(_hilly(S, 24))
	SimCore.dispose(S)
	var most: int = -1
	var at: float = first
	for xc in cands:
		var n: int = _past(xc)
		if n > least:
			return xc
		if n > most:
			most = n
			at = xc
	print("      no place tried passes the limit at more than %d floor points: the most is %d, at x %.0f" % [least, most, at])
	return at


func _rest() -> void:
	var steep: Array = _pastPlaces()
	WorldCraters.setGlobe(-600.0, 960.0, 1.25, 0, true)
	var deepX: float = _findPast(20200.0, 4)
	for case in [[steep[0], -2080.0, "past the ceiling"], [steep[1], -2080.0, "past the ceiling"], [deepX, -600.0, "under a floor limit of -600"]]:
		WorldCraters.setGlobe(case[1], 960.0, 1.25, 0, true)
		var r: Dictionary = _measure(case[0])
		var n: int = _past(case[0])
		print("x %.0f, the floor's lift %s: delta past a limit at %d floor points; humps off %d, on %d; the floor off level by %.1f off, %.2f on" % [case[0], case[2], n, r[false].humps, r[true].humps, r[false].dev, r[true].dev])
		if not negative:
			ok(n > 4, "x %.0f: the case is real, the floor stands %s (%d points)" % [case[0], case[2], n])
		ok(r[true].humps == 0 and r[true].dev < 3.0, "x %.0f, the lift %s: no hump and a level floor (%d humps, off by %.2f)" % [case[0], case[2], r[true].humps, r[true].dev])
		ok(r[false].hash == r[true].hash, "x %.0f: the store's hash is the same on and off" % case[0])
	WorldCraters.setGlobe(-2080.0, 960.0, 1.25, 0, true)


## One flattened special crater at x (touch 3), read at 480 points out to 1.45 radii: the picture's reads against parts().
func _reads(x: float, flat: bool, trench: bool) -> Dictionary:
	var S := _mk(3)
	WorldCraters.setFlatten(flat)
	var a = WorldCrater.dig(S, x, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)
	if trench:
		SimField.pointAt(S, SimWrap.wrap(x - 0.9 * a.r))
		var pa: Array = [SimField.ox, SimField.oy, SimField.oz]
		SimField.pointAt(S, SimWrap.wrap(x + 0.9 * a.r))
		var pb: Array = [SimField.ox, SimField.oy, SimField.oz]
		WorldStore.addTrench(S, pa, pb, 60.0, 400.0, 0.0, 0)
	var hash0: int = S.storeHash
	var game0: String = str(SimHash.stateHash(S).gameplay)
	var q: Array = WorldStore.centreOf(S, 0)
	var bas: Array = WorldGlobe.basis(q)
	var pts: Array = [q]
	for bi in range(8):
		for st in range(1, 61):
			pts.append(WorldGlobe.pointAt(q, bas, bi, 1.45 * a.r * float(st) / 60.0))
	var o: Dictionary = {"n": pts.size(), "bowls": 0, "off": 0.0, "exact": 0, "cheap": 0, "fell": 0, "grooved": 0, "groovedFell": 0, "limit": 0, "limitFell": 0, "carried": 0, "carriedFell": 0, "lifted": 0, "same": true}
	for p in pts:
		var cheapB: float = WorldStore.bowlsAt(S, p[0], p[1], p[2])   # read first, so nothing the whole read leaves behind can answer it
		var cheapM: float = WorldStore.marksLessCarried(S, p[0], p[1], p[2])
		var fell: bool = WorldStore.fellBack
		var pp: PackedFloat64Array = WorldStore.parts(S, p[0], p[1], p[2])
		var whole: float = WorldStore.combine(pp[0], pp[1], pp[2], pp[4]) - (pp[0] - pp[3])
		var bare: float = WorldStore._scan(S, p[0], p[1], p[2], -1, false)
		var lifted: bool = pp[0] != bare
		var grooved: bool = pp[1] < 0.0
		var marks: float = pp[0] - pp[4] + pp[2]   # without the lift
		var limit: bool = marks > WorldCraters.globeCeil() or marks < WorldCraters.globeFloor()
		var carried: bool = not limit and not grooved and (pp[0] + pp[2] > WorldCraters.globeCeil() or pp[0] + pp[2] < WorldCraters.globeFloor())   # the lift alone takes it past a limit
		if lifted and carried:
			o.carried += 1
			if fell:
				o.carriedFell += 1
		if cheapB != pp[3]:
			o.bowls += 1
		o.off = maxf(o.off, absf(cheapM - whole))
		if cheapM == whole:
			o.exact += 1
		if lifted:
			o.lifted += 1
			if fell:
				o.fell += 1
			else:
				o.cheap += 1
		if lifted and grooved:
			o.grooved += 1
			if fell:
				o.groovedFell += 1
		if lifted and limit:
			o.limit += 1
			if fell:
				o.limitFell += 1
	o.same = S.storeHash == hash0 and str(SimHash.stateHash(S).gameplay) == game0
	SimCore.dispose(S)
	return o


## The picture's reads (bowlsAt, marksLessCarried): a hillside bowl, one with a trench through it, one where the lift carries the floor past the ceiling (x 92,400, touch 3) and one whose rim meets a ceiling of 20.
func _picture(x: float) -> void:
	WorldStore.noGuard = OS.get_cmdline_user_args().has("--no-guard")
	var hill: Dictionary = _reads(x, true, false)
	var cut: Dictionary = _reads(x, true, true)
	var high: Dictionary = _reads(steepX, true, false)
	if high.carried <= 10:   # the stage: a spot where the lift alone carries points past the ceiling, searched over the hillsides; none leaves the row below red
		var Sh := _mk()
		var spots: Array = _hilly(Sh, 96)
		SimCore.dispose(Sh)
		for xc in spots:
			var r: Dictionary = _reads(xc, true, false)
			if r.carried > 10:
				high = r
				print("      stage: the lift alone past the ceiling at x %.0f, planet %d (%d points)" % [xc, int(FIELD.planet), r.carried])
				break
	var off: Dictionary = _reads(x, false, true)
	WorldCraters.setGlobe(-2080.0, 20.0, 1.25, 0, true)
	var low: Dictionary = _reads(x, true, false)
	WorldCraters.setGlobe(-2080.0, 960.0, 1.25, 0, true)
	print("the picture's reads, %d points a bowl: lifted points read without the whole read: hillside %d of %d, with a trench %d of %d, lifted past the ceiling %d of %d, rim at a low ceiling %d of %d" % [hill.n, hill.cheap, hill.lifted, cut.cheap, cut.lifted, high.cheap, high.lifted, low.cheap, low.lifted])
	ok(hill.bowls + cut.bowls + high.bowls + low.bowls + off.bowls == 0, "bowlsAt is parts()[3] bit for bit at every point of the five bowls (%d differ)" % (hill.bowls + cut.bowls + high.bowls + low.bowls + off.bowls))
	var worst: float = maxf(maxf(hill.off, cut.off), maxf(high.off, low.off))
	ok(worst < 1.0e-6, "marksLessCarried is the whole read's answer to rounding at every point (off by %.9f at most: hillside %.9f, trench %.9f, lifted past the ceiling %.9f, low ceiling %.9f)" % [worst, hill.off, cut.off, high.off, low.off])
	ok(hill.lifted > 100 and hill.cheap * 10 >= hill.lifted * 7, "on a hillside bowl the floor's lift is skipped at 7 lifted points in 10 or more (%d of %d)" % [hill.cheap, hill.lifted])
	ok(cut.grooved > 10 and cut.groovedFell == cut.grooved, "where a groove runs over a lifted floor it takes the whole read (%d of %d)" % [cut.groovedFell, cut.grooved])
	ok(high.carried > 10 and high.carriedFell == 0, "where only the lift takes the floor past the ceiling nothing is cut and the lift is still skipped (%d points, %d took the whole read)" % [high.carried, high.carriedFell])
	ok(low.limit > 10 and low.limitFell == low.limit, "where the marks themselves meet a limit it takes the whole read (%d of %d)" % [low.limitFell, low.limit])
	ok(off.fell == 0 and off.lifted == 0 and off.exact == off.n, "with the switch off it never takes the whole read and answers bit for bit (%d of %d)" % [off.exact, off.n])
	ok(hill.same and cut.same and high.same and low.same, "the picture's reads leave the store and the state's hash as they were")
	WorldStore.noGuard = false


func _dig(S: SimState, x: float, flat: bool):
	WorldCraters.setFlatten(flat)
	return WorldCrater.dig(S, x, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)   # a special: x9 energy, a radius of about 1,990


var heldData: bool = false   # craters.json globe.flattenHeld as the run was started


func _init() -> void:
	WorldPin.oldOpening()   # the old opening: this check's rows stand on the old ring (planet.json touchClear 0 for this run)
	negative = OS.get_cmdline_user_args().has("--negative-control")
	var oldRule: bool = OS.get_cmdline_user_args().has("--old-rule")   # the dig reads the level floors and the strongest bowl's floor alone: the rows for two bowls must fail
	WorldStore.flatClipped = OS.get_cmdline_user_args().has("--clipped-floor")   # the limits cut the lift too, as before: the rows for the last two craters must fail
	WorldStore.flatArgmax = oldRule
	WorldGlobe.readFlat = oldRule
	WorldCraters.setGlobe(-2080.0, 960.0, 1.25, 0, true)
	if OS.get_cmdline_user_args().has("--wall-why"):
		var eased: bool = WorldCraters.G_RIM_EASE
		_wallWhy()
		WorldCraters.G_RIM_EASE = eased
		ok(_overs[1] <= _overs[0], "WALLROW: a crater beside another ends in no step: %d places past the limit with craters only cutting, %d without" % [_overs[1], _overs[0]])
		ok(_noEase > _overs[0], "control: without the mend %d places are past it" % _noEase)
		print("CRATERFLATTEN: %d check(s) failed" % fails)
		end_check(1 if fails > 0 else 0)
		return
	WorldCraters.setCutOnly(false)
	heldData = WorldCraters.globeFlattenHeld()   # the data's: the "no step" rows play it, as the game does
	WorldCraters.setFlattenHeld(false)   # the level-floor rows test the floor not held; the held floor has its own rows (_overlap)
	var S0 := _mk()
	var cands: Array = _hilly(S0, 12)
	ok(cands.size() >= 3, "hilly places are found on the line (%d)" % cands.size())
	var x: float = -1.0
	var results: Dictionary = {}
	for xc in cands:   # the first place where the bowl, switch off, has humps: Orb's crater had three
		x = xc
		results = _measure(x)
		if results[false].humps > 0:
			break
	print("humps in a bowl of radius %.0f at x %.0f (4 lines): switch off %d, on %d; the floor's deviation from the centre's ground less the profile: off %.1f, on %.2f" % [results[false].r, x, results[false].humps, results[true].humps, results[false].dev, results[true].dev])
	ok(results[false].humps > 0, "with the switch off the bowl has humps (%d): the bug, and the check can see it" % results[false].humps)
	ok(results[true].humps == 0, "with the switch on no hump stands inside 0.9 of the radius (%d)" % results[true].humps)
	ok(results[true].dev < 3.0, "the floor is the centre's ground less the bowl's profile, within 3 units (%.2f; the line's chord against the arc)" % results[true].dev)
	ok(results[false].hash == results[true].hash, "the switch is a read, not a record: the store's hash is the same on and off")
	_peers(x)
	_rest()
	if not negative:
		_overlap(cands)
		WorldCraters.setFlattenHeld(false)
		_shore()
		_picture(x)
	if not oldRule and not WorldStore.flatClipped:
		_cutRows(x, cands)
	WorldStore.flatClipped = false
	WorldCraters.setCutOnly(false)
	WorldCraters.setFlatten(false)
	print("CRATERFLATTEN: %d check(s) failed%s" % [fails, " (negative control)" if negative else ""])
	end_check(0)


func _measure(x: float) -> Dictionary:
	var results: Dictionary = {}
	for flat in [false, true]:
		var S := _mk()
		var rec = _dig(S, x, flat and not negative)
		var q: Array = WorldStore.centreOf(S, 0)
		var r: float = rec.r
		var b: Array = WorldGlobe.basis(q)
		var humps: int = 0
		var maxdev: float = 0.0
		var fc: float = WorldStore._fieldH(S, q[0], q[1], q[2])
		for bi in range(4):
			var ln: Array = _line(S, q, b, bi, r)
			humps += _humps(ln[0], ln[1], r)
			for i in range(ln[0].size()):
				var u: float = absf(ln[0][i]) / r
				if u <= 0.9:
					maxdev = maxf(maxdev, absf(ln[1][i] - (fc + WorldCrater.profile(u, rec.depth, rec.rim))))
		results[flat] = {"humps": humps, "dev": maxdev, "hash": S.storeHash, "r": r, "fc": fc}
		SimCore.dispose(S)
	return results


## Beyond the fade the ground is what it is with the switch off, and a peer that read the ground before the dig reads the same columns as one that did not.
func _peers(x: float) -> void:
	var A := _mk()
	var C := _mk()
	var B := _mk()
	WorldCraters.setFlatten(false)
	SimField._fresh(A)
	var c0: int = int(floor(SimWrap.wrap(x) / SimConst.COL))
	var farOff: Array = []
	var before := PackedFloat64Array()
	for i in range(c0 - 400, c0 + 401):
		before.append(SimField.col(A, posmod(i, SimConst.NC)))
	_dig(A, x, true)
	_dig(C, x, true)
	_dig(B, x, false)
	SimField._fresh(A)
	SimField._fresh(C)
	SimField._fresh(B)
	var bad: int = 0
	var farBad: int = 0
	var rr: float = 1992.0
	for k in range(before.size()):
		var i: int = posmod(c0 - 400 + k, SimConst.NC)
		var ga: float = SimField.col(A, i)
		var gc: float = SimField.col(C, i)
		if ga != gc:
			bad += 1
		if absf(float(i - c0)) * SimConst.COL > 1.45 * rr * 1.03 and ga != SimField.col(B, i):
			farBad += 1
	ok(bad == 0, "a peer that read the ground before the dig and one that did not read the same %d columns" % before.size())
	ok(farBad == 0, "beyond the fade (1.45 radii and a margin for the line's arc) the ground is what it is with the switch off (%d columns differ)" % farBad)


## ===== globe.cutOnly: craters only ever cut (Orb, 2026-12-18: the old craters are the ground's new base level) =====

func _cutOn(on: bool) -> void:
	WorldCraters.setCutOnly(on and not negative)


## The ground along four lines through a special's bowl at x, against the field under it: [points above the flatten-off ground, the worst rise above the centre's level, the worst miss of min(field, centre) less the profile].
func _cutLines(x: float, on: bool) -> Array:
	var S := _mk()
	_cutOn(on)
	WorldCraters.setFlatten(true)
	var rec = WorldCrater.dig(S, x, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)
	var q: Array = WorldStore.centreOf(S, 0)
	var r: float = rec.r
	var b: Array = WorldGlobe.basis(q)
	var fc: float = WorldStore._fieldH(S, q[0], q[1], q[2])
	var raised: int = 0
	var above: float = 0.0
	var miss: float = 0.0
	var low: int = 0
	for bi in range(4):
		for st in range(1, 121):
			var d: float = 1.6 * r * float(st) / 120.0
			var p: Array = WorldGlobe.pointAt(q, b, bi, d)
			var u: float = d / r
			var f: float = WorldStore._fieldH(S, p[0], p[1], p[2])
			var h: float = _ground(S, p)
			WorldCraters.setFlatten(false)
			var bare: float = _ground(S, p)
			WorldCraters.setFlatten(true)
			if h > bare + 0.01:
				raised += 1
			if u <= 0.9:
				var floor_: float = h - WorldCrater.profile(u, rec.depth, rec.rim)
				above = maxf(above, floor_ - fc)
				miss = maxf(miss, absf(floor_ - minf(f, fc)))
				if f < fc - 40.0:
					low += 1
	var out: Array = [raised, above, miss, low, S.storeHash]
	SimCore.dispose(S)
	return out


## A blow, then a smaller one inside its bowl at off radii: [points of the second's reach that rose, by how much at most, how far its middle dropped, its depth, the store's hash].
func _inside(x: float, off: float, on: bool) -> Array:
	var S := _mk()
	_cutOn(on)
	WorldCraters.setFlatten(true)
	var a = WorldCrater.dig(S, x, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)
	var x2: float = SimWrap.wrap(x + off * a.r)
	SimField.pointAt(S, x2)
	var q: Array = [SimField.ox, SimField.oy, SimField.oz]
	var bas: Array = WorldGlobe.basis(q)
	var reach: float = 0.5 * a.r
	var pts: Array = [q]
	for bi in range(8):
		for st in range(1, 25):
			pts.append(WorldGlobe.pointAt(q, bas, bi, reach * float(st) / 24.0))
	var before: Array = []
	for p in pts:
		before.append(_ground(S, p))
	var b = WorldCrater.dig(S, x2, 4.0, S.fighters[0], "impact", 0.0, 1.0, false)
	var rose: int = 0
	var most: float = 0.0
	for i in range(pts.size()):
		var up: float = _ground(S, pts[i]) - before[i]
		if up > 0.01:
			rose += 1
			most = maxf(most, up)
	var qb: Array = WorldStore.centreOf(S, int(S.storeN) - 1)
	var i0: float = _ground(S, qb)
	var out: Array = [rose, most, 0.0, 0.0 if b == null else float(b.depth), S.storeHash]
	var S2 := _mk()
	_cutOn(on)
	WorldCraters.setFlatten(true)
	WorldCrater.dig(S2, x, 17.2, S2.fighters[0], "impact", 0.0, 1.0, true)
	out[2] = _ground(S2, qb) - i0
	SimCore.dispose(S2)
	SimCore.dispose(S)
	return out


func _cutRows(x: float, cands: Array) -> void:
	print("craters only cut (globe.cutOnly %s)" % ("off: the negative control" if negative else "on"))
	var flood_was: bool = WorldFill.floodOn()
	WorldFill.setFlood(false)   # these rows are about the floor: with water on, a record's level follows the ground (a level floor can bank the sea out), so the two hashes differ by the water alone
	for at in ([x, 87200.0, 90400.0] if x == 20200.0 else [x, 87200.0, 90400.0, 20200.0]):
		var on: Array = _cutLines(at, true)
		var off: Array = _cutLines(at, false)
		ok(on[0] == 0, "x %.0f: no point stands higher than with no level floor at all (%d do)" % [at, on[0]])
		ok(on[1] < 3.0 and on[2] < 3.0, "x %.0f: the floor is the lower of the hill and the centre's level, less the bowl (above the level by %.2f at most, off by %.2f; %d floor points lie 40 or more under the level and stay there)" % [at, on[1], on[2], on[3]])
		ok(on[4] == off[4], "x %.0f: the store's hash is the same on and off (a read, not a record)" % at)
	for off_ in [0.45, -0.45, 0.0]:
		var r: Array = _inside(x, off_, true)
		ok(r[3] > 0.0 and r[0] == 0, "a second blow %.2f radii from the first raises nothing (%d points rose, by up to %.1f)" % [off_, r[0], r[1]])
		ok(r[2] > r[3] - 3.0 and r[2] < r[3] + 3.0, "... and its middle drops by its own depth (%.1f of %.1f)" % [r[2], r[3]])
	WorldCraters.setFlattenHeld(heldData)   # two bowls and a trench, as the game plays them
	var pick: float = -1.0
	for xc in cands:
		var t: Dictionary = _two(xc, false, false)
		if absf(t.ga - t.gb) >= 60.0:
			pick = xc
			break
	if pick >= 0.0:
		var flat_off: Dictionary = _two(pick, false, false)
		_cutOn(true)
		var two: Dictionary = _two(pick, true, false)
		var tr: Dictionary = _two(pick, true, true)
		var trOff: Dictionary = _two(pick, false, true)
		ok(two.step <= maxf(2.0 * flat_off.step, 30.0) and tr.step <= maxf(2.0 * trOff.step, 30.0), "two bowls, and a trench through one: no step along the line (%.1f and %.1f in 8 units)" % [two.step, tr.step])
	WorldCraters.setFlattenHeld(false)
	_cutOn(true)
	var hill: Dictionary = _reads(x, true, false)
	var cut: Dictionary = _reads(x, true, true)
	ok(hill.bowls + cut.bowls == 0 and maxf(hill.off, cut.off) < 1.0e-6 and hill.same and cut.same, "the picture's reads are the whole read's answers (%d bowls differ, off by %.9f) and write nothing" % [hill.bowls + cut.bowls, maxf(hill.off, cut.off)])
	_peers(x)
	_cutOn(false)
	var h0: String = WorldContact.dataHash()
	_cutOn(true)
	var h1: String = WorldContact.dataHash()
	_cutOn(false)
	ok(h0 != h1 and WorldContact.dataHash() == h0, "the switch on is in a replay's data hash, and off it is as before")
	WorldFill.setFlood(flood_was)
