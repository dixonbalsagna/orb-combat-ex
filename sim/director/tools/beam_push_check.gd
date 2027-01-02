extends SceneTree
## A beam's force on the Pile-On pack, by its stage and the shooter's form (horde.json beams.push, off on main; Orb, 1 January 2027): godot --headless --path . --script res://sim/director/tools/beam_push_check.gd
## The stage: bodies in the air or standing, a beam of each stage at each form, fired level, up and down. Each row plays with the switch off (today's: the control) and on. Judged: what a touch is
## worth, the speed and the way a broken body leaves at, how far it has gone in half a second, how far a body it doesn't break is driven, the lift off the ground, the climb's limit. Then the same
## body thrown by a real B, tapped and charged to the same flash at the same form, the stick at the enemy: the beam has to throw at least as fast and as far. Then whole
## runs from the game's own start, a pad that only fires beams: enemies beaten a beam, off against on, and no body under the ground.

const PLAYS: Dictionary = {"power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}
const BH: float = 75.0

var fails: int = 0
var checks: int = 0
var staged: Array = []   # every staged beam, for the log and the last row: [its flash, the pieces a real one pours, the pieces this one poured, the ticks it was out, whether it was over as the row ended, the pieces it was fired to pour]


## Staged beam b of flash st is done with: what it poured and how long it was out, said beside every shot. No figure of a staged beam is worth anything without it: fired without its let-go's mark
## (DirBeamMove.M_FIRED) a beam is one single piece.
func _poured(b, st: int, tier: int, out: int, over: bool) -> void:
	var due: int = int(ceil(float(DirBeamMove.cfg().lastsSec[st - 1]) * DirData.TICKS_PER_SEC))
	var n: int = b.holdT - b.emitLeft if b.segOn else 1
	staged.append([st, due, n, out, over, int(b.holdT) if b.segOn else 1])
	print("      (this beam: flash %d, form %d, %d pieces of %d poured, out for %d ticks%s)" % [st, tier, n, due, out, "" if over else " and not over yet as the row ended"])


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


## Seat 0 in the air over its start, the bodies [x, y, kind] bh from it, everybody still and the pack's turns shut (horde_check.gd's _stage).
func _stage(bodies: Array, extra: Dictionary = {}) -> SimState:
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	su.merge(extra, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": false, "p2": true}, su)
	for _t in range(40):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 99
	var A = S.fighters[0]
	var top: float = -INF
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(A.x + float(j) * 100.0)))
	A.y = top + 12.0 * BH
	A.face = 1.0
	for n in range(3):
		var k: int = SimHorde.seats + n
		var f = S.fighters[k]
		if n < bodies.size():
			var b: Array = bodies[n]
			SimHorde.fresh(S, k, String(SimHorde.packCfg(int(b[2])).fighter), SimWrap.wrap(A.x + float(b[0]) * BH), A.y + float(b[1]) * BH)
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = int(b[2])
			f.hd.worth = 500.0
			S.horde.mark[k] = 0
		elif not f.out:
			DirHorde._away(S, k, "check")
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 100000
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			continue
		f.vx = 0.0
		f.vy = 0.0
		f.rush = null
		f.state = "free"
		f.stunTicks = 0
		f.hd.at = 0
		f.hd.t = 0
		f.hd.buf = 0
		if k >= SimHorde.seats:
			f.hd.phase = 5
			f.hd.t = S.tick + 100000
	A.ki = 100.0
	A.hp = A.maxhp
	S.out.fx.clear()
	S.out.feed.clear()
	return S


## The beam in space and the crowd's beams and charges, on for every row here whatever the data says (the rules they belong to have their own checks).
func _rules(on: bool) -> bool:
	DirBeamSpace.setForce(1 if on else -1)
	DirBeamMove.setForce(1 if on else -1)
	DirBeamAim.setForce(1 if on else -1)
	DirHorde.setBeamsForce(1 if on else -1)
	DirHorde.setChargeForce(1 if on else -1)
	DirBeamMove.setStrikeForce(1 if on else -1)
	DirFinish.force = 1 if on else -1   # (a charged B's aim and its send are the last hit's: horde.json juggle.finish)
	SimHorde.data().juggle.finish["breakAim"] = on or _aim
	DirHorde.setToughForce(1 if on else -1)   # (as Orb's copy has it: at a fodder's own worth of 3 today's beams beat everything they touch too)
	return DirBeamSpace.on() and DirHorde.beamsOn() and DirHorde.chargeOn()


var _aim: bool = false   # finish.breakAim in the tree's own data

const AIR: Array = [6.0, 0.0, 1]


## A beam of stage st by seat 0 at form `tier`, along (ux, uy), at body 0 standing `at` [x, y, kind] bh from it with `worth` left (ground: on its floor, and the player level with it).
## {spent, broke, v: its speed on leaving, dot: its way against the beam's line, up: its climb a second, went12, went30: bh moved after so many ticks, lifted, under: ticks under the ground}.
func _shot(st: int, tier: int, at: Array, worth: float, line: Array = [], ground: bool = false, settle: int = 30, power: float = 0.0) -> Dictionary:
	var S := _stage([at], {"juggle": true, "bodyHit": true})
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	A.tier = tier
	A.power = power
	A.ki = 100.0
	if ground:
		A.x = _soil   # level, dry and open
		A.y = SimFighter.floorFor(S, A, A.x, A.z)
		M.x = SimWrap.wrap(A.x + float(at[0]) * BH)
		M.y = SimFighter.floorFor(S, M, M.x, M.z)
	M.hd.worth = worth
	S.horde.mark[0] = SimHorde.seats
	DirBeamMove._s(A, DirBeamMove.M_FIRED, st)   # as its let-go does: it pours as long as that flash's beam. Without it one single piece flies out
	DirBeamSpace.fire(S, A, st)
	var b = S.beams[S.beams.size() - 1]
	if not line.is_empty():   # the line as the row wants it: the body is put on it
		b.ux = float(line[0])
		b.uy = float(line[1])
		b.aimX = b.ux
		b.aimY = b.uy
		M.x = SimWrap.wrap(b.ox + b.ux * float(at[0]) * BH)
		M.y = b.oy + b.uy * float(at[0]) * BH - DirBeamSpace.CHEST
		b.len = b.reachS
		if b.segOn:
			SimBeamSeg.start(S, b, b.ux, b.uy, false)
	var r := {"spent": 0.0, "broke": false, "v": 0.0, "dot": 0.0, "up": 0.0, "went12": 0.0, "went30": 0.0, "far": 0.0, "lifted": 0.0, "under": 0, "touched": -1, "line": [b.ux, b.uy]}
	var x0: float = M.x
	var y0: float = M.y
	var age: int = -1
	var lit: int = 0   # the ticks it was out
	for t in range(160):
		if age < 0:
			A.power = power
			M.hd.phase = 5
			M.hd.t = S.tick + 1000
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		lit += 1 if S.beams.has(b) else 0
		for e in S.out.fx:
			if age < 0 and e.type == "cue" and String(e.kind) == "beam_touch":
				age = 0
				r.touched = t
				r.spent = worth - M.hd.worth
				r.broke = DirHorde.broken(M)
				if r.broke:
					var w: Array = _flies(M)
					r.v = SimDetMath.hypot(w[0], w[1])
					r.dot = (w[0] * b.ux + w[1] * b.uy) / maxf(r.v, 1e-6)
					r.up = w[1]
		S.out.fx.clear()
		S.out.feed.clear()
		if age >= 0:
			age += 1
			var d: float = SimDetMath.hypot(SimWrap.sdx(x0, M.x), M.y - y0) / BH
			if age <= 13:
				r.went12 = d
			if age <= settle:
				r.went30 = d
			r.far = maxf(r.far, d)
			r.lifted = maxf(r.lifted, (M.y - SimFighter.floorFor(S, M, M.x, M.z)) / BH)
			if M.y < SimFighter.floorFor(S, M, M.x, M.z) - 1.0:
				r.under += 1
			if age >= settle:
				break
	_poured(b, st, tier, lit, not S.beams.has(b))
	SimCore.dispose(S)
	return r


## A sent body's speed, [x, y] a second: a launch's own, or the juggle's (today's beam).
func _flies(M) -> Array:
	return [M.vx, M.vy] if M.state == "launched" or M.jug == null else [M.jug.vx, M.jug.vy]


## A level beam at one standing where the ground rises more steeply than the lift: it goes off over the slope, not into it. Downhill, and on a slope gentler than that, the lift is from level or over.
func _slope() -> void:
	var S := _stage([AIR])
	var M = S.fighters[SimHorde.seats]
	var lift: float = float(SimHorde.data().beams.push.liftDeg)
	var best: float = 0.0
	var at: float = 0.0
	for i in range(int(SimConst.W / 25.0)):   # the steepest dry ground that climbs to the right, nothing on it
		var x: float = float(i) * 25.0
		var y: float = WorldTerrain.groundY(S, x, M.z)
		var r: float = (WorldTerrain.groundY(S, SimWrap.wrap(x + BH), M.z) - y) / BH
		if r <= best or r > 1.5:
			continue
		M.x = x
		M.y = y
		if DirFinish.overGround(S, M) and absf(SimFighter.floorFor(S, M, x, M.z) - y) < 1.0:
			best = r
			at = x
	M.x = at
	M.y = SimFighter.floorFor(S, M, at, M.z)
	var hill: float = rad_to_deg(atan(best))
	var up: PackedFloat64Array = DirHorde._beamWay(S, M, 1.0, 0.0)
	var steep: PackedFloat64Array = DirHorde._beamWay(S, M, 0.05, 0.99874922)
	M.x = SimWrap.wrap(at + BH)   # one body height up it: to the left it falls
	M.y = SimFighter.floorFor(S, M, M.x, M.z)
	var down: PackedFloat64Array = DirHorde._beamWay(S, M, -1.0, 0.0)
	var deg: float = rad_to_deg(atan2(up[1], up[0]))
	ok(hill > lift + 2.0, "a slope steeper than the lift to stand on: %.1f degrees at x %.0f (the lift alone is %.0f: it would go into the hill)" % [hill, at, lift])
	ok(absf(deg - hill - lift) < 0.1 and absf(SimDetMath.hypot(up[0], up[1]) - 1.0) < 1e-9, "a level beam uphill sends it off at %.1f degrees, %.1f over the slope (%.0f by the data)" % [deg, deg - hill, lift])
	ok(down[0] < 0.0 and absf(rad_to_deg(atan2(down[1], -down[0])) - lift) < 0.1 and steep[1] == 0.99874922, "downhill at %.1f from level, and one steeper than that keeps the beam's own line" % rad_to_deg(atan2(down[1], -down[0])))
	SimCore.dispose(S)


## The same enemy in the same air, 1 bh ahead, beaten by a real B held `hold` ticks by a player at form `tier` with `power` of its power, the left stick at it as the button comes up (aimed) or at rest (the game's pick, as a tap's always is).
## {lvl: the flash it was thrown at, v: how fast the enemy leaves, far: the farthest it gets in a second, in bh}.
func _blow(hold: int, tier: int, power: float, aimed: bool) -> Dictionary:
	var S := _stage([[1.0, 0.0, 1]], {"juggle": true, "bodyHit": true})
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	A.tier = tier
	A.power = power
	M.hd.worth = 1.0
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	var r := {"lvl": -1, "v": 0.0, "far": 0.0}
	var x0: float = 0.0
	var y0: float = 0.0
	var age: int = -1
	for t in range(hold + 140):
		if age < 0:
			A.power = power
			A.ki = 100.0
			M.hd.phase = 5
			M.hd.t = S.tick + 1000
			x0 = M.x
			y0 = M.y
		var i := SimIntent.new()
		i.mode = 0
		i.sig = t == 0
		i.sigHeld = t < hold
		i.mx = 1.0 if aimed and t >= hold and age < 0 else 0.0
		SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_charge" and String(e.text) == "release":
				r.lvl = int(e.source)
		S.out.fx.clear()
		S.out.feed.clear()
		if age < 0 and DirHorde.broken(M):
			age = 0
			var w: Array = _flies(M)
			r.v = SimDetMath.hypot(w[0], w[1])
		elif age >= 0:
			age += 1
			r.far = maxf(r.far, SimDetMath.hypot(SimWrap.sdx(x0, M.x), M.y - y0) / BH)
			if age == 60:
				break
	SimCore.dispose(S)
	return r


## A beam against a B of the same form, power and flash, aimed and let go with the stick at rest. The game's pick may go up or down, so only its speed is asked for; the distance is the aimed one's.
func _against() -> void:
	for c in [[1, 1, 0.0], [2, 1, 0.0], [1, 2, 0.0], [2, 2, 0.0], [3, 2, 0.0], [3, 3, 0.0], [1, 4, 0.0], [3, 4, 0.0], [2, 3, 100.0], [1, 4, 100.0], [2, 4, 100.0], [3, 4, 100.0]]:
		var st: int = c[0]
		var hold: int = int([0, 14, 30, 48][st])
		var who: String = "form %d, power %.0f" % [c[1], c[2]]
		var tap: Dictionary = _blow(3, c[1], c[2], false)
		var rest: Dictionary = _blow(hold, c[1], c[2], false)
		var blow: Dictionary = _blow(hold, c[1], c[2], true)
		var beam: Array = []
		for v in [0, 1]:
			DirHorde.setPushForce(v)
			beam.append(_shot(st, c[1], [1.0, 0.0, 1], 1.0, [1.0, 0.0], false, 61, c[2]))   # (as near as the B's: a hill ahead stops both at the same place)
		ok(tap.lvl == 0 and blow.lvl == st and rest.lvl == st and tap.v > 0.0 and blow.v > 0.0 and rest.v > 0.0, "%s: a B tapped (flash %d), one held %d ticks and aimed (flash %d, %d asked) and one not aimed (flash %d) each beat the enemy" % [who, tap.lvl, hold, blow.lvl, st, rest.lvl])
		ok(beam[1].v >= 0.98 * maxf(maxf(blow.v, rest.v), tap.v) and beam[1].far >= 0.95 * blow.far, "%s, flash %d: a beam throws it at %.0f a second and %.1f bh in a second; a B of the same flash aimed %.0f and %.1f, not aimed %.0f and %.1f; a tapped one %.0f and %.1f" % [who, st, beam[1].v, beam[1].far, blow.v, blow.far, rest.v, rest.far, tap.v, tap.far])
		ok(beam[0].broke and beam[0].v < tap.v and beam[0].v < 0.5 * blow.v, "... the control, the switch off: %.0f a second and %.1f bh, under the tapped B's speed and under half of the aimed one's" % [beam[0].v, beam[0].far])
	DirHorde.setPushForce(-1)


var _soil: float = 0.0   # where the standing rows stand


## The same shot, the switch off and on. One it doesn't beat is read for the 17 ticks it reels with the switch off: after them it flies back to its place.
func _pair(st: int, tier: int, at: Array, worth: float, line: Array = [], ground: bool = false) -> Array:
	var out: Array = []
	for v in [0, 1]:
		DirHorde.setPushForce(v)
		out.append(_shot(st, tier, at, worth, line, ground, 30 if worth < 100.0 else 17))
	return out


func _rows() -> void:
	var p: Dictionary = SimHorde.data().beams.push
	var was: float = 0.0
	var wasW: float = 0.0
	for c in [[1, 1], [2, 1], [3, 1], [3, 2], [4, 2], [4, 3], [5, 3], [5, 4], [6, 4]]:
		var st: int = c[0]
		var g: Array = _pair(st, c[1], AIR, 1.0)
		var w: Array = _pair(st, c[1], AIR, 500.0)
		var due: float = float(p.worth[st - 1]) * float(p.formMul[int(c[1]) - 1])
		ok(g[1].broke and g[0].broke and g[1].v >= was and g[1].v >= 2.0 * g[0].v and g[1].dot > 0.999 and g[1].went30 > 2.0 * g[0].went30,
			"stage %d at form %d, a beaten enemy: leaves at %.0f a second along the line (%.4f), %.1f bh off after half a second; off (the control) %.0f, %.1f bh" % [st, c[1], g[1].v, g[1].dot, g[1].went30, g[0].v, g[0].went30])
		ok(absf(w[1].spent - due) < 0.01 and w[1].spent >= wasW and absf(w[0].spent - 2.0 * st) < 0.01 and not w[1].broke,
			"stage %d at form %d: a touch is worth %.2f (%.2f by the data); off %.1f (%d)" % [st, c[1], w[1].spent, due, w[0].spent, 2 * st])
		ok(absf(w[1].went12 - float(p.driveBh[st - 1])) < 0.3 and absf(w[1].went30 - w[1].went12) < 0.5 and w[0].went30 < 0.3,
			"stage %d at form %d, an enemy it doesn't beat: driven %.1f bh in 12 ticks (%.1f by the data), %.1f after 17; off (the control) %.1f" % [st, c[1], w[1].went12, float(p.driveBh[st - 1]), w[1].went30, w[0].went30])
		was = g[1].v
		wasW = w[1].spent
	var brute: Array = _pair(3, 1, [6.0, 0.0, 2], 500.0)
	var small: Array = _pair(3, 1, AIR, 500.0)
	ok(absf(brute[1].went12 - small[1].went12 * float(p.bruiserMul)) < 0.3, "a bruiser is driven %.1f bh where a fodder goes %.1f (x %.1f)" % [brute[1].went12, small[1].went12, float(p.bruiserMul)])
	var up: Array = _pair(3, 4, AIR, 1.0, [SimDetMath.cos(1.2), SimDetMath.sin(1.2)])
	var climb: float = float(p.upShare[2]) * float(p.upMost)
	ok(up[1].broke and up[1].up <= climb + 0.5 and up[1].up > 0.8 * climb and up[1].dot > 0.999, "a steep beam up at form 4: the climb %.0f a second (at most %.0f), along the line (%.4f)" % [up[1].up, climb, up[1].dot])
	var down: Array = _pair(3, 1, AIR, 1.0, [SimDetMath.cos(-0.6), SimDetMath.sin(-0.6)])
	ok(down[1].broke and down[1].up < -300.0 and down[1].dot > 0.999 and down[1].under == 0, "a beam down at one in the air: sent down at %.0f a second along the line (%.4f), ticks under the ground %d (0)" % [-down[1].up, down[1].dot, down[1].under])
	for wo in [1.0, 500.0]:
		var gr: Array = _pair(2, 1, [5.0, 0.0, 1], wo, [], true)
		ok(gr[1].touched >= 0 and gr[1].lifted > 0.15 and gr[1].went30 > 2.0 and gr[1].under == 0, "a level beam at one standing, %s: lifted %.2f bh off the ground, %.1f bh away after half a second, ticks under the ground %d (0); off %.2f and %.1f" % ["beaten" if wo == 1.0 else "not beaten", gr[1].lifted, gr[1].went30, gr[1].under, gr[0].lifted, gr[0].went30])
	DirHorde.setPushForce(-1)


## A whole run from the game's own start, a pad that holds a beam 34 ticks at its mark and lets go, again and again: [beams, touches, beaten, ticks a beaten or driven body is under the ground, bh a beaten one is away after half a second].
func _run(seed: int, ticks: int, level: String) -> Array:
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "aiLevel": level, "waves": 3, "juggle": true, "bodyHit": true}, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, su)
	var out: Array = [0, 0, 0, 0, 0.0, 0, 0.0]   # (... and the most ticks running one was under, and the deepest, bh)
	var fly: Array = []
	var run: Dictionary = {}   # body: ticks running under the ground
	var gone: int = 0
	for t in range(ticks):
		var A = S.fighters[0]
		A.hp = A.maxhp
		A.ki = 100.0
		var M = S.fighters[S.horde.mark[0]]
		var i := SimIntent.new()
		i.mode = 0
		var u: int = t % 50
		if u <= 34:
			i.rsStart = u == 0
			i.rsHeld = u < 34
			i.rsRelease = u == 34
			i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, M.x) >= 0.0 else SimStrikeRead.LEFT
			i.rsMask = DirStick.RB
			i.stanceMask |= DirStick.RB
			i.rsAim = DirBeamSpace.sectorTo(S, A, M)
		var live: bool = SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			if e.type != "cue" or int(e.actor) < 0:
				continue
			if String(e.kind) == "beam_fire":
				out[0] += 1
			elif String(e.kind) == "beam_touch":
				out[1] += 1
				fly.append([S.fighters[int(e.actor)], 0.0, 0.0, 0, false])   # (beaten or not, never under the ground)
			elif String(e.kind) == "horde_break" and String(e.cause) in ["beam", "signature"]:
				out[2] += 1
				fly.append([S.fighters[int(e.actor)], S.fighters[int(e.actor)].x, S.fighters[int(e.actor)].y, 0, true])
		var low: Dictionary = {}   # the bodies under the ground this tick, each once (a beaten one is on the list twice: its touch and its break)
		for q in fly:
			q[3] += 1
			if q[3] <= 30:
				var deep: float = SimFighter.floorFor(S, q[0], q[0].x, q[0].z) - q[0].y
				if deep > 2.0 and not q[0].out and not low.has(q[0]):
					low[q[0]] = deep / BH
					var rise: float = (WorldTerrain.groundY(S, SimWrap.wrap(q[0].x + BH), q[0].z) - WorldTerrain.groundY(S, SimWrap.wrap(q[0].x - BH), q[0].z)) / (2.0 * BH)
					var said: PackedStringArray = []   # what was told of this body on the tick: its journey's end, a tumble's, a heap
					for e in S.out.fx:
						if int(e.actor) == S.fighters.find(q[0]):
							said.append("%s %s %s" % [e.type, e.kind, e.text] if e.type == "cue" else String(e.type))
					print("    told of it on that tick: %s" % ", ".join(said))
					print("    UNDER THE GROUND: seed %d, push %s, tick %d%s, body %d: %.2f bh deep, %d ticks after the beam's %s, %s (phase %d), going %.0f / %.0f, at x %.0f; the ground rises %.2f a bh there, and read by itself it is %.2f bh over the body" % [
						seed, "on" if DirHorde._pushForce == 1 else "off", t, "" if live else " (held)", S.fighters.find(q[0]), deep / BH, q[3], "break" if q[4] else "touch", q[0].state, q[0].hd.phase, q[0].vx, q[0].vy, q[0].x, rise, (WorldTerrain.groundY(S, q[0].x, q[0].z) - q[0].y) / BH])
				if q[3] == 30 and q[4] and not q[0].out:
					gone += 1
					out[4] += SimDetMath.hypot(SimWrap.sdx(q[1], q[0].x), q[0].y - q[2]) / BH
		for f in run.keys():
			if not low.has(f):
				run.erase(f)
		for f in low:
			out[3] += 1
			run[f] = int(run.get(f, 0)) + 1
			out[5] = maxi(out[5], run[f])
			out[6] = maxf(out[6], low[f])
		S.out.fx.clear()
		S.out.feed.clear()
		if S.horde.over != 0:
			break
	out[4] = out[4] / maxf(1.0, float(gone))
	SimCore.dispose(S)
	return out


func _runs() -> void:
	var lv: String = DirAI.level
	for level in ["easy", "medium"]:
		var sum: Array = [[0, 0, 0, 0, 0.0, 0, 0.0], [0, 0, 0, 0, 0.0, 0, 0.0]]
		for v in [0, 1]:
			DirHorde.setPushForce(v)
			for sd in [21, 33]:
				var r: Array = _run(sd, 2400, level)
				print("  %s, seed %d, the switch %s: beams %d, touches %d, beaten %d, ticks under the ground %d, a beaten one %.1f bh away after half a second" % [level, sd, "on" if v == 1 else "off", r[0], r[1], r[2], r[3], r[4]])
				for q in range(4):
					sum[v][q] += r[q]
				sum[v][4] += r[4] / 2.0
				sum[v][5] = maxi(sum[v][5], r[5])
				sum[v][6] = maxf(sum[v][6], r[6])
		var off: Array = sum[0]
		var on: Array = sum[1]
		ok(off[1] >= 10 and on[1] >= 10 and float(on[2]) / on[1] > float(off[2]) / off[1] and on[4] > 2.0 * off[4] and on[5] <= 1 and on[6] <= 0.5,
			"%s, two whole runs of stage 2 beams: beaten %d of %d touched, %.1f bh away after half a second, ticks under the ground %d, %d running at most (1), %.2f bh deep at most (0.5); off (the control) %d of %d, %.1f bh, %d (10 touches at least each)" % [level, on[2], on[1], on[4], on[3], on[5], on[6], off[2], off[1], off[4], off[3]])
	DirHorde.setPushForce(-1)
	DirAI.level = lv


# --------------------------------------------------------------------------------------------------------------------------- two counts, run only when asked for (--only=houses,after)

## The places on this planet with the most houses on the fight's line in the 40 bh to the right of open ground: [x, how many], at least 60 bh apart, at most `most`.
func _streets(S: SimState, most: int) -> Array:
	var line: Array = []
	for b in S.buildings:
		if b.alive and float(b.z) <= WorldBrunt.BR_Z_FRONT and -float(b.z) <= WorldBrunt.BR_Z_BACK:   # (the game's own rule for a house in a flying body's way: WorldBrunt)
			line.append(b)
	var found: Array = []
	for b in line:
		var x: float = SimWrap.wrap(b.x - 0.5 * b.w - 9.0 * BH)   # nine before its near wall: the enemy stands four before it
		var n: int = 0
		var free: bool = not WorldTerrain.seaAt(S, x)
		for c in line:
			var d: float = SimWrap.sdx(x, c.x)
			free = free and not (d + 0.5 * c.w > -3.0 * BH and d - 0.5 * c.w < 8.9 * BH)
			n += 1 if d > 0.0 and d < 40.0 * BH else 0
		if free and n >= 3:
			found.append([x, n])
	found.sort_custom(func(p, q): return p[1] > q[1] if p[1] != q[1] else p[0] < q[0])
	var out: Array = []
	for p in found:
		if out.size() < most and out.all(func(q): return absf(SimWrap.sdx(q[0], p[0])) >= 60.0 * BH):
			out.append(p)
	return out


## One enemy standing 4 bh before the first house of a street is beaten and thrown along it by a beam of flash st (v: the push off or on), or by a charged B aimed at it (v -1). down: a beam from
## 6 bh up, aimed down at it. [houses it went through, houses it touched, houses it touched that fell, houses that fell without it (the beam's own)].
func _street(x: float, st: int, tier: int, v: int, down: bool) -> Array:
	DirHorde.setPushForce(maxi(0, v))
	var S := _stage([[5.0, 0.0, 1]], {"juggle": true, "bodyHit": true})
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	A.tier = tier
	A.ki = 100.0
	M.hd.worth = 1.0
	M.x = SimWrap.wrap(x + 5.0 * BH)
	M.y = SimFighter.floorFor(S, M, M.x, M.z)
	A.x = x if v >= 0 else SimWrap.wrap(M.x - BH)
	A.y = M.y + (6.0 * BH if down else 0.0)
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	var stood: Array = S.buildings.filter(func(b): return b.alive)
	var x0: float = A.x
	var mine = null   # its beam
	var lit: int = 0
	if v >= 0:
		DirBeamMove._s(A, DirBeamMove.M_FIRED, st)   # as its let-go does: it pours as long as that flash's beam. Without it one single piece flies out
		DirBeamSpace.fire(S, A, st)
		var b = S.beams[S.beams.size() - 1]
		mine = b
		var ux: float = SimWrap.sdx(b.ox, M.x)
		var uy: float = M.y + DirBeamSpace.CHEST - b.oy
		var n: float = SimDetMath.hypot(ux, uy)
		b.ux = ux / n
		b.uy = uy / n
		b.aimX = b.ux
		b.aimY = b.uy
		b.len = b.reachS
		if b.segOn:
			SimBeamSeg.start(S, b, b.ux, b.uy, false)
	var hold: int = int([0, 14, 30, 48][st])
	var hit := {}
	var through: int = 0
	var went: bool = false
	var why: Array = [M.hd.worth, 1000.0, 0.0, 0.0, {}]   # one never thrown: what it had left, the nearest and the farthest it was, how far the beam got, what was said of it
	for t in range(360):
		if not went:
			A.power = 0.0 if st < 3 or tier > 1 else 100.0
			A.ki = 100.0
			M.hd.phase = 5
			M.hd.t = S.tick + 1000
		var i := SimIntent.new()
		i.mode = 0
		if v < 0:
			i.sig = t == 0
			i.sigHeld = t < hold
			i.mx = 1.0 if t >= hold and not went else 0.0
		SimCore.step(S, [i, null, null, null, null])
		lit += 1 if mine != null and S.beams.has(mine) else 0
		if not went:
			why[1] = minf(why[1], SimDetMath.hypot(SimWrap.sdx(A.x, M.x), M.y - A.y) / BH)
			why[2] = maxf(why[2], SimDetMath.hypot(SimWrap.sdx(A.x, M.x), M.y - A.y) / BH)
			for b in S.beams:
				why[3] = maxf(why[3], b.p * b.len / BH)
			for e in S.out.fx:
				if e.type == "cue" and int(e.actor) >= 0 and S.fighters[int(e.actor)] == M:
					why[4][String(e.kind) + " " + String(e.text)] = t
		went = went or DirHorde.broken(M) or M.out or M.hd.phase == 6
		for e in S.out.fx:
			if e.type == "building_hit" and int(e.actor) >= 0 and S.fighters[int(e.actor)] == M:
				hit[int(e.b)] = true
				through += 1 if String(e.text) == "through" else 0
		S.out.fx.clear()
		S.out.feed.clear()
	var fell: int = 0
	var own: int = 0
	var rows: Array = [0, 0, 0, 0]   # the houses that fell with no body near, by how far from the fight's plane their nearer wall stands: under 1 bh, 1 to 5, 5 to 15, farther
	var far: float = 0.0   # ... the farthest along the street of those in the first two
	for b in stood:
		if not b.alive:
			if hit.has(int(b.idx)):
				fell += 1
			else:
				own += 1
				var z: float = maxf(0.0, absf(float(b.z)) - 0.5 * float(b.d)) / BH
				rows[0 if z < 1.0 else (1 if z < 5.0 else (2 if z < 15.0 else 3))] += 1
				if z < 5.0:
					far = maxf(far, absf(SimWrap.sdx(x0, b.x)) / BH)
	if mine != null:
		_poured(mine, st, tier, lit, not S.beams.has(mine))
	if not went:
		why[0] = M.hd.worth
		print("    not thrown at x %.0f, flash %d, form %d, %s: it has %.2f left; %.1f to %.1f bh from the player; the beam got %.1f bh; said of it %s" % [x, st, tier, "from above" if down else "level", why[0], why[1], why[2], why[3], str(why[4])])
	SimCore.dispose(S)
	return [through, hit.size(), fell, own, went, rows, far]


## How many houses an enemy thrown along a street breaks: by today's beam, by the pushed one, and by a charged B at the same form and flash (the yardstick). A count, with no limit of its own.
func _houses() -> void:
	var world = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/craters.json"))   # World's two switches for a beam against the ground and the houses (docs/world/pending/beam-ground)
	print("  World's beamGroove in this tree: %s; beamDepth: %s" % [str(world.get("beamGroove", {}).get("enabled", "not there")), str(world.get("beamDepth", {}).get("enabled", "not there"))])
	var G := _stage([])
	var at: Array = _streets(G, 4)
	SimCore.dispose(G)
	ok(at.size() >= 2, "streets to throw along on planet 7, [x, houses on the line in 40 bh]: %s (2 at least)" % str(at))
	var thrown: int = 0
	for tier in [1, 2, 4]:
		for st in [1, 3]:
			for w in [["today's beam", 0, false], ["the pushed beam", 1, false], ["the pushed beam from 6 bh up", 1, true], ["a charged B", -1, false]]:
				var sum: Array = [0, 0, 0, 0]
				var worst: int = 0
				var n: int = 0
				var rows: Array = [0, 0, 0, 0]
				var far: float = 0.0
				for p in at:
					var r: Array = _street(float(p[0]), st, tier, w[1], w[2])
					n += 1 if r[4] else 0
					for q in range(4):
						sum[q] += int(r[q])
						rows[q] += int(r[5][q])
					far = maxf(far, r[6])
					worst = maxi(worst, int(r[2]))
				thrown += n
				print("  form %d, flash %d, %s: %d thrown; went through %d houses, touched %d, of those %d fell (%d at most from one throw); %d fell without a body, in %d shots" % [tier, st, w[0], n, sum[0], sum[1], sum[2], worst, sum[3], at.size()])
				if sum[3] > 0:
					print("      ... those %d by how far off the fight's plane they stand: under 1 bh %d, 1 to 5 bh %d, 5 to 15 bh %d, farther %d; the farthest along the street of the first two %.0f bh" % [sum[3], rows[0], rows[1], rows[2], rows[3], far])
	ok(thrown >= 12 * at.size(), "%d enemies thrown along a street (half of them all at least)" % thrown)
	DirHorde.setPushForce(-1)


## Of the enemies a beam breaks open, how many are still inside today's leap (DirHorde.lungeReach) at the first tick the player can press again: whole runs, a pad that only fires beams at its mark,
## the push on, by flash and form. The free tick: no beam of theirs pouring or waiting, their state free and no stun. A count, with no limit of its own.
func _after() -> void:
	var lv: String = DirAI.level
	var all: int = 0
	var near: int = 0
	var some: int = 0
	var beams: int = 0
	DirHorde.setPushForce(1)
	for tier in [1, 2, 3, 4]:
		for st in [1, 2, 3]:
			var n: int = 0
			var inside: int = 0
			var met: int = 0
			var fired: int = 0   # beams that broke somebody
			var any: int = 0   # ... with one of them still inside
			var gaps: Array = []
			var waits: Array = []
			var su: Dictionary = PLAYS.duplicate(true)
			su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "aiLevel": "medium", "waves": 3, "juggle": true, "bodyHit": true}, true)
			var S := SimCore.createSim()
			SimCore.newMatch(S, 21, {"p1": false, "p2": true}, su)
			var A = S.fighters[0]
			var hold: int = int([0, 14, 30, 48][st])
			var t0: int = 0
			var due: Array = []   # [body, the tick it broke]
			var wait: int = -1
			for t in range(2400):
				A.hp = A.maxhp
				A.ki = 100.0
				A.power = 100.0
				A.tier = tier
				var M = S.fighters[S.horde.mark[0]]
				var u: int = t - t0
				var i := SimIntent.new()
				i.mode = 0
				if u >= 0 and u <= hold:
					i.rsStart = u == 0
					i.rsHeld = u < hold
					i.rsRelease = u == hold
					i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, M.x) >= 0.0 else SimStrikeRead.LEFT
					i.rsMask = DirStick.RB
					i.stanceMask |= DirStick.RB
					i.rsAim = DirBeamSpace.sectorTo(S, A, M)
				if u == hold:
					wait = t
				SimCore.step(S, [i, null, null, null, null])
				for e in S.out.fx:
					if e.type == "cue" and String(e.kind) == "horde_break" and String(e.cause) in ["beam", "signature"]:
						due.append([S.fighters[int(e.actor)], t])
				S.out.fx.clear()
				S.out.feed.clear()
				var free: bool = A.state == "free" and A.stunTicks <= 0 and not SimBeamSeg.steers(S, A) and not DirBeamMove.pending(A)
				if u > hold + 2 and free:
					var one: bool = false
					for q in due:
						var d: float = DirBands.dist(A, q[0])
						var fly: bool = not q[0].out and DirHorde.broken(q[0])
						n += 1
						gaps.append(snappedf(d / BH, 0.1))
						waits.append(t - int(q[1]))
						if fly and d <= DirHorde.lungeReach(S):
							inside += 1
							one = true
							met += 1 if DirPileChase.ticks(S, A, q[0]) > 0 else 0
					fired += 1 if not due.is_empty() else 0
					any += 1 if one else 0
					due.clear()
					t0 = t + 12
				if S.horde.over != 0:
					break
			var reach: float = DirHorde.lungeReach(S) / BH
			SimCore.dispose(S)
			gaps.sort()
			waits.sort()
			print("  form %d, flash %d: %d broken open by %d beams; inside the leap's %.1f bh as the beam has poured out %d, of those %d a chase could still meet; beams with one inside %d. The gap: middle %s bh, least %s, most %s; ticks since the break: middle %s" % [
				tier, st, n, fired, reach, inside, met, any, str(gaps[gaps.size() / 2]) if n > 0 else "-", str(gaps[0]) if n > 0 else "-", str(gaps[-1]) if n > 0 else "-", str(waits[waits.size() / 2]) if n > 0 else "-"])
			all += n
			near += inside
			some += any
			beams += fired
	print("  in all: %d of %d broken open are inside the leap (%.0f in 100); %d of %d beams that broke somebody have one inside" % [near, all, 100.0 * float(near) / maxf(1.0, all), some, beams])
	ok(all >= 40, "%d enemies broken open by beams (40 at least, or the share says nothing)" % all)
	DirHorde.setPushForce(-1)
	DirAI.level = lv


func _init() -> void:
	_aim = bool(SimHorde.data().juggle.finish.get("breakAim", false))
	ok(_rules(true), "the crowd's beams are on for this check")
	print("beams.push in this tree's data: %s; every match here plays with the juggle and the body hit on, as Orb's copy has them" % str(SimHorde.data().beams.get("push", {})))
	var G := _stage([])
	var flat: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(G, 0.0)
	SimCore.dispose(G)
	ok(flat.ok, "ground for the standing rows: %s" % str(flat.why))
	_soil = float(flat.get("x", 0.0))
	var only: Array = []   # (-- --only=rows,slope,against,runs, and two counts with no limit of their own: houses,after)
	for g in OS.get_cmdline_user_args():
		if g.begins_with("--only="):
			only = Array(g.substr(7).split(","))
	for r in [["rows", _rows], ["slope", _slope], ["against", _against], ["runs", _runs], ["houses", _houses], ["after", _after]]:
		if only.has(r[0]) or (only.is_empty() and not r[0] in ["houses", "after"]):   # (the two counts only when asked for)
			(r[1] as Callable).call()
	if not staged.is_empty():
		var short: int = staged.filter(func(b): return b[5] != b[1] or b[1] < 15 or (b[4] and b[2] < b[1])).size()
		var done: int = staged.filter(func(b): return b[4]).size()
		var by: Array = []
		for st in range(1, 7):
			var of: Array = staged.filter(func(b): return b[0] == st)
			if not of.is_empty():
				by.append("flash %d: %d beams, %d to %d pieces of %d" % [st, of.size(), of.map(func(b): return b[2]).min(), of.map(func(b): return b[2]).max(), of[0][1]])
		ok(short == 0 and staged.all(func(b): return b[2] > 1 or b[3] <= 2), "the staged beams pour as real ones do: %d of %d were fired to pour less, or were over with less (0); %d had poured out as their row ended, the rest were still pouring: %s" % [short, staged.size(), done, "; ".join(by)])
	_rules(false)
	print("BEAM PUSH: %d check(s), %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
