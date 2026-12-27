extends SceneTree
## The computer thrower that chases (sim/director/thrower_chase.gd; docs/director/pending/thrower-chase/README.md): its set-up, what it does after a take-off, that the player gets away from it, and that it ends. Ends on the verdict line.
##   godot --headless --path . --script res://sim/director/tools/thrower_chase_check.gd [-- --long]
## --long: the README's table instead, every planet on the list, 30 s each, in whatever state the data is in.

const BH: float = 75.0
const DOES: Dictionary = {"still": "nothing", "onslow": "flies on", "on": "flies on, flat out", "up": "flies up, flat out", "back": "turns back, flat out", "guard": "holds a guard", "dodge": "dodges as X comes"}
var failed: int = 0
var planets: Array = [9, 5]


func _init() -> void:
	DirStick.throwForce = 1   # what it stands on, on in this check whatever the data says: the throw, the line held under it, World's starts, hands off
	DirSwing.holdForce = 1
	DirHands.setForce(1)
	WorldStarts.data()["enabled"] = true
	if "--long" in OS.get_cmdline_user_args():
		_table()
		quit()
		return
	_setup()
	var c: Dictionary = DirThrower.data().chase
	var a: Dictionary = _all("off", "still")
	_expect(a.offs >= 3 and a.followed == a.offs, "%d take-offs, and it goes after each (%d)" % [a.offs, a.followed])
	_expect(a.pressed > 0 and a.pressedSafe == 0 and a.early == 0, "it presses X (%d), never in their 12 safe ticks (%d), and nothing lands in them (%d)" % [a.pressed, a.pressedSafe, a.early])
	_expect(a.hits.size() >= a.offs - a.cut, "one who does nothing is hit once each time, so many ticks after they leave: %s" % str(a.hits))
	_expect(a.twice == 0, "... and once only (%d more)" % a.twice)
	_expect(a.stick > 0 and a.stickLost == 0 and a.stray == 0, "the left stick is theirs while it's after them (%d ticks, %d lost), an attack never (%d)" % [a.stick, a.stickLost, a.stray])
	_expect(a.windLow == 0 and a.throws >= 4, "stamina is full as each throw starts (%d of %d not)" % [a.windLow, a.throws])
	var u: Dictionary = _all("off", "up")
	_expect(u.offs >= 3 and u.hits.size() * 2 <= u.offs, "flat out and up they get away: hit in %d of %d" % [u.hits.size(), u.offs])
	_expect(u.longest <= int(c.forTicks) and u.again >= u.offs - planets.size(), "it gives up by %d ticks (the longest chase: %d), and the next throw comes (%d)" % [int(c.forTicks), u.longest, u.again])
	var g: Dictionary = _all("off", "guard")
	var full: float = a.amounts.min() if not a.amounts.is_empty() else 0.0
	_expect(g.offs >= 3 and not g.amounts.is_empty() and g.amounts.max() < 0.5 * full, "a guard takes most of it: %s against %s" % [str(g.amounts), str(a.amounts)])
	var up: Dictionary = _all("up", "still")
	_expect(up.throws >= 4 and up.offs == 0 and up.followed == 0, "one who digs and gets up, or stops, isn't followed (%d throws, %d get-ups, %d followed)" % [up.throws, up.ups, up.followed])
	var t: Dictionary = _all("off", "still", false)
	_expect(t.offs == 0 and t.throws > 0, "a thrower that only taps leaves the player LT alone, as before: no take-off, though the match has it (%d)" % t.offs)
	print("THROWER CHASE: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _table() -> void:
	planets = DirThrower.data().planets
	for d in DOES:
		var a: Dictionary = _all("off", d)
		var land: Array = a.hits.duplicate()
		land.sort()
		print("LONG %-22s take-offs %d, hit %d, at %s, damage %s, longest chase %d, nearest they were at 60 ticks %s" % [DOES[d], a.offs - a.cut, a.hits.size(), str(land), str(a.amounts.min() if a.amounts.size() > 0 else 0.0) + " to " + str(a.amounts.max() if a.amounts.size() > 0 else 0.0), a.longest, str(a.far)])


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


func _setup() -> void:
	var k: int = int(DirThrower.data().planets[0])
	var plain: Dictionary = DirThrower.setupFor(k, true)
	var su: Dictionary = DirThrower.setupFor(k, false, true)
	_expect(plain.thrower == {"tap": true} and not plain.has("takeOff") and not plain.has("stamina"), "the second round's set-up is as it was")
	_expect(su.thrower.chase and su.thrower.tap and su.takeOff and su.stamina and su.skid, "a chasing thrower's asks for X, the take-off and stamina too")
	var n: Array = []
	for s in [plain, su]:
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, 11, {"p1": false, "p2": false}, s)
		n.append(S.fighters[1].act.dirI.size() - DirHorde._tb())
		n.append(DirThrowerChase.on(S.fighters[1]))
		SimCore.dispose(S)
	_expect(n[0] <= DirThrowerChase.C_ON and not n[1] and n[2] > DirThrowerChase.C_HP and n[3], "its three slots are sized only for it (%s)" % str(n))


func _all(way: String, then: String, chase: bool = true) -> Dictionary:
	var out: Dictionary = {"offs": 0, "cut": 0, "ups": 0, "followed": 0, "hits": [], "amounts": [], "twice": 0, "pressed": 0, "pressedSafe": 0, "early": 0, "longest": 0, "stick": 0, "stickLost": 0, "stray": 0, "again": 0, "throws": 0, "windLow": 0, "far": [], "fought": 0}
	for k in planets:
		_run(int(k), way, then, chase, out)
	return out


## way: "off" LT held from the send till the skid says a take-off is open, then let go with the stick up; "up" till a get-up is. then: one of DOES, once they've taken off.
func _run(k: int, way: String, then: String, chase: bool, out: Dictionary) -> void:
	var S: SimState = SimCore.createSim()
	var su: Dictionary = DirThrower.setupFor(k, true, chase)
	su["horde"] = false
	su["takeOff"] = true
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, su)
	var V = S.fighters[0]
	var A = S.fighters[1]
	var none := SimIntent.new()
	var fast: bool = then in ["on", "up", "back"]
	var n: int = -1          # the send LT was let go in
	var offAt: int = -1      # the live tick they left the ground
	var fwd: float = 1.0
	var live: int = 0
	var chasing: int = 0
	var hit: bool = false
	var holds: bool = false
	for _t in range(1800):
		var i := SimIntent.new()
		if V.state == "launched" and n != V.launchN:
			if way == "off" and V.skd.dig:
				i.my = 1.0
			if V.skd.openOff if way == "off" else V.skd.open:
				n = V.launchN
				i.brakeLetGo = true
			else:
				i.dodgeHeld = true
				i.brakeHeld = true
				i.stanceMask = 8
		elif offAt >= 0:
			i.mx = {"still": 0.0, "onslow": fwd, "on": fwd, "up": 0.0, "back": -fwd, "guard": 0.0, "dodge": fwd}[then]
			i.my = 1.0 if then == "up" else 0.0
			i.sprint = fast
			i.dash = fast
			i.guard = then == "guard"
			i.guardPress = then == "guard" and live == offAt
			i.dodge = then == "dodge" and live - offAt in [14, 24]
			i.light = then == "still"   # (never gets through)
		var t0: float = S.T
		SimCore.step(S, [i, none])
		var ran: bool = S.T > t0
		out.fought += 1 if DirThrowerChase._g(A, DirThrowerChase.C_AT) != 0 and DirBrawl.exOf(S) != null else 0
		live += 1 if ran else 0
		var got: SimIntent = V.input
		out.stray += 1 if got.light or got.heavy or got.sig else 0
		var on: bool = DirThrowerChase._g(A, DirThrowerChase.C_AT) != 0
		chasing = chasing + 1 if on else 0
		out.longest = maxi(out.longest, chasing)
		if on and ran and offAt >= 0:
			out.stick += 1
			out.stickLost += 1 if got.my != i.my or got.mx != i.mx else 0
		if on and A.input.light:
			if DirThrowerChase.safe(S, V):
				out.pressedSafe += 1
			else:
				out.pressed += 1
		if V.state == "free" and V.skd.flyT > 0 and offAt < 0:
			offAt = live
			fwd = 1.0 if V.vx >= 0.0 else -1.0
			hit = false
			out.offs += 1
		if ran and offAt >= 0 and live - offAt == 2 and on:
			out.followed += 1
		if ran and offAt >= 0 and live - offAt == 60:
			out.far.append(snappedf(DirBands.dist(A, V) / BH, 0.1))
		for e in S.out.fx:
			if String(e.type) == "damage" and int(e.victim) == 0 and int(e.attacker) == 1 and String(e.kind) != "impact" and offAt >= 0:
				if hit:
					out.twice += 1
				else:
					hit = true
					out.hits.append(live - offAt)
					out.amounts.append(snappedf(float(e.amount), 0.1))
					out.early += 1 if live - offAt < 12 else 0
			elif String(e.type) == "skid" and String(e.text) == "get_up":
				out.ups += 1
		S.out.fx.clear()
		S.out.feed.clear()
		var h: bool = DirThrower._g(A, DirThrower.P_AT) == DirThrower.HOLD + 1
		if h and not holds:
			out.throws += 1
			out.again += 1 if offAt >= 0 else 0
			offAt = -1
			out.windLow += 1 if S.staminaOn and SimFlee.meterOf(V).wind < SimFlee.windMax - 0.01 else 0
		holds = h
	if offAt >= 0 and live - offAt < 130 and not hit:
		out.cut += 1   # (the time ran out on that one)
	SimCore.dispose(S)
