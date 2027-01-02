extends SceneTree
## Places the towns of the changed planets (docs/world/towns-on-new-ground.md): today's towns, each where it stands today unless the changed ground would cost it buildings, then moved a short way
## to the nearest spot that keeps them. Two runs:
##   with the planet change OFF:  -- --today=<file>                 writes where today's towns stand and what each holds
##   with the planet change ON:   -- --from=<file> [--merge]        places them and writes data/biomes/places-new-planet.json
## Both take --planets=1,2 and --sizes=medium,big (default: every planet 1 to 12 at every size offered). --merge keeps the file's other planets.

const STEP: int = 3                 # a candidate is first counted on every third building
const WANT: float = 0.98            # a town is content with this share of today's buildings
const ROUNDS: int = 3               # the rivers bend round the towns, so the towns are gone over again after they move
const RINGS: Array = [0.25, 0.5, 0.75, 1.0, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0, 6.0, 8.0, 10.0, 12.0]   # how far a town may be looked for, in its own radius
const BEARINGS: int = 16
const NEAR: float = 12000.0         # units: "near where it stood". A town goes further only if it would otherwise keep under half its buildings

var circ: Dictionary = {}


func _init() -> void:
	WorldFieldCache.enabledOverride = 0
	WorldPlacesTable.ignore = true
	circ = WorldPlanet.circleOf([1.0, 0.0, 0.0], [0.0, 0.0, 1.0])
	var planets: Array = []
	for p in _arg("planets", "1,2,3,4,5,6,7,8,9,10,11,12").split(","):
		planets.append(int(p))
	var sizes: PackedStringArray = _arg("sizes", ",".join(PackedStringArray(WorldPlanetSize.names(true)))).split(",")
	var today: String = _arg("today", "")
	if today != "":
		_today(today, planets, sizes)
	else:
		_place(_arg("from", ""), planets, sizes, "--merge" in OS.get_cmdline_user_args())
	quit(0)


func _make(planet: int, size: String) -> WorldPlanet.Planet:
	SimConst.setPlanet(WorldPlanetSize.colsOf({"planet": planet, "planetSize": size}))
	WorldClimate.useGen(3)
	WorldPlanet.forget()
	return WorldPlanet.make(planet)


## The buildings place `i` would hold, laid by itself on its own platform. step over 1: a quick count of every step-th building of its plan.
func _count(P: WorldPlanet.Planet, i: int, step: int = 1) -> Dictionary:
	var S: SimState = SimCore.createSim()
	S.fieldRecs = WorldField.recordsOf(P, [i])
	var J := WorldPlan.LayFreeJob.new(S, P, i, circ)
	if step <= 1:
		var r: Dictionary = J.finish()
		var kinds: Dictionary = {}
		for b in r.buildings:
			kinds[str(b.kind)] = int(kinds.get(str(b.kind), 0)) + 1
		SimCore.dispose(S)
		return {"n": r.buildings.size(), "kinds": kinds}
	J.step()   # sets the plan up
	var tried: int = 0
	for k in range(0, J.geo.b.size(), step):
		J._building(J.geo.b[k])
		tried += 1
	var share: float = float(J.kept.size()) / float(maxi(1, tried))
	SimCore.dispose(S)
	return {"n": int(share * float(J.geo.b.size())), "share": share}


func _today(path: String, planets: Array, sizes: PackedStringArray) -> void:
	var out: Dictionary = {}
	for size in sizes:
		out[size] = {}
		for p in planets:
			var P: WorldPlanet.Planet = _make(p, size)
			var rows: Array = []
			var total: int = 0
			for i in range(P.n):
				var c: Dictionary = _count(P, i)
				total += c.n
				rows.append({"at": [int(P.kind[i]), SimMathx.bits(P.px[i]), SimMathx.bits(P.py[i]), SimMathx.bits(P.pz[i]), P.rad[i]], "n": c.n, "kinds": c.kinds})
			out[size][str(p)] = rows
			print("TODAY %s planet %d: %d towns, %d buildings" % [size, p, P.n, total])
			FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(out))


func _arc(P: WorldPlanet.Planet, a: Array, i: int) -> float:
	return P.R * WorldPlanet.acosf(clampf(a[0] * P.px[i] + a[1] * P.py[i] + a[2] * P.pz[i], -1.0, 1.0))


## Whether place `i` may stand at q: no sea, ice, volcano or high range at its middle, no nearer a neighbour than today's rule (or than it stands today), and not in a polar cap it was not in.
func _allowed(P: WorldPlanet.Planet, i: int, q: Array, gaps: float, polar: float) -> float:
	var s: float = WorldSites.score(P, int(P.kind[i]), q[0], q[1], q[2])
	if s <= -1.0e8 or WorldPlan.barredGround(P, q) or absf(q[1]) > polar:
		return -1.0e9
	for j in range(P.n):
		if j != i and _arc(P, q, j) - P.rad[i] - P.rad[j] < gaps:
			return -1.0e9
	return s


func _gap(P: WorldPlanet.Planet, i: int) -> float:
	var g: float = 1.0e9
	var q: Array = [P.px[i], P.py[i], P.pz[i]]
	for j in range(P.n):
		if j != i:
			g = minf(g, _arc(P, q, j) - P.rad[i] - P.rad[j])
	return g


func _move(P: WorldPlanet.Planet, i: int, q: Array) -> void:
	P.px[i] = q[0]
	P.py[i] = q[1]
	P.pz[i] = q[2]


## Looks for a better spot for place `i`, near where it stands today (home), and moves it there. Returns the count it then holds.
var _near: float = NEAR


func _search(P: WorldPlanet.Planet, i: int, home: Array, want: int, have: int, gaps: float, polar: float) -> int:
	var best: int = have
	var at: Array = [P.px[i], P.py[i], P.pz[i]]
	var e: Array = WorldPlanet._unit(WorldPlanet._cross([0.0, 1.0, 0.0], home))
	var n: Array = WorldPlanet._cross(home, e)
	for ring in range(RINGS.size()):
		if RINGS[ring] * P.rad[i] > _near and best >= int(0.5 * float(want)):
			break
		var d: float = RINGS[ring] * P.rad[i] / P.R
		var found: Array = []   # [score, count, q]
		for b in range(BEARINGS):
			var a: float = 2.0 * SimMathx.PI * (float(b) + 0.5 * float(ring % 2)) / float(BEARINGS)
			var u: float = d * SimDetMath.cos(a)
			var v: float = d * SimDetMath.sin(a)
			var q: Array = WorldPlanet._unit([home[0] + u * e[0] + v * n[0], home[1] + u * e[1] + v * n[1], home[2] + u * e[2] + v * n[2]])
			var s: float = _allowed(P, i, q, gaps, polar)
			if s <= -1.0e8:
				continue
			_move(P, i, q)
			if _count(P, i, STEP).n < int(0.92 * float(mini(want, best + 1))):
				continue
			var c: int = _count(P, i).n
			if c >= want:
				found.append([s, c, q])
			if c > best:
				best = c
				at = q
		if not found.is_empty():   # the nearest ring that serves; on it the ground a town would choose first
			found.sort_custom(func(x, y): return x[0] > y[0] or (x[0] == y[0] and x[1] > y[1]))
			_move(P, i, found[0][2])
			return found[0][1]
	_move(P, i, at)
	return best


func _place(from: String, planets: Array, sizes: PackedStringArray, merge: bool) -> void:
	var T = JSON.parse_string(FileAccess.get_file_as_string(from))
	if not (T is Dictionary):
		push_error("places_bake: no --from file")
		return
	var made: Dictionary = WorldPlacesTable.made()
	var out: Dictionary = {}
	var sums: Dictionary = {}   # today's buildings, by size and planet: what each set is held against (places_check.gd)
	if merge and FileAccess.file_exists(WorldPlacesTable.PATH):
		var was = JSON.parse_string(FileAccess.get_file_as_string(WorldPlacesTable.PATH))
		if was is Dictionary and JSON.stringify(was.get("made", {})) == JSON.stringify(made):
			out = was.sizes
			sums = was.get("today", {})
	for size in sizes:
		var cols: String = str(WorldPlanetSize.colsOf({"planet": 1, "planetSize": size}))
		for p in planets:
			if not T.get(size, {}).has(str(p)):
				continue
			var t0: int = Time.get_ticks_msec()
			var rows: Array = T[size][str(p)]
			var P: WorldPlanet.Planet = _make(p, size)
			WorldPlacesTable.apply(P, rows.map(func(r): return r.at))
			P.majors = null
			var polar: float = float(P.c.placeYMax)
			var count: Array = []
			var moved: Dictionary = {}
			count.resize(P.n)
			_near = NEAR
			for round_ in range(2 * ROUNDS):
				if round_ >= ROUNDS:   # the second set of rounds: only a planet still under 95 in 100, and then a town may go as far as it needs
					var have_: int = 0
					var was_: int = 0
					for i in range(P.n):
						have_ += _count(P, i).n
						was_ += int(rows[i].n)
					if have_ >= int(ceil(0.95 * float(was_))):
						break
					_near = 1.0e9
				P.majors = null   # the big rivers are routed round the towns where they now stand
				var changed: int = 0
				for i in range(P.n):
					var want: int = int(ceil(float(_arg("want", str(WANT) if round_ < ROUNDS else "1.0")) * float(rows[i].n)))   # a planet still under 95 in 100 after the first rounds: every town looks for every building
					count[i] = _count(P, i).n
					if count[i] >= want:
						continue
					var at: Array = rows[i].at
					var home: Array = [SimMathx.f64(at[1]), SimMathx.f64(at[2]), SimMathx.f64(at[3])]
					var gaps: float = minf(float(P.c.placeGap), maxf(0.0, _gap(P, i)))
					var here: Array = [P.px[i], P.py[i], P.pz[i]]
					count[i] = _search(P, i, home, want, count[i], gaps, maxf(polar, absf(home[1])))
					if count[i] < int(floor(0.9 * float(rows[i].n))):   # still short: it may stand closer to its neighbours than the rule asks
						count[i] = _search(P, i, home, want, count[i], 0.0, maxf(polar, absf(home[1])))
					if str(here) != str([P.px[i], P.py[i], P.pz[i]]):
						moved[i] = _arc(P, home, i)
						changed += 1
				if changed == 0 and round_ >= ROUNDS:
					break
			P.majors = null
			var total: int = 0
			var was_total: int = 0
			var short_: String = ""
			var lost: String = ""
			var out_rows: Array = []
			for i in range(P.n):
				var c: Dictionary = _count(P, i)
				total += c.n
				was_total += int(rows[i].n)
				if c.n < int(floor(0.9 * float(rows[i].n))):
					short_ += " %d:%d/%d" % [i, c.n, int(rows[i].n)]
				for k in rows[i].kinds:   # a kind the town had and lost altogether (its landmarks are single buildings)
					if not c.kinds.has(k):
						lost += " %d:%s" % [i, k]
				out_rows.append([int(P.kind[i]), SimMathx.bits(P.px[i]), SimMathx.bits(P.py[i]), SimMathx.bits(P.pz[i]), P.rad[i]])
			if not out.has(cols):
				out[cols] = {}
			out[cols][str(p)] = out_rows
			if not sums.has(cols):
				sums[cols] = {}
			sums[cols][str(p)] = was_total
			var units: float = 0.0
			var how: Array = moved.values()
			how.sort()
			for i in moved:
				units = maxf(units, moved[i])
			print("PLACED %s planet %d: %d of %d buildings (%.1f%%), %d towns moved (half within %d units, furthest %d); under nine tenths:%s; kinds gone:%s; %d s" % [size, p, total, was_total, 100.0 * float(total) / float(maxi(1, was_total)), moved.size(), int(how[how.size() / 2]) if not how.is_empty() else 0, int(units), short_ if short_ != "" else " none", lost if lost != "" else " none", (Time.get_ticks_msec() - t0) / 1000])
			if not ("--dry" in OS.get_cmdline_user_args()):
				_write(made, out, sums)


func _write(made: Dictionary, sizes: Dictionary, sums: Dictionary) -> void:
	var lines: PackedStringArray = ["{", " \"schema\": \"biomes.places-moved/1\",",
		" \"_about\": \"Where the towns of the changed planets stand: today's towns, moved only where the new ground would cost them buildings. By size (the planet's columns) and planet: [kind, x, y, z (bits), radius]. Written by sim/world/tools/places_bake.gd; read by sim/world/places_table.gd while the data files are what it was made on (made).\",",
		" \"made\": %s," % JSON.stringify(made), " \"today\": %s," % JSON.stringify(sums), " \"sizes\": {"]
	var cs: Array = sizes.keys()
	cs.sort_custom(func(a, b): return int(a) < int(b))
	for c in range(cs.size()):
		lines.append("  %s: {" % JSON.stringify(cs[c]))
		var ps: Array = sizes[cs[c]].keys()
		ps.sort_custom(func(a, b): return int(a) < int(b))
		for i in range(ps.size()):
			var towns: PackedStringArray = []
			for r in sizes[cs[c]][ps[i]]:
				towns.append("[%d,\"%s\",\"%s\",\"%s\",%s]" % [int(r[0]), r[1], r[2], r[3], JSON.stringify(float(r[4]))])
			lines.append("   %s: [%s]%s" % [JSON.stringify(ps[i]), ",".join(towns), "," if i < ps.size() - 1 else ""])
		lines.append("  }%s" % ("," if c < cs.size() - 1 else ""))
	lines.append(" }")
	lines.append("}")
	FileAccess.open(WorldPlacesTable.PATH, FileAccess.WRITE).store_string("\n".join(lines) + "\n")


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return def
