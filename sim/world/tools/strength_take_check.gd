extends "res://sim/world/tools/check_base.gd"
# What a building holds against a sent body, and what it takes (World, sim/world/brunt.gd strength, take, holdBody; docs/architecture/projectile-meet.md). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/strength_take_check.gd -- [--negative-control]
# strength   a house 1, a low tower 5, a tall tower 15, each less its marks (repeatMarks 2); the class and the lodge's seconds are the brunt's own; and strength is the very number the ladder goes through at:
#            just under it the ladder holds a body, at it and over it goes through, on a house, a low tower, a tall tower, at the base and the top floors, with the upper-floor share on and off
# take       through: a house collapses and a tower's covered floors are cleared, as the ladder's own hit does on a twin; embed: a crack or a dent, nothing cleared; bounce: a dent in proportion to what was lost;
#            a stop takes nothing; a mark for each impact that took energy (not past repeatMarks, none with it 0); it moves no body and sends no building_hit
# holdBody   stuns for the seconds and holds his depth, with lodgeHold world or body alike
# The negative control calls "through" a bounce: the through rows must fail.

var fails: int = 0
var neg: bool = false


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _match(seed: int = 1) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {}, {"intro": false, "horde": false, "power": true})
	S.out.fx.clear()
	return S


func _find(S: SimState, kind: String):
	var lim: float = float(WorldBrunt.cfg().powerLowTowerMaxH)
	for b in S.buildings:
		if not b.alive or int(b.row) != 1:
			continue
		var house: bool = WorldBrunt.isHouse(b)
		if (kind == "house" and house) or (kind == "low" and not house and b.h < lim and b.floors >= WorldBrunt.FLOORS_MIN) or (kind == "tall" and not house and b.h >= lim):
			return b
	return null


func _sp(E: float) -> float:
	return SimPower.speedUnit * sqrt(E)


func _mid(S: SimState, b, k: float) -> float:
	return WorldStructures.baseY(S, b) + k * WorldBrunt.floorH(b)


func _events(S: SimState, kind: String) -> int:
	var n: int = 0
	for e in S.out.fx:
		if e.type == kind:
			n += 1
	return n


func _word(w: String) -> String:
	return "bounce" if neg and w == "through" else w


func _init() -> void:
	neg = OS.get_cmdline_user_args().has("--negative-control")
	WorldPin.arena()
	var c: Dictionary = WorldBrunt.cfg()
	var was: int = int(c.repeatMarks)
	c.repeatMarks = 2
	var step: float = SimDetMath.pow(SimPower.energyTop, -(SimPower.tierShare / 3.0))
	var S := _match()
	var kinds := {"house": _find(S, "house"), "low": _find(S, "low"), "tall": _find(S, "tall")}
	ok(kinds.house != null and kinds.low != null and kinds.tall != null, "the match has a house, a low tower and a tall tower")

	# --- strength
	var mass := {"house": 1.0, "low": 5.0, "tall": 15.0}
	var bad: int = 0
	for k in kinds:
		var b = kinds[k]
		for n in range(3):
			b.marks = n
			var want: float = mass[k] * (1.0 if n == 0 or S.meetOn else SimDetMath.pow(SimPower.energyTop, -(SimPower.tierShare / 3.0) * float(n)))
			if absf(WorldBrunt.strength(S, b, _mid(S, b, 0.5)) - want) > 1.0e-9:
				bad += 1
		b.marks = 0
	ok(bad == 0, "strength is the mass (a house 1, a low tower 5, a tall tower 15), less its marks; with the meeting on the marks take nothing off (%d of 9 off, meeting %s)" % [bad, "on" if S.meetOn else "off"])
	ok(WorldBrunt.strengthClass(kinds.house) == 0 and WorldBrunt.strengthClass(kinds.low) == 1 and WorldBrunt.strengthClass(kinds.tall) == 2, "the classes are 0, 1 and 2")
	ok(WorldBrunt.lodgeSecs(1.0) == float(c.lodgeSeconds[0]) and WorldBrunt.lodgeSecs(4.0) == float(c.lodgeSeconds[3]) and WorldBrunt.lodgeSecs(1.0, true) == float(c.lodgeSpecialSeconds), "the embed's hold is the lodge's seconds by tier")

	var edge: int = 0
	var rows: int = 0
	for up in [0, 1]:
		WorldBrunt._upper = up
		for k in kinds:
			var b = kinds[k]
			for h in [0.2, 2.5, 0.5 * float(b.floors), float(b.floors) - 1.5]:
				if k == "house" and h != 0.2:
					continue
				var y: float = _mid(S, b, h)
				var s: float = WorldBrunt.strength(S, b, y)
				for f in [0.5, 0.999, 1.0, 1.001, 2.0]:
					if s <= 0.0 and f != 1.0:
						continue
					rows += 1
					var oc: Dictionary = WorldBrunt.outcomeOf(S, b, y, _sp(s * f), 1.0)
					if (s * f >= s) != bool(oc.pass) and absf(s * f - s) > 1.0e-9 * maxf(s, 1.0):
						edge += 1
	WorldBrunt._upper = -1
	ok(edge == 0, "strength is the number the ladder goes through at: under it held, over it through (%d of %d off, upper floors on and off)" % [edge, rows])

	# --- take
	var A := _match()
	var Ab = _find(A, "house")
	var f0 = A.fighters[1]
	var X0: float = f0.x
	var Y0: float = f0.y
	A.out.fx.clear()
	WorldBrunt.take(A, f0, Ab, _mid(A, Ab, 0.2), _word("through"), 1.0)
	ok(not Ab.alive and Ab.hp <= 0.0, "through a house: it collapses")
	ok(f0.x == X0 and f0.y == Y0 and _events(A, "building_hit") == 0 and _events(A, "lodge") == 0, "take moves no body and sends no building_hit or lodge")
	ok(f0.splashed.has(WorldBrunt.MARK_HOUSE), "a house gone through is on the flight's list")

	var T1 := _match()
	var T2 := _match()
	var t1 = _find(T1, "tall")
	var t2 = _find(T2, "tall")
	var y1: float = _mid(T1, t1, 0.3 * float(t1.floors))
	var s1: float = WorldBrunt.strength(T1, t1, y1)
	WorldBrunt.take(T1, T1.fighters[1], t1, y1, _word("through"), s1)
	var oc2: Dictionary = WorldBrunt.outcomeOf(T2, t2, y1, _sp(s1 * 4.0), 1.0)
	WorldBrunt.applyFloors(T2, t2, oc2, T2.fighters[0], 0.0, T2.fighters[1].x, T2.fighters[1], y1)
	# with the meeting on, a building that has taken its whole mass comes down whatever floors went (brunt.gd's fall rule), and a pass costs the
	# tower's strength, which is its whole mass while upperMass is 0; the floors struck are still the ladder's
	var falls: bool = T1.meetOn and t1.taken + s1 >= WorldBrunt.massOf(t1) - 1.0e-9
	var same: bool = t1.fmask == t2.fmask and (not t1.alive if falls else t1.hp == t2.hp and t1.alive == t2.alive)
	ok(same and t1.fmask != (1 << t1.floors) - 1, "through a tower: the covered floors go as the ladder's own hit does on a twin, and with the meeting on a tower whose whole mass is taken then falls (mask %d against %d, standing %s against %s, should fall %s)" % [t1.fmask, t2.fmask, t1.alive, t2.alive, falls])

	var E1 := _match()
	var e1 = _find(E1, "tall")
	var ye: float = _mid(E1, e1, 0.3 * float(e1.floors))
	var se: float = WorldBrunt.strength(E1, e1, ye)
	var full: int = e1.fmask
	WorldBrunt.take(E1, E1.fighters[1], e1, ye, "embed", 0.7 * se)
	var dmg_e: float = 0.0
	for v in e1.fdmg:
		dmg_e += v
	ok(e1.fmask == full and e1.alive and dmg_e > 0.0, "an embed cracks or dents the tower and clears nothing (damage %.2f)" % dmg_e)

	var B1 := _match()
	var B2 := _match()
	var b1 = _find(B1, "tall")
	var b2 = _find(B2, "tall")
	var yb: float = _mid(B1, b1, 0.3 * float(b1.floors))
	var sb: float = WorldBrunt.strength(B1, b1, yb)
	WorldBrunt.take(B1, B1.fighters[1], b1, yb, "bounce", 0.1 * sb)
	WorldBrunt.take(B2, B2.fighters[1], b2, yb, "bounce", 0.2 * sb)
	var d1: float = 0.0
	var d2: float = 0.0
	for v in b1.fdmg:
		d1 += v
	for v in b2.fdmg:
		d2 += v
	ok(b1.fmask == full and d1 > 0.0 and absf(d2 - 2.0 * d1) < 1.0e-4 * d2, "a bounce dents in proportion to the energy lost (%.3f for 0.1, %.3f for 0.2)" % [d1, d2])

	var M := _match()
	var mb = _find(M, "low")
	var ym: float = _mid(M, mb, 0.5)
	var m0: int = mb.marks
	WorldBrunt.take(M, M.fighters[1], mb, ym, "bounce", 0.05)
	WorldBrunt.take(M, M.fighters[1], mb, ym, "stop", 0.0)
	var m1: int = mb.marks
	WorldBrunt.take(M, M.fighters[1], mb, ym, "bounce", 0.05)
	WorldBrunt.take(M, M.fighters[1], mb, ym, "bounce", 0.05)
	ok(m1 == m0 + 1 and mb.marks >= m0 + 3, "each impact that took energy adds a mark, a stop none (%d, %d, %d)" % [m0, m1, mb.marks])
	c.repeatMarks = 0
	var M0 := _match()
	var mb0 = _find(M0, "low")
	WorldBrunt.take(M0, M0.fighters[1], mb0, _mid(M0, mb0, 0.5), "bounce", 0.05)
	ok(mb0.marks == 0, "with repeatMarks 0 no mark is kept")
	c.repeatMarks = 2

	# the strength falls with the marks: a tower that stood a body falls to repeats
	var R := _match()
	var rb = _find(R, "low")
	var n_hits: int = 0
	var yr: float = _mid(R, rb, 0.3 * float(rb.floors))
	for i in range(40):
		if not rb.alive:
			break
		WorldBrunt.take(R, R.fighters[1], rb, yr, "embed", 0.7 * WorldBrunt.strength(R, rb, yr))
		n_hits += 1
	print("      a low tower hit by embeds of 0.7 of its strength: %s after %d hits (floors standing %d of %d)" % ["gone" if not rb.alive else "still stands", n_hits, WorldBrunt.standingCount(rb) if rb.alive else 0, rb.floors])

	# --- holdBody
	var H := _match()
	var hf = H.fighters[1]
	var lh: String = str(c.lodgeHold)
	var holds: bool = true
	for w in ["world", "body"]:
		c.lodgeHold = w
		hf.stunTicks = 0
		hf.wallZ = 0
		WorldBrunt.holdBody(H, hf, 0.5)
		holds = holds and hf.stunTicks >= 30 and hf.wallZ == 30
	c.lodgeHold = lh
	ok(holds, "holdBody stuns for the seconds and holds his depth, with lodgeHold world or body")

	c.repeatMarks = was
	print("STRENGTH TAKE: %d check(s) failed%s" % [fails, " (negative control)" if neg else ""])
	end_check()
