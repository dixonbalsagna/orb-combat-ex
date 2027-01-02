extends "res://sim/world/tools/check_base.gd"
## Holes at a lake's edge fill (World, 28 December; the alpha list's line of that name). On the new planets 4, 5, 7 and 9 at big it looks for lake shores on the match's own line (nothing is a fixed place), digs what a
## fight digs there (light and heavy blows, a finisher, a slide's trench out of the lake and one into it), runs the clock and reads the ground and the water. Each run digs every hole twice: with holes fill on and with
## it off. Ends on "LAKEEDGECHECK: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/lake_edge_check.gd [-- --negative-control] [--planets=4,5,7,9]
## --negative-control digs the "fill on" holes with the fill off and does nothing else: the rows "ends at its level" must fail.
## The new planets are switched on for this process (deep sea, ranges, craters that only cut, a held floor's flatten), whatever the files say; the files are not touched.
##
## A hole HAS A WAY IN when ground it newly dug (lowered more than DUG, dry before, now under the lake's level by more than SLACK) is joined to water that was the lake's before the dig by columns that are all under
## the level by more than SLACK: read from the ground alone, along the match's line, and nothing the fill says. A way round off the line is not seen: a hole with none on the line is counted and held to nothing.
##
## THE BARS (set before any run):
##   1. every planet asked for has at least one lake shore on its line, and at least one hole with a way in;
##      (The ruled level, lake-rim: the lake's, or the hole's own lip where ground round it is lower. A column so held is right; water under the lake with no lip that low is not.)
##   2. with holes fill on, EVERY hole with a way in ends at the lake's level: each of those columns holds water whose surface is within SLACK of the level;
##   3. with holes fill off at least one hole with a way in does not (so row 2 can fail);
##   4. over all the planets, at least one hole's way in runs FAR or more from the waterline (past what the lake's own record can reach; only the fill wets it).

const PLANETS: Array = [4, 5, 7, 9]
const TOUCHES: Array = [3, 1, 2]   # the data's touch-downs: each lays another line, with other lakes (world.json fixed.touch, then random.touches)
const SEED: int = 77
const WANT: int = 2                # lake shores a planet
const LIP_SLACK: float = 18.75   # a quarter body height: rim_check's own allowance for water over its rim
# The bar for what a player can see (the EP's ruling of 29 December, set AFTER seeing this check's figures): no column more than a fifth of a body height under the
# level, and at most one in three of a hole's columns dry (one in ten at first; raised on 29 December, also after seeing the figures: a small hole has 4 to 7 columns).
const FILM: float = 15.0        # 0.2 body heights
const DRY_SHARE: float = 1.0 / 3.0
const SLACK: float = 2.0           # a surface is at the lake's level within this (water_body_check's own)
const DUG: float = 6.0             # a column is newly dug when the blow lowered it more than this (water.json flood.minDug)
const BODY: int = 4                # columns of lake at its level behind a shore, or it is no shore
const APART: int = 60              # two shores are at least this many columns apart
const CLEAR: int = 32              # no sea and no other lake's level this many columns round a shore
const WINDOW: int = 200            # columns read either side of a shore (6,400 units: a finisher's crater and its way)
const FAR: float = 256.0           # a way this long is past the lake's own shore cells (two of 128 units)
const CLOCK: float = 60.0          # seconds run on after the dig: every pool has risen
const STEPS: int = 1000            # water steps run after it: with the fill off the old fill windows close within these
const TRENCH_DEPTH: float = 120.0
## A crater: its middle `d` units inland of the last wet column (under 0: in the lake), its energy, and whether it is a special blow. A trench: from column `a` to column `b` counted inland from that column.
const BLOWS: Array = [["a light blow", 3.0, false], ["a heavy blow", 30.0, false], ["a finisher", 30.0, true]]
const OFFSETS: Array = [-150.0, 0.0, 150.0, 300.0, 600.0, 900.0]
const TRENCHES: Array = [["a slide out of the lake", -5, 28], ["a slide into the lake", 28, -5]]

var bad: int = 0
var control: bool = false
var why: bool = false   # --why: for each hole that doesn't end at the lake's level, print what its level was worked from (print only)


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


static func _x(i: int) -> float:
	return float(posmod(i, SimConst.NC)) * SimConst.COL


static func _match(planet: int, touch: int, fill: bool) -> SimState:
	WorldFill.setFlood(fill)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, SEED, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": planet, "touch": touch, "planetGen": 3, "planetSize": "big"})
	for t in range(3):
		SimCore.step(S)
	S.out.fx.clear()
	S.out.feed.clear()
	return S


## The level of the lake whose water stands at column i (its surface within SLACK of it), or DRY.
static func _lake(S: SimState, i: int) -> float:
	var d: float = WorldWater.depthOf(S, i)
	if d <= 1.0:
		return WorldStore.DRY
	var x: float = _x(i)
	var g: float = WorldTerrain.groundY(S, x)
	SimField.pointAt(S, x)
	var qx: float = SimField.ox
	var qy: float = SimField.oy
	var qz: float = SimField.oz
	var F = WorldField.of(WorldPlanet.make(int(S.planetRing.seed)))
	for rec in WorldWaterRec.near(S, qx, qy, qz):
		if str(rec.k) != "lake":
			continue
		if absf(g + d - float(rec.level)) <= SLACK and WorldWaterRec.lakeDepth(F, rec, qx, qy, qz, g) > 1.0:
			return float(rec.level)
	return WorldStore.DRY


## The level of water at column i that is not the lake at level L: another lake's, or the sea's (0); DRY for none.
static func _other(S: SimState, lv: float, i: int, L: float) -> float:
	if lv > WorldStore.DRY * 0.5:
		return WorldStore.DRY if absf(lv - L) <= SLACK else lv
	if WorldWater.depthOf(S, i) > 1.0 and WorldTerrain.groundY(S, _x(i)) < WorldWater.SHORE_WET:
		return WorldWater.SEA_LEVEL
	return WorldStore.DRY


## Up to `want` lake shores on the line: {"e": the last wet column, "w": the way inland (1 or -1), "L": the lake's level}.
static func _shores(S: SimState, want: int) -> Array:
	var NC: int = SimConst.NC
	var lv := PackedFloat64Array()
	lv.resize(NC)
	var wet: int = 0
	for i in range(NC):
		lv[i] = _lake(S, i)
		if lv[i] > WorldStore.DRY * 0.5:
			wet += 1
	var out: Array = []
	var shut: int = 0
	for i in range(NC):
		if out.size() >= want:
			break
		var L: float = lv[i]
		if L <= WorldStore.DRY * 0.5:
			continue
		for w in [1, -1]:
			var n: int = posmod(i + int(w), NC)
			if WorldWater.depthOf(S, n) > 1.0 or WorldTerrain.groundY(S, _x(n)) < L - SLACK:   # the waterline: the next column is dry ground at the level or over it
				continue
			var body: bool = true
			for k in range(1, BODY):
				body = body and absf(lv[posmod(i - int(w) * k, NC)] - L) <= SLACK
			if not body or out.any(func(s): return absi(WorldWater.colDelta(int(s.e), i)) < APART):
				continue
			var clear: bool = true
			for k in range(-CLEAR, CLEAR + 1):
				var j: int = posmod(i + k, NC)
				clear = clear and _other(S, lv[j], j, L) <= WorldStore.DRY * 0.5
			if not clear:
				shut += 1
				continue
			out.append({"e": i, "w": int(w), "L": L})
			break
	print("      %d columns of lake water on this line; %d shores taken, %d passed over for a sea or another lake within %d columns" % [wet, out.size(), shut, CLEAR])
	return out


## What stands round a shore before any dig, by index m: column e + w * (m - WINDOW), so m over WINDOW is inland.
func _before(S: SimState, sh: Dictionary) -> Dictionary:
	var n: int = 2 * WINDOW + 1
	var g := PackedFloat64Array()
	var wet := PackedByteArray()
	var lake := PackedByteArray()
	var other := PackedFloat64Array()
	g.resize(n)
	wet.resize(n)
	lake.resize(n)
	other.resize(n)
	for m in range(n):
		var i: int = posmod(int(sh.e) + int(sh.w) * (m - WINDOW), SimConst.NC)
		var lv: float = _lake(S, i)
		g[m] = WorldTerrain.groundY(S, _x(i))
		wet[m] = 1 if WorldWater.depthOf(S, i) > 1.0 else 0
		lake[m] = 1 if (lv > WorldStore.DRY * 0.5 and absf(lv - float(sh.L)) <= SLACK) else 0
		other[m] = _other(S, lv, i, float(sh.L))
	return {"g": g, "wet": wet, "lake": lake, "other": other}


static func _holes() -> Array:
	var out: Array = []
	for d in OFFSETS:
		for b in BLOWS:
			out.append({"name": "%s %d inland" % [b[0], int(d)], "trench": false, "d": d, "E": b[1], "special": b[2]})
	for t in TRENCHES:
		out.append({"name": t[0], "trench": true, "a": t[1], "b": t[2]})
	return out


## Digs one hole of the list at a shore, as a fight does. Whether the ground took it.
static func _dig(S: SimState, sh: Dictionary, h: Dictionary) -> bool:
	var e: int = sh.e
	var w: int = sh.w
	if not h.trench:
		var x: float = SimWrap.wrap(_x(e) + float(w) * float(h.d))
		var c = WorldCrater.dig(S, x, float(h.E), S.fighters[0], "impact", 0.0, 1.0, bool(h.special))
		return c != null
	var had: int = int(S.storeN)
	var a: int = h.a
	var b: int = h.b
	var step: int = 4 if b > a else -4
	for p in range(int(ceil(absf(float(b - a)) / 4.0))):   # piece by piece, as a sliding body cuts it
		WorldCrater.carveSegment(S, _x(e + w * (a + step * p)), _x(e + w * (a + step * (p + 1))), TRENCH_DEPTH, false, 0.0, 0.0, 2.5 * SimConst.COL, _x(e + w * a))
	return int(S.storeN) > had


## Reads one dug and settled hole. {"how": "level" | "dry" | "other" | "two" | "noway_wet" | "noway_dry" | "high", "far": the way's length, "worst": [column, ground, surface]}
## The lowest surface round the lips of the holes this dig made (the records from `had` on), 64 ways round each end and three places along a trench, none inside the trench
## itself. INF when it made none. The ruled rule holds a hole at its rim where that is lower than the lake (lake-rim).
static func _lip(S: SimState, had: int) -> float:
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var low: float = INF
	for k in range(had, int(S.storeN)):
		var kind: int = int(S.store[k * WorldStore.STRIDE])
		if kind != WorldStore.KIND_CRATER and kind != WorldStore.KIND_TRENCH:
			continue
		var v: Array = WorldStore._shape(S, k)
		var a: Array = v[0]
		var b: Array = v[1]
		var rad: float = v[2]
		for along in ([0.0] if kind == WorldStore.KIND_CRATER else [0.0, 0.25, 0.5, 0.75, 1.0]):
			var c: Array = WorldPlanet._unit([a[0] + (b[0] - a[0]) * along, a[1] + (b[1] - a[1]) * along, a[2] + (b[2] - a[2]) * along])
			var e: Array = WorldGlobe.basis(c)
			for i in range(64):
				var t: float = TAU * float(i) / 64.0
				var cu: float = cos(t) * rad * WorldFill.K_LIP / R   # (WorldGlobe.basis is six numbers in a row: e1, then e2)
				var cv: float = sin(t) * rad * WorldFill.K_LIP / R
				var q: Array = WorldPlanet._unit([c[0] + e[0] * cu + e[3] * cv, c[1] + e[1] * cu + e[4] * cv, c[2] + e[2] * cu + e[5] * cv])
				if kind == WorldStore.KIND_TRENCH and _fromSegment(q, a, b) * R < rad:
					continue
				low = minf(low, WorldFill._surface(WorldFill._at(S, q, 1)))
	return low


## Chord distance (unit sphere) from q to the segment a-b.
static func _fromSegment(q: Array, a: Array, b: Array) -> float:
	var ab: Array = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
	var l2: float = ab[0] * ab[0] + ab[1] * ab[1] + ab[2] * ab[2]
	var u: float = 0.0 if l2 <= 0.0 else clampf(((q[0] - a[0]) * ab[0] + (q[1] - a[1]) * ab[1] + (q[2] - a[2]) * ab[2]) / l2, 0.0, 1.0)
	var dx: float = q[0] - a[0] - ab[0] * u
	var dy: float = q[1] - a[1] - ab[1] * u
	var dz: float = q[2] - a[2] - ab[2] * u
	return sqrt(dx * dx + dy * dy + dz * dz)


func _judge(S: SimState, sh: Dictionary, was: Dictionary, lip: float) -> Dictionary:
	var n: int = 2 * WINDOW + 1
	var L: float = sh.L
	var g := PackedFloat64Array()
	var d := PackedFloat64Array()
	g.resize(n)
	d.resize(n)
	for m in range(n):
		var i: int = posmod(int(sh.e) + int(sh.w) * (m - WINDOW), SimConst.NC)
		g[m] = WorldTerrain.groundY(S, _x(i))
		d[m] = WorldWater.depthOf(S, i)
	var reach := PackedByteArray()   # joined to the lake under its level
	var two := PackedByteArray()     # ... and to some other water under that one's level
	reach.resize(n)
	two.resize(n)
	for way in [1, -1]:
		var lake: bool = false
		var level: float = WorldStore.DRY
		for k in range(n):
			var m: int = k if int(way) == 1 else n - 1 - k
			if g[m] >= L - SLACK:
				lake = false
			elif was.lake[m] == 1:
				lake = true
			if was.other[m] > WorldStore.DRY * 0.5:
				level = was.other[m]
			if level > WorldStore.DRY * 0.5 and g[m] >= level - SLACK:
				level = WorldStore.DRY
			if lake:
				reach[m] = 1
			if level > WorldStore.DRY * 0.5:
				two[m] = 1
	var below: int = 0
	var below_wet: bool = false
	var open_: int = 0
	var open_wet: bool = false
	var wrong: int = 0
	var held: int = 0   # columns right by the lip, not the lake's level
	var joined: bool = false
	var dryFilm: Array = []   # dry columns no deeper under the level than a film
	var far: float = 0.0
	var worst: Array = []
	var off: float = 0.0
	for m in range(n):
		if was.wet[m] == 1 or g[m] > was.g[m] - DUG or g[m] >= L - SLACK:
			continue
		below += 1
		below_wet = below_wet or d[m] > 1.0
		if reach[m] == 0:
			continue
		open_ += 1
		open_wet = open_wet or d[m] > 1.0
		joined = joined or two[m] == 1
		far = maxf(far, float(m - WINDOW) * SimConst.COL)
		var miss: float = L - g[m] if d[m] <= 1.0 else absf(g[m] + d[m] - L)
		if d[m] <= 1.0 or miss > SLACK:
			# held by its own lip: the lip is under the lake, and the column stands at it (or is dry ground over it), never over the lake
			if lip < L - SLACK and ((d[m] > 1.0 and g[m] + d[m] <= L + SLACK and absf(g[m] + d[m] - lip) <= LIP_SLACK) or (d[m] <= 1.0 and g[m] >= lip - LIP_SLACK)):
				held += 1
				continue
			var under: float = L - (g[m] + d[m] if d[m] > 1.0 else g[m])
			if under >= -SLACK and under <= FILM:
				if d[m] <= 1.0:
					dryFilm.append(m)
				continue
			wrong += 1
			if miss > off:
				off = miss
				worst = [posmod(int(sh.e) + int(sh.w) * (m - WINDOW), SimConst.NC), g[m], g[m] + d[m] if d[m] > 1.0 else WorldStore.DRY]
	if float(dryFilm.size()) > DRY_SHARE * float(open_):   # too many of them dry: they count
		wrong += dryFilm.size()
		for m in dryFilm:
			if worst.is_empty() or L - g[m] > off:
				off = L - g[m]
				worst = [posmod(int(sh.e) + int(sh.w) * (m - WINDOW), SimConst.NC), g[m], WorldStore.DRY]
	var how: String = "high"
	if below == 0:
		how = "high"
	elif open_ == 0:
		how = "noway_wet" if below_wet else "noway_dry"
	elif joined:
		how = "two"
	elif wrong == 0:
		how = "level"
	else:
		how = "other" if open_wet else "dry"
	return {"how": how, "far": far, "worst": worst, "wrong": wrong, "open": open_, "held": held, "lip": lip}


## Why one hole stands where it does (print only). Each new record: its kind, the level it was given when made, the level it has now (drained or filled by another), and the lowest surface round its own lip as
## the fill reads it (8 and 32 bearings, fine ground), with whether that low point lies on the lake's side. Then the columns that are off: how many, their surfaces now and where they will end.
func _why(S: SimState, sh: Dictionary, was: Dictionary, had: int, what: String) -> void:
	var L: float = sh.L
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var ent: Dictionary = WorldStore._index(S)
	print("      WHY %s (the lake %.0f)" % [what, L])
	var shown: int = 0
	for k in range(had, int(S.storeN)):
		var o: int = k * WorldStore.STRIDE
		var kind: int = int(S.store[o])
		if kind != WorldStore.KIND_CRATER and kind != WorldStore.KIND_TRENCH:
			continue
		if shown >= 3:
			break
		shown += 1
		var v: Array = WorldStore._shape(S, k)
		var a: Array = v[0]
		var rad: float = v[2]
		var b: Array = WorldGlobe.basis(a)
		var own: Array = WorldFill._at(S, a, 1)
		var lows: Array = []
		for n in [8, 32]:
			var low: float = INF
			var at: Array = []
			for i in range(int(n)):
				var t: float = TAU * float(i) / float(n)
				var cu: float = cos(t) * rad * WorldFill.K_LIP / R   # (WorldGlobe.basis is six numbers in a row: e1, then e2)
				var cv: float = sin(t) * rad * WorldFill.K_LIP / R
				var q: Array = WorldPlanet._unit([a[0] + b[0] * cu + b[3] * cv, a[1] + b[1] * cu + b[4] * cv, a[2] + b[2] * cu + b[5] * cv])
				var f: Array = WorldFill._at(S, q, 1)
				var top: float = WorldFill._surface(f)
				if top < low:
					low = top
					at = f
			lows.append("%.0f (%s)" % [low, "water on it at %.0f" % float(at[1]) if float(at[1]) > WorldStore.DRY * 0.5 else "dry ground"])
		print("      WHY   record %d, %s, radius %.0f, depth %.0f: given %s, now %s; its middle's ground %.0f, water on its middle %s; lowest round its lip at 8 bearings %s, at 32 %s" % [k,
			"crater" if kind == WorldStore.KIND_CRATER else "trench", rad, float(v[3]), _lv(float(S.store[o + WorldStore.O_WATER])), _lv(WorldStore._level(S, ent, k)), float(own[0]), _lv(float(own[1])), lows[0], lows[1]])
	var off: int = 0
	var rising: int = 0
	var lo: float = INF
	var hi: float = -INF
	var bare: int = 0
	for m in range(2 * WINDOW + 1):
		var i: int = posmod(int(sh.e) + int(sh.w) * (m - WINDOW), SimConst.NC)
		var g: float = WorldTerrain.groundY(S, _x(i))
		if was.wet[m] == 1 or g > was.g[m] - DUG or g >= L - SLACK:
			continue
		SimField.pointAt(S, _x(i))
		var now: float = WorldStore.waterNowAt(S, SimField.ox, SimField.oy, SimField.oz)
		var end_: float = WorldStore.waterLevelAt(S, SimField.ox, SimField.oy, SimField.oz)
		var d: float = WorldWater.depthOf(S, i)
		if d > 1.0 and absf(g + d - L) <= SLACK:
			continue
		off += 1
		if d <= 1.0:
			bare += 1
		else:
			lo = minf(lo, g + d)
			hi = maxf(hi, g + d)
		if end_ > WorldStore.DRY * 0.5 and end_ > now + 1.0:
			rising += 1
	print("      WHY   columns off: %d (%d with no water, %d still rising); the others' surfaces %s" % [off, bare, rising, "none" if hi < lo else "%.0f to %.0f" % [lo, hi]])


func _lv(v: float) -> String:
	return "none" if v <= WorldStore.DRY * 0.5 else "%.0f" % v


func _tally() -> Dictionary:
	return {"holes": 0, "refused": 0, "high": 0, "noway_wet": 0, "noway_dry": 0, "two": 0, "open": 0, "level": 0, "dry": 0, "other": 0, "far": 0, "lip": 0, "said": 0}


func _add(into: Dictionary, t: Dictionary) -> void:
	for k in t:
		into[k] += t[k]


func _say(what: String, t: Dictionary) -> void:
	print("      %s: %d holes; with a way in %d (at the lake's level %d, dry %d, another level or part wet %d; %d of them running %d or more); no way on the line: wet %d, dry %d; above the level %d; joined to two waters %d; not dug %d" % [
		what, t.holes, t.open, t.level, t.dry, t.other, t.far, int(FAR), t.noway_wet, t.noway_dry, t.high, t.two, t.refused])


## Every hole at every one of a match's shores, from the same start.
func _dug(S: SimState, shores: Array, fill: bool, label: String, show: bool) -> Dictionary:
	var t: Dictionary = _tally()
	WorldFill.setFlood(fill)
	var snap: NetSnapshot = NetSnapshot.take(S)
	for sh in shores:
		NetSnapshot.restore(S, snap)
		var was: Dictionary = _before(S, sh)
		for h in _holes():
			NetSnapshot.restore(S, snap)
			t.holes += 1
			var had: int = int(S.storeN)
			if not _dig(S, sh, h):
				t.refused += 1
				continue
			S.T += CLOCK
			for k in range(STEPS):
				WorldWater.step(S)
			S.out.fx.clear()
			S.out.feed.clear()
			var r: Dictionary = _judge(S, sh, was, _lip(S, had))
			var how: String = r.how
			if how == "level" or how == "dry" or how == "other":
				t.open += 1
				t[how] += 1
				if float(r.far) >= FAR:
					t.far += 1
				if how == "level" and int(r.held) > 0:
					t.lip += 1
			else:
				t[how] += 1
			if why and fill and (how == "dry" or how == "other" or how == "two"):
				_why(S, sh, was, had, "%s, %s: %s" % [label, h.name, how])
			if show and (how == "dry" or how == "other") and t.said < 6:
				t.said += 1
				print("      %s: %s at column %d (way %d, level %.0f): %s, %d of %d columns off; worst at column %d, ground %.0f, surface %s, lowest lip %s" % [label, h.name, sh.e, sh.w, sh.L,
					how, r.wrong, r.open, r.worst[0], r.worst[1], "none" if float(r.worst[2]) <= WorldStore.DRY * 0.5 else "%.0f" % r.worst[2], "none" if is_inf(float(r.lip)) else "%.0f" % r.lip])
	return t


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	why = OS.get_cmdline_user_args().has("--why")
	var planets: Array = PLANETS
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--planets="):
			planets = Array(str(a).get_slice("=", 1).split(",")).map(func(s): return int(s))
	print("the files say: holes fill %s, deep sea %s, ranges %s, craters only cut %s, big rivers %s; all but the rivers are switched on here" % [
		str(WorldFill.floodOn()), str(WorldDeep.on()), str(WorldRanges.isOn()), str(WorldCraters.globeCutOnly()), str(WorldRivers.enabled())])
	WorldPin.newPlanet()
	ok(WorldDeep.on() and WorldRanges.isOn() and WorldCraters.globeCutOnly() and not planets.is_empty(), "the new planets are on: deep sea, ranges, craters that only cut")
	var all_on: Dictionary = _tally()
	var all_off: Dictionary = _tally()
	for planet in planets:
		print("planet %d, big" % planet)
		var started: int = Time.get_ticks_msec()
		var found: int = 0
		var on: Dictionary = _tally()
		var off: Dictionary = _tally()
		for touch in TOUCHES:
			if found >= WANT:
				break
			var S: SimState = _match(planet, touch, not control)
			if S.frame == null:
				print("      touch %d: no field world, so no lake records" % touch)
				SimCore.dispose(S)
				continue
			print("      touch %d" % touch)
			var shores: Array = _shores(S, WANT - found)
			found += shores.size()
			for sh in shores:
				print("      shore: column %d, land %s of it, lake at %.0f" % [sh.e, "right" if int(sh.w) > 0 else "left", sh.L])
			if shores.is_empty():
				SimCore.dispose(S)
				continue
			_add(on, _dug(S, shores, not control, "planet %d touch %d, fill %s" % [planet, touch, "off (control)" if control else "on"], true))
			SimCore.dispose(S)
			if not control:
				var B: SimState = _match(planet, touch, false)
				_add(off, _dug(B, shores, false, "planet %d touch %d, fill off" % [planet, touch], false))
				SimCore.dispose(B)
		_say("fill off (control)" if control else "fill on", on)
		if not control:
			_say("fill off", off)
		ok(found > 0 and on.open > 0, "planet %d: %d lake shores found on its lines, %d holes with a way in" % [planet, found, on.open])
		ok(on.open > 0 and on.level == on.open, "planet %d: every hole with a way in ends at its level (the lake's, or its own lip's where that is lower): %d of %d (%d by the lip; dry %d, another level or part wet %d)" % [planet, on.level, on.open, on.lip, on.dry, on.other])
		print("      planet %d took %d s" % [planet, (Time.get_ticks_msec() - started) / 1000])
		_add(all_on, on)
		_add(all_off, off)
	print("all planets")
	_say("fill off (control)" if control else "fill on", all_on)
	if not control:
		_say("fill off", all_off)
		ok(all_off.open > 0 and all_off.level < all_off.open, "with holes fill off the row above fails: %d of %d holes with a way in do not end at the level (dry %d)" % [all_off.open - all_off.level, all_off.open, all_off.dry])
	ok(all_on.far > 0, "%d holes' way in runs %d or more from the waterline" % [all_on.far, int(FAR)])
	print("LAKEEDGECHECK: %d check(s) failed%s" % [bad, " (negative control)" if control else ""])
	end_check(0 if bad == 0 else 1)
