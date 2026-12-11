extends "res://sim/world/tools/check_base.gd"
# A read-only summary of generated planets, as JSON, for a stylized campaign map drawn outside the game (World; EP brief w13-planet-summary). Not a check; the game never reads the output.
#   bash tools/godot-run.sh --path . --script res://sim/world/tools/campaign_map_export.gd [-- --out=res://docs/world/campaign-map-data --planets=7:medium,12:medium --turns=30,-45@600 --rings=41.65:-82.65:52.37 --grid]
# --turns (off by default) also writes turns-<seed>-<size>.json: the default opening ring after a route's turn or turns, made with the campaign planner's own functions. The planet files are the same with or without it.
# --grid (off by default) also writes grid-<seed>-<size>.json: the whole planet's heights and ground about 0.75 degrees apart, packed; ring-reader.js beside it reads any ring from that, outside the game.
# --rings (off by default) also writes rings-<seed>-<size>.json: the whole ring from any point on a compass heading (<lat>:<lon>:<heading>, degrees, heading clockwise from north), for a route that re-anchors.
# Everything comes from the real generator (a match is built for the default touch-down; the other touch-downs' rings are read with the same functions). Names come from the canon proposal (Everhold: planet 7,
# medium). The canon table was laid on the older geography, so no place of it is where it was; its written rule (which role each of the nine kept names plays) is applied to the planet as generated now, and
# nothing else is named. The planet's own data holds no names. The same code and data give the same bytes. Field meanings: docs/world/campaign-map-data/README.md.

const CANON := "res://docs/world/scratch-build/small-circles/canon/everhold.json"
const TOUCHES: Array = [3, 1, 2]   # 3 first: the default match's (data/biomes/world.json)
const MAP_W := 144
const MAP_H := 72
const GRID_W := 480   # --grid: cells round the equator (0.75 degrees: the spacing of a ring's 480 heights); a row has fewer toward a pole
const GRID_H := 240

var _builtCols := PackedByteArray()   # the last ring's columns and heights, for the check against the match
var _builtBase := PackedFloat32Array()
var _routes: Array = []   # --turns: [{name, steps: [[deg, column along the ring]]}]
var _points: Array = []   # --rings: [{name, lat, lon, heading}]
var _wantGrid: bool = false


func _init() -> void:
	var out: String = "res://docs/world/campaign-map-data"
	var planets: Array = ["7:medium", "12:medium", "3:medium", "13:small", "17:big"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--planets="):
			planets = Array(a.substr(10).split(","))
		if a == "--grid":
			_wantGrid = true
		if a.begins_with("--turns="):
			_routes = _parseRoutes(a.substr(8))
			if _routes.is_empty():
				print("campaign_map_export: --turns not understood: ", a.substr(8))
				end_check(1)
				return
		if a.begins_with("--rings="):
			_points = _parsePoints(a.substr(8))
			if _points.is_empty():
				print("campaign_map_export: --rings not understood: ", a.substr(8))
				end_check(1)
				return
	var bad: int = 0
	for spec in planets:
		var p: PackedStringArray = String(spec).split(":")
		var t0: int = Time.get_ticks_msec()
		var d: Dictionary = _planet(int(p[0]), p[1])
		if d.is_empty():
			bad += 1
			print("  FAIL ", spec)
			continue
		var path: String = "%s/planet-%s-%s.json" % [out, p[0], p[1]]
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(_json(d, "") + "\n")
		f.close()
		print("  wrote %s: %d places, %d on the main ring, %d spans, %d ranges (%d ms)" % [path, d.places.size(), d.rings[0].places.size(), d.rings[0].spans.size(), d.mountainRanges.size(), Time.get_ticks_msec() - t0])
		if not _routes.is_empty():
			t0 = Time.get_ticks_msec()
			var tj: Dictionary = _turns(int(p[0]), p[1], d)
			if tj.is_empty():
				bad += 1
				print("  FAIL turns ", spec)
				continue
			path = "%s/turns-%s-%s.json" % [out, p[0], p[1]]
			f = FileAccess.open(path, FileAccess.WRITE)
			f.store_string(_json(tj, "") + "\n")
			f.close()
			print("  wrote %s: %d turned ring(s) (%d ms)" % [path, tj.rings.size(), Time.get_ticks_msec() - t0])
		if not _points.is_empty():
			t0 = Time.get_ticks_msec()
			var rj: Dictionary = _fromPoints(int(p[0]), p[1], d)
			if rj.is_empty():
				bad += 1
				print("  FAIL rings ", spec)
				continue
			path = "%s/rings-%s-%s.json" % [out, p[0], p[1]]
			f = FileAccess.open(path, FileAccess.WRITE)
			f.store_string(_json(rj, "") + "\n")
			f.close()
			print("  wrote %s: %d ring(s) from a point (%d ms)" % [path, rj.rings.size(), Time.get_ticks_msec() - t0])
		if _wantGrid:
			t0 = Time.get_ticks_msec()
			var gj: Dictionary = _grid(int(p[0]), p[1], d)
			path = "%s/grid-%s-%s.json" % [out, p[0], p[1]]
			f = FileAccess.open(path, FileAccess.WRITE)
			var text: String = _json(gj, "") + "\n"
			f.store_string(text)
			f.close()
			print("  wrote %s: %d KB (%d ms)" % [path, text.length() / 1024, Time.get_ticks_msec() - t0])
	print("campaign_map_export: ", "ok" if bad == 0 else "%d failed" % bad)
	end_check(1 if bad > 0 else 0)


## --turns: routes split by commas; a route is turns joined by "+"; a turn is <degrees>[@<column>] (the column along the ring as it then is, from where it starts; none means 0).
## "all" or "all@<column>" is each of the campaign's bearings (data/biomes/campaign.json), both ways. Empty when any part is not that.
static func _parseRoutes(text: String) -> Array:
	var out: Array = []
	for route in text.split(","):
		if route == "all" or route.begins_with("all@"):
			var at: String = route.substr(4) if route.length() > 3 else "0"
			if not at.is_valid_int():
				return []
			for dg in WorldCampaign.data().turn.bearings:
				for sg in [1, -1]:
					out.append({"name": "%d@%d" % [int(dg) * sg, int(at)], "steps": [[float(int(dg) * sg), int(at)]]})
			continue
		var steps: Array = []
		for part in route.split("+"):
			var p: PackedStringArray = part.split("@")
			if p.size() > 2 or not p[0].is_valid_float() or (p.size() == 2 and not p[1].is_valid_int()):
				return []
			steps.append([p[0].to_float(), int(p[1]) if p.size() == 2 else 0])
		out.append({"name": route, "steps": steps})
	return out


## The planet as a grid of the ground a ring column reads (WorldField.sample): rows of latitude from the north, each with cells from longitude -180, fewer toward the poles so a cell is about as wide as
## it is tall. A height is one byte on a square-root scale (finest at sea level); the ground is the fine biome's index, run-length packed as [count, index] byte pairs. The settlement numbers and the places go
## with it, so that a reader can level a town as a match does.
func _grid(seed: int, size: String, planet: Dictionary) -> Dictionary:
	var P: WorldPlanet.Planet = WorldPlanet.make(seed)
	var F: WorldField.Field = WorldField.of(P)
	var widths: Array = []
	var hs := PackedFloat32Array()
	var gs := PackedByteArray()
	var lo: float = 0.0
	var hi: float = 0.0
	for row in range(GRID_H):
		var lat: float = 90.0 - (float(row) + 0.5) * 180.0 / float(GRID_H)
		var w: int = maxi(8, int(round(float(GRID_W) * SimDetMath.cos(deg_to_rad(lat)))))
		widths.append(w)
		for k in range(w):
			var q: Array = _dir(lat, -180.0 + (float(k) + 0.5) * 360.0 / float(w))
			WorldField.sample(F, q[0], q[1], q[2])
			hs.append(F.oh)
			gs.append(F.ofine)
			lo = minf(lo, F.oh)
			hi = maxf(hi, F.oh)
	var scale: float = _r(253.0 / (sqrt(-lo) + sqrt(hi)), 0.0001)
	var zero: int = int(ceil(sqrt(-lo) * scale))
	var hb := PackedByteArray()
	hb.resize(hs.size())
	for i in range(hs.size()):
		var h: float = hs[i]
		hb[i] = clampi(zero + int(round(sqrt(absf(h)) * scale * (1.0 if h >= 0.0 else -1.0))), 0, 255)
	var runs := PackedByteArray()
	var at: int = 0
	while at < gs.size():
		var n: int = 1
		while n < 255 and at + n < gs.size() and gs[at + n] == gs[at]:
			n += 1
		runs.append(n)
		runs.append(gs[at])
		at += n
	var names: Array = []
	for i in range(WorldClimate.data().fine.size()):
		names.append(_fineName(i))
	var places: Array = []
	for e in planet.places:
		places.append([e.id, "c" if e.kind == "city" else "t", e.lat, e.lon, e.radius])
	return {"schema": "world.campaign_map_grid/1",
		"planet": {"seed": seed, "generation": 3, "size": size, "dataHash": planet.planet.dataHash, "ringColumns": SimConst.NC, "columnUnits": SimConst.COL},
		"rowWidths": widths,
		"height": {"zero": zero, "scale": scale, "bytes": Marshalls.raw_to_base64(hb)},
		"ground": {"names": names, "runs": Marshalls.raw_to_base64(runs)},
		"settle": {"cityReach": P.c.cityReach, "townReach": P.c.townReach, "floor": WorldTerrain.SETTLE_FLOOR, "trim": WorldTerrain.TRIM_G, "blendCols": WorldTerrain.PLATFORM_BLEND, "minCols": 8},
		"places": places}


## --rings: rings split by commas, each <lat>:<lon>:<heading> in degrees. Empty when any part is not that.
static func _parsePoints(text: String) -> Array:
	var out: Array = []
	for one in text.split(","):
		var p: PackedStringArray = one.split(":")
		if p.size() != 3 or not p[0].is_valid_float() or not p[1].is_valid_float() or not p[2].is_valid_float() or absf(p[0].to_float()) > 90.0:
			return []
		out.append({"name": one, "lat": p[0].to_float(), "lon": p[1].to_float(), "heading": p[2].to_float()})
	return out


## The whole circle that leaves [lat, lon] on a compass heading (0 north, 90 east, on the map the exported lat and lon draw). A larger heading is to the right, the same sign as a --turns degree.
static func _specFrom(lat: float, lon: float, heading: float, cols: int) -> Dictionary:
	var t: Array = _dir(lat, lon)
	var a: float = deg_to_rad(lat)
	var o: float = deg_to_rad(lon)
	var h: float = deg_to_rad(heading)
	var north: Array = [-SimDetMath.sin(a) * SimDetMath.cos(o), SimDetMath.cos(a), -SimDetMath.sin(a) * SimDetMath.sin(o)]
	var east: Array = [-SimDetMath.sin(o), 0.0, SimDetMath.cos(o)]
	var v: Array = [north[0] * SimDetMath.cos(h) + east[0] * SimDetMath.sin(h), north[1] * SimDetMath.cos(h) + east[1] * SimDetMath.sin(h), north[2] * SimDetMath.cos(h) + east[2] * SimDetMath.sin(h)]
	return {"c": WorldPlanet._unit(WorldPlanet._cross(t, v)), "t": WorldPlanet._unit(t), "cols": cols}


## A ring spec read as the opening rings are, and built as a match whose ground it must equal. Empty if it does not.
func _readSpec(P: WorldPlanet.Planet, seed: int, size: String, spec: Dictionary, names: Dictionary) -> Dictionary:
	var arena: Dictionary = WorldRingPick.arenaOf(spec)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"planet": seed, "touch": TOUCHES[0], "arena": arena, "planetGen": 3, "planetSize": size, "intro": "skip"})
	var sl: WorldPlanet.Slice = WorldPlanet.sliceRing(seed, WorldRingPick.ringOfArena(arena))
	var r: Dictionary = _ring(P, sl, TOUCHES[0], names)
	var same: bool = not S.planetRing.is_empty() and _builtCols == WorldBiomes.planetCols and _builtBase == S.base
	SimCore.dispose(S)
	if not same:
		return {}
	r.erase("touchDown")
	return r


static func _namesOf(planet: Dictionary) -> Dictionary:
	var names: Dictionary = {}
	for e in planet.places:
		names[e.id] = {"name": e.name, "landmark": e.landmark}
	return names


## The whole ring from each --rings point.
func _fromPoints(seed: int, size: String, planet: Dictionary) -> Dictionary:
	var P: WorldPlanet.Planet = WorldPlanet.make(seed)
	var NC: int = SimConst.NC
	var names: Dictionary = _namesOf(planet)
	var rings: Array = []
	for pt in _points:
		var r: Dictionary = _readSpec(P, seed, size, _specFrom(pt.lat, pt.lon, pt.heading, NC), names)
		if r.is_empty():
			print("  FAIL ring ", pt.name, " differs from a match's own ground")
			return {}
		r["asked"] = {"lat": pt.lat, "lon": pt.lon, "heading": pt.heading}
		rings.append(r)
	return {"schema": "world.campaign_map_rings/1", "planet": {"seed": seed, "generation": 3, "size": size, "dataHash": planet.planet.dataHash, "ringColumns": NC}, "rings": rings}


## The default opening ring after each route: at each turn the ring is rebased to the point reached and turned there (the campaign planner's own two functions), and the result is read as the opening rings are.
## Each turned ring is also built as a match, and the ground read here is checked against that match's.
func _turns(seed: int, size: String, planet: Dictionary) -> Dictionary:
	var P: WorldPlanet.Planet = WorldPlanet.make(seed)
	var NC: int = SimConst.NC
	var first: WorldPlanet.Slice = WorldPlanet.sliceFor(seed, TOUCHES[0], PackedByteArray(), false, 1)
	var names: Dictionary = _namesOf(planet)
	var rings: Array = []
	for route in _routes:
		var spec: Dictionary = {"c": first.circ.get("c", first.circ.n), "t": first.circ.u, "cols": NC}
		var turns: Array = []
		for step in route.steps:
			var base: Dictionary = WorldCampaign.rebased(P, spec, NC / 2 + int(step[1]))
			spec = WorldCampaign.turnedSpec(P, base, NC / 2, float(step[0]))
			turns.append({"deg": float(step[0]), "atCol": int(step[1])})
		var r: Dictionary = _readSpec(P, seed, size, spec, names)
		if r.is_empty():
			print("  FAIL route ", route.name, " differs from a match's own ground")
			return {}
		r["route"] = route.name
		r["turns"] = turns
		rings.append(r)
	return {"schema": "world.campaign_map_turns/1", "planet": {"seed": seed, "generation": 3, "size": size, "dataHash": planet.planet.dataHash, "ringColumns": NC}, "fromTouchDown": TOUCHES[0], "rings": rings}


## JSON with sorted keys: a value that fits a line, or a list of plain values, is one line; anything else one entry a line.
static func _json(v, tab: String) -> String:
	var flat: String = JSON.stringify(v)
	if flat.length() <= 220 or not (v is Dictionary or v is Array):
		return flat
	var inner: String = tab + " "
	var parts: Array = []
	if v is Dictionary:
		var keys: Array = v.keys()
		keys.sort()
		for k in keys:
			parts.append(inner + JSON.stringify(str(k)) + ":" + _json(v[k], inner))
		return "{\n" + ",\n".join(parts) + "\n" + tab + "}"
	var plain: bool = true
	for e in v:
		if e is Dictionary or e is Array or e is String:
			plain = false
	if plain:
		return flat
	for e in v:
		parts.append(inner + _json(e, inner))
	return "[\n" + ",\n".join(parts) + "\n" + tab + "]"


static func _r(v: float, step: float) -> float:
	var s: float = snappedf(v, step)
	return 0.0 if s == 0.0 else s


## [lat, lon] in degrees of a unit direction: y is north, lon = atan2(z, x).
static func _ll(x: float, y: float, z: float) -> Array:
	return [_r(rad_to_deg(WorldPlanet.asinf(clampf(y, -1.0, 1.0))), 0.01), _r(rad_to_deg(WorldPlanet.atan2f(z, x)), 0.01)]


static func _dir(lat: float, lon: float) -> Array:
	var a: float = deg_to_rad(lat)
	var o: float = deg_to_rad(lon)
	var c: float = SimDetMath.cos(a)
	return [c * SimDetMath.cos(o), SimDetMath.sin(a), c * SimDetMath.sin(o)]


func _fineName(f: int) -> String:
	return String(WorldClimate.data().fine[f].name)


func _planet(seed: int, size: String) -> Dictionary:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"planet": seed, "touch": TOUCHES[0], "planetGen": 3, "planetSize": size, "intro": "skip"})
	if S.planetRing.is_empty():   # the setup fell back to the hand-made world
		SimCore.dispose(S)
		return {}
	var P: WorldPlanet.Planet = WorldPlanet.make(seed)
	var NC: int = SimConst.NC
	var canon: Dictionary = {}
	var cj = JSON.parse_string(FileAccess.get_file_as_string(CANON))
	if cj is Dictionary and int(cj.get("seed", -1)) == seed and size == "medium":
		canon = cj
	# ------------------------------------------------------------- places (the whole planet)
	var places: Array = []
	for i in range(P.n):
		var ll: Array = _ll(P.px[i], P.py[i], P.pz[i])
		WorldPlanet.surfAt(P, P.px[i], P.py[i], P.pz[i])
		var f: int = P.outF if P.outF >= 0 else P.outB
		places.append({"id": i, "kind": "city" if int(P.kind[i]) == WorldPlanet.KIND_CITY else "town", "lat": ll[0], "lon": ll[1], "radius": _r(P.rad[i], 1.0), "ground": _fineName(f), "name": null, "landmark": null})
	if not canon.is_empty():
		_nameByRole(P, places)
	var names: Dictionary = {}   # place id -> {name, landmark}
	for e in places:
		names[e.id] = {"name": e.name, "landmark": e.landmark}
	# ------------------------------------------------------------- the whole surface, coarse
	var codes: String = "0123456789abcdefghij"
	var rows: Array = []
	var land: PackedByteArray = PackedByteArray()
	land.resize(MAP_W * MAP_H)
	var grounds: Dictionary = {}
	for g in ["mountains", "ocean", "plains", "forest", "desert"]:
		var m := PackedByteArray()   # 1: a cell of this ground
		m.resize(MAP_W * MAP_H)
		grounds[g] = m
	var hts: PackedFloat32Array = PackedFloat32Array()
	hts.resize(MAP_W * MAP_H)
	var heightRows: Array = []
	var landW: float = 0.0
	var allW: float = 0.0
	var share: Dictionary = {}
	for row in range(MAP_H):
		var lat: float = 90.0 - (float(row) + 0.5) * 180.0 / float(MAP_H)
		var w: float = SimDetMath.cos(deg_to_rad(lat))   # an equirectangular cell's area
		var line: String = ""
		var hline: String = ""
		for k in range(MAP_W):
			var lon: float = -180.0 + (float(k) + 0.5) * 360.0 / float(MAP_W)
			var q: Array = _dir(lat, lon)
			WorldPlanet.surfAt(P, q[0], q[1], q[2])
			var f: int = P.outF if P.outF >= 0 else P.outB
			var h: float = P.outH
			line += codes[f]
			hline += "~" if h < 0.0 else codes[clampi(int(h / 400.0), 0, codes.length() - 1)]
			var idx: int = row * MAP_W + k
			hts[idx] = h
			land[idx] = 1 if h >= 0.0 else 0
			var g: String = "ocean" if h < 0.0 and P.outB == WorldPlanet.BIO_OCEAN else ["", "plains", "forest", "desert", "mountains", "", ""][P.outB] if h >= 0.0 else ""
			if g != "":
				grounds[g][idx] = 1
			allW += w
			if h >= 0.0:
				landW += w
			share[_fineName(f)] = float(share.get(_fineName(f), 0.0)) + w
		rows.append(line)
		heightRows.append(hline)
	for k in share.keys():
		share[k] = _r(share[k] / allW, 0.001)
	var legend: Dictionary = {}
	for f in range(WorldClimate.data().fine.size()):
		legend[codes[f]] = _fineName(f)
	# ------------------------------------------------------------- peaks and mountain ranges
	var peaks: Array = []
	for pk in WorldLandmarks.peaks(P):
		var ll: Array = _ll(pk.q[0], pk.q[1], pk.q[2])
		peaks.append({"lat": ll[0], "lon": ll[1], "height": _r(float(pk.h), 1.0)})
	var ranges: Array = _blobs(grounds.mountains, hts, 6)
	var regions: Array = []   # the largest stretch of each ground (ranges are listed on their own)
	for g in ["ocean", "plains", "forest", "desert"]:
		var bl: Array = _blobs(grounds[g], hts, 6)
		if not bl.is_empty():
			var top: Dictionary = bl[0]
			regions.append({"ground": g, "name": null, "lat": top.lat, "lon": top.lon, "cellCount": top.cellCount})
	for rg in ranges:
		rg["name"] = null
	if not canon.is_empty():   # canon's five region names, by their role: the great sea, the first plains, the great forest, the desert, the high range
		var role: Dictionary = {"ocean": "Longwater", "plains": "Furrowlea", "forest": "Deepholt", "desert": "Sunwaste"}
		for rg in regions:
			rg.name = role[rg.ground]
		if not ranges.is_empty():
			ranges[0].name = "Anvilfell"
	# ------------------------------------------------------------- the rings of the three touch-downs
	var rings: Array = []
	for t in TOUCHES:
		var sl: WorldPlanet.Slice = WorldPlanet.sliceFor(seed, t, PackedByteArray(), false, 1)
		if sl == null:
			continue
		rings.append(_ring(P, sl, t, names))
		if t == TOUCHES[0] and (_builtCols != WorldBiomes.planetCols or _builtBase != S.base):   # the ring read here is the ground the match stands on
			print("  FAIL the main ring differs from the match's own ground")
			SimCore.dispose(S)
			return {}
	var d: Dictionary = {
		"schema": "world.campaign_map/1",
		"planet": {"seed": seed, "generation": 3, "size": size, "dataHash": WorldPlanet.dataHash(3),
			"canonName": canon.get("planet", null),
			"ringColumns": NC, "columnUnits": SimConst.COL, "ringLengthUnits": float(NC) * SimConst.COL, "radiusUnits": _r(P.R, 1.0), "bodyHeightUnits": 75.0},
		"places": places,
		"rings": rings,
		"surface": {"width": MAP_W, "height": MAP_H, "legend": legend, "biomeRows": rows, "heightRows": heightRows, "heightStepUnits": 400.0, "landShare": _r(landW / allW, 0.001), "biomeShare": share},
		"mountainRanges": ranges,
		"regions": regions,
		"peaks": peaks,
	}
	SimCore.dispose(S)
	return d


## Canon's four role places (docs/world/canon-planet.md section 1): the hub city (nearest all the others), the town nearest it, the town farthest from it, the town on the coast. Only the hub has a landmark kept.
func _nameByRole(P: WorldPlanet.Planet, places: Array) -> void:
	var hub: int = -1
	var best: float = 1.0e30
	for i in range(P.n):
		if int(P.kind[i]) != WorldPlanet.KIND_CITY:
			continue
		var sum: float = 0.0
		for j in range(P.n):
			sum += WorldPlanet.acosf(clampf(P.px[i] * P.px[j] + P.py[i] * P.py[j] + P.pz[i] * P.pz[j], -1.0, 1.0))
		if sum < best:
			best = sum
			hub = i
	if hub < 0:
		return
	places[hub].name = "Bellgate"
	places[hub].landmark = "Clock Tower"
	var near: int = -1
	var far: int = -1
	var dn: float = 2.0
	var df: float = -2.0
	for j in range(P.n):
		if int(P.kind[j]) != WorldPlanet.KIND_TOWN:
			continue
		var dot: float = P.px[hub] * P.px[j] + P.py[hub] * P.py[j] + P.pz[hub] * P.pz[j]
		if dot > df:
			df = dot
			near = j
		if dot < dn:
			dn = dot
			far = j
	if near >= 0:
		places[near].name = "Kilnstead"
	if far >= 0 and far != near:
		places[far].name = "Farwatch"
	var coast: int = -1
	var most: int = 0
	for j in range(P.n):
		if int(P.kind[j]) != WorldPlanet.KIND_TOWN or j == near or j == far:
			continue
		var s: int = WorldSites.seaDirs(P, P.px[j], P.py[j], P.pz[j], P.rad[j] + 4000.0)
		if s > most:
			most = s
			coast = j
	if coast >= 0:
		places[coast].name = "Netmend"


## The connected stretches of the coarse map's marked cells (eight neighbours, the longitude wraps), largest first, those of at least `least` cells.
func _blobs(mark: PackedByteArray, hts: PackedFloat32Array, least: int) -> Array:
	var out: Array = []
	var seen := PackedByteArray()
	seen.resize(MAP_W * MAP_H)
	for start in range(MAP_W * MAP_H):
		if mark[start] == 0 or seen[start] == 1:
			continue
		var stack: Array = [start]
		seen[start] = 1
		var sum: Array = [0.0, 0.0, 0.0]
		var cells: Array = []
		var top: float = -1.0e18
		while not stack.is_empty():
			var c: int = stack.pop_back()
			var row: int = c / MAP_W
			var k: int = c % MAP_W
			var lat: float = 90.0 - (float(row) + 0.5) * 180.0 / float(MAP_H)
			var lon: float = -180.0 + (float(k) + 0.5) * 360.0 / float(MAP_W)
			var q: Array = _dir(lat, lon)
			var w: float = SimDetMath.cos(deg_to_rad(lat))
			sum = [sum[0] + q[0] * w, sum[1] + q[1] * w, sum[2] + q[2] * w]
			top = maxf(top, hts[c])
			cells.append(c)
			for dr in [-1, 0, 1]:
				for dk in [-1, 0, 1]:
					var r2: int = row + dr
					if r2 < 0 or r2 >= MAP_H:
						continue
					var n: int = r2 * MAP_W + ((k + dk + MAP_W) % MAP_W)
					if mark[n] == 1 and seen[n] == 0:
						seen[n] = 1
						stack.append(n)
		if cells.size() < least:
			continue
		var len2: float = maxf(sqrt(sum[0] * sum[0] + sum[1] * sum[1] + sum[2] * sum[2]), 1.0e-9)
		var ll: Array = _ll(sum[0] / len2, sum[1] / len2, sum[2] / len2)
		cells.sort()
		out.append({"lat": ll[0], "lon": ll[1], "cellCount": cells.size(), "top": _r(top, 1.0), "cells": cells})
	out.sort_custom(func(a, b): return a.cellCount > b.cellCount if a.cellCount != b.cellCount else a.cells[0] < b.cells[0])
	return out


## One touch-down's ring: its circle on the planet, its ground in order, and the places it passes. The ground is the match's own build (the settlement chords, the lakes).
func _ring(P: WorldPlanet.Planet, sl: WorldPlanet.Slice, touch: int, names: Dictionary) -> Dictionary:
	var NC: int = SimConst.NC
	var base: PackedFloat32Array = sl.heights.duplicate()
	var cols := PackedByteArray()
	cols.resize(NC)
	for i in range(NC):
		cols[i] = sl.biomes[i]
	var chords: Array = WorldPlanetWorld.chordsOf(sl, base)
	WorldPlanetWorld.settleBiomes(cols, base, chords)
	WorldPlanetWorld.platform(base, chords)
	var lakes: Array = WorldLakes.plan(base, chords, sl.fine, cols)
	_builtCols = cols
	_builtBase = base
	var tc: int = WorldPlanet.touchCol()
	var kinds: Array = []   # from the touch-down on
	var hs := PackedFloat32Array()
	hs.resize(NC)
	var landCols: int = 0
	for n in range(NC):
		var i: int = (tc + n) % NC
		var k: String
		if cols[i] == 7:
			k = "town"
		elif cols[i] == 8:
			k = "city"
		elif base[i] < 0.0:
			k = "sea_ice" if sl.fine[i] == WorldPlanet.BIO_SEA_ICE else "ocean"
		elif WorldLakes.flooded(lakes, base, i, NC):
			k = "lake"
		else:
			k = _fineName(sl.fine[i])
		if base[i] >= 0.0 and k != "lake":
			landCols += 1
		kinds.append(k)
		hs[n] = base[i]
	var spans: Array = []
	var from: int = 0
	for i in range(1, NC + 1):
		if i == NC or kinds[i] != kinds[from]:
			spans.append(_span(kinds[from], from, i - from, hs))
			from = i
	var bands: Array = []   # the spans for drawing: a stretch shorter than a hundredth of the ring (never a city or a town) is given to its longer neighbour, shortest first
	for sp in spans:
		bands.append([String(sp.ground), int(sp.from), int(sp.cols)])
	while bands.size() > 1:
		var at: int = -1
		for j in range(bands.size()):
			if bands[j][2] < NC / 100 and bands[j][0] != "city" and bands[j][0] != "town" and (at < 0 or bands[j][2] < bands[at][2]):
				at = j
		if at < 0:
			break
		var into: int = at - 1 if at == bands.size() - 1 or (at > 0 and bands[at - 1][2] >= bands[at + 1][2]) else at + 1
		var lo: int = mini(at, into)
		bands[lo] = [bands[into][0], bands[lo][1], bands[lo][2] + bands[lo + 1][2]]
		bands.remove_at(lo + 1)
		if lo > 0 and bands[lo - 1][0] == bands[lo][0]:
			bands[lo - 1][2] += bands[lo][2]
			bands.remove_at(lo)
			lo -= 1
		if lo + 1 < bands.size() and bands[lo + 1][0] == bands[lo][0]:
			bands[lo][2] += bands[lo + 1][2]
			bands.remove_at(lo + 1)
	var drawn: Array = []
	for bd in bands:
		drawn.append(_span(bd[0], bd[1], bd[2], hs))
	var held: Array = []
	for h in sl.held:
		var nm: Dictionary = names.get(int(h.id), {})
		var rel: int = posmod(int(h.col) - tc, NC)
		held.append({"id": int(h.id), "kind": "city" if int(h.kind) == WorldPlanet.KIND_CITY else "town", "col": rel, "at": _r(float(rel) / float(NC), 0.0001),
			"halfCols": _r(float(h.half) / SimConst.COL, 1.0), "offsetUnits": _r(float(h.d), 1.0), "name": nm.get("name", null), "landmark": nm.get("landmark", null)})
	held.sort_custom(func(a, b): return a.at < b.at if a.at != b.at else a.id < b.id)
	var line: Array = []
	for k in range(120):
		var i: int = (tc + k * NC / 120) % NC
		var q: Array = WorldPlanet.columnPoint(P, sl.circ, i)
		line.append(_ll(q[0], q[1], q[2]))
	var heightLine: Array = []
	for k in range(480):
		heightLine.append(_r(hs[(k * NC) / 480], 1.0))
	return {"touchDown": touch, "spans": spans, "bands": drawn, "places": held, "landShare": _r(float(landCols) / float(NC), 0.001), "line": line, "heights480": heightLine}


func _span(ground: String, from: int, n: int, hs: PackedFloat32Array) -> Dictionary:
	var lo: float = 1.0e18
	var hi: float = -1.0e18
	var sum: float = 0.0
	for j in range(from, from + n):
		lo = minf(lo, hs[j])
		hi = maxf(hi, hs[j])
		sum += hs[j]
	return {"from": from, "cols": n, "ground": ground, "water": ground == "ocean" or ground == "sea_ice" or ground == "lake",
		"meanHeight": _r(sum / float(n), 1.0), "minHeight": _r(lo, 1.0), "maxHeight": _r(hi, 1.0)}
