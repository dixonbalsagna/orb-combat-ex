extends SceneTree
## Starts by a river (data/biomes/starts.json river; sim/world/starts.gd), with the big rivers on: a share of matches open on a spot whose line has river water near, the kinds offered stay as they were, a spot
## marked so really has that water near in the match, on its line or beside it, the two never stand in it, and with the rivers off no spot is marked. Controls: a share of none and of all move the count.
##   godot --headless --path . --script res://sim/world/tools/river_starts_check.gd

const BH: float = 75.0
const PLANETS: Array = [4, 7, 9]
const MATCHES: int = 60

var bad: int = 0


func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c:
		bad += 1


func _job(seed_: int):
	var J := WorldStarts.job({"planet": seed_, "planetGen": 3}, true)
	var n: int = 0
	while not J.step(2000) and n < 100000:
		n += 1
	return J


## How many of the first MATCHES deals open on a spot marked as by a river.
func _count(J, marked: Dictionary) -> int:
	var n: int = 0
	for m in range(MATCHES):
		var st: Dictionary = J.start("surprise", m)
		if not st.is_empty() and marked.has(str(st.arena)):
			n += 1
	return n


func _marked(J) -> Dictionary:
	var out: Dictionary = {}
	var spots: Dictionary = J.spotsToBake()
	for k in spots:
		for s in spots[k]:
			if s.has("river"):
				out[str(s.arena)] = float(s.river)
	return out


## Units from a point to the nearest water's edge of any big river's sections.
func _off(recs: Array, q: Array, R: float) -> float:
	var least: float = INF
	for r in recs:
		var a: Array = r.a
		var e: Array = [r.b[0] - a[0], r.b[1] - a[1], r.b[2] - a[2]]
		var e2: float = e[0] * e[0] + e[1] * e[1] + e[2] * e[2]
		if e2 < 1.0e-18:
			continue
		var t: float = clampf(((q[0] - a[0]) * e[0] + (q[1] - a[1]) * e[1] + (q[2] - a[2]) * e[2]) / e2, 0.0, 1.0)
		var dx: float = q[0] - a[0] - e[0] * t
		var dy: float = q[1] - a[1] - e[1] * t
		var dz: float = q[2] - a[2] - e[2] * t
		least = minf(least, sqrt(dx * dx + dy * dy + dz * dz) * R - 0.5 * (float(r.wa) + (float(r.wb) - float(r.wa)) * t))
	return least


## Units to the nearest river water, read from a match's strip and its records, or -1: along the arena's own line, or else off it, from the middle where the two stand.
func _inMatch(seed_: int, arena: Dictionary, reach: float) -> Array:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"planet": seed_, "planetGen": 3, "horde": false, "arena": arena.duplicate(true)})
	var recs: Array = WorldWaterRec.majorRecords(WorldPlanet.make(seed_))
	var mid: float = float(WorldPlanet.touchCol()) * SimConst.COL
	var half: float = 0.5 * SimConst.START_GAP
	var near: float = -1.0
	for k in range(int((half + reach) / SimConst.COL) + 1):
		for side in [1.0, -1.0]:
			if near >= 0.0:
				break
			SimField.pointAt(S, SimWrap.wrap(mid + side * SimConst.COL * float(k)))
			var hit: Array = WorldWaterRec.majorPick(recs, SimField.ox, SimField.oy, SimField.oz)
			if not hit.is_empty() and float(hit[0]) < 0.0:
				near = SimConst.COL * float(k)
	if near < 0.0:   # beside the water with the line running along it
		SimField.pointAt(S, mid)
		var beside: float = _off(recs, [SimField.ox, SimField.oy, SimField.oz], WorldPlanet.make(seed_).R)
		if beside <= reach:
			near = beside
	var wet: int = 0
	for f in S.fighters:
		SimField.pointAt(S, f.x)
		var h: Array = WorldWaterRec.majorPick(recs, SimField.ox, SimField.oy, SimField.oz)
		if not h.is_empty() and float(h[0]) < 0.0:
			wet += 1
	SimCore.dispose(S)
	return [near, wet]


func _init() -> void:
	var D: Dictionary = WorldStarts.data()
	ok(D.has("river") and WorldStarts.dataErrors().is_empty(), "starts.json is clean (%s)" % [WorldStarts.dataErrors()])
	var share: float = float(D.river.share)
	var near: float = float(D.river.nearBH) * BH
	WorldClimate.useGen(3)
	WorldRivers.setOn(false)
	var offMarked: int = 0
	var offKinds: Dictionary = {}
	for seed_ in PLANETS:
		var J = _job(seed_)
		offMarked += _marked(J).size()
		offKinds[seed_] = J.kinds()
	ok(offMarked == 0, "rivers off: no spot is marked (%d are)" % offMarked)
	WorldRivers.setOn(true)
	var total: int = 0
	var shared: int = 0
	var none: int = 0
	var every: int = 0
	var lost: int = 0
	var false_: int = 0
	var stood: int = 0
	var checked: int = 0
	for seed_ in PLANETS:
		WorldPlanet.forget()
		var J2 = _job(seed_)
		var marked: Dictionary = _marked(J2)
		for k in offKinds[seed_]:
			if not J2.kinds().has(k):
				lost += 1
		var n: int = _count(J2, marked)
		D.river.share = 0.0
		var n0: int = _count(J2, marked)
		D.river.share = 1.0
		var n1: int = _count(J2, marked)
		D.river.share = share
		total += MATCHES
		shared += n
		none += n0
		every += n1
		var tried: int = 0
		for a in marked:
			if tried >= 6:
				break
			tried += 1
			var arena: Dictionary = {}
			for k2 in J2.spotsToBake().values():
				for s in k2:
					if str(s.arena) == a:
						arena = s.arena
			var r: Array = _inMatch(seed_, arena, near + 400.0)
			checked += 1
			if r[0] < 0.0:
				false_ += 1
			stood += r[1]
		print("  note: planet %d: kinds %s; %d spot(s) by a river; of %d deals %d open by one (%d with a share of none, %d with all)" % [seed_, ", ".join(J2.kinds()), marked.size(), MATCHES, n, n0, n1])
	ok(lost == 0, "every kind the planet offered without rivers it still offers (%d lost)" % lost)
	ok(shared > none and shared <= none + int(ceil(1.6 * share * total)), "about a share of %.2f of deals more open by a river (%d of %d; %d without it)" % [share, shared, total, none])
	ok(checked > 0 and false_ == 0, "a marked spot has river water near in the match, on its line or beside it (%d of %d do not)" % [false_, checked])
	ok(stood == 0, "neither stands in the river (%d do)" % stood)
	ok(every > shared and none < shared, "control: a share of all opens more by a river and a share of none fewer (%d, %d, %d)" % [none, shared, every])
	print("RIVERSTARTS: %d check(s) failed" % bad)
	quit(1 if bad > 0 else 0)
