extends "res://sim/world/tools/check_base.gd"
## The count before the new rule for a first-fight start (World, 28 December; the Stand-in's page on a good start, .private/ep/standin/good-start.md; the EP's order). Nothing changes in the game: it reads.
## In Orb's state, on the new planets:  node tools/orb-state.mjs .  then, one planet a job,
##   godot --headless --path . --script res://sim/world/tools/good_start_count.gd -- --planets=4 --sizes=big
##
## THE PLACES, each built the way a match gets there (SimCore.newMatch): the plain touch-down, the start the bake would file ("found") and every start on the search's list, each twice: "line" (a duel, at the
## line's own beginning) and "town" (a Pile-On for two that nobody hand-picked, moved by the game to its town).
##
## THE FOUR MUSTS, with the figures fixed on the page before this was run:
##   stand: both dry, within 0.5 bh of the ground, within 2 bh of each other's ground, on less than 45 degrees, nothing built within three body widths (WorldBrunt.clearAt).
##   hollow: A STAND-IN for "nobody hidden and the lens not in the land", which needs Camera's count and is NOT read here: neither stands more than 1 bh below the lower of the two crests within 10 bh.
##   wall: none over 3 bh (sea_wall_count's own reader) on the line from 20 bh before the pair to 20 bh past it.
##   dry: no sea, lake, river or ice from 20 bh before to 20 bh past, and at most starts.json seen.share of the line within seen.nearBH and seen.wideBH under water, ice or snow (on the line only).
## THE WANTS: turns (Encounter's measure, copied from their probe: clean turns of 20 for a rest and of 10 for a brawl; want 1 is 10 and 5, and the same 10 and 20 bh to either side, read at every place); town
## (a Pile-On: a place's edge within 3,100 units of the pair; a duel: 32 to 100 bh off); room (20 bh beyond each, at most 15 degrees up, dry); 60 bh beyond the rival, at most 10 up, no fall over 19, on every kind
## (a duel's bonus) and beyond both (the old strict rule); kind. A TURNING PLACE passes every must with 10 of 20 and 5 of 10 at the spot itself. (The Stand-in's ruling of 09:10, before any run.)
##
## Prints one PLACE line each, a RESULT block a planet and one across the planets run.

const BH := 75.0
const RAYS := 72          # one every 5 degrees round the turning point
const RINGS := 24         # one every body height outward
const RAMP := 0.22        # Rendering's fixed slope: land in front of the line is drawn no higher than this over it
const SIGHT := 0.27       # the lens at its highest sees over this much (Camera)
const TIP := 0.2126       # the lens at its highest looks down 12 degrees ...
const FOOT := 0.5095      # ... and the picture's lower edge 27
const STEP_LINE: float = 16.0      # sea_wall_count's STEP: its reader is used on these samples
const REST: Array = [45, 55, 65, 75, 85, 95, 105, 115, 125, 135]
const BRAWL: Array = [20.0, 30.0, 40.0, 50.0, 57.5]
const SIDES: Array = [10.0, -10.0, 20.0, -20.0]
const TOWN_REACH: float = 3100.0
const MUSTS: Array = ["stand", "hollow", "wall", "dry"]

var half: float = 0.0     # half the picture at the line, in units
var eye: float = 0.0      # the lens's distance from the line, in units
var perUnit: float = 0.0  # pixels for a unit of height at the line, a picture 1200 high
var C := PackedFloat64Array()   # by ring and ray from the line: along it, and toward the camera
var D := PackedFloat64Array()
var seen := PackedByteArray()   # ... whether the picture reaches so far to the side there
var li := PackedInt32Array()    # ... the ring its foot on the line falls in, the way, and how far toward the next
var lw := PackedInt32Array()
var lf := PackedFloat64Array()
var usec: int = 0
var nEnds: int = 0

var SC: GDScript
var bad: bool = false
var turnsSeen: Dictionary = {}     # every clean count read, to show the measure moved


func _tables(wide: float) -> void:
	half = wide * BH * 0.5
	eye = half / (tan(deg_to_rad(15.0)) * 16.0 / 9.0)
	perUnit = 1200.0 / (2.0 * eye * tan(deg_to_rad(15.0)))
	for r in range(RINGS + 1):
		for m in range(RAYS):
			var a: float = deg_to_rad(360.0 / RAYS * m)
			var c: float = 0.0 if m % (RAYS / 2) == RAYS / 4 else r * BH * cos(a)
			var d: float = 0.0 if m % (RAYS / 2) == 0 else r * BH * sin(a)   # (exactly on the line, and exactly across from it)
			C.append(c)
			D.append(d)
			seen.append(1 if d < eye * 0.95 and absf(c) <= half * (eye - d) / eye else 0)
			var q: float = absf(c) / BH
			li.append(mini(int(q), RINGS - 1))
			lw.append(0 if c >= 0.0 else RAYS / 2)
			lf.append(q - float(li[li.size() - 1]))


# the ground round the turning point, by ring and ray: the true ground, and the planet's widest points
func _grid(S: SimState, pv: float, coarse: bool) -> PackedFloat64Array:
	var P = DirSwing._planet(S)
	var fr: Dictionary = DirSwing._frame(S, pv)
	var g := PackedFloat64Array()
	for r in range(RINGS + 1):
		for m in range(RAYS):
			var q: Array = DirSwing._along(fr, 360.0 / RAYS * m, r * BH)
			g.append(maxf(0.0, WorldField.heightBake(P, q[0], q[1], q[2]) if coarse else WorldField.height(P, q[0], q[1], q[2])))
	return g


# What a turn of `deg` makes land in the picture do: [the most one place changes, px; of it up; of it down; places over 2 px of those seen, a share].
# The hold is the Stand-in's road D: land out of the picture takes the end's shape at once, land in it waits, and only what's forced changes: up where the
# line passes over it, down to the lens's sight line where it comes to stand in front.
func _change(g: PackedFloat64Array, deg: float, skip: int = 1, step: int = 1) -> Array:
	var n: int = maxi(1, roundi(absf(deg) / (360.0 / RAYS)))
	var way: int = 1 if deg >= 0.0 else -1
	var worst: Array = [0.0, 0.0, 0.0]
	var over: int = 0
	var places: int = 0
	var foot: float = g[0]
	var ks: Array = range(0, n, step) + [n]
	for r in range(skip, RINGS + 1, skip):
		for j in range(0, RAYS, skip):
			var i0: int = r * RAYS
			var own: float = g[i0 + j]
			var h: float = own
			var up: float = 0.0
			var down: float = 0.0
			var was: bool = false
			var d0: float = 0.0
			var any: bool = false
			var e: int = i0 + posmod(j - way * n, RAYS)   # where it stands at the end
			var last: float = own
			if D[e] > 0.0:
				last = minf(own, _line(g, e, way * n) + RAMP * D[e])
			for k in ks:
				var t: int = i0 + posmod(j - way * k, RAYS)
				var d: float = D[t]
				var line: float = _line(g, t, way * k) if d > 0.0 else 0.0
				if k == 0:
					if d > 0.0:
						h = minf(own, line + RAMP * d)
				elif (d0 > 0.0 and d <= 0.0) or (d0 < 0.0 and d >= 0.0):   # the line passes over it: feet, craters and falls are on the match's own ground
					if was and r * BH <= half:
						up += own - h
					h = own
				var sees: bool = seen[t] == 1 and (d <= 0.0 or (TIP * eye - (h - foot)) <= FOOT * (eye - d))
				if not sees:
					h = last
				elif d > 0.0 and h > line + SIGHT * d:
					if was:
						down += h - (line + SIGHT * d)
					h = line + SIGHT * d
				any = any or sees
				was = sees
				d0 = d
			if any:
				places += 1
				var all: float = (up + down) * perUnit
				if all > 2.0:
					over += 1
				if all > float(worst[0]):
					worst = [all, up * perUnit, down * perUnit]
	return worst + [float(over) / maxi(1, places)]


# the line's own ground at a place's foot, the line turned k rays round
func _line(g: PackedFloat64Array, t: int, k: int) -> float:
	var ray: int = posmod(k + lw[t], RAYS)
	var a: float = g[li[t] * RAYS + ray]
	return a + (g[(li[t] + 1) * RAYS + ray] - a) * lf[t]


func _judge(g: PackedFloat64Array, deg: float) -> Array:
	var t0: int = Time.get_ticks_usec()
	var c: Array = _change(g, deg)
	usec += Time.get_ticks_usec() - t0
	nEnds += 1
	return c


func _arg(name_: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name_ + "="):
			return a.substr(name_.length() + 3)
	return d


func _init() -> void:
	SC = load("res://sim/world/tools/sea_wall_count.gd")
	WorldContact.errors()
	WorldTrench.setOn(true)
	_tables(22.0)
	if not WorldBrunt.roofOn():
		print("  FAIL the Pile-On's move to a town is off (roof.json): run node tools/orb-state.mjs . first")
		bad = true
	if not WorldStarts.enabled() or WorldStarts.setName() != "new-planet" or not (WorldDeep.on() and WorldRanges.isOn() and WorldFill.floodOn()):
		print("  FAIL the starts or the planet change are off (set '%s'): run node tools/orb-state.mjs . first" % WorldStarts.setName())
		bad = true
	if int(SC._madeUp(80.0)) < 1 or int(SC._madeUp(20.0)) != 0:
		print("  FAIL the wall reader's own control: a made-up 80 degree step counts %d, a 20 degree one %d" % [SC._madeUp(80.0), SC._madeUp(20.0)])
		bad = true
	var across: Array = []
	if not bad:
		for size in _arg("sizes", "big").split(",", false):
			for p in _arg("planets", "4,5,7,9").split(",", false):
				var got: Dictionary = _planet(int(p), size)
				if not got.is_empty():
					across.append(got)
	if not across.is_empty():
		_across(across)
	if not bad and turnsSeen.size() < 2:
		print("  FAIL every place read the same clean turns %s: the measure did not move" % str(turnsSeen.keys()))
		bad = true
	print("GOOD START COUNT: %s" % ("1 check(s) failed" if bad else "done"))
	end_check(1 if bad else 0)


func _planet(p: int, size: String) -> Dictionary:
	var t0: int = Time.get_ticks_msec()
	var base: Dictionary = {"planet": p, "planetGen": 3, "planetSize": size}
	var J := WorldStarts.job(base, true)
	var n: int = 0
	while J != null and not J.step(2000) and n < 100000:
		n += 1
	if J == null or not J.done:
		print("  FAIL planet %d %s: the start search did not finish" % [p, size])
		bad = true
		return {}
	var lines: Array = [["touch-down", "-", 0, {}]]   # [what, kind, its number on the list, what the setup gets]
	var E: Dictionary = WorldStarts.bakeEntry(J)
	if E.has("arena"):
		lines.append(["found", str(E.get("kind", WorldStarts.FOLDED)), 0, {"arena": E.arena}])
	var listed: Dictionary = J.spotsToBake()
	for k in listed:
		for i in range(listed[k].size()):
			lines.append(["listed", str(k), i, {"arena": listed[k][i].arena}])
	var rows: Array = []
	for L in lines:
		for town in [false, true]:
			var r: Dictionary = _place(base, L, town)
			if r.is_empty():
				continue
			r["planet"] = p
			r["size"] = size
			rows.append(r)
			print("PLACE " + JSON.stringify(r))
	# (the control: a Pile-On is moved to its town, so some town row stands apart from its own line row)
	var moved: int = 0
	var line: Dictionary = {}
	for r in rows:
		var key: String = "%s|%s|%d" % [r.what, r.kind, int(r.n)]
		if r.at == "line":
			line[key] = float(r.x)
		elif line.has(key) and absf(SimWrap.sdx(line[key], float(r.x))) > BH:
			moved += 1
	print("RESULT planet %d %s: town rows the game moved: %d" % [p, size, moved])
	if moved == 0:
		print("  FAIL planet %d %s: no Pile-On was moved to a town, so the town rows are only the line again" % [p, size])
		bad = true
	_pick(p, size, rows)
	return _sum(p, size, rows, (Time.get_ticks_msec() - t0) / 1000)


## The ruled start for this planet at this size, as a line to put in starts.json's picks (throwPick, throwPickBig): "found" keeps what the bake files, "touch-down" keeps the plain landing spot, else a kind and
## its number on the list. Each place is read twice (the duel's line, the Pile-On's town spot). Ranked: every must at the town spot and on the line; the planet turns for a Pile-On (town spot), then for a duel
## (brawl, then rest); a town in reach; the wider turns; room; 60 clear beyond the rival (a folded range first). A place never beats a plain touch-down that passes its musts and a bar the place fails.
func _pick(p: int, size: String, rows: Array) -> void:
	var by: Dictionary = {}   # "what|kind|n" -> [line row, town row]
	var keys: Array = []
	for r in rows:
		var key: String = "%s|%s|%d" % [r.what, r.kind, int(r.n)]
		if not by.has(key):
			by[key] = [null, null]
			keys.append(key)
		by[key][1 if r.at == "town" else 0] = r
	keys = keys.filter(func(k): return by[k][0] != null and by[k][1] != null)
	var bars: Callable = func(k) -> Array:
		var L: Dictionary = by[k][0]
		var T: Dictionary = by[k][1]
		return [_musts(T), _musts(L), bool(T.turns10) and bool(T.brawl5), bool(L.brawl5), bool(L.turns10), bool(T.town), bool(L.town)]
	var rank: Callable = func(k) -> Array:
		var L: Dictionary = by[k][0]
		var T: Dictionary = by[k][1]
		var out: Array = bars.call(k)
		out.append_array([bool(T.turns), bool(L.turns), bool(T.room), bool(L.room), bool(L.ahead60), bool(L.ahead60) and str(L.kind) == WorldStarts.FOLDED])
		return out.map(func(v): return 1 if v else 0)
	var td: String = "touch-down|-|0"
	var allowed: Array = keys
	if keys.has(td):
		var t: Array = bars.call(td)
		if t[0] and t[1]:
			allowed = []
			for k in keys:
				var mine: Array = bars.call(k)
				var worse: bool = false
				for i in range(mine.size()):
					worse = worse or (t[i] and not mine[i])
				if not worse:
					allowed.append(k)
	var order: Array = []   # found first, then the touch-down, then the list in its own order: among equals nothing changes without a reason
	for what in ["found", "touch-down", "listed"]:
		order.append_array(allowed.filter(func(k): return str(k).begins_with(what + "|")))
	var best: String = ""
	var top: Array = []
	for k in order:
		var v: Array = rank.call(k)
		var better: bool = best == ""
		for i in range(top.size()):
			if v[i] != top[i]:
				better = v[i] > top[i]
				break
		if better:
			best = k
			top = v
	if best == "" or not (top[0] == 1 or top[1] == 1):
		print("PICK planet %d %s: none (no place passes every must)" % [p, size])
		return
	var part: PackedStringArray = best.split("|")
	var what: String = "found" if part[0] == "found" else ('"touch-down"' if part[0] == "touch-down" else '{"kind": "%s", "at": %s}' % [part[1], part[2]])
	print("PICK planet %d %s: %s  (musts town %d line %d; turns town %d, duel brawl %d rest %d; town %d %d; whole %d %d; room %d %d; 60 clear %d)" % ([p, size, what] + top.slice(0, 12)))


func _place(base: Dictionary, L: Array, town: bool) -> Dictionary:
	var add: Dictionary = (L[3] as Dictionary).duplicate(true)
	if add.has("arena"):
		add.arena["cols"] = int(add.arena.cols)
	var su: Dictionary = {"horde": town, "intro": false}.merged(base).merged(add)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 2, {"p1": not town, "p2": not town}, su)   # a Pile-On's seat with nobody on it starts parked away, so both are people there
	if S.frame == null or S.planetGen != 3 or S.hordeOn != town or S.fighters[0].out or S.fighters[1].out:
		print("  FAIL planet %d: %s %s %d did not reach a %s with two players" % [int(base.planet), L[0], L[1], L[2], "Pile-On" if town else "duel"])
		bad = true
		SimCore.dispose(S)
		return {}
	var A = S.fighters[0]
	var B = S.fighters[1]
	var rel: float = SimWrap.sdx(A.x, B.x)
	var mid: float = SimWrap.wrap(A.x + 0.5 * rel)
	var lo: float = minf(0.0, rel) - 20.0 * BH   # from A, along the line
	var hi: float = maxf(0.0, rel) + 20.0 * BH
	var r: Dictionary = {"what": L[0], "kind": L[1], "n": L[2], "at": "town" if town else "line"}

	var stand: bool = absf(_g(S, A.x) - _g(S, B.x)) <= 2.0 * BH
	var hollow: float = 0.0
	for f in [A, B]:
		stand = stand and not _wet(S, f.x) and (f.y - _g(S, f.x)) <= 0.5 * BH and absf(_g(S, SimWrap.wrap(f.x + 32.0)) - _g(S, SimWrap.wrap(f.x - 32.0))) < 64.0 and WorldBrunt.clearAt(S, f.x)
		var left: float = -1.0e30
		var right: float = -1.0e30
		for k in range(1, 21):
			left = maxf(left, _g(S, SimWrap.wrap(f.x - 0.5 * BH * float(k))))
			right = maxf(right, _g(S, SimWrap.wrap(f.x + 0.5 * BH * float(k))))
		hollow = maxf(hollow, (minf(left, right) - _g(S, f.x)) / BH)
	r["stand"] = stand
	r["x"] = snappedf(mid, 1.0)
	r["hollow"] = hollow <= 1.0
	r["hollowBh"] = snappedf(hollow, 0.01)

	var flat := PackedFloat64Array()
	var hs := PackedFloat64Array()
	for i in range(int(ceil((hi - lo) / STEP_LINE)) + 1):
		flat.append(0.0)
		hs.append(_g(S, SimWrap.wrap(A.x + lo + STEP_LINE * float(i))) - 1.0e6)   # (wholly under the "sea": the reader counts walls of floors)
	r["walls"] = int(SC._made(flat, hs, []))
	r["wall"] = r.walls == 0

	var seenD: Dictionary = WorldStarts.data().seen
	var snow: float = float(seenD.snowAbove)
	var dry: bool = true
	var d: float = lo
	while d <= hi:
		var x: float = SimWrap.wrap(A.x + d)
		dry = dry and not _wet(S, x) and not _ice(S, x)
		d += 0.5 * BH
	for band in [float(seenD.nearBH) * BH, float(seenD.wideBH) * BH]:
		var cnt: int = 0
		var hid: int = 0
		var u: float = -band
		while u <= band + 1.0:
			var x: float = SimWrap.wrap(mid + u)
			cnt += 1
			hid += 1 if _wet(S, x) or _ice(S, x) or _g(S, x) > snow else 0
			u += float(seenD.stepBH) * BH
		dry = dry and float(hid) <= float(seenD.share) * float(cnt)
	r["dry"] = dry

	var way: float = 1.0 if rel >= 0.0 else -1.0
	var room20: bool = _room(S, A.x, -way, 20.0, 15.0, 0.0) and _room(S, B.x, way, 20.0, 15.0, 0.0)
	var first: Dictionary = WorldStarts.data().first
	var back: bool = _room(S, A.x, -way, float(first.aheadBH), float(first.upDeg), float(first.fallDeg))
	var ahead: bool = _room(S, B.x, way, float(first.aheadBH), float(first.upDeg), float(first.fallDeg))
	r["room"] = room20
	r["ahead60"] = ahead
	r["both60"] = ahead and back

	var P = DirSwing._planet(S)
	SimField.pointAt(S, mid)
	r["townBh"] = snappedf(WorldPlanet.nearestPlace(P, WorldPlanet._unit([SimField.ox, SimField.oy, SimField.oz])) / BH, 0.1)
	r["town"] = r.townBh * BH <= TOWN_REACH if town else (r.townBh >= 32.0 and r.townBh <= 100.0)

	var c: Array = _counts(S, A.x)
	r["rest"] = c[0]
	r["brawl"] = c[1]
	r["turns10"] = int(c[0]) >= 10
	r["brawl5"] = int(c[1]) >= 5
	var whole: bool = r.turns10 and r.brawl5
	var sides: Array = []
	for off in SIDES:
		var s: Array = _counts(S, SimWrap.wrap(A.x + float(off) * BH))
		sides.append(s)
		whole = whole and int(s[0]) >= 10 and int(s[1]) >= 5
	r["sides"] = sides   # [rest, brawl] at 10, -10, 20 and -20 bh
	r["turns"] = whole
	SimCore.dispose(S)
	return r


## [clean turns of 20 for a rest, of 10 for a brawl] with the turning point at pv: Encounter's _cleanAt, the ground read once for both.
func _counts(S: SimState, pv: float) -> Array:
	var g: PackedFloat64Array = _grid(S, pv, false)
	var out: Array = []
	for degs in [REST, BRAWL]:
		var clean: int = 0
		for deg in degs:
			for way in [1.0, -1.0]:
				clean += 1 if float(_judge(g, way * float(deg))[0]) <= 2.0 else 0
		out.append(clean)
	turnsSeen[out[0]] = true
	return out


func _g(S: SimState, x: float) -> float:
	return WorldTerrain.groundY(S, x)


func _wet(S: SimState, x: float) -> bool:
	return WorldTerrain.seaAt(S, x) or WorldWater.surfaceAt(S, x) > WorldTerrain.groundY(S, x) + 1.0


func _ice(S: SimState, x: float) -> bool:
	var b: int = SimField.biomeAt(S, x)
	var f: int = SimField.fineAt(S, x)
	return b == WorldPlanet.BIO_ICE_SHEET or b == WorldPlanet.BIO_SEA_ICE or f == WorldClimate.F_ICE_SHEET or f == WorldClimate.F_SEA_ICE


## Clear ground for bh body heights from x going `way`: dry, no step steeper uphill than upDeg, and (fallDeg over 0) from 10 bh on never further below the start than that slope falls.
func _room(S: SimState, x: float, way: float, bh: float, upDeg: float, fallDeg: float) -> bool:
	var step: float = float(WorldStarts.data().stepBH) * BH
	var h0: float = _g(S, x)
	var was: float = h0
	var d: float = 0.0
	while d < bh * BH - 1.0:
		d += step
		var at: float = SimWrap.wrap(x + way * d)
		if _wet(S, at):
			return false
		var h: float = _g(S, at)
		if (h - was) / step > WorldStarts._tanDeg(upDeg):
			return false
		if fallDeg > 0.0 and d >= 10.0 * BH and h0 - h > WorldStarts._tanDeg(fallDeg) * d:
			return false
		was = h
	return true


func _musts(r: Dictionary) -> bool:
	return MUSTS.all(func(k): return r[k])


func _sum(p: int, size: String, rows: Array, secs: int) -> Dictionary:
	var out: Dictionary = {"planet": p, "size": size, "gen": 3}
	var none: Array = []   # kinds with no turning place, at either
	var listedKinds: Dictionary = {}
	for r in rows:
		if r.what == "listed":
			listedKinds[r.kind] = bool(listedKinds.get(r.kind, false)) or (_musts(r) and r.turns10 and r.brawl5)
	for k in listedKinds:
		if not listedKinds[k]:
			none.append(k)
	print("RESULT planet %d %s: kinds with no turning place: %s" % [p, size, ", ".join(PackedStringArray(none)) if not none.is_empty() else "none"])
	out["none"] = none
	print("RESULT planet %d %s: %d places read, %d s" % [p, size, rows.size(), secs])
	for at in ["line", "town"]:
		var here: Array = rows.filter(func(r): return r.at == at and r.what == "listed")
		var ok_: Array = here.filter(func(r): return _musts(r))
		var turn: Array = ok_.filter(func(r): return r.turns10)
		var kinds: Dictionary = {}
		for r in turn:
			kinds[r.kind] = int(kinds.get(r.kind, 0)) + 1
		var fails: PackedStringArray = []
		for m in MUSTS:
			fails.append("%s %d" % [m, here.filter(func(r): return not r[m]).size()])
		print("RESULT planet %d %s, at the %s: %d listed; pass all musts %d (failing each: %s); of those 10 clean turns %d %s; want 1 whole %d; with a town %d; with 20 bh beyond each %d; with 60 beyond the rival %d, beyond both %d; turning places %d" % [p, size, at,
			here.size(), ok_.size(), ", ".join(fails), turn.size(), str(kinds), ok_.filter(func(r): return r.turns).size(), turn.filter(func(r): return r.town).size(), turn.filter(func(r): return r.room).size(), turn.filter(func(r): return r.ahead60).size(), turn.filter(func(r): return r.both60).size(), turn.filter(func(r): return r.brawl5).size()])
		out[at] = {"turn": turn.size(), "room": turn.filter(func(r): return r.room).size(), "both60": turn.filter(func(r): return r.both60).size()}
		var td: Array = rows.filter(func(r): return r.at == at and r.what == "touch-down")
		var fd: Array = rows.filter(func(r): return r.at == at and r.what == "found")
		if td.is_empty():
			continue
		print("RESULT planet %d %s, at the %s, the touch-down: musts %s, rest %d, brawl %d, town %.1f bh, room %s, 60 beyond the rival %s" % [p, size, at, "pass" if _musts(td[0]) else "FAIL", td[0].rest, td[0].brawl, td[0].townBh, str(td[0].room), str(td[0].ahead60)])
		if fd.is_empty():
			print("RESULT planet %d %s, at the %s: the bake files no start" % [p, size, at])
			continue
		var worse: PackedStringArray = []
		for k in MUSTS + ["turns10", "brawl5", "turns", "town"]:
			if td[0][k] and not fd[0][k]:
				worse.append(k)
		print("RESULT planet %d %s, at the %s, the found start: musts %s; worse than the touch-down on: %s" % [p, size, at, "pass" if _musts(fd[0]) else "FAIL", ", ".join(worse) if not worse.is_empty() else "nothing"])
		out[at]["worse"] = not worse.is_empty()
		out[at]["found"] = true
	return out


func _across(all: Array) -> void:
	for at in ["line", "town"]:
		var here: Array = all.filter(func(q): return q.has(at))
		print("ACROSS at the %s: %d planet-sizes read; with a listed place passing every must with 10 clean turns %d; of those with 20 bh beyond each %d, with 60 beyond both %d; found start worse than the touch-down %d of %d" % [at,
			here.size(), here.filter(func(q): return q[at].turn > 0).size(), here.filter(func(q): return q[at].room > 0).size(), here.filter(func(q): return q[at].both60 > 0).size(),
			here.filter(func(q): return q[at].get("worse", false)).size(), here.filter(func(q): return q[at].get("found", false)).size()])
