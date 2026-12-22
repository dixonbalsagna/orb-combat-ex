extends "res://sim/world/tools/check_base.gd"
# A launched flight meets any building on its path through the projectile meeting (World's brunt: WorldBrunt.checkHit, _checkMeet, take, holdBody and the fall rule by what a building has taken;
# docs/architecture/projectile-meet.md, Game Design's rulings-2026-12-19.md section 2). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/meet_flight_check.gd -- [--negative-control]
# Bodies are staged a short way from a face with a set speed (no aim: B2 lifted), then stepped (SimFighter.stepLaunched):
#   through   a house is gone through at the speed the rest carries (sqrt(1 - s / E)), once, and the next building on the path is met after it (the run counts on)
#   embed     a low tower, energy from half its strength up to it and 1,500 or more into the face: held at the face (stunned, depth held, nothing frozen), the tower dented and not felled; then he falls
#   bounce    a tall tower, below an embed: back off the face at the rebound; the tower dented; a stop under the floor; a glance at a shallow angle
#   taken     embeds fell a low tower (two or three), a body through the base of a tall tower fells it and one through its upper floors leaves it standing holed
#   strength  the marks do not weaken it with the meeting on; meet off: nothing is met that is not aimed at
# --negative-control makes every building unbreakable (SimMeet.blind): the through, embed and fall rows must fail.

var fails: int = 0
var neg: bool = false


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _match(meet: bool = true) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {}, {"intro": false, "horde": false, "power": true, "meet": meet})
	S.out.fx.clear()
	return S


## A standing building of a kind in the front row (it stands behind the fighters' line: the body is staged at its depth): "house", "low" (a tower under powerLowTowerMaxH) or "tall"; skip: how many of them to pass.
func _find(S: SimState, kind: String, skip: int = 0):
	var lim: float = float(WorldBrunt.cfg().powerLowTowerMaxH)
	for b in S.buildings:
		if not b.alive or int(b.row) != 1:
			continue
		var house: bool = WorldBrunt.isHouse(b)
		if (kind == "house" and house) or (kind == "low" and not house and b.h < lim and b.floors >= WorldBrunt.FLOORS_MIN) or (kind == "tall" and not house and b.h >= lim):
			if skip == 0:
				return b
			skip -= 1
	return null


## Stages the sent body (fighter 0) a short way before building b's west face, moving east at vx (and vy), at height k floors up, and steps it until it meets something, ends, or 120 ticks pass. Returns the building_hit events.
func _fly(S: SimState, b, vx: float, vy: float = 0.0, k: float = 0.5, ticks: int = 120, keep: bool = false) -> Array:
	var f = S.fighters[0]
	f.hp = 1.0e9
	if not keep:
		f.state = "launched"
		f.launchT = 1.0
		f.launchPower = 1.0
		f.launchBy = S.fighters[1]
		f.aimB = -1
		f.stunTicks = 0
		f.wallZ = 0
		f.splashed = PackedInt32Array()
		f.flightHits = 0
		f.x = SimWrap.wrap(b.x - 0.5 * b.w - 40.0)
		f.z = b.z
		f.y = WorldStructures.baseY(S, b) + k * float(b.h)
		f.vx = vx
		f.vy = vy
	var ev: Array = []
	var n: int = 0
	while f.state == "launched" and n < ticks:
		S.dirS.stop = 0.0
		SimFighter.stepLaunched(S, f, SimConst.DT)
		for e in S.out.fx:
			if e.type == "building_hit":
				ev.append(e)
		S.out.fx.clear()
		n += 1
		if (not ev.is_empty()) and String(ev[ev.size() - 1].text) != "through" and not keep:
			break
	return ev


func _init() -> void:
	neg = OS.get_cmdline_user_args().has("--negative-control")
	WorldPin.arena()
	SimMeet.blind = 1 if neg else 0
	var c: Dictionary = WorldBrunt.cfg()
	var u: float = SimPower.speedUnit

	# --- through a house, then the next building on the path
	var S := _match()
	var h1 = _find(S, "house", 0)
	ok(S.meetOn and h1 != null, "the match has the projectile meeting on, and a house to fly at")
	var sp: float = 3000.0
	var ev: Array = _fly(S, h1, sp)
	var f = S.fighters[0]
	var Ein: float = 0.0
	if not ev.is_empty():
		Ein = (float(ev[0].spd) / u) * (float(ev[0].spd) / u)
	var want: float = float(ev[0].spd) * sqrt(1.0 - 1.0 / Ein) if not ev.is_empty() else 0.0
	ok(ev.size() >= 1 and ev[0].text == "through" and int(ev[0].b) == h1.idx and not h1.alive, "an unaimed flight meets a house and goes through it (B2): %s" % str(ev.map(func(e): return e.text)))
	ok(not ev.is_empty() and absf(float(ev[0].spdOut) - want) < 0.5 and float(ev[0].spdOut) < float(ev[0].spd), "he flies on at the speed the rest carries (%.2f of %.2f in, want %.2f; the house takes 1 of %.1f)" % [float(ev[0].spdOut) if not ev.is_empty() else 0.0, float(ev[0].spd) if not ev.is_empty() else 0.0, want, Ein])
	ok(f.splashed.has(WorldBrunt.MARK_PASS - h1.idx) and ev.filter(func(e): return int(e.b) == h1.idx).size() == 1, "a building gone through is met once")
	# a second house along the same line: two on one path
	var S2 := _match()
	var a2 = _find(S2, "house", 0)
	var next = null
	var best: float = 1.0e30
	for b in S2.buildings:
		if b != a2 and b.alive and WorldBrunt.isHouse(b) and int(b.row) == 1 and absf(b.z - a2.z) < 40.0:
			var gap: float = SimWrap.sdx(a2.x, b.x)
			if gap > 0.5 * (a2.w + b.w) and gap < best:
				best = gap
				next = b
	if next != null:
		var ev2: Array = _fly(S2, a2, 4200.0, 0.0, 0.3, 200)
		var seen: Array = ev2.map(func(e): return int(e.b))
		ok(seen.has(a2.idx) and seen.has(next.idx) and ev2.size() >= 2 and int(ev2[1].n) == 2, "the next building on the path is met after it, and the run of throughs counts (%s)" % str(ev2.map(func(e): return [int(e.b), int(e.n)])))
	else:
		print("  --   no second house on a house's line here: the second-building row is skipped")

	# --- an embed in a low tower
	var S3 := _match()
	var lo = _find(S3, "low", 0)
	var yk: float = 0.35
	var spE: float = 1800.0
	var f3 = S3.fighters[0]
	var strength_lo: float = WorldBrunt.strength(S3, lo, WorldStructures.baseY(S3, lo) + yk * float(lo.h))
	var EE: float = (spE / u) * (spE / u)
	var ev3: Array = _fly(S3, lo, spE, 0.0, yk)
	ok(not ev3.is_empty() and ev3[0].text == "embed" and lo.alive and lo.taken > 0.0 and absf(lo.taken - EE) < 0.2, "a low tower (strength %.1f) takes a body of energy %.2f and its speed 1,800 into the face as an embed: it takes what the body lost (taken %.2f)" % [strength_lo, EE, lo.taken])
	ok(f3.vx == 0.0 and f3.stunTicks > 0 and f3.wallZ > 0, "he is held at the face: no speed, stunned (%d ticks), his depth held (%d)" % [f3.stunTicks, f3.wallZ])
	var held_x: float = f3.x
	var held_y: float = f3.y
	for i in range(10):
		SimFighter.stepLaunched(S3, f3, SimConst.DT)
		SimWounds.step(S3, f3)   # (the stun and the depth hold count down here, once a tick, as a match does)
	ok(absf(f3.x - held_x) < 0.01 and absf(f3.y - held_y) < 6.0, "and he stays there for the hold (moved %.2f across, %.2f down in ten ticks)" % [absf(f3.x - held_x), held_y - f3.y])
	var left: int = 0
	while f3.state == "launched" and left < 600:
		SimFighter.stepLaunched(S3, f3, SimConst.DT)
		SimWounds.step(S3, f3)
		left += 1
	ok(f3.state != "launched" and f3.wallZ == 0 and f3.y <= WorldStructures.baseY(S3, lo) + 1.0 + float(lo.h) and left < 600, "then he falls and lands (after %d more ticks)" % left)

	# --- a bounce off a tall tower, a stop, a glance
	var S4 := _match()
	var ta = _find(S4, "tall", 0)
	var f4 = S4.fighters[0]
	var spB: float = 1300.0
	var ev4: Array = _fly(S4, ta, spB, 0.0, 0.3)
	var rebound: float = SimMeet.byKind("rebound", f4, 0.4)
	ok(not ev4.is_empty() and ev4[0].text == "bounce" and f4.vx < 0.0 and absf(f4.vx + spB * rebound) < spB * 0.04, "a tall tower bounces a fast body back at the rebound (%.0f out, %.0f in x 0.4 = %.0f)" % [f4.vx, spB, spB * rebound])
	ok(ta.alive and ta.taken > 0.0 and ta.taken < 15.0, "the tower is dented, not felled (taken %.2f of 15)" % ta.taken)
	var S5 := _match()
	var tb = _find(S5, "tall", 0)
	var ev5: Array = _fly(S5, tb, 700.0, 0.0, 0.3)
	ok(not ev5.is_empty() and ev5[0].text == "stop" and absf(S5.fighters[0].vx) < 1.0, "under the floor he stops at the face (%s, %.1f)" % [str(ev5.map(func(e): return e.text)), S5.fighters[0].vx])
	var S6 := _match()
	var tc = _find(S6, "tall", 0)
	var ev6: Array = _fly(S6, tc, 900.0, 1400.0, 0.2)
	ok(not ev6.is_empty() and ev6[0].text == "glance", "a shallow hit glances off (%s)" % str(ev6.map(func(e): return e.text)))

	# --- what a building has taken: embeds fell a low tower; through the base fells a tall one, through the top leaves it holed
	var S7 := _match()
	var lw = _find(S7, "low", 0)
	var embeds: int = 0
	var f7 = S7.fighters[0]
	for i in range(8):
		if not lw.alive:
			break
		var s_here: float = WorldBrunt.strength(S7, lw, WorldStructures.baseY(S7, lw) + 0.35 * float(lw.h)) - lw.taken
		var spx: float = u * sqrt(maxf(0.75 * maxf(s_here, 0.01), 0.0))   # 0.75 of what is left
		spx = maxf(spx, 1600.0)   # (an embed needs 1,500 into the face)
		var evx: Array = _fly(S7, lw, spx, 0.0, 0.35)
		if not evx.is_empty() and evx[0].text in ["embed", "through"]:
			embeds += 1
		f7.state = "free"
	print("      a low tower met by embeds of 0.75 of what it has left: down after %d hits (taken %.2f of 5)" % [embeds, lw.taken])
	ok(not lw.alive and embeds >= 2 and embeds <= 4, "two to four hits fell a low tower (%d), by the mass it has taken (%.2f)" % [embeds, lw.taken])
	var S8 := _match()
	var tt = _find(S8, "tall", 0)
	WorldBrunt._upper = 1
	var ybase: float = WorldStructures.baseY(S8, tt) + 0.5 * WorldBrunt.floorH(tt)
	var s_base: float = WorldBrunt.strength(S8, tt, ybase)
	var ev8: Array = _fly(S8, tt, u * sqrt(2.0 * s_base) , 0.0, 0.5 / float(tt.floors))
	ok(not ev8.is_empty() and ev8[0].text == "through" and not tt.alive, "a body through the base of a tall tower brings it down (strength %.1f, taken %.2f of 15)" % [s_base, tt.taken])
	var S9 := _match()
	var tu = _find(S9, "tall", 0)
	var ytop: float = WorldStructures.baseY(S9, tu) + (float(tu.floors) - 1.5) * WorldBrunt.floorH(tu)
	var s_top: float = WorldBrunt.strength(S9, tu, ytop)
	var ev9: Array = _fly(S9, tu, u * sqrt(2.0 * maxf(s_top, 1.0)), 0.0, (float(tu.floors) - 1.5) / float(tu.floors))
	ok(not ev9.is_empty() and ev9[0].text == "through" and tu.alive and tu.taken > 0.0 and tu.taken < 15.0, "a body through its upper floors leaves it standing holed (strength there %.1f, taken %.2f of 15)" % [s_top, tu.taken])
	WorldBrunt._upper = -1

	# --- strength leaves out the marks with the meeting on; meet off, only the aimed building is met
	var Sa := _match(true)
	var Sb := _match(false)
	var cm = _find(Sa, "low", 0)
	var cn = _find(Sb, "low", 0)
	var was: int = int(c.repeatMarks)
	c.repeatMarks = 2
	cm.marks = 2
	cn.marks = 2
	var ya: float = WorldStructures.baseY(Sa, cm) + 0.35 * float(cm.h)
	var yb: float = WorldStructures.baseY(Sb, cn) + 0.35 * float(cn.h)
	ok(WorldBrunt.strength(Sa, cm, ya) == WorldBrunt.massOf(cm) and WorldBrunt.strength(Sb, cn, yb) < WorldBrunt.massOf(cn), "with the meeting on the marks do not weaken a tower (%.2f); off they do (%.2f)" % [WorldBrunt.strength(Sa, cm, ya), WorldBrunt.strength(Sb, cn, yb)])
	c.repeatMarks = was
	var Sc := _match(false)
	var hc = _find(Sc, "house", 0)
	var evc: Array = _fly(Sc, hc, 3000.0)
	ok(evc.is_empty() and hc.alive, "meet off: a flight at nothing aimed meets nothing, as before")

	SimMeet.blind = 0
	print("MEET FLIGHT: %d check(s) failed%s" % [fails, " (negative control)" if neg else ""])
	end_check()
