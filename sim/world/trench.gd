class_name WorldTrench
extends RefCounted
## The mark a skidding body leaves (World; data/biomes/trench.json; Game Design, docs/design/ground-that-breaks.md section 1.9; docs/world/trench.md), off by default. With it on: a trench's width and depth go by the
## force the body landed with and narrow as it slows, by the ground it is cut in; it opens with a wider scoop and ends against a heap that stays on the planet; feet pushed back only scuff; and a groove inside an older
## crater cuts down from that floor (a newer crater takes the grooves under it with it). Off, nothing here is read.

const PATH := "res://data/biomes/trench.json"
const SCHEMA := "biomes.trench/1"
const BH: float = 75.0            # a fighter's height in units
const SIDE: float = 1.5396    # the steepest side of the groove's profile, -depth x (1 - u^2)^2, is this times depth over half width
const SPEED_REF: float = 900.0    # the landing speed of force 1 (WorldCrater.IMPACT_SPEED_REF)

static var _d: Dictionary = {}
static var _loaded: bool = false
static var _errors: Array = []
static var _on: bool = false
static var _floorCut: bool = false
static var _eraseFrom: float = 0.6


static func data() -> Dictionary:
	if not _loaded:
		_load()
	return _d


static func dataErrors() -> Array:
	if not _loaded:
		_load()
	return _errors


static func on() -> bool:
	if not _loaded:
		_load()
	return _on


## Whether a groove inside dug ground cuts down from its floor (WorldStore.combine).
static func cutsFromFloor() -> bool:
	if not _loaded:
		_load()
	return _floorCut


## How much of an older groove is left under a newer bowl at u of its radius: none inside eraseFrom, all of it at the edge.
static func grooveKept(u: float) -> float:
	var x: float = clampf((u - _eraseFrom) / (1.0 - _eraseFrom), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## A tool's switch (a check turns it on and puts it back).
static func setOn(on_: bool) -> void:
	if not _loaded:
		_load()
	_on = on_ and not _d.is_empty()
	_floorCut = _on and _d.get("cutFromFloor", false) == true


static func _load() -> void:
	_loaded = true
	_errors = []
	_d = {}
	_on = false
	_floorCut = false
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		_errors.append("trench.json: cannot open " + PATH)
		return
	var j = JSON.parse_string(f.get_as_text())
	if not (j is Dictionary) or j.get("schema", "") != SCHEMA:
		_errors.append("trench.json: not a %s object" % SCHEMA)
		return
	for look in WorldGround.LOOKS:
		if not j.ground.has(look):
			_errors.append("trench.json: no ground row for the look " + String(look))
			return
	_d = j
	var th: Dictionary = j.get("thrown", {})
	if not th.is_empty():   # a piece shorter than one ground column is not dug: the end's slope would be left out without a word
		for part in [["pieceBH", float(th.pieceBH) * BH], ["steps", float(th.tailBH) * BH / maxf(1.0, float(th.steps))]]:
			if part[1] < SimConst.COL:
				_errors.append("trench.json thrown.%s: pieces of %.1f units, under one ground column (%.0f)" % [part[0], part[1], SimConst.COL])   # det-ok: an error line about a data file, never hashed
	_eraseFrom = clampf(float(j.eraseFrom), 0.0, 0.95)
	setOn(j.get("enabled", false) == true)


## [width multiplier, depth multiplier, deepest in body heights] of a look class (a look not listed reads as soil).
static func _ground(look: String) -> Array:
	var g: Dictionary = _d.ground
	return g[look] if g.has(look) else g.soil


static func _grown(force: float, ratio: float, at1: float, power: float, slow: float) -> float:
	var f: float = maxf(force, 0.0) / float(_d.body.refForce)
	return at1 * SimDetMath.pow(f, power) * SimMathx.jlerp(slow, 1.0, clampf(ratio, 0.0, 1.0))


## The half width of a body's trench, units. force: the landing's ((speed / 900)^2); ratio: the speed now over the speed it landed with.
static func halfWidth(force: float, ratio: float, look: String) -> float:
	var b: Dictionary = data().body
	var hw: float = maxf(float(b.minHalfWidth), 0.5 * BH * _grown(force, ratio, float(b.widthBH), float(b.widthPow), float(b.slowWidth)) * float(_ground(look)[0]))
	return _eased(hw, depth(force, ratio, look))


## The depth of a body's trench, units.
static func depth(force: float, ratio: float, look: String) -> float:
	var b: Dictionary = data().body
	var g: Array = _ground(look)
	return BH * minf(minf(float(b.maxDepthBH), float(g[2])), _grown(force, ratio, float(b.depthBH), float(b.depthPow), float(b.slowDepth)) * float(g[1]))


static func thrownOn() -> bool:
	return on() and bool(data().get("thrown", {}).get("enabled", false))


static func setSized(on_: bool) -> void:   # the netcode's trial setup (and checks): the sized trench on or off in this process
	data().get_or_add("sized", {})["enabled"] = on_


## A send may carry its own trench size (trench.json sized): a share of a duel's full throw at the sender's tier, whatever the slide's speed (Pile-On's finisher; WorldContact.sizedTrench).
static func sizedOn() -> bool:
	return on() and bool(data().get("sized", {}).get("enabled", false))


## What a thrown body's trench keeps at least, to tailBH short of where it stops (trench.json thrown): [half width, depth] in units, by the thrower's form tier and the ground.
static func thrownFloor(tier: float, look: String) -> Array:
	var t: Dictionary = data().thrown
	var g: Array = _ground(look)
	var i: int = clampi(int(round(tier)) - 1, 0, 3)
	var d: float = BH * minf(float(t.depthBH[i]) * float(g[1]), float(g[2]))
	var w: float = float(t.rockWidthBH[i]) if look == "rock" else float(t.widthBH[i]) * float(g[0])
	return [_eased(0.5 * BH * w, d), d]


## The depth of the scuff feet leave when a blow of this form tier pushes a fighter back, units: nothing on hard ground, more on soft.
static func feetDepth(tier: float, look: String) -> float:
	var ft: Dictionary = data().feet
	if ft.hard.has(look):
		return 0.0
	var rows: Array = ft.depthBH
	var d: float = float(rows[clampi(int(round(tier)) - 1, 0, rows.size() - 1)]) * BH
	return d * (float(ft.softMul) if ft.soft.has(look) else 1.0)


static func feetHalfWidth(tier: float, look: String) -> float:
	var hw: float = float(data().feet.halfWidthBH) * BH
	return _eased(hw, feetDepth(tier, look))


## The steepest a side may be, rise over run; 0 for no limit. A skid stops dead at 45 degrees read over one step (WorldContact), so until it reads further a trench keeps its sides under that.
static func maxSide() -> float:
	return float(data().maxSide)


## A half width no narrower than keeps the side of a trench `deep` units deep under maxSide: the depth is what the fight's low view reads, so the trench widens and does not shallow.
static func _eased(hw: float, deep: float) -> float:
	var s: float = maxSide()
	return hw if s <= 0.0 else maxf(hw, SIDE * deep / s)


## A roll's furrow of a given half width: no deeper than leaves its side under maxSide (0: no limit).
static func furrowDepth(depth_: float, halfW: float) -> float:
	var side: float = maxSide()
	return depth_ if side <= 0.0 else minf(depth_, halfW * side / SIDE)


## The heap a stopped body is left against: [radius, height, how far ahead of the body its middle lies] in units. Its height is a share of the depth WHERE THE BODY TOUCHED (soil's depth on the asSoil grounds; the landing speed: ratio 1; Game Design, ground-that-breaks.md), its width from the trench's slow end. It begins at the body, where the trench's end ramp ends, so the two never add into a steeper one.
static func heap(force: float, look: String) -> Array:
	var h: Dictionary = data().heap
	var hw: float = halfWidth(force, 0.0, look)
	var r: float = hw * float(h.radiusShare)
	return [r, depth(force, 1.0, "soil" if h.asSoil.has(look) else look) * float(h.heightShare), r]
