extends "res://sim/world/tools/check_base.gd"
## A send that carries its own trench size (data/biomes/trench.json sized; the plan's trenchShare; WorldContact.sizedTrench): in a Pile-On match a slow slide digs the trench of the sender's full throw at their
## tier times the share, so tiers 1 and 4 leave clearly different trenches; it slides to a stop with no roll and no bounce; with no share a slide is as before. Ends on "SIZED TRENCH: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/sized_trench_check.gd [-- --negative-control]
## The negative control leaves the sized switch off: the tier, share and roll rows must fail.

const SPEED: float = 1380.0   # a charged finisher's blow along the ground: under about 1,000 the slide is too short for a trench to reach its depth
const RUN: int = 34           # the trench is the deepest cut at these many places, 12 units apart, from where the body starts
const ON: String = "soil"       # the ground the rows are measured on

var bad: int = 0
var home: int = 7   # the planet the sends are made on: one with open ground of the named look (_init finds it)
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _mk(planet: int = 7) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	return S


## Open, dry, near-level ground with 14 body heights of nothing ahead; with a look named, that ground for 8 body heights of it. -1: none on this planet.
func _open(S: SimState, look: String = "") -> float:
	var body: Array = WorldLanes.body()
	var x: float = 0.0
	while x < float(SimConst.NC) * SimConst.COL:
		x += 150.0
		var flat: bool = true
		for k in range(8):
			var at: float = SimWrap.wrap(x + float(k) * 150.0)
			if WorldTerrain.seaAt(S, at) or absf(WorldTerrain.groundY(S, at) - WorldTerrain.groundY(S, x)) > 40.0 or (look != "" and k < 5 and WorldContact.lookAt(S, at) != look):
				flat = false
				break
		if flat and WorldStructures.along(S, x, SimWrap.wrap(x + 1050.0), float(body[0])).is_empty():
			return x
	return -1.0


## A body sent at 20 degrees to the ground by a sender of this tier, with this share (0: none), run until the journey ends. {deep (the deepest cut, units), length (bh), rolled, bounced, last (speed on the last tick)}
func _send(tier: float, share: float, speed: float = SPEED, look: String = "", planet: int = -1) -> Dictionary:
	var S := _mk(home if planet < 0 else planet)
	var x: float = _open(S, look)
	if x < 0.0:
		SimCore.dispose(S)
		return {"found": false}
	var by = S.fighters[0]
	var f = S.fighters[2] if S.fighters.size() > 2 else S.fighters[1]   # a pack body where the match has one
	S.powerOn = true
	by.tier = tier
	var g0: Array = []
	for k in range(RUN):
		g0.append(WorldTerrain.groundY(S, SimWrap.wrap(x + float(k) * 12.0)))
	f.launchBy = by
	WorldBrunt.arm(S, f, by, {"trenchShare": share} if share > 0.0 else {})
	f.launchT = 1.0
	f.launchTier = tier
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.x = x
	f.z = 0.0
	f.y = WorldTerrain.groundY(S, x) + 20.0
	f.vx = speed * 0.94
	f.vy = -speed * 0.342
	f.slide = 0.0
	f.bounces = 0.0
	f.jV0 = 0.0
	f.hopped = false
	f.stateT = 0.0
	var rolled: bool = false
	var bounced: bool = false
	var last: float = 0.0
	for _t in range(900):
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		for e in S.out.fx:
			if String(e.type) == "bounce":
				bounced = true
		if f.state != "launched":
			break
		rolled = rolled or f.tumbleT >= 0
		if f.slide > 0.0:
			last = f.slide
	var deep: float = 0.0
	for k in range(RUN):
		deep = maxf(deep, float(g0[k]) - WorldTerrain.groundY(S, SimWrap.wrap(x + float(k) * 12.0)))
	var out := {"deep": deep, "length": absf(SimWrap.sdx(x, f.x)) / 75.0, "rolled": rolled, "bounced": bounced, "last": last, "found": x >= 0.0}
	SimCore.dispose(S)
	return out


## The same sends into a town street, walls on and the front row reached (brunt.json reachBH 3): the throws start 8 body heights before houses 40 apart. {n, middle (bh), stopped (by a building)}
func _town(speed: float, share: float) -> Dictionary:
	var reachWas = WorldBrunt.cfg().reachBH
	WorldBrunt.cfg()["reachBH"] = 3.0
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "meet": true})
	var xs: Array = []
	for b in S.buildings:
		var back: float = -b.z - SimBox.halfZ(b)
		if b.alive and WorldBrunt.isHouse(b) and back > float(WorldLanes.body()[2]) and back <= 225.0 and xs.all(func(o): return absf(SimWrap.sdx(o, b.x)) >= 3000.0):
			xs.append(b.x)
		if xs.size() >= 12:
			break
	var lens: Array = []
	var stopped: int = 0
	var by = S.fighters[0]
	var f = S.fighters[2] if S.fighters.size() > 2 else S.fighters[1]
	S.powerOn = true
	by.tier = 4.0
	for hx in xs:
		var x: float = SimWrap.wrap(float(hx) - 600.0)
		if WorldTerrain.seaAt(S, x):
			continue
		f.out = false
		f.launchBy = by
		f.splashed = PackedInt32Array()
		WorldBrunt.arm(S, f, by, {"trenchShare": share})
		f.launchT = 1.0
		f.launchTier = 4.0
		f.launchSpecial = false
		f.slideFeet = false
		f.state = "launched"
		f.x = x
		f.z = 0.0
		f.y = WorldTerrain.groundY(S, x) + 20.0
		f.vx = speed * 0.94
		f.vy = -speed * 0.342
		f.slide = 0.0
		f.tumbleT = -1
		f.bounces = 0.0
		f.jV0 = 0.0
		f.hopped = false
		f.stateT = 0.0
		f.meetB = -1
		var run: float = 0.0
		var px: float = x
		var last: String = ""
		for _t in range(900):
			S.out.fx.clear()
			WorldContact.stepFighter(S, f, SimConst.DT)
			S.tick += 1
			run += absf(SimWrap.sdx(px, f.x))
			px = f.x
			for e in S.out.fx:
				if String(e.type) == "building_hit":
					last = String(e.text)
			if f.state != "launched":
				break
		lens.append(run / 75.0)
		if last in ["stop", "bounce", "glance", "embed"]:
			stopped += 1
	lens.sort()
	WorldBrunt.cfg()["reachBH"] = reachWas
	SimCore.dispose(S)
	return {"n": lens.size(), "middle": lens[lens.size() / 2] if lens.size() > 0 else 0.0, "stopped": stopped}


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	var trenchWas: bool = WorldTrench.on()
	WorldTrench.setOn(true)
	var sized: Dictionary = WorldTrench.data()["sized"]
	var was: bool = bool(sized.enabled)
	sized["enabled"] = not control
	for pl in [7, 3, 4, 5, 9, 11, 12, 1]:
		var P0 := _mk(pl)
		var open_: float = _open(P0, ON)
		SimCore.dispose(P0)
		if open_ >= 0.0:
			home = pl
			break
	print("  open %s ground: planet %d" % [ON, home])
	var one: Dictionary = _send(1.0, 1.0, SPEED, ON)
	var four: Dictionary = _send(4.0, 1.0, SPEED, ON)
	var half: Dictionary = _send(4.0, 0.5, SPEED, ON)
	var none: Dictionary = _send(4.0, 0.0, SPEED, ON)
	ok(one.found, "open ground found")
	if not (one.found and four.found and half.found and none.found):   # no ground to send on: end here, with a verdict, not a script error
		sized["enabled"] = was
		WorldTrench.setOn(trenchWas)
		print("SIZED TRENCH: %d check(s) failed" % maxi(bad, 1))
		end_check(1)
		return
	ok(one.deep > 20.0 and four.deep >= one.deep * 1.8, "the same slide: tier 4's trench is clearly deeper than tier 1's (%.0f and %.0f units)" % [four.deep, one.deep])
	ok(half.deep >= four.deep * 0.35 and half.deep <= four.deep * 0.65, "half the share, about half the trench (%.0f of %.0f)" % [half.deep, four.deep])
	ok(not four.rolled and not four.bounced, "a sized slide neither rolls nor bounces")
	ok(four.last < 180.0, "and it doesn't stop dead: %.0f u/s on its last tick" % four.last)
	ok(none.deep < four.deep * 0.6, "with no share the slide digs by its own speed, much less (%.0f units)" % none.deep)
	print("  slide lengths at %.0f u/s: tier 1 %.1f bh, tier 4 %.1f bh, no share %.1f bh" % [SPEED, one.length, four.length, none.length])
	# Combat's speeds for the 3, 4, 6 and 8 bh slides as a plain slide, on soil and on rock: printed for Combat, not passed or failed
	for look in ["soil", "rock"]:
		var cells: PackedStringArray = []
		for row in [[910.0, 3, 0.5], [1080.0, 4, 0.7], [1380.0, 6, 0.85], [1500.0, 7, 1.0]]:
			var r: Dictionary = {"found": false}
			for planet in [7, 3, 11, 13, 19]:
				r = _send(4.0, row[2], row[0], look, planet)
				if r.found:
					break
			cells.append("%.0f u/s %s (meant %d)" % [row[0], "%.1f bh" % r.length if r.found else "no open ground", row[1]])
		print("  on %s: %s" % [look, ", ".join(cells)])
	var town: PackedStringArray = []
	for row in [[910.0, 3, 0.5], [1080.0, 4, 0.7], [1380.0, 6, 0.85], [1500.0, 7, 1.0]]:
		var t: Dictionary = _town(row[0], row[2])
		town.append("%.0f u/s %.1f bh, %d of %d stopped by a house (meant %d)" % [row[0], t.middle, t.stopped, t.n, row[1]])
	print("  into a town street, reach 3: %s" % ", ".join(town))
	sized["enabled"] = was
	WorldTrench.setOn(trenchWas)
	print("SIZED TRENCH: %d check(s) failed" % bad)
	end_check(0 if bad == 0 else 1)
