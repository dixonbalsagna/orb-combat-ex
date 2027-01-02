extends RefCounted
## Tests only: a check that needs a kind of ground asks for it here instead of standing at a fixed place. The ground moves (the planet change, a new seed, a new size); the place is
## found again, and where nothing on the planet fits, the answer says so with the nearest miss, and the check fails. No check is given a wider limit because of the ground.
## Every find answers {"ok": bool, "x": float, "why": String, ...}. Each kind has a fits function too, which says "" or why not, so a check can hold a place to it.
## Load it at run time (load(), it has no class_name). It reads the match; it writes nothing.
##
##   var F = load("res://sim/world/tools/find_ground.gd")
##   var at: Dictionary = F.run(S, 23200.0, 1.0)          # a long gentle run from about x, going right
##   ok(at.ok, at.why)                                     # then stage at at.x

const BH := 75.0
const STEP := 75.0          # ground is read this often along a stretch
const HOP := 300.0          # and a place is tried this often round the planet
const LINE := 60.0          # a building this near the fight's line (|z|) is in the way


## Why the stretch from x, `length` units the way d (1 right, -1 left), is no long gentle run: "" if it is one. Dry all along, no step steeper than `slope` (units a unit),
## no building on the line over it.
static func runFits(S, x: float, d: float, length: float = 60.0 * BH, slope: float = 0.25) -> String:
	var blocked: Array = _onLine(S)
	var was: float = WorldTerrain.groundY(S, x)
	for i in range(1, int(ceil(length / STEP)) + 1):
		var at: float = SimWrap.wrap(x + d * STEP * float(i))
		var gone: float = STEP * float(i - 1)
		if WorldTerrain.seaAt(S, at):
			return "sea %.0f units along" % gone
		var y: float = WorldTerrain.groundY(S, at)
		if absf(y - was) / STEP > slope:
			return "a slope of %.2f %.0f units along" % [absf(y - was) / STEP, gone]
		was = y
		for b in blocked:
			if absf(SimWrap.sdx(float(b.x), at)) <= 0.5 * float(b.w):
				return "a building %.0f units along" % gone
	return ""


## The nearest long gentle run to `from`, going d. Also answers "best": the longest gentle length met, when none fits.
static func run(S, from: float, d: float, length: float = 60.0 * BH, slope: float = 0.25) -> Dictionary:
	var best: float = 0.0
	var best_x: float = from
	var miss: String = ""
	for x in _round(from):
		var why: String = runFits(S, x, d, length, slope)
		if why == "":
			return {"ok": true, "x": x, "d": d, "why": "a gentle run of %.0f units from x %.0f going %s" % [length, x, "right" if d > 0.0 else "left"]}
		var got: float = _until(why)
		if got > best:
			best = got
			best_x = x
			miss = why
	return {"ok": false, "x": from, "d": d, "best": best, "why": "no gentle run of %.0f units (slope %.2f) going %s anywhere on this planet: the longest was %.0f from x %.0f (%s)" % [length, slope, "right" if d > 0.0 else "left", best, best_x, miss]}


## How far the point x stands above the lowest ground within `reach` on each side (the lower of the two rises): a hill's height.
static func riseAt(S, x: float, reach: float = 40.0 * BH) -> float:
	var y: float = WorldTerrain.groundY(S, x)
	var low: Array = [y, y]
	for i in range(1, int(ceil(reach / STEP)) + 1):
		low[0] = minf(low[0], WorldTerrain.groundY(S, SimWrap.wrap(x - STEP * float(i))))
		low[1] = minf(low[1], WorldTerrain.groundY(S, SimWrap.wrap(x + STEP * float(i))))
	return y - maxf(low[0], low[1])


## The nearest hill of at least `rise` units to `from`: a top whose ground falls that far on both sides. Answers its "rise" and, when none fits, the highest met.
static func hill(S, from: float, rise: float, reach: float = 40.0 * BH) -> Dictionary:
	var best: float = 0.0
	var best_x: float = from
	for x in _round(from):
		var y: float = WorldTerrain.groundY(S, x)
		# a top: no higher point a hop either way
		if WorldTerrain.groundY(S, SimWrap.wrap(x - HOP)) > y or WorldTerrain.groundY(S, SimWrap.wrap(x + HOP)) > y:
			continue
		var r: float = riseAt(S, x, reach)
		if r >= rise:
			return {"ok": true, "x": x, "rise": r, "why": "a hill of %.0f units at x %.0f" % [r, x]}
		if r > best:
			best = r
			best_x = x
	return {"ok": false, "x": from, "rise": best, "why": "no hill of %.0f units on this planet: the highest was %.0f at x %.0f" % [rise, best, best_x]}


## Why x is not open ground in a town: "" if it is. At least `most` buildings within `reach` of it, and none over the line within `gap` either side.
static func townFits(S, x: float, gap: float = 3.0 * BH, reach: float = 30.0 * BH, least: int = 8) -> String:
	for b in _onLine(S):
		if absf(SimWrap.sdx(float(b.x), x)) <= 0.5 * float(b.w) + gap:
			return "a building on the line"
	var n: int = 0
	for b in S.buildings:
		if b.alive and absf(SimWrap.sdx(float(b.x), x)) <= reach:
			n += 1
	if n < least:
		return "%d buildings within %.0f units (%d or more)" % [n, reach, least]
	if WorldTerrain.seaAt(S, x):
		return "sea"
	return ""


static func town(S, from: float, gap: float = 3.0 * BH, reach: float = 30.0 * BH, least: int = 8) -> Dictionary:
	for x in _round(from, BH):
		if townFits(S, x, gap, reach, least) == "":
			return {"ok": true, "x": x, "why": "open ground in a town at x %.0f" % x}
	return {"ok": false, "x": from, "why": "no town on this planet has %.0f units of open ground on the line with %d buildings within %.0f" % [2.0 * gap, least, reach]}


## Why x is no open soil to send a body from: "" if it is. Dry land, not the ocean, within `level` units from lowest to highest over `half` each way, and no standing
## building within `clear` of it. `clear` is 30 body heights, what finish_check's rows were measured with. (It was the planner's own reach, WorldBrunt.BR_MAX, and 20 body
## heights, 11,900, so that no plan from here was offered a building; finish_check's own planet has no such ground.)
static func soilFits(S, x: float, clear: float = 30.0 * BH, half: float = 20.0 * BH, level: float = 3.0 * BH) -> String:
	if WorldBiomes.biomeAt(x) == "ocean":
		return "ocean"
	for i in WorldStructures.near(S, x, clear):
		if S.buildings[i].alive:
			return "a building %.0f units away" % absf(SimWrap.sdx(x, float(S.buildings[i].x)))
	var lo: float = INF
	var hi: float = -INF
	for j in range(-int(ceil(half / BH)), int(ceil(half / BH)) + 1):
		var at: float = SimWrap.wrap(x + float(j) * BH)
		var g: float = WorldTerrain.groundY(S, at)
		if WorldWater.surfaceAt(S, at) > g:
			return "water"
		lo = minf(lo, g)
		hi = maxf(hi, g)
		if hi - lo > level:
			return "%.0f units from lowest to highest" % (hi - lo)
	return ""


## The nearest open soil to `from`; where no dry ground clear of buildings is as level as `level`, the levellest there is ("why" says so). Answers "span" (lowest to
## highest over it). "ok" false only where there is no dry ground clear of buildings at all: the check that asked stops there.
static func soil(S, from: float, clear: float = 30.0 * BH, half: float = 20.0 * BH, level: float = 3.0 * BH) -> Dictionary:
	var best: float = INF
	var bestX: float = from
	for x in _round(from, 5.0 * BH):
		if soilFits(S, x, clear, half, INF) != "":
			continue
		var lo: float = INF
		var hi: float = -INF
		for j in range(-int(ceil(half / BH)), int(ceil(half / BH)) + 1):
			var g: float = WorldTerrain.groundY(S, SimWrap.wrap(x + float(j) * BH))
			lo = minf(lo, g)
			hi = maxf(hi, g)
		if hi - lo <= level:
			return {"ok": true, "x": x, "span": hi - lo, "why": "open soil at x %.0f (%s, %.0f units from lowest to highest, no building within %.0f)" % [x, WorldBiomes.biomeAt(x), hi - lo, clear]}
		if hi - lo < best:
			best = hi - lo
			bestX = x
	if best < INF:
		return {"ok": true, "x": bestX, "span": best, "why": "the levellest open soil at x %.0f (%s, %.0f units from lowest to highest, more than the %.0f asked; no building within %.0f)" % [bestX, WorldBiomes.biomeAt(bestX), best, level, clear]}
	return {"ok": false, "x": from, "span": INF, "why": "no open soil on this planet: no dry ground over %.0f units has no building within %.0f" % [2.0 * half, clear]}


## Why the `gap` units before building b, coming the way d, are no clear level approach to it: "" if they are. Dry, the ground within `level` units of the building's own base
## all the way, and no other standing building of its row in the way.
static func approachFits(S, b, gap: float, d: float = 1.0, level: float = BH) -> String:
	var base: float = WorldStructures.baseY(S, b)
	for i in range(int(ceil(gap / STEP)) + 1):
		var at: float = SimWrap.wrap(float(b.x) - d * (gap - STEP * float(i)))
		if WorldTerrain.seaAt(S, at):
			return "sea %.0f units before it" % (gap - STEP * float(i))
		var off: float = WorldTerrain.groundY(S, at) - base
		if absf(off) > level:
			return "the ground %.0f units before it stands %.0f off its base" % [gap - STEP * float(i), off]
	for o in S.buildings:
		if o == b or not o.alive or o.row != b.row:
			continue
		var back: float = SimWrap.sdx(float(o.x), float(b.x)) * d
		if back > 0.0 and back < gap + 0.5 * float(o.w):
			return "another building %.0f units before it" % back
	return ""


## How far the fight's line has turned since it was `was` ([tx, ty, tz]), as the sine of the angle; 0 where there is no line.
static func turned(S, was: Array) -> float:
	if S.frame == null or was.is_empty():
		return 0.0
	var cx: float = was[1] * S.frame.tz - was[2] * S.frame.ty
	var cy: float = was[2] * S.frame.tx - was[0] * S.frame.tz
	var cz: float = was[0] * S.frame.ty - was[1] * S.frame.tx
	return sqrt(cx * cx + cy * cy + cz * cz)


## A fight that turns the planet: the seeds tried in turn, each played `ticks` ticks by the game's own two fighters, the first whose line turns by `deg` or more. The check then
## stages that seed. Answers "seed" and "deg"; when none does, the most any turned.
static func turningFight(setup: Dictionary, seeds: Array, ticks: int = 1500, deg: float = 10.0) -> Dictionary:
	var best: float = 0.0
	for sd in seeds:
		var S = SimCore.createSim()
		SimCore.newMatch(S, int(sd), {}, setup.duplicate(true))
		var was: Array = [] if S.frame == null else [S.frame.tx, S.frame.ty, S.frame.tz]
		var most: float = 0.0
		for i in range(ticks):
			SimCore.step(S, null)
			most = maxf(most, turned(S, was))
		SimCore.dispose(S)
		var got: float = rad_to_deg(asin(clampf(most, 0.0, 1.0)))
		best = maxf(best, got)
		if got >= deg:
			return {"ok": true, "seed": int(sd), "deg": got, "why": "seed %d turns the line %.0f degrees in %d ticks" % [int(sd), got, ticks]}
	return {"ok": false, "seed": -1, "deg": best, "why": "none of %d seeds turns the line %.0f degrees in %d ticks (the most: %.1f)" % [seeds.size(), deg, ticks, best]}


## Why the stretch from `back` units before x to `ahead` after it is not level: "" if it is. Nothing standing on it, dry, and no more than `spread` from its lowest ground to its
## highest (a long even slope is gentle step by step and is not level).
static func levelFits(S, x: float, back: float = 900.0, ahead: float = 9000.0, spread: float = 6.0 * BH) -> String:
	if not WorldStructures.along(S, SimWrap.wrap(x - back), SimWrap.wrap(x + ahead), 10.0).is_empty():
		return "something stands on it"
	var lo: float = INF
	var hi: float = -INF
	for i in range(int(ceil((back + ahead) / STEP)) + 1):
		var at: float = SimWrap.wrap(x - back + STEP * float(i))
		var y: float = WorldTerrain.groundY(S, at)
		if WorldTerrain.seaAt(S, at) or WorldWater.surfaceAt(S, at) > y:
			return "water"
		lo = minf(lo, y)
		hi = maxf(hi, y)
		if hi - lo > spread:
			return "more than %.0f units from lowest to highest" % spread
	return ""


## The nearest level stretch to `from`.
static func level(S, from: float, back: float = 900.0, ahead: float = 9000.0, spread: float = 6.0 * BH) -> Dictionary:
	for x in _round(from, 640.0):
		if levelFits(S, x, back, ahead, spread) == "":
			return {"ok": true, "x": x, "why": "a level stretch at x %.0f" % x}
	return {"ok": false, "x": from, "why": "no stretch of %.0f units on this planet is dry, bare and within %.0f from lowest to highest" % [back + ahead, spread]}


## The places tried, from `from` outward: right and left by turns, once round the planet.
## Why the stretch `half` to each side of x is no bare rock: "" if it is. Bare rock is high ground as the drawing has it (RenderBiomeLook.ROCK_ABOVE: mountains and highland), dry all along.
static func rockFits(S, x: float, half: float = 10.0 * BH) -> String:
	for j in range(-int(ceil(half / BH)), int(ceil(half / BH)) + 1):
		var at: float = SimWrap.wrap(x + float(j) * BH)
		var biome: String = WorldBiomes.biomeAt(at)
		if not RenderBiomeLook.ROCK_ABOVE.has(biome):
			return "%s, which has no bare rock" % biome
		var g: float = WorldTerrain.groundY(S, at)
		if g <= float(RenderBiomeLook.ROCK_ABOVE[biome]):
			return "%.0f units high, rock is above %.0f" % [g, float(RenderBiomeLook.ROCK_ABOVE[biome])]
		if WorldWater.surfaceAt(S, at) > g:
			return "water"
	return ""


## The nearest bare rock to `from`. Prints the place it found.
static func rock(S, from: float, half: float = 10.0 * BH) -> Dictionary:
	for x in _round(from, 5.0 * BH):
		if rockFits(S, x, half) == "":
			var why: String = "bare rock at x %.0f (%s, %.0f units high, %.0f to each side)" % [x, WorldBiomes.biomeAt(x), WorldTerrain.groundY(S, x), half]
			print("  stage: " + why)
			return {"ok": true, "x": x, "why": why}
	return {"ok": false, "x": from, "why": "no stage: no bare rock %.0f units to each side on this planet" % half}


static func _round(from: float, hop: float = HOP) -> Array:
	var a: Array = [SimWrap.wrap(from)]
	for i in range(1, int(SimConst.HALF / hop) + 1):
		a.append(SimWrap.wrap(from + hop * float(i)))
		a.append(SimWrap.wrap(from - hop * float(i)))
	return a


## The standing buildings on the fight's line.
static func _onLine(S) -> Array:
	var a: Array = []
	for b in S.buildings:
		if b.alive and absf(float(b.z)) - 0.5 * float(b.d) <= LINE:
			a.append(b)
	return a


## The units a miss got to before it stopped ("... 1200 units along").
static func _until(why: String) -> float:
	for word in why.split(" "):
		if word.is_valid_int():
			return float(word)
	return 0.0
