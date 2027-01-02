extends SceneTree
## A long charge hits everybody around (docs/design/what-a-charge-buys.md; data/fight/horde.json chargeAround, off on main; sim/director/charge_around.gd):
##   godot --headless --path . --script res://sim/director/tools/charge_around_check.gd [-- --only=reach,one,leave,room,miss,nobody,ground,never,runs] [-- --set=main,trial] [-- --ticks=3600]
## Staged: seat 0 in the air with three enemies held still where the row wants them, a charge let go at each flash, B's and the right stick's. Who is hit, for how much, on which tick, how they
## leave and when they're back; the same with the swing missed, with nobody to throw it at, called off; and what it must never touch. Every row has its control: the switch off, or a charge let go
## at the first flash. The staged rows go twice: with the other switches as they are on main, and with the kept target, the aimed last hit, the knock and the chase on, as the trial has them. Then whole runs with the swarm on, a pad that only charges B, one for each flash: nobody is left stuck, and how many others each charge reached (QA's pads hold the bars).

const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "bodyHit": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}
const BH: float = 75.0
const HOLD: Array = [3, 14, 30, 48]   # ticks held for a tap and each flash
const FODDER: int = 1
const BRUISER: int = 2
const SPEEDSTER: int = 3

var fails: int = 0
var checks: int = 0
var only: Array = []
var most: int = 3600
var sets: Array = ["main", "trial"]


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _init() -> void:
	WorldPin.oldOpening()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a.begins_with("--ticks="):
			most = int(a.substr(8))
		elif a.begins_with("--set="):
			sets = Array(a.substr(6).split(","))
	print("chargeAround in this tree's data: %s" % str(SimHorde.data().get("chargeAround", {})))
	DirBeamMove.setForce(1)
	DirBeamMove.setStrikeForce(1)
	DirHorde.setChargeForce(1)
	DirHorde.setSpoilsForce(1)
	SimHorde.data().charge["landsOnRelease"] = true
	ok(DirHorde.chargeOn() and DirBeamMove.strikeOn() and DirHorde.spoilsOn() and SimHorde.data().has("chargeAround"), "the crowd's charges, their flashes and what a hit spoils are on for this check")
	for w in sets:
		_trial(w == "trial")
		ok(DirHorde.targetOn() == (w == "trial") and DirHorde.knockOn() == (w == "trial"), "the kept target and the knock are %s" % ("on, with the aimed last hit, the chase and hold to go" if w == "trial" else "off, as on main"))
		for r in [["reach", _reach], ["one", _one], ["leave", _leave], ["room", _room], ["miss", _miss], ["nobody", _nobody], ["ground", _ground], ["never", _never]]:
			if only.is_empty() or only.has(r[0]):
				print("-- %s, the switches as %s" % [r[0], "the trial has them" if w == "trial" else "on main"])
				DirSwarm.setForce(0)
				(r[1] as Callable).call()
	_trial(true)
	if only.is_empty() or only.has("runs"):
		print("-- runs, the switches as the trial has them, and the swarm")
		DirSwarm.setForce(1)
		_runs()
	DirSwarm.setForce(-1)
	DirChargeAround.setForce(-1)
	print("CHARGE AROUND: %d check(s), %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 2 else 0)


## The switches the trial turns on beside the charges: the kept target with hold to go, the last hit that goes where it's aimed, the knock, the toughness by wave and the chase; off, as on main.
func _trial(on: bool) -> void:
	DirInterrupt.data().target.enabled = on
	DirInterrupt.data().target.hold.enabled = on
	DirFinish.force = 1 if on else 0
	SimHorde.data().juggle.finish["breakAim"] = on
	DirHorde.setKnockForce(1 if on else 0)
	DirHorde.setToughForce(1 if on else 0)
	DirHorde.setHeldForce(1 if on else 0)
	DirPileChase.force = 1 if on else 0


# --------------------------------------------------------------------------------------------------------------------------- staging

## Seat 0 high over the ground at form 1 with its third flash in reach, `bodies` [x, y, kind, worth] in bh from it; the lanes shut and nobody else to come. partner: [x, y] of a second player.
func _stage(bodies: Array, partner: Array = []) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": false, "p2": partner.is_empty()}, PLAYS.duplicate(true))
	for _t in range(40):
		SimCore.step(S, [SimIntent.new(), SimIntent.new() if not partner.is_empty() else null, null, null, null])
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 99
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 1000000
	var A = S.fighters[0]
	var top: float = -INF
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(A.x + float(j) * 100.0)))
	A.y = top + 12.0 * BH
	A.face = 1.0
	_still(A)
	A.power = 100.0   # (three flashes at the first form)
	if not partner.is_empty():
		var P = S.fighters[1]
		P.x = SimWrap.wrap(A.x + float(partner[0]) * BH)
		P.y = A.y + float(partner[1]) * BH
		_still(P)
	for n in range(SimHorde.places):
		var k: int = SimHorde.seats + n
		var f = S.fighters[k]
		if n < bodies.size():
			var b: Array = bodies[n]
			SimHorde.fresh(S, k, String(SimHorde.packCfg(int(b[2])).fighter), SimWrap.wrap(A.x + float(b[0]) * BH), A.y + float(b[1]) * BH)
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = int(b[2])
			f.hd.worth = float(b[3])
			f.face = -1.0 if float(b[0]) > 0.0 else 1.0
			S.horde.mark[k] = 0
		elif not f.out:
			DirHorde._away(S, k, "check")
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[k].hd.t = S.tick + 1000000   # no place refills
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	S.out.fx.clear()
	S.out.feed.clear()
	return S


func _still(f) -> void:
	f.state = "free"
	f.rush = null
	f.vx = 0.0
	f.vy = 0.0
	f.stunTicks = 0
	f.hd.at = 0
	f.hd.t = 0
	f.hd.buf = 0


## One charge let go at flash fl (0 a tap), the switch v, with these bodies. o: stick (the right stick's strike, its way a direction of SimStrikeRead), swings (by body: ticks after the release at
## which a swing it has begun comes due), gone (the body it's thrown at leaves the fight two ticks after the release), off ("dodge" or "guard", pressed on the tick after the release), partner, beaten
## (body 2 is beaten 3 ticks before the release), open (body 1 hangs open after a miss as the blow comes), at (an x to stand at, on the ground, the bodies too), ticks (how long after the release it's read).
## {at: the tick it came out, counted from the release, -1 never; n: how many times; said: its event's [flash, others, r]; centre; by: for each body {took, when, d: its distance from the centre as it came out, went: bh moved in 14
## ticks, out: how much farther from the player then, feet: thrown off its feet, back: ticks until it's in the fight again, -1 not yet, beat: beaten}; hits: pack blows that landed on the player in the 45
## ticks after; main: when the charge's own blow landed, -1; world: [the houses' hp, the ground's dug depth] two ticks after it came; under: ticks a body was under the ground; partner: [hp lost, bh moved]; ghost: the beaten body's [toughness, x, y] 6 ticks on}.
func _go(fl: int, v: int, bodies: Array, o: Dictionary = {}) -> Dictionary:
	DirChargeAround.setForce(v)
	var S := _stage(bodies, o.get("partner", []))
	var A = S.fighters[0]
	var F: Array = []
	for n in range(bodies.size()):
		F.append(S.fighters[SimHorde.seats + n])
	if o.has("at"):
		A.x = SimWrap.wrap(float(o.at))
		A.y = SimFighter.floorFor(S, A, A.x, A.z)
		for n in range(F.size()):
			F[n].x = SimWrap.wrap(A.x + float(bodies[n][0]) * BH)
			F[n].y = SimFighter.floorFor(S, F[n], F[n].x, F[n].z)
	var hold: int = HOLD[fl]
	var r := {"at": -1, "n": 0, "said": [], "by": [], "hits": 0, "main": -1, "world": [], "under": 0, "partner": [0.0, 0.0], "ghost": [], "power": 0}
	var was: Array = []
	for f in F:
		r.by.append({"took": 0.0, "when": -1, "d": 0.0, "went": 0.0, "out": 0.0, "feet": false, "back": -1, "beat": false})
		was.append([f.hd.worth, f.x, f.y])
	var P = S.fighters[1] if o.has("partner") else null
	var p0: Array = [P.hp, P.x, P.y] if P != null else []
	var swings: Array = o.get("swings", [])
	var ax: float = 0.0
	var ay: float = 0.0
	for t in range(hold + int(o.get("ticks", 60))):
		var u: int = t - hold   # ticks since the release
		if r.at < 0 and r.main < 0:
			A.ki = 100.0
			A.power = 100.0
		A.hp = A.maxhp
		A.brink = false
		for n in range(F.size()):
			var f = F[n]
			if f.out or f.hd.phase == 6 or f.hd.phase == 8 or r.by[n].when >= 0:
				continue
			if o.get("beaten", false) and n == 2 and u >= -3:
				if u == -3:
					DirHorde._break(S, A, f, 1, 0)
				continue
			if n < swings.size() and int(swings[n]) > 0 and u >= 0:
				if u == 0:
					f.hd.phase = 3   # its swing has begun: it comes due so many ticks after the release, if nothing spoils it
					f.hd.at = S.tick + int(swings[n])
				continue
			if r.at < 0 and u < 40:
				_still(f)
				f.hd.phase = 4 if o.get("open", false) and n == 1 else 5
				f.hd.t = S.tick + 1000000
				if o.get("gone", false) and n == 0 and u == 2:
					DirHorde._away(S, SimHorde.seats, "check")   # somebody else has just finished it (moved off instead, it would draw the player's step-in after it)
		for n in range(F.size()):
			if r.by[n].when < 0:
				was[n] = [F[n].hd.worth, F[n].x, F[n].y]
		var i := SimIntent.new()
		i.mode = 0
		if o.has("stick"):
			i.rsStart = t == 0
			i.rsHeld = t < hold
			i.rsRelease = t == hold
			i.rsDir = int(o.stick)
		else:
			i.sig = t == 0
			i.sigHeld = t < hold
		i.dodge = u == 1 and String(o.get("off", "")) == "dodge"
		i.guardPress = u == 1 and String(o.get("off", "")) == "guard"
		i.guard = i.guardPress
		SimCore.step(S, [i, SimIntent.new() if P != null else null, null, null, null])
		for e in S.out.fx:
			if e.type != "cue":
				continue
			if String(e.kind) == "horde_around":
				r.n += 1
				r.at = u
				r.said = [String(e.text), String(e.source), e.r]
				ax = e.x
				ay = e.y - 0.5 * BH
				for n in range(F.size()):
					r.by[n].d = SimDetMath.hypot(SimWrap.sdx(ax, float(was[n][1])), float(was[n][2]) - ay) / BH
			elif String(e.kind) == "horde_blow" and String(e.text) == "land" and r.main < 0 and int(e.actor) == 0:
				r.main = u
			elif String(e.kind) == "horde_pack" and String(e.text) == "hit" and int(e.actor) == 0 and u >= 0 and u <= 49:
				r.hits += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if r.world.is_empty() and ((r.at >= 0 and u == r.at + 2) or (r.at < 0 and u == 6)):
			r.world = _world(S)
		for n in range(F.size()):
			var f = F[n]
			var b: Dictionary = r.by[n]
			if u >= 0 and not f.out and f.y < SimFighter.floorFor(S, f, f.x, f.z) - 2.0:
				r.under += 1
			if b.when < 0 and not f.out and f.hd.worth < float(was[n][0]) and not (o.get("beaten", false) and n == 2):
				b.took = float(was[n][0]) - f.hd.worth
				b.when = u
				b.beat = DirHorde.broken(f) or f.hd.phase == 6
			if b.when >= 0:
				b.feet = b.feet or DirOffFeet.on(f)
				if u == b.when + 14:
					b.went = SimDetMath.hypot(SimWrap.sdx(float(was[n][1]), f.x), f.y - float(was[n][2])) / BH
					b.out = (SimDetMath.hypot(SimWrap.sdx(ax, f.x), f.y - ay) - SimDetMath.hypot(SimWrap.sdx(ax, float(was[n][1])), float(was[n][2]) - ay)) / BH
				if b.back < 0 and u > b.when and f.hd.phase == 2:
					b.back = u - b.when
			if n == 2 and o.get("beaten", false) and u == 10:
				r.ghost = [f.hd.worth, f.x, f.y]
	if P != null:
		r.partner = [float(p0[0]) - P.hp, SimDetMath.hypot(SimWrap.sdx(float(p0[1]), P.x), P.y - float(p0[2])) / BH]
	SimCore.dispose(S)
	DirChargeAround.setForce(-1)
	return r


## [the hp of every house, the depth dug into the ground everywhere]: what a blow on either changes.
func _world(S: SimState) -> Array:
	var hp: float = 0.0
	for b in S.buildings:
		hp += b.hp if b.alive else 0.0
	var dug: float = 0.0
	for d in S.deform:
		dug += absf(d)
	return [hp, dug]


func _others(r: Dictionary, from: int = 1) -> Array:
	return r.by.slice(from).map(func(b): return snappedf(b.took, 0.01))


# --------------------------------------------------------------------------------------------------------------------------- the rows

## Who is hit, by the distance from the player as it comes out, for the second and the third flash; the first flash, a tap and the switch off hit one.
func _reach() -> void:
	var c: Dictionary = SimHorde.data().chargeAround
	for fl in [2, 3]:
		var far: float = float(c.reachBh[fl - 1])
		var half: float = float(SimHorde.data().charge.worth[fl - 1]) * float(c.share)
		var hit: int = 0
		var spared: int = 0
		var wrong: Array = []
		var most_: float = 0.0
		var least: float = INF
		for d in [1.2, far - 1.0, far - 0.4, far + 0.4, far + 1.0, far + 2.5]:
			for way in [[-1.0, 0.0], [0.0, 1.0], [0.6, -0.8]]:
				var r: Dictionary = _go(fl, 1, [[1.0, 0.0, FODDER, 500.0], [way[0] * d, way[1] * d, FODDER, 500.0]], {"ticks": 20})
				var b: Dictionary = r.by[1]
				var due: bool = b.d <= far
				if r.n != 1 or (due and absf(b.took - half) > 0.01) or (not due and b.took != 0.0):
					wrong.append([d, way, snappedf(b.d, 0.01), b.took, r.n])
				hit += 1 if b.took > 0.0 else 0
				spared += 1 if b.took == 0.0 else 0
				most_ = maxf(most_, b.d) if b.took > 0.0 else most_
				least = minf(least, b.d) if b.took == 0.0 else least
		ok(wrong.is_empty() and hit >= 6 and spared >= 6, "flash %d: behind, above and below, everybody within %.1f bh loses %.1f (the farthest at %.2f) and nobody past it (the nearest at %.2f): %d hit, %d not; wrong %s" % [fl, far, half, most_, least, hit, spared, str(wrong)])
	var crowd: Array = [[1.0, 0.0, FODDER, 500.0], [-1.5, 0.0, SPEEDSTER, 500.0], [0.0, 2.0, BRUISER, 500.0]]
	for fl in [0, 1, 2, 3]:
		var on: Dictionary = _go(fl, 1, crowd)
		var off: Dictionary = _go(fl, 0, crowd)
		var w: float = float(SimHorde.data().charge.worth[fl - 1]) if fl > 0 else float(SimHorde.data().blow.worth.heavy)
		var s: float = w * float(c.share) if fl >= 2 else 0.0
		ok(absf(on.by[0].took - w) < 0.01 and absf(off.by[0].took - w) < 0.01 and _others(on) == [snappedf(s, 0.01), snappedf(s, 0.01)] and _others(off) == [0.0, 0.0] and on.main == off.main,
			"%s: the one struck loses %.1f and the two beside the player %s; off (the control) %.1f and %s; it lands %d ticks after the release, off %d" % [["a tap", "flash 1", "flash 2", "flash 3"][fl], on.by[0].took, str(_others(on)), off.by[0].took, str(_others(off)), on.main, off.main])
		if fl >= 2:
			ok(on.n == 1 and off.n == 0 and on.at == on.main and on.by.all(func(b): return b.when == on.main), "... all on tick %s, the blow's own (%d); said once: flash %s, %s others, %.0f units" % [str(on.by.map(func(b): return b.when)), on.main, on.said[0], on.said[1], on.said[2]])
		else:
			ok(on.n == 0, "... and nothing is said of anybody else")


## One press, one blow: the same by the right stick, and it comes out once.
func _one() -> void:
	var crowd: Array = [[1.0, 0.0, FODDER, 500.0], [-1.5, 0.0, FODDER, 500.0], [-2.0, 1.0, FODDER, 500.0]]
	for fl in [2, 3]:
		var b: Dictionary = _go(fl, 1, crowd, {"ticks": 150})
		var s: Dictionary = _go(fl, 1, crowd, {"ticks": 150, "stick": SimStrikeRead.RIGHT})
		var off: Dictionary = _go(fl, 0, crowd, {"ticks": 150, "stick": SimStrikeRead.RIGHT})
		ok(b.n == 1 and s.n == 1 and _others(s) == _others(b) and s.by[1].took > 0.0 and off.n == 0 and off.by[1].took == 0.0,
			"flash %d: B comes out %d time in 150 ticks, a charged strike on the right stick %d (1); the others lose %s and %s; off (the control) %s" % [fl, b.n, s.n, str(_others(b)), str(_others(s)), str(_others(off))])


## How they leave: shoved back and reeling, or off their feet, away from the player; back in the fight after it; and one it spends is beaten.
func _leave() -> void:
	var c: Dictionary = SimHorde.data().chargeAround
	var crowd: Array = [[1.0, 0.0, FODDER, 500.0], [-1.5, 0.0, FODDER, 500.0], [-1.0, 1.5, BRUISER, 500.0]]
	var two: Dictionary = _go(2, 1, crowd, {"ticks": 60})
	var off: Dictionary = _go(2, 0, crowd, {"ticks": 60})
	for n in [1, 2]:
		var b: Dictionary = two.by[n]
		ok(absf(b.went - float(c.shove.bh)) < 0.3 and b.out > 0.8 * float(c.shove.bh) and not b.feet and b.back > 0 and b.back <= 30 and off.by[n].when < 0,
			"flash 2, %s: shoved %.1f bh (%.1f by the data), %.1f of it away from the player, on its feet, and back in the fight after %d ticks" % [["", "one behind", "a bruiser behind and above"][n], b.went, float(c.shove.bh), b.out, b.back])
	var three: Dictionary = _go(3, 1, crowd, {"ticks": 400})
	for n in [1, 2]:
		var b: Dictionary = three.by[n]
		ok(b.feet and b.out > 1.5 and b.back > 45 and b.back < 360, "flash 3, %s: thrown off its feet, %.1f bh farther from the player after 14 ticks, back in the fight after %d (over 45, so there's room)" % [["", "one behind", "a bruiser behind and above"][n], b.out, b.back])
	ok(not two.by[1].feet and not two.by[2].feet, "the control: nobody is off their feet after flash 2")
	var half: float = float(SimHorde.data().charge.worth[2]) * float(c.share)
	var weak: Dictionary = _go(3, 1, [[1.0, 0.0, FODDER, 500.0], [-1.5, 0.0, FODDER, half], [-2.0, 1.5, FODDER, half + 0.5]], {"ticks": 30})
	ok(weak.by[1].beat and weak.by[1].out > 1.5 and not weak.by[2].beat and weak.by[2].feet, "flash 3: one with %.1f left is beaten and flies %.1f bh away in 14 ticks; one with %.1f isn't, and is off its feet" % [half, weak.by[1].out, half + 0.5])


## Room: three enemies whose swings have begun, due 8, 14 and 24 ticks after the release. The long charge ends them; the first flash and the switch off end only the struck one's. One is a speedster,
## whose swing reaches 4 bh: shoved and not stopped, it would still land.
func _room() -> void:
	var crowd: Array = [[1.0, 0.0, FODDER, 500.0], [-1.0, 0.0, SPEEDSTER, 500.0], [0.2, 1.0, BRUISER, 500.0]]
	var said: Array = []
	for w in [[3, 1], [2, 1], [1, 1], [3, 0]]:
		var r: Dictionary = _go(w[0], w[1], crowd, {"swings": [8, 14, 24], "ticks": 70})
		said.append(r.hits)
	ok(said[0] == 0 and said[1] == 0 and said[2] >= 1 and said[3] >= 1, "three swings begun as the charge is let go: %d land on the player after flash 3 and %d after flash 2 (0); after flash 1 %d and with the switch off %d (the controls: 1 at least)" % [said[0], said[1], said[2], said[3]])


## It comes out on a miss, and for a press that finds nobody to go at; a dodge or a press of guard on the way calls it off.
func _miss() -> void:
	var crowd: Array = [[1.0, 0.0, FODDER, 500.0], [-1.5, 0.0, FODDER, 500.0], [0.0, 2.0, FODDER, 500.0]]
	for fl in [2, 3]:
		var r: Dictionary = _go(fl, 1, crowd, {"gone": true})
		ok(r.main < 0 and r.n == 1 and r.at >= 4 and r.by[1].took > 0.0 and r.by[2].took > 0.0 and r.by[0].took == 0.0, "flash %d at one somebody else has just finished: the blow misses, and the two beside the player lose %s, %d ticks after the release" % [fl, str(_others(r)), r.at])
		var none: Dictionary = _go(fl, 0, crowd, {"gone": true})
		ok(none.n == 0 and _others(none) == [0.0, 0.0], "... off (the control) %s" % str(_others(none)))
	for how in ["dodge", "guard"]:
		var d: Dictionary = _go(3, 1, crowd, {"off": how})
		ok(d.n == 0 and _others(d) == [0.0, 0.0], "a %s on the tick after the release calls it off: the others lose %s" % [how, str(_others(d))])


## Let go with nobody in reach to throw it at (the kept target is 20 bh off, and the others are past the 2 bh at which one on you comes first): it still hits those near, at a blow's own tick, once; a
## dodge or a press of guard calls it off. Only with the kept target: without it the press goes at whoever is near.
func _nobody() -> void:
	if not DirHorde.targetOn():
		return
	var crowd: Array = [[20.0, 0.0, FODDER, 500.0], [-2.6, 0.0, FODDER, 500.0], [0.5, 2.7, FODDER, 500.0]]
	var land: int = int(DirBrawl.cfg().heavy.charge.landTicks)
	for fl in [2, 3]:
		var r: Dictionary = _go(fl, 1, crowd, {"ticks": 150})
		var none: Dictionary = _go(fl, 0, crowd, {"ticks": 150})
		ok(r.main < 0 and r.n == 1 and r.at == land and r.by[1].took > 0.0 and r.by[2].took > 0.0 and none.n == 0 and _others(none) == [0.0, 0.0] and none.main < 0, "flash %d with nobody in reach to throw it at: it comes out %d time in 150 ticks, %d after the release (%d, as a blow), and the two near lose %s; off (the control) %s" % [fl, r.n, r.at, land, str(_others(r)), str(_others(none))])
	for how in ["dodge", "guard"]:
		var d: Dictionary = _go(3, 1, crowd, {"off": how})
		ok(d.n == 0 and _others(d) == [0.0, 0.0], "... a %s on the tick after the release calls it off: the others lose %s" % [how, str(_others(d))])
	# the player goes down on the way: it goes with them
	DirChargeAround.setForce(1)
	var S := _stage(crowd)
	var A = S.fighters[0]
	DirChargeAround.swing(S, A, 3)
	var was: bool = DirChargeAround.coming(A) and DirHorde._handsFull(S, A) and DirOpenHand._blowComing(A)
	DirHorde._down(S, A)
	ok(was and not DirChargeAround.coming(A) and not DirHorde._handsFull(S, A), "on its way it counts as a blow (the guard is down and a grab waits), and a player who goes down loses it")
	SimCore.dispose(S)
	DirChargeAround.setForce(-1)


## On the ground: on open soil, on the steepest dry slope near it, and beside a house. Everybody near is thrown or shoved over it and comes back; nobody goes under it; and the blow itself marks neither
## the ground nor the house.
func _ground() -> void:
	var G := _stage([])
	var F = load("res://sim/world/tools/find_ground.gd")
	var flat: Dictionary = F.soil(G, 0.0)
	var steep: float = float(flat.x)
	var most_: float = 0.0
	for j in range(-400, 400):
		var x: float = SimWrap.wrap(float(flat.x) + float(j) * BH)
		if WorldTerrain.seaAt(G, x) or WorldTerrain.seaAt(G, SimWrap.wrap(x + 4.0 * BH)):
			continue
		var g: float = (WorldTerrain.groundY(G, SimWrap.wrap(x + 3.0 * BH)) - WorldTerrain.groundY(G, x)) / (3.0 * BH)
		if g > most_ and g < 1.5:
			most_ = g
			steep = x
	var wall: float = -1.0
	var bi: int = -1
	for b in G.buildings:
		if b.alive and float(b.z) <= WorldBrunt.BR_Z_FRONT and -float(b.z) <= WorldBrunt.BR_Z_BACK and not WorldTerrain.seaAt(G, SimWrap.wrap(b.x - 0.5 * b.w - 5.0 * BH)):
			wall = b.x - 0.5 * b.w
			bi = b.idx
			break
	var w0: Array = _world(G)
	var seen: bool = false
	if bi >= 0:
		WorldStructures.damageBuilding(G, G.buildings[bi], 1.0, null)
		seen = _world(G)[0] < w0[0]
	SimCore.dispose(G)
	ok(flat.ok and most_ > 0.2 and wall >= 0.0 and seen, "ground for these rows: %s; a slope of %.0f degrees at x %.0f; a house whose near wall is at x %.0f (and one point off it is seen)" % [str(flat.why), atan(most_) * 180.0 / PI, steep, wall])
	for p in [["open soil", float(flat.x), [[1.0, 0.0, FODDER, 500.0], [-1.5, 0.0, FODDER, 500.0], [2.4, 0.0, BRUISER, 500.0]]], ["a steep slope, the others uphill", steep, [[-1.0, 0.0, FODDER, 500.0], [1.5, 0.0, FODDER, 500.0], [2.4, 0.0, FODDER, 500.0]]],
			["2 bh from a house", wall - 2.0 * BH, [[-1.0, 0.0, FODDER, 500.0], [-2.0, 0.0, FODDER, 500.0], [-2.8, 0.0, FODDER, 500.0]]]]:
		for fl in [2, 3]:
			var on: Dictionary = _go(fl, 1, p[2], {"at": p[1], "ticks": 420})
			var off: Dictionary = _go(fl, 0, p[2], {"at": p[1], "ticks": 20})
			var got: bool = on.n == 1 and [1, 2].all(func(n): return on.by[n].took > 0.0 and on.by[n].out > (1.0 if fl == 3 else 0.5) and on.by[n].back > 0 and on.by[n].feet == (fl == 3))
			ok(got and on.under == 0, "%s, flash %d: the others lose %s, are %.1f and %.1f bh farther from the player after 14 ticks%s, back in the fight after %d and %d; ticks under the ground %d (0)" % [p[0], fl, str(_others(on)), on.by[1].out, on.by[2].out, ", off their feet" if fl == 3 else "", on.by[1].back, on.by[2].back, on.under])
			ok(on.world.size() == 2 and on.world == off.world, "... the houses' hp and the dug ground two ticks after it are as with the switch off (%s)" % str(on.world))
	var o: Dictionary = _go(3, 1, [[1.0, 0.0, FODDER, 500.0], [-1.5, 0.0, FODDER, 500.0]], {"open": true})
	ok(o.by[1].took > 0.0 and o.by[1].feet, "one hanging open after a miss is hit as any: it loses %.1f and is off its feet" % o.by[1].took)


## What it never touches: the partner and a beaten body still flying (the ground and houses: _ground).
func _never() -> void:
	var on: Dictionary = _go(3, 1, [[1.0, 0.0, FODDER, 500.0], [-1.5, 0.5, FODDER, 500.0]], {"partner": [-1.2, 0.0], "ticks": 20})
	var off: Dictionary = _go(3, 0, [[1.0, 0.0, FODDER, 500.0], [-1.5, 0.5, FODDER, 500.0]], {"partner": [-1.2, 0.0], "ticks": 20})
	ok(on.n == 1 and on.by[1].took > 0.0 and on.partner == off.partner, "a partner 1.2 bh behind, nearer than the enemy it hits: loses %.1f and moves %.2f bh, as with the switch off (%.1f and %.2f)" % [on.partner[0], on.partner[1], off.partner[0], off.partner[1]])
	var crowd: Array = [[1.0, 0.0, FODDER, 500.0], [-1.5, 0.0, FODDER, 500.0], [-1.0, 1.0, FODDER, 500.0]]
	var g1: Dictionary = _go(3, 1, crowd, {"beaten": true, "ticks": 20})
	var g0: Dictionary = _go(3, 0, crowd, {"beaten": true, "ticks": 20})
	ok(g1.n == 1 and g1.ghost.size() == 3 and g1.ghost == g0.ghost and String(g1.said[1]) == "1", "a beaten one flying within reach: where it is and what it has left 6 ticks on are as with the switch off (%s), and it isn't counted (%s other)" % [str(g1.ghost == g0.ghost), g1.said[1]])
	DirHorde.setPushForce(-1)
	var far: float = float(SimHorde.data().chargeAround.reachBh[2])
	var S := _stage([[1.0, 0.0, FODDER, 500.0], [-1.5, 0.0, FODDER, 1.0]])   # with no juggle a beaten one still goes away from the player, not through them
	S.jugOn = false
	DirChargeAround.setForce(1)
	var A = S.fighters[0]
	for k in [SimHorde.seats, SimHorde.seats + 1]:
		S.fighters[k].hd.phase = 5
		S.fighters[k].hd.t = S.tick + 1000000
	var M = S.fighters[SimHorde.seats + 1]
	DirChargeAround.out(S, A, 3, S.fighters[SimHorde.seats])
	ok(M.hd.phase == 6 and A.face == 1.0 and (M.vx < 0.0 or (M.rush != null)), "with the juggle off, one beaten behind the player (inside %.1f bh) goes away from them: %.0f a second across, and the player still faces the way they did" % [far, M.vx])
	SimCore.dispose(S)
	DirChargeAround.setForce(-1)


# --------------------------------------------------------------------------------------------------------------------------- whole runs

## A pad that only charges B to one flash, at whoever it's turned to, on Medium with the swarm on.
func _run(fl: int, v: int, seed: int, planet: int) -> Dictionary:
	DirChargeAround.setForce(v)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, PLAYS.merged({"aiLevel": "medium", "planet": planet, "planetSize": "big", "waves": 3}, true))
	var A = S.fighters[0]
	var r := {"let": 0, "out": 0, "others": 0, "beat": 0, "ticks": 0, "stuck": 0, "under": 0}
	var t0: int = -1
	var reel := {}
	for t in range(most):
		A.hp = A.maxhp
		A.brink = false
		A.ki = 100.0
		A.power = 100.0
		var M = S.fighters[S.horde.mark[0]]
		if t0 < 0 and A.state == "free" and A.stunTicks == 0 and A.hd.at == 0:
			t0 = t
		var i := SimIntent.new()
		i.mode = 0
		i.sig = t == t0
		i.sigHeld = t0 >= 0 and t - t0 < HOLD[fl]
		if DirBands.dist(A, M) > 3.0 * BH:
			i.mx = SimMathx.jsign(SimWrap.sdx(A.x, M.x))
			i.my = clampf((M.y - A.y) / 400.0, -1.0, 1.0)
		SimCore.step(S, [i, null, null, null, null])
		r.ticks += 1
		if t0 >= 0 and t - t0 >= HOLD[fl] + 2 and A.hd.at == 0:
			t0 = -1
		for e in S.out.fx:
			if e.type != "cue":
				continue
			if String(e.kind) == "horde_charge" and String(e.text) == "release" and (int(e.source) == fl if fl < 2 else int(e.source) >= 2):
				r.let += 1
			elif String(e.kind) == "horde_around":
				r.out += 1
				r.others += int(e.source)
			elif String(e.kind) == "horde_break":
				r.beat += 1
		S.out.fx.clear()
		S.out.feed.clear()
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			reel[k] = int(reel.get(k, 0)) + 1 if not f.out and f.hd.phase == 5 else 0
			r.stuck += 1 if int(reel[k]) == 420 else 0
			r.under += 1 if not f.out and f.hd.phase == 5 and f.y < SimFighter.floorFor(S, f, f.x, f.z) - 1.0 else 0
		if S.horde.over != 0:
			break
	SimCore.dispose(S)
	DirChargeAround.setForce(-1)
	return r


func _runs() -> void:
	var lv: String = DirAI.level
	for fl in [1, 2, 3]:
		var sum: Array = []
		for v in [0, 1]:
			var s := {}
			for p in [7, 4]:
				var r: Dictionary = _run(fl, v, 21 + p, p)
				for k in r:
					s[k] = int(s.get(k, 0)) + int(r[k])
			sum.append(s)
			print("  a pad that lets go at flash %d, the switch %s: %d ticks, %d charges let go, %d came out, %d others hit (%.2f each), %d enemies beaten (%.1f a minute)" % [fl, "on" if v == 1 else "off", s.ticks, s.let, s.out, s.others, float(s.others) / maxf(1.0, s.let), s.beat, float(s.beat) * 3600.0 / maxf(1.0, s.ticks)])
		var on: Dictionary = sum[1]
		ok(on.let >= 5 and sum[0].out == 0 and on.stuck == 0 and on.under == 0 and (on.out == 0 if fl == 1 else (on.out >= 3 and on.out <= on.let)), "flash %d, two whole runs: %d charges, it came out %d times, never more often than let go (off 0); enemies left lying or reeling for 7 s: %d, ticks one was under the ground: %d (0)" % [fl, on.let, on.out, on.stuck, on.under])
	DirAI.level = lv
