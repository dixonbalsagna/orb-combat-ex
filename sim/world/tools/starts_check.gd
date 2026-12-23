extends "res://sim/world/tools/check_base.gd"
## WorldStarts (docs/world/pick-a-kind.md): the same answer twice; every kind it offers gives an arena whose match has the field line and stands both fighters on dry, level ground with the promised ground ahead of player one;
## and on the first fight's start a tier 3 skid, run by WorldContact over the match's own ground, is not thrown into the air (the trench's stayDown on, as the call reads it).
##   godot --headless --path . --script res://sim/world/tools/starts_check.gd

var fails: int = 0
const BH := 75.0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func _setup(seed_: int) -> Dictionary:
	return {"planet": seed_, "planetGen": 3, "planetSize": "medium", "horde": false, "intro": false}


## How often a tier 3 skid from x the way `way` leaves the ground, on the match's ground as it stands.
func _lifts(S: SimState, x: float, way: float) -> int:
	var b = WorldContact.launchBody(x, WorldTerrain.groundY(S, x), way * 3700.0 * 1.35, 0.0, 1.35, 3.0)
	b.mode = WorldContact.SKID
	b.vN = 3700.0
	b.dir = way
	b.contacts = 1
	b.v0 = 3700.0
	b.E = 24.2
	var n: int = 0
	for c in WorldContact.journey(S, b).contacts:
		if String(c.kind) == "left_ground":
			n += 1
	return n


## The largest difference, units, between the ground the call read and the ground the match has, every column of the first fight's line: from `behind` bh behind player one to the line's length beyond the rival.
func _same(seed_: int, J: WorldStarts.Job, arena: Dictionary, behind: float) -> float:
	var su: Dictionary = _setup(seed_)
	su["arena"] = arena
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var was: Array = J._bind()
	var ring: Dictionary = WorldRingPick.ringOfArena(arena)
	var half: float = 0.5 * SimConst.START_GAP
	var mid: float = float(WorldPlanet.touchCol()) * SimConst.COL
	var worst: float = 0.0
	for k in range(-int((half + behind * BH) / SimConst.COL), int((half + float(WorldStarts.data().first.aheadBH) * BH) / SimConst.COL) + 1):
		var u: float = SimConst.COL * float(k)
		worst = maxf(worst, absf(WorldTerrain.groundY(S, SimWrap.wrap(mid + u)) - J._h(J._on(ring, u))))
	J._unbind(was)
	SimCore.dispose(S)
	return worst


## Whether a match on this arena has a field line.
func _line_(seed_: int, arena: Dictionary) -> bool:
	var su: Dictionary = _setup(seed_)
	su["arena"] = arena
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var has_: bool = S.frame != null
	SimCore.dispose(S)
	return has_


func _read(seed_: int) -> WorldStarts.Job:
	var J := WorldStarts.job(_setup(seed_), true)
	var n: int = 0
	while not J.step(2000) and n < 100000:
		n += 1
	return J


## How many columns round a match's two fighters (from 6 bh beyond the one to 6 bh beyond the other) have no rock to see: under water, ice, or the line the ground is drawn snowed from. Read from the match itself.
func _covered(seed_: int, arena: Dictionary) -> int:
	var su: Dictionary = _setup(seed_)
	su["arena"] = arena
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var mid: float = float(WorldPlanet.touchCol()) * SimConst.COL
	var half: float = 0.5 * SimConst.START_GAP + 6.0 * BH
	var n: int = 0
	for k in range(-int(half / SimConst.COL), int(half / SimConst.COL) + 1):
		var x: float = SimWrap.wrap(mid + SimConst.COL * float(k))
		var fine: int = int(WorldBiomes.fineCols[int(x / SimConst.COL)])
		var h: float = WorldTerrain.groundY(S, x)
		if h < 0.0 or h > RenderLook.SNOW_FROM or fine == WorldClimate.F_ICE_SHEET or fine == WorldClimate.F_SEA_ICE:
			n += 1
	SimCore.dispose(S)
	return n


## [dry, level and on the field line, the steepest climb in degrees beyond the rival over `bh` body heights, the steepest fall, player one behind, the height difference in bh, how often a tier 3 skid from the rival (and from
## player one the other way) leaves the ground, the steepest average fall in degrees from the rival over any stretch of 10 bh or more, the same from player one the other way]
func _stand(seed_: int, arena: Dictionary, bh: float) -> Array:
	var su: Dictionary = _setup(seed_)
	su["arena"] = arena
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var a = S.fighters[0]
	var b = S.fighters[1]
	var way: float = 1.0 if SimWrap.sdx(a.x, b.x) >= 0.0 else -1.0
	var dry: bool = true
	for f in [a, b]:
		var g: float = WorldTerrain.groundY(S, f.x)
		if WorldTerrain.seaAt(S, f.x) or WorldWater.surfaceAt(S, f.x) > g + 1.0:
			dry = false
	var level: float = absf(WorldTerrain.groundY(S, a.x) - WorldTerrain.groundY(S, b.x)) / BH
	var lifts: Array = [_lifts(S, b.x, way), _lifts(S, a.x, -way)]
	var up: float = 0.0
	var down: float = 0.0
	var step_: float = 2.5 * BH
	var h0: float = WorldTerrain.groundY(S, b.x)
	var d: float = 0.0
	while d < bh * BH - 1.0:
		d += step_
		var h1: float = WorldTerrain.groundY(S, SimWrap.wrap(b.x + way * d))
		var ang: float = rad_to_deg(atan((h1 - h0) / step_))
		up = maxf(up, ang)
		down = maxf(down, -ang)
		h0 = h1
	var falls: Array = []
	for q in [[b.x, way], [a.x, -way]]:
		var from: float = WorldTerrain.groundY(S, q[0])
		var most: float = 0.0
		d = 10.0 * BH
		while d <= bh * BH:
			most = maxf(most, rad_to_deg(atan((from - WorldTerrain.groundY(S, SimWrap.wrap(q[0] + q[1] * d))) / d)))
			d += step_
		falls.append(most)
	var S_frame: bool = S.frame != null
	SimCore.dispose(S)
	return [dry and level <= 2.5 and S_frame, up, down, way > 0.0, level, lifts, falls[0], falls[1]]


func _init() -> void:
	ok(WorldStarts.dataErrors().is_empty(), "starts.json is clean (%s)" % str(WorldStarts.dataErrors()))
	ok(absf(float(WorldStarts.data().seen.snowAbove) - RenderLook.SNOW_FROM) < 0.5, "the snow line the search keeps under (%.0f) is the one the ground is drawn snowed from (%.0f)" % [float(WorldStarts.data().seen.snowAbove), RenderLook.SNOW_FROM])
	print("  note: the switch is %s" % ("on" if WorldStarts.enabled() else "off"))
	WorldContact.errors()
	WorldTrench.setOn(true)
	var folded: int = 0
	for seed_ in [3, 7, 11, 25]:
		var t0: int = Time.get_ticks_msec()
		var J := _read(seed_)
		var ms: int = Time.get_ticks_msec() - t0
		var kinds: PackedStringArray = J.kinds()
		var one: Dictionary = J.start("folded range", 0, {"first": true})
		folded += 0 if one.is_empty() else 1
		print("  note: seed %d: %d ms, %d ground reads; kinds %s; folded range for the first fight: %s" % [seed_, ms, J.reads, ", ".join(kinds), "yes" if not one.is_empty() else "no"])
		ok(J.done and not kinds.is_empty(), "seed %d: the read ends with at least one kind" % seed_)
		var again: Array = [J.start("surprise", 2), J.start("anywhere", 1)]
		var words: Array = []
		for k in kinds:
			words.append(String(J.start(k).get("kind", "")))
		for m in range(8):
			words.append(String(J.start("surprise", m).get("kind", "")))
			words.append(String(J.start("anywhere", m).get("kind", "")))
		var unknown: Array = words.filter(func(w): return not (w in WorldStarts.KINDS))
		unknown.append_array(Array(kinds).filter(func(w): return not (w in WorldStarts.KINDS)))
		ok(unknown.is_empty(), "seed %d: every kind the call returns, and every kind it offers, is in KINDS (%s)" % [seed_, str(unknown)])
		WorldPlanet.forget()
		var J2 := _read(seed_)
		ok(J2.kinds() == kinds and str([J2.start("surprise", 2), J2.start("anywhere", 1)]) == str(again), "seed %d: a second read of a fresh planet gives the same kinds and the same starts" % seed_)
		var bad: String = ""
		var covered: String = ""
		for k in kinds:
			for opts in [{}, {"mode": "pile-on"}]:
				var at: Dictionary = J.start(k, 0, opts)
				if not at.is_empty():
					var c: int = _covered(seed_, at.arena)
					if c > 0:
						covered += " %s (%s): %d columns;" % [k, "pile-on" if opts.has("mode") else "duel", c]
		ok(covered == "", "seed %d: every kind's start shows its rock: no water, ice or snow under or between the two, or 6 bh to each side%s" % [seed_, covered])
		for k in kinds:
			var st: Dictionary = J.start(k)
			if st.is_empty():
				bad += " %s: no start;" % k
				continue
			var r: Array = _stand(seed_, st.arena, 20.0)
			if not (r[0] and r[3] and r[1] <= 17.0):
				bad += " %s: dry and level %s (%.1f bh apart), %.0f deg up, player one behind %s;" % [k, str(r[0]), r[4], r[1], str(r[3])]
		ok(bad == "", "seed %d: every kind's arena stands both on dry, level ground, player one behind, 20 bh ahead of the rival climbing 17 degrees at most on the match's ground%s" % [seed_, bad])
		if not one.is_empty():
			var r1: Array = _stand(seed_, one.arena, float(WorldStarts.data().first.aheadBH))
			ok(r1[0] and r1[3] and r1[1] <= 12.0 and r1[5][0] == 0, "seed %d: the first fight's folded range: a tier 3 skid from the rival never leaves the ground (%d times), %.0f deg up at most in the line's length, %.0f down" % [seed_, r1[5][0], r1[1], r1[2]])
			var fall: float = float(WorldStarts.data().first.fallDeg)
			ok(r1[6] <= fall + 0.5, "seed %d: the ground never falls away from the rival faster than the throw descends (%.1f deg at most, over any stretch from 10 bh)" % [seed_, r1[6]])
			var d1: float = _same(seed_, J, one.arena, float(WorldStarts.data()["any"].aheadBH))
			ok(d1 < 1.0, "seed %d: the match reads the call's own ground at every column of the first fight's line (largest difference %.1f units)" % [seed_, d1])
			var two: Dictionary = J.start("folded range", 0, {"first": true, "two": true})
			if not two.is_empty():
				var r2: Array = _stand(seed_, two.arena, float(WorldStarts.data().first.aheadBH))
				var d2: float = _same(seed_, J, two.arena, float(WorldStarts.data().first.aheadBH))
				ok(d2 < 1.0, "seed %d: the two-player start reads the same both ways (largest difference %.1f units)" % [seed_, d2])
				ok(r2[6] <= fall + 0.5 and r2[7] <= fall + 0.5, "seed %d: the two-player start: nor either way (%.1f and %.1f deg)" % [seed_, r2[6], r2[7]])
				ok(r2[0] and r2[5][0] == 0 and r2[5][1] == 0, "seed %d: the two-player start: neither skid leaves the ground (%d and %d times)" % [seed_, r2[5][0], r2[5][1]])
		for k in WorldStarts.KINDS:
			if not (k in kinds):
				ok(J.start(k).is_empty(), "seed %d: a kind the planet has none of (%s) gives nothing" % [seed_, k])
				break
	print("  note: %d of 4 planets have a folded range for the first fight" % folded)
	# a named ring gets the field line only when it is the whole planet
	var was: int = SimConst.PLANET_NC
	var P: WorldPlanet.Planet = WorldPlanet.make(7)
	var home: Array = WorldRingPick.placePoint(P, 0)
	var first_: Dictionary = WorldRingPick.arenaOf(WorldRingPick.roundSpec(home, SimCampaign.ringCols, 0.7))
	ok(SimCampaign.ringCols < was and not _line_(7, first_), "Campaign's first ring (%d columns round a home) is unchanged: no field line" % SimCampaign.ringCols)
	ok(not _line_(7, WorldRingPick.arenaOf(WorldRingPick.throughSpec(home, 1200, 0.7))), "a part ring (1200 of %d columns) gets no field line" % was)
	ok(_line_(7, WorldRingPick.arenaOf(WorldRingPick.throughSpec(home, was, 0.7))), "a whole ring the arena names has one")
	WorldTrench.setOn(false)
	print("STARTS: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
