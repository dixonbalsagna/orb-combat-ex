class_name WorldStarts
extends RefCounted
## Where a fight could start, by kind of ground (docs/world/pick-a-kind.md). A pure function of the planet and the data: it reads no match, clock or screen, draws from a seeded stream and uses the sim's maths,
## so it is the same on every PC. It answers with a `setup.arena` (WorldRingPick.arenaOf): the match reads only that. Off (data/biomes/starts.json) no menu asks.
## The good ground lies ahead of player one: beyond the rival, the way the arena's columns run.

const BAKED := "res://data/biomes/starts-baked.json"
const BAKED_SCHEMA := "biomes.starts-baked/1"
const BH := WorldStartData.BH
const LAVA := "lava field"
const RIFT := "rift"
const FOLDED := "folded range"
const WORN := "worn range"
const OLD_HIGH := "old high ground"
const SEA_BED := "old sea bed"
const BEDS := "beds"
## Every word `start` can give as its kind (Netcode's offer check reads this list). "surprise" and "anywhere" are only asked for: both give one of these.
const KINDS: Array = [LAVA, RIFT, FOLDED, WORN, OLD_HIGH, SEA_BED, BEDS]
const LAKE_PAD := 200     # columns past each end of a line that the lake rule is read over
const LAKE_SHORE := 96    # columns a line keeps off a lake: the match floods it in two dimensions and digs a bowl well past the water the line crosses
const LOT_REACH := 400.0   # units past a building's own half diagonal that its lot can move the ground (its blends, its sidewalk, the gap to its neighbour)
const BUILT_NEAR := 6000.0 # a place whose centre is this far past its radius from every 2000 units of a line cannot put a building on it
const CARDS: Array = [[FOLDED], [LAVA, RIFT], [WORN, OLD_HIGH], [SEA_BED], [BEDS]]   # Game Design's five, one for each family of ground

static var _dealHand: bool = false   # starts_baked_check's control: forces the deal's scene on a kind picked by hand
static var _baked: Dictionary = {}
static var _bakedLoaded: bool = false
static var _saidStale: String = ""


static func data() -> Dictionary:
	return WorldStartData.data()


static func dataErrors() -> Array:
	return WorldStartData.dataErrors()


static func enabled() -> bool:
	return data().get("enabled", false) == true


## Many starting places (docs/design/where-a-fight-starts.md section C): on with Simulation's start height (data/fight/intro.json manyStarts.on, or the
## setup's "manyStarts") and this file's `many` block. "Surprise me" then deals the cards instead of the ground alone.
static func manyOn(setup_: Dictionary) -> bool:
	if not data().has("many"):
		return false
	var ask: Dictionary = {"startHeight": 1}
	if setup_.has("manyStarts"):
		ask["manyStarts"] = setup_.manyStarts
	return SimIntro.airHeight(ask) > 0.0


## The next start of a match whose planet was drawn for it (NetLan.redraw): with many starts on, a card picked from the match's seed, so both PCs work out the
## same; else, or where the file doesn't serve the planet, the baked ground answer. A card in the air carries "startHeight": the caller sets it with the arena.
static func again(setup: Dictionary, matchSeed: int) -> Dictionary:
	if manyOn(setup):
		var J: Job = job(setup)
		if J != null and J.done:
			var n: int = 1 + int(SimRng.new(SimRng.deriveSeed(matchSeed, "startCard")).next() * 40.0) % 40
			var got: Dictionary = J.start("surprise", n, {"first": false, "two": true, "mode": "pile-on" if setup.get("horde") == true else "duel"})
			if not got.is_empty():
				return got
	return baked(setup)


## Which planets the baked answers and the hand picks are for (starts.json set): "" today's; "new-planet" the one planet change's, which has a file and picks of its own (starts.json sets).
static func setName() -> String:
	return str(data().get("set", ""))


static func bakedPath() -> String:
	return BAKED if setName() == "" else "%s-%s.json" % [BAKED.get_basename(), setName()]


## A table thrown or looked at by hand on a set of planets (throwPick, dealSpot, throwOut): today's at the top of starts.json, another set's under sets.
static func picks(key: String) -> Dictionary:
	if setName() == "":
		return data().get(key, {})
	return data().get("sets", {}).get(setName(), {}).get(key, {})


## The baked answers (data/biomes/starts-baked.json, or the set's own file; written by sim/world/tools/starts_bake.gd): {} when the file is missing or not one.
static func bakedData() -> Dictionary:
	if not _bakedLoaded:
		_bakedLoaded = true
		_baked = {}
		var f := FileAccess.open(bakedPath(), FileAccess.READ)
		var j = JSON.parse_string(f.get_as_text()) if f != null else null
		if j is Dictionary and j.get("schema", "") == BAKED_SCHEMA and j.get("starts") is Array:
			_baked = j
	return _baked


## What the baked answers were read on: the data that shapes a gen 3 planet's ground, its far places and its lakes. Another value: the file is stale.
static func groundKey() -> String:
	var was: Array = WorldDials.use({})
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update("|".join(PackedStringArray([WorldPlanet.dataHash(3), WorldSettle.dataHash(), WorldLakes.dataHash()])).to_utf8_buffer())
	WorldDials.restore(was)
	return h.finish().hex_encode()


## The first fight's start of this setup's planet, read from the baked answers (no search, no ground read): {"kind", "arena", "two"}. {} when the switch is off, the setup already names an arena,
## it is not a generation 3 planet with no dials, the file has no entry for that planet at that size, the ground's data has changed since the bake, or the entry has no start: the match then starts as today.
static func baked(setup: Dictionary) -> Dictionary:
	if not enabled() or not setup.has("planet") or setup.has("arena"):
		return {}
	var B: Dictionary = bakedData()
	if B.is_empty() or SimPlanetLoad.genOf(setup) != int(B.gen) or str(WorldDials.stepsOf(setup)) != str([0, 0, 0]):
		return {}
	for e in _entries(B, setup):
		if int(e.planet) != int(setup.planet):
			continue
		if not e.has("arena"):
			return {}
		if str(B.ground) != groundKey():
			_sayStale()
			return {}
		var a: Dictionary = e.arena   # as WorldRingPick.arenaOf makes one (JSON reads the columns back as a float)
		return {"kind": str(e.get("kind", FOLDED)), "arena": {"cols": int(a.cols), "c": [str(a.c[0]), str(a.c[1]), str(a.c[2])], "t": [str(a.t[0]), str(a.t[1]), str(a.t[2])]}, "two": e.two == true}
	return {}


## A stale file is not used, and that is said in the log, once: the match then searches for its first fight's spot as it starts.
static func _sayStale() -> void:
	if _saidStale != bakedPath():
		_saidStale = bakedPath()
		push_warning("%s is out of date: the ground's data changed since it was made. First fights are searched for as the match starts (make it again: sim/world/tools/starts_bake.gd)." % bakedPath().trim_prefix("res://"))


static func _key(a: Dictionary) -> String:
	var c: Array = a.get("c", ["", "", ""])
	return "%s %s %s" % [c[0], c[1], c[2]]


## The planet's other baked arenas after the setup's own, in the bake's order (kind by kind), wrapping round. [] when the setup's
## arena is none of them (a hand-made start may mean the sea). A setup with no arena plays the planet's own: all of them.
static func after(setup: Dictionary) -> Array:
	var B: Dictionary = bakedData()
	if B.is_empty() or not setup.has("planet") or (setup.has("arena") and not setup.arena is Dictionary):
		return []
	# the arenas hold only for the ground they were made on (as in baked())
	if SimPlanetLoad.genOf(setup) != int(B.gen) or str(WorldDials.stepsOf(setup)) != str([0, 0, 0]) or str(B.ground) != groundKey():
		return []
	for e in _entries(B, setup):
		if int(e.planet) != int(setup.planet):
			continue
		var all: Array = []
		if e.has("arena"):
			all.append(e.arena)
		for k in e.get("kinds", {}):
			for c in e.kinds[k]:
				all.append(c.arena)
		var own: String = _key(setup.arena) if setup.has("arena") else ""
		var seen: Dictionary = {own: true}
		var out: Array = []
		var at: int = -1
		for i in range(all.size()):
			if _key(all[i]) == own:
				at = i   # the last of its copies: the kinds' order, not the default's place at the head
		if at < 0 and own != "":
			return []
		for n in range(1, all.size() + 1):
			var a: Dictionary = all[(at + n) % all.size()]
			if not seen.has(_key(a)):
				seen[_key(a)] = true
				out.append({"cols": int(a.cols), "c": [str(a.c[0]), str(a.c[1]), str(a.c[2])], "t": [str(a.t[0]), str(a.t[1]), str(a.t[2])]})
		return out
	return []


## The file's entries for the size this setup plays: `starts` for medium, else the block of `sizes` with its columns ([] for none).
static func _entries(B: Dictionary, setup: Dictionary) -> Array:
	var cols: int = WorldPlanetSize.colsOf(setup)
	if cols == SimConst.PLANET_NC_MEDIUM:
		return B.starts
	for s in (B.get("sizes", {}) as Dictionary).values():
		if int(s.cols) == cols:
			return s.starts
	return []


## The bake's kinds for this setup's planet at its size, or {} where the file doesn't serve it: another planet or size, generation or dials, ground data changed since, or the
## trench not as it was read. Read only.
static func _bakedKinds(setup: Dictionary) -> Dictionary:
	if not setup.has("planet"):
		return {}
	var B: Dictionary = bakedData()
	if B.is_empty() or SimPlanetLoad.genOf(setup) != int(B.gen) or str(WorldDials.stepsOf(setup)) != str([0, 0, 0]):
		return {}
	for e in _entries(B, setup):
		if int(e.planet) == int(setup.planet):
			return e if e.has("kinds") and str(B.ground) == groundKey() and WorldTrench.on() == (B.trench == true) else {}
	return {}


## One planet's entry as the file holds it, from a finished job: {"planet"} alone when it has no first-fight start. The bake tool writes these and starts_baked_check reads them again.
static func bakeEntry(J: Job) -> Dictionary:
	var pick: Dictionary = picks("throwPick") if WorldPlanetSize.colsOf(J.setup) == SimConst.PLANET_NC_MEDIUM else {}   # (the hand picks were thrown on medium)
	if setName() != "" and WorldPlanetSize.nameOf(J.setup) == "big":   # the changed planets were thrown at big size too
		pick = picks("throwPickBig")
	if setName() != "" and WorldPlanetSize.nameOf(J.setup) == "small":   # and at small size
		pick = picks("throwPickSmall")
	var key: String = str(int(J.setup.planet))
	var hand = pick.get(key, 0)   # a planet whose own first choice throws badly takes a later one (starts.json throwPick: found by throwing from each)
	var other: bool = hand is Dictionary   # and one whose folded range throws badly everywhere takes another kind of ground, named with it
	# two forms the good-start count writes (good_start_count.gd's PICK lines): "touch-down" keeps the plain landing spot (no arena); {"kind", "at"} takes that number of the kind's own list
	var plain: bool = hand is String and hand == "touch-down"
	var at: int = int(hand.get("at", -1)) if other else -1
	var n: int = 0 if plain else (int(hand.get("n", 0)) if other else int(hand))
	var two: bool = true
	var st: Dictionary = {}
	if plain:
		two = false
	elif at >= 0:
		var list: Array = J.spotsToBake().get(str(hand.kind), [])
		if at < list.size():
			two = list[at].two == true
			st = {"kind": str(hand.kind), "arena": list[at].arena.duplicate(true)}
	elif other:
		two = hand.get("two") == true   # (thrown for two players too)
		st = J.start(str(hand.kind), n, {})
	else:
		st = J.start(FOLDED, n, {"first": true, "two": true})
		if st.is_empty():
			two = false
			st = J.start(FOLDED, n, {"first": true})
		if st.is_empty() and pick.has(key):   # no line passes the first fight's test whole, and this one was found good by throwing along it
			st = J.start(FOLDED, n, {})
	var out: Dictionary = {"planet": int(J.setup.planet)}
	if not st.is_empty():
		if other:
			out["kind"] = st.kind
		out["two"] = two
		out["arena"] = st.arena
	out["r"] = J._r
	out["kinds"] = J.spotsToBake()   # every kind's spots, so the menu has them all at once (job())
	return out


## A job over a match setup so far (planet, planetGen, planetSize, the dials). Null when it has no planet or the data did not load. A planet the file holds comes
## back done, with every kind found: nothing is searched. search: look anyway (the bake and its checks).
static func job(setup: Dictionary, search: bool = false) -> Job:
	if not setup.has("planet") or data().is_empty():
		return null
	var J := Job.new(setup)
	var e: Dictionary = {} if search else _bakedKinds(J.setup)
	if not e.is_empty():
		J.fill(e)
	return J


static func _tanDeg(deg: float) -> float:
	var a: float = deg * SimMathx.PI / 180.0
	return SimDetMath.sin(a) / SimDetMath.cos(a)


class Job extends RefCounted:
	var setup: Dictionary = {}
	var done: bool = false
	var reads: int = 0             # ground reads so far
	var refused: int = 0           # lines that would have been taken, turned down for a place or a lake (for the tools)
	var _load = null               # the planet's own load (SimPlanetLoad), until it is made
	var _nc: int = 4800
	var _cols: int = 0
	var _gen: int = 1
	var P: WorldPlanet.Planet = null
	var _r: float = 0.0            # the planet's radius, units
	var _rng: SimRng = null
	var _deep: Array = [0.0, 0.0]   # the trench's depth at the throw's speed and at half of it (0: no stayDown, the plain height test)
	var _i: int = 0
	var _pt: Dictionary = {}       # the point being tried, one bearing a piece: {q, turn, k, list, b, best}; {} between points
	var found: Dictionary = {}     # kind -> Array of spots {t, phi, sea, one, two, town}
	var _exact: bool = false       # the second pass reads the ground as the match will
	var _todo: Array = []          # [kind, spot]: the first pass's spots, in the order the second tries them
	var _v: int = 0
	var _queued: bool = false
	var _got: Dictionary = {}      # kind -> the spots that passed
	var _recs = null               # the big rivers' records, when the planet has them
	var _wet = null                # points beside the big rivers, tried after the drawn ones: [{q, phi}], the line across the water
	var _w: int = 0

	func _init(s: Dictionary) -> void:
		setup = s.duplicate(true)
		setup.erase("arena")
		_gen = SimPlanetLoad.genOf(setup)
		_nc = WorldPlanetSize.colsOf(setup)
		_rng = SimRng.new(int(setup.planet) * 7919 + 101)
		_load = SimPlanetLoad.beginFor(setup)

	## One piece of the read, about `units` of 20 us; true when done. The planet first (its own load), then points, read cheaply from the planet itself, then the best of them again as the match will read them.
	func step(units: int) -> bool:
		if done:
			return true
		if _load != null:
			if not _load.step(units):
				return false
			_load = null
			return false
		var was: Array = _bind()
		if P == null:
			P = WorldPlanet.make(int(setup.planet))
			_r = P.R
			_cols = SimCore._arenaCols(setup)
			WorldContact.errors()   # loads the leave test's numbers
			if WorldTrench.on() and bool(WorldTrench.data().get("stayDown", false)):
				var f: Dictionary = WorldStarts.data().first
				var full: float = float(f.throwSpeed) / (sqrt(float(f.throwForce)) * WorldTrench.SPEED_REF)
				_deep = [WorldTrench.depth(float(f.throwForce), full, String(f.ground)), WorldTrench.depth(float(f.throwForce), 0.5 * full, String(f.ground))]
		var start: int = reads
		var points: int = int(WorldStarts.data().points)
		while _i < points and reads - start < units:
			if _pt.is_empty():
				_point()
			else:
				_bearing()
			if _pt.is_empty():
				_i += 1
		if _i >= points and _wet == null:
			_wet = _beside()
		while _i >= points and (_w < _wet.size() or not _pt.is_empty()) and reads - start < units:   # beside the rivers: a drawn point seldom lands near one
			if _pt.is_empty():
				_besidePoint(_wet[_w])
				_w += 1
			else:
				_bearing()
		if _i >= points and _w >= _wet.size() and _pt.is_empty():
			if not _queued:
				_queue()
			while _v < _todo.size() and reads - start < units:
				_check()
			if _v >= _todo.size():
				found = _got
				_throwOut()
				done = true
		_unbind(was)
		return done

	## Every global the planet's ground reads by, set to this setup's; returns what was.
	func _bind() -> Array:
		var was: Array = [SimConst.PLANET_NC, WorldDials.use(setup), WorldClimate.curGen]
		SimConst.setPlanet(_nc)
		WorldClimate.useGen(_gen)
		return was

	func _unbind(was: Array) -> void:
		WorldClimate.useGen(was[2])
		WorldDials.restore(was[1])
		SimConst.setPlanet(was[0])

	## The ground at a point: the planet's own surface; in the second pass, on a field world, what the match reads (the field's grid: sim/core/field.gd), which differs from it by several body heights in places.
	func _h(q: Array) -> float:
		reads += 1
		if _exact and P.gen >= 3:
			var F: WorldField.Field = WorldField.of(P)
			WorldField.sample(F, q[0], q[1], q[2])
			return F.oh
		WorldPlanet.surfAt(P, q[0], q[1], q[2])
		return P.outH

	## A ground the card's rock can't be seen on (starts.json seen): under water, under ice (sheet or floes), or above the line the ground is drawn snowed from. A town's ground is kept off by the places' own rule.
	func _hidden(q: Array) -> bool:
		var h: float = _h(q)
		var ice: bool = false
		if _exact and P.gen >= 3:
			var F: WorldField.Field = WorldField.of(P)   # _h has just sampled it
			ice = F.ob == WorldPlanet.BIO_ICE_SHEET or F.ob == WorldPlanet.BIO_SEA_ICE or F.ofine == WorldClimate.F_ICE_SHEET or F.ofine == WorldClimate.F_SEA_ICE
		else:
			ice = P.outB == WorldPlanet.BIO_ICE_SHEET or P.outB == WorldPlanet.BIO_SEA_ICE
		return ice or h < 0.0 or h > float(WorldStarts.data().seen.snowAbove)

	## Can the rock be seen from where the fight starts: none of the line between the two hidden, and at most `share` of the ground round the stand (nearBH each way) and of the wider view (wideBH), on the line and depthBH
	## to each side of it.
	func _seen(ring: Dictionary, half: float) -> bool:
		var S_: Dictionary = WorldStarts.data().seen
		var nrm: Array = WorldPlanet._unit(WorldPlanet._cross(ring.u, ring.v))
		var off: float = float(S_.depthBH) * BH / P.R
		var step_: float = float(S_.stepBH) * BH
		for band in [float(S_.nearBH) * BH, float(S_.wideBH) * BH]:
			var n: int = 0
			var bad: int = 0
			var u: float = -band
			while u <= band + 1.0:
				var q: Array = _on(ring, u)
				for d in [0.0, -off, off]:
					n += 1
					if _hidden(q if d == 0.0 else WorldPlanet._unit([q[0] + nrm[0] * d, q[1] + nrm[1] * d, q[2] + nrm[2] * d])):
						bad += 1
						if d == 0.0 and absf(u) <= half + 1.0:
							return false
				u += step_
			if float(bad) > float(S_.share) * float(n):
				return false
		return true

	func _kind(q: Array) -> String:
		var col := WorldBones.Column.new()
		reads += 3
		if not WorldBones.read(P, q[0], q[1], q[2], col) or col.surf < 0.0:
			return ""
		var pv: Dictionary = WorldBones.data().provinces
		var st: PackedFloat64Array = WorldLand.strengthAt(P, q[0], q[1], q[2])
		if WorldLand.plateB() and WorldPlateB.volcAt(P, q[0], q[1], q[2]) > WorldPlateB.K.volcanic:
			return LAVA
		if st[1] > float(pv.riftFrom):
			return RIFT
		if st[0] > float(pv.rangeFrom):
			return FOLDED
		if col.rock == WorldBones.LIMESTONE:
			return SEA_BED
		if col.surf > float(pv.highAbove):
			return OLD_HIGH
		return BEDS

	## The point `units` along the ring from its touch-down: the arena's own columns, so the ground read here is the ground the match stands on.
	func _on(ring: Dictionary, units: float) -> Array:
		return WorldRingPick.ringPoint(ring, units / (float(ring.st) * P.R))

	## The ground from `from` onward, `len_` units the way `way` (+1 the columns' way, -1 back): dry, climbing no step more than `up` (a rise over run), falling none more than `down`, the slope never
	## turning down by more than `crest` from one step to the next. 0 for down or crest: no limit.
	func _run(ring: Dictionary, from: float, way: float, len_: float, up: float, down: float, crest: float) -> bool:
		var step_: float = float(WorldStarts.data().stepBH) * BH
		var h0: float = _h(_on(ring, from))
		var last: float = 0.0
		var has: bool = false
		var d: float = 0.0
		while d < len_ - 1.0:
			d += step_
			var h1: float = _h(_on(ring, from + way * d))
			if h1 < 0.0:
				return false
			var m: float = (h1 - h0) / step_
			if m > up or (down > 0.0 and m < -down):
				return false
			if crest > 0.0 and has and last > m and (last - m) > crest * (1.0 + last * m):   # the angle between the two slopes, without an arctangent
				return false
			last = m
			has = true
			h0 = h1
		return true

	## The first fight's line (rulings section 8), one column (32 units) at a time from `from` the way `way`: how many units it runs before a tier 3 throw would leave the
	## ground (with stayDown: before a hop would get higher than the trench is deep there), before water, or before ground steeper uphill than upDeg; aheadBH's worth when
	## nothing stops it.
	func _line(ring: Dictionary, from: float, way: float) -> float:
		var f: Dictionary = WorldStarts.data().first
		var n: int = int(ceil(float(f.aheadBH) * BH / 32.0))
		var halfAt: int = int(float(f.halfFromBH) * BH / 32.0)
		var up: float = WorldStarts._tanDeg(float(f.upDeg))
		var v0: float = float(f.throwSpeed)
		var tv: float = float(f.boost)
		var dt: float = SimConst.DT
		var H := PackedFloat64Array()
		var col := func(i: int) -> float:
			while H.size() <= i:
				H.append(_h(_on(ring, from + way * 32.0 * float(H.size()))))
			return H[i]
		for i in range(n):
			var h0: float = col.call(i)
			var h1: float = col.call(i + 1)
			if h1 < 0.0 or (i % 6 == 0 and (col.call(i + 6) - h0) / 192.0 > up):
				return 32.0 * float(i)
			var v: float = v0 if i < halfAt else 0.5 * v0
			var deep: float = _deep[0] if i < halfAt else _deep[1]
			if deep <= 0.0:   # Game Design's height test as written
				if i < halfAt:
					if col.call(i + 3) < h0 + 2.1 * (h1 - h0) - 1.8:
						return 32.0 * float(i)
				elif col.call(i + 2) < h0 + 1.4 * (h1 - h0) - 1.8:
					return 32.0 * float(i)
				continue
			var vy: float = (h1 - h0) / 32.0 * v   # WorldContact's own leave test, then the hop walked as it walks it
			var yb: float = h0 + (vy - 1000.0 * dt) * dt
			var xa: float = v * tv * SimDetMath.pow(0.55, dt) * dt
			var ca: int = i + int(xa / 32.0)
			var ga: float = SimMathx.jlerp(col.call(ca), col.call(ca + 1), fposmod(xa, 32.0) / 32.0)
			if yb - ga <= WorldContact.K_CLEAR:
				continue
			var x: float = 32.0 * float(i)
			var y: float = h0
			var vx: float = v * tv
			var drag: float = SimDetMath.pow(WorldContact.K_AIRDRAG, dt)
			for _t in range(WorldContact.STAY_TICKS):
				vy -= 1000.0 * dt * WorldContact.K_GMUL
				vx *= drag
				x += vx * dt
				y += vy * dt
				var c: int = int(x / 32.0)
				var gap: float = y - SimMathx.jlerp(col.call(c), col.call(c + 1), x / 32.0 - float(c))
				if gap <= 0.0:
					break
				if gap > deep:
					return 32.0 * float(i)
		return float(f.aheadBH) * BH

	## A line's clear run each way from the fighters, [ahead of the rival, behind player one] in units, never over `len_`, is cut short at anything the match puts on the ground that is not read here: a place (the
	## match levels the ground for it, and its buildings stop a skid) or a lake (the match cuts its bowl). [] when one lies where the two stand. On a line cut to these the match reads what the call read.
	func _note(out: Array, half: float, u: float) -> bool:   # true: it lies where the two stand
		if absf(u) <= half + 64.0:
			return true
		var side: int = 0 if u > 0.0 else 1
		out[side] = minf(out[side], absf(u) - half - 64.0)
		return false

	## Places (and rivers): no ground is read. A river cuts the line short only on the first fight's kind (riversCut: a throw must not end in one); on any other it only mustn't lie where the two stand.
	func _places(ring: Dictionary, half: float, len_: float, riversCut: bool = true) -> Array:
		var n: int = int(ceil((half + len_) / 32.0)) + 8
		var out: Array = [len_, len_]
		var margin: float = float(WorldTerrain.PLATFORM_BLEND) * 32.0 + 400.0   # the platform's blend, and the lots' own
		for k in range(-n, n + 1, 4):
			if _town(_on(ring, 32.0 * float(k))) < margin and _note(out, half, 32.0 * float(k)):
				return []
		if WorldRivers.enabled():
			var mid: Array = _on(ring, 0.0)
			for r in WorldWaterRec.riversNear(P, ring):
				if not _within(r, mid, half + len_ + 512.0) or absf(WorldPlanet.lateral(P, ring, r.c[0], r.c[1], r.c[2])) >= float(r.r):   # a section off the line cannot be met along it
					continue
				for k in range(-n, n + 1, 4):
					var q: Array = _on(ring, 32.0 * float(k))
					var dot: float = q[0] * r.c[0] + q[1] * r.c[1] + q[2] * r.c[2]
					if not riversCut and r.has("maj"):   # a big river, asked itself: does either stand in its channel or on its banks?
						if absf(32.0 * float(k)) <= half + 64.0 and not WorldWaterRec.majorAt(r, q[0], q[1], q[2]).is_empty():
							return []
					elif WorldPlanet.acosf(clampf(dot, -1.0, 1.0)) * P.R < float(r.r) and _note(out, half, 32.0 * float(k)):
						return []
		return out

	## Far places' buildings: a lot flattens the ground round it, far past its place's edge, and the match lays it where the plan puts the building. The plan is read here (no ground), each building
	## counted whether or not the ground will take it, so a line is refused or cut short of one. Same return as _places.
	func _built(ring: Dictionary, half: float, len_: float) -> Array:
		var out: Array = [len_, len_]
		var end_: float = half + len_
		var at: Array = []
		for k in range(int(ceil(2.0 * end_ / 2000.0)) + 1):
			at.append(_on(ring, minf(-end_ + 2000.0 * float(k), end_)))
		for i in range(P.n):
			var close: float = SimDetMath.cos(minf((float(P.rad[i]) + BUILT_NEAR) / P.R, SimMathx.PI))
			if not at.any(func(q): return q[0] * P.px[i] + q[1] * P.py[i] + q[2] * P.pz[i] > close):
				continue
			var geo: Dictionary = WorldPlan.geometry(P, i, 0.0, true)
			var yaw: float = WorldPlan.freeYaw(P, i, ring)
			reads += geo.b.size() / 4
			for e in geo.b:
				var q: Array = WorldPlan.pointOf(P, i, yaw, float(e.x) - float(geo.xc), float(e.z))
				var u: float = WorldPlanet.atan2f(q[0] * ring.v[0] + q[1] * ring.v[1] + q[2] * ring.v[2], q[0] * ring.u[0] + q[1] * ring.u[1] + q[2] * ring.u[2]) * float(ring.st) * P.R
				var m: float = 0.5 * sqrt(float(e.w) * float(e.w) + float(e.d) * float(e.d)) + LOT_REACH
				if absf(u) - m > end_:
					continue
				var r: Array = _on(ring, u)
				var off: float = WorldPlanet.acosf(clampf(q[0] * r[0] + q[1] * r[1] + q[2] * r[2], -1.0, 1.0)) * P.R
				if off < m and _note(out, half, signf(u) * maxf(absf(u) - m, 0.0)):
					return []
		return out

	## Lakes: the ring plan's own rule (a valley walled both sides), over the line and a wide margin of it.
	func _lakes(ring: Dictionary, half: float, len_: float) -> Array:
		var n: int = int(ceil((half + len_) / 32.0)) + 8
		var out: Array = [len_, len_]
		var m: int = n + LAKE_PAD
		var base := PackedFloat32Array()
		base.resize(2 * m + 1)
		for k in range(-m, m + 1):
			base[k + m] = _h(_on(ring, 32.0 * float(k)))
		var fine := PackedByteArray()
		fine.resize(base.size())
		fine.fill(255)   # no biome refuses one here: a lake the match would not make only shortens a line
		var none := PackedByteArray()
		none.resize(base.size())
		for lk in WorldLakes.plan(base, [], fine, none):
			var wide: int = int(lk[3])
			if WorldRivers.majorOn(P) and _channel(ring, int(lk[0]) - m, wide):   # the match plans its lakes on the ground from before the big rivers were cut
				continue
			for j in range(-LAKE_SHORE, wide + LAKE_SHORE):
				var i: int = posmod(int(lk[0]) + j, base.size())
				if absi(i - m) <= n and (j < 0 or j >= wide or base[i] < float(lk[2])) and _note(out, half, 32.0 * float(i - m)):
					return []
		return out

	## Is a stretch of the line that would hold water wholly inside a big river's banks? Then it is the river's own channel, not a lake. `from` is in columns from the line's middle.
	func _channel(ring: Dictionary, from: int, wide: int) -> bool:
		var mid: Array = _on(ring, 32.0 * (float(from) + 0.5 * float(wide)))
		var near: Array = []
		for r in _riverRecs():
			if _within(r, mid, 16.0 * float(wide) + 128.0):
				near.append(r)
		if near.is_empty():
			return false
		for j in range(0, wide, 2):
			var q: Array = _on(ring, 32.0 * float(from + j))
			var in_: bool = false
			for r2 in near:
				if not WorldWaterRec.majorAt(r2, q[0], q[1], q[2]).is_empty():
					in_ = true
					break
			if not in_:
				return false
		return true


	## The first pass's spots in the order the second tries them: each kind's, those clean both ways first, then one way, then the rest.
	func _queue() -> void:
		_queued = true
		_exact = true
		for k in WorldStarts.KINDS:
			var list: Array = found.get(k, [])
			for s in list:
				if s.two:
					_todo.append([k, s])
			for s in list:
				if s.one and not s.two:
					_todo.append([k, s])
			for s in list:
				if not s.one:
					_todo.append([k, s])

	## One spot again, on the ground the match will read: kept if the two still stand, the line still runs, and no lake is on it. A kind stops at `enough`.
	func _check() -> void:
		var D: Dictionary = WorldStarts.data()
		var k: String = _todo[_v][0]
		var spot: Dictionary = _todo[_v][1]
		_v += 1
		var got: Array = _got.get(k, [])
		if got.size() >= int(D.enough) and not (spot.has("river") and _byRiver(got) < int(D.river.keep)):
			return
		var half: float = 0.5 * SimConst.START_GAP
		var spec: Dictionary = WorldRingPick.throughSpec(spot.t, _cols, spot.phi)
		var ring: Dictionary = WorldRingPick.ringFrom(spec.c, _cols, spec.t)
		if not _stands(ring, _h(spot.t), half) or not _seen(ring, half):
			refused += 1
			return
		var clean: float = float(D.first.aheadBH) * BH
		var least: float = float(D["any"].aheadBH) * BH
		var rA: float = minf(_line(ring, half, 1.0), spot.pa) if k == FOLDED else least
		if rA >= clean and not _meets(ring, half, 1.0):
			rA = least
		var rB: float = minf(_line(ring, -half, -1.0), spot.pb) if rA >= clean else 0.0
		if rB >= clean and not _meets(ring, -half, -1.0):
			rB = least
		var cl: Array = _lakes(ring, half, clean if rA >= clean else least)
		var cb: Array = _built(ring, half, clean if rA >= clean else least)
		if cl.is_empty() or cb.is_empty():
			refused += 1
			return
		cl = [minf(cl[0], cb[0]), minf(cl[1], cb[1])]
		if cl[0] < least or cl[1] < least:
			refused += 1
			return
		spot.reach = minf(rA, cl[0]) if rA >= clean else rA
		spot.one = spot.reach >= clean
		spot.two = spot.one and minf(rB, cl[1]) >= clean
		got.append(spot)
		_got[k] = got

	## Do the two stand: dry, within levelBH of each other, neither slope over standDeg, and the short run each way (any) walkable.
	func _stands(ring: Dictionary, h0: float, half: float) -> bool:
		var D: Dictionary = WorldStarts.data()
		var hm: float = _h(_on(ring, -half))
		var hp: float = _h(_on(ring, half))
		var stand: float = WorldStarts._tanDeg(float(D.standDeg))
		if hm < 0.0 or hp < 0.0 or absf(hp - hm) > float(D.levelBH) * BH or absf(hp - h0) > stand * half or absf(hm - h0) > stand * half:
			return false
		var a: Dictionary = D["any"]
		var upA: float = WorldStarts._tanDeg(float(a.upDeg))
		return _run(ring, half, 1.0, float(a.aheadBH) * BH, upA, 0.0, 0.0) and _run(ring, -half, -1.0, float(a.aheadBH) * BH, upA, 0.0, 0.0)

	## Ground falling faster than the throw descends is never met: the body flies the line and comes down in whatever is past it.
	func _meets(ring: Dictionary, from: float, way: float) -> bool:
		var D: Dictionary = WorldStarts.data()
		var lim: float = WorldStarts._tanDeg(float(D.first.fallDeg))
		var step_: float = float(D.stepBH) * BH
		var h0: float = _h(_on(ring, from))
		var d: float = 10.0 * BH
		while d <= float(D.first.aheadBH) * BH:
			if h0 - _h(_on(ring, from + way * d)) > lim * d:
				return false
			d += step_
		return true

	## A point of the planet, drawn: its kind, and whether that kind still wants spots. The bearings through it follow, one a piece.
	func _point() -> void:
		var D: Dictionary = WorldStarts.data()
		var q: Array = WorldPlanet.unitFromDraws(_rng.next(), _rng.next())
		var turn: float = _rng.next()
		if _hidden(q):
			return
		var k: String = _kind(q)
		if k == "":
			return
		var list: Array = found.get(k, [])
		var wantOne: bool = k == FOLDED and not list.any(func(s): return s.one)
		var wantRiver: bool = WorldRivers.majorOn(P) and _byRiver(list) < int(D.river.keep) and _riverClose(q)
		if list.size() >= int(D.keep) and not wantOne and not wantRiver:
			return
		_pt = {"q": q, "turn": turn, "k": k, "list": list, "b": 0, "best": {}, "wet": wantRiver}

	## One way through the point. Places first (no ground is read), then whether the two stand, then, on the folded range, the first fight's line.
	func _bearing() -> void:
		var D: Dictionary = WorldStarts.data()
		var a: Dictionary = D["any"]
		var q: Array = _pt.q
		var k: String = _pt.k
		var best: Dictionary = _pt.best
		var b: int = _pt.b
		_pt.b = b + 1
		var done_: bool = _pt.b >= int(D.bearings) or _pt.has("phi")
		var half: float = 0.5 * SimConst.START_GAP   # where the match stands the two: astride the touch-down (SimCore.newMatch)
		var clean: float = float(D.first.aheadBH) * BH
		var least: float = float(a.aheadBH) * BH
		var first_: bool = k == FOLDED   # the first fight is on the folded range: only its spots are read the long way
		var phi: float = float(_pt.phi) if _pt.has("phi") else SimMathx.TAU * (float(b) + float(_pt.turn)) / float(int(D.bearings))
		var spec: Dictionary = WorldRingPick.throughSpec(q, _cols, phi)
		var ring: Dictionary = WorldRingPick.ringFrom(spec.c, _cols, spec.t)
		var cl: Array = _places(ring, half, clean if first_ else least, first_)
		if not cl.is_empty() and cl[0] >= least and cl[1] >= least:
			var patch: float = float(D.patchBH) * BH
			if _kind(_on(ring, -patch)) == k and _kind(_on(ring, patch)) == k and not _hidden(_on(ring, -patch)) and not _hidden(_on(ring, patch)) and _stands(ring, _h(q), half):
				var rA: float = minf(_line(ring, half, 1.0), cl[0]) if first_ and cl[0] >= clean else least
				var one: bool = rA >= clean
				var each: bool = bool(D.first.get("twoEach", false))   # ruled 28 December: two players ask any.aheadBH clear beyond each (which every spot that stands has), not the long run beyond both
				var two: bool = each or (one and cl[1] >= clean and _line(ring, -half, -1.0) >= clean)
				var river: float = _river(ring, half) if _pt.wet else -1.0
				if river < 0.0 and _pt.has("off"):   # beside the water with the line running along it
					river = _pt.off
				var wetter: bool = river >= 0.0 and not best.has("river") and (two or not best.get("two", false)) and (one or not best.get("one", false))
				if best.is_empty() or wetter or (two and not best.two) or (one and not best.one) or (not best.one and rA > best.reach):
					best = {"t": q, "phi": phi, "one": one, "two": two, "reach": rA, "pa": cl[0], "pb": cl[1]}
					if river >= 0.0:
						best["river"] = river
					_pt.best = best
				done_ = done_ or (((one if each else two) or not first_) and (not _pt.wet or best.has("river")))   # (with twoEach the long run is still looked for: a bonus, not a bar)
		else:
			refused += 1
		if done_:
			_keep(k, _pt.list, _pt.best)
			_pt = {}

	## The point's best way, kept if the sea allows: with how much sea lies all round, and how far the nearest town is.
	func _keep(k: String, list: Array, best: Dictionary) -> void:
		if best.is_empty():
			return
		var D: Dictionary = WorldStarts.data()
		var q: Array = best.t
		# the sea: at most its share of the line each way, then how much of it lies all round
		var spec2: Dictionary = WorldRingPick.throughSpec(q, _cols, best.phi)
		var ring2: Dictionary = WorldRingPick.ringFrom(spec2.c, _cols, spec2.t)
		var reach: float = float(D.sea.lineBH) * BH
		var wet: int = 0
		for n in range(1, 13):
			wet += 1 if _h(_on(ring2, reach * float(n) / 12.0)) < 0.0 else 0
			wet += 1 if _h(_on(ring2, -reach * float(n) / 12.0)) < 0.0 else 0
		if float(wet) / 24.0 > float(D.sea.share):
			return
		var round_: int = 0
		for dir in range(8):
			var sp: Dictionary = WorldRingPick.throughSpec(q, _cols, SimMathx.TAU * float(dir) / 8.0)
			var rg: Dictionary = WorldRingPick.ringFrom(sp.c, _cols, sp.t)
			for n in range(1, 4):
				round_ += 1 if _h(_on(rg, reach * float(n) / 3.0)) < 0.0 else 0
		best["sea"] = float(round_) / 24.0
		best["town"] = _town(q)
		if list.size() >= int(D.keep) and not (best.has("river") and _byRiver(list) < 2 * int(D.river.keep)):   # full: a spot that runs further ahead takes the place of the one that runs least
			var least: int = -1
			for i in range(list.size()):
				if not list[i].has("river") and (least < 0 or list[i].reach < list[least].reach):
					least = i
			if least < 0 or best.reach <= list[least].reach:
				return
			list.remove_at(least)
		list.append(best)
		found[k] = list

	## Could a river record be met within `reach` units of the point `mid`? A cheap first test: the straight distance.
	func _within(r: Dictionary, mid: Array, reach: float) -> bool:
		var dx: float = mid[0] - r.c[0]
		var dy: float = mid[1] - r.c[1]
		var dz: float = mid[2] - r.c[2]
		var most: float = (reach + float(r.r)) / P.R
		return dx * dx + dy * dy + dz * dz <= most * most


	## How many of `list` have a big river along their line.
	func _byRiver(list: Array) -> int:
		var n: int = 0
		for s in list:
			if s.has("river"):
				n += 1
		return n


	func _riverRecs() -> Array:
		if _recs == null:
			_recs = WorldWaterRec.majorRecords(P)
		return _recs


	## Points beside the big rivers, every few sections, on both sides, each with two lines: far enough off that neither fighter stands on the bank, the line pointing across the water. None without big rivers.
	func _beside() -> Array:
		var out: Array = []
		if not WorldRivers.majorOn(P):
			return out
		for r in WorldRivers.majorsOf(P):
			var n: int = r.level.size()
			for i in range(4, n - 4, 5):
				if r.level[i] <= 0.0:
					continue
				var a: Array = [r.xyz[3 * i], r.xyz[3 * i + 1], r.xyz[3 * i + 2]]
				var nrm: Array = WorldPlanet._unit(WorldPlanet._cross(a, [r.xyz[3 * i + 3] - a[0], r.xyz[3 * i + 4] - a[1], r.xyz[3 * i + 5] - a[2]]))
				var far: float = (0.5 * float(r.w[i]) + float(r.bank[i]) + WorldWaterRec.CREST + 0.5 * SimConst.START_GAP + 2.0 * BH) / P.R
				for side in [1.0, -1.0]:
					var q: Array = WorldPlanet._unit([a[0] + nrm[0] * side * far, a[1] + nrm[1] * side * far, a[2] + nrm[2] * side * far])
					var f: Array = WorldRingPick._perp(q, [0.0, 1.0, 0.0] if absf(q[1]) < 0.9 else [1.0, 0.0, 0.0])   # WorldRingPick.throughSpec's own axes
					var g: Array = WorldPlanet._cross(q, f)
					var x: float = -side * (nrm[0] * f[0] + nrm[1] * f[1] + nrm[2] * f[2])
					var y: float = -side * (nrm[0] * g[0] + nrm[1] * g[1] + nrm[2] * g[2])
					for turn in [0.0, 0.5 * SimMathx.PI]:   # across the water, and along it: across a valley the match may fill it as a lake
						out.append({"q": q, "phi": WorldPlanet.atan2f(y, x) + turn, "off": far * P.R - 0.5 * float(r.w[i])})
		return out


	func _besidePoint(c: Dictionary) -> void:
		var q: Array = c.q
		if _hidden(q):
			return
		var k: String = _kind(q)
		if k == "" or _byRiver(found.get(k, [])) >= 2 * int(WorldStarts.data().river.keep):   # twice the room: the second look refuses many
			return
		_pt = {"q": q, "turn": 0.0, "k": k, "list": found.get(k, []), "b": 0, "best": {}, "wet": true, "phi": c.phi, "off": c.off}


	## Is a point near enough a big river for a line through it to meet one?
	func _riverClose(q: Array) -> bool:
		var reach: float = (float(WorldStarts.data().river.nearBH) * BH + 0.5 * SimConst.START_GAP) / P.R
		for r in _riverRecs():
			var dx: float = q[0] - r.c[0]
			var dy: float = q[1] - r.c[1]
			var dz: float = q[2] - r.c[2]
			if r.lb > 0.0 and dx * dx + dy * dy + dz * dz < reach * reach:
				return true
		return false


	## Units along the line, either way from its middle, to the nearest water of a big river within river.nearBH of the two, or -1. No ground is read.
	func _river(ring: Dictionary, half: float) -> float:
		if not WorldRivers.majorOn(P):
			return -1.0
		var near: Array = []
		var mid: Array = _on(ring, 0.0)
		var end_: float = half + float(WorldStarts.data().river.nearBH) * BH
		for r in _riverRecs():
			if r.lb > 0.0 and _within(r, mid, end_ + 128.0) and absf(WorldPlanet.lateral(P, ring, r.c[0], r.c[1], r.c[2])) < float(r.r):
				near.append(r)
		if near.is_empty():
			return -1.0
		for k in range(int(end_ / 128.0) + 1):
			for side in [1.0, -1.0]:
				var q: Array = _on(ring, side * 128.0 * float(k))
				for r2 in near:
					var hit: Array = WorldWaterRec.majorAt(r2, q[0], q[1], q[2])
					if not hit.is_empty() and float(hit[0]) < 0.0:
						return 128.0 * float(k)
		return -1.0


	## The nearest built place's edge, units.
	func _town(q: Array) -> float:
		var near: float = 1.0e12
		for i in range(P.n):
			var d: float = q[0] * P.px[i] + q[1] * P.py[i] + q[2] * P.pz[i]
			near = minf(near, WorldPlanet.acosf(clampf(d, -1.0, 1.0)) * P.R - P.rad[i])
		return near

	## The kinds proven so far while the look runs, in the menu's order; kinds() once done. Read only: the menu fills its frames as they come (docs/ui/pick-your-ground.md).
	func kindsSoFar() -> PackedStringArray:
		if done:
			return kinds()
		var out := PackedStringArray()
		for k in WorldStarts.KINDS:
			if _got.has(k):
				out.append(k)
		return out

	## The kinds this planet has a fair start of, in the menu's order.
	func kinds() -> PackedStringArray:
		var out := PackedStringArray()
		for k in WorldStarts.KINDS:
			if found.has(k):
				out.append(k)
		return out

	## starts.json throwOut: a first-fight line that failed its throw goes, and with it every other line's claim to open a first fight here (none of those has been thrown from).
	func _throwOut() -> void:
		var lines: Array = WorldStarts.picks("throwOut").get(WorldPlanetSize.nameOf(setup), {}).get(str(int(setup.planet)), [])
		var list: Array = found.get(FOLDED, [])
		var kept: Array = list.filter(func(s): return not lines.any(func(l): return absf(float(l[0]) - s.t[0]) + absf(float(l[1]) - s.t[1]) + absf(float(l[2]) - s.t[2]) < 1e-9))
		if kept.size() == list.size():
			return
		for s in kept:
			s.one = false
			s.two = false
		if kept.is_empty():
			found.erase(FOLDED)
		else:
			found[FOLDED] = kept

	## The spots start() reads, with each one's arena worked out: the file's "kinds".
	func spotsToBake() -> Dictionary:
		var out: Dictionary = {}
		if not done or found.is_empty():
			return out
		var was: Array = _bind()
		for k in kinds():
			var list: Array = []
			for s in found[k]:
				list.append({"at": s.t, "one": s.one, "two": s.two, "town": s.town, "sea": s.sea, "arena": WorldRingPick.arenaOf(WorldRingPick.throughSpec(s.t, _cols, s.phi))})
				if s.has("river"):
					list[-1]["river"] = s.river
			out[k] = list
		_unbind(was)
		return out

	## Takes the file's entry in place of the search: done, with every kind found.
	func fill(e: Dictionary) -> void:
		_load = null
		_r = float(e.r)
		for k in e.kinds:
			var list: Array = []
			for s in e.kinds[k]:
				var a: Dictionary = s.arena
				list.append({"t": s.at, "one": s.one == true, "two": s.two == true, "town": float(s.town), "sea": float(s.sea),
					"arena": {"cols": int(a.cols), "c": [str(a.c[0]), str(a.c[1]), str(a.c[2])], "t": [str(a.t[0]), str(a.t[1]), str(a.t[2])]}})
				if s.has("river"):
					list[-1]["river"] = float(s.river)
			found[String(k)] = list
		done = true

	## The start of match `n` (0 the first) on a kind of ground, or "surprise" (the deal) or "anywhere": {"kind", "arena"}, {} when the planet has none. opts: first, two, mode.
	func start(kind: String, n: int = 0, opts: Dictionary = {}) -> Dictionary:
		if not done or found.is_empty():
			return {}
		var used: Array = []   # the starts of the matches before this one: a new start keeps away from the last few
		var out: Dictionary = {}
		var deals: Dictionary = {}   # the deal's own scenes on this planet, where the baked file serves this setup (a searched job answers the same)
		if (kind == "surprise" or WorldStarts._dealHand) and WorldPlanetSize.colsOf(setup) >= SimConst.PLANET_NC_MEDIUM and not WorldStarts._bakedKinds(setup).is_empty():   # (the deal's scenes are medium's ground)
			deals = WorldStarts.picks("dealSpot" if WorldPlanetSize.colsOf(setup) == SimConst.PLANET_NC_MEDIUM else "dealSpotBig").get(str(int(setup.planet)), {})
		if kind == "surprise" and WorldStarts.manyOn(setup):
			return _many(n, opts, deals)
		for m in range(n + 1):
			var k: String = kind
			if kind == "surprise":
				k = _card(m)
			elif kind == "anywhere":
				var all: PackedStringArray = kinds()
				k = all[int(SimRng.new(int(setup.planet) * 31 + 977 * m + 5).next() * float(all.size())) % all.size()]
			if not found.has(k):
				return {}
			var spot: Dictionary = _spot(k, m, used, opts)
			if spot.is_empty():
				return {}
			if deals.has(k):
				spot = _kept(deals[k])
			used.append(spot.t)
			var arena: Dictionary = _arenaAt(spot)
			out = {"kind": k, "arena": arena}
		return out

	## starts.json dealSpot: the scene the deal gives this card on this planet.
	func _kept(kept: Dictionary) -> Dictionary:
		var a: Dictionary = kept.arena
		return {"t": kept.at, "arena": {"cols": int(a.cols), "c": [str(a.c[0]), str(a.c[1]), str(a.c[2])], "t": [str(a.t[0]), str(a.t[1]), str(a.t[2])]}}

	func _arenaAt(spot: Dictionary) -> Dictionary:
		if spot.has("arena"):   # from the file
			return spot.arena.duplicate(true)
		var was: Array = _bind()
		var spec: Dictionary = WorldRingPick.throughSpec(spot.t, _cols, spot.phi)
		var arena: Dictionary = WorldRingPick.arenaOf(spec)
		_unbind(was)
		return arena

	## The many-starts deal's match `n`: the cards in turn. A ground card gives the next of the ground deal's kinds, as that deal gives it; "edge" a spot at the edge
	## of a town; "high" such a spot with a start height. The sea has no places yet, so its card sits out. The answer adds "card", and "startHeight" in the air.
	func _many(n: int, opts: Dictionary, deals: Dictionary) -> Dictionary:
		var M: Dictionary = WorldStarts.data().many
		var edge: Array = _edgeSpots(float(M.edgeBH))
		var have: Array = []
		for c in M.cards:
			var name_: String = String(c)
			if name_ == "ground" or (not edge.is_empty() and (name_ == "edge" or name_ == "high")):
				have.append(name_)
		var hand: Array = _manyHand(have, n)
		var used: Array = []
		var out: Dictionary = {}
		var g: int = 0
		for m in range(n + 1):
			var card: String = String(hand[m])
			var k: String = ""
			var spot: Dictionary = {}
			if card == "ground":
				k = _card(g)
				g += 1
				if not found.has(k):
					return {}
				spot = _spot(k, m, used, opts)
				if spot.is_empty():
					return {}
				if deals.has(k):
					spot = _kept(deals[k])
			else:
				spot = _pick(edge, m, used)
				k = String(spot.kind)
			used.append(spot.t)
			out = {"kind": k, "card": card, "spot": spot}
		out["arena"] = _arenaAt(out.spot)
		out.erase("spot")
		if String(out.card) == "high":
			var small: bool = WorldPlanetSize.colsOf(setup) < SimConst.PLANET_NC_MEDIUM
			out["startHeight"] = float(M.highSmallBH if small else M.highBH)
		return out

	## The edge of a town: the spots already proven, of any kind of ground, whose nearest house is town.nearBH to `edgeBH` off; the kinds the deal plays first. A planet
	## with none gives its nearest town spot inside town.farBH; with none of those, the edge and high cards sit out.
	func _edgeSpots(edgeBH: float) -> Array:
		var D: Dictionary = WorldStarts.data()
		var skip: Array = _skipped()
		var fit: Array = []
		var nearest: Dictionary = {}
		for round_ in range(2):
			for k in KINDS:
				if not found.has(k) or skip.has(k) != (round_ == 1):
					continue
				for s in found[k]:
					if s.town < float(D.town.nearBH) * BH or s.town > float(D.town.farBH) * BH:
						continue
					var e: Dictionary = s.duplicate()
					e["kind"] = k
					if s.town <= edgeBH * BH:
						fit.append(e)
					elif nearest.is_empty() or s.town < nearest.town:
						nearest = e
			if not fit.is_empty():
				return fit
		return [] if nearest.is_empty() else [nearest]

	## Each deal is the cards the planet can serve, shuffled the same way on every planet (so a new planet each match repeats no card either), no card twice running;
	## the first deal opens on the ground (the first fight of a duel starts on the baked ground answer).
	func _manyHand(have: Array, n: int) -> Array:
		var hand: Array = []
		var d: int = 0
		while hand.size() <= n:
			var r := SimRng.new(269 + d * 31 + 7)
			var order: Array = []
			for tries in range(64):
				order = have.duplicate()
				for i in range(order.size() - 1, 0, -1):
					var j: int = int(r.next() * float(i + 1)) % (i + 1)
					var swap: String = order[i]
					order[i] = order[j]
					order[j] = swap
				var good: bool = d > 0 or order[0] == "ground"
				var last: String = "" if hand.is_empty() else String(hand[-1])
				for c in order:
					if String(c) == last:
						good = false
					last = c
				if good:
					break
			hand.append_array(order)
			d += 1
		return hand

	## The kinds with no passing place on this planet at this size (starts.json dealSkip, dealSkipBig): the ground deal leaves them out.
	func _skipped() -> Array:
		var cols_: int = WorldPlanetSize.colsOf(setup)
		return [] if cols_ < SimConst.PLANET_NC_MEDIUM else WorldStarts.picks("dealSkip" if cols_ == SimConst.PLANET_NC_MEDIUM else "dealSkipBig").get(str(int(setup.planet)), [])

	## Which kind the deal gives match `m`: five cards a deal, shuffled by the planet's seed; a card with nothing on this planet passes its turn to the next.
	func _card(m: int) -> String:
		var skip: Array = _skipped()
		var hand: Array = []
		var last: String = ""
		var d: int = 0
		while hand.size() <= m:
			var order: Array = [0, 1, 2, 3, 4]
			var r := SimRng.new(int(setup.planet) * 131 + d * 17 + 3)
			for i in range(4, 0, -1):
				var j: int = int(r.next() * float(i + 1)) % (i + 1)
				var t: int = order[i]
				order[i] = order[j]
				order[j] = t
			var cards: Array = []
			for c in order:
				var names: Array = WorldStarts.CARDS[c]
				for at in range(names.size()):
					var name_: String = names[(d + at) % names.size()]
					if found.has(name_) and not skip.has(name_):
						cards.append(name_)
						break
			if cards.size() > 1 and cards[0] == last:
				var t2: String = cards[0]
				cards[0] = cards[1]
				cards[1] = t2
			hand.append_array(cards)
			last = cards[-1]
			d += 1
		return hand[m]

	## The spot of kind `k` for match `m`: of the next three that fit the options and are far enough from the last starts, the one with the least sea round it.
	func _spot(k: String, m: int, used: Array, opts: Dictionary) -> Dictionary:
		var D: Dictionary = WorldStarts.data()
		var fit: Array = []
		for s in found[k]:
			if bool(opts.get("first", false)) and not (s.two if bool(opts.get("two", false)) else s.one):
				continue
			fit.append(s)
		if fit.is_empty():
			return {}
		if WorldRivers.enabled() and SimRng.new(int(setup.planet) * 53 + 977 * m + 11).next() < float(D.river.share):   # a share of matches open by a river, where the planet has such a spot
			var wet: Array = fit.filter(func(s): return s.has("river"))
			if not wet.is_empty():
				fit = wet
		if String(opts.get("mode", "duel")) == "pile-on":   # a town in reach: the nearest one still clear of it
			var clear: Array = fit.filter(func(s): return s.town >= float(D.town.nearBH) * BH)
			if not clear.is_empty():
				var near: Dictionary = clear[0]
				for s in clear:
					if s.town < near.town:
						near = s
				return near
		elif String(opts.get("mode", "duel")) == "duel":   # a town is wanted, if a spot that fits has one at the right distance
			var there: Array = fit.filter(func(s): return s.town >= float(D.town.nearBH) * BH and s.town <= float(D.town.farBH) * BH)
			if not there.is_empty():
				fit = there
		return _pick(fit, m, used)

	## Of the next three of `fit` far enough from the last starts, the one with the least sea round it.
	func _pick(fit: Array, m: int, used: Array) -> Dictionary:
		var D: Dictionary = WorldStarts.data()
		var apart: float = float(D.repeat.bh) * BH
		var from: int = maxi(0, used.size() - int(D.repeat.n))
		var cand: Array = []
		for i in range(fit.size()):
			var s: Dictionary = fit[(m + i) % fit.size()]
			var far: bool = true
			for u in range(from, used.size()):
				var dt: float = s.t[0] * used[u][0] + s.t[1] * used[u][1] + s.t[2] * used[u][2]
				if WorldPlanet.acosf(clampf(dt, -1.0, 1.0)) * _r < apart:
					far = false
			if far:
				cand.append(s)
				if cand.size() == 3:
					break
		if cand.is_empty():
			cand = [fit[m % fit.size()]]
		var best: Dictionary = cand[0]
		for s in cand:
			if s.sea < best.sea:
				best = s
		return best
