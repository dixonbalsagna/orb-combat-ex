extends SceneTree
## Dash through houses (data/combat/depth.json dashThrough; SimFighter.dashThrough). Each row with its control. A player's dash is driven by
## hand: the fighter's step alone, on the hand-made arena with the walls on.
##   godot --headless --path . --script res://sim/core/tools/dash_through_check.gd

var fails: int = 0


func _ok(cond: bool, what: String) -> void:
	print(("ok    " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _new(on) -> SimState:
	var S := SimCore.createSim()
	var setup: Dictionary = {"world": "arena", "walls": true}
	if on != null:
		setup["dashThrough"] = on
	# horde-default: the bodies are placed by the check, so it runs in the data's own mode
	SimCore.newMatch(S, 4, {"p1": false, "p2": false}, setup)
	return S


## P1 just before house bi, dashing along x at the dash's full speed; P2 far away.
func _aim(S: SimState, bi: int, tier: float) -> void:
	var b = S.buildings[bi]
	var f = S.fighters[0]
	S.fighters[1].x = SimWrap.wrap(b.x + 4000.0)
	f.state = "free"
	f.tier = tier
	f.ki = 100.0
	f.z = b.z
	f.y = WorldStructures.baseY(S, b) + minf(20.0, WorldStructures.curH(b) * 0.5)
	f.x = SimWrap.wrap(b.x - b.w * 0.5 - SimDepth.rx - 30.0)
	f.input.mx = 1.0
	f.input.my = 0.0
	f.input.dash = true
	f.vx = SimFighter.flightSpeed(S, f, true, 1.0)
	f.vy = 0.0


func _meters(S: SimState) -> String:
	return str(S.fighters.map(func(o): return [o.menace, o.anguish]))


## Steps until P1 has had time to clear `far` units past house bi's middle.
func _run(S: SimState, bi: int, far: float = 0.0) -> Dictionary:
	var b = S.buildings[bi]
	var f = S.fighters[0]
	var hp0: float = b.hp
	var m0: String = _meters(S)
	var prev: float = f.vx
	var low: float = 1.0
	var ticks: int = int((b.w + 2.0 * SimDepth.rx + 60.0 + far) / maxf(f.vx * SimConst.DT, 1.0)) + 4
	for t in ticks:
		SimFighter.stepFighter(S, f, SimConst.DT)
		if prev > 1.0:
			low = minf(low, f.vx / prev)
		prev = f.vx
	return {"past": SimWrap.sdx(b.x, f.x) > b.w * 0.5, "broke": b.hp < hp0 or not b.alive, "low": low, "meters": _meters(S) == m0}


func _one(on, bi: int, tier: float, far: float = 0.0) -> Array:
	var S := _new(on)
	_aim(S, bi, tier)
	var r: Dictionary = _run(S, bi, far)
	return [S, r]


func _hash(S: SimState) -> String:
	return str(SimHash.collect(S, "gameplay"))


func _open(b) -> bool:
	return b.alive and not WorldSettle.noTarget(b.landmark)


func _init() -> void:
	var probe := _new(false)
	# The house is chosen by the control alone: one that stops the dash with the switch off.
	var bi: int = -1
	for i in probe.buildings.size():
		if _open(probe.buildings[i]) and not _one(false, i, 4.0)[1].past:
			bi = i
			break
	if bi < 0:
		_ok(false, "a house on the arena stops a dash with the switch off")
		quit(1)
		return

	var on4: Array = _one(true, bi, 4.0)
	var off4: Array = _one(false, bi, 4.0)
	_ok(on4[1].past and on4[1].broke and on4[1].low > 0.99, "the highest form goes through house %d, which breaks, at the same speed the tick after (%s)" % [bi, on4[1]])
	_ok(not off4[1].past and not off4[1].broke, "control, switch off: the same dash stops and breaks nothing")
	_ok(on4[1].meters, "no menace or anguish for anybody from it")

	var on3: Array = _one(true, bi, 3.0)
	_ok(not on3[1].past and not on3[1].broke, "the form below stops")
	SimDepth.dashFromTier = 3.0
	_ok(_one(true, bi, 3.0)[1].past, "control, fromTier 3: that form goes through")
	SimDepth.dashFromTier = 4.0

	var barred: int = 0
	for i in range(1, 40):
		if WorldSettle.noTarget(i):
			barred = i
			break
	_ok(barred > 0, "the landmarks' data has a barred one")
	for tier in [4.0, 3.0]:
		var S := _new(true)
		_aim(S, bi, tier)
		S.buildings[bi].landmark = barred
		var r: Dictionary = _run(S, bi)
		_ok(not r.past and not r.broke, "a barred landmark stops form %d (control: the row above, the same house unbarred)" % int(tier))

	var a: int = -1
	var c: int = -1
	var gap: float = 0.0
	for i in probe.buildings.size():
		for j in probe.buildings.size():
			var p = probe.buildings[i]
			var q = probe.buildings[j]
			var d: float = SimWrap.sdx(p.x, q.x)
			if a < 0 and i != j and _open(p) and _open(q) and absf(p.z - q.z) < 10.0 and d > (p.w + q.w) * 0.5 and d < (p.w + q.w) * 0.5 + 300.0 and not _one(false, i, 4.0)[1].past:
				a = i
				c = j
				gap = d
	if a < 0:
		_ok(false, "the arena has two houses in a row")
	else:
		var two: Array = _one(true, a, 4.0, gap)
		var hp: float = probe.buildings[c].hp
		_ok(two[1].broke and (two[0].buildings[c].hp < hp or not two[0].buildings[c].alive), "houses %d and %d in a row both break in one dash" % [a, c])
		var none: Array = _one(false, a, 4.0, gap)
		_ok(none[0].buildings[c].hp == hp, "control, switch off: the second is untouched")

	var R := _new(true)
	_aim(R, bi, 4.0)
	var snap = NetSnapshot.take(R)
	_run(R, bi)
	var h1: String = _hash(R)
	NetSnapshot.restore(R, snap)
	_run(R, bi)
	_ok(_hash(R) == h1, "after a rewind the same dash gives the same hash")
	_ok(_hash(on4[0]) == h1, "and so does a fresh match (two PCs)")
	_ok(_hash(off4[0]) != h1, "control: the hash sees it, the switch off differs")

	# The data's switch may be on (a trial tree turns it). The control above shows on and off differ.
	var said: bool = SimDepth.dashThrough()
	_ok(_hash(_one(null, bi, 4.0)[0]) == _hash((on4 if said else off4)[0]), "a setup that says nothing plays as the data's switch: %s" % ("on" if said else "off (today's hash)"))
	_ok(_hash(_one(false, bi, 3.0)[0]) == _hash(on3[0]), "the switch itself adds nothing to the state hash (the form below, on against off)")

	print("%d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
