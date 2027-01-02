extends SceneTree
## A charged B aimed by the left stick is never weaker than the same B let go with the stick at rest (Game Design, docs/design/what-a-charge-buys.md; horde.json juggle.finish.breakAtLeast, off on main):
##   godot --headless --path . --script res://sim/director/tools/aimed_b_check.gd
## One staged moment, an enemy in the air a body height ahead with one point of toughness left, played again for every form, power and flash: the stick at rest (several of the planner's picks),
## across, back past the player, and down and away. Judged: the speed the send was given, before a launch stretches its level part (a level send gains by that and a steep one doesn't). The control is the switch off,
## which has to be slower at forms 3 and 4. Then what stays as it is: up, straight down, an enemy low over the ground, a last hit; and a beam of the same flash, which goes by the same two speeds.

const PLAYS: Dictionary = {"power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}
const BH: float = 75.0
const HOLD: Array = [3, 14, 30, 48]
const REST: Array = [0.0, 0.0]
const ACROSS: Array = [1.0, 0.0]
const DOWN_AWAY: Array = [0.75, -0.75]
const PAST: Array = [-1.0, 0.0]

var fails: int = 0
var checks: int = 0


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


## A B held to flash st at form tier and power, let go with the stick at `at`, the switch v: {lvl: the flash it went at, v: the send's own speed, deg: its rise, up: it went up, say: the way or plan}.
## felled: the run's falls so far, which the planner's draws are keyed on. low: both stand on the ground.
func _blow(st: int, tier: int, power: float, at: Array, v: int, felled: int = 0, low: bool = false) -> Dictionary:
	DirFinish.setBreakAtLeastForce(v)
	var S := _stage([[1.0, 0.0, 1]], {"juggle": true, "bodyHit": true})
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	A.tier = tier
	M.hd.worth = 1.0
	S.horde.felled = felled
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	if low:
		A.x = _soil
		A.y = SimFighter.floorFor(S, A, A.x, A.z)
		M.x = SimWrap.wrap(A.x + BH)
		M.y = SimFighter.floorFor(S, M, M.x, M.z)
	var r := {"lvl": -1, "v": 0.0, "deg": 0.0, "say": "", "up": false, "beam": 0.0, "broke": false, "after": -1, "into": false}
	var since: int = -1
	var ration: int = DirHorde._tg(A, DirHorde.T_ROOF)
	for t in range(int(HOLD[st]) + 80):
		A.power = power
		A.ki = 100.0
		if not r.broke:
			M.hd.phase = 5
			M.hd.t = S.tick + 1000
		var i := SimIntent.new()
		i.mode = 0
		i.sig = t == 0
		i.sigHeld = t < int(HOLD[st])
		i.mx = float(at[0]) if t >= int(HOLD[st]) else 0.0
		i.my = float(at[1]) if t >= int(HOLD[st]) else 0.0
		r.beam = DirHorde.beamSpeed(A, st)
		SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_charge" and String(e.text) == "release":
				r.lvl = int(e.source)
			elif e.type == "launch_plan":
				r.say = String(e.chosen)
		S.out.fx.clear()
		S.out.feed.clear()
		if r.broke or DirHorde.broken(M) or M.hd.phase == 6:
			r.broke = true
			since += 1
			var vx: float = (M.vx / maxf(M.launchT, 1e-6)) if M.state == "launched" else (M.jug.vx if M.jug != null else 0.0)
			var vy: float = M.vy if M.state == "launched" else (M.jug.vy if M.jug != null else 0.0)
			if M.state == "juggled" and M.jug != null and M.jug.phase == SimJuggle.SLAM:   # (a slam drives the body itself: its juggle's own speed stays 0)
				vx = M.vx
				vy = M.vy
			r.into = DirHorde._tg(A, DirHorde.T_ROOF) != ration   # (an aimed one with a house or a slope in its way is thrown into that: DirFinish.sendBroken)
			r.v = SimDetMath.hypot(vx, vy)
			r.deg = atan2(vy, absf(vx)) * 180.0 / SimMathx.PI
			r.up = vy > 0.9 * r.v
			if r.v > 0.0:
				r.after = since
			if r.v > 0.0 or since >= 60:
				break   # (a spike starts to move some ticks after its blow: looked at for a second, not for nine ticks)
	SimCore.dispose(S)
	DirFinish.setBreakAtLeastForce(-1)
	return r


var _soil: float = 0.0


func _rules(on: bool) -> bool:
	DirBeamMove.setForce(1 if on else -1)
	DirHorde.setChargeForce(1 if on else -1)
	DirHorde.setPushForce(1 if on else -1)
	DirBeamMove.setStrikeForce(1 if on else -1)
	DirHorde.setToughForce(1 if on else -1)
	DirFinish.force = 1 if on else -1
	if on:
		SimHorde.data().juggle.finish["breakAim"] = true   # (this run's own copy of the data)
		SimHorde.data().juggle.finish["sendBack"] = true   # (back past the player)
	return DirHorde.chargeOn() and DirBeamMove.strikeOn()


func _same() -> void:
	var free: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0}   # aimed sends that fly free, by form: the beam's speed is the limit of those alone. One thrown into a house or a slope has none (Game Design, rulings-2026-12-20 section 2a: it stays in the picture)
	var slower: Dictionary = {1: 0, 2: 0, 3: 0, 4: 0}   # the switch off: aimed sends slower than the one at rest, by form
	for c in [[1, 0.0], [1, 100.0], [2, 0.0], [2, 100.0], [3, 0.0], [3, 100.0], [4, 0.0], [4, 100.0]]:
		for st in [1, 2, 3]:
			var rest: float = 0.0
			var picks: Array = []
			var lvl: int = -1
			for fe in [0, 1, 2, 3]:
				var q: Dictionary = _blow(st, c[0], c[1], REST, 1, fe)
				lvl = int(q.lvl)
				rest = maxf(rest, q.v)
				picks.append("%s %.0f" % [q.say, q.v])
			if lvl != st:
				print("  form %d, power %.0f: no flash %d there (it goes at %d)" % [c[0], c[1], st, lvl])
				continue
			for w in [["across", ACROSS], ["back past the player", PAST], ["down and away", DOWN_AWAY]]:
				var on: Dictionary = _blow(st, c[0], c[1], w[1], 1)
				var off: Dictionary = _blow(st, c[0], c[1], w[1], 0)
				slower[c[0]] += 1 if off.v < 0.999 * rest else 0
				free[c[0]] += 0 if on.into else 1
				ok(on.v >= 0.999 * rest and on.v >= 0.999 * off.v and (on.into or absf(on.v / maxf(1.0, on.beam) - 1.0) < 0.01), "form %d, power %.0f, flash %d, %s: %.0f a second at %.0f degrees; the stick at rest %.0f at most (%s); a beam of that flash %.0f%s; off %.0f at %.0f degrees%s" % [
					c[0], c[1], st, w[0], on.v, on.deg, rest, ", ".join(picks), on.beam, " (thrown into something: no limit)" if on.into else "", off.v, off.deg, " (slower)" if off.v < 0.999 * rest else ""])
	ok(free[1] + free[2] + free[3] + free[4] >= 24 and free[4] >= 4, "aimed sends that flew free, and so were held to the beam's speed: %d, %d, %d, %d by form (24 in all, 4 at form 4, or the rows above prove too little)" % [free[1], free[2], free[3], free[4]])
	ok(slower[3] >= 2 and slower[4] >= 2 and slower[4] * 3 >= free[4] and slower[1] == 0, "the control, the switch off: an aimed B is the slower one in %d cases at form 3 and %d at form 4 (some), %d at form 1 and %d at form 2" % [slower[3], slower[4], slower[1], slower[2]])


## What the page says stays.
func _stays() -> void:
	for w in [["straight up", [0.0, 1.0], false], ["straight down", [0.0, -1.0], false], ["across, both on the ground", ACROSS, true], ["down and away, both on the ground", DOWN_AWAY, true]]:
		var on: Dictionary = _blow(3, 4, 100.0, w[1], 1, 0, w[2])
		var off: Dictionary = _blow(3, 4, 100.0, w[1], 0, 0, w[2])
		ok(on.lvl == 3 and on.broke and off.broke and on.v > 0.0 and on.v == off.v and on.deg == off.deg and on.say == off.say, "%s at form 4, flash 3: %.0f a second at %.0f degrees, as with the switch off (%.0f at %.0f), %s; flash %d, broken open %s and %s, moving %d and %d ticks after it (-1 never)" % [w[0], on.v, on.deg, off.v, off.deg, on.say, on.lvl, str(on.broke), str(off.broke), on.after, off.after])
	var two: Array = []
	for k in [1, 0]:   # a last hit, played: one broken open, then a B let go at its first flash with the stick across
		DirFinish.setBreakAtLeastForce(k)
		var Q := _stage([[1.0, 0.0, 1]], {"juggle": true, "bodyHit": true})
		var P = Q.fighters[0]
		var M = Q.fighters[SimHorde.seats]
		P.tier = 4
		P.power = 100.0
		DirHorde._break(Q, P, M, 1, 0)
		Q.horde.mark[0] = SimHorde.seats
		DirHorde._ts(P, DirHorde.T_ON, 1)
		var got: Array = [false, 0.0, 0.0]
		for t in range(60):
			P.ki = 100.0
			var i := SimIntent.new()
			i.mode = 0
			i.sig = t == 0
			i.sigHeld = t < 14
			i.mx = 1.0
			SimCore.step(Q, [i, null, null, null, null])
			Q.out.fx.clear()
			Q.out.feed.clear()
			if M.hd.phase == 6 and (M.vx != 0.0 or M.vy != 0.0):
				got = [true, M.vx, M.vy]
				break
		two.append(got)
		SimCore.dispose(Q)
	ok(two[0][0] and two[0] == two[1], "a last hit played at form 4, flash 1, across: sent at %.0f and %.0f a second, as with the switch off (%.0f and %.0f)" % [two[0][1], two[0][2], two[1][1], two[1][2]])
	var S := _stage([])
	var A = S.fighters[0]
	A.tier = 4
	A.power = 100.0
	var v: Array = []
	for k in [0, 1]:
		DirFinish.setBreakAtLeastForce(k)
		v.append([DirFinish._levelSpeed(S, A, 3, true), DirFinish._levelSpeed(S, A, 3, false)])
	ok(v[0][0] == v[1][0] and v[1][1] > v[1][0], "a last hit at form 4, flash 3: %.0f on and off; a break's %.0f (off %.0f)" % [v[1][0], v[1][1], v[0][1]])
	DirFinish.setBreakAtLeastForce(-1)
	SimCore.dispose(S)


func _init() -> void:
	WorldPin.oldOpening()
	print("finish.breakAtLeast in this tree's data: %s" % str(SimHorde.data().juggle.finish.get("breakAtLeast")))
	ok(_rules(true), "the crowd's charges and their flashes are on for this check")
	var G := _stage([])
	var flat: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(G, 0.0)
	SimCore.dispose(G)
	ok(flat.ok, "ground for the standing rows: %s" % str(flat.why))
	_soil = float(flat.get("x", 0.0))
	_same()
	_stays()
	_rules(false)
	print("AIMED B: %d check(s), %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 2 else 0)
