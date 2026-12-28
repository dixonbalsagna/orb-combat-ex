extends "res://sim/world/tools/check_base.gd"
## One body of water stands at one level (World, 24 December). Where two wet columns touch, their surfaces differ by no more than the planet's own water does there (a river's slope; the sea and a lake, nothing):
## a pool of ground water that drains to the sea leaves no piece standing at the old level. Real thrown bodies into the sea, then the river mouths cut open. Ends on "WATERBODYCHECK: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/water_body_check.gd [-- --negative-control] [--ci] [--mouths]
## --mouths also turns the rivers on (off in the data) and reads holes in them: every mouth cut open, and holes half in a river on its steepest reaches (docs/world/river-holes.md).
## The negative control drains as it did before (only pools with their own ground water under the table) and gives a hole in a river its one flat level: the thrown rows and the river rows must fail.

const PLANETS: Array = [7, 4, 5, 9]
const REACH: float = 1500.0   # the thrower's spot back from the waterline
const SLACK: float = 2.0      # units a surface may differ by across one column beyond the planet's own

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _x(i: int) -> float:
	return float(posmod(i, SimConst.NC)) * SimConst.COL


## The planet's own water standing at strip x, before the fight: its surface, or DRY.
func _natural(S: SimState, x: float) -> float:
	SimField.pointAt(S, x)
	return float(WorldFill._at(S, [SimField.ox, SimField.oy, SimField.oz], 1)[1])


## The worst step between touching wet columns over columns a to b: [units beyond the planet's own, the column, the two surfaces]
func _walls(S: SimState, a: int, b: int) -> Array:
	var worst: Array = [0.0, -1, 0.0, 0.0]
	var prev: float = WorldStore.DRY
	var pn: float = WorldStore.DRY
	var pg: float = 0.0
	var pr: bool = false   # the column before stands within a big river's banks
	for i in range(a, b + 1):
		var x: float = _x(i)
		var g: float = WorldTerrain.groundY(S, x)
		var w: float = WorldWater.surfaceAt(S, x)
		if w <= g + 1.0:
			w = WorldStore.DRY
		var n: float = _natural(S, x)
		SimField.pointAt(S, x)
		var r: bool = not WorldWaterRec.majorPick(WorldWaterRec.near(S, SimField.ox, SimField.oy, SimField.oz), SimField.ox, SimField.oy, SimField.oz).is_empty()
		if w > WorldStore.DRY * 0.5 and prev > WorldStore.DRY * 0.5:
			# both sides must be able to see each other's water: the higher surface over the lower side's ground
			var high: float = maxf(w, prev)
			var lowg: float = g if w < prev else pg
			if high > lowg + 1.0:
				var own: float = absf(n - pn) if n > WorldStore.DRY * 0.5 and pn > WorldStore.DRY * 0.5 else 0.0
				var over: float = absf(w - prev) - own
				if r or pr:   # within a big river's banks a hole holds short pools, a whole step apart (docs/world/river-holes.md): one step and a half is the river's own
					over = maxf(0.0, over - 1.5 * maxf(WorldFill.K_RIVER_STEP, 1.0))
				if over > float(worst[0]):
					worst = [over, i, prev, w]
		prev = w
		pn = n
		pg = g
		pr = r
	return worst


## Columns of water along a to b that stand above the sea's level.
func _above(S: SimState, a: int, b: int) -> int:
	var n: int = 0
	for i in range(a, b + 1):
		var x: float = _x(i)
		var w: float = WorldWater.surfaceAt(S, x)
		if w > WorldTerrain.groundY(S, x) + 1.0 and w > 1.0:
			n += 1
	return n


func _match(planet: int, seed_: int, extra: Dictionary = {}) -> SimState:
	var S: SimState = SimCore.createSim()
	var setup: Dictionary = {"intro": false, "horde": false, "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true]}
	setup.merge(extra, true)
	SimCore.newMatch(S, seed_, {"p1": false, "p2": false}, setup)
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
		f.ki = 100.0
	return S


## Dry gentle coast: a thrower's column REACH back from the waterline, and the way to the sea.
func _coasts(S: SimState, want: int) -> Array:
	var NC: int = SimConst.NC
	var reach: int = int(REACH / SimConst.COL)
	var out: Array = []
	var next: int = 0
	for i in range(0, NC):
		if i < next:
			continue
		var h: float = WorldWater.builtCol(S, i)
		if h < 20.0 or h > 260.0:
			continue
		for w in [1, -1]:
			if WorldWater.builtCol(S, posmod(i + w * (reach + 8), NC)) >= WorldWater.SHORE_WET:
				continue
			var fair: bool = true
			var prev: float = h
			for d in range(-6, reach - 6, 4):
				var g: float = WorldWater.builtCol(S, posmod(i + w * d, NC))
				fair = g >= 0.0 and g < 320.0 and (d <= -6 or absf(g - prev) <= 4.0 * SimConst.COL * 0.17)
				prev = g
				if not fair:
					break
			if fair and String(WorldStructures.standingAt(S, _x(i), h + 2000.0, 0.0).kind) == "ground":
				out.append([i, w])
				next = i + NC / 12
				break
		if out.size() >= want:
			break
	return out


## Fighter 0 takes fighter 1 up and throws it toward the sea with the right stick; runs until it has landed. Whether the throw was sent.
func _throw(S: SimState, col: int, way: int) -> bool:
	var A = S.fighters[0]
	var D = S.fighters[1]
	A.tier = 3.0
	var at: float = _x(col)
	var letGo: int = -1
	var flew: bool = false
	var rest: int = 0
	for t in range(1, 700):
		if not flew and (letGo < 0 or t <= letGo + 60):
			A.x = SimWrap.wrap(at - way * 95.0)
			D.x = at
			for f in [A, D]:
				f.y = maxf(0.0, WorldTerrain.groundY(S, f.x, f.z))
				f.vx = 0.0
				f.vy = 0.0
			A.face = float(way)
			D.face = float(-way)
		if t > 42 and letGo < 0 and (DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT) and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 if DirBeamMove.strikeOn() else t >= 100):
			letGo = t
		var i := SimIntent.new()
		if t >= 40 and (letGo < 0 or t == letGo):
			i.rsDir = SimStrikeRead.RIGHT if way > 0 else SimStrikeRead.LEFT
			i.rsLevel = 3 if t >= 100 or letGo >= 0 else 0
			i.rsStart = t == 40
			i.rsHeld = letGo < 0
			i.rsRelease = t == letGo
		SimCore.step(S, [i, SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		flew = flew or D.state == "launched"
		if flew and D.state != "launched":
			rest += 1
			if rest > 30:
				break
	S.T += 60.0   # (every pool has risen or drained)
	return flew


func _thrown() -> void:
	var want: int = 1 if OS.get_cmdline_user_args().has("--ci") else 3
	var force_was: int = DirStick.throwForce
	DirStick.throwForce = 1
	var throws: int = 0
	var sent: int = 0
	var perched: int = 0
	for planet in PLANETS:
		var S0: SimState = _match(planet, 77)
		var spots: Array = _coasts(S0, want)
		SimCore.dispose(S0)
		if planet == 7:
			spots.push_front([3765, -1])   # the trench the films found it in: a beach pool of ground water, and dry sand between it and the sea
		for sp in spots:
			var S: SimState = _match(planet, 77)
			var flew: bool = _throw(S, sp[0], sp[1])
			throws += 1
			sent += 1 if flew else 0
			var a: int = sp[0] - 60 if sp[1] > 0 else sp[0] - int(REACH / SimConst.COL) - 60
			var b: int = a + int(REACH / SimConst.COL) + 120
			var w: Array = _walls(S, a, b)
			perched += _above(S, a, b)
			ok(flew and float(w[0]) <= SLACK, "planet %d column %d: a body thrown at the sea leaves no step in the water (worst %.0f at column %d, %.0f beside %.0f; %d columns above the sea)" % [planet, sp[0], w[0], w[1], w[2], w[3], _above(S, a, b)])
			SimCore.dispose(S)
	ok(throws >= PLANETS.size() and sent == throws, "the throws were sent: %d of %d" % [sent, throws])
	DirStick.throwForce = force_was


## Rivers on. Every river mouth cut open from upstream to the sea (a trench along the river and a crater on the bank), and four holes a planet half in the river and half out where it falls fastest (two craters
## on the water's edge, two trenches leaving it). Over each, the ground and the water are read on a 16 unit grid, the whole width of the hole: no two touching wet points, one of them in the hole, differ by
## more than the river's own surface does there plus one of its steps and a half (data/biomes/water.json flood.riverStep). The control gives each hole its one flat level: these rows must fail.

const GRID: float = 16.0
const ZHALF: float = 400.0


## The water at strip x, depth z: [its surface or DRY, the ground, dug by the fight, within a river's banks, the river's own surface there or DRY].
func _point(S: SimState, P: WorldPlanet.Planet, x: float, z: float) -> Array:
	SimField.placeAt(S, x, z)
	var q: Array = [SimField.ox, SimField.oy, SimField.oz]
	var h: float = WorldTerrain.groundY(S, x, z)
	var h0: float = WorldStore._fieldH(S, q[0], q[1], q[2])
	var w: float = WorldStore.DRY
	var rw: float = WorldField.recordWater(S, q[0], q[1], q[2], h)
	if rw > 0.5:
		w = h + rw
	if h0 < WorldWater.SHORE_WET:   # ground that was sea holds the sea, whatever stands on it
		w = maxf(w, WorldWater.SEA_LEVEL)
	var hit: Array = WorldWaterRec.majorPick(WorldWaterRec.near(S, q[0], q[1], q[2]), q[0], q[1], q[2])
	return [w, h, h < h0 - 6.0, not hit.is_empty(), WorldStore.DRY if hit.is_empty() else maxf(float(hit[2]), WorldWater.SEA_LEVEL)]


## The worst step over strip columns a to b, beyond what the river's own surface does between the two points: [units, "in the banks" or "leaving", the two surfaces, wet points in the hole, the worst raw step].
func _measure(S: SimState, planet: int, a: int, b: int) -> Array:
	var P: WorldPlanet.Planet = WorldPlanet.make(planet)
	var nz: int = int(2.0 * ZHALF / GRID) + 1
	var prev: Array = []
	var worst: Array = [0.0, "", 0.0, 0.0, 0, 0.0]
	var wet: int = 0
	var raw: float = 0.0
	for i in range(int(float(b - a) * SimConst.COL / GRID) + 1):
		var x: float = SimWrap.wrap(float(a) * SimConst.COL + float(i) * GRID)
		var col: Array = []
		for k in range(nz):
			var p: Array = _point(S, P, x, -ZHALF + GRID * float(k))
			col.append(p)
			if p[2] and p[0] > WorldStore.DRY * 0.5:
				wet += 1
			for o in [col[k - 1] if k > 0 else null, prev[k] if not prev.is_empty() else null]:
				if o == null or not (p[2] or o[2]) or p[0] <= WorldStore.DRY * 0.5 or o[0] <= WorldStore.DRY * 0.5:
					continue
				var high: float = maxf(p[0], o[0])
				var lowg: float = o[1] if o[0] < p[0] else p[1]
				if high <= lowg + 1.0:
					continue
				raw = maxf(raw, absf(p[0] - o[0]))
				var over: float = absf(p[0] - o[0]) - (absf(p[4] - o[4]) if p[3] and o[3] else 0.0)
				if over > float(worst[0]):
					worst = [over, "in the banks" if (p[3] and o[3]) else "leaving", o[0], p[0], 0, 0.0]
		prev = col
	worst[4] = wet
	worst[5] = raw
	return worst


## A match whose strip runs through unit direction t heading d, and the column at t: [S, column, the way d lies].
func _ringAt(planet: int, t: Array, d: Array) -> Array:
	var st: float = 4800.0 / float(SimConst.PLANET_NC)
	var ct: float = sqrt(maxf(0.0, 1.0 - st * st))
	var ng: Array = WorldPlanet._unit(WorldPlanet._cross(t, d))
	var c: Array = WorldPlanet._unit([t[0] * ct + ng[0] * st, t[1] * ct + ng[1] * st, t[2] * ct + ng[2] * st])
	var S: SimState = _match(planet, 77, {"arena": WorldRingPick.arenaOf({"c": c, "t": t, "cols": 4800})})
	var best: float = -2.0
	var at: int = 0
	for i in range(0, SimConst.NC):
		SimField.pointAt(S, _x(i))
		var dot: float = SimField.ox * t[0] + SimField.oy * t[1] + SimField.oz * t[2]
		if dot > best:
			best = dot
			at = i
	SimField.pointAt(S, _x(at + 75))
	return [S, at, 1 if SimField.ox * d[0] + SimField.oy * d[1] + SimField.oz * d[2] > 0.0 else -1]


func _pt(r: Dictionary, i: int) -> Array:
	return [r.xyz[3 * i], r.xyz[3 * i + 1], r.xyz[3 * i + 2]]


## The tangent at unit direction t from point i0 of the course towards point i1.
func _heading(r: Dictionary, t: Array, i0: int, i1: int) -> Array:
	var a: Array = _pt(r, i0)
	var b: Array = _pt(r, i1)
	var d: Array = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
	var k: float = d[0] * t[0] + d[1] * t[1] + d[2] * t[2]
	return WorldPlanet._unit([d[0] - k * t[0], d[1] - k * t[1], d[2] - k * t[2]])


func _count(row: Dictionary, w: Array, planet: int, ri: int) -> void:
	row.n += 1
	row.wet += int(w[4])
	row.raw = maxf(row.raw, float(w[5]))
	var limit: float = 1.5 * maxf(WorldFill.K_RIVER_STEP, 1.0) + SLACK   # one step, and what the smooth river falls between two samples
	if float(w[0]) > limit:
		row.over += 1
		row[w[1]] += 1
	if float(w[0]) > float(row.worst[0]):
		row.worst = [w[0], w[1], planet, ri, w[2], w[3]]


func _row(what: String, row: Dictionary) -> void:
	ok(row.n > 0 and row.wet > 0 and row.over == 0, "%s: %d holes, %d with a step over a step and a half beyond the river's own (%d in the banks, %d leaving); worst %.0f %s (planet %d river %d, %.0f beside %.0f); worst step of any kind %.0f" % [what, row.n, row.over,
		row["in the banks"], row["leaving"], row.worst[0], row.worst[1], row.worst[2], row.worst[3], row.worst[4], row.worst[5], row.raw])


func _blank() -> Dictionary:
	return {"raw": 0.0, "n": 0, "wet": 0, "over": 0, "in the banks": 0, "leaving": 0, "worst": [0.0, "", -1, 0, 0.0, 0.0]}


func _rivers() -> void:
	var was: bool = WorldRivers.enabled()
	SimCore.dispose(_match(7, 77))   # (the planet's data is loaded by a match: without one a planet has no rivers yet)
	WorldRivers.setOn(true)
	WorldPlanet.forget()
	var mouths: Dictionary = _blank()
	var halves: Dictionary = _blank()
	var last: int = 2 if OS.get_cmdline_user_args().has("--ci") else 12
	for planet in range(1, last + 1):
		var P: WorldPlanet.Planet = WorldPlanet.make(planet)
		var list: Array = WorldRivers.majorsOf(P)
		var steep: Array = []   # [fall a unit, river, point]
		for ri in range(list.size()):
			var r: Dictionary = list[ri]
			var n: int = r.level.size()
			for i in range(8, n - 8):
				if WorldField.height(P, r.xyz[3 * i], r.xyz[3 * i + 1], r.xyz[3 * i + 2]) < WorldWater.SHORE_WET:
					continue
				var a: Array = _pt(r, i - 4)
				var b: Array = _pt(r, i + 4)
				var run: float = sqrt((b[0] - a[0]) * (b[0] - a[0]) + (b[1] - a[1]) * (b[1] - a[1]) + (b[2] - a[2]) * (b[2] - a[2])) * P.R
				steep.append([absf(float(r.level[i - 4]) - float(r.level[i + 4])) / maxf(1.0, run), ri, i])
			var first: int = n - 1
			while first > 0 and WorldField.height(P, r.xyz[3 * (first - 1)], r.xyz[3 * (first - 1) + 1], r.xyz[3 * (first - 1) + 2]) < WorldWater.SHORE_WET:
				first -= 1
			if WorldField.height(P, r.xyz[3 * first], r.xyz[3 * first + 1], r.xyz[3 * first + 2]) >= WorldWater.SHORE_WET:
				continue
			var t: Array = _pt(r, first)
			var m: Array = _ringAt(planet, t, _heading(r, t, maxi(0, first - 8), mini(n - 1, first + 4)))
			var S: SimState = m[0]
			var at: int = m[1]
			var way: int = m[2]
			WorldCrater.dig(S, _x(at - way * 20), 10.0, S.fighters[0], "impact")   # a crater on the river, a little way up
			var from: int = at + way * 24   # a trench from the sea up the river, as a slide cuts it
			for p in range(16):
				WorldCrater.carveSegment(S, _x(from - way * 4 * p), _x(from - way * 4 * (p + 1)), 120.0, false, 0.0, 0.0, 2.5 * SimConst.COL, _x(from))
			S.T += 60.0
			_count(mouths, _measure(S, planet, mini(at - way * 48, at + way * 28), maxi(at - way * 48, at + way * 28)), planet, ri)
			SimCore.dispose(S)
		steep.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and (a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]))))
		var picks: Array = []
		for s in steep:
			if picks.size() >= 4:
				break
			if not picks.any(func(q): return q[1] == s[1] and absi(q[2] - s[2]) < 24):
				picks.append(s)
		for j in range(picks.size()):
			var r2: Dictionary = list[picks[j][1]]
			var i2: int = picks[j][2]
			var t2: Array = _pt(r2, i2)
			var down: Array = _heading(r2, t2, i2 - 4, i2 + 4)
			if float(r2.level[i2 + 4]) > float(r2.level[i2 - 4]):
				down = [-down[0], -down[1], -down[2]]
			var across: Array = WorldPlanet._unit(WorldPlanet._cross(t2, down))
			if j % 2 == 1:
				across = [-across[0], -across[1], -across[2]]
			var m2: Array
			var S2: SimState
			if j < 2:   # a crater centred on the water's edge
				var half: float = 0.5 * float(r2.w[i2]) / P.R
				var e: Array = WorldPlanet._unit([t2[0] + across[0] * half, t2[1] + across[1] * half, t2[2] + across[2] * half])
				var k: float = down[0] * e[0] + down[1] * e[1] + down[2] * e[2]
				m2 = _ringAt(planet, e, WorldPlanet._unit([down[0] - k * e[0], down[1] - k * e[1], down[2] - k * e[2]]))
				S2 = m2[0]
				WorldCrater.dig(S2, _x(m2[1]), 10.0, S2.fighters[0], "impact")
			else:   # a trench from the river's middle out across the bank, a little downstream
				m2 = _ringAt(planet, t2, WorldPlanet._unit([across[0] + 0.5 * down[0], across[1] + 0.5 * down[1], across[2] + 0.5 * down[2]]))
				S2 = m2[0]
				for p2 in range(8):
					WorldCrater.carveSegment(S2, _x(m2[1] + m2[2] * 4 * p2), _x(m2[1] + m2[2] * 4 * (p2 + 1)), 120.0, false, 0.0, 0.0, 2.5 * SimConst.COL, _x(m2[1]))
			S2.T += 60.0
			_count(halves, _measure(S2, planet, mini(m2[1] - m2[2] * 16, m2[1] + m2[2] * 40), maxi(m2[1] - m2[2] * 16, m2[1] + m2[2] * 40)), planet, picks[j][1])
			SimCore.dispose(S2)
	_row("river mouths cut open", mouths)
	_row("holes half in a river on its steepest reaches", halves)
	WorldRivers.setOn(was)
	WorldPlanet.forget()


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	var flood_was: bool = WorldFill.floodOn()
	var cut_was: bool = WorldCraters.globeCutOnly()
	var deep_was: bool = WorldDeep.on()
	WorldFill.setFlood(true)
	WorldCraters.setCutOnly(true)
	WorldDeep.setOn(true)
	WorldStore.drainJoined = not control
	WorldStore.riverSteps = not control
	print("thrown at the sea")
	_thrown()
	if OS.get_cmdline_user_args().has("--mouths"):
		print("holes in rivers")
		_rivers()
	WorldStore.drainJoined = true
	WorldStore.riverSteps = true
	WorldDeep.setOn(deep_was)
	WorldCraters.setCutOnly(cut_was)
	WorldFill.setFlood(flood_was)
	print("WATERBODYCHECK: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)
