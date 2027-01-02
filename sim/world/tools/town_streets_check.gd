extends SceneTree
## town_streets (docs/world/pending/town-streets/): do the far towns' buildings stand inside the bands the table paints? On big planets 7, 4, 5 and 9, the match
## started as the game starts it (SimCore.beginMatch and its steps). Prints, a planet: towns, far buildings, how many stand outside every band, how many
## stand on a painted street, the same with every town's heading turned 10 degrees (the control), and how many towns reach one ground tile. Then: a second
## sim and a rematch must not lose or change a table. The last line is the verdict.
##
##   godot --headless --path . --script res://sim/world/tools/town_streets_check.gd

const PLANETS: Array = [7, 4, 5, 9]
const TILES: Array = [800.0, 12800.0]   # render/core/tile_ground.gd's smallest and largest mesh
const SLACK: float = 5.0                # units

var failed: int = 0


func _say(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
	print("%s %s" % ["ok  " if ok else "FAIL", what])


func _match(S: SimState, planet: int) -> void:
	var j = SimCore.beginMatch(S, 1, {}, {"planet": planet, "planetGen": 3, "planetSize": "big", "horde": true, "waves": 2, "v2": [true, true], "touch": 1})
	while not j.step():
		pass


## The table's two parts timed (laying the places, cutting the streets under the houses), and the near-towns cut against every town: the same table to the bit.
func _parts(S: SimState, planet: int) -> void:
	var n: Dictionary = S.get_meta(WorldTownStreets.NOTE)
	var ms: Array = []
	var tabs: Array = []
	for run in 4:   # the places with nothing kept; kept; kept and cut near towns; kept and cut against every town
		if run == 0:
			WorldPlan._memo.clear()
		WorldTownStreets.bruteCut = run == 3
		var t0: int = Time.get_ticks_usec()
		tabs.append(WorldTownStreets._build(n.P, n.circ, n.held, S.buildings if run >= 2 else []))
		ms.append(float(Time.get_ticks_usec() - t0) / 1000.0)
	WorldTownStreets.bruteCut = false
	print("     planet %d: street table: laying the places %.0f ms with nothing kept, %.0f ms kept; with the cuts %.0f ms near towns, %.0f ms every town (%d houses)" % [planet, ms[0], ms[1], ms[2], ms[3], S.buildings.size()])
	_say(tabs[2] == tabs[3], "planet %d: cut near towns only, it is the same table as against every town" % planet)
	_say(tabs[2] != tabs[1], "planet %d control: the houses do take streets out of it" % planet)


func _initialize() -> void:
	WorldTownStreets.setOn(true)
	var pd: Dictionary = WorldField.data().get("plans", {})
	print("town_streets check: data %s; plans align %s, everywhere %s" % [SimReplay.dataHash({}), pd.get("align"), pd.get("everywhere")])
	var S := SimState.new()
	var first := PackedFloat32Array()
	for planet in PLANETS:
		_match(S, planet)
		var tab: PackedFloat32Array = WorldTownStreets.table(S)
		if first.is_empty():
			first = tab
		_planet(S, planet, tab)
		_styles(S, planet, tab)
		_overlap(S, planet, tab)
		_onRoad(S, planet)
		var t0: int = Time.get_ticks_usec()
		WorldTownStreets.seal(S, S.buildings)
		print("     planet %d: the table made again in %.1f ms (%d floats)" % [planet, float(Time.get_ticks_usec() - t0) / 1000.0, tab.size()])
		_parts(S, planet)
		_say(WorldTownStreets.table(S) == tab, "planet %d: made again, it is the same table" % planet)
	# a second sim, then a rematch
	_match(S, PLANETS[0])
	var kept: PackedFloat32Array = WorldTownStreets.table(S)
	var S2 := SimState.new()
	_match(S2, PLANETS[1])
	var other: PackedFloat32Array = WorldTownStreets.table(S2)
	_say(not kept.is_empty() and WorldTownStreets.table(S) == kept and other != kept, "a second sim's match leaves this sim's table as it was (%d floats; the other's %d)" % [kept.size(), other.size()])
	_say(kept == first, "a rematch on the same planet gives the same table again")
	SimCore.dispose(S2)
	SimCore.dispose(S)
	print("TOWN STREETS CHECK: %s (%d failed)" % ["PASS" if failed == 0 else "FAIL", failed])
	quit(0 if failed == 0 else 1)


func _planet(S: SimState, planet: int, tab: PackedFloat32Array) -> void:
	if tab.is_empty() or not S.has_meta(WorldTownStreets.NOTE):
		_say(false, "planet %d big: no table (planetGen %d)" % [planet, S.planetGen])
		return
	var towns: int = int(tab[1])
	var firstFar: int = int(S.get_meta(WorldTownStreets.NOTE).firstFar)
	var far: Array = []
	for b in S.buildings:
		if b.district >= firstFar:
			far.append(b)
	var real: Array = _count(S, tab, far, 0.0)
	var turned: Array = _count(S, tab, far, deg_to_rad(10.0))
	print("     planet %d big: %d towns, %d bands, %d far buildings, %d first-ring buildings" % [planet, towns, int(tab[3]), far.size(), S.buildings.size() - far.size()])
	_say(far.size() > 0 and real[0] == 0, "planet %d: %d of %d far buildings stand outside every band; %d stand on a painted street" % [planet, real[0], far.size(), real[1]])
	_say(turned[0] > real[0] or turned[1] > real[1], "planet %d control, heading turned 10 degrees: %d outside, %d on a street" % [planet, turned[0], turned[1]])
	var R: float = tab[7]
	var at: int = int(tab[5])
	for T in TILES:
		var most: int = 0
		var sum: int = 0
		var spots: int = 0
		for i in range(towns):
			var o: int = at + 16 * i
			var n: int = 0
			for k in range(towns):
				var q: int = at + 16 * k
				var dot: float = tab[o] * tab[q] + tab[o + 1] * tab[q + 1] + tab[o + 2] * tab[q + 2]
				if R * acos(clampf(dot, -1.0, 1.0)) < tab[q + 3] + T * 0.707:
					n += 1
			most = maxi(most, n)
			sum += n
			spots += 1
		print("     planet %d: a %d-unit tile at a town's centre is reached by %.1f towns on average, %d at most" % [planet, int(T), float(sum) / maxi(1, spots), most])


## [far buildings whose centre is inside no town's band, far buildings whose footprint is on a painted street of the town that holds it]
func _count(S: SimState, tab: PackedFloat32Array, far: Array, turn: float) -> Array:
	var towns: int = int(tab[1])
	var R: float = tab[7]
	var tAt: int = int(tab[5])
	var bAt: int = int(tab[6])
	var outside: int = 0
	var onStreet: int = 0
	var c: float = cos(turn)
	var s: float = sin(turn)
	for b in far:
		SimField.placeIn(S.frame0, b.x, b.z)
		var px: float = SimField.ox
		var py: float = SimField.oy
		var pz: float = SimField.oz
		var held: bool = false
		var street: bool = false
		for i in range(towns):   # the paint is every town's and every band's together
			var o: int = tAt + 16 * i
			var dot: float = clampf(px * tab[o] + py * tab[o + 1] + pz * tab[o + 2], -1.0, 1.0)
			if R * acos(dot) > tab[o + 3] + SLACK:
				continue
			var uv: Vector2 = _uv(tab, o, px, py, pz, c, s)
			var lo: float = INF
			var hi: float = -INF
			for du in [-0.5, 0.5]:
				for dv in [-0.5, 0.5]:
					SimField.placeIn(S.frame0, b.x + du * b.w, b.z + dv * b.d)
					var corner: float = _uv(tab, o, SimField.ox, SimField.oy, SimField.oz, c, s).y
					lo = minf(lo, corner)
					hi = maxf(hi, corner)
			for k in range(int(tab[o + 13])):
				var e: int = bAt + 8 * (int(tab[o + 12]) + k)
				var vk: float = tab[e]
				if uv.x < tab[e + 1] - SLACK or uv.x > tab[e + 2] + SLACK:
					continue
				if uv.y - vk <= tab[e + 6] + SLACK and uv.y - vk >= tab[e + 7] - SLACK:
					held = true
				var mask: int = int(tab[e + 3])
				for st in range(3):
					var top: float = WorldTownStreets.edge(tab, o, st, 0) - (KERB_IN if st == 1 and mask & 8 else 0.0)
					if mask & (1 << st) and hi - vk > WorldTownStreets.edge(tab, o, st, 1) + SLACK and lo - vk < top - SLACK:
						street = true
		if street:
			onStreet += 1
		if not held:
			outside += 1
	return [outside, onStreet]


## The contract's mapping: a unit point to town o's (u, v), its axes turned by (c, s).
func _uv(tab: PackedFloat32Array, o: int, px: float, py: float, pz: float, c: float, s: float) -> Vector2:
	var cx: float = tab[o]
	var cy: float = tab[o + 1]
	var cz: float = tab[o + 2]
	var dot: float = clampf(px * cx + py * cy + pz * cz, -1.0, 1.0)
	var ang: float = acos(dot)
	var qx: float = px - cx * dot
	var qy: float = py - cy * dot
	var qz: float = pz - cz * dot
	var ql: float = sqrt(qx * qx + qy * qy + qz * qz)
	if ql < 1e-9:
		return Vector2.ZERO
	var ax: float = c * tab[o + 4] + s * tab[o + 8]
	var ay: float = c * tab[o + 5] + s * tab[o + 9]
	var az: float = c * tab[o + 6] + s * tab[o + 10]
	var wx: float = -s * tab[o + 4] + c * tab[o + 8]
	var wy: float = -s * tab[o + 5] + c * tab[o + 9]
	var wz: float = -s * tab[o + 6] + c * tab[o + 10]
	var k: float = tab[7] * ang / ql
	return Vector2(k * (qx * ax + qy * ay + qz * az), k * (qx * wx + qy * wy + qz * wz))


## Styles: how many towns of each, and how often a town's nearest neighbour in the table has its style (with the neighbour rule, and with the plain draw).
func _styles(S: SimState, planet: int, tab: PackedFloat32Array) -> void:
	if tab.is_empty():
		return
	var towns: int = int(tab[1])
	var at: int = int(tab[5])
	var P: WorldPlanet.Planet = S.get_meta(WorldTownStreets.NOTE).P
	var plain: PackedInt32Array = WorldTownStreets.styles(P, 0, -1)
	var count: Array = [0, 0, 0]
	var same: int = 0
	var samePlain: int = 0
	for i in range(towns):
		var o: int = at + 16 * i
		var best: int = -1
		var bd: float = -2.0
		for k in range(towns):
			var q: int = at + 16 * k
			var d: float = tab[o] * tab[q] + tab[o + 1] * tab[q + 1] + tab[o + 2] * tab[q + 2]
			if k != i and d > bd:
				bd = d
				best = k
		count[int(tab[o + 7])] += 1
		if best >= 0:
			var q: int = at + 16 * best
			same += 1 if tab[o + 7] == tab[q + 7] else 0
			samePlain += 1 if plain[int(tab[o + 14])] == plain[int(tab[q + 14])] else 0
	var chance: float = 0.0
	for s in range(3):
		chance += pow(float(count[s]) / towns, 2.0)
	_say(count.min() * 5 >= towns, "planet %d styles: A %d, B %d, C %d of %d towns (none under a fifth)" % [planet, count[0], count[1], count[2], towns])
	_say(float(same) / towns <= chance, "planet %d nearest neighbour has the same style: %d of %d (chance %.0f; with each town drawing its own: %d)" % [planet, same, towns, chance * towns, samePlain])


## How far footprints reach into painted streets, in body heights: the far towns' against the table, and (the yardstick) the first ring's against its own
## three streets. A footprint counts when a corner is more than 5 units inside a street's strip. "Past the pavement": over 0.9 bh in. "On the roadway": past
## pavement and kerb, 1.6 bh (data/biomes/lanes.json's strips). "Rear row": a house of the row behind the back street (row 3, centred at -40.5 bh of its own band).
const KERB_IN: float = 1.6 * 75.0

func _overlap(S: SimState, planet: int, tab: PackedFloat32Array) -> void:
	if tab.is_empty():
		return
	var firstFar: int = int(S.get_meta(WorldTownStreets.NOTE).firstFar)
	var towns: int = int(tab[1])
	var R: float = tab[7]
	var tAt: int = int(tab[5])
	var bAt: int = int(tab[6])
	for far in [true, false]:
		var depths: Array = []
		var n: int = 0
		var past: int = 0
		var road: int = 0
		var rear: int = 0
		var rearOn: int = 0
		for b in S.buildings:
			if (b.district >= firstFar) != far:
				continue
			n += 1
			var spans: Array = []   # [lo, hi, centre] from a street set's own v = 0
			if far:
				SimField.placeIn(S.frame0, b.x, b.z)
				var px: float = SimField.ox
				var py: float = SimField.oy
				var pz: float = SimField.oz
				for i in range(towns):
					var o: int = tAt + 16 * i
					if R * acos(clampf(px * tab[o] + py * tab[o + 1] + pz * tab[o + 2], -1.0, 1.0)) > tab[o + 3] + SLACK:
						continue
					var uv: Vector2 = _uv(tab, o, px, py, pz, 1.0, 0.0)
					var lo: float = INF
					var hi: float = -INF
					for du in [-0.5, 0.5]:
						for dv in [-0.5, 0.5]:
							SimField.placeIn(S.frame0, b.x + du * b.w, b.z + dv * b.d)
							var corner: float = _uv(tab, o, SimField.ox, SimField.oy, SimField.oz, 1.0, 0.0).y
							lo = minf(lo, corner)
							hi = maxf(hi, corner)
					for k in range(int(tab[o + 13])):
						var e: int = bAt + 8 * (int(tab[o + 12]) + k)
						if uv.x >= tab[e + 1] - SLACK and uv.x <= tab[e + 2] + SLACK:
							spans.append([lo - tab[e], hi - tab[e], uv.y - tab[e], int(tab[e + 3]), o])
			else:
				spans.append([b.z - 0.5 * b.d, b.z + 0.5 * b.d, b.z, 7, -1])   # the first line: the header's edges
			var worst: float = 0.0
			var onRoad: bool = false
			var back: bool = false
			for sp in spans:
				if absf(float(sp[2]) + 40.5 * 75.0) < 0.6 * 75.0:
					back = true
				for st in range(3):
					if not (int(sp[3]) & (1 << st)):
						continue
					var top: float = WorldTownStreets.edge(tab, int(sp[4]), st, 0) if int(sp[4]) >= 0 else tab[8 + 2 * st]
					var bot: float = WorldTownStreets.edge(tab, int(sp[4]), st, 1) if int(sp[4]) >= 0 else tab[9 + 2 * st]
					var kerbLine: float = top - KERB_IN
					if st == 1 and int(sp[3]) & 8:   # the paint stops at the carriageway on this side
						top = kerbLine
					worst = maxf(worst, minf(sp[1], top) - maxf(sp[0], bot))
					if minf(sp[1], kerbLine) - maxf(sp[0], bot + KERB_IN) > SLACK:
						onRoad = true
			if back:
				rear += 1
			if worst > SLACK:
				depths.append(worst / 75.0)
				if worst > 0.9 * 75.0:
					past += 1
				if onRoad:
					road += 1
				if back:
					rearOn += 1
		depths.sort()
		var who: String = "far towns" if far else "first line (yardstick)"
		print("     planet %d overlap, %s: %d of %d footprints reach a street; in bh: middle %.2f, nine tenths %.2f, worst %.2f; past the pavement %d; on the roadway %d; rear-row houses %d, of them on a street %d" % [planet, who, depths.size(), n,
			depths[depths.size() / 2] if not depths.is_empty() else 0.0, depths[int(0.9 * (depths.size() - 1))] if not depths.is_empty() else 0.0, depths[depths.size() - 1] if not depths.is_empty() else 0.0, past, road, rear, rearOn])
		if far:
			_say(road == 0, "planet %d: no far footprint reaches a roadway (%d do)" % [planet, road])


## What the houses on a road are, before any street is taken out: on their own town's road or a neighbour's, or a first-ring house; and their sizes.
func _onRoad(S: SimState, planet: int) -> void:
	WorldTownStreets.noCuts = true
	WorldTownStreets.seal(S, S.buildings)
	var tab: PackedFloat32Array = WorldTownStreets.table(S)
	WorldTownStreets.noCuts = false
	WorldTownStreets.seal(S, S.buildings)
	if tab.is_empty():
		return
	var firstFar: int = int(S.get_meta(WorldTownStreets.NOTE).firstFar)
	var towns: int = int(tab[1])
	var R: float = tab[7]
	var tAt: int = int(tab[5])
	var bAt: int = int(tab[6])
	var who: Array = [0, 0, 0]   # its own town's road, a neighbour's, a first-ring house on a far town's
	var wide: float = 0.0
	var deep: float = 0.0
	var shapes: Dictionary = {}
	for b in S.buildings:
		SimField.placeIn(S.frame0, b.x, b.z)
		var px: float = SimField.ox
		var py: float = SimField.oy
		var pz: float = SimField.oz
		var hit: int = -1
		for i in range(towns):
			var o: int = tAt + 16 * i
			if R * acos(clampf(px * tab[o] + py * tab[o + 1] + pz * tab[o + 2], -1.0, 1.0)) > tab[o + 3] + 900.0:
				continue
			var ulo: float = INF
			var uhi: float = -INF
			var vlo: float = INF
			var vhi: float = -INF
			for du in [-0.5, 0.5]:
				for dv in [-0.5, 0.5]:
					SimField.placeIn(S.frame0, b.x + du * b.w, b.z + dv * b.d)
					var uv: Vector2 = _uv(tab, o, SimField.ox, SimField.oy, SimField.oz, 1.0, 0.0)
					ulo = minf(ulo, uv.x)
					uhi = maxf(uhi, uv.x)
					vlo = minf(vlo, uv.y)
					vhi = maxf(vhi, uv.y)
			for k in range(int(tab[o + 13])):
				var e: int = bAt + 8 * (int(tab[o + 12]) + k)
				if uhi < tab[e + 1] or ulo > tab[e + 2]:
					continue
				for st in range(3):
					if int(tab[e + 3]) & (1 << st) and vhi - tab[e] > WorldTownStreets.edge(tab, o, st, 1) + KERB_IN + SLACK and vlo - tab[e] < WorldTownStreets.edge(tab, o, st, 0) - KERB_IN - SLACK:
						var kind: int = 2 if b.district < firstFar else (0 if b.place == int(tab[o + 14]) else 1)
						if hit < 0 or kind == 0:
							hit = kind
		if hit >= 0:
			who[hit] += 1
			wide = maxf(wide, b.w / 75.0)
			deep = maxf(deep, b.d / 75.0)
			shapes[b.shape] = int(shapes.get(b.shape, 0)) + 1
	print("     planet %d houses on a road before any cut: %d on their own town's, %d on a neighbour's, %d of the first ring; widest %.1f bh, deepest %.1f bh; shapes %s" % [planet, who[0], who[1], who[2], wide, deep, str(shapes)])
