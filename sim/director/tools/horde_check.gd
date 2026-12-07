extends SceneTree
## The horde (docs/ep/proposals/horde-trial-design.md section 8.1; Encounter's trial check, ported by Simulation 2026-12-06): godot --headless --path . --script res://sim/director/tools/horde_check.gd
## T1: the switch off leaves a match as it was; on, five slots, the seats and the places, away bodies parked and inert, two runs one hash.
## T6: a heavy's fall is sent by the launch planner, through a building in the blow's cone, with keyed draws.
## T7: no rush homes on a body that has gone (felled, away, or a seat let go), and a lunge winding up at a body that falls never flies.
## T8: a lunge is paced by distance at the lunge's speed, and stops once its body is beyond the lunge's reach.
## T9: X pressed from 58 to 250 units: the seat moves on every tick up to the blow's, evenly, and arrives at contact.
## T10: the stick's beam is refused with one cue on its tick.
## T11: late in a run (the clock moved on), X still lands on its tick.
## T12: a seat coming back is never inside the ground.

var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


func _horde(seed: int = 5, two: bool = false, more: Dictionary = {}) -> SimState:
	var S := SimCore.createSim()
	var su: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}
	su.merge(more, true)
	SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	return S


## A scripted pad: moves, taps light, sometimes heavy, sometimes dodges; the same every run.
func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mx = 1.0 if (t / 90) % 2 == 0 else -1.0
	i.light = t % 17 == 0
	i.heavy = t % 61 == 0
	i.dodge = t % 97 == 0
	return i


func _run(S: SimState, ticks: int, every: int = 60) -> Array:
	var hs: Array = []
	for t in range(ticks):
		SimCore.step(S, [_pad(t), null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		if t % every == every - 1:
			hs.append(SimHash.stateHash(S).gameplay)
	return hs


func _t1() -> void:
	print("-- T1: the state, the slots, the hash")
	ok(SimHorde.errors().is_empty(), "the data loads with no error %s" % str(SimHorde.errors()))
	ok(not SimHorde.enabled(), "the data's switch is off")
	# the switch off: a match as it was
	var S0 := SimCore.createSim()
	SimCore.newMatch(S0, 5, {"p1": false, "p2": true}, {"intro": false, "planet": 7, "touch": 2, "planetGen": 3})
	ok(not S0.hordeOn and S0.horde == null and S0.fighters.size() == 2 and S0.fighters[0].hd == null, "switch off: no horde state, two fighters")
	var dOff: String = SimReplay.dataHash({})
	var dOn: String = SimReplay.dataHash({"horde": true})
	ok(dOff != dOn, "the file is in a replay's data hash only with the horde on")
	# the switch on
	var S := _horde()
	ok(S.hordeOn and S.horde != null and S.fighters.size() == 5, "switch on: the run and five slots (%d)" % S.fighters.size())
	var a = S.fighters[0]
	var seat2 = S.fighters[1]
	ok(a.hd.kind == 0 and a.hd.phase == 2 and not a.out and a.hd.was == 1, "seat 0, a pad: in the fight")
	ok(seat2.hd.kind == 0 and seat2.out, "seat 1, nobody on it: away")
	var parked: bool = true
	for k in range(2, 5):
		var f = S.fighters[k]
		parked = parked and f.hd.kind == 1 and f.out and f.ai != null and absf(f.y - SimHorde.parkBh * SimHorde.BH_UNITS) < 1e-6
	ok(parked and seat2.y == SimHorde.parkBh * SimHorde.BH_UNITS, "every place, and the empty seat, parked %d up" % int(SimHorde.parkBh * SimHorde.BH_UNITS))
	ok(S.horde.mark[0] == 2 and S.horde.mark[2] == 0 and S.horde.lane.size() == 6, "marks and lanes laid")
	ok(not SimCore.ended(S), "not ended at the start")
	var pw: Array = []
	for f in S.fighters:
		pw.append(f.power)
	var h0: Array = _run(S, 900)
	var e = S.fighters[1]
	var still: bool = e.out and e.y == SimHorde.parkBh * SimHorde.BH_UNITS and e.vx == 0.0 and e.power == pw[1]
	ok(still, "the empty seat stays parked, unstepped, through 900 ticks")
	var S2 := _horde()
	var h1: Array = _run(S2, 900)
	ok(h0 == h1, "two runs give one hash (15 readings)")
	var S3 := _horde(6)
	var h2: Array = _run(S3, 120)
	ok(h2[0] != h0[0], "another seed, another hash")
	var hp0: float = e.hp
	SimDamage.hit(S, null, a, e, 50.0, {"kind": "light", "weight": "light", "region": "core"})
	ok(e.hp == hp0, "an away body takes no hit")


## Fields of a against b, walking script variables, into objects two deep; the names in skip are left out.
func _diff(a, b, path: String, skip: Array, depth: int, out: Array) -> void:
	for p in a.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or skip.has(p.name):
			continue
		var va = a.get(p.name)
		var vb = b.get(p.name)
		if typeof(va) == TYPE_OBJECT and va != null and typeof(vb) == TYPE_OBJECT and vb != null:
			if depth > 0 and va.get_script() == vb.get_script():
				_diff(va, vb, path + p.name + ".", [], depth - 1, out)
			continue
		if typeof(va) != typeof(vb) or va != vb:
			out.append("%s%s: %s vs %s" % [path, p.name, str(va).left(40), str(vb).left(40)])


## A scripted run: every place in the fight falls `after` ticks after it came in. Returns the readings.
func _scripted(S: SimState, after: int, ticks: int, ref = null, idle: bool = false) -> Dictionary:
	var r := {"maxIn": 0, "size5": true, "refills": 0, "diffs": [], "awayHit": 0, "awayPower": 0, "packTier": 0, "hs": [], "endT": -1, "waves": 0}
	var since: Array = [0, 0, 0, 0, 0]
	var pw: Array = []
	for f in S.fighters:
		pw.append(f.power)
	var skip: Array = ["x", "y", "z", "vx", "vy", "face", "keys", "hd", "out", "ai", "input"]
	for t in range(ticks):
		var outs: Array = []
		for f in S.fighters:
			outs.append(f.out)
		if idle:   # (the backstop row: a pad that never presses, kept on its feet, so only the cap can end the run)
			S.fighters[0].hp = S.fighters[0].maxhp
			S.fighters[0].brink = false
		SimCore.step(S, [null if idle else _pad(t), null, null, null, null])
		for e in S.out.fx:
			if e.type == "damage" and int(e.victim) >= 0 and int(e.victim) < 5 and outs[int(e.victim)]:
				r.awayHit += 1
			if e.type == "cue" and e.kind == "horde_wave":
				r.waves += 1
		S.out.fx.clear()
		S.out.feed.clear()
		var n: int = 0
		for k in range(5):
			var f = S.fighters[k]
			if outs[k] and f.out and f.power != pw[k]:
				r.awayPower += 1
			if k >= 2 and not f.out and f.power > 0.0:
				r.packTier += 1
			pw[k] = f.power
			if k < 2:
				continue
			if not f.out:
				n += 1
				if outs[k]:   # came in this tick: compare with a new match's body of that fighter
					r.refills += 1
					if ref != null and r.diffs.size() < 12:
						SimHorde.fresh(S, k, String(SimHorde.packCfg(f.hd.kind).fighter), f.x, f.y)   # (again, in place: compared at once, before any of the sim's tick has run on it)
						var d: Array = []
						_diff(f, ref, "", skip, 2, d)
						if not d.is_empty():
							r.diffs.append("refill %d: %s" % [r.refills, ", ".join(d.slice(0, 6))])
					since[k] = 0
				else:
					since[k] += 1
					if since[k] >= after and f.hd.phase != 6:
						DirHorde.fell(S, k, 1)
		r.maxIn = maxi(r.maxIn, n)
		r.size5 = r.size5 and S.fighters.size() == 5
		if t % 300 == 299:
			r.hs.append(SimHash.stateHash(S).gameplay)
		if SimCore.ended(S):
			r.endT = t
			break
	return r


func _t2() -> void:
	print("-- T2: falls, refills, the waves, the end")
	var R0 := _horde()
	var ref = R0.fighters[2]   # a new match's fodder: the same fighter as every refill in the trial
	var S := _horde()
	var r: Dictionary = _scripted(S, 30, 20000, ref)
	ok(r.refills >= 200, "200 refills or more (%d)" % r.refills)
	if not r.diffs.is_empty():
		for d in r.diffs:
			print("  " + d)
	ok(r.diffs.is_empty(), "reading 3: a body made fresh equals a new match's body (position, keys, horde state aside)")
	ok(r.maxIn <= 3 and r.size5, "reading 4: never more than 3 places in (%d), the list always 5" % r.maxIn)
	ok(r.awayHit == 0 and r.awayPower == 0, "reading 20: no hit on an away body (%d), no power gained by one (%d)" % [r.awayHit, r.awayPower])
	ok(r.packTier == 0, "reading 20: a pack body's power stays at nothing (%d ticks above)" % r.packTier)
	ok(r.waves == 8 and r.endT > 0 and S.horde.over == 1, "eight waves, then the run ends cleared (waves %d, over %d at tick %d)" % [r.waves, S.horde.over, r.endT])
	ok(S.horde.felled == 621 and S.horde.sent == 621, "621 bodies sent and felled alone (%d, %d)" % [S.horde.sent, S.horde.felled])
	ok(SimCore.ended(S), "the match has ended")
	var S1 := _horde()
	var r1: Dictionary = _scripted(S1, 30, 20000)
	var S2 := _horde()
	var r2: Dictionary = _scripted(S2, 30, 20000)
	ok(r2.hs == r1.hs and r2.endT == r1.endT and r1.hs.size() > 20, "reading 2: two scripted runs, one hash through %d refills (%d readings)" % [r1.refills, r1.hs.size()])
	# two seats in: the counts x 1.5
	var S3 := _horde(5, true)
	var r3: Dictionary = _scripted(S3, 30, 30000)
	var want: int = 0
	for row in SimHorde.data().waves:
		for kk in ["fodder", "bruiser", "speedster"]:
			want += int(floor(float(row[kk]) * float(SimHorde.data().two.countMul) + 0.5))
	ok(S3.horde.sent == want and S3.horde.over == 1, "two seats: %d bodies (each wave's count x the data's two.countMul, rounded) (%d, over %d)" % [want, S3.horde.sent, S3.horde.over])
	# the backstop: nothing falls
	var S4 := _horde()
	var r4: Dictionary = _scripted(S4, 1 << 30, DirHorde.capTicks() + 10, null, true)
	ok(S4.horde.over == 3 and r4.endT >= DirHorde.capTicks() - 30, "nothing falls: the backstop ends the run at 12:00 (over %d at tick %d)" % [S4.horde.over, r4.endT])


## The build Orb plays: the energy model, the dash, the slip and the kick on by setup, flat-out flight at 3,500 (section 8.1).
const PLAYS: Dictionary = {"power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}


## The nearest pack body in the fight to slot s, or null.
func _near(S: SimState, s: int):
	var a = S.fighters[s]
	var best = null
	var bd: float = INF
	for k in range(2, 5):
		var M = S.fighters[k]
		if M.out or M.hd.phase == 6:
			continue
		var d: float = DirBands.dist(a, M)
		if d < bd:
			bd = d
			best = M
	return best


## A scripted hunter: flies at the nearest pack body and taps X four times a second inside the lunge's reach; weights by `mix` ("x", "xy", "xyb").
func _hunter(S: SimState, s: int, t: int, mix: String = "x") -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[s]
	var M = _near(S, s)
	if M == null:
		return i
	var d: float = DirBands.dist(a, M)
	var dx: float = SimWrap.sdx(a.x, M.x)
	if d > DirHorde.lungeReach(S) * 0.7:
		i.mx = 1.0 if dx > 0.0 else -1.0
		i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = absf(dx) > 1500.0
	if d <= DirHorde.lungeReach(S) and t % 15 == 0:
		var n: int = (t / 15) % 6
		if mix == "xyb" and n == 5:
			i.sig = true
		elif mix != "x" and n % 3 == 2:
			i.heavy = true
		else:
			i.light = true
	return i


## A pad that presses everything in turn: X, Y, B, A, RB with X and Y, the right stick with and without RB, a hold's edge, the guard, the dodge, the charge.
func _everything(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mx = 1.0 if (t / 120) % 2 == 0 else -1.0
	match t % 26:
		0: i.light = true
		2: i.heavy = true
		4: i.sig = true
		6: i.context = true
		8:
			i.mode = 1
			i.light = true
		10:
			i.mode = 1
			i.heavy = true
		12:
			i.rsStart = true
			i.rsHeld = true
			i.rsDir = 1
		13:
			i.rsRelease = true
			i.rsDir = 1
		15:
			i.rsStart = true
			i.rsHeld = true
			i.rsMask = 2
			i.rsDir = 1
		16:
			i.rsHeld = true
			i.rsMask = 2
			i.rsDir = 1
		17:
			i.rsRelease = true
			i.rsMask = 2
			i.rsDir = 1
		19:
			i.lightHeld = true
			i.upgrade = 1
		21:
			i.guard = true
			i.guardPress = true
		23: i.dodge = true
		25: i.charge = true
	return i


## Readings 14 and 19 over a run: hits on one's own side, exchanges, locked seats, late refusals; and the blows' cues.
func _watch(S: SimState, ticks: int, pad: Callable, two: bool = false) -> Dictionary:
	var r := {"own": 0, "packPack": 0, "ex": 0, "locked": 0, "late": 0, "start": 0, "whiff": 0, "air": 0, "felled0": S.horde.felled, "wave1T": -1, "refused": {}, "seatHits": 0, "self": 0}
	for t in range(ticks):
		var ins: Array = [pad.call(S, 0, t), pad.call(S, 1, t) if two else null, null, null, null]
		SimCore.step(S, ins)
		for e in S.out.fx:
			if e.type == "damage" and int(e.attacker) >= 0 and int(e.victim) >= 0:
				var sa: int = SimHorde.side(S, int(e.attacker))
				var sv: int = SimHorde.side(S, int(e.victim))
				if int(e.attacker) == int(e.victim):
					r.self += 1   # (a fighter's own blast coming back on him, as one-on-one: not a hit on his side)
				elif sa == 0 and sv == 0:
					r.own += 1
					if r.own <= 4:
						print("  own-side hit: tick %d, %d on %d, kind %s, amount %.1f" % [t, int(e.attacker), int(e.victim), String(e.kind), float(e.amount)])
				elif sa == 1 and sv == 1:
					r.packPack += 1
				if sa == 0 and sv == 1:
					r.seatHits += 1
			elif e.type == "cue":
				if e.kind == "horde_blow":
					if e.text == "start":
						r.start += 1
					elif e.text == "whiff":
						r.whiff += 1
					elif e.text == "air":
						r.air += 1
				elif e.kind == "stick_refused" and e.source == "late":
					r.late += 1
				elif e.kind == "press_refused" or e.kind == "stick_refused":
					r.refused[e.source] = int(r.refused.get(e.source, 0)) + 1   # (the stick's refusals are said as stick_refused, the buttons' as press_refused)
				elif e.kind == "horde_rest" and r.wave1T < 0:
					r.wave1T = t
		S.out.fx.clear()
		S.out.feed.clear()
		if S.dirS.ex != null:
			r.ex += 1
		for s in range(2):
			if S.fighters[s].state == "locked":
				r.locked += 1
		if r.wave1T >= 0 and ticks > 100000:
			break
	return r


func _t3() -> void:
	print("-- T3: the mark, the player's pack blows, no exchange, the side rule")
	var S := _horde(5, false, PLAYS)
	ok(S.powerOn and S.dashOn and S.kickOn and SimDirStick_on(), "the build Orb plays: the model, the dash, the kick, the right stick on")
	var r: Dictionary = _watch(S, 12000, func(S_, s, t): return _hunter(S_, s, t, "x"))
	print("  X only: blows %d, whiffs %d, at the air %d, felled %d, wave 1 cleared at tick %d" % [r.start, r.whiff, r.air, S.horde.felled, r.wave1T])
	ok(r.wave1T > 0, "a scripted pad clears wave 1 with X (cleared at tick %d)" % r.wave1T)
	ok(r.own == 0 and r.packPack == 0, "reading 14: no hit on one's own side (seat on seat %d, pack on pack %d)" % [r.own, r.packPack])
	ok(r.ex == 0 and r.locked == 0, "reading 19: no exchange (%d ticks), no seat locked (%d ticks)" % [r.ex, r.locked])
	var S2 := _horde(7, false, PLAYS)
	var r2: Dictionary = _watch(S2, 12000, func(S_, s, t): return _hunter(S_, s, t, "xyb"))
	print("  X, Y and B: blows %d, whiffs %d, felled %d, wave %d" % [r2.start, r2.whiff, S2.horde.felled, S2.horde.wave])
	ok(r2.wave1T > 0, "a pad with all three weights clears wave 1 (tick %d)" % r2.wave1T)
	var S3 := _horde(9, true, PLAYS)
	var r3: Dictionary = _watch(S3, 9000, func(S_, s, t): return _everything(t + s * 7), true)
	print("  every button, two pads: refusals %s; blows %d, at the air %d" % [str(r3.refused), r3.start, r3.air])
	ok(r3.ex == 0 and r3.locked == 0 and r3.late == 0, "reading 19, every button and two pads: no exchange (%d), no seat locked (%d), no late refusal (%d)" % [r3.ex, r3.locked, r3.late])
	ok(int(r3.refused.get("horde_sig", 0)) > 0 and int(r3.refused.get("horde_grab", 0)) > 0, "the beam and the grab are refused, said (horde_sig %d, horde_grab %d)" % [int(r3.refused.get("horde_sig", 0)), int(r3.refused.get("horde_grab", 0))])
	ok(r3.own == 0 and r3.packPack == 0, "reading 14 with two pads: no hit on one's own side (seat on seat %d, pack on pack %d; a fighter's own blast on himself %d, as one-on-one)" % [r3.own, r3.packPack, r3.self])


func SimDirStick_on() -> bool:
	return DirStick.on()


## Steps a recorded match: seat 0's hunter, seat 1's pad (a hunter too, once it is in), the pack its own.
func _recStep(rec: SimReplay, t: int) -> void:
	var S: SimState = rec.S
	rec.step([_hunter(S, 0, t, "x"), _hunter(S, 1, t + 7, "x") if S.fighters[1].ai == null else null, null, null, null])
	S.out.fx.clear()
	S.out.feed.clear()


func _t5() -> void:
	print("-- T5: going down and getting up; the second seat joining, leaving and coming back")
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S := SimCore.createSim()
	var rec: SimReplay = SimReplay.recorder(S, 13, {"p1": false, "p2": true}, su)
	var a = S.fighters[0]
	var b = S.fighters[1]
	for t in range(600):
		_recStep(rec, t)
	ok(b.out and b.hd.was == 0, "seat 1 empty: away")
	rec.toggle(1)   # a pad joins
	var t0: int = 600
	_recStep(rec, t0)
	ok(not b.out and b.ai == null and b.hd.phase == 2 and b.hd.was == 1 and S.fighters.size() == 5, "reading 15: the second pad's fighter is in the list on the tick after the join")
	var x0: float = b.x
	for t in [t0 + 1, t0 + 2]:
		var held := SimIntent.new()
		held.mx = 1.0   # the joining pad holds its stick (the hunter pad holds none with a body near, so the row read where the pack was)
		rec.step([_hunter(S, 0, t, "x"), held, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	ok(b.x != x0 or absf(b.vx) > 0.0, "... and reading its pad (it moves under its own stick)")
	for t in range(t0 + 3, t0 + 600):
		_recStep(rec, t)
	var hp1: float = b.hp
	var ph1: int = b.hd.phase
	rec.toggle(1)   # it leaves
	_recStep(rec, t0 + 600)
	ok(b.out and b.y == SimHorde.parkBh * SimHorde.BH_UNITS and b.hp == hp1, "a leave: away and parked, its body kept, no error")
	for t in range(t0 + 601, t0 + 900):
		_recStep(rec, t)
	rec.toggle(1)   # it comes back
	_recStep(rec, t0 + 900)
	ok(not b.out and b.hp <= hp1 and b.hd.phase == ph1, "reading 15: coming back never raises the body (%.0f, was %.0f) and keeps its phase" % [b.hp, hp1])
	var rp: Dictionary = rec.finish().duplicate(true)   # (the replay ends here: the rows below set state by hand)
	# seat 0 goes down at its last legs; seat 1 plays on; a downed seat takes no hit and reads no input
	a.hp = 0.0
	var downAt: int = -1
	var hitDown: int = 0
	for t in range(t0 + 901, t0 + 4000):
		var inDown: bool = a.hd.phase == 7
		var hpd: float = a.hp
		rec.step([SimIntent.new() if a.ai == null else null, _hunter(S, 1, t + 7, "x") if S.fighters[1].ai == null else null, null, null, null])   # seat 0 stands (its last legs): the pack's blow that downs it comes
		S.out.fx.clear()
		S.out.feed.clear()
		if inDown and a.hp < hpd:
			hitDown += 1
		if downAt < 0 and a.hd.phase == 7:
			downAt = t
		if downAt >= 0 and t == downAt + 300:
			rec.toggle(0)   # the downed player leaves ...
		if downAt >= 0 and t == downAt + 400:
			rec.toggle(0)   # ... and comes back: still down
			_recStep(rec, t + 1)
			ok(a.hd.phase == 7, "reading 15: leaving and coming back never lifts a downed seat")
			break
	ok(downAt > 0 and S.horde.over == 0, "seat 0 down at its last legs (tick %d); the run goes on with seat 1 up" % downAt)
	ok(hitDown == 0, "reading 20: no hit lands on a downed player (%d)" % hitDown)
	var upAt: int = -1
	var w0: int = S.horde.wave
	for t in range(t0 + 4100, t0 + 30000):
		_recStep(rec, t)
		if a.hd.phase != 7 and upAt < 0:
			upAt = t
			break
	ok(upAt > 0 and a.hp > 0.0 and a.hp <= float(SimHorde.data().down.backBody) + 1e-6, "the downed player gets up when the wave is cleared, with %.0f of the body (%.0f at tick %d)" % [float(SimHorde.data().down.backBody), a.hp, upAt])
	var res: Dictionary = SimReplay.play(rp)
	ok(bool(res.ok), "reading 15: a replay with both seats, a join, a leave and a return reproduces (%s, first bad tick %d, %d toggles)" % [String(res.reason), int(res.firstBadTick), rp.toggles.size()])
	# alone, going down ends the run
	var S2 := _horde(15, false, PLAYS)
	S2.fighters[0].hp = 0.0
	for t in range(4000):
		SimCore.step(S2, [null, null, null, null, null])
		S2.out.fx.clear()
		S2.out.feed.clear()
		if SimCore.ended(S2):
			break
	ok(S2.horde.over == 2 and SimCore.ended(S2), "alone, going down ends the run (over %d)" % S2.horde.over)


## T6, a heavy's fall (Game Design's page section 1: "a heavy launches it for real, through buildings, by the launch that exists"; Encounter's
## review of the draft, 2026-12-06). Over a town, forty places a step apart: the launch planner plans it, never the knock-back, and a building
## in the blow's cone is offered (BUILDING SMASH). A body sent at one goes through it: the building is struck, the body goes away once it has
## landed, and nobody dies. The fall draws nothing from the match's stream (G5: its draws are keyed on the run's falls).
func _t6() -> void:
	var S: SimState = _horde(5)
	var A = S.fighters[0]
	var M = _inFight(S, 600)
	ok(M != null, "T6: a pack body in the fight")
	if M == null:
		SimCore.dispose(S)
		return
	var town: float = _town(S)
	var tried: int = 0
	var planned: int = 0
	var offered: int = 0
	var chosen: int = 0
	var knock: int = 0
	var drew: int = 0
	var went: int = 0
	var struck: int = 0
	var away: int = 0
	var names: Dictionary = {}
	var cas0: float = S.world.casualties
	for k in range(40):
		if M == null:
			break
		var x: float = SimWrap.wrap(town + float(k - 20) * 41.0 * SimConst.WS)
		_ready(S, A, M, x)
		S.out.fx.clear()
		S.horde.up = 99   # (the check's: no fall here clears a wave)
		var a0: int = S.rng.a
		DirHorde._fell(S, A, M, 3)
		if S.rng.a != a0:
			drew += 1
		tried += 1
		var e = null
		for ev in S.out.fx:
			if ev.type == "launch_plan":
				e = ev
		if e == null:
			continue
		planned += 1
		var best: String = String(e.chosen)
		names[best] = int(names.get(best, 0)) + 1
		if String(e.text).contains("BUILDING SMASH"):
			offered += 1
		if best == "KNOCK BACK":
			knock += 1
		if best != "BUILDING SMASH":
			continue
		chosen += 1
		if went >= 3:
			continue
		var bi: int = int(String(e.text).split("|")[0].split(" ")[1].split("#")[1])   # the best first: "BUILDING SMASH#bi score"
		var b = S.buildings[bi]
		var hp0: float = b.hp
		went += 1
		for _t in range(900):
			A.hp = A.maxhp   # (the check's: the seat stays up while the flight is followed)
			SimCore.step(S, [SimIntent.new(), null, null, null, null])
			S.out.fx.clear()
			S.out.feed.clear()
			if M.out:
				break
		if b.hp < hp0 or not b.alive:
			struck += 1
		if M.out:
			away += 1
		M = _inFight(S, 900)
	print("      T6: %d falls over the town, chosen: %s" % [tried, str(names)])
	ok(tried == 40 and planned == tried and knock == 0, "T6: a heavy's fall is planned by the launch planner, never the knock-back (%d of %d planned, %d knock-backs)" % [planned, tried, knock])
	ok(offered > 0 and chosen > 0, "T6: a building in the blow's cone is offered (%d of %d places over the town) and taken (%d)" % [offered, tried, chosen])
	ok(went > 0 and struck == went and away == went, "T6: sent at a building, the body goes through it (%d of %d struck) and goes away once it has landed (%d)" % [struck, went, away])
	ok(S.world.casualties == cas0 and cas0 == 0.0, "T6: nobody dies (bystander deaths %.0f)" % S.world.casualties)
	ok(drew == 0, "T6: a heavy's fall draws nothing from the match's stream (%d of %d drew)" % [drew, tried])
	SimCore.dispose(S)


## The first pack body in the fight, stepping an idle pad up to `ticks` ticks for one; null if none comes.
func _inFight(S: SimState, ticks: int):
	for _t in range(ticks):
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			if not f.out and f.hd.phase >= 2 and f.hd.phase <= 5:
				return f
		S.fighters[0].hp = S.fighters[0].maxhp
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	return null


## The middle of the densest town (launch_cuts_check's way): the building with the most others within 900 world units.
func _town(S: SimState) -> float:
	var xs: Array = []
	for b in S.buildings:
		if b.alive:
			xs.append(float(b.x))
	var best: int = -1
	var bx: float = 0.0
	for i in range(xs.size()):
		var n: int = 0
		for x2 in xs:
			if absf(SimWrap.sdx(float(xs[i]), float(x2))) < 900.0 * SimConst.WS:
				n += 1
		if n > best:
			best = n
			bx = float(xs[i])
	return bx


## The seat a step behind the pack body at x, in the air over the ground, facing it; both free and still, the body in the fight.
func _ready(S: SimState, A, M, x: float) -> void:
	M.x = x
	M.y = WorldTerrain.groundY(S, x) + 160.0
	A.x = SimWrap.wrap(x - 60.0)
	A.y = M.y
	A.face = 1.0
	for f in [A, M]:
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.rush = null
		f.stunTicks = 0
		f.hd.at = 0
		f.hd.t = 0
	M.hd.phase = 2


## T7 (Camera's find, 2026-12-06): no rush homes on a body that has gone. A seat's lunge in flight when the partner fells its mark, (a) dropped
## where it stands and parked, (c) sent by a heavy: the lunge's flight ends that tick and the seat never goes after the body (the blow whiffs at its
## tick). (b) A place's entrance at a seat that leaves: the entrance ends, and the place never rises toward the parked seat.
func _t7() -> void:
	print("-- T7: no rush homes on a body that has gone")
	for w in [1, 3]:
		_t7lunge(w)
	_t7leave()
	_t7windup()


func _t7match() -> SimState:
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": false, "p2": false}, su)
	return S


## Both seats played, both kept up; `ticks` steps with idle pads.
func _t7step(S: SimState, ticks: int) -> void:
	for _t in range(ticks):
		for s in range(SimHorde.seats):
			S.fighters[s].hp = S.fighters[s].maxhp
		SimCore.step(S, [SimIntent.new(), null if S.fighters[1].ai != null else SimIntent.new(), null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()


## (a) w 1, (c) w 3: seat 0 lunges at a body; seat 1 fells it with a blow of weight w while the lunge flies.
func _t7lunge(w: int) -> void:
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var B = S.fighters[1]
	var M = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if M == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				M = S.fighters[k]
		if M != null:
			break
		_t7step(S, 1)
	var tag: String = "T7%s (%s)" % ["a" if w == 1 else "c", "the mark dropped" if w == 1 else "the mark sent by a heavy"]
	ok(M != null, "%s: a pack body in the fight" % tag)
	if M == null:
		SimCore.dispose(S)
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k].hd.phase == 3:
			DirHorde._spoil(S, S.fighters[k])
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = S.tick + 100000   # (the check's: no pack blow comes due on the seats while the lunge is read, so none spoils it)
	A.x = SimWrap.wrap(M.x - 6.0 * DirBands.BH)   # inside the lunge's reach, past the step-in: the lunge flies
	A.y = M.y
	A.face = 1.0
	A.vx = 0.0
	A.vy = 0.0
	A.state = "free"
	A.rush = null
	A.hd.at = 0
	A.hd.buf = 0
	DirHorde._throw(S, A, 1)
	M = DirBrawl.rivalOf(S, A)   # the body the lunge picked (the nearest in reach)
	var flying: bool = false
	for _t in range(40):
		_t7step(S, 1)
		if A.rush != null and A.rush.tgt == M:
			flying = true
			break
	var y0: float = A.y
	var x0: float = A.x
	var far: float = 0.0
	var on: int = 0
	if flying:
		S.horde.up = 99   # (the check's: this fall clears no wave)
		B.x = SimWrap.wrap(M.x - DirBands.BH)
		B.y = M.y
		B.face = 1.0
		DirHorde._fell(S, B, M, w)   # the partner's blow: a light drops it (away, parked); a heavy sends it (launched, not yet away)
		on = 1 if A.rush != null else 0
		for _t in range(30):
			_t7step(S, 1)
			far = maxf(far, maxf(A.y - y0, absf(SimWrap.sdx(x0, A.x))))
	ok(flying, "%s: a lunge in flight at the body when it falls" % tag)
	ok(flying and on == 0 and A.rush == null, "%s: the lunge's flight ends on the fall's tick" % tag)
	ok(flying and far < DirBands.BH, "%s: the seat never goes after the body (%.0f u at most from where it was, against %.0f)" % [tag, far, DirBands.BH])
	SimCore.dispose(S)


## (d) seat 0's lunge still winding up when seat 1 fells its body (the gate pad's run 6, ticks 1142-1150): the lunge never flies, after the body or
## after the one its mark moves to, and its blow is spent at its tick.
func _t7windup() -> void:
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var B = S.fighters[1]
	var M = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if M == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				M = S.fighters[k]
		if M != null:
			break
		_t7step(S, 1)
	ok(M != null, "T7d: a pack body in the fight")
	if M == null:
		SimCore.dispose(S)
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k].hd.phase == 3:
			DirHorde._spoil(S, S.fighters[k])
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = S.tick + 100000   # (the check's: no pack blow comes due on the seats, so none spoils the lunge)
	A.x = SimWrap.wrap(M.x - 6.0 * DirBands.BH)   # inside the lunge's reach, past the step-in: a wind-up, then the flight
	A.y = M.y
	A.face = 1.0
	A.vx = 0.0
	A.vy = 0.0
	A.state = "free"
	A.rush = null
	A.hd.at = 0
	A.hd.buf = 0
	DirHorde._throw(S, A, 1)
	M = DirBrawl.rivalOf(S, A)
	var winding: bool = A.hd.at != 0 and A.hd.t > S.tick and A.rush == null
	var x0: float = A.x
	var y0: float = A.y
	var far: float = 0.0
	var due: int = A.hd.at
	if winding:
		S.horde.up = 99   # (the check's: this fall clears no wave)
		B.x = SimWrap.wrap(M.x + DirBands.BH)
		B.y = M.y
		B.face = -1.0
		DirHorde._fell(S, B, M, 1)   # the partner's light drops it during seat 0's wind-up
		for _t in range(maxi(1, due - S.tick) + 5):
			_t7step(S, 1)
			far = maxf(far, maxf(absf(A.y - y0), absf(SimWrap.sdx(x0, A.x))))
	ok(winding, "T7d: a lunge winding up at the body when the partner fells it")
	ok(winding and far < DirBands.BH, "T7d: the lunge never flies, after it or after another body (%.0f u at most from where it was, against %.0f)" % [far, DirBands.BH])
	ok(winding and A.hd.at == 0, "T7d: its blow is spent at its tick")
	SimCore.dispose(S)


## (b) seat 1 leaves with a place arriving at it.
func _t7leave() -> void:
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var B = S.fighters[1]
	for k in range(SimHorde.seats, S.fighters.size()):
		S.horde.mark[k] = 0   # (the check's: whichever place refills next arrives at seat 1, the one with no body on it)
	var E = null
	for _t in range(3000):
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			if not f.out and f.hd.phase == 1 and f.rush != null and f.rush.tgt == B:
				E = f
		if E != null:
			break
		for k in range(SimHorde.seats, S.fighters.size()):
			if not S.fighters[k].out and S.fighters[k].hd.phase >= 2 and S.fighters[k].hd.phase <= 5:
				S.horde.up = 99
				DirHorde.fell(S, k)   # (the check's: bodies fall so places refill, until one arrives at seat 1)
				break
		_t7step(S, 1)
	ok(E != null, "T7b: a place arriving at seat 1")
	if E != null:
		var ey: float = E.y
		var etop: float = E.y
		SimCore.toggleAI(S, 1)   # seat 1 leaves
		for _t in range(30):
			_t7step(S, 1)
			etop = maxf(etop, E.y)
		ok(B.out and (E.rush == null or E.rush.tgt != B),"T7b: seat 1 away, and no rush of the arriving place homes on it")
		ok(etop - maxf(ey, A.y) < 4.0 * DirBands.BH, "T7b: the place never rises toward the parked seat (%.0f u above its start or seat 0 at most)" % (etop - maxf(ey, A.y)))
	SimCore.dispose(S)


## T8 (Simulation's G3, 2026-12-06): a lunge is paced by distance at the lunge's speed. (a) Its body streaks off during the wind-up, faster than
## the lunge (an arrival's streak, 3,000 units in 16 ticks): no step of the flight is longer than the lunge's, the flight stops once the body is
## beyond the lunge's reach, and the blow is spent at once as a whiff. (b) A lunge at a still body lands, a hit, on the tick it was due.
func _t8() -> void:
	print("-- T8: a lunge is paced by distance")
	for streak in [true, false]:
		_t8one(streak)


func _t8one(streak: bool) -> void:
	var tag: String = "T8a (its body streaks off)" if streak else "T8b (a still body)"
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var M = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if M == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				M = S.fighters[k]
		if M != null:
			break
		_t7step(S, 1)
	ok(M != null, "%s: a pack body in the fight" % tag)
	if M == null:
		SimCore.dispose(S)
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k].hd.phase == 3:
			DirHorde._spoil(S, S.fighters[k])
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = S.tick + 100000   # (the check's: no pack blow comes due on the seats, so none spoils the lunge)
	M.hd.phase = 5   # still while the seat presses (reeling, no input)
	M.hd.t = S.tick + 100000
	M.vx = 0.0
	M.vy = 0.0
	M.rush = null
	A.x = SimWrap.wrap(M.x - 2.0 * DirBands.BH)   # past the step-in, inside the lunge's reach: a wind-up, then the flight
	A.y = M.y
	A.face = 1.0
	A.vx = 0.0
	A.vy = 0.0
	A.state = "free"
	A.rush = null
	A.hd.at = 0
	A.hd.buf = 0
	DirHorde._throw(S, A, 1)
	M = DirBrawl.rivalOf(S, A)
	var mi: int = S.fighters.find(M)
	var due: int = A.hd.at
	if streak:
		M.hd.phase = 1   # an arrival's streak, away from the seat
		var r := SimState.Rush.new()
		r.px = SimWrap.wrap(M.x + 3000.0)
		r.py = M.y
		r.pz = M.z
		r.end = S.T + 16.0 * SimConst.DT
		M.rush = r
	var lunge: float = DirHorde._lungeSpeed(S) * SimConst.DT
	var most: float = 0.0
	var flew: bool = false
	var stopped: bool = false
	var whiff: int = 0
	var hit: bool = false
	var spentAt: int = -1
	for _t in range(60):
		A.hp = A.maxhp
		var x0: float = A.x
		var y0: float = A.y
		var was: bool = A.rush != null
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "whiff" and int(e.actor) == 0:
				whiff += 1
			if e.type == "damage" and int(e.victim) == mi and int(e.attacker) == 0:
				hit = true
		S.out.fx.clear()
		S.out.feed.clear()
		if was or A.rush != null:
			most = maxf(most, SimDetMath.hypot(SimWrap.sdx(x0, A.x), A.y - y0))
		if A.rush != null and A.rush.tgt == M:
			flew = true
		if flew and A.rush == null and spentAt < 0 and A.hd.at == 0:
			spentAt = S.tick
			stopped = not hit
		if spentAt >= 0:
			break
	ok(flew and most <= lunge + 0.5, "%s: no step of the flight is longer than the lunge's (%.1f, against %.1f)" % [tag, most, lunge])
	if streak:
		ok(stopped and whiff == 1 and spentAt >= 0 and spentAt < due, "%s: the flight stops once the body is beyond the lunge's reach, and the blow is spent at once as a whiff, before its own tick (whiffs %d, spent at tick %d, due %d)" % [tag, whiff, spentAt, due])
	else:
		ok(hit and spentAt == due, "%s: the lunge lands, a hit, on the tick it was due (%s, tick %d, due %d)" % [tag, "hit" if hit else "no hit", spentAt, due])
	SimCore.dispose(S)


## T9 (Animation's stills, 2026-12-06): X pressed (the pad's press, through DirHorde.takes) at a still body from 58 to 250 units, the distances the
## stills measured. The seat moves on every tick from its flight's first to the blow's, in even steps, none longer than the lunge's; inside the
## step-in (1.5 x the contact offset) from the tick after the press; and the blow lands, a hit, at contact (the offset, 58).
func _t9() -> void:
	print("-- T9: X's step-in and lunge, evenly to contact")
	for d in [58.0, 70.0, 87.0, 90.0, 120.0, 160.0, 250.0]:
		_t9one(d)


func _t9one(d0: float, late: float = 0.0) -> void:
	var tag: String = ("T11 X from %.0f, the clock %.1f s on" % [d0, late]) if late > 0.0 else ("T9 X from %.0f" % d0)
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var M = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if M == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				M = S.fighters[k]
		if M != null:
			break
		_t7step(S, 1)
	ok(M != null, "%s: a pack body in the fight" % tag)
	if M == null:
		SimCore.dispose(S)
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k] != M and not S.fighters[k].out:
			DirHorde._away(S, k, "check")   # (the check's: the one body in reach)
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = S.tick + 100000   # (the check's: no pack blow comes due on the seats)
	M.hd.phase = 5   # still: reeling, no input
	M.hd.t = S.tick + 100000
	M.vx = 0.0
	M.vy = 0.0
	M.rush = null
	M.y = maxf(M.y, WorldTerrain.groundY(S, M.x) + 200.0)
	A.x = SimWrap.wrap(M.x - d0)
	A.y = M.y
	A.face = 1.0
	A.vx = 0.0
	A.vy = 0.0
	A.state = "free"
	A.rush = null
	A.hd.at = 0
	A.hd.buf = 0
	A.hd.t = 0
	var mi: int = S.fighters.find(M)
	if late > 0.0:
		S.T += late   # (the check's: a late run's clock, and its rounding)
	var steps: Array = []
	var blowAt: int = -1
	var gap: float = -1.0
	for t in range(40):
		A.hp = A.maxhp
		S.fighters[1].hp = S.fighters[1].maxhp
		var x0: float = A.x
		var y0: float = A.y
		var i := SimIntent.new()
		i.light = t == 0   # X, once, on the first tick
		SimCore.step(S, [i, SimIntent.new(), null, null, null])
		steps.append(SimDetMath.hypot(SimWrap.sdx(x0, A.x), A.y - y0))
		for e in S.out.fx:
			if e.type == "damage" and int(e.victim) == mi and int(e.attacker) == 0 and blowAt < 0:
				blowAt = t
				gap = SimDetMath.hypot(SimWrap.sdx(A.x, float(e.x)), (float(e.y) - 90.0) - A.y)
		S.out.fx.clear()
		S.out.feed.clear()
		if blowAt >= 0:
			break
	var first: int = -1
	for t in range(steps.size()):
		if steps[t] > 0.01:
			first = t
			break
	var lunge: float = DirHorde._lungeSpeed(S) * SimConst.DT
	var most: float = 0.0
	var least: float = INF
	var every: bool = first >= 0 and blowAt >= first
	if every:
		for t in range(first, blowAt + 1):
			most = maxf(most, float(steps[t]))
			least = minf(least, float(steps[t]))
			if float(steps[t]) <= 0.01:
				every = false
	var path: float = d0 - DirHorde._offset()
	ok(blowAt >= 0 and gap >= 0.0 and gap <= DirHorde._offset() + 1.0, "%s: lands, a hit, at contact (%.1f, against %.0f; on tick %d after the press)" % [tag, gap, DirHorde._offset(), blowAt])
	if path > 1.0:
		ok(every and most - least <= 1.0 and most <= lunge + 0.5, "%s: moves on every tick from its flight's first (%d) to the blow's (%d), evenly (%.1f to %.1f), none longer than the lunge's (%.1f)" % [tag, first, blowAt, least, most, lunge])
		if d0 <= DirHorde._offset() * 1.5:
			ok(first == 1, "%s: inside the step-in, it moves from the tick after the press, once that tick's dodge, guard and pack blow are read (first move on tick %d)" % [tag, first])
	SimCore.dispose(S)


## T10 (Controls' note, 2026-12-06): the stick's beam in a horde match is refused with one cue on its tick: stick_refused horde_sig, as every
## stick refusal is said, and no press_refused beside it.
func _t10() -> void:
	print("-- T10: the stick's beam is refused once")
	var S: SimState = _t7match()
	_t7step(S, 120)
	var i := SimIntent.new()
	i.rsStart = true
	i.rsHeld = true
	i.rsMask = 2   # RB: the stick's beam
	i.rsDir = 1
	S.fighters[0].hp = S.fighters[0].maxhp
	SimCore.step(S, [i, SimIntent.new(), null, null, null])
	var stickN: int = 0
	var pressN: int = 0
	for e in S.out.fx:
		if e.type == "cue" and int(e.actor) == 0 and String(e.source) == "horde_sig":
			if String(e.kind) == "stick_refused":
				stickN += 1
			elif String(e.kind) == "press_refused":
				pressN += 1
	S.out.fx.clear()
	S.out.feed.clear()
	ok(stickN == 1 and pressN == 0, "T10: the stick's beam is refused with one cue on its tick (stick_refused horde_sig %d, press_refused horde_sig %d)" % [stickN, pressN])
	SimCore.dispose(S)


## T11: T9's presses late in a run (the clock moved on), where its rounding can leave a rush's last move a hair past the blow's tick: each
## blow still lands, a hit, at contact on its own tick (Encounter's trace, 2026-12-06: the blow was put off every tick, and runs slowed 1.6x).
func _t11() -> void:
	print("-- T11: late in a run, X still lands on its tick")
	for late in [300.0, 457.7, 611.3]:
		for d in [87.0, 120.0, 250.0]:
			_t9one(d, late)


## T12 (Simulation's G3, 2026-12-06, runs 814 and 934): a seat coming back is put beside the other seat, at its height, but never inside the ground:
## seat 0 stands low in a valley, 40 bh from ground well above it; seat 1 leaves and comes back there.
func _t12() -> void:
	print("-- T12: a seat coming back is never inside the ground")
	var S: SimState = _t7match()
	_t7step(S, 30)
	var A = S.fighters[0]
	var B = S.fighters[1]
	SimCore.toggleAI(S, 1)   # seat 1 leaves
	_t7step(S, 2)
	var off: float = float(SimHorde.data().respawn.spawnBh) * DirBands.BH
	var x0: float = -1.0
	var x: float = 0.0
	while x < SimConst.W:
		if WorldTerrain.groundY(S, SimWrap.wrap(x + off)) - WorldTerrain.groundY(S, x) > 300.0:
			x0 = x
			break
		x += 250.0
	ok(B.out and x0 >= 0.0, "T12: seat 1 away, and a valley 40 bh short of higher ground (at %.0f)" % x0)
	if x0 < 0.0:
		SimCore.dispose(S)
		return
	A.x = x0
	A.y = WorldTerrain.groundY(S, x0) + 10.0
	A.vx = 0.0
	A.vy = 0.0
	A.rush = null
	SimCore.toggleAI(S, 1)   # seat 1 comes back
	SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
	S.out.fx.clear()
	S.out.feed.clear()
	var inside: float = WorldTerrain.groundY(S, B.x) - B.y
	ok(not B.out and absf(SimWrap.sdx(A.x, B.x)) > off * 0.9, "T12: seat 1 is back, beside seat 0 (%.0f away)" % absf(SimWrap.sdx(A.x, B.x)))
	ok(inside <= 0.5, "T12: and not inside the ground (%.1f inside, seat 0 stands %.0f below that ground)" % [inside, WorldTerrain.groundY(S, B.x) - A.y])
	SimCore.dispose(S)


func _init() -> void:
	_t1()
	_t2()
	_t3()
	_t5()
	_t6()
	_t7()
	_t8()
	_t9()
	_t10()
	_t11()
	_t12()
	print("HORDE: %d check(s), %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
