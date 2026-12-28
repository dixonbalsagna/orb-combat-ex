extends "res://sim/world/tools/check_base.gd"
## World's rows for the launch planner's cost cuts (Encounter's docs/director/pending/planner-cost), on every planet size on offer, with the seam in each:
##   godot --headless --path . --script res://sim/world/tools/planner_cost_rows_check.gd [-- --negative-control]
## - SimField's bound on a stretch of 8 columns (what WorldContact.glide is run under) is never under a far read of the ground or the water
## - glide, asked as the planner asks it (clear over this stretch and the next, no further than the next one's end), is moveAir and groundPhase to the bit, low over ground and water
## - WorldBrunt.flightTo, which now flies first and reads after, gives the plain flight's answer (every step read)
## - WorldBrunt.candidates for one side is that side's part of the whole list; WorldStructures.livedNear with kept masses is livedNear
## The negative control takes the bound 400 units low: the bound's row and glide's must fail. Ends on "PLANNER ROWS: N check(s) failed".

const SIZES: Array = ["small", "medium", "big"]
const TICKS: int = 1500
const LOW: int = 8

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	var wet: int = 0
	for size in SIZES:
		var S: SimState = _fought(size)
		print("%s planet, %d columns, after %d ticks of a Pile-On" % [size, SimConst.NC, TICKS])
		wet += _bound(S)
		_glides(S)
		_flights(S)
		_lists(S)
		SimCore.dispose(S)
	ok(wet > 0, "water standing over sea level was under the bound's rows on some size: %d points" % wet)
	print("PLANNER ROWS: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)


func _fought(size: String) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 41, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": 7, "planetSize": size, "touch": 3, "planetGen": 3, "power": true, "dash": true, "slip": true, "kick": true, "v2": [true, true]})
	for t in range(TICKS):
		SimCore.step(S, [_pad(S, 0, t), _pad(S, 1, t), null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	return S


## A pad that stays on the nearest pack body and presses six times a second, a third of them B.
func _pad(S: SimState, s: int, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[s]
	var M = null
	var bd: float = INF
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out or f.hd.phase == 6:
			continue
		var d: float = DirBands.dist(a, f)
		if d < bd:
			bd = d
			M = f
	if a.out or a.hd.phase == 7 or M == null:
		return i
	if bd > DirHorde.lungeReach(S) * 0.7:
		i.mx = 1.0 if SimWrap.sdx(a.x, M.x) > 0.0 else -1.0
		i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
	if t % 10 == s * 3:
		if SimRng.keyed(90 + s, "planner.heavy", t) < 0.35:
			i.sig = true
		else:
			i.light = true
	return i


func _clear(S: SimState, q: int) -> float:
	return SimField.groundCeilAt(S, posmod(q, SimConst.NC / LOW) * LOW, LOW) + 0.001 - (400.0 if control else 0.0)


## Returns the points where water stands over sea level.
func _bound(S: SimState) -> int:
	var points: int = 0
	var over: int = 0
	var wet: int = 0
	for q in range(SimConst.NC / LOW):   # every stretch of the line, the seam's two among them
		var clear: float = _clear(S, q)
		SimField.far()
		for c in range(q * LOW, q * LOW + LOW):
			for off in [0.0, 16.0, 31.99]:
				var x: float = float(c) * SimConst.COL + off
				var g: float = WorldTerrain.groundY(S, x)
				var w: float = WorldWater.surfaceAt(S, x)
				points += 1
				wet += 1 if w > WorldWater.SEA_LEVEL + 1.0 and w > g else 0
				over += 1 if maxf(g, w) > clear else 0
		SimField.near()
	ok(points > 0 and over == 0, "no far read of the ground or water over the 8-column bound: %d of %d points over" % [over, points])
	return wet


func _glides(S: SimState) -> void:
	var bodies: int = 0
	var steps: int = 0
	var low: int = 0
	var seam: int = 0
	var parted: int = 0
	for k in range(700):
		var u: Callable = func(what: String) -> float: return SimRng.keyed(311, what, k)
		var x: float = u.call("x") * SimConst.W
		if k % 4 == 0:
			x = SimWrap.wrap((u.call("x") - 0.5) * 600.0)   # by the seam
		SimField.far()
		var y: float = WorldTerrain.groundY(S, x) + 5.0 + 3000.0 * u.call("y") * u.call("y")
		var under: bool = y < WorldWater.surfaceAt(S, x)
		SimField.near()
		if under:
			continue
		var vx: float = (u.call("vx") - 0.5) * 12000.0
		var two: Array = []
		for j in range(2):
			var b: WorldContact.Body = WorldContact.launchBody(x, y, vx, (u.call("vy") - 0.6) * 3000.0, 1.0 + u.call("t"), 1.0 + float(k % 4))
			b.contacts = k % 3
			b.v0 = 200.0 + 2000.0 * u.call("v0")
			b.spin = 4.0 * u.call("spin")
			two.append(b)
		bodies += 1
		var total: int = 0
		var differ: bool = false
		var lastX: float = x
		var crossed: bool = false
		while total < 400 and not differ:
			var a: WorldContact.Body = two[0]
			var q: int = int(a.x / SimConst.COL) / LOW
			var fwd: float = 1.0 if a.vx >= 0.0 else -1.0
			var side: float = float(LOW) * SimConst.COL
			var at: float = a.x - floor(a.x / side) * side
			var clear: float = maxf(_clear(S, q), _clear(S, q + int(fwd)))
			SimField.far()
			var n: int = WorldContact.glide(a, SimConst.DT, clear, (2.0 * side - at if fwd > 0.0 else side + at) - 1.0, 400 - total)
			var ev: Array = []
			for i in range(n):
				var o: WorldContact.Body = two[1]
				WorldContact.moveAir(S, o, SimConst.DT, ev)
				if o.y <= WorldTerrain.groundY(S, o.x) or o.y < WorldWater.surfaceAt(S, o.x):
					differ = true   # a step glide took met the ground or the water
				WorldContact.groundPhase(S, o, ev)
			SimField.near()
			if n == 0:
				break
			total += n
			crossed = crossed or absf(a.x - lastX) > SimConst.W * 0.5
			lastX = a.x
			differ = differ or not ev.is_empty() or _body(two[0]) != _body(two[1])
		steps += total
		SimField.far()
		low += 1 if total > 0 and two[0].y - WorldTerrain.groundY(S, two[0].x) < 300.0 else 0
		SimField.near()
		seam += 1 if crossed else 0
		parted += 1 if differ else 0
	ok(steps > 10000 and low > 100 and seam > 0 and parted == 0, "glide is moveAir and groundPhase: %d of %d bodies differ (%d steps, %d run to within 4 bh of the ground, %d over the seam)" % [parted, bodies, steps, low, seam])


func _flights(S: SimState) -> void:
	var houses: Array = []
	for b in S.buildings:
		if b.alive:
			houses.append([b.x, b.idx])
	houses.sort()
	var pick: Array = [houses[0], houses[1], houses[-1], houses[-2]]   # the two ends of the strip first: their flights cross the seam
	for i in range(8):
		pick.append(houses[(i * houses.size() / 8 + 5) % houses.size()])
	var first: Array = pick.duplicate()
	for h in houses:   # and, where the land stops the first twelve's flights short of the faces, more houses until over 100 meet one
		if not pick.has(h):
			pick.append(h)
	var n: int = 0
	var met: int = 0
	var seam: int = 0
	var differ: int = 0
	var k: int = 0
	var tried: int = 0
	for e in pick:
		if tried >= first.size() and met > 100:
			break
		tried += 1
		var b = S.buildings[e[1]]
		var roof: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		for dx in [-2600.0, -900.0, -300.0, 300.0, 900.0, 2600.0]:
			k += 1
			var x0: float = SimWrap.wrap(b.x + dx)
			var g: float = WorldTerrain.groundY(S, x0)
			var y0: float = [g + 60.0, g + 600.0, roof + 250.0, roof + 1500.0][k % 4]
			var dir: float = 1.0 if SimWrap.sdx(x0, b.x) >= 0.0 else -1.0
			for uy in WorldBrunt.AIM_UY + [0.0, 0.9, -0.2]:
				for force in [1800.0, 4200.0, 9000.0]:
					var trav: float = WorldSlide.launchTravel(dir, uy)
					var vx: float = WorldSlide.launchVX(dir, uy, force)
					var r: Dictionary = WorldBrunt.flightTo(S, x0, y0, vx, uy * force, trav, b, 0.0)
					SimField.far()
					var p: Dictionary = _plain(S, x0, y0, vx, uy * force, trav, b)
					SimField.near()
					n += 1
					met += 1 if p.ok else 0
					seam += 1 if absf(x0 - b.x) > SimConst.W * 0.5 else 0
					differ += 1 if var_to_str(r) != var_to_str(p) else 0
	print("flights from %d houses (the first %d, then more until over 100 met a face)" % [tried, first.size()])
	ok(met > 100 and seam > 0 and differ == 0, "flightTo is the plain flight: %d of %d differ (%d meet the face, %d across the seam)" % [differ, n, met, seam])
	# ... and flights that meet the face near the end of the drag's reach (93 to 94.8% of the way drag ever lets them go; a followed flight gets 95%): the "too late" sum's own edge
	var kAir: float = SimDetMath.pow(0.55, SimConst.DT)
	var farMet: int = 0
	var farDiffer: int = 0
	var farN: int = 0
	for e in first:
		var b = S.buildings[e[1]]
		var base: float = WorldStructures.baseY(S, b)
		var mid: float = base + 0.7 * WorldStructures.curH(b)
		for dir in [1.0, -1.0]:
			var edge: float = WorldBrunt.nearEdge(b, dir, WorldBrunt.faceZ(b))
			for uy in [0.9, 1.4]:
				for force in [700.0, 1100.0, 1800.0]:
					var trav: float = WorldSlide.launchTravel(dir, uy)
					var vx: float = WorldSlide.launchVX(dir, uy, force)
					for part in [0.93, 0.94, 0.945, 0.948]:
						var ahead: float = part * absf(vx) * SimConst.DT * kAir / (1.0 - kAir)
						var m: float = SimDetMath.log(1.0 - part) / SimDetMath.log(kAir)
						var y0: float = mid - (uy * force * m * SimConst.DT - 500.0 * SimConst.DT * SimConst.DT * m * (m + 1.0))
						var x0: float = SimWrap.wrap(edge - dir * ahead)
						var r: Dictionary = WorldBrunt.flightTo(S, x0, y0, vx, uy * force, trav, b, 0.0)
						SimField.far()
						var p: Dictionary = _plain(S, x0, y0, vx, uy * force, trav, b)
						SimField.near()
						farN += 1
						farMet += 1 if p.ok else 0
						farDiffer += 1 if var_to_str(r) != var_to_str(p) else 0
	ok(farMet > 50 and farDiffer == 0, "... near the end of the drag's reach: %d of %d differ (%d meet the face)" % [farDiffer, farN, farMet])


## flightTo with the water and the ground read at every step (depth off).
func _plain(S: SimState, x0: float, y0: float, vx0: float, vy0: float, trav: float, b) -> Dictionary:
	var dt: float = SimConst.DT
	var kAir: float = SimDetMath.pow(0.55, dt)
	var dir: float = -1.0 if vx0 < 0.0 else 1.0
	var edge: float = WorldBrunt.nearEdge(b, dir, WorldBrunt.faceZ(b))
	var ahead: float = SimWrap.sdx(x0, edge) * dir
	var gy: float = WorldStructures.baseY(S, b)
	var top: float = gy + WorldStructures.curH(b)
	if ahead < 0.0 or ahead > WorldBrunt.FLIGHT_X_MAX or y0 < WorldWater.surfaceAt(S, x0):
		return {"ok": false}
	var x: float = x0
	var y: float = y0
	var vx: float = vx0
	var vy: float = vy0
	var t: float = 0.0
	for n in range(WorldBrunt.FLIGHT_STEPS):
		var ox: float = x
		var oy: float = y
		t += dt
		vy -= 1000.0 * dt
		vx *= kAir
		x = SimWrap.wrap(x + vx * dt)
		y += vy * dt
		if y < WorldWater.surfaceAt(S, x):
			return {"ok": false}
		var fr: float = WorldBrunt.crossFrac(ox, x, edge, dir)
		if fr >= 0.0:
			var yc: float = oy + (y - oy) * fr
			if yc > gy - 10.0 and yc < top:
				return {"ok": true, "t": t - dt * (1.0 - fr), "x": edge, "y": yc, "vx": vx, "vy": vy, "spN": SimDetMath.hypot(vx / trav, vy), "dir": dir, "aimD": ahead}
			return {"ok": false}
		if y <= WorldTerrain.groundY(S, x):
			return {"ok": false}
	return {"ok": false}


func _lists(S: SimState) -> void:
	var D = S.fighters[SimHorde.seats]
	var keep: Array = [D.x, D.y, D.z]
	var listed: int = 0
	var sideBad: int = 0
	var masses: int = 0
	var massBad: int = 0
	for i in range(40):
		var b = S.buildings[(i * 977 + 3) % S.buildings.size()]
		var x: float = SimWrap.wrap(b.x + [-700.0, -300.0, 0.0, 300.0, 700.0][i % 5]) if i % 8 != 0 else SimWrap.wrap(float(i - 16) * 20.0)
		D.x = x
		D.y = WorldTerrain.groundY(S, x) + 120.0
		D.z = b.z * 0.7
		var both: Array = WorldBrunt.candidates(S, D)
		listed += both.size()
		for side in [1, -1]:
			var want: Array = both.filter(func(bi): return (SimWrap.sdx(D.x, S.buildings[bi].x) < 0.0) == (side < 0))
			sideBad += 1 if WorldBrunt.candidates(S, D, side) != want else 0
		var shared: Dictionary = {}
		for dx in [0.0, 200.0, -450.0, 900.0, 200.0]:
			for r in [1200.0, 600.0]:
				var px: float = SimWrap.wrap(x + dx)
				var m: float = WorldStructures.livedNear(S, px, r)
				masses += 1 if m > 0.0 else 0
				massBad += 1 if var_to_str(m) != var_to_str(WorldStructures.livedNear(S, px, r, shared)) else 0
	D.x = keep[0]
	D.y = keep[1]
	D.z = keep[2]
	ok(listed > 20 and sideBad == 0, "one side's candidates are that side of the whole list: %d of 80 differ (%d listed)" % [sideBad, listed])
	ok(masses > 20 and massBad == 0, "lived-in mass with kept masses is lived-in mass: %d differ (%d places with any)" % [massBad, masses])


func _body(b) -> String:
	var out: Array = []
	for p in b.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.append([p.name, b.get(p.name)])
	return var_to_str(out)
