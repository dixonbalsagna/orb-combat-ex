extends SceneTree
## The computer thrower (sim/director/thrower.gd; docs/combat/pending/thrower/README.md): off, its set-up, what player one keeps, four throws, the same twice, and X. Ends on the verdict line.
##   godot --headless --path . --script res://sim/director/tools/thrower_check.gd

var failed: int = 0


func _init() -> void:
	DirStick.throwForce = 0
	_expect(DirThrower.setupFor(6).is_empty(), "a build with the throw off has no set-up to offer")
	DirStick.throwForce = 1   # what it stands on, on in this check whatever the data says: the throw, the line held under it, World's starts
	DirSwing.holdForce = 1
	WorldStarts.data()["enabled"] = true
	_off()
	_setups()
	var planet: int = int(DirThrower.data().planets[0])
	var a: Dictionary = _run(planet, false, 0)
	_expect(a.throws.size() >= 3 and a.missed == 0, "planet %d, 30 s: %d throws (3 or more: one every 7 to 10 s), %d missed" % [planet, a.throws.size(), a.missed])
	var slow: int = 0
	var worn: int = 0
	var far: int = 0
	for t in a.throws:
		slow += 1 if t.speed < 3000.0 else 0
		worn += 1 if t.worn else 0
		far += 1 if t.up > 1.0 else 0
	_expect(slow == 0, "every one leaves at full speed: %s" % str(a.throws.map(func(t): return int(t.speed))))
	_expect(worn == 0, "nobody is hurt, tired or past tier %d as the stick goes over" % int(DirThrower.data().tier))
	_expect(far == 0, "the player stands on the ground each time")
	_expect(a.moved < 40.0, "between throws the player goes only the few steps past the heap (%.1f bh at most)" % a.moved)
	var b: Dictionary = _run(planet, false, 1)
	_expect(a.hash == b.hash, "player one mashing everything but LT: the same match to the bit")
	var c: Dictionary = _run(planet, false, 2)
	_expect(c.lt > 0 and c.other == 0 and c.early == 0, "LT held: it reaches a sliding body (%d ticks), nothing else does (%d)" % [c.lt, c.other + c.early])
	_expect(c.throws.size() >= 3 and c.missed == 0, "... and never slips the throw: %d throws, %d missed" % [c.throws.size(), c.missed])
	var d: Dictionary = _run(planet, true, 0)
	var e: Dictionary = _run(planet, true, 1)
	_expect(e.answers > 0 and e.early == 0 and e.other == 0, "tapping X, everything mashed: guard and dodge reach a player who has control (%d ticks), never one who's sent, caught out of a skid or being thrown (%d), and nothing else does (%d)" % [e.answers, e.early, e.other])
	_expect(e.kept == 0, "... from the first tick they have it: %d ticks with either held and neither getting through" % e.kept)
	_expect(e.throws.size() >= 3 and e.missed == 0, "... and the throws keep coming: %d, %d missed" % [e.throws.size(), e.missed])
	_expect(a.answers == 0 and b.answers == 0 and c.answers == 0, "not tapping X: guard and dodge are dead throughout")
	_expect(d.chases >= 2 and a.chases == 0, "set up to tap X: %d chases; not set up to: %d" % [d.chases, a.chases])
	print("THROWER: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


func _all(lt: bool, t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mx = 1.0 if (t / 40) % 2 == 0 else -1.0
	i.my = 1.0 if (t / 25) % 2 == 0 else -1.0
	i.light = t % 9 == 0
	i.heavy = t % 31 == 0
	i.guard = t % 50 < 20
	i.guardPress = t % 50 == 0
	i.sprint = t % 70 < 30
	i.dash = t % 45 < 9
	i.dodge = t % 37 == 0
	i.power = t % 90 < 30
	i.stanceMask = 8 if lt else 0
	return i


func _match(su: Dictionary) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, su)
	return S


## A match not set up for it: no slot is sized, and a tick's input comes out as it went in.
func _off() -> void:
	var S: SimState = _match({"planet": 7, "touch": 2, "planetGen": 3, "intro": false, "horde": false})
	var n: Array = [S.fighters[0].act.dirI.size(), S.fighters[1].act.dirI.size()]
	var same: bool = true
	for k in range(2):
		var i: SimIntent = _all(true, 0)
		var was: Array = [SimIntent.pack(i), SimIntent.pack2(i)]
		DirThrower.input(S, S.fighters[k], i)
		same = same and was == [SimIntent.pack(i), SimIntent.pack2(i)]
	_expect(same and not DirThrower.on(S) and n == [S.fighters[0].act.dirI.size(), S.fighters[1].act.dirI.size()], "any other match: no slot is sized, no input is touched")
	var P: SimState = _match({"planet": 7, "touch": 2, "planetGen": 3, "intro": false, "horde": true, "thrower": true})
	_expect(not DirThrower.on(P), "a Pile-On that asks for it doesn't get it")


func _setups() -> void:
	var none: Array = []
	for p in DirThrower.data().planets:
		if not DirThrower.setupFor(int(p)).has("arena"):
			none.append(p)
	_expect(none.is_empty(), "every planet on the list has a folded-range start%s" % ("" if none.is_empty() else ", but not %s" % str(none)))


## how: 0 player one presses nothing, 1 everything but LT, 2 LT and everything else.
func _run(planet: int, tap: bool, how: int) -> Dictionary:
	var S: SimState = _match(DirThrower.setupFor(planet, tap))
	var V = S.fighters[0]
	var A = S.fighters[1]
	var out: Dictionary = {"throws": [], "missed": 0, "lt": 0, "other": 0, "chases": 0, "answers": 0, "early": 0, "kept": 0, "moved": 0.0, "hash": ""}
	var none := SimIntent.new()
	var tier: float = float(DirThrower.data().tier)
	var was: int = -1
	var x0: float = V.x
	var theirs: bool = false
	for t in range(1800):
		var sent: bool = V.state == "launched"   # as its input is read
		var before: int = DirThrower._g(A, DirThrower.P_AT) - 1
		var thrown: int = DirThrower._g(A, DirThrower.P_N)
		var going: bool = before == DirThrower.HOLD or (before == DirThrower.GONE and DirThrower._g(A, DirThrower.P_K) == 0)
		if sent or going or thrown == 0:
			theirs = false
		elif V.state == "free" and V.stunTicks == 0 and DirBrawl.exOf(S) == null:
			theirs = true
		var mine: SimIntent = none if how == 0 else _all(how == 2, t)
		var ran: float = S.T
		SimCore.step(S, [mine, none])
		var i: SimIntent = V.input
		if sent and i.stanceMask == 8:
			out.lt += 1
		if i.guard or i.guardPress or i.dodge:
			if tap and theirs:
				out.answers += 1
			else:
				out.early += 1
		elif tap and theirs and S.T > ran and (mine.guard or mine.dodge):
			out.kept += 1
		if i.light or i.heavy or i.power or i.sprint or i.dash or (sent and (i.mx != 0.0 or i.my != 0.0)) or (not sent and i.stanceMask != 0):
			out.other += 1
		var ph: int = DirThrower._g(A, DirThrower.P_AT) - 1
		if ph == DirThrower.HOLD and was != ph:
			out.throws.append({"speed": 0.0, "up": (V.y - WorldTerrain.groundY(S, V.x, V.z)) / 75.0, "worn": V.wear.max() > 0 or A.wear.max() > 0 or V.ki < 99.0 or V.tier != tier or A.tier != tier})
			out.moved = maxf(out.moved, absf(SimWrap.sdx(x0, V.x)) / 75.0)
		if V.state != "launched" and was == DirThrower.GONE and ph != was:
			x0 = V.x
		if V.state == "launched" and out.throws.size() > 0:
			out.throws[-1].speed = maxf(out.throws[-1].speed, SimDetMath.hypot(V.vx, V.vy))
		was = ph
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "chase" and int(e.actor) == 1:
				out.chases += 1
		S.out.fx.clear(); S.out.feed.clear()
	if out.throws.size() > 0 and out.throws[-1].speed == 0.0:
		out.throws.pop_back()   # (the last one's stick was still over)
	out.missed = DirThrower._g(A, DirThrower.P_MISS)
	out.hash = str(SimHash.stateHash(S))
	return out
