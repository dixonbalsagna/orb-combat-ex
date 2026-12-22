extends "res://sim/world/tools/check_base.gd"
## The skid's trench by force (WorldTrench, data/biomes/trench.json; docs/world/trench.md). Ends on "TRENCH: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/trench_check.gd [-- --negative-control]
## Off: nothing differs (hash, the groove rule). On: the sizes are Game Design's table, by ground; a groove inside an older crater cuts down from its floor (QA's TR-8); a newer crater takes the groove under it with
## it, with no step; a skidding body's trench opens behind it and leaves its way as it was; the heap stays where it was on the planet when the course turns; a fought match digs trenches wider than one column. The negative control leaves the switch off in the "on" rows: they must fail.

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _mk(ai: bool, seed_: int = 7) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": ai, "p2": ai}, {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	return S


## The ground along the line from a to b, every `step` units.
func _line(S: SimState, a: float, b: float, step: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var x: float = a
	while x <= b + 0.001:
		out.append(WorldTerrain.groundY(S, SimWrap.wrap(x)))
		x += step
	return out


func _near(got: float, want: float, share: float) -> bool:
	return absf(got - want) <= want * share


## A crater on dry ground, then a trench across its floor: how far the floor's middle drops.
func _across() -> float:
	var S := _mk(false)
	var x: float = SimWrap.wrap(S.fighters[0].x + 3000.0)
	WorldCrater.dig(S, x, 6.0, S.fighters[0], "impact")
	var was: float = WorldTerrain.groundY(S, x)
	WorldCrater.carveSegment(S, SimWrap.wrap(x - 400.0), SimWrap.wrap(x + 400.0), 60.0, false, 0.0, 0.0, 96.0)
	var drop: float = was - WorldTerrain.groundY(S, x)
	SimCore.dispose(S)
	return drop


## One body thrown at flat dry ground, deg below level, followed to its stop. {skid, ticks, end, how, ahead: the most the ground under or ahead of it was lower than before the throw, wide: the widest trench record}.
func _throw(on_: bool, deg: float, tier: float, dry: bool = false) -> Dictionary:   # dry: nothing is dug by the slide, the body's way with no trench at all
	WorldTrench.setOn(on_)
	var body: Dictionary = WorldTrench.data().body
	var deep: float = float(body.depthBH)
	if dry:
		body["depthBH"] = 0.0
	var S := _mk(false)
	S.powerOn = true
	var by = S.fighters[0]
	var f = S.fighters[1]
	by.tier = tier
	by.power = 50.0
	var x: float = _flat(S)
	var a: float = deg_to_rad(deg)
	var speed: float = SimPower.speed(by, 1.0) * 0.8
	f.launchBy = by
	f.launchT = 1.0
	f.launchTier = tier
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.x = x
	f.y = WorldTerrain.groundY(S, x) + 2.0
	f.vx = speed * cos(a)
	f.vy = -speed * sin(a)
	f.slide = 0.0
	f.tumbleT = -1
	f.bounces = 0.0
	f.jContacts = 0
	f.jT = 0
	f.jLips = 0
	f.hopped = false
	f.stateT = 0.0
	var r := {"skid": false, "ticks": 0, "end": 0.0, "how": "", "ahead": 0.0, "wide": 0.0, "path": [], "ys": [], "next": []}
	for _t in range(900):
		var n0: int = S.storeN
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		r.ticks += 1
		var sliding: bool = f.state == "launched" and f.slide > 0.0 and f.tumbleT < 0
		if sliding:
			r.skid = true
			# what the grooves take from the columns his ground is read from: the two round him and the two a column ahead
			var c0: int = int(floor(SimWrap.wrap(f.x) / SimConst.COL))
			for c in [c0, c0 + 1, c0 + 2]:
				SimField.pointAt(S, float(c) * SimConst.COL)
				var qx: float = SimField.ox
				var qy: float = SimField.oy
				var qz: float = SimField.oz
				r.ahead = maxf(r.ahead, WorldStore.heightDeltaX(S, qx, qy, qz, -1, true, true) - WorldStore.heightDelta(S, qx, qy, qz))
		r.path.append(f.x)
		r.ys.append(f.y)
		r.next.append(WorldTerrain.groundY(S, SimWrap.wrap(f.x + SimConst.COL)))
		for k in range(n0, S.storeN):
			var o: int = k * WorldStore.STRIDE
			if int(S.store[o]) == WorldStore.KIND_TRENCH:
				r.wide = maxf(r.wide, S.store[o + 8])
		if f.state != "launched":
			break
	body["depthBH"] = deep
	r.end = f.x
	r.how = f.state
	SimCore.dispose(S)
	return r


## Flat dry ground with nothing standing on it, 12,000 units of it where there is such a place (else the flattest found).
func _flat(S: SimState) -> float:
	var best: float = S.fighters[0].x
	var least: float = 1.0e9
	for i in range(160):
		var x: float = SimWrap.wrap(float(i) * 640.0)
		if not WorldStructures.along(S, SimWrap.wrap(x - 900.0), SimWrap.wrap(x + 12000.0), 10.0).is_empty():
			continue
		var worst: float = 0.0
		var g: float = WorldTerrain.groundY(S, x)
		for k in range(-6, 94):
			var xk: float = SimWrap.wrap(x + 128.0 * float(k))
			if WorldTerrain.seaAt(S, xk):
				worst = 1.0e9
				break
			var gk: float = WorldTerrain.groundY(S, xk)
			worst = maxf(worst, absf(gk - g))
			g = gk
		if worst < least:
			least = worst
			best = x
	return best


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	ok(WorldTrench.dataErrors().is_empty(), "trench.json loads (%s)" % ", ".join(WorldTrench.dataErrors()))

	print("off: as before")
	WorldTrench.setOn(false)
	var h0: String = WorldContact.dataHash()
	ok(WorldStore.combine(-100.0, -30.0, 0.0) == -100.0 and WorldStore.combine(20.0, -30.0, 0.0) == -10.0, "a groove inside dug ground takes the lower of the two, as before")
	var offDrop: float = _across()
	ok(offDrop < 30.0, "a 60-deep trench across a crater's floor drops it %.1f (QA's TR-8, as it is today)" % offDrop)

	print("on%s" % (": the negative control leaves it off" if control else ""))
	WorldTrench.setOn(not control)
	ok(WorldContact.dataHash() != h0, "the switch on is in a replay's data hash")
	ok(WorldStore.combine(-100.0, -30.0, 0.0) == -130.0 and WorldStore.combine(20.0, -30.0, 0.0) == -10.0, "a groove inside dug ground cuts down from its floor")
	var onDrop: float = _across()
	ok(onDrop > 54.0, "a 60-deep trench across a crater's floor drops it %.1f" % onDrop)

	# the table, on soil, full speed (section 1.9)
	var wide: Array = [3.1, 3.7, 4.6, 5.9]
	var deep: Array = [0.8, 1.2, 1.6, 2.2]
	var force: Array = [5.9, 12.0, 23.0, 45.0]
	var off: PackedStringArray = []
	for i in range(4):
		var w: float = 2.0 * WorldTrench.halfWidth(force[i], 1.0, "soil") / WorldTrench.BH
		var d: float = WorldTrench.depth(force[i], 1.0, "soil") / WorldTrench.BH
		off.append("%.2f x %.2f" % [w, d])
		var least: float = 2.0 * WorldTrench.SIDE * d / WorldTrench.maxSide() if WorldTrench.maxSide() > 0.0 else 0.0   # the side guard widens the two deepest
		if not (_near(w, maxf(wide[i], least), 0.08) and _near(d, deep[i], 0.08)):
			ok(false, "force %.1f: %.2f x %.2f body heights, the table says %.1f x %.1f" % [force[i], w, d, wide[i], deep[i]])
	ok(true, "soil, forces 5.9, 12, 23, 45: %s" % ", ".join(off))
	ok(_near(WorldTrench.halfWidth(12.0, 0.0, "soil"), 0.667 * WorldTrench.halfWidth(12.0, 1.0, "soil"), 0.01) and _near(WorldTrench.depth(12.0, 0.0, "soil"), 0.5 * WorldTrench.depth(12.0, 1.0, "soil"), 0.01), "it narrows to two thirds and halves its depth as the body stops")
	ok(_near(WorldTrench.halfWidth(3.0, 1.0, "rock"), 0.8 * WorldTrench.halfWidth(3.0, 1.0, "soil"), 0.01) and _near(WorldTrench.depth(23.0, 1.0, "sand"), 0.5 * WorldTrench.depth(23.0, 1.0, "soil"), 0.01) and WorldTrench.depth(200.0, 1.0, "ice") <= 0.3 * WorldTrench.BH + 0.001 and WorldTrench.depth(2000.0, 1.0, "soil") <= 4.5 * WorldTrench.BH + 0.001, "rock is narrower, sand shallower, ice scarcely cut, and nothing passes 4.5 body heights")
	ok(WorldTrench.feetDepth(4.0, "rock") == 0.0 and WorldTrench.feetDepth(4.0, "paving") == 0.0 and WorldTrench.feetDepth(4.0, "soil") == 0.2 * WorldTrench.BH and WorldTrench.feetDepth(4.0, "sand") == 2.0 * WorldTrench.feetDepth(4.0, "soil") and WorldTrench.feetDepth(1.0, "soil") < 2.0 and WorldTrench.feetHalfWidth(4.0, "sand") > WorldTrench.feetHalfWidth(1.0, "sand"), "feet pushed back: a scuff by form, none on rock or paving, twice on sand")

	# no side of a body's trench, of its end against the heap, or of a feet scuff rises faster than the guard, over any run
	var worst: float = 0.0
	for look in WorldGround.LOOKS:
		for F in [3.0, 5.9, 12.0, 23.0, 45.0, 120.0, 400.0]:
			for ratio in [0.0, 0.5, 1.0]:
				worst = maxf(worst, WorldTrench.SIDE * WorldTrench.depth(F, ratio, look) / WorldTrench.halfWidth(F, ratio, look))
			var hp: Array = WorldTrench.heap(F, look)
			worst = maxf(worst, WorldTrench.SIDE * hp[1] / hp[0])
			if hp[2] - hp[0] < -0.001:
				worst = 99.0   # the heap starts behind the body, inside the trench's end ramp: the two would add
		for tier in [1.0, 2.0, 3.0, 4.0]:
			worst = maxf(worst, WorldTrench.SIDE * WorldTrench.feetDepth(tier, look) / WorldTrench.feetHalfWidth(tier, look))
	ok(worst <= 0.951, "the steepest side anywhere rises %.2f: under the 1.0 at which a skid stops dead" % worst)

	# a newer crater over an older trench takes it, with no step
	var A := _mk(false)
	var B := _mk(false)
	var x: float = SimWrap.wrap(A.fighters[0].x - 3000.0)
	WorldCrater.carveSegment(A, SimWrap.wrap(x - 1500.0), SimWrap.wrap(x + 1500.0), 100.0, false, 0.0, 0.0, 150.0)
	WorldCrater.dig(A, x, 40.0, A.fighters[0], "impact")
	WorldCrater.dig(B, x, 40.0, B.fighters[0], "impact")
	var la: PackedFloat64Array = _line(A, x - 1400.0, x + 1400.0, 4.0)
	var lb: PackedFloat64Array = _line(B, x - 1400.0, x + 1400.0, 4.0)
	var mid: int = la.size() / 2
	var step: float = 0.0
	for i in range(1, la.size()):
		step = maxf(step, absf((la[i] - lb[i]) - (la[i - 1] - lb[i - 1])))
	ok(absf(la[mid] - lb[mid]) < 0.5 and absf(la[2] - lb[2]) > 20.0 and step < 8.0, "a newer crater over a trench: its middle is the crater's alone (off by %.2f), the trench stays outside it (%.0f), and the two meet with no step (%.2f a 4 units)" % [absf(la[mid] - lb[mid]), absf(la[2] - lb[2]), step])
	SimCore.dispose(A)
	SimCore.dispose(B)

	# the heap stays on the planet
	var H := _mk(false)
	var hx: float = SimWrap.wrap(H.fighters[0].x + 2500.0)
	var n0: int = H.storeN
	var made: bool = WorldCrater.slideHeap(H, hx, 1.0, 150.0, 60.0, 112.5)
	var at: float = SimWrap.wrap(hx + 0.75 * 150.0)
	SimField.pointAt(H, at)
	var q: Array = [SimField.ox, SimField.oy, SimField.oz]
	var tall: float = WorldStore.heightDelta(H, q[0], q[1], q[2])
	SimSwing._applyTurn(H.frame, H.fighters[0].x, 30.0)
	ok(made and H.storeN == n0 + 1 and int(H.store[n0 * WorldStore.STRIDE]) == WorldStore.KIND_HEAP and tall > 40.0 and absf(WorldStore.heightDelta(H, q[0], q[1], q[2]) - tall) < 0.01, "the heap is a record, %.0f high, and is where it was after a 30 degree turn" % tall)
	SimCore.dispose(H)

	# thrown bodies: the trench opens behind the body and does not change its way (Combat's finding, 21 December)
	var ahead: float = 0.0
	var tickOff: int = 0
	var endOff: float = 0.0
	var kinds: bool = true
	var thrown: float = 0.0
	var skids: int = 0
	for tier in [1.0, 2.0, 3.0, 4.0]:
		for deg in [15.0, 30.0, 45.0, 60.0]:
			var was: Dictionary = _throw(true, deg, tier, true)
			var now: Dictionary = _throw(not control, deg, tier)
			var today: Dictionary = _throw(false, deg, tier)
			if not now.skid:
				continue
			skids += 1
			ahead = maxf(ahead, now.ahead)
			tickOff = maxi(tickOff, absi(int(now.ticks) - int(was.ticks)))
			endOff = maxf(endOff, absf(SimWrap.sdx(float(was.end), float(now.end))))
			kinds = kinds and now.how == was.how
			thrown = maxf(thrown, now.wide)
			print("  note: tier %d at %d degrees: %d ticks to %.0f (nothing dug: %d to %.0f; today: %d to %.0f), trench half width %.0f" % [int(tier), int(deg), now.ticks, now.end, was.ticks, was.end, today.ticks, today.end, now.wide])
			for t in range(mini(now.path.size(), today.path.size())):
				if absf(SimWrap.sdx(float(now.path[t]), float(today.path[t]))) > 0.01:
					print("        parts from today's way at tick %d: y %.1f, ground a column ahead %.1f (today's: %.1f, %.1f)" % [t, now.ys[t], now.next[t], today.ys[t], today.next[t]])
					break
	WorldTrench.setOn(not control)
	ok(skids >= 8 and ahead < 0.01, "a skidding body reads no groove: what grooves take from the ground round and ahead of it is %.2f at most (%d skids)" % [ahead, skids])
	ok(skids >= 8 and tickOff == 0 and endOff < 0.5 and kinds, "a skid with the trench on goes as it would with nothing dug (at most %d ticks and %.1f units apart, ends alike: %s)" % [tickOff, endOff, str(kinds)])
	ok(skids >= 8 and thrown > 1.5 * SimConst.COL, "thrown bodies dig trenches wider than one column (half width %.0f)" % thrown)

	# fought matches: the skids computer players really make (three seeds, 90 s each)
	var fought: int = 0
	var widest: float = 0.0
	var force_: float = 0.0
	var records: int = 0
	for sd in [7, 3, 11]:
		var M := _mk(true, sd)
		for t in range(5400):
			var n0m: int = M.storeN
			SimCore.step(M)
			M.out.fx.clear()
			var skidding: bool = false
			for ft in M.fighters:
				if ft.state == "launched" and ft.slide > 0.0 and ft.tumbleT < 0 and not ft.slideFeet:
					skidding = true
					force_ = maxf(force_, ft.slideE)
			if not skidding:
				continue
			fought += 1
			for k in range(n0m, M.storeN):
				var o: int = k * WorldStore.STRIDE
				if int(M.store[o]) == WorldStore.KIND_TRENCH:
					records += 1
					widest = maxf(widest, M.store[o + 8])
		SimCore.dispose(M)
	print("  note: fought: %d ticks of skidding (not on feet), %d trench records on them, widest half width %.0f, hardest landing force %.2f" % [fought, records, widest, force_])
	ok(fought > 0 and records > 0 and widest > 1.5 * SimConst.COL, "a fought match's skids dig trenches wider than one column")

	WorldTrench.setOn(false)
	print("TRENCH: %d check(s) failed" % bad)
	end_check(0 if bad == 0 else 1)
