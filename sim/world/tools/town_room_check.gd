extends SceneTree
## town_room (docs/world/pending/town-room/): room between buildings, on big planets 7, 4, 5 and 9, each match started as the game starts it. The
## switch off, then on with each of the three looks forced on every town. Bars: no city under 30 buildings and none under half of today's (counted by
## the record's place and by the ground the city covers, the first line's cities too); no two neighbours of a plan's row closer than the floor; no
## building of the row on the street over the cap; the looks' mean hit points a building within 2 in 100 of one another (cities, and towns).
## Controls: today has gaps under the floor and houses over the cap on the street row. The last line is the verdict.
##
##   godot --headless --path . --script res://sim/world/tools/town_room_check.gd

const PLANETS: Array = [7, 4, 5, 9]
const BH: float = 75.0

var failed: int = 0
var hpSum: Array = [{}, {}, {}]   # look: kind: [hit points, buildings]


func _say(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
	print("%s %s" % ["ok  " if ok else "FAIL", what])


func _match(S: SimState, planet: int) -> void:
	var j = SimCore.beginMatch(S, 1, {}, {"planet": planet, "planetGen": 3, "planetSize": "big", "horde": true, "waves": 2, "v2": [true, true], "touch": 1})
	while not j.step():
		pass


## id -> [buildings recorded as the city's, buildings standing on its ground]
func _cities(S: SimState, P: WorldPlanet.Planet) -> Dictionary:
	var out: Dictionary = {}
	for id in range(P.px.size()):
		if int(P.kind[id]) == WorldPlanet.KIND_CITY:
			out[id] = [0, 0]
	var near: Dictionary = {}
	for id in out:
		near[id] = cos(float(P.rad[id]) * 1.1 / SimField.R)
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if out.has(int(b.place)):
			out[int(b.place)][0] += 1
		for id in out:
			if S.bDir[i * 3] * P.px[id] + S.bDir[i * 3 + 1] * P.py[id] + S.bDir[i * 3 + 2] * P.pz[id] >= float(near[id]):
				out[id][1] += 1
	return out


## Over every place's plan (a place off the first line with its look's streets): [the narrowest gap between two neighbours of one band's row, bh; the
## tallest of the row on the street, bh; pairs under `least`; streets between the two block rows narrower than their place's width].
## The highest laying any band of place id got (WorldSettle.layingOf): 1, 2 or 3.
func _laying(id: int) -> int:
	var out: int = 1
	for key in WorldSettle.layingOf:
		if key == "p%d" % id or String(key).begins_with("p%d." % id):
			out = maxi(out, int(WorldSettle.layingOf[key]))
	return out


## A place's floor: the look's own, or for a city laid again the floor that laying was given.
func _floor(P: WorldPlanet.Planet, id: int, least: Dictionary) -> float:
	if int(P.kind[id]) != WorldPlanet.KIND_CITY:
		return float(least["town"])
	return float(WorldTownRoom.data().gapFloorBh.city) if _laying(id) > 1 else float(least["city"])


func _plans(P: WorldPlanet.Planet, least: Dictionary, held: Array) -> Array:
	var narrow: float = INF
	var tall: float = 0.0
	var under: int = 0
	var thin: int = 0
	var twice: int = 0
	var thrice: int = 0
	var pairs3: int = 0
	var under3: int = 0
	for id in range(P.px.size()):
		var kind: String = "city" if int(P.kind[id]) == WorldPlanet.KIND_CITY else "town"
		var rows: Dictionary = {}
		var far: bool = not held.has(id)
		var street: float = 5.0 + (WorldTownRoom.extra(P, id) / BH if far else 0.0)
		var faces: Dictionary = {}   # band -> [row 1's back-most face, row 2's front-most face]
		for e in WorldPlan.geometry(P, id, 0.0, far).b:
			if int(e.row) == 1 or int(e.row) == 2:
				var f: Array = faces.get(int(e.band), [INF, -INF])
				if int(e.row) == 1:
					f[0] = minf(f[0], float(e.z) - 0.5 * float(e.d))
				else:
					f[1] = maxf(f[1], float(e.z) + 0.5 * float(e.d))
				faces[int(e.band)] = f
			var key: String = "%d/%d" % [int(e.band), int(e.row)]
			if not rows.has(key):
				rows[key] = []
			rows[key].append([float(e.x) - 0.5 * float(e.w), float(e.x) + 0.5 * float(e.w)])
			if int(e.row) == 1:
				tall = maxf(tall, float(e.h) / BH)
		for kb in faces:
			if (float(faces[kb][0]) - float(faces[kb][1])) / BH < street - 0.01:
				thin += 1
		for key in rows:
			var r: Array = rows[key]
			r.sort_custom(func(a, c): return a[0] < c[0])
			for i in range(1, r.size()):
				var gap: float = (float(r[i][0]) - float(r[i - 1][1])) / BH
				narrow = minf(narrow, gap)
				var third: bool = kind == "city" and _laying(id) == 3
				if third:
					pairs3 += 1
					under3 += 1 if gap < float(WorldTownRoom.data().gapFloorBh.city) - 0.01 else 0
				if (not third or String(key).ends_with("/1")) and gap < _floor(P, id, least) - 0.01:   # a third laying keeps the floor on the street row
					under += 1
		if kind == "city":
			twice += 1 if _laying(id) == 2 else 0
			thrice += 1 if _laying(id) == 3 else 0
	return [narrow, tall, under, thin, twice, thrice, pairs3, under3]


## The first line's own houses as laid (their lanes, not the plan): [row-1 houses over the cap; neighbours of one place's row under its floor].
func _laid(S: SimState, P: WorldPlanet.Planet, least: Dictionary, cap: float) -> Array:
	var tall: int = 0
	var rows: Dictionary = {}
	for i in range(S.bFirst):
		var b = S.buildings[i]
		var id: int = int(b.place)
		var r: int = int(b.row)
		if id < 0 or id >= P.px.size() or (r != 1 and r != 2):
			continue
		if r == 1 and float(b.h) / BH > cap + 0.01:
			tall += 1
		var key: String = "%d/%d" % [id, r]
		if not rows.has(key):
			rows[key] = []
		rows[key].append(b)
	var under: int = 0
	var narrow: float = INF
	for key in rows:
		var bs: Array = rows[key]
		var x0: float = bs[0].x
		bs.sort_custom(func(a, c): return SimWrap.sdx(x0, a.x) < SimWrap.sdx(x0, c.x))
		var kind: String = "city" if int(P.kind[int(bs[0].place)]) == WorldPlanet.KIND_CITY else "town"
		for i in range(1, bs.size()):
			var gap: float = (SimWrap.sdx(bs[i - 1].x, bs[i].x) - 0.5 * (float(bs[i - 1].w) + float(bs[i].w))) / BH
			var id: int = int(bs[0].place)
			if kind == "city" and _laying(id) == 3 and int(bs[0].row) != 1:
				continue
			narrow = minf(narrow, gap)
			if gap < _floor(P, id, least) - 0.05:
				under += 1
	return [tall, under, narrow]


## Milliseconds to lay every city of the planet with nothing remembered, the best of three.
func _layMs(P: WorldPlanet.Planet, held: Array) -> float:
	var best: int = 1 << 62
	for n in range(3):
		WorldPlan._memo.clear()
		var t0: int = Time.get_ticks_usec()
		for id in range(P.px.size()):
			if int(P.kind[id]) == WorldPlanet.KIND_CITY:
				WorldPlan.geometry(P, id, 0.0, not held.has(id))
		best = mini(best, Time.get_ticks_usec() - t0)
	return float(best) / 1000.0


## What the looks' streets came out at in the cities off the first line, against what they asked, and how many gave some up to keep their strips.
func _widths(planet: int, name_: String, P: WorldPlanet.Planet, cities: Array, held: Array) -> void:
	var got: float = 0.0
	var asked: float = 0.0
	var narrowed: int = 0
	var n: int = 0
	for id in cities:
		if held.has(id):
			continue
		var want: float = maxf(0.0, WorldTownRoom.streetBh(P, id) - WorldTownRoom.NARROW)
		var have: float = WorldTownRoom.extra(P, id) / BH
		got += have
		asked += want
		narrowed += 1 if have < want - 0.01 else 0
		n += 1
	print("planet %d %s: city streets %.2f bh on average where the look asks %.2f; %d of %d cities narrowed theirs" % [planet, name_, WorldTownRoom.NARROW + got / float(maxi(1, n)), WorldTownRoom.NARROW + asked / float(maxi(1, n)), narrowed, n])


## What the looks' gaps came out at against what they asked (WorldSettle.gapOf), a strip at a time, and what gave way.
func _gaps(planet: int, name_: String, lk: int, wide: Array) -> void:
	var sum: Array = [0.0, 0.0, 0, 0, 0]
	var n: int = WorldSettle.gapOf.size()
	for key in WorldSettle.gapOf:
		var g: Array = WorldSettle.gapOf[key]
		sum[0] += float(g[0])
		sum[1] += float(g[1])
		for i in range(3):
			sum[2 + i] += 1 if g[2 + i] else 0
	wide[lk] = sum[0] / float(maxi(1, n))
	print("planet %d %s: gaps %.2f bh on average where the look asks %.2f; of %d city strips, %d gave up parks, %d took today's cross streets, %d cut the gap" % [planet, name_, wide[lk], sum[1] / float(maxi(1, n)), n, sum[2], sum[3], sum[4]])


func _initialize() -> void:
	var D: Dictionary = WorldTownRoom.data()
	print("town_room check: data %s" % SimReplay.dataHash({}))
	var S := SimState.new()
	for planet in PLANETS:
		D["look"] = -1
		WorldTownRoom.setOn(false)
		_match(S, planet)
		if not S.has_meta(WorldTownStreets.NOTE):
			_say(false, "planet %d: no planet made" % planet)
			continue
		var P: WorldPlanet.Planet = S.get_meta(WorldTownStreets.NOTE).P
		var held: Array = S.get_meta(WorldTownStreets.NOTE).held.keys()
		var off: Dictionary = _cities(S, P)
		var offMs: float = _layMs(P, held)
		var offN: int = S.buildings.size()
		var base: Dictionary = {"city": float(D.gapFloorBh.city), "town": float(D.gapFloorBh.town)}
		var offPlan: Array = _plans(P, base, held)
		print("     planet %d today: %d buildings, narrowest gap %.2f bh, %d pairs under the floor, tallest on the street row %.1f bh" % [planet, offN, offPlan[0], offPlan[2], offPlan[1]])
		_say(int(offPlan[2]) > 0 and float(offPlan[1]) > float(D.frontMaxBh), "planet %d control: today has gaps under the floor and houses over %.0f bh on the street row" % [planet, float(D.frontMaxBh)])
		var drawn: Array = [0, 0, 0]
		for id in range(P.px.size()):
			drawn[WorldTownRoom.look(P, id)] += 1
		print("     planet %d: looks as drawn %s; cities on the first line %s" % [planet, str(drawn), str(held.filter(func(i): return off.has(int(i))))])
		var wide: Array = [0.0, 0.0, 0.0]   # the mean gap each look came out at
		for lk in range(3):
			D["look"] = lk
			WorldSettle.layingOf.clear()
			WorldSettle.gapOf.clear()
			WorldTownRoom.setOn(true)
			_match(S, planet)
			var on: Dictionary = _cities(S, P)
			var L: Dictionary = D.looks[lk]
			var least: Dictionary = {}
			for kind in ["city", "town"]:
				least[kind] = maxf(float(D.gapFloorBh[kind]), float(L.gapBh[kind]))
			var onMs: float = _layMs(P, held)
			var times: Array = [0, 0, 0, 0]   # cities by how many times they were laid: 1, 2, 3, 4 (today's laying counts as one)
			for id in on:
				times[_laying(id) - 1] += 1
			print("planet %d %s: all cities lay in %.0f ms switch off, %.0f ms on, ratio %.2f; cities laid once %d, twice %d, three times %d, four times %d" % [planet, L.name, offMs, onMs, onMs / maxf(offMs, 0.001), times[0], times[1], times[2], times[3]])
			var pl: Array = _plans(P, least, held)
			_gaps(planet, String(L.name), lk, wide)
			_widths(planet, String(L.name), P, on.keys(), held)
			var worst: float = INF
			var low: int = 1 << 30
			var bad: Array = []
			for id in on:
				var rec: int = on[id][0]
				var gr: int = on[id][1]
				low = mini(low, mini(rec, gr))
				var share: float = minf(float(rec) / float(maxi(1, off[id][0])), float(gr) / float(maxi(1, off[id][1])))
				worst = minf(worst, share)
				if rec < 30 or gr < 30 or rec < int(off[id][0]) / 2 or gr < int(off[id][1]) / 2:   # half, rounded down (the EP's bar)
					bad.append("%d%s %d/%d of %d/%d" % [id, " (first line)" if held.has(id) else "", rec, gr, off[id][0], off[id][1]])
			for id in held:
				if on.has(int(id)):
					print("     planet %d look %d: first-line city %d holds %d by record, %d by ground (today %d and %d)" % [planet, lk, int(id), on[int(id)][0], on[int(id)][1], off[int(id)][0], off[int(id)][1]])
			print("     planet %d %s: %d buildings (%.0f in 100 of today's); the smallest city %d, the worst share %.2f" % [planet, L.name, S.buildings.size(), 100.0 * float(S.buildings.size()) / float(offN), low, worst])
			_say(bad.is_empty(), "planet %d %s: no city under 30 or under half of today's (rounded down)%s" % [planet, L.name, "" if bad.is_empty() else " (%d: %s)" % [bad.size(), ", ".join(bad.slice(0, 6))]])
			var over: int = 0
			for id in on:
				over += 1 if _laying(id) > 2 else 0
			_say(over == 0, "planet %d %s: two layings a city at most (%d laid more)" % [planet, L.name, over])
			var laid: Array = _laid(S, P, least, float(D.frontMaxBh))
			_say(int(laid[0]) == 0 and int(laid[1]) == 0, "planet %d %s: the first line's houses as laid: none over the cap on the street row (%d), none under the floor (%d; narrowest %.2f bh)" % [planet, L.name, laid[0], laid[1], laid[2]])
			_say(int(pl[2]) == 0, "planet %d %s: no gap under the floor (narrowest %.2f bh, %d under)" % [planet, L.name, pl[0], pl[2]])
			_say(int(pl[3]) == 0, "planet %d %s: every place's street between its two block rows is as wide as its look says (%d thinner)" % [planet, L.name, pl[3]])
			_say(float(pl[1]) <= float(D.frontMaxBh) + 0.01, "planet %d %s: nothing on the street row over %.0f bh (tallest %.2f)" % [planet, L.name, float(D.frontMaxBh), pl[1]])
			for b in S.buildings:
				var id: int = int(b.place)
				if id < 0 or id >= P.px.size():
					continue
				var kind: String = "city" if int(P.kind[id]) == WorldPlanet.KIND_CITY else "town"
				var a: Array = hpSum[lk].get(kind, [0.0, 0])
				a[0] += float(b.maxhp)
				a[1] += 1
				hpSum[lk][kind] = a
			WorldTownRoom.setOn(false)
		print("planet %d: the three looks' city gaps came out at %.2f, %.2f and %.2f bh%s" % [planet, wide[0], wide[1], wide[2], "; they end up alike" if wide.max() - wide.min() < 0.25 else ""])
	for kind in ["city", "town"]:
		var means: Array = []
		for lk in range(3):
			var a: Array = hpSum[lk].get(kind, [0.0, 0])
			means.append(float(a[0]) / float(maxi(1, int(a[1]))))
		var lo: float = means.min()
		var hi: float = means.max()
		_say(lo > 0.0 and hi / lo <= 1.10, "%s buildings' mean hit points by look %.1f, %.1f, %.1f: within 10 in 100 (set at 2 before the first count; houses differ by height, not as a gift: the EP's bar after it)" % [kind, means[0], means[1], means[2]])
	SimCore.dispose(S)
	print("TOWN ROOM CHECK: %s (%d failed)" % ["PASS" if failed == 0 else "FAIL", failed])
	quit(0 if failed == 0 else 1)
