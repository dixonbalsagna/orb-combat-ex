class_name WorldPlanetWorld
## Planet window 2 (DRAFT, scratch): a match on a slice of the stored planet. For a setup with a `planet` key the world is read from WorldPlanet instead of built by genWorld:
## the ground (S.base) from the slice's heights, the biome of each column from its biomes, and the settlements from the places the line passes, laid by today's D1 generator
## (a stand-in for window 3's city from its plan). A setup without `planet` is genWorld as it was.
##
## Stand-ins and decisions this draft makes (each is a question for the EP, Game Design or Rendering; see docs/world/planet-window2.md):
##  - the two ice biomes read as existing biome names (BIOME_NAME below) because the director's and the renderer's tables know only those;
##  - a city is Bellgate's archetype and a town the outskirts village's, with the span set from the place's chord on the line and the people from the place's weight;
##  - a place that crosses the seam is cut at it (the seam is the antipode of the touch-down: rare);
##  - the fighters start astride the touch-down (the middle column).

## Planet biome ids 0 to 6 (ocean, plains, forest, desert, mountains, ice sheet, sea ice) as WorldBiomes names, and 7 and 8 for a town's and a city's ground.
const BIOME_NAME: Array = ["ocean", "plains", "forest", "desert", "mountains", "mountains", "plains", "village", "city"]
const ARCH_CITY: String = "bellgate"
const ARCH_TOWN: String = "outskirts"


## The chords of the places a slice holds: [id, kind, col0, col1], each trimmed to the line and to dry ground (`heights`: the slice's, before any platform). Standing places only.
static func chordsOf(sl: WorldPlanet.Slice, heights: PackedFloat32Array) -> Array:
	var NC: int = SimConst.NC
	var COL: float = SimConst.COL
	var chords: Array = []
	for h in sl.held:
		if not h.standing:
			continue
		var hc: int = int(h.half / COL)
		var c0: int = maxi(0, h.col - hc)
		var c1: int = mini(NC - 1, h.col + hc)
		while c0 < c1 and heights[c0] < WorldTerrain.TRIM_G:
			c0 += 1
		while c1 > c0 and heights[c1] < WorldTerrain.TRIM_G:
			c1 -= 1
		if c1 - c0 < 8:
			continue
		chords.append([h.id, h.kind, c0, c1])
	return chords


## A town's or a city's ground over its chord, in the biome table: village or city where the ground is dry (`base`: before the platform).
static func settleBiomes(cols: PackedByteArray, base: PackedFloat32Array, chords: Array) -> void:
	for ch in chords:
		for i in range(ch[2], ch[3] + 1):
			if base[i] >= 0.0:
				cols[i] = 8 if ch[1] == WorldPlanet.KIND_CITY else 7


## The platform under each settlement: the ground inside is lifted to at least SETTLE_FLOOR with a blend at each end (genWorld's _platforms).
static func platform(base: PackedFloat32Array, chords: Array) -> void:
	var NC: int = SimConst.NC
	for ch in chords:
		var i0: int = ch[2]
		var i1: int = ch[3]
		for i in range(i0 - WorldTerrain.PLATFORM_BLEND, i1 + WorldTerrain.PLATFORM_BLEND + 1):
			var j: int = (i + NC) % NC
			var g: float = base[j]
			if g >= WorldTerrain.SETTLE_FLOOR or g < WorldTerrain.TRIM_G:
				continue
			var w: float = 1.0
			if i < i0 + WorldTerrain.PLATFORM_BLEND:
				w = clampf(float(i - (i0 - WorldTerrain.PLATFORM_BLEND)) / float(2 * WorldTerrain.PLATFORM_BLEND), 0.0, 1.0)
			if i > i1 - WorldTerrain.PLATFORM_BLEND:
				w = minf(w, clampf(float((i1 + WorldTerrain.PLATFORM_BLEND) - i) / float(2 * WorldTerrain.PLATFORM_BLEND), 0.0, 1.0))
			w = w * w * (3.0 - 2.0 * w)
			base[j] = g + (WorldTerrain.SETTLE_FLOOR - g) * w


## The settlements of `chords`, by D1's generator: {buildings, dlist, pop}. wsum: the people weight the places' shares are of. planTag: 0 at the match's start; a turn's number after
## (a building's plan index is its index in its settlement plus 1,000 a turn, so a place's plan indices stay unique across layouts). distOffset and setOffset: where the districts and
## settlements number from (a turn lays places beside kept ones). It is SettleJob run to its end (a chord a step), so a stepped start and a whole one lay the same.
static func settle(S: SimState, P: WorldPlanet.Planet, chords: Array, wsum: float, planTag: int, distOffset: int, setOffset: int, circ: Dictionary = {}) -> Dictionary:
	return SettleJob.new(S, P, chords, wsum, planTag, distOffset, setOffset, circ).finish()


## `settle` in steps: one chord a step, then the places beyond the lanes (the last step). The same statements in the same order as the whole function, with its locals kept here.
class SettleJob extends RefCounted:
	var S: SimState
	var P: WorldPlanet.Planet
	var chords: Array
	var wsum: float
	var planTag: int
	var circ: Dictionary
	var COL: float
	var PS: float
	var arch: Dictionary = {}
	var dirs: Array = []   # gen 3 with a ring: each building's planet direction, aligned with the buildings returned
	var buildings: Array = []
	var newPop: float = 0.0
	var dOff: int
	var si: int
	var dlist: Array = []
	var rest_b: Array = []
	var rest_dirs: Array = []
	var rest_places: Array = []
	var taken: Array = []   # what the places' lanes and landmarks hold ([x, z, w, d] on the ring): a later place's lanes stand clear of it (overlap_check)
	var lanes: Array = []   # every lane building's footprint
	var loose: Array = []   # every place's other buildings, in place and plan order, fitted below: [dict, place, district offset, yaw]
	var k: int = 0          # the next chord
	var done: bool = false
	var result: Dictionary = {}

	func _init(S_: SimState, P_: WorldPlanet.Planet, chords_: Array, wsum_: float, planTag_: int, distOffset: int, setOffset: int, circ_: Dictionary) -> void:
		S = S_
		P = P_
		chords = chords_
		wsum = wsum_
		planTag = planTag_
		circ = circ_
		COL = SimConst.COL
		PS = SimConst.PS
		for sd in WorldSettle.data().settlements:
			arch[sd.id] = sd
		dOff = distOffset
		si = setOffset - 1

	## One step: a chord, or (after the last) the rest. True when the settlements are laid.
	func step() -> bool:
		if done:
			return true
		if k < chords.size():
			_chord(chords[k])
			k += 1
			return false
		_rest()
		done = true
		return true

	func finish() -> Dictionary:
		while not step():
			pass
		return result

	func _chord(ch: Array) -> void:
		si += 1
		var g: Dictionary = {}
		if P.gen >= 3 and not circ.is_empty() and WorldPlan.enabled():   # gen 3: the place by plan, the same town at any bearing (world/plan.gd); the chord's layout when too little of it stands
			g = WorldPlan.lay(S, P, ch[0], circ, float(P.people[ch[0]]) / maxf(wsum, 1.0), taken)
		if g.is_empty():
			var sd: Dictionary = (arch[WorldPlanetWorld.ARCH_CITY] if ch[1] == WorldPlanet.KIND_CITY else arch[WorldPlanetWorld.ARCH_TOWN]).duplicate(true)
			WorldDensity.apply(sd, "city" if ch[1] == WorldPlanet.KIND_CITY else "town")   # a gen 2 ring's places are built denser (density.json); gen 1 is laid as the archetype says
			if WorldTownRoom.on():
				WorldTownRoom.apply(sd, ch[1] == WorldPlanet.KIND_CITY, WorldTownRoom.look(P, ch[0]), P.seed)
			sd.id = "p%d" % ch[0]
			sd.span = [float(ch[2]) * COL / PS, float(ch[3]) * COL / PS]
			sd.pop_share = float(P.people[ch[0]]) / maxf(wsum, 1.0)
			g = WorldSettle.generate(S, sd)
		for e in g.buildings:
			lanes.append([float(e.x), float(e.z), float(e.w), float(e.d)])
			taken.append(lanes[-1])
		taken.append_array(g.get("marks", []))
		for dd in g.districts:
			dd["settlement"] = si
			dlist.append(dd)
		for ei in range(g.buildings.size()):
			var e = g.buildings[ei]
			if P.gen >= 3 and not circ.is_empty() and not e.has("dir") and not WorldPlan.wetAsBefore and WorldPlan.inSea(S, P, circ, WorldPlan.dirAtStrip(P, circ, float(e.x), float(e.z)), float(e.x), float(e.z), float(e.w), float(e.d)):
				continue   # (the chord layout; a planned place judges its own, before its people are shared out)
			var nb := SimState.Building.new()
			nb.place = ch[0]
			nb.plan = int(e.get("pi", ei)) + 1000 * planTag
			if P.gen >= 3 and not circ.is_empty():
				dirs.append(e["dir"] if e.has("dir") else WorldPlanetWorld._lotDir(P, circ, float(e.x), float(e.z)))
			nb.x = e.x; nb.w = e.w; nb.d = e.d; nb.h = e.h; nb.kind = e.kind; nb.row = float(e.row); nb.z = e.z; nb.seed = e.seed
			nb.district = dOff + int(e.district); nb.shape = String(e.shape); nb.landmark = int(e.landmark)
			nb.floors = e.floors
			nb.fmask = (1 << nb.floors) - 1
			nb.maxhp = e.maxhp; nb.hp = e.maxhp; nb.alive = true
			nb.pop = float(e.pop); nb.popAlive = nb.pop
			newPop += nb.pop
			buildings.append(nb)
		for e in g.get("rest", []):   # gen 3 with places everywhere: the plan's buildings outside this ring's lanes, planet-fixed and without people, in the same districts
			var g0: float = WorldField.applyRecords(S, e.dir[0], e.dir[1], e.dir[2], WorldField.heightBake(P, e.dir[0], e.dir[1], e.dir[2]), P)
			if WorldPlan.inSea(S, P, circ, e.dir, float(e.x), float(e.z), WorldPlan.mapWidth(P, float(e.w), float(e.z)), float(e.d), g0) or WorldPlan.barredGround(P, e.dir):
				continue
			e["g"] = g0
			loose.append([e, ch[0], dOff, float(g.get("yaw", 0.0))])
		dOff += g.districts.size()

	func _rest() -> void:
		# the rest stand only where they clear every town's lanes and one another: landmarks claim first, then the block rows, then the scenery (WorldPlan._claims)
		var stood: Array = lanes.duplicate()
		var fit: Dictionary = {}
		var span: float = float(SimConst.NC) * SimConst.COL
		for i in WorldPlan._claims(loose.map(func(o): return o[0])):
			var r: Dictionary = loose[i][0]
			var rw: float = WorldPlan.mapWidth(P, float(r.w), float(r.z))   # (its width on the strip map: a far building's true width takes more of it)
			if WorldPlan._clears(stood, float(r.x), float(r.z), rw, float(r.d), span):
				stood.append([r.x, r.z, rw, r.d])
				fit[i] = true
		for i in range(loose.size()):
			if not fit.has(i):
				continue
			var e: Dictionary = loose[i][0]
			var pid: int = loose[i][1]
			var rb := SimState.Building.new()
			rb.place = pid
			rb.plan = int(e.get("pi", 0)) + 1000 * planTag
			rest_dirs.append(e["dir"])
			rb.x = e.x; rb.w = WorldPlan.mapWidth(P, float(e.w), float(e.z)); rb.d = e.d; rb.h = e.h; rb.kind = e.kind; rb.row = float(e.row); rb.z = e.z; rb.seed = e.seed
			rb.district = int(loose[i][2]) + int(e.district); rb.shape = String(e.shape); rb.landmark = int(e.landmark)
			rb.floors = e.floors
			rb.fmask = (1 << rb.floors) - 1
			rb.maxhp = e.maxhp; rb.hp = e.maxhp; rb.alive = true
			rb.pop = 0.0; rb.popAlive = 0.0
			rest_b.append(rb)
			if rest_places.is_empty() or rest_places[-1].id != pid:
				rest_places.append({"id": pid, "yaw": loose[i][3], "buildings": []})
			rest_places[-1].buildings.append(e)
		result = {"buildings": buildings, "dlist": dlist, "pop": newPop, "dirs": dirs, "rest": {"buildings": rest_b, "dirs": rest_dirs, "places": rest_places}}


## The planet point of a house no plan laid. Its x need not be on a terrain column, and the nearest column's point
## then stands up to half a column from it: the house is drawn and struck there, not where it was laid. With the new planets on (the mountain ranges) it is the exact
## point; today's planets keep every house where it was (saved matches and replays).
static func _lotDir(P: WorldPlanet.Planet, circ: Dictionary, x: float, z: float) -> Array:
	return WorldPlan.pointAtX(P, circ, x, z) if WorldRanges.isOn() else WorldPlan.dirAtStrip(P, circ, x, z)


## Every place the first ring does not hold, as the whole of its plan, planet-fixed (WorldPlan.layFree): {buildings (Building records), dirs, dlist (their districts, which no lane or ground shader matches), lots}. Places in
## ascending id; district and settlement numbers continue from the first ring's (`distOffset`, `setOffset`). Their people are 0 (docs/world/places-everywhere.md). It is FreeJob run to its end (a place a step).
static func settleFree(S: SimState, P: WorldPlanet.Planet, circ: Dictionary, held: Dictionary, distOffset: int, setOffset: int, rest: Dictionary = {}, wsum: float = 1.0, ring: Array = []) -> Dictionary:
	return FreeJob.new(S, P, circ, held, distOffset, setOffset, rest, wsum, ring).finish()


## `settleFree` in steps, the same statements in the same order with its locals kept here. The steps: the first ring's beyond-the-lanes places' lots (a place a step), the claims of what stands, every far town laid (or read back)
## (a place a step), the far towns' buildings and lots assembled (a place a step), the cache written (the last step).
class FreeJob extends RefCounted:
	var S: SimState
	var P: WorldPlanet.Planet
	var circ: Dictionary
	var held: Dictionary
	var rest: Dictionary
	var wsum: float
	var ring: Array
	var buildings: Array = []
	var dirs: Array = []
	var dlist: Array = []
	var lots: Array = []
	var dOff: int
	var si: int
	var ground: String = ""
	var kept: Dictionary = {}
	var fresh: Dictionary = {}
	var grid: Dictionary = {}
	var laid: Dictionary = {}   # pid -> [warm, the town, as laid, {index of a landmark that stands: its street's way}]
	var lfj = null              # WorldPlan.LayFreeJob, while a place is laid cold (a chunk of its plan a step)
	var lpid: int = -1          # the place it lays
	var stage: int = 0          # 0 the rest places' lots, 1 the claims, 2 laying, 3 assembling, 4 the cache
	var cursor: int = 0         # the next rest place (stage 0) or place (stages 2 and 3)
	var done: bool = false
	var result: Dictionary = {}

	func _init(S_: SimState, P_: WorldPlanet.Planet, circ_: Dictionary, held_: Dictionary, distOffset: int, setOffset: int, rest_: Dictionary, wsum_: float, ring_: Array) -> void:
		S = S_
		P = P_
		circ = circ_
		held = held_
		rest = rest_
		wsum = wsum_
		ring = ring_
		dOff = distOffset
		si = setOffset - 1
		if not rest.is_empty():   # the first ring places beyond its lanes come first (their districts are the first ring's)
			buildings.append_array(rest.buildings)
			dirs.append_array(rest.dirs)

	## The steps still to come, for a loading screen's estimate.
	func left() -> int:
		match stage:
			0:
				return (rest.places.size() - cursor if not rest.is_empty() else 0) + 1 + 2 * P.n + 1
			1:
				return 1 + 2 * P.n + 1
			2:
				return (P.n - cursor) + P.n + 1
			3:
				return (P.n - cursor) + 1
		return 1

	func step() -> bool:
		if done:
			return true
		match stage:
			0:
				if not rest.is_empty() and cursor < rest.places.size():
					var rp = rest.places[cursor]
					lots.append_array(WorldPlan.freeLots(S, P, int(rp.id), rp, 100000 + lots.size()))
					cursor += 1
				else:
					stage = 1
			1:
				ground = WorldPlan.groundDigest(S, circ)   # before any lot is appended: what layFree reads
				kept = WorldPlan.placesLoad(P, ground)   # a warm start: the far places as they were laid, ring-free (WorldPlan.placesRestore reads the ring for each building's x and z)
				# what stands already: the first ring's buildings (ring: [x, z, w, d] each, and the ones beyond its lanes), judged as the view draws them: boxes square to the strip. A far town's building that would stand in one of them, or in an earlier far town's, is not laid.
				# Tried after the town is laid or read back from the cache, which stays ring-free.
				for o in ring:
					WorldPlan.stripClaim(grid, o[0], o[1], o[2], o[3])
				if not rest.is_empty():
					for i in range(rest.buildings.size()):
						WorldPlan.stripClaim(grid, float(rest.buildings[i].x), float(rest.buildings[i].z), float(rest.buildings[i].w), float(rest.buildings[i].d))
				stage = 2
				cursor = 0
			2:
				_lay()
			3:
				_assemble()
			4:
				if not fresh.is_empty():   # a ring that holds other places than the last one lays those cold: the union is kept, so the cache fills over the rings played
					kept.merge(fresh)
					WorldPlan.placesStore(P, kept, ground)
				result = {"buildings": buildings, "dirs": dirs, "dlist": dlist, "lots": lots}
				done = true
		return done

	func finish() -> Dictionary:
		while not step():
			pass
		return result

	## Every far town is laid (or read back) first, and all their landmarks claim before any plain building: an earlier town's block never takes a later town's landmark's ground. A place a step, a place laid cold a chunk of its plan a step.
	func _lay() -> void:
		if lfj != null:
			if not lfj.step():
				return
			var g1: Dictionary = lfj.result
			lfj = null
			_laid(lpid, false, g1)
			return
		while cursor < P.n and held.has(cursor):
			cursor += 1
		if cursor >= P.n:
			stage = 3
			cursor = 0
			return
		var pid: int = cursor
		cursor += 1
		if kept.has(pid):
			_laid(pid, true, WorldPlan.placesRestore(P, kept[pid], circ))
			return
		lfj = WorldPlan.LayFreeJob.new(S, P, pid, circ)
		lpid = pid

	func _laid(pid: int, warm0: bool, g0: Dictionary) -> void:
		var marks: Dictionary = {}
		for k in range(g0.buildings.size()):
			var m: Dictionary = g0.buildings[k]
			if int(m.landmark) <= 0:
				continue
			var mw: float = WorldPlan.mapWidth(P, float(m.w), float(m.z))
			if WorldPlan.stripFree(grid, float(m.x), float(m.z), mw, float(m.d)):
				WorldPlan.stripClaim(grid, float(m.x), float(m.z), mw, float(m.d))
				marks[k] = true
		laid[pid] = [warm0, g0, [] if warm0 else g0.buildings.duplicate(true), marks]   # (as laid, before the people are shared out)

	func _assemble() -> void:
		while cursor < P.n and held.has(cursor):
			cursor += 1
		if cursor >= P.n:
			stage = 4
			return
		var pid: int = cursor
		cursor += 1
		si += 1
		var warm: bool = laid[pid][0]
		var g: Dictionary = laid[pid][1]
		var plain: Array = laid[pid][2]
		for dd in g.dist:
			dlist.append({"name": dd.name, "look": dd.look, "a": 1.0, "b": 0.0, "avenues": [], "rows": dd.rows, "traffic": 0.0, "settlement": si})   # a > b: no x lies in it
		var stand: Array = []   # the town's buildings that stand: its landmarks that claimed their ground, and the rest where nothing stands already, this town's own included
		for k in range(g.buildings.size()):
			var b0: Dictionary = g.buildings[k]
			if int(b0.landmark) > 0:
				if laid[pid][3].has(k):
					stand.append(b0)
				continue
			if WorldPlan.stripFree(grid, float(b0.x), float(b0.z), WorldPlan.mapWidth(P, float(b0.w), float(b0.z)), float(b0.d)):
				stand.append(b0)
				WorldPlan.stripClaim(grid, float(b0.x), float(b0.z), WorldPlan.mapWidth(P, float(b0.w), float(b0.z)), float(b0.d))   # at once: a town's own buildings must clear each other at their map widths too
		if WorldPlan.farPeople():   # their people, by the place's share; asleep (popAlive 0) until the place is posed (WorldCollateral.wakeFar)
			WorldSettle.assignPeople(stand, float(P.people[pid]) / maxf(wsum, 1.0))
		for e in stand:
			var nb := SimState.Building.new()
			nb.place = pid
			nb.plan = int(e.pi)
			dirs.append(e["dir"])
			nb.x = e.x; nb.w = WorldPlan.mapWidth(P, float(e.w), float(e.z)); nb.d = e.d; nb.h = e.h; nb.kind = e.kind; nb.row = float(e.row); nb.z = e.z; nb.seed = e.seed
			nb.district = dOff + int(e.district); nb.shape = String(e.shape); nb.landmark = int(e.landmark)
			nb.floors = e.floors
			nb.fmask = (1 << nb.floors) - 1
			nb.maxhp = e.maxhp; nb.hp = e.maxhp; nb.alive = true
			nb.pop = float(e.pop) if WorldPlan.farPeople() else 0.0; nb.popAlive = 0.0
			buildings.append(nb)
		if not g.buildings.is_empty():
			var base: int = lots.size()
			var pl: Array = []
			if warm:
				pl = kept[pid].lots
				for k in range(pl.size()):
					pl[k]["id"] = 100000 + base + k
			else:
				pl = WorldPlan.freeLots(S, P, pid, {"yaw": g.yaw, "buildings": plain}, 100000 + base)
				fresh[pid] = {"b": plain, "dist": g.dist, "yaw": g.yaw, "lots": pl.duplicate(true)}
			lots.append_array(pl)
		dOff += g.dist.size()


## The ring a slice was read on, as the epoch carries it (an axis, the columns and a touch-down): from a ring the picker or a setup named, or a great circle. {} when it is not one the turn
## handles (a ring with its centre on the right of the way the columns run).
static func specOf(circ: Dictionary) -> Dictionary:
	if not circ.has("st"):
		return {"c": circ.n, "t": circ.u, "cols": SimConst.PLANET_NC}
	if float(circ.get("s", 1.0)) < 0.0:
		return {}
	return {"c": circ.c, "t": WorldRingPick.ringPoint(circ, 0.0), "cols": SimConst.NC}


## The hovering start (Game Design, rulings-2026-12-08.md, C). The pair opens SimConst.START_GAP apart along the line, 12 body heights, just inside the middle band; a slope between the two start spots would put them
## past it. So where the ground under the spots differs by more than planet.json openingHoverDy (units; 0 is off), the fighter on the lower spot starts in the air, level with the higher.
## Returns [slot, height] for that fighter, or [] for none. Read from the ground as built, before any crater, so it is the same at every tick of the entrance whatever order the two arrive in. It is the entrance's
## question only: the pair's x does not move until the fight's clock starts, and after that it means nothing. A match of two on a planet, with touchClear on (a test's pinned old opening has no hover).
## A ring the setup names (a picked start, a run's next fight, a campaign stage) takes the start call's own measure of level, starts.json levelBH: within it the two stand, past it the lower one hovers. Only the start
## call's spots are checked for level beforehand. A throw needs the rival on the ground (22 December: on two of the twelve starts the rival opened 1.1 and 1.35 body heights up, and the first throw sent him across).
static func openingHover(S: SimState) -> Array:
	var c: Dictionary = WorldPlanet.cfg()
	var most: float = float(c.get("openingHoverDy", 0.0))
	if most <= 0.0 or float(c.get("touchClear", 0.0)) <= 0.0 or S.planetRing.is_empty() or S.fighters.size() != 2:
		return []
	if S.planetRing.get("named", false):
		most = maxf(most, float(WorldStartData.data().get("levelBH", 0.0)) * WorldStartData.BH)
	var a: float = WorldWater.builtFloorAt(S, S.fighters[0].x)
	var b: float = WorldWater.builtFloorAt(S, S.fighters[1].x)
	if absf(a - b) <= most:
		return []
	return [0, b] if a < b else [1, a]


## The match's world on a planet slice, whole: GenJob run to its end. false (nothing set but the statics below) when the slice is not read: the caller lays the hand-made world.
static func gen(S: SimState, setup: Dictionary) -> bool:
	var J: GenJob = begin(S, setup)
	if J == null:
		return false
	J.finish()
	return true


## The match's world in steps (docs/world/planet-while-you-choose.md, the stepped start; docs/world/stepped-world.md): null when the slice is not read. A step is one unit of the world's own work (below), whatever the
## machine; a host runs steps until its frame's time is spent. The whole function is this job run to its end, so the world is the same however it is stepped.
static func begin(S: SimState, setup: Dictionary) -> GenJob:
	var J := GenJob.new(S, setup)
	return J if J.head() else null


## The units, in the whole function's order: the ground (trees, the ring's lakes planned, the rivers cut); on gen 3 a lake's records a step, then the rivers near; the first ring's places a chord a step; the other places
## laid, then assembled, a place a step each; the first ring's lots; the buildings put in the state; the drain under them a chunk of buildings a step; the lanes, the index and the rest of the state; the field's begin
## and its nodes warmed a chunk a step; the water, the collateral window and the epoch.
class GenJob extends RefCounted:
	const DRAIN_CHUNK: int = 32    # buildings a drain step reads (about 2 to 20 ms on this PC at 70 to 650 microseconds a building: the cost follows the lakes near)
	const WARM_CHUNK: int = 256    # the warm disc's cells a step (about 11 ms at 43 microseconds a node)

	var S: SimState
	var setup: Dictionary
	var genSetup: int = 0
	var dialSteps: Array = []
	var seed: int = 0
	var sl: WorldPlanet.Slice = null
	var P: WorldPlanet.Planet = null
	var NC: int = 0
	var cols := PackedByteArray()
	var fine := PackedByteArray()    # the fine biomes once the ground has set them (gen 2 on)
	var chords: Array = []
	var sh: int = 0
	var lakes: Array = []
	var wf = null
	var sorted: Array = []
	var claimed: Dictionary = {}
	var held: Dictionary = {}       # the lakes' banks, so that one lake's lowered shore does not undercut another's
	var nl: int = 0
	var wsum: float = 0.0
	var gen: Dictionary = {}         # the first ring's places
	var sj = null                    # SettleJob
	var fj = null                    # FreeJob
	var lj = null                    # WorldField.LotJob, while the first ring's lots are made
	var lakeJ = null                 # WorldWaterRec.LakeJob, while a lake's record is made
	var pendingFr: Dictionary = {}   # the far places, once laid, while the lots are made
	var lots_laid: bool = false
	var drawn: Dictionary = {}
	var drainK: int = 0
	var warmState: Dictionary = {}
	var stage: int = 0
	var done: bool = false
	var _prog: float = 0.0           # the furthest progress() has said
	var _warmTotal: int = 1          # the warm disc's cells

	func _init(S_: SimState, setup_: Dictionary) -> void:
		S = S_
		WorldTownStreets.forget(S)
		setup = setup_

	## The start of the whole function: its statics, its slice. false when the slice is not read.
	func head() -> bool:
		genSetup = int(setup.get("planetGen", 0))
		WorldClimate.useGen(genSetup)   # the generation this match's planet is made by: its setup's, else the data's (gen 1 unless Orb has flipped it)
		WorldDials.use(setup)   # the planet dials this match's planet is made with (data/biomes/dials.json; step 0 and the switch off change nothing)
		dialSteps = WorldDials.steps()
		WorldBiomes.fineCols = PackedByteArray()
		seed = int(setup.planet)
		var touch: int = int(setup.get("touch", 0))
		var arena = setup.get("arena", {})
		var ring: Dictionary = WorldRingPick.ringOfArena(arena) if arena is Dictionary else {}
		sl = WorldPlanet.sliceRing(seed, ring) if not ring.is_empty() else WorldPlanet.sliceFor(seed, touch, PackedByteArray(), false, int(arena.get("side", 1)) if arena is Dictionary else 1)   # the arena's columns are SimConst.NC (newMatch set them)
		if sl == null:
			return false
		P = WorldPlanet.make(seed)
		NC = SimConst.NC
		return true

	## The statics this world's pieces read, as the head and the earlier steps set them (another sim may have stepped between two steps; SimCore's MatchJob binds its own five first).
	func _bind() -> void:
		WorldClimate.useGen(genSetup)
		if WorldDials.steps() != dialSteps:
			WorldDials.use(setup)
		if not cols.is_empty():
			WorldBiomes.planetCols = cols
		WorldBiomes.fineCols = fine
		if S.frame != null:
			SimField.cur = S

	## One step; true when the world is whole.
	func step() -> bool:
		if done:
			return true
		_bind()
		_unit()
		return done

	func finish() -> void:
		while not done:
			_unit()

	## The share of the world's time each stage takes (Big, cold and warm, about: docs/world/stepped-world.md), in the order they run; a stage that does not run for this world is left out of the sum.
	const ORDER: Array = [0, 1, 2, 3, 4, 11, 5, 12, 6, 7, 8, 9, 10]
	const WEIGHT: Dictionary = {0: 0.02, 1: 0.35, 2: 0.0, 3: 0.05, 4: 0.20, 11: 0.05, 5: 0.01, 12: 0.05, 6: 0.10, 7: 0.02, 8: 0.01, 9: 0.17, 10: 0.02}

	func _applies(st: int) -> bool:
		match st:
			1, 2:
				return sl.fine.size() == NC and P.gen >= 3 and "fieldRecs" in S
			4, 11:
				return P.gen >= 3 and "fieldRecs" in S and WorldPlan.enabled() and WorldPlan.everywhere() and not sl.circ.is_empty()
			12:
				return P.gen >= 3 and "fieldRecs" in S and not _applies(4)
			6:
				return P.gen >= 3 and "fieldRecs" in S and WorldWaterRec.drainOn()
			9:
				return P.gen >= 3 and float(sl.circ.get("st", 1.0)) >= 1.0 and WorldField.warmRadius() > 0.0
		return true

	## How far the stage under way is, 0 to 1.
	func _frac() -> float:
		match stage:
			1:
				return (float(nl) + (0.5 if lakeJ != null else 0.0)) / float(maxi(1, sorted.size()))
			3:
				return float(sj.k) / float(maxi(1, chords.size())) if sj != null else 0.0
			4:
				if fj == null:
					return 0.0
				match fj.stage:
					2:
						return 0.7 * float(fj.cursor) / float(maxi(1, P.n))
					3:
						return 0.7 + 0.3 * float(fj.cursor) / float(maxi(1, P.n))
					4:
						return 1.0
				return 0.0
			11, 12:
				return float(lj.k) / float(maxi(1, lj.runs.size())) if lj != null else 0.0
			6:
				return float(drainK) / float(maxi(1, mini(gen.buildings.size(), gen.dirs.size())))
			9:
				return float(int(warmState.get("k", 0))) / float(maxi(1, _warmTotal))
		return 0.0

	## How far the world is, 0 to 1: the stages' shares done, and the stage under way by its own count. Never goes back, and is under 1 until the world is whole.
	func progress() -> float:
		if done:
			return 1.0
		var total: float = 0.0
		var got: float = 0.0
		var here: int = ORDER.find(stage)
		for i in range(ORDER.size()):
			var st: int = ORDER[i]
			if not _applies(st):
				continue
			var w: float = WEIGHT[st]
			total += w
			if i < here:
				got += w
			elif i == here:
				got += w * _frac()
		_prog = maxf(_prog, clampf(got / maxf(total, 0.000001), 0.0, 0.99))
		return _prog

	func _unit() -> void:
		match stage:
			0:
				_ground()
			1:
				_lakes()
			2:
				_rivers()
			3:
				_firstRing()
			4:
				_far()
			5:
				_install()
			6:
				_drain()
			7:
				_state()
			8:
				_begin()
			9:
				_warm()
			10:
				_finish()
			11:
				_lotsFar()
			12:
				_lotsInstall()

	func _ground() -> void:
		S.deform.resize(NC)
		S.deform.fill(0.0)
		S.base = sl.heights.duplicate()
		S.buildings.clear()
		S.trees.clear()
		# the biome of each column, and a town's or a city's ground over its chord
		cols.resize(NC)
		for i in range(NC):
			cols[i] = sl.biomes[i]
		chords = WorldPlanetWorld.chordsOf(sl, S.base)
		WorldPlanetWorld.settleBiomes(cols, S.base, chords)
		WorldBiomes.planetCols = cols
		WorldPlanetWorld.platform(S.base, chords)
		if P.gen >= 3 and "fieldRecs" in S:   # gen 3: the platforms as planet records, for the sim's read through the frame (Simulation adds S.fieldRecs; until it does S.base above is the ground)
			var pids: Array = []
			for ch in chords:
				pids.append(ch[0])
			if WorldPlan.enabled() and WorldPlan.everywhere():   # every other place has a platform too (its flat, 54 records), for the buildings laid on it below
				var held_p: Dictionary = {}
				for ch in chords:
					held_p[ch[0]] = true
				for pid in range(P.n):
					if not held_p.has(pid):
						pids.append(pid)
			S.fieldRecs = WorldField.recordsOf(P, pids)
		sh = WorldPlanet.sliceHash(sl)
		stage = 3
		if sl.fine.size() == NC:   # a gen 2 planet: the fine biomes, and the trees they grow (data/biomes/ground.json)
			fine = sl.fine
			WorldBiomes.fineCols = fine
			S.trees = WorldGround.layTrees(sl.fine, cols, S.base, WorldPlanet.treeSeed(P, sh), PackedFloat32Array(), WorldPlanet.treeKeys(sl))
			lakes = WorldLakes.plan(S.base, chords, sl.fine, cols)   # window 5: the valleys of the ring that hold water; trees do not grow in them
			if WorldRivers.majorOn(P):   # rivers.json major (gen 3): the strip reads the same records the field does, so its trees, its ground and its water agree with them
				lakes = lakes + WorldWaterRec.majorStrip(P, sl.circ, S.base, lakes)
			elif WorldRivers.enabled():   # window 14: where the ring crosses a river it is cut into the ground and planted as a narrow shallow lake
				var rsp: Dictionary = WorldPlanetWorld.specOf(sl.circ)
				if not rsp.is_empty():
					var rv: Array = WorldRivers.plan(P, rsp, S.base, chords, sl.fine, cols, lakes)
					WorldRivers.carve(S.base, rv)
					lakes = lakes + rv
			S.trees = WorldLakes.dryTrees(S.trees, lakes, NC, S.base)
			if P.gen >= 3 and "fieldRecs" in S:   # gen 3: the lakes the ring's plan found, flooded in two dimensions, and the drainage near the ring, as planet records (world/waterrec.gd)
				wf = WorldField.of(P)
				for lk in lakes:
					if lk.size() == 4:
						sorted.append(lk)
				sorted.sort_custom(func(a, b): return float(a[2]) < float(b[2]) or (float(a[2]) == float(b[2]) and int(a[0]) < int(b[0])))
				stage = 1

	func _lakes() -> void:
		if lakeJ == null:
			if nl >= sorted.size():
				stage = 2
				return
			lakeJ = WorldWaterRec.LakeJob.new(P, wf, sl.circ, sorted[nl], S.base, nl, claimed, held)
		if lakeJ.step():   # a lake a flood's chunk of nodes a step
			S.fieldRecs.append(lakeJ.result)
			_tellPlan(sorted[nl], lakeJ.result)
			lakeJ = null
			nl += 1
			if nl >= sorted.size():
				stage = 2

	## The ring's list of lakes is told what the bank rule did with one: the column water (WorldLakes.refill, where the planet's own water is off), the director and the renderer read that list, and must not
	## put water back at the old level or see a lake that is gone. lk is the list's own entry (sorted holds the same arrays).
	func _tellPlan(lk: Array, rec: Dictionary) -> void:
		if WorldWaterRec.planStale:
			return
		var b: String = str(rec.get("bank", ""))
		if b == "none":
			lakes.erase(lk)
		elif b != "":
			lk[2] = float(rec.level)

	func _rivers() -> void:
		S.fieldRecs.append_array(WorldWaterRec.riversNear(P, sl.circ))
		stage = 3

	func _firstRing() -> void:
		# the settlements, by D1's generator
		if sj == null:
			wsum = 0.0
			for ch in chords:
				wsum += float(P.people[ch[0]])
			sj = SettleJob.new(S, P, chords, wsum, 0, 0, 0, sl.circ)
		if sj.step():
			gen = sj.result
			sj = null
			stage = 4

	## The other places, as the whole of their plans (gen 3 with places everywhere), and the first ring's lots; else nothing and the next stage.
	func _far() -> void:
		if not (P.gen >= 3 and "fieldRecs" in S and WorldPlan.enabled() and WorldPlan.everywhere() and not sl.circ.is_empty()):   # gen 3: every place the first ring does not hold, as the whole of its plan
			stage = 5
			return
		if fj == null:
			var held_ids: Dictionary = {}
			for ch in chords:
				held_ids[ch[0]] = true
			var standing: Array = []
			for i in range(gen.dirs.size()):
				standing.append([float(gen.buildings[i].x), float(gen.buildings[i].z), float(gen.buildings[i].w), float(gen.buildings[i].d)])
			WorldTownStreets.note(S, P, sl.circ, held_ids, gen.dlist.size())   # paint only: which towns the first ring leaves (town_streets.gd)
			fj = FreeJob.new(S, P, sl.circ, held_ids, gen.dlist.size(), chords.size(), gen.rest, wsum, standing)
		if not fj.step():
			return
		pendingFr = fj.result
		fj = null
		if not gen.dirs.is_empty():   # the first ring's lots, from its own buildings only (read before any free lot exists), then the free places': a lot a step
			lj = WorldField.LotJob.new(P, S, gen.buildings, gen.dirs, sl.circ)
			stage = 11
			return
		_farEnd()

	func _lotsFar() -> void:
		if not lj.step():
			return
		S.fieldRecs.append_array(lj.out)
		lj = null
		_farEnd()

	func _farEnd() -> void:
		var fr: Dictionary = pendingFr
		pendingFr = {}
		S.fieldRecs.append_array(fr.lots)
		lots_laid = true
		S.bFirst = gen.buildings.size()   # Simulation's: the index, the hash and the beam's cap read it
		if WorldPlan.farPeople():   # the index of the first far building: from it on, a building's people are asleep and count only toward anguish (WorldCollateral)
			S.fieldRecs.append({"k": "far", "n": gen.buildings.size() + gen.rest.buildings.size()})
		gen.buildings.append_array(fr.buildings)
		WorldTownStreets.seal(S, gen.buildings)   # paint only: the far towns' street frames, made once (town_streets.gd)
		gen.dirs.append_array(fr.dirs)
		gen.dlist.append_array(fr.dlist)
		stage = 5

	func _install() -> void:
		for nb in gen.buildings:
			S.buildings.append(nb)
		if P.gen >= 3 and "bDir" in S:   # gen 3: each building's planet direction, three numbers each in building order (Simulation's bound pose arrays are laid from these)
			var bd := PackedFloat64Array()
			for q in gen.dirs:
				bd.append(q[0])
				bd.append(q[1])
				bd.append(q[2])
			S.bDir = bd
		stage = 6
		if P.gen >= 3 and "fieldRecs" in S and not gen.dirs.is_empty() and not lots_laid:   # gen 3: each building's pad, a flat of its own ground height round its footprint (world/field.gd padRecords), after the platforms: a lot a step
			lj = WorldField.LotJob.new(P, S, gen.buildings, gen.dirs, sl.circ)
			stage = 12

	func _lotsInstall() -> void:
		if not lj.step():
			return
		S.fieldRecs.append_array(lj.out)
		lj = null
		stage = 6

	## No lake over a building (GB-011): after the pads, which the ground is read through. A chunk of buildings a step.
	func _drain() -> void:
		if not (P.gen >= 3 and "fieldRecs" in S and not gen.dirs.is_empty() and WorldWaterRec.drainOn()):
			stage = 7
			return
		var n: int = mini(gen.buildings.size(), gen.dirs.size())
		var k1: int = mini(n, drainK + DRAIN_CHUNK)
		var cu: Array = sl.circ.u
		var cv: Array = sl.circ.v
		var line: Array = [cu[1] * cv[2] - cu[2] * cv[1], cu[2] * cv[0] - cu[0] * cv[2], cu[0] * cv[1] - cu[1] * cv[0]]   # the normal of the line the match plays on
		WorldWaterRec.drainStep(S, P, gen.buildings, gen.dirs, drainK, k1, drawn, line)
		drainK = k1
		if drainK >= n:
			stage = 7

	## The lanes, the index and the rest of the match's arrays.
	func _state() -> void:
		var dlist: Array = gen.dlist
		S.lanes = WorldLanes.build(S, dlist)
		S.world = SimState.World.new()
		S.world.pop0 = maxf(gen.pop, 1.0)
		S.rubble = PackedFloat32Array()
		S.rubble.resize(NC)
		S.rubble.fill(0.0)
		WorldStructures.buildIndex(S)
		S.scorch = PackedFloat32Array()
		S.scorch.resize(NC)
		S.scorch.fill(0.0)
		if WorldAfter.on() or WorldCraters.on():   # a beam's aftermath (after.gd) and a material crater's jobs and strips (craters.gd): sized only with a switch on
			WorldAfter.size(S)
		S.craters.clear()
		S.crack = PackedFloat32Array()
		S.crack.resize(NC)
		S.crack.fill(0.0)
		S.slides.clear()
		if setup.has("wear"):   # the campaign's place state (the setup is the switch: the campaign's host gives it wear only while data/fight/campaign.json is on): a worn place's buildings are already fallen or weakened (window 14; place state only, never a count of people)
			WorldCampaign.applyWear(S, setup.wear)
		stage = 8

	## The field's begin: from here on the sim reads the ground through this great circle.
	func _begin() -> void:
		stage = 10
		if P.gen >= 3 and float(sl.circ.get("st", 1.0)) >= 1.0:   # a field world on a whole ring, the touch's or one the arena names: from here on the sim reads the ground through this great circle (sim/core/field.gd); S.base stays for the builders above and the old renderer at rest
			S.planetRing = {"seed": seed}   # World's records read the planet by it from the first read; the whole of it is set below
			SimField.begin(S, seed, sl.circ.u, sl.circ.v, float(WorldPlanet.touchCol()) * SimConst.COL)
			if WorldField.warmRadius() > 0.0 and S.frame != null:   # the nodes round the touch-down are read now, not by the first frame that needs them (field.json warm.radius; docs/world/node-warm.md)
				stage = 9
				var node: float = float(SimConst.PLANET_NC) * SimConst.COL / 4.0 / float(WorldField.of(P).N)
				var side: int = 2 * int(ceil(WorldField.warmRadius() / node)) + 1
				_warmTotal = side * side

	## The nodes round the touch-down, a chunk of the disc's cells a step (WorldField.warmNear's own budget and state: the same nodes in the same order).
	func _warm() -> void:
		if WorldField.warmNear(WorldField.of(P), float(S.frame.px), float(S.frame.py), float(S.frame.pz), WorldField.warmRadius(), WARM_CHUNK, warmState):
			stage = 10

	func _finish() -> void:
		WorldWater.init(S)
		if S.frame == null:   # on a field world the lakes are records, read through the line
			WorldLakes.apply(S, lakes)
		WorldCollateral.init(S)
		var spec: Dictionary = WorldPlanetWorld.specOf(sl.circ)
		if not spec.is_empty():
			S.planetRing = {"seed": seed, "c": spec.c, "t": spec.t, "cols": spec.cols}   # unhashed: the ring this match plays on, whether or not it can turn (a renderer's far land)
			var named = setup.get("arena", {})
			if named is Dictionary and named.has("c") and named.has("t"):
				S.planetRing["named"] = true   # the setup picked this ring and its touch-down (openingHover)
			if sl.fine.size() == NC:
				S.planetRing["fine"] = sl.fine   # a gen 2 ring's fine biomes: the turn blends them like planetCols
				S.planetRing["lakes"] = lakes    # and its lakes: the water module keeps them level, the turn carries them
		if WorldEpoch.enabled(setup) and S.frame == null:   # the calm-moment turn (docs/world/calm-turn-world.md): the epoch starts on the ring this match plays on
			if not spec.is_empty():
				S.epoch = WorldEpoch.begin(S, seed, sl.circ, spec, chords, gen.dlist, sh)
		done = true
