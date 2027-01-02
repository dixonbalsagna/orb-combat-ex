extends "res://sim/world/tools/check_base.gd"
## The skid's trench by force (WorldTrench, data/biomes/trench.json; docs/world/trench.md). Ends on "TRENCH: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/trench_check.gd [-- --negative-control]
## Off: nothing differs (hash, the groove rule). On: the sizes are Game Design's table, by ground; a groove inside an older crater cuts down from its floor (QA's TR-8); a newer crater takes the groove under it with
## it, with no step; a skidding body's trench opens behind it and leaves its way as it was; the heap stays where it was on the planet when the course turns; a fought match digs trenches wider than one column. The negative control leaves the switch off in the "on" rows: they must fail.

var _size: String = "big" if "--size=big" in OS.get_cmdline_user_args() else "medium"
var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _mk(ai: bool, seed_: int = 7) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": ai, "p2": ai}, {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": _size})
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
	var stay: bool = bool(WorldTrench.data().stayDown)
	WorldTrench.data()["stayDown"] = false   # these rows ask what the grooves do to the body; stayDown has its own, below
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
	var r := {"skid": false, "ticks": 0, "end": 0.0, "how": "", "ahead": 0.0, "wide": 0.0, "path": [], "ys": [], "next": [], "slid": 0.0, "where": "", "steep": 0.0}
	var way: int = 1
	var held: bool = false   # he was sliding on the ground last tick too
	for _t in range(900):
		var at0: float = f.x
		var n0: int = S.storeN
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		r.ticks += 1
		var sliding: bool = f.state == "launched" and f.slide > 0.0 and f.tumbleT < 0
		if sliding:
			r.skid = true
			if held:
				r.slid += absf(SimWrap.sdx(at0, f.x))
			# what the grooves take from the columns his ground is read from: the two round him and the two a column ahead
			var c0: int = int(floor(SimWrap.wrap(f.x) / SimConst.COL))
			if SimWrap.sdx(at0, f.x) != 0.0:
				way = 1 if SimWrap.sdx(at0, f.x) > 0.0 else -1
			for c in ([c0, c0 + 1, c0 + 2] if way > 0 else [c0 + 1, c0, c0 - 1]):   # ahead is the way he is going
				SimField.pointAt(S, float(c) * SimConst.COL)
				var qx: float = SimField.ox
				var qy: float = SimField.oy
				var qz: float = SimField.oz
				var cut: float = WorldStore.heightDeltaX(S, qx, qy, qz, -1, true, true) - WorldStore.heightDelta(S, qx, qy, qz)
				if cut > r.ahead:
					r.ahead = cut
					r.where = "tick %d, column %d from his (his x %.1f, last tick %.1f, touch %.1f)" % [_t, c - c0, f.x, at0, f.slideX0]
		r.path.append(f.x)
		r.ys.append(f.y)
		r.next.append(WorldTerrain.groundY(S, SimWrap.wrap(f.x + SimConst.COL)))
		held = sliding
		for k in range(n0, S.storeN):
			var o: int = k * WorldStore.STRIDE
			if int(S.store[o]) == WorldStore.KIND_TRENCH:
				r.steep = maxf(r.steep, WorldTrench.SIDE * S.store[o + 7] / maxf(1.0, S.store[o + 8]))
				r.wide = maxf(r.wide, S.store[o + 8])
		if f.state != "launched":
			break
	body["depthBH"] = deep
	WorldTrench.data()["stayDown"] = stay
	r.end = f.x
	r.how = f.state
	SimCore.dispose(S)
	return r


## A match begun as the game begins one: World's baked start on `planet`, the entrance skipped, so both stand in the hole they landed in. intro false: the same
## ground with no holes.
func _entry(planet: int, intro = "skip") -> SimState:
	WorldStarts.data()["enabled"] = true
	var su: Dictionary = {"horde": false, "intro": "skip", "planet": planet, "touch": 3, "planetGen": 3, "planetSize": _size}
	su["intro"] = intro
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	for _k in range(1200):
		if S.intro == null or S.intro.left <= 0:
			break
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	return S


## The fighter thrown along the ground from x, the way `way`, at `tier` (the throw's own vector: DirLaunch.throwDir), followed to its stop. {up: the highest he got over the
## ground after touching it, apex: the highest over where he began, len: the distance from the touch, trench: the length the slide's trench covers, how, v: the speed it ended at}.
var _unjudged: Dictionary = {}   # entrance throws the stay-down rule lets go, by way and tier


func _send(S: SimState, x: float, way: float, tier: float, mark: bool, v: Array = [], lift: float = 0.0) -> Dictionary:
	var by = S.fighters[0]
	var f = S.fighters[1]
	by.tier = tier
	by.power = 50.0
	S.powerOn = true
	f.x = x
	f.y = (WorldContact.aroundY(S, x) + lift) if lift > 0.0 else WorldTerrain.groundY(S, x)   # lift: let go in the air, that far above the ground around
	if v.is_empty():
		v = DirLaunch.throwDir(S, f, way, 20.0, by)
	var speed: float = SimPower.speed(by, 1.0)
	f.launchBy = by
	f.launchT = WorldSlide.launchTravel(float(v[0]) * way, float(v[1]))
	f.launchTier = tier
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.vx = speed * float(v[0]) * way * f.launchT
	f.vy = speed * float(v[1])
	f.slide = 0.0
	f.tumbleT = -1
	f.bounces = 0.0
	f.jContacts = 0
	f.jT = 0
	f.jLips = 0
	f.hopped = false
	f.stateT = 0.0
	f.aimB = -1
	f.splashed = PackedInt32Array([WorldBrunt.MARK_THROWN] if mark else [])
	var y0: float = f.y
	var n0: int = S.storeN
	var r: Dictionary = {"up": 0.0, "apex": 0.0, "len": 0.0, "trench": 0.0, "how": "", "v": 0.0, "end": Vector2.ZERO, "over": 0.0, "hopped": 0, "under": 0.0, "underT": 0, "wetFirst": false, "path": [], "down": [], "rise": 0.0}
	var touch: float = NAN
	var leftY: float = NAN   # where he last left the ground
	for _t in range(900):
		var was: float = f.slide
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		for e9 in S.out.fx:
			if String(e9.type) == "left_ground" and not r.has("offD"):   # the trench's depth where he first left, by the rule's own sum
				r["offD"] = WorldTrench.depth(f.slideE, Vector2(f.vx, f.vy).length() / maxf(1.0, sqrt(f.slideE) * WorldTrench.SPEED_REF), WorldContact.lookAt(S, f.x)) / 75.0
				r["offX"] = f.x
				r["offC"] = String(e9.cause)   # "bounce" and "glance" never ask the stay-down rule
				var asked: bool = r["offC"] != "bounce" and r["offC"] != "glance"
				r["offOver"] = asked and (WorldContact.stayWhy == "over" or (WorldContact.stayWhy == "not held" and WorldContact.stayMode == WorldContact.TUMBLE))   # over by its own sum, or tumbling: the rule holds only skids
				r["offRule"] = ("%s, hop %.2f over trench %.2f bh" % [WorldContact.stayWhy, WorldContact.stayGap / 75.0, WorldContact.stayDeep / 75.0]) if asked and WorldContact.stayWhy == "over" else (WorldContact.stayWhy if asked else "rule not asked")   # the two figures are this leave's only when it got as far as the sum
		S.tick += 1
		for e in S.out.fx:
			if String(e.type) == "bounce" and String(e.get("surface")) == "water" and is_nan(touch):
				r["wetFirst"] = true
			if String(e.type) == "journey_end":
				r.how = String(e.kind)
				r.v = was
		if f.slide > 0.0 and is_nan(touch):
			touch = f.x
		if not is_nan(touch):
			r.up = maxf(r.up, (f.y - WorldTerrain.groundY(S, f.x)) / 75.0)
		r.apex = maxf(r.apex, (f.y - y0) / 75.0)
		var deep_: float = (WorldTerrain.groundY(S, f.x) - f.y) / 75.0   # how far under the ground as it is drawn
		if deep_ > 0.08:
			r.under = maxf(r.under, deep_)
			r.underT += 1
		r.path.append(Vector2(f.x, f.y))
		r.down.append(f.state == "launched" and f.slide > 0.0)
		for e4 in S.out.fx:
			if String(e4.type) == "left_ground":
				leftY = f.y
			elif String(e4.type) == "land":
				leftY = NAN
		if not is_nan(leftY):
			r.rise = maxf(r.rise, (f.y - leftY) / 75.0)
		if not is_nan(touch):
			r.over = maxf(r.over, (f.y - WorldContact.aroundY(S, f.x)) / 75.0)
		for e2 in S.out.fx:
			if String(e2.type) == "left_ground":
				r.hopped += 1
		if f.state != "launched":
			break
	r.len = 0.0 if is_nan(touch) else absf(SimWrap.sdx(touch, f.x)) / 75.0
	r.end = Vector2(f.x, f.y)
	for k in range(n0, S.storeN):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_TRENCH and S.store[o + 8] > SimConst.COL + 0.5:
			var d := Vector3(S.store[o + 1] - S.store[o + 4], S.store[o + 2] - S.store[o + 5], S.store[o + 3] - S.store[o + 6])
			r.trench += 2.0 * asin(minf(1.0, d.length() * 0.5)) * SimField.R / 75.0
	return r


func _good(r: Dictionary) -> bool:
	return r.len > 1.0 and r.up <= 5.0 and r.trench >= r.len / 3.0 and not (r.how == "wall" and r.v > 900.0)


## The turned throw's own bar: it goes on, its trench with it, is not thrown up, and does not end at a wall at speed.
func _through(r: Dictionary) -> bool:
	return r.len > 10.0 and r.trench >= r.len / 3.0 and r.rise <= 1.0 and not (r.how == "wall" and r.v > 900.0)


## The first turn of the ring about `at` whose line has no step the wall rule would stop a slide at, on the undug ground from x for `reach` units. Chosen by the ground alone, never by how a
## throw ends. 0 when no turn tried has one (the row then fails and says so).
func _clearTurn(planet: int, x: float, at: float, reach: float) -> float:
	var G := _entry(planet, false)
	var laid = G.frame.copy()
	var found: float = 0.0
	for deg in [20.0, -20.0, 30.0, -30.0, 45.0, -45.0]:
		G.frame = laid.copy()
		SimSwing._applyTurn(G.frame, at, deg)
		var steep: float = 0.0
		for i in range(int(reach / 32.0)):
			var u: float = SimWrap.wrap(x + 32.0 * float(i))
			steep = maxf(steep, (WorldTerrain.groundY(G, SimWrap.wrap(u + 32.0)) - WorldTerrain.groundY(G, u)) / 32.0)
		print("  note: the ring turned %.0f degrees: the steepest rise ahead %.2f (the wall rule: over %.2f)%s" % [deg, steep, WorldContact.K_WALL, "" if steep <= 0.9 * WorldContact.K_WALL else ", refused"])
		if steep <= 0.9 * WorldContact.K_WALL:
			found = deg
			break
	SimCore.dispose(G)
	return found


## A throw out of shallow water skips off it before it first touches the ground (Combat, 22 December 2026; docs/combat/pending/water-skip/). The skip counted as its first contact, so no landing force was
## taken where it came down and nothing was dug. QA's three places on planet 4, both ways, tiers 2 to 4.
func _skip() -> void:
	WorldTrench.setOn(true)
	var T: Dictionary = WorldTrench.data().thrown
	var P: Dictionary = WorldTrench.data().plow
	var was: Array = [bool(T.enabled), bool(P.enabled)]
	T["enabled"] = true
	P["enabled"] = true
	var skipped: int = 0
	var marked: int = 0
	var rows: String = ""
	# the stage: today's planets in turn (planet 4's line has no sea on some builds) until enough sends have skipped off water; none leaves the row red
	for pl in [4, 7, 5, 9, 3, 11]:
		if skipped >= 3:
			break
		var S0: SimState = SimCore.createSim()
		SimCore.newMatch(S0, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": pl, "touch": 3, "planetGen": 3, "planetSize": _size})
		var shores: Array = []   # [x, way]: water with dry ground a little way on, found on whatever planet 4 is, so the row does not hang on where one sea lies
		for i in range(int(SimConst.W / 160.0)):
			var sx: float = float(i) * 160.0
			for way in [1.0, -1.0]:
				if WorldTerrain.seaAt(S0, sx) and not WorldTerrain.seaAt(S0, SimWrap.wrap(sx + way * 640.0)) and (shores.is_empty() or absf(SimWrap.sdx(shores[-1][0], sx)) > 1200.0):
					shores.append([sx, way])
		SimCore.dispose(S0)
		for s in shores:
			for t in [2.0, 3.0, 4.0]:
				if skipped >= 12:
					break
				var S: SimState = SimCore.createSim()
				SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": pl, "touch": 3, "planetGen": 3, "planetSize": _size})
				var r: Dictionary = _send(S, s[0], s[1], t, not control, [], maxf(0.0, WorldWater.SEA_LEVEL - WorldContact.aroundY(S, s[0])) + 150.0)   # let go over the water: from the bed it never touched the surface   # (the control: not marked as thrown, so it is as every other knockback)
				if r.wetFirst and r.len >= 2.0:   # it skipped, then came down and slid at least two body lengths
					var share: float = 0.0   # the best groove under its way against the full trench of the ground it is on (ice takes a quarter of soil's)
					for i in r.path.size():
						if r.down[i]:
							var full: float = float(WorldTrench.thrownFloor(t, str(WorldContact.lookAt(S, r.path[i].x)))[1])
							share = maxf(share, WorldContact._grooveAt(S, r.path[i].x) / maxf(1.0, full))
					var j6: int = r.down.find(true)
					var p6: Vector2 = r.path[j6] if j6 >= 0 else Vector2.ZERO
					if j6 >= 0 and WorldWater.depthAt(S, p6.x) > 0.0 and str(WorldContact.lookAt(S, p6.x)) == "frost" and (WorldTerrain.groundY(S, SimWrap.wrap(p6.x + 32.0 * s[1])) - WorldTerrain.groundY(S, p6.x)) / 32.0 >= 0.6:
						print("      unjudged: x %.0f way %+.0f tier %.0f starts its slide under water on a steep frost bank (%.0f deep, %.0f%% groove)" % [s[0], s[1], t, WorldWater.depthAt(S, p6.x), 100.0 * share])
					else:
						skipped += 1
						marked += 1 if share >= 0.45 else 0
					rows += " x%.0f%+.0ft%.0f:%.0f/%.0f%%" % [s[0], s[1], t, r.len, 100.0 * share]
				SimCore.dispose(S)
		print("      stage: planet %d (medium): %d shore(s), %d send(s) skipped off water so far" % [pl, shores.size(), skipped])
	T["enabled"] = was[0]
	P["enabled"] = was[1]
	print("  note: skipped off water, then slid (spot, way, tier: bh slid / deepest groove under its way, of that ground's full trench):%s" % rows)
	ok(skipped >= 3 and marked == skipped, "a throw that skips off water and then lands takes its landing force there: it leaves a trench (%d of %d)" % [marked, skipped])


## The highest ground of the hole at `at` as it was dug (its lip), and how far over that a run's path went while near it, bh.
func _lip(S: SimState, at: float) -> float:
	var top: float = -1.0e9
	for k in range(-150, 151):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(at + 10.0 * float(k))))
	return top


func _overLip(r: Dictionary, at: float, lip: float) -> float:
	var over: float = 0.0
	for p in r.path:
		if absf(SimWrap.sdx(at, p.x)) < 1500.0:
			over = maxf(over, (p.y - lip) / 75.0)
	return over


## trench.json plow (Game Design, rulings-2026-12-22.md, "Holes in the way of a throw").
func _plow() -> void:
	WorldTrench.setOn(true)
	var P: Dictionary = WorldTrench.data().plow
	var was: bool = bool(P.enabled)
	P["enabled"] = not control
	var row: Array = []
	for on_ in [true, false]:
		P["enabled"] = on_ and not control
		var good: int = 0
		var high: int = 0
		var all: String = ""
		var free: int = 0   # (EP) left with a hop higher than the trench is deep there: the rule lets him go, not judged
		var low: int = 0
		for way in [1.0, -1.0]:
			for t in [1.0, 2.0, 3.0, 4.0]:
				var S := _entry(7)
				var r: Dictionary = _send(S, S.fighters[1].x, way, t, true)
				var off: bool = r.has("offD")
				if off:
					print("  note: entrance throw way %+.0f tier %.0f leaves at x %.0f: hop %.1f bh, trench there %.1f bh: %s" % [way, t, r.offX, r.up, r.offD, ("not judged" if r.offOver else "UNDER the depth") + " (" + r.offC + "; the rule: " + r.offRule + ")"])
				free += 1 if off and r.offOver else 0
				if on_ and off and r.offOver:
					_unjudged["%+.0f %.0f" % [way, t]] = true
				low += 1 if off and not r.offOver else 0
				good += 1 if _good(r) and not (off and r.offOver) else 0
				high += 1 if r.up > 5.0 else 0
				all += " %.0f/%.0f/%.1f/%.2f:%d" % [r.len, r.trench, r.up, r.under, r.underT]
				SimCore.dispose(S)
		row.append([good, high, free, low])
		print("  note: from the entrance's hole on planet 7, plow %s (slid/trench/up bh, under the drawn ground bh:ticks):%s" % ["on" if on_ else "off", all])
	ok(row[0][0] + row[0][2] == 8 and row[0][2] <= 2 and row[0][3] == 0, "begun as the game begins, a throw from the entrance's hole skids and leaves its trench, both ways at every tier (%d judged good, %d not judged, %d left under the trench's depth)" % [row[0][0], row[0][2], row[0][3]])
	ok(row[1][1] >= 4, "the row sees the fault: with plow off the same throws fly off the hole's side (%d of 8 over 5 bh up)" % row[1][1])
	P["enabled"] = not control

	# a full hit's hole in soil, and one twice as deep as the throw goes through. Staged on the level stretch the check finds (_flat), not at the baked start: the planet change
	# moved the ground there, and these rows are of the hole, not of the slope beyond it
	# (29 December, EP) level ALONG the throw: over its first 1,500 units the ground differs by at most 40. A slope here is the ground's answer, not the rule's.
	var level: float = -1.0
	var on: int = 7   # the planet the stretch is on: the first of these that has one
	var tried: int = 0
	var spread: float = 0.0
	var height: float = 0.0
	var used: Array = []
	# (EP) high over the sea as well, or a full hit's hole goes under sea level and fills: the unevenness gives before the height does
	for want in [[40.0, 600.0], [80.0, 600.0], [80.0, 300.0]]:
		if level >= 0.0:
			break
		for planet in [7, 4, 5, 9]:
			var Q := _entry(planet, false)
			for i in range(0, SimConst.NC, 25):
				var x: float = float(i) * SimConst.COL
				if not WorldStructures.along(Q, SimWrap.wrap(x - 900.0), SimWrap.wrap(x + 6000.0), 10.0).is_empty():
					continue
				tried += 1
				var lo: float = 1.0e12
				var hi: float = -1.0e12
				var wet: bool = false
				for k in range(0, 61):
					var xk: float = SimWrap.wrap(x + 25.0 * float(k))
					wet = wet or WorldTerrain.seaAt(Q, xk) or WorldWater.depthAt(Q, xk) > 0.0
					var g: float = WorldTerrain.groundY(Q, xk)
					lo = minf(lo, g)
					hi = maxf(hi, g)
				if not wet and hi - lo <= float(want[0]) and lo - WorldWater.SEA_LEVEL >= float(want[1]):
					level = x
					on = planet
					spread = hi - lo
					height = lo - WorldWater.SEA_LEVEL
					used = want
					break
			SimCore.dispose(Q)
			if level >= 0.0:
				break
	print("  full-hit stage: planet %d x %.0f, ground differs by %.0f over 1,500 units, %d places tried" % [on, level, spread, tried])
	print("  full-hit stage: lowest ground %.0f over the sea; asked (unevenness, height) %s" % [height, str(used)])
	if level < 0.0:
		print("  full-hit stage: NO place is level to 80 and 300 over the sea for 1,500 units on planets 7, 4, 5, 9")
	ok(level >= 0.0, "the staging: a level stretch for the full-hit rows (planet %d, x %.0f)" % [on, level])
	for t in [1.0, 2.0, 3.0, 4.0]:
		if level < 0.0:
			break
		var K := _entry(on, false)
		K.fighters[0].tier = t
		var x: float = level
		var way: float = 1.0
		var E: float = WorldCrater.impactEnergy(SimPower.speed(K.fighters[0], 1.0), t, K)
		var at: float = SimWrap.wrap(x + way * 375.0)
		var flat_: Dictionary = _send(K, x, way, t, true)
		SimCore.dispose(K)
		var res: Array = []
		for from in [at, x]:   # from inside the hole, and from 5 bh before its middle
			var H := _entry(on, false)
			H.fighters[0].tier = t
			var g0: float = WorldTerrain.groundY(H, at)
			WorldCrater.dig(H, at, E, H.fighters[0], "impact")
			var deep: float = (g0 - WorldTerrain.groundY(H, at)) / 75.0
			res.append([_send(H, from, way, t, true), deep])
			SimCore.dispose(H)
		var td: float = WorldTrench.depth(WorldCrater.impactEnergy(SimPower.speed(_byTier(t), 1.0), t, null), 1.0, "soil") / 75.0
		ok(_good(res[0][0]) and _good(res[1][0]) and res[0][0].trench >= 0.66 * flat_.trench and res[1][0].trench >= 0.66 * flat_.trench,
			"tier %.0f: a full hit's hole (%.1f bh, the throw goes through %.1f) is gone through from inside and from 5 bh before: slid %.0f and %.0f bh, trench %.0f and %.0f (flat %.0f), up %.1f and %.1f" % [t, res[0][1], float(P.holeShare) * td, res[0][0].len, res[1][0].len, res[0][0].trench, res[1][0].trench, flat_.trench, res[0][0].up, res[1][0].up])

	# a hole twice as deep as the throw goes through, with a side it can ride
	for t in [2.0, 3.0]:
		var H := _entry(7, false)
		H.fighters[0].tier = t
		var x: float = H.fighters[1].x
		var way: float = 1.0 if SimWrap.sdx(H.fighters[0].x, x) >= 0.0 else -1.0
		var E: float = WorldCrater.impactEnergy(SimPower.speed(H.fighters[0], 1.0), t, H)
		var at: float = SimWrap.wrap(x + way * 600.0)
		var g0: float = WorldTerrain.groundY(H, at)
		var through: float = float(P.holeShare) * WorldTrench.depth(E, 1.0, "soil") / 75.0
		WorldCrater.dig(H, at, E * 8.0, H.fighters[0], "impact")
		var deep: float = (g0 - WorldTerrain.groundY(H, at)) / 75.0
		var lip: float = _lip(H, at)
		var r: Dictionary = _send(H, x, way, t, true)
		SimCore.dispose(H)
		var over: float = _overLip(r, at, lip)
		ok(deep > 1.3 * through and over <= 3.0 and r.len > 10.0 and r.trench >= r.len / 3.0 and not (r.how == "wall" and r.v > 900.0),
			"tier %.0f: out of a hole too deep to go through (%.1f bh against %.1f) he flies on, not up: %.1f bh over the lip at the most, slid %.0f bh, trench %.0f, left the ground %d time(s)" % [t, deep, through, over, r.len, r.trench, r.hopped])

	# the throw's angle at the release asks the same table
	for t in [1.0, 3.0]:
		var H := _entry(7, false)
		H.fighters[0].tier = t
		var x: float = H.fighters[1].x
		var way: float = 1.0 if SimWrap.sdx(H.fighters[0].x, x) >= 0.0 else -1.0
		var E: float = WorldCrater.impactEnergy(SimPower.speed(H.fighters[0], 1.0), t, H)
		var flat_: Array = DirLaunch.throwDir(H, H.fighters[1], way, 20.0, H.fighters[0])
		WorldCrater.dig(H, x, E, H.fighters[0], "impact")
		var in_: Array = DirLaunch.throwDir(H, H.fighters[1], way, 20.0, H.fighters[0])
		WorldCrater.dig(H, x, E * 8.0, H.fighters[0], "impact")
		var was6: bool = WorldContact.K_THROWBEFORE
		var D6 = H.fighters[1]
		var on6x: float = SimWrap.wrap(D6.x + way * float(DirStick.cfg().fullSend.groundThrow.slopeBh) * 75.0)
		var g6: float = WorldTerrain.groundY(H, D6.x)
		for on6 in [false, true]:
			WorldContact.K_THROWBEFORE = on6
			var aim6: Array = DirLaunch.throwDir(H, D6, way, 20.0, H.fighters[0])
			print("  BOTH angle tier %.0f, switch %s, in bh from the ground underfoot: the thrown one's x answers %+.2f (ground +0.00, hole %.2f); the other point answers %+.2f (ground %+.2f, hole %.2f); aim (%.3f, %.3f)" % [t, "on" if on6 else "off", (WorldContact.throwGround(H, D6, D6.x, H.fighters[0]) - g6) / 75.0, WorldContact._holeAt(H, D6.x) / 75.0, (WorldContact.throwGround(H, D6, on6x, H.fighters[0]) - g6) / 75.0, (WorldTerrain.groundY(H, on6x) - g6) / 75.0, WorldContact._holeAt(H, on6x) / 75.0, aim6[0], aim6[1]])
		WorldContact.K_THROWBEFORE = was6
		var deep_: Array = DirLaunch.throwDir(H, H.fighters[1], way, 20.0, H.fighters[0])
		P["enabled"] = false
		var today: Array = DirLaunch.throwDir(H, H.fighters[1], way, 20.0, H.fighters[0])
		P["enabled"] = not control
		ok(absf(in_[0] - flat_[0]) < 0.01 and absf(in_[1] - flat_[1]) < 0.01 and deep_ == today and not is_equal_approx(deep_[1], flat_[1]),
			"tier %.0f: a hole the throw goes through doesn't tip its angle (up %.3f, flat %.3f); a deeper one does, as today (up %.3f, today %.3f)" % [t, in_[1], flat_[1], deep_[1], today[1]])
		var lip: float = _lip(H, x)
		var r: Dictionary = _send(H, x, way, t, true)
		var over: float = _overLip(r, x, lip)
		print("  note: bottom of the deeper hole tier %.0f: hop %.1f bh, trench at take-off %s bh" % [t, r.up, str(r.get("offD", "never left"))])
		ok(r.len > 10.0 and r.trench >= r.len / 3.0 and over <= 3.0 and not (r.how == "wall" and r.v > 900.0),
			"tier %.0f: thrown from the bottom of that deeper hole: slid %.0f bh, trench %.0f, %.1f bh over the lip at the most (%s)" % [t, r.len, r.trench, over, r.how])
		SimCore.dispose(H)

	# the same throw with the hole on the strip's seam, after the ring has turned about it, and let go in the air over it
	for t in [2.0, 4.0]:
		var res: Array = []
		var turn: float = 0.0
		for arm in ["as laid", "seam", "turned", "air", "air, no hole", "turned, every rise a wall"]:
			if arm == "turned":
				turn = _clearTurn(on, level, SimWrap.wrap(level + 375.0), float(res[0].len) * 75.0 + 1125.0)
			var H := _entry(on, false)
			H.fighters[0].tier = t
			var x: float = level
			var way: float = 1.0
			var at: float = SimWrap.wrap(x + way * 375.0)
			var E: float = WorldCrater.impactEnergy(SimPower.speed(H.fighters[0], 1.0), t, H)
			if arm != "air, no hole":
				WorldCrater.dig(H, at, E, H.fighters[0], "impact")
			if arm.begins_with("turned"):   # a second crater along the old line, which the turn carries off it: the strip's list still has it on
				WorldCrater.dig(H, SimWrap.wrap(at + way * 1500.0), E, H.fighters[0], "impact")
			var fr = H.frame
			if arm == "seam":   # the same planet points, strip x counted from the hole: moved by whole columns, so the ground is read at the same places as laid
				var by_: float = floorf(at / SimConst.COL) * SimConst.COL
				SimField.begin(H, fr.seed, [fr.px, fr.py, fr.pz], [fr.tx, fr.ty, fr.tz], SimWrap.wrap(fr.x0 - by_))
				x = SimWrap.wrap(x - by_)
				at = SimWrap.wrap(at - by_)
				SimSwing._poses(H, true)   # the buildings at their new columns, as a turn of the game's leaves them
			elif arm.begins_with("turned"):   # the ring turned about the hole as the game turns it (and the buildings re-posed)
				SimSwing._applyTurn(H.frame, at, turn)
				SimSwing._poses(H, true)
			var kw: float = WorldContact.K_WALL
			if arm == "turned, every rise a wall":
				WorldContact.K_WALL = 0.05
			res.append(_send(H, at if arm.begins_with("air") else x, way, t, true, [], 150.0 if arm.begins_with("air") else 0.0))
			WorldContact.K_WALL = kw
			SimCore.dispose(H)
		ok(_good(res[1]) and absf(res[1].len - res[0].len) <= 1.0 and absf(res[1].trench - res[0].trench) <= 1.0,
			"tier %.0f: across the strip's seam the throw is the same: slid %.1f against %.1f bh, trench %.1f against %.1f" % [t, res[1].len, res[0].len, res[1].trench, res[0].trench])
		ok(turn != 0.0 and _through(res[2]),
			"tier %.0f: with the ring turned %.0f degrees since the hole was dug it still goes through and isn't thrown up: slid %.0f bh, trench %.0f, rose %.1f bh after leaving the ground" % [t, turn, res[2].len, res[2].trench, res[2].rise])
		ok(turn != 0.0 and not _through(res[5]), "control: tier %.0f: the same turned throw with every rise a wall fails that row (ended '%s' at speed %.0f after %.0f bh)" % [t, str(res[5].how), res[5].v, res[5].len])
		ok(res[3].len > 10.0 and res[3].trench >= 0.8 * res[4].trench and res[3].rise <= maxf(1.0, res[4].rise + 0.5) and not (res[3].how == "wall" and res[3].v > 900.0),
			"tier %.0f: let go in the air over the hole it does as over flat ground: slid %.0f and %.0f bh, trench %.0f and %.0f, rose %.1f and %.1f bh" % [t, res[3].len, res[4].len, res[3].trench, res[4].trench, res[3].rise, res[4].rise])
		print("  note: tier %.0f, turned: ended '%s' at speed %.0f" % [t, str(res[2].how), res[2].v])
		for k in [0, 2, 3]:
			print("  note: tier %.0f, %s: under the drawn ground %.2f bh at the most, for %d ticks" % [t, ["as laid", "seam", "turned", "air"][k], res[k].under, res[k].underT])

	# a skid that is no throw meets a hole as it always did
	var same: Array = []
	var vec: Array = []
	for on_ in [true, false]:
		P["enabled"] = on_
		var S2 := _entry(7)
		if vec.is_empty():
			vec = DirLaunch.throwDir(S2, S2.fighters[1], 1.0, 20.0, S2.fighters[0])
		var r2: Dictionary = _send(S2, S2.fighters[1].x, 1.0, 3.0, false, vec)
		same.append([r2.end, r2.len, r2.up])
		SimCore.dispose(S2)
	ok(same[0] == same[1], "a skid that is no throw goes the same with plow on and off (%s)" % str(same[0]))
	P["enabled"] = was
	WorldTrench.setOn(false)


## Throws that hop: what the body touched is cut, what it flew over is not, and the way is the same with and without the new cut. Read at every column from the first touch to the stop.
func _hops() -> void:
	WorldTrench.setOn(true)
	var T: Dictionary = WorldTrench.data().thrown
	var was: bool = bool(T.enabled)
	var bare: int = 0
	var aired: int = 0
	var hops: int = 0
	var moved: float = 0.0
	var other: int = 0
	var rows: String = ""
	for planet in [1, 2, 3, 7]:
		for way in [1.0, -1.0]:
			for t in [3.0, 4.0]:
				var runs: Array = []
				for on_ in [true, false]:
					T["enabled"] = on_ and not control
					var S := _entry(planet)
					var r: Dictionary = _send(S, S.fighters[1].x, way, t, true)
					if on_ and r.hopped > 0:
						var x0: float = S.fighters[1].slideX0
						# the stretches the body was down, as distances from the first touch: [from, to]
						var on_ground: Array = []
						var from_: float = -1.0
						for i in range(r.path.size()):
							var d: float = SimWrap.sdx(x0, r.path[i].x) * way
							if r.down[i] and from_ < 0.0:
								from_ = d
								if not on_ground.is_empty() and d - on_ground.back()[1] <= float(T.hopBH) * WorldTrench.BH:   # a hop run straight through: one stretch
									from_ = on_ground.pop_back()[0]
							elif not r.down[i] and from_ >= 0.0:
								on_ground.append([from_, maxf(from_, SimWrap.sdx(x0, r.path[i - 1].x) * way)])
								from_ = -1.0
						var end_: float = SimWrap.sdx(x0, r.end.x) * way
						if from_ >= 0.0:
							on_ground.append([from_, end_])
						var b0: int = 0
						var a0: int = 0
						var d: float = 0.0
						while d <= end_:
							var x: float = SimWrap.wrap(x0 + way * d)
							var cut: float = WorldContact._grooveAt(S, x) / WorldTrench.BH
							var inner: bool = on_ground.any(func(s_): return d >= s_[0] + 1.0 * WorldTrench.BH and d <= s_[1] - 3.0 * WorldTrench.BH)
							var near: bool = on_ground.any(func(s_): return d >= s_[0] - 2.0 * WorldTrench.BH and d <= s_[1] + 1.0 * WorldTrench.BH)
							if inner and cut < 0.1 and WorldContact._holeAt(S, x) <= 0.0:
								b0 += 1
							if not near and cut > 0.15:
								a0 += 1
							d += 2.0 * SimConst.COL
						hops += 1
						bare += b0
						aired += a0
						rows += " p%d %+.0f t%.0f: %d stretches, bare %d, under air %d;" % [planet, way, t, on_ground.size(), b0, a0]
					runs.append(r)
					SimCore.dispose(S)
				var A: Array = runs[0].path
				var B: Array = runs[1].path
				other += 0 if (A.size() == B.size() and runs[0].how == runs[1].how) else 1
				for i in range(mini(A.size(), B.size())):
					moved = maxf(moved, (A[i] - B[i]).length())
	T["enabled"] = was
	print("  note: throws that hop:" + rows)
	ok(hops > 0, "the rows see hops (%d of 16 throws left the ground)" % hops)
	ok(bare == 0, "a throw that hops: the ground it touched is cut (%d places bare)" % bare)
	ok(aired == 0, "... and nothing is dug under where it flew (%d places)" % aired)
	ok(moved <= 0.5 and other == 0, "... and its way is the same tick by tick with the deeper cut and without it (%.2f units apart at most, %d of 16 with another length or ending)" % [moved, other])


## All the way to the body (trench.json thrown; Game Design, ground-that-breaks.md 1.9): the real throw from the entrance's hole, both ways, tiers 1 to 4. The depth 3 bh short of the body (not where the trench
## ends), every bh from there back to 4 bh past the touch (a crater's ground left out: there the plow's own rule holds), level under the body, and the throw itself the same tick by tick as without the new cut.
func _allTheWay() -> void:
	WorldTrench.setOn(true)
	var T: Dictionary = WorldTrench.data().thrown
	var was: bool = bool(T.enabled)
	var rows: String = ""
	var short_: int = 0
	var thin: int = 0
	var under: float = 0.0
	var moved: float = 0.0
	var other: int = 0
	for way in [1.0, -1.0]:
		for t in [1.0, 2.0, 3.0, 4.0]:
			if _unjudged.has("%+.0f %.0f" % [way, t]):
				continue
			var runs: Array = []
			for on_ in [true, false]:
				T["enabled"] = on_ and not control
				var S := _entry(7)
				var r: Dictionary = _send(S, S.fighters[1].x, way, t, true)
				if on_:
					var x0: float = S.fighters[1].slideX0
					var run: float = SimWrap.sdx(x0, r.end.x) * way
					var at3: float = SimWrap.wrap(r.end.x - way * 3.0 * WorldTrench.BH)
					var want: float = float(WorldTrench.thrownFloor(t, WorldContact.lookAt(S, at3))[1])
					SimField.pointAt(S, at3)
					var got: float = WorldContact._grooveAt(S, at3) - WorldStore.cratersAt(S, SimField.ox, SimField.oy, SimField.oz)   # (measured from the ground around a crater, as the plow rules: its bowl counts, its rim is cut away)
					var low: float = 9.0
					var d: float = 4.0 * WorldTrench.BH
					while d <= run - 3.0 * WorldTrench.BH:
						var x: float = SimWrap.wrap(x0 + way * d)
						if WorldContact._holeAt(S, x) <= 0.0:
							var share: float = WorldContact._grooveAt(S, x) / float(WorldTrench.thrownFloor(t, WorldContact.lookAt(S, x))[1])
							low = minf(low, share)
							thin += 1 if share < 0.9 else 0
						d += WorldTrench.BH
					short_ += 1 if got < 0.9 * want else 0
					under = maxf(under, WorldContact._grooveAt(S, r.end.x) / WorldTrench.BH)
					rows += " %+.0f t%.0f %s run %.0f: %.2f of %.2f, under %.2f, least %.2f;" % [way, t, WorldContact.lookAt(S, at3), run / WorldTrench.BH, got / WorldTrench.BH, want / WorldTrench.BH, WorldContact._grooveAt(S, r.end.x) / WorldTrench.BH, low]
				runs.append(r)
				SimCore.dispose(S)
			var A: Array = runs[0].path
			var B: Array = runs[1].path
			other += 0 if (A.size() == B.size() and runs[0].how == runs[1].how) else 1
			for i in range(mini(A.size(), B.size())):
				moved = maxf(moved, (A[i] - B[i]).length())
	T["enabled"] = was
	print("  note: 3 bh before the body (bh), by way and tier:" + rows)
	ok(short_ == 0, "the real throw's trench is at least Game Design's end size 3 bh before the body, both ways, tiers 1 to 4 (%d short)" % short_)
	ok(thin == 0, "and every body height back from there to the scoop (%d places under 0.9 of it)" % thin)
	print("  note: end size and depth back are read on the %d judged throws of 8 (%d not judged)" % [8 - _unjudged.size(), _unjudged.size()])
	ok(under <= 0.1, "level under the body where he stops (%.2f bh cut there at most)" % under)
	ok(moved <= 0.5 and other == 0, "the throw is the same throw tick by tick with the deeper cut and without it (%.2f units apart at most, %d of 8 with another length or ending)" % [moved, other])


## The end of a thrown body's trench: slope pieces dug in the last tailBH, the depth falling evenly to level under it. Read where no crater or rim lies in that stretch. The control asks for 8 steps, each
## shorter than one ground column, so none is dug and the trench ends in a wall.
func _slope() -> void:
	WorldTrench.setOn(true)
	var T: Dictionary = WorldTrench.data().thrown
	var n: int = int(T.steps)
	var rows: String = ""
	var read: int = 0
	var bad: int = 0
	var seen: int = 0
	for way in [1.0, -1.0]:
		for t in [1.0, 2.0, 3.0, 4.0]:
			if _unjudged.has("%+.0f %.0f" % [way, t]):
				continue
			var e: Dictionary = _end(way, t)
			if e.cratered:
				continue
			read += 1
			bad += 0 if (e.pieces >= n - 2 and e.even) else 1
			rows += " %+.0f t%.0f: %d pieces, %s;" % [way, t, e.pieces, e.shares]
	var left8: int = 0
	T["steps"] = 8
	for t in [1.0, 2.0, 3.0, 4.0]:
		if _unjudged.has("%+.0f %.0f" % [1.0, t]):
			continue
		left8 += 1
		var e: Dictionary = _end(1.0, t)
		seen += 1 if (e.pieces < n - 2 and not e.even) else 0
	T["steps"] = n
	print("  note: the last %.0f bh, depth as a share of full each half body height:%s" % [float(T.tailBH), rows])
	ok(read >= 6 - _unjudged.size(), "the slope is read on %d of 8 ends clear of craters" % read)
	ok(bad == 0, "the trench ends in an even slope: its pieces are dug and the depth falls by steps to level under the body (%d ends that do not)" % bad)
	ok(seen == left8, "the row sees the fault: with 8 steps no slope piece is dug and the end is a wall (%d of %d judged)" % [seen, left8])


func _end(way: float, t: float) -> Dictionary:
	var T: Dictionary = WorldTrench.data().thrown
	var lag: float = float(T.tailBH) * WorldTrench.BH
	var S := _entry(7)
	var r: Dictionary = _send(S, S.fighters[1].x, way, t, true)
	var x0: float = S.fighters[1].slideX0
	var run: float = SimWrap.sdx(x0, r.end.x) * way
	SimField.pointAt(S, x0)
	var q0 := Vector3(SimField.ox, SimField.oy, SimField.oz)
	var full: float = float(WorldTrench.thrownFloor(t, WorldContact.lookAt(S, r.end.x))[1])
	var pieces: int = 0
	for k in range(S.storeN):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) != WorldStore.KIND_TRENCH or S.store[o + 7] >= 0.95 * full:
			continue
		var a: float = (Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3]) - q0).length() * SimField.R
		var b: float = (Vector3(S.store[o + 4], S.store[o + 5], S.store[o + 6]) - q0).length() * SimField.R
		if minf(a, b) >= run - lag - 2.0:
			pieces += 1
	var cratered: bool = false
	var even: bool = true
	var shares: String = ""
	var last: float = -1.0
	var h: float = lag
	while h >= -1.0:
		var x: float = SimWrap.wrap(x0 + way * (run - h))
		SimField.pointAt(S, x)
		cratered = cratered or absf(WorldStore.cratersAt(S, SimField.ox, SimField.oy, SimField.oz)) > 0.05 * full
		var share: float = WorldContact._grooveAt(S, x) / full
		shares += " %.2f" % maxf(0.0, share)
		if last < 0.0:
			even = share >= 0.9
		else:
			even = even and last - share >= 0.05 and last - share <= 0.3
		last = share
		h -= 0.5 * WorldTrench.BH
	even = even and last <= 0.1
	SimCore.dispose(S)
	return {"pieces": pieces, "even": even, "cratered": cratered, "shares": shares.strip_edges()}


## Down from a long hop with less than tailBH left to run: no full piece and little slope fits, so the tumble's old furrow is what marks it. QA's three spots (planet 4, tier 3, a landing force of 24): wherever
## he lies or slid in the last tailBH, the ground is cut at least as deep with thrown on as with it off.
func _shortStretch() -> void:
	WorldTrench.setOn(true)
	var T: Dictionary = WorldTrench.data().thrown
	var was: bool = bool(T.enabled)
	var rows: String = ""
	var less: int = 0
	var marked: int = 0
	for x in [22720.0, 31680.0, 32960.0]:
		var got: Array = []
		var end: float = 0.0
		for on_ in [true, false]:
			T["enabled"] = on_ and not control
			var S: SimState = SimCore.createSim()
			SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 4, "touch": 3, "planetGen": 3, "planetSize": _size})
			S.powerOn = true
			var by = S.fighters[0]
			var f = S.fighters[1]
			by.tier = 3.0
			by.power = 50.0
			WorldBrunt.arm(S, f, by, {"throw": true})
			S.out.fx.clear()
			f.launchBy = by
			f.launchT = 1.0
			f.launchTier = 3.0
			f.state = "launched"
			f.x = x
			f.y = WorldTerrain.groundY(S, x) + 2.0
			var speed: float = 900.0 * sqrt(24.0)
			f.vx = speed * cos(deg_to_rad(20.0))
			f.vy = -speed * sin(deg_to_rad(20.0))
			f.slide = 0.0
			f.tumbleT = -1
			f.bounces = 0.0
			f.stateT = 0.0
			for _k in range(900):
				S.out.fx.clear()
				WorldContact.stepFighter(S, f, SimConst.DT)
				S.tick += 1
				if f.state != "launched":
					break
			if on_:
				end = f.x
			var cuts: Array = []
			var d: float = float(T.tailBH) * WorldTrench.BH
			while d >= 0.0:
				cuts.append(WorldContact._grooveAt(S, SimWrap.wrap(end - d)))
				d -= 8.0
			got.append(cuts)
			SimCore.dispose(S)
		var deepest: float = 0.0
		var short_: float = 0.0
		for i in range(got[0].size()):
			deepest = maxf(deepest, got[1][i])
			short_ = maxf(short_, got[1][i] - got[0][i])
		marked += 1 if deepest > 0.15 * WorldTrench.BH else 0
		less += 1 if short_ > 1.0 else 0
		rows += " %.0f: furrow %.2f bh, short by %.2f at most;" % [x, deepest / WorldTrench.BH, short_ / WorldTrench.BH]
	T["enabled"] = was
	print("  note: down from a hop close to the stop, last %.0f bh:%s" % [float(T.tailBH), rows])
	ok(marked >= 2, "the throws that come down close to their stop leave a furrow with thrown off (%d of 3)" % marked)
	ok(less == 0, "and with it on there is at least that mark (%d of 3 with less)" % less)


func _byTier(t: float):
	var f := SimState.Fighter.new()
	f.tier = t
	return f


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
			if WorldTerrain.seaAt(S, xk) or WorldWater.depthAt(S, xk) > 0.0:   # water stands under the sea level beside a shore too
				worst = 1.0e9
				break
			var gk: float = WorldTerrain.groundY(S, xk)
			worst = maxf(worst, absf(gk - g))
			g = gk
		if worst < least:
			least = worst
			best = x
	if least >= 1.0e9:
		print("      stage: NO dry, open stretch on this planet; the rows below stand where the fighter was")
	else:
		print("      stage: flattest dry stretch x %.0f, ground %.0f there, uneven by %.0f before levelling" % [best, WorldTerrain.groundY(S, best), least])
	return best


## stayDown's stage: a tier 3 skid at 3,800 (the speed a thrown body touches at) along flat ground into a made shape at d = 0: "slope" (6 degrees down), "crest" (40 units up and down, 8 degrees, under the
## trench's depth) or "ramp" (12 degrees up and down again). {hops: times he left the ground, cut: how far the ground at the shape's middle was lowered}.
var cKind: int = 0   # 0 the ramp, 1 a rounded hill of the same rise, 2 flat with single columns up to 8 high
var cDeg: float = 12.0   # in _stay: the ramp's angle, the start's shift, the tier
var cOff: float = 0.0
var cTier: float = 3.0


func _shape(d: float, ramp: float) -> float:
	if cKind == 1:
		return 300.0 * tan(deg_to_rad(cDeg)) * (1.0 - cos(PI * d / 600.0)) if d > 0.0 and d < 1200.0 else 0.0
	if cKind == 2:
		var col: int = int(floor(d / SimConst.COL))
		return float(posmod(col * 5, 9)) if posmod(col, 4) == 0 else 0.0
	return ramp


func _left(on_: bool) -> int:
	WorldContact.K_CREST = on_
	var n: int = 0
	for k in range(16):
		cOff = 4.0 * float(k)
		if _stay("ramp", true).hops > 0:
			n += 1
	return n


func _stay(kind: String, on_: bool) -> Dictionary:
	WorldTrench.setOn(true)
	var was: bool = bool(WorldTrench.data().stayDown)
	WorldTrench.data()["stayDown"] = on_
	var S := _mk(false)
	var by = S.fighters[0]
	var f = S.fighters[1]
	by.tier = cTier
	var x: float = _flat(S)
	var h0: float = WorldTerrain.groundY(S, x)
	var shape := func(d: float) -> float:
		if d <= 0.0:
			return 0.0
		if kind == "slope":
			return -minf(d, 2400.0) * tan(deg_to_rad(6.0))
		if kind == "crest":
			return maxf(0.0, 40.0 * (1.0 - absf(d - 300.0) / 300.0))
		return _shape(d, maxf(0.0, (600.0 - absf(d - 600.0)) * tan(deg_to_rad(cDeg))))
	for k in range(-48, 120):
		var xk: float = SimWrap.wrap(x + SimConst.COL * float(k))
		var i: int = int(floor(xk / SimConst.COL))
		var d: float = SimWrap.sdx(x, float(i) * SimConst.COL)
		S.deform[i] += h0 + float(shape.call(d)) - WorldTerrain.groundY(S, float(i) * SimConst.COL)
	var mid: float = SimWrap.wrap(x + (600.0 if kind == "ramp" else 300.0))
	var top: float = WorldTerrain.groundY(S, mid)
	f.launchBy = by
	f.launchT = 1.35
	f.launchTier = 3.0
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.x = SimWrap.wrap(x - 200.0 + cOff)
	f.y = WorldTerrain.groundY(S, f.x)
	f.vx = 3800.0 * f.launchT
	f.vy = 0.0
	f.slide = 3800.0
	f.slideE = 24.2
	f.slideX0 = f.x
	f.slideD = 0.0
	f.slideAcc = 0.0
	f.slideEvt = 0.0
	f.slideDmg = 0.0
	f.tumbleT = -1
	f.bounces = 0.0
	f.jContacts = 1
	f.jT = 1
	f.jV0 = 3800.0
	f.jLips = 0
	f.hopped = false
	f.stateT = 0.0
	var r := {"hops": 0, "cut": 0.0, "far": 0.0}
	var down: bool = true
	for _t in range(120):
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		var air: bool = f.state == "launched" and f.slide <= 0.0
		if air and down:
			r.hops += 1
		down = not air
		r.far = SimWrap.sdx(x, f.x)
		if f.state != "launched" or f.tumbleT >= 0 or r.far > 1800.0:
			break
	r.cut = top - WorldTerrain.groundY(S, mid)
	WorldTrench.data()["stayDown"] = was
	SimCore.dispose(S)
	return r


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

	# the finished heap, read off the ground: half as high as the trench is deep where the body touched, and no side at 45 degrees
	var want: Array = [0.4, 0.6, 0.8, 1.1]
	var forces: Array = [5.9, 12.0, 23.0, 45.0]
	var heaps: String = ""
	var heapsOk: bool = true
	for t in range(4):
		var K := _mk(false)
		var kx: float = _flat(K)
		var hp_: Array = WorldTrench.heap(forces[t], "turf")
		var from_: float = kx - 1400.0
		var before: PackedFloat64Array = _line(K, from_, kx + hp_[2] + 2.0 * hp_[0], 4.0)
		# the trench behind it, cut as a skid cuts it, up to the body: the heap's back side is read against that end
		var tw_: float = WorldTrench.halfWidth(forces[t], 0.5, "turf")
		var td_: float = WorldTrench.depth(forces[t], 0.5, "turf")
		var at_: float = kx - 1200.0
		while at_ < kx - 1.0:
			WorldCrater.carveSegment(K, at_, at_ + 40.0, td_, false, 0.0, 0.0, tw_, kx - 1200.0)
			at_ += 40.0
		var laid: bool = WorldCrater.slideHeap(K, kx, 1.0, hp_[0], hp_[1], hp_[2])
		var after: PackedFloat64Array = _line(K, from_, kx + hp_[2] + 2.0 * hp_[0], 4.0)
		var top: float = 0.0
		var side: float = 0.0
		for i in range(before.size()):
			if 4.0 * float(i) >= 1400.0:   # at and past the body: the heap
				top = maxf(top, after[i] - before[i])
			if i >= 8:
				side = maxf(side, absf((after[i] - before[i]) - (after[i - 8] - before[i - 8])) / 32.0)
		heapsOk = heapsOk and laid and absf(top / 75.0 - float(want[t])) <= 0.08 and side < 0.999
		heaps += " tier %d %.2f bh high, steepest side %.2f;" % [t + 1, top / 75.0, side]
		SimCore.dispose(K)
	ok(heapsOk, "the finished heap stands half as high as the trench is deep at the touch (0.4, 0.6, 0.8, 1.1 body heights), no side at 45 degrees:" + heaps)

	# the loose grounds: their own trench is shallow, but the heap stands as high as soil's (GD ground-that-breaks: it would be lower than their banks)
	var loose: String = ""
	var looseOk: bool = true
	for look in ["sand", "ash", "shingle", "rubble", "snow"]:
		for t in range(4):
			var got: float = WorldTrench.heap(forces[t], look)[1]
			looseOk = looseOk and absf(got - WorldTrench.heap(forces[t], "soil")[1]) < 0.01 and absf(got / 75.0 - float(want[t])) <= 0.08
		loose += " %s %.2f bh at tier 4, its trench %.2f deep;" % [look, WorldTrench.heap(forces[3], look)[1] / 75.0, WorldTrench.depth(forces[3], 1.0, look) / 75.0]
	ok(looseOk and WorldTrench.heap(forces[3], "paving")[1] < WorldTrench.heap(forces[3], "soil")[1], "on sand, ash, shingle, rubble and snow the heap takes soil's height, and paving keeps its own:" + loose)

	# stayDown: a low hop keeps to the ground and the trench runs through; a ramp still launches
	var st: Dictionary = {}
	for kind in ["slope", "crest", "ramp"]:
		st[kind] = [_stay(kind, false), _stay(kind, true)]
		print("  note: %s: without stayDown %d hop(s), %.0f cut at its middle; with it %d hop(s), %.0f cut (he got %.0f past)" % [kind, st[kind][0].hops, st[kind][0].cut, st[kind][1].hops, st[kind][1].cut, st[kind][1].far])
	ok(st.slope[0].hops > 0 and st.slope[1].hops == 0 and st.slope[1].far > 1200.0, "a plain slope down of 6 degrees at tier 3 holds him, where without stayDown it lifts him")
	ok(st.crest[0].hops > 0 and st.crest[1].hops == 0 and st.crest[1].cut > 40.0, "a crest lower than the trench is deep is cut through (%.0f units off its top)" % st.crest[1].cut)
	# (EP) leave.crestBack, judged with the key on; with it off the same counts must fail the bar. One speed for all tiers, so one tier.
	var crestWas: bool = WorldContact.K_CREST
	var under: int = 0
	for deg in [12.0, 20.0]:
		cDeg = deg
		cKind = 0
		var less: int = _left(false)
		var on: int = _left(true)
		under += 1 if less < 14 else 0
		ok(on >= 14, "a real ramp launches him wherever his step falls: %.0f degrees, %d of 16 leave (key off %d)" % [deg, on, less])
		cKind = 1
		less = _left(false)
		on = _left(true)
		ok(on == less, "a rounded hill of the same rise launches as often as before: %.0f degrees, %d of 16, key off %d" % [deg, on, less])
	cKind = 2
	var flat: int = _left(true)
	ok(flat == 0, "single uneven columns up to 8 high never launch him: %d of 16 (key off %d)" % [flat, _left(false)])
	ok(under > 0, "control: with the key off the ramp count is under 14 at %d of 2 angles" % under)
	WorldContact.K_CREST = crestWas
	cKind = 0
	cDeg = 12.0
	cOff = 0.0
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
	var bare_: int = 0   # throws that slid and left nothing
	var steep: float = 0.0
	var slidN: int = 0
	var where: String = ""
	var skids: int = 0
	for tier in [1.0, 2.0, 3.0, 4.0]:
		for deg in [15.0, 30.0, 45.0, 60.0]:
			var was: Dictionary = _throw(true, deg, tier, true)
			var now: Dictionary = _throw(not control, deg, tier)
			var today: Dictionary = _throw(false, deg, tier)
			if not now.skid:
				continue
			skids += 1
			if now.ahead > ahead:
				where = "tier %d at %d degrees, %s" % [int(tier), int(deg), now.where]
			ahead = maxf(ahead, now.ahead)
			steep = maxf(steep, now.steep)
			if now.slid > 3.0 * SimConst.COL:
				slidN += 1
				bare_ += 1 if now.wide <= 0.0 else 0
			print("        slid %.0f on the ground, widest half width %.0f" % [now.slid, now.wide])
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
	ok(slidN > 0 and bare_ == 0, "every throw that slid more than three columns leaves a trench (%d slid, %d left nothing)" % [slidN, bare_])
	ok(steep > 0.0 and steep <= 0.951, "no piece a thrown body cuts, skid or roll, has a side over %.2f (under 1.0, 45 degrees)" % steep)
	if where != "":
		print("  note: the most a groove takes: %s" % where)

	# fought matches: the skids computer players really make (three seeds, 90 s each)
	var fought: int = 0
	var widest: float = 0.0
	var force_: float = 0.0
	var records: int = 0
	var runs: Array = []   # each fought skid: [seed, units slid, widest half width, landing force]
	for sd in [7, 3, 11]:
		var M := _mk(true, sd)
		var cur: Dictionary = {}   # fighter index -> its skid so far
		for t in range(5400):
			var n0m: int = M.storeN
			var xs: Array = [M.fighters[0].x, M.fighters[1].x]
			SimCore.step(M)
			M.out.fx.clear()
			var skidding: bool = false
			for ft in M.fighters:
				if ft.state == "launched" and ft.slide > 0.0 and ft.tumbleT < 0 and not ft.slideFeet:
					skidding = true
					force_ = maxf(force_, ft.slideE)
			for i in range(2):
				var fi = M.fighters[i]
				if fi.state == "launched" and fi.slide > 0.0 and fi.tumbleT < 0 and not fi.slideFeet:
					if cur.has(i):
						cur[i].len += absf(SimWrap.sdx(float(xs[i]), fi.x))
					else:
						cur[i] = {"len": 0.0, "wide": 0.0, "force": fi.slideE}
					for k in range(n0m, M.storeN):
						if int(M.store[k * WorldStore.STRIDE]) == WorldStore.KIND_TRENCH:
							cur[i].wide = maxf(cur[i].wide, M.store[k * WorldStore.STRIDE + 8])
				elif cur.has(i):
					runs.append([sd, cur[i].len, cur[i].wide, cur[i].force])
					cur.erase(i)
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
	var long_: int = 0
	var unmarked: int = 0
	for r_ in runs:
		print("        seed %d: slid %.0f, half width %.0f, force %.2f" % r_)
		if float(r_[1]) > 3.0 * SimConst.COL:
			long_ += 1
			unmarked += 1 if float(r_[2]) <= 0.0 else 0
	if long_ == 0:   # seeds 7, 3 and 11 only touch and go up again: there is no skid for a trench to follow
		print("  note: no fought skid slid three columns, so a fought match's trench is UNTESTED here (%d skid ticks, %d with a record)" % [fought, records])
	else:
		ok(unmarked == 0 and widest > 1.5 * SimConst.COL, "every fought skid longer than three columns leaves a trench (%d long, %d left nothing)" % [long_, unmarked])

	_plow()
	_allTheWay()
	_hops()
	_slope()
	_shortStretch()
	_skip()
	WorldTrench.setOn(false)
	print("TRENCH: %d check(s) failed" % bad)
	end_check(0 if bad == 0 else 1)
