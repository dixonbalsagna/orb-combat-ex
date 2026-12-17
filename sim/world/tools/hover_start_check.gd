extends "res://sim/world/tools/check_base.gd"
# The hovering start (World; Game Design's C, docs/design/rulings-2026-12-08.md; planet.json openingHoverDy; WorldPlanetWorld.openingHover; docs/world/pending/w10-opening-middle/).
# On Controls' 45 openings (planets 7, 12, 3, 13, 17, touch-downs 1 to 3, three sizes): the pair opens in the middle band at 12.0 body heights (to one decimal), facing each other; where the ground differs by more
# than openingHoverDy the lower one is in the air and has dug nothing; with no input neither moves. On four of them the played entrance ends where the skipped one does, with no jump into the fight's first tick,
# and the hovering fighter only comes down to the hover height, never under it. With the rule off, or touchClear 0, nobody hovers.
#   godot --headless --path . --script res://sim/world/tools/hover_start_check.gd [-- --idle=600]
var fails: int = 0


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


func _open(planet: int, touch: int, size: String, intro = "skip") -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"planet": planet, "touch": touch, "planetGen": 3, "planetSize": size, "intro": intro, "horde": false})
	return S


func _idle(S: SimState) -> void:
	SimCore.step(S, [SimIntent.new(), SimIntent.new()])


func _where(S: SimState) -> Array:
	return [S.fighters[0].x, S.fighters[0].y, S.fighters[1].x, S.fighters[1].y]


## The played entrance against the skipped one: [what is wrong ("" for nothing), the hovering slot or -1, the intro's length in ticks].
func _played(planet: int, touch: int, size: String) -> Array:
	var K: SimState = _open(planet, touch, size)
	var end: Array = _where(K)
	var S: SimState = _open(planet, touch, size, true)
	var h: Array = WorldPlanetWorld.openingHover(S)
	var slot: int = -1 if h.is_empty() else int(h[0])
	var wrong: String = ""
	var ticks: int = 0
	var low: float = 1.0e30
	var rose: bool = false
	var air: int = 0
	var last: Array = []
	var prevY: float = 1.0e30
	while S.intro.left > 0 and ticks < 3000:
		last = _where(S)
		_idle(S)
		ticks += 1
		for e in S.out.fx:
			if e.type == "entrance_land" and int(e.actor) == slot and String(e.mode) == "air" and float(e.r) == 0.0:
				air += 1
		S.out.fx.clear()
		if slot >= 0:
			var y: float = S.fighters[slot].y
			rose = rose or y > prevY + 1.0e-6
			prevY = y
			low = minf(low, y)
	var first: Array = _where(S)
	_idle(S)
	var second: Array = _where(S)
	if first != end:
		wrong = "the played entrance ends at %s, the skipped one at %s" % [str(first), str(end)]
	elif second != first:
		wrong = "the pair moves between the intro's last tick and the fight's first: %s then %s" % [str(first), str(second)]
	elif slot >= 0 and (rose or low < float(h[1]) - 1.0e-6 or air != 1):
		wrong = "the hovering arrival: rose %s, lowest %.1f against %.1f, %d air arrival cues" % [str(rose), low, float(h[1]), air]
	SimCore.dispose(K)
	SimCore.dispose(S)
	return [wrong, slot, ticks]


func _init() -> void:
	var idle: int = 600
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--idle="):
			idle = int(a.substr(7))
	var c: Dictionary = WorldPlanet.cfg()
	var cap: float = float(c.get("openingHoverDy", 0.0))
	ok(cap > 0.0 and float(c.get("touchClear", 0.0)) > 0.0, "the rule is on in the data (openingHoverDy %.0f, touchClear %.0f)" % [cap, float(c.get("touchClear", 0.0))])
	var most: float = 12.049   # 12.0 to one decimal (Game Design's O1); the grounded one stands in their own landing crater, so a hovering pair reads a little over 12.00
	var n: int = 0
	var hover: int = 0
	var worst: float = 0.0
	var highest: float = 0.0
	var highAt: String = ""
	var drift: int = 0
	var bad: PackedStringArray = []
	for size in ["medium", "small", "big"]:
		for planet in [7, 12, 3, 13, 17]:
			for touch in [1, 2, 3]:
				var S: SimState = _open(planet, touch, size)
				n += 1
				var where: String = "%s planet %d touch %d" % [size, planet, touch]
				var f0 = S.fighters[0]
				var f1 = S.fighters[1]
				var d: float = DirBands.dist(f0, f1) / DirBands.BH
				worst = maxf(worst, d)
				var h: Array = WorldPlanetWorld.openingHover(S)
				if S.frame == null:
					bad.append(where + ": fell back to the hand-made world")
				if DirBands.band(f0, f1) != 1 or d > most:
					bad.append("%s: %.2f body heights (band %d)" % [where, d, DirBands.band(f0, f1)])
				if f0.face != 1.0 or f1.face != -1.0:
					bad.append(where + ": the pair does not face each other")
				if not h.is_empty():
					hover += 1
					var f = S.fighters[int(h[0])]
					var above: float = f.y - WorldWater.builtFloorAt(S, f.x)
					if above > highest:
						highest = above
						highAt = where
					if absf(f.y - float(h[1])) > 1.0e-6 or above <= cap:
						bad.append("%s: the hovering fighter is at %.1f, %.1f over the ground, against %.1f" % [where, f.y, above, float(h[1])])
					if S.craters.size() > 1:
						bad.append("%s: %d craters with one of the pair in the air" % [where, S.craters.size()])
				var at: Array = _where(S)
				for t in range(idle):
					_idle(S)
					S.out.fx.clear()
					S.out.feed.clear()
					if _where(S) != at:
						drift += 1
						at = _where(S)
				SimCore.dispose(S)
	for m in bad:
		ok(false, m)
	ok(bad.is_empty() and n == 45, "all %d openings are in the middle band, facing, at most %.2f body heights (largest %.2f)" % [n, most, worst])
	ok(hover > 0, "%d of %d start with one fighter in the air, the highest %.0f over the ground (%s)" % [hover, n, highest, highAt])
	ok(drift == 0, "with no input neither fighter moves in %d ticks, on all %d (%d ticks moved)" % [idle, n, drift])
	for q in [[7, 3, "medium"], [3, 2, "medium"], [12, 2, "medium"], [17, 1, "medium"]]:
		var r: Array = _played(q[0], q[1], q[2])
		ok(r[0] == "", "planet %d touch %d %s, played (%d ticks, %s): ends as skipped, no jump%s" % [q[0], q[1], q[2], r[2], "slot %d arrives in the air" % r[1] if r[1] >= 0 else "both land", "" if r[0] == "" else ": " + r[0]])
	# off
	c["openingHoverDy"] = 0.0
	var S0: SimState = _open(7, 3, "medium")
	ok(WorldPlanetWorld.openingHover(S0).is_empty() and S0.craters.size() == 2, "with openingHoverDy 0 both land (%.2f body heights apart)" % [DirBands.dist(S0.fighters[0], S0.fighters[1]) / DirBands.BH])
	SimCore.dispose(S0)
	c["openingHoverDy"] = cap
	WorldPin.oldOpening()
	var S1: SimState = _open(7, 3, "medium")
	ok(WorldPlanetWorld.openingHover(S1).is_empty(), "with touchClear 0 (the old opening a test pins) nobody hovers")
	SimCore.dispose(S1)
	print("HOVERSTART: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
