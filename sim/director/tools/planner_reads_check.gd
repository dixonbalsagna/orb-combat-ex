extends SceneTree
## The launch planner's cost, counted in work and not in time (docs/director/pending/planner-cost; Performance's finding: one planner call when a blow fells a pack body was most of a Pile-On step's spikes):
##   godot --headless --path . --script res://sim/director/tools/planner_reads_check.gd [-- --negative-control]
## - Pile-On with one seat and with two, scripted pads: the field reads a planner call makes (SimField.asks: every read of the ground, the water, a biome or a building's ground passes it), the mean and
##   the worst, under a bar each. A read that goes back inside a flight's steps, or is made again for each candidate, puts them over
## - every few ticks of the same fights a call is planned twice from one state, as shipped and with every read whole (DirLaunch.memoOff): every candidate the same, to the bit
## - World's flight to a building (WorldBrunt.flightTo) against the plain one, flown step by step with the water and the ground read at each: the same answer, to the bit, for the buildings round each plan
##   and for six more round the planet in turn, flown at from just in front of the face (so some meet it wherever the fight is)
## - WorldContact.glide against moveAir, step for step: every number of the body the same
## --negative-control plans with every read whole: the count must go over its bar.
## Ends on the verdict line.

const SETUP: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "power": true, "dash": true, "slip": true, "kick": true, "v2": [true, true]}
const TICKS: int = 4200
const FRONT: float = 500.0   # how far in front of a face the turn's flights start
const MEAN_MAX: float = 750.0   # 317 to 544 when written (one seat and two, main's data and Orb's state); the planner before it read about 2,400
const WORST_MAX: int = 2600      # 653 to 1,744
const EVERY: int = 23      # ticks between two planned calls of the twin rows (37 until the calmer pack of 2026-12-14, when one seat in Orb's state made 37 of the 40)

var failed: int = 0
var negative: bool = false
var turn: int = 0   # the next building of the whole planet's, in turn (_flights)


func _init() -> void:
	negative = OS.get_cmdline_user_args().has("--negative-control")
	for seats in [1, 2]:
		_fight(seats)
	if not negative:
		_glide()
	DirLaunch.memoOff = false
	DirLaunch.readLog = null
	print("PLANNER READS: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


func _fight(seats: int) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 40 + seats, {"p1": false, "p2": seats < 2}, SETUP)
	DirLaunch.memoOff = negative
	var reads: Array = []
	var twins: int = 0
	var parted: int = 0
	var cands: int = 0
	var fl: Array = [0, 0, 0]   # World's flights compared, those that met the face, those that differ
	for t in range(TICKS):
		var ins: Array = [null, null, null, null, null]
		for s in range(seats):
			ins[s] = _pad(S, s, t)
		DirLaunch.readLog = reads
		SimCore.step(S, ins)
		DirLaunch.readLog = null
		S.out.fx.clear()
		S.out.feed.clear()
		if SimCore.ended(S):
			break
		if not negative and t % EVERY == 0:
			var A = S.fighters[(t / EVERY) % seats]
			var M = S.fighters[SimHorde.seats + (t / EVERY) % (S.fighters.size() - SimHorde.seats)]
			if not A.out and not M.out and absf(SimWrap.sdx(A.x, M.x)) < 4000.0:
				twins += 1
				var a: Array = _plan(S, A, M, false, t)
				cands += a.size()
				if var_to_str(a) != var_to_str(_plan(S, A, M, true, t)):
					parted += 1
				_flights(S, A, M, fl)
	SimCore.dispose(S)
	var sum: float = 0.0
	var worst: int = 0
	for r in reads:
		sum += float(r)
		worst = maxi(worst, r)
	var mean: float = sum / float(maxi(1, reads.size()))
	var who: String = "%d seat%s" % [seats, "" if seats == 1 else "s"]
	if negative:
		_expect(mean > MEAN_MAX and worst > WORST_MAX, "negative control, %s: with every read whole a call reads %.0f times and %d at worst, over the bars (%.0f, %d)" % [who, mean, worst, MEAN_MAX, WORST_MAX])
		return
	_expect(reads.size() >= 25, "%s: the fight's blows plan launches (%d)" % [who, reads.size()])
	_expect(mean <= MEAN_MAX and worst <= WORST_MAX, "%s: a planner call reads the field %.0f times (at most %.0f), %d at worst (at most %d)" % [who, mean, MEAN_MAX, worst, WORST_MAX])
	_expect(twins >= 40 and parted == 0, "%s: %d plans made twice, as shipped and with every read whole: %d differ (%d candidates)" % [who, twins, parted, cands])
	_expect(fl[0] >= 300 and fl[1] >= 5 and fl[2] == 0, "%s: %d flights to buildings against the plain flight: %d differ (%d meet the face)" % [who, fl[0], fl[2], fl[1]])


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
			i.sig = true   # B with no stance: the heavy, whose felling blow sends the body
		else:
			i.light = true
	return i


## A pack fall's plan from this state, its whole answer, and the state as it was. Its draws are keyed, so the match's stream doesn't move.
func _plan(S: SimState, A, M, whole: bool, n: int) -> Array:
	var keep: Array = [S.dirS.sinceBrunt, S.dirS.lastBrunt, S.dirS.craterT.duplicate()]
	DirLaunch.memoOff = whole
	var roof: bool = WorldBrunt.roofOn()
	var r: Dictionary = DirLaunch.chooseLaunch(S, A, M, SimPower.sendForce(S, A, 1800.0, "koFallback"), false, "", 0, true, false, false, n, roof, 25.0, 1.0)
	DirLaunch.memoOff = false
	S.dirS.sinceBrunt = keep[0]
	S.dirS.lastBrunt = keep[1]
	S.dirS.craterT = keep[2]
	return r.all


func _flights(S: SimState, A, M, n: Array) -> void:
	var force: float = SimPower.sendForce(S, A, 1800.0, "koFallback")
	var by: Array = []   # the six nearest
	for bi in WorldStructures.near(S, M.x, 4000.0):
		if S.buildings[bi].alive and absf(S.buildings[bi].z - M.z) <= 2200.0:
			by.append([absf(SimWrap.sdx(M.x, S.buildings[bi].x)), bi])
	by.sort()
	for e in by.slice(0, 6):
		var b = S.buildings[e[1]]
		var dir: float = 1.0 if SimWrap.sdx(M.x, b.x) >= 0.0 else -1.0
		for y in [M.y, WorldTerrain.groundY(S, M.x) + 150.0]:   # from where he is, and from near the ground, where more of them meet a face
			for uy in WorldBrunt.AIM_UY + [0.0, 0.9]:
				var trav: float = WorldSlide.launchTravel(dir, uy)
				var vx: float = WorldSlide.launchVX(dir, uy, force)
				var a: Dictionary = WorldBrunt.flightTo(S, M.x, y, vx, uy * force, trav, b, M.z)
				SimField.far()
				var p: Dictionary = _plainFlight(S, M.x, y, vx, uy * force, trav, b)
				SimField.near()
				n[0] += 1
				n[1] += 1 if a.ok else 0
				n[2] += 1 if var_to_str(a) != var_to_str(p) else 0
	# Six more, in turn round the whole planet, each flown at from just in front of its face at half its height, on this fight's ground: wherever the fight
	# has gone, some meet a face. (Since Game Design's calmer pack of 2026-12-14 the fights on main's data sit in the uplands, where the nearest houses stand
	# below the ground round them, so no flight from the fight met their faces: 4 and 0 where 5 are needed.)
	var k: int = 0
	var tries: int = 0
	while k < 6 and tries < S.buildings.size():
		tries += 1
		var b = S.buildings[turn % S.buildings.size()]
		turn += 1
		if not b.alive:
			continue
		k += 1
		var dir: float = 1.0 if turn % 2 == 0 else -1.0
		var fx: float = SimWrap.wrap(WorldBrunt.nearEdge(b, dir, WorldBrunt.faceZ(b)) - dir * FRONT)
		var fy: float = maxf(WorldStructures.baseY(S, b) + 0.5 * WorldStructures.curH(b), WorldTerrain.groundY(S, fx) + 10.0)
		for uy in WorldBrunt.AIM_UY + [0.0, 0.9]:
			var trav: float = WorldSlide.launchTravel(dir, uy)
			var vx: float = WorldSlide.launchVX(dir, uy, force)
			var a: Dictionary = WorldBrunt.flightTo(S, fx, fy, vx, uy * force, trav, b, b.z)
			SimField.far()
			var p: Dictionary = _plainFlight(S, fx, fy, vx, uy * force, trav, b)
			SimField.near()
			n[0] += 1
			n[1] += 1 if a.ok else 0
			n[2] += 1 if var_to_str(a) != var_to_str(p) else 0


## flightTo as it's written down: every step flown, the water, the face and the ground asked at each (depth off).
func _plainFlight(S: SimState, x0: float, y0: float, vx0: float, vy0: float, trav: float, b) -> Dictionary:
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


## Bodies high over the ground, before a contact and after one, with and without the speed cap reached: glide's steps against moveAir's.
func _glide() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": true}, SETUP)
	var bad: int = 0
	var steps: int = 0
	for k in range(120):
		var u: Callable = func(what: String) -> float: return SimRng.keyed(77, what, k)
		var two: Array = []
		for j in range(2):
			var b: WorldContact.Body = WorldContact.launchBody(u.call("x") * SimConst.W, 9000.0 + 5000.0 * u.call("y"), (u.call("vx") - 0.5) * 12000.0, (u.call("vy") - 0.5) * 4000.0, 1.0 + u.call("t"), 1.0 + float(k % 4))
			b.contacts = k % 3
			b.v0 = 200.0 + 2000.0 * u.call("v0")
			b.spin = 4.0 * u.call("spin")
			two.append(b)
		var n: int = WorldContact.glide(two[0], SimConst.DT, 7000.0, 1.0e9, 40)
		var ev: Array = []
		for i in range(n):
			WorldContact.moveAir(S, two[1], SimConst.DT, ev)
		steps += n
		if _body(two[0]) != _body(two[1]) or not ev.is_empty():
			bad += 1
	SimCore.dispose(S)
	_expect(steps >= 2000 and bad == 0, "glide: 120 bodies, %d steps, against moveAir's: %d differ" % [steps, bad])


func _body(b) -> String:
	var out: Array = []
	for p in b.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.append([p.name, b.get(p.name)])
	return var_to_str(out)
