extends "res://sim/world/tools/check_base.gd"
## PROBE (print only): do the lakes stand on thin banks? (World, 28 December; EP.) On the new planets 7, 4, 5 and 9 at big, every lake of the match's lines at the three touch-downs: along its shore,
## walking outward from the waterline over the UNDUG ground (the field's, with the records' own shore fill; a match just laid, so nothing is dug), does the ground fall under the lake's level within 6,
## 12 and 20 body heights, and by how much. A shore place is a lake node beside a node that is not the lake's (at most MOST a lake, evenly taken); the walk goes from the one through the other in steps of
## a body height. It stops where it meets the same lake's water again (another arm) and counts water standing lower than the lake (another lake, the sea) as ground under the level.
##   godot --headless --path . --script res://sim/world/tools/lake_bank_count.gd [-- --planets=7,4,5,9 --sizes=big,medium --bank=off]
## THE BAR (lakes.json bank; set before any run): no shore place has undug ground more than 0.1 bh under its lake's level within 12 bh (water standing lower is counted apart). The run fails where one does;
## --bank=off is the control: the lakes as before, which must not meet it. It also counts what the rule did with each lake (kept, lowered, raised, none).
##
## WHY (added with the EP's ruling that a lake's level is its lowest way out): for the deepest such ground of each shore place within 12 bh, more than 0.1 bh under the level, it says which it is:
##   other water    water standing lower than the lake (another lake, the sea)
##   between nodes  the four field nodes round it all stand within 0.1 bh of the level or over it: only the fine ground dips
##   own cell       a node round it is under the level and one of them is the lake's
##   beyond         a node round it is under the level and none is the lake's
## and for each lake, AN ESTIMATE of the ruling's outcome from today's shore (nothing is flooded again): kept (no such ground), lowered (its depth less that ground still 1 bh or more), else raise or none.

const Lake = preload("res://sim/world/tools/lake_edge_check.gd")
const BH: float = 75.0
const DIST: Array = [6.0, 12.0, 20.0]
const MOST: int = 150
const UNDER: float = 2.0   # units under the level before ground counts as under it


func _node(F, idx: int) -> Array:
	var s2: int = F.side * F.side
	var f: int = idx / s2
	var rem: int = idx - f * s2
	var j: int = rem / F.side
	return WorldField.dirOf(f, rem - j * F.side, j, F.N)


func _inLake(F, nodes: Dictionary, idx: int) -> bool:
	if nodes.has(idx):
		return true
	for t in WorldWaterRec._twins(F, idx):
		if nodes.has(t):
			return true
	return false


## (World, 28 December; EP: beyond a rim that holds is fine and doesn't count.) "open" is the ground under the level with nothing at or over the level between it and the water: there the water would be
## seen standing over land. Past the first sample at or over the level a dip is behind a rim. The samples are a body height apart.
## One shore place: {} when the walk finds no water at the lake's node or never leaves it, else {"under": the greatest depth under the level (bh) within each of DIST}.
func _walk(S: SimState, a: Array, b: Array, level: float) -> Dictionary:
	var worst: float = 0.0
	var worstAt: Array = []
	var worstWet: bool = false
	var rimmed: bool = false      # the ground has stood at or over the level since the water ended
	var openDeep: float = 0.0     # the deepest ground under the level before that (bh), within DIST[1]
	var openAt: Array = []
	var openWet: bool = false
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var ex: float = b[0] - a[0]
	var ey: float = b[1] - a[1]
	var ez: float = b[2] - a[2]
	var len_: float = sqrt(ex * ex + ey * ey + ez * ez) * R
	if len_ < 1.0:
		return {}
	var under: Array = [0.0, 0.0, 0.0]
	var shore: float = -1.0   # units along the walk where the water ended
	var wetSeen: bool = false
	var u: float = 0.0
	while u <= len_ + float(DIST[DIST.size() - 1]) * BH:
		var t: float = u / len_
		var at: Array = WorldFill._at(S, WorldPlanet._unit([a[0] + ex * t, a[1] + ey * t, a[2] + ez * t]), 1)
		var h: float = at[0]
		var w: float = at[1]
		var wet: bool = w > WorldStore.DRY * 0.5
		var own: bool = wet and absf(w - level) <= UNDER
		if shore < 0.0:
			if own:
				wetSeen = true
			elif not wetSeen:
				return {}   # no water of this lake at its own node (a node the ground fill left dry)
			else:
				shore = u
		if shore >= 0.0:
			if own:
				break
			var low: float = w if wet else h
			var d: float = (u - shore) / BH
			if low >= level - UNDER:
				rimmed = true
			elif not rimmed and d <= float(DIST[1]) and (level - low) / BH > maxf(openDeep, 0.1):
				openDeep = (level - low) / BH
				openAt = WorldPlanet._unit([a[0] + ex * t, a[1] + ey * t, a[2] + ez * t])
				openWet = wet
			if d <= float(DIST[1]) and (level - low) / BH > maxf(worst, 0.1):
				worst = (level - low) / BH
				worstAt = WorldPlanet._unit([a[0] + ex * t, a[1] + ey * t, a[2] + ez * t])
				worstWet = wet
			if low < level - UNDER:
				for k in range(DIST.size()):
					if d <= float(DIST[k]):
						under[k] = maxf(under[k], (level - low) / BH)
		u += BH
	return {} if shore < 0.0 else {"under": under, "worst": worst, "at": worstAt, "wet": worstWet, "open": openDeep, "openAt": openAt, "openWet": openWet}


## For an open place (ground under the level, no rim between it and the water): what the lowest corner of its cell is to this lake, dug floors counted.
func _open(F, rec: Dictionary, nodes: Dictionary, level: float, q: Array) -> String:
	WorldField._locate(q[0], q[1], q[2], F.N)
	var face: int = WorldField._lf
	var i: int = clampi(int(WorldField._la), 0, F.N - 1)
	var j: int = clampi(int(WorldField._lb), 0, F.N - 1)
	var dug: Dictionary = rec.get("dug", {})
	var low: float = INF
	var at: int = -1
	for k in range(4):
		var idx: int = WorldField.ensure(F, face, i + (k & 1), j + (k >> 1))
		var h: float = float(dug[idx]) if dug.has(idx) else F.h[idx]
		if h < low:
			low = h
			at = idx
	if low >= level - 0.1 * BH:
		return "a dip between nodes that stand at the level"
	if _inLake(F, nodes, at):
		return "beside its own water node"
	if dug.has(at):
		return "a floor the dig or the lowering cut, outside the water"
	if F.h[at] < WorldWater.SEA_LEVEL:
		return "ground under the sea's level"
	return "natural ground outside the water"


## Which kind of ground it is at q, more than 0.1 bh under the lake's level (the head says the four).
func _why(F, nodes: Dictionary, level: float, q: Array, wet: bool) -> String:
	if wet:
		return "other water"
	WorldField._locate(q[0], q[1], q[2], F.N)
	var face: int = WorldField._lf
	var i: int = clampi(int(WorldField._la), 0, F.N - 1)
	var j: int = clampi(int(WorldField._lb), 0, F.N - 1)
	var low: float = INF
	var mine: bool = false
	for k in range(4):
		var idx: int = WorldField.ensure(F, face, i + (k & 1), j + (k >> 1))
		low = minf(low, F.h[idx])
		mine = mine or _inLake(F, nodes, idx)
	if low >= level - 0.1 * BH:
		return "between nodes"
	return "own cell" if mine else "beyond"


func _pct(v: PackedFloat64Array, share: float) -> float:
	return v[mini(v.size() - 1, int(share * float(v.size())))] if not v.is_empty() else 0.0


func _say(what: String, places: int, deep: Array, drops: PackedFloat64Array) -> void:
	for k in range(DIST.size()):
		var v: PackedFloat64Array = deep[k].duplicate()
		v.sort()
		print("  PROBE %s: within %.0f bh of the waterline the ground falls under the lake's level at %d of %d shore places (%.1f%%); by %.1f bh in the middle, %.1f at nine in ten, %.1f at most" % [what, DIST[k], v.size(), places,
			100.0 * float(v.size()) / maxf(1.0, float(places)), _pct(v, 0.5), _pct(v, 0.9), _pct(v, 1.0)])
	var d: PackedFloat64Array = drops.duplicate()
	d.sort()
	var any: int = 0
	for x in d:
		any += 1 if x > 0.0 else 0
	print("  PROBE %s: %d of %d lakes have such ground within 12 bh; the deepest of it under each of those lakes: %.1f bh in the middle, %.1f at most" % [what, any, d.size(),
		_pct(d.slice(d.size() - any), 0.5), _pct(d, 1.0)])


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return fallback


## --giant=on|off: the three lines go through the planet's giant (bearings 0, 60 and 120 degrees) instead of the touch-downs; off takes the same lines with the giants' rule switched off, to compare.
func _giantArenas(planet: int, size: String) -> Array:
	var cols: int = WorldPlanetSize.colsOf({"planetGen": 3, "planetSize": size})
	SimConst.setPlanet(cols)
	WorldRanges.setOn(true)
	WorldRanges.setGiantRule(true)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, Lake.SEED, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": planet, "touch": 0, "planetGen": 3, "planetSize": size})
	var P: WorldPlanet.Planet = WorldPlanet.make(int(S.planetRing.seed))
	SimCore.dispose(S)
	WorldField.height(P, 0.0, 0.0, 1.0)
	if P.plates == null or P.plates.giants.is_empty():
		return []
	var g: PackedFloat64Array = P.plates.giants
	var o: int = int(g[0]) * WorldRanges.PAIR
	var T: PackedFloat64Array = P.plates.pairs
	var a: float = g[1]
	var e: float = sqrt(1.0 - a * a)
	var p := Vector3(T[o + 10] * e + T[o + 4] / T[o + 7] * a, T[o + 11] * e + T[o + 5] / T[o + 7] * a, T[o + 12] * e + T[o + 6] / T[o + 7] * a).normalized()
	var east := Vector3(p.z, 0.0, -p.x).normalized()
	var north: Vector3 = p.cross(east)
	var out: Array = []
	for deg in [0.0, 60.0, 120.0]:
		var u: Vector3 = east * cos(deg_to_rad(deg)) + north * sin(deg_to_rad(deg))
		var c: Vector3 = p.cross(u).normalized()
		out.append(WorldRingPick.arenaOf({"cols": cols, "c": [c.x, c.y, c.z], "t": [p.x, p.y, p.z]}))
	print("GIANT planet %d, %s: at %.3f %.3f %.3f, three lines through it, the rule %s for the matches" % [planet, size, p.x, p.y, p.z, _arg("giant", "")])
	return out


func _init() -> void:
	var planets: Array = [7, 4, 5, 9]
	var sizes: Array = ["big"]
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--planets="):
			planets = Array(str(arg).get_slice("=", 1).split(",")).map(func(s): return int(s))
		if str(arg).begins_with("--sizes="):
			sizes = Array(str(arg).get_slice("=", 1).split(","))
	for arg in OS.get_cmdline_user_args():
		if str(arg) == "--bank=off":
			WorldWaterRec.bankOverride = 0
	var bars: int = 0
	var openDrops := PackedFloat64Array()
	var openWhy: Dictionary = {}
	var allBank: Dictionary = {}
	WorldDeep.setOn(true)
	WorldRanges.setOn(true)
	WorldCraters.setCutOnly(true)
	WorldCraters.setFlattenHeld(true)
	var allPlaces: int = 0
	var allDeep: Array = [PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array()]
	var allDrops := PackedFloat64Array()
	var allWhy: Dictionary = {}
	var allOut: Dictionary = {}
	var jobs: Array = []
	for size_ in sizes:
		for planet_ in planets:
			jobs.append([size_, planet_])
	for one in jobs:
		var size: String = one[0]
		var planet: int = one[1]
		var started: int = Time.get_ticks_msec()
		var seen: Dictionary = {}
		var places: int = 0
		var dry: int = 0
		var deep: Array = [PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array()]
		var drops := PackedFloat64Array()
		var why: Dictionary = {}
		var outcome: Dictionary = {}
		var giant: String = _arg("giant", "")
		var arenas: Array = _giantArenas(planet, size) if giant != "" else []
		if giant != "":
			if arenas.size() != 3:
				print("  FAIL planet %d, %s: no giant to take lines through" % [planet, size])
				quit(1)
				return
			WorldRanges.setGiantRule(giant == "on")
		for touch in (Lake.TOUCHES if giant == "" else arenas.size()):
			WorldFill.setFlood(true)
			var S: SimState = SimCore.createSim()
			var su: Dictionary = {"intro": false, "horde": false, "planet": planet, "planetGen": 3, "planetSize": size}
			if giant == "":
				su["touch"] = touch
			else:
				su["arena"] = arenas[touch]
			SimCore.newMatch(S, Lake.SEED, {"p1": false, "p2": false}, su)
			for t in range(3):
				SimCore.step(S)
			S.out.fx.clear()
			S.out.feed.clear()
			if S.frame == null:
				SimCore.dispose(S)
				continue
			var F = WorldField.of(WorldPlanet.make(int(S.planetRing.seed)))
			for rec in S.fieldRecs:
				if str(rec.k) != "lake":
					continue
				var level: float = float(rec.level)
				var c: Array = rec.c
				var key: String = "%.4f %.4f %.4f %.0f" % [c[0], c[1], c[2], level]
				if seen.has(key):
					continue
				seen[key] = true
				if rec.has("bank"):
					allBank["%s %d" % [size, planet]] = allBank.get("%s %d" % [size, planet], {"kept": 0, "lowered": 0, "raised": 0, "none": 0})
					allBank["%s %d" % [size, planet]][rec.bank] += 1
				var nodes: Dictionary = rec.nodes
				var ids: Array = nodes.keys()
				ids.sort()
				var edges: Array = []
				for idx in ids:
					var nb: Array = WorldWaterRec._nb4(F, int(idx))
					for k in range(4):
						if not _inLake(F, nodes, int(nb[k])):
							edges.append([int(idx), int(nb[k])])
				var step: int = maxi(1, edges.size() / MOST)
				var drop: float = 0.0
				var walked: int = 0
				for i in range(0, edges.size(), step):
					var r: Dictionary = _walk(S, _node(F, edges[i][0]), _node(F, edges[i][1]), level)
					if r.is_empty():
						dry += 1
						continue
					walked += 1
					places += 1
					for k in range(DIST.size()):
						if float(r.under[k]) > 0.0:
							deep[k].append(float(r.under[k]))
					drop = maxf(drop, float(r.under[1]))
					if float(r.worst) > 0.0:
						var w: String = _why(F, nodes, level, r.at, bool(r.wet)) + (", dug lake" if rec.has("dug") else "")
						why[w] = int(why.get(w, 0)) + 1
					if float(r.open) > 0.0 and not bool(r.openWet):
						bars += 1
						openDrops.append(float(r.open))
						var ow: String = _open(F, rec, nodes, level, r.openAt) + (", dug lake" if rec.has("dug") else "")
						openWhy[ow] = int(openWhy.get(ow, 0)) + 1
				if walked > 0:
					drops.append(drop)
					var floor_: float = INF   # the lake's deepest node: its dug floor where it has one
					var dug: Dictionary = rec.get("dug", {})
					for idx in ids:
						floor_ = minf(floor_, float(dug[idx]) if dug.has(idx) else F.h[int(idx)])
					var depth: float = (level - floor_) / BH
					var o: String = "kept" if drop <= 0.1 else ("lowered" if depth - drop >= 1.0 else "raise or none")
					outcome[o] = int(outcome.get(o, 0)) + 1
			SimCore.dispose(S)
		print("planet %d, %s: %d lakes, %d shore places walked (%d passed over with no water at the lake's node), %d s" % [planet, size, drops.size(), places, dry, (Time.get_ticks_msec() - started) / 1000])
		print("  WHY planet %d, %s: the deepest ground over 0.1 bh under within 12 bh, by shore place %s; lakes by the ruling (estimate) %s" % [planet, size, str(why), str(outcome)])
		for k in why:
			allWhy[k] = int(allWhy.get(k, 0)) + int(why[k])
		for k in outcome:
			allOut[k] = int(allOut.get(k, 0)) + int(outcome[k])
		_say("planet %d" % planet, places, deep, drops)
		allPlaces += places
		for k in range(DIST.size()):
			allDeep[k].append_array(deep[k])
		allDrops.append_array(drops)
	print("all planets: %d lakes, %d shore places" % [allDrops.size(), allPlaces])
	_say("all", allPlaces, allDeep, allDrops)
	print("  WHY all: by shore place %s; lakes by the ruling (estimate) %s" % [str(allWhy), str(allOut)])
	var lakes: int = 0
	var gone: int = 0
	for k in allBank:
		var o: Dictionary = allBank[k]
		var n: int = o.kept + o.lowered + o.raised + o.none
		lakes += n
		gone += o.none
		print("  LAKES planet %s: %d kept, %d lowered, %d bank raised, %d gone of %d%s" % [k, o.kept, o.lowered, o.raised, o.none, n, "  <- MORE THAN A QUARTER GONE" if o.none * 4 > n else ""])
	print("  LAKES all: %d of %d gone" % [gone, lakes])
	openDrops.sort()
	print("  OPEN all: %d shore places of %d where the water would stand over land (no rim between), by %.1f bh in the middle, %.1f at most; %s. Dips behind a rim are in the lines above and don't count" % [bars, allPlaces, _pct(openDrops, 0.5), _pct(openDrops, 1.0), str(openWhy)])
	print("LAKE BANK BAR: %s (%d shore places of %d with ground over 0.1 bh under the level within 12 bh and no rim between)" % ["met" if bars == 0 else "NOT met", bars, allPlaces])
	print("LAKE BANK COUNT: done" if allPlaces > 0 else "LAKE BANK COUNT: found no shore to walk")
	end_check(0 if allPlaces > 0 and bars == 0 else 1)
