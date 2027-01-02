class_name SimBodyHit
extends RefCounted
## A body in flight meets another (docs/architecture/body-hit-contact.md). One pass a tick, after the fighters move and
## before the director: each mover's path against each other body's, answered in order of the time of the touch. The core
## finds the touch and takes the mover's share of the speed; who may be hit, how squarely, and what the struck one does are
## the director's (SimDir.bodyHit, bodySquare). Data: data/fight/bodyhit.json (Encounter's); its switch is the only one.
## Float64, no draw from S.rng. A mover's speed is its own velocity, never the way it moved, so a body that's placed or
## steered in depth can't count.

const FILE: String = "res://data/fight/bodyhit.json"
const TOUCH: float = 60.0    # units between two centres at a touch (the data's "touch")
const MOST: float = 3000.0   # units a second: the most of a closing speed that counts (the data's "most"). No mover is too fast to hit
const BOUNCE: float = 0.2
const SLACK: float = 30.0    # units a tick: a step longer than twice what its velocity explains, plus this, was no flight (placed, parked, entering, steered in depth)

static var _d = null
static var _hash: String = ""
static var _on: bool = false
static var _reach: float = TOUCH   # the data's numbers, read once
static var _most: float = MOST
static var _least: float = 0.0     # the lowest of the data's least speeds: the director holds the one that applies
static var _bounce: float = BOUNCE
static var blind: int = 0          # tests only (body_contact_check --negative-control): 1, no swept test, only where the bodies end the tick
static var leastTest: float = 0.0  # tests only (body_contact_check): a least speed to keep, as a send toward a promised building gives


static func _ensure() -> void:
	if _d != null:
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	use(j if j is Dictionary else {})


## Takes these numbers (the file's; a check may hand its own, and hands null back to the file's with reload).
static func use(d: Dictionary) -> void:
	_d = d
	var h := SimHash.Hasher.new()
	h.text("bodyhit")
	FighterData._canon(h, d)
	_hash = h.hex()
	_on = d.get("enabled", false) == true
	_reach = float(d.get("touch", TOUCH))
	_most = float(d.get("most", MOST))
	_least = float(d.get("least", {}).get("skid", 0.0))
	_bounce = float(d.get("bounce", BOUNCE))


static func reload() -> void:
	_d = null


## The file's switch set in this process (a trial build's: net/tools/trial.gd), as in a build whose file says so: the copy
## read here and its hash.
static func setOn(on: bool) -> void:
	_ensure()
	var d: Dictionary = _d.duplicate()
	d["enabled"] = on
	use(d)


## The data's switch. A match's setup may set its own ("bodyHit": true or false).
static func enabled() -> bool:
	_ensure()
	return _on


static func dataHash() -> String:
	_ensure()
	return _hash


## In a flight it didn't choose: launched (flying, bouncing, skidding), or juggled and in the air or slamming. A rush, the
## entrance and a placing are none of these.
static func flying(f) -> bool:
	if f.out:
		return false
	if f.state == "launched":
		return true
	return f.state == "juggled" and f.jug != null and (f.jug.phase == SimJuggle.AIR or f.jug.phase == SimJuggle.SLAM)


## The speed a mover shows, units a second: its own velocity, a launch's paced first leg as it is paced.
static func velocity(f) -> PackedFloat64Array:
	var k: float = f.flt.k if f.flt != null and f.flt.on else 1.0
	return PackedFloat64Array([f.vx * k, f.vy * k])


static func weightOf(f) -> float:
	var w: Dictionary = _d.get("weight", {})
	if f.hd != null and f.hd.kind != 0:
		return float(w.get(SimHorde.KINDS[f.hd.kind], 1.0))
	return float(w.get("fighter", 1.0))


## Before the fighters' loop: each body on the field and where it is. A body that isn't in flight, or has been launched
## again, starts its flight with nothing struck.
static func before(S: SimState) -> Array:
	var was: Array = []
	for f in S.fighters:
		was.append(null if f.out or f.state == "intro" else [f, f.x, f.y, f.z])
		if not flying(f) or f.launchN != f.hitLaunch:
			f.hitBits = 0
			f.hitLaunch = f.launchN
	return was


## After the loop, before the director: this tick's touches, earliest first, then the faster mover, then the slots.
static func step(S: SimState, was: Array, dt: float) -> void:
	_ensure()
	var n: int = mini(was.size(), S.fighters.size())
	var speed := PackedFloat64Array()   # a mover's speed this tick, 0 for a body that's no mover
	speed.resize(n)
	var went := PackedFloat64Array()   # how far each went this tick
	went.resize(n)
	var any: bool = false
	for i in range(n):
		var f = S.fighters[i]
		if was[i] == null or was[i][0] != f:
			continue
		var dx: float = SimWrap.sdx(was[i][1], f.x)
		var dy: float = f.y - was[i][2]
		var dz: float = f.z - was[i][3]
		went[i] = sqrt(dx * dx + dy * dy + dz * dz)
		if not flying(f):
			continue
		var v: PackedFloat64Array = velocity(f)
		var sp: float = SimDetMath.hypot(v[0], v[1])
		# under the lowest least speed it's a body drifting, not one thrown; a step its speed doesn't explain was no flight
		if sp < _least or went[i] > 2.0 * maxf(sp, absf(f.slide)) * dt + SLACK:
			continue
		speed[i] = sp
		any = true
	if not any:
		return
	var hits: Array = []   # [when, mover slot, target slot, mover, target, line x, line y, touch x, touch y, touch z, mover speed]
	for i in range(n):
		if speed[i] <= 0.0:
			continue
		var m = S.fighters[i]
		var wm: Array = was[i]
		for j in range(n):
			if j == i or was[j] == null or was[j][0] != S.fighters[j] or ((m.hitBits >> j) & 1) != 0:
				continue
			var wt: Array = was[j]
			var reach: float = _reach + went[i] + went[j]
			if absf(wt[2] - wm[2]) > reach or absf(SimWrap.sdx(wm[1], wt[1])) > reach:
				continue
			var t = S.fighters[j]
			if t.out or t.state == "intro":
				continue
			var c: Array = _touch(wm, wt, m, t, _reach)
			if not c.is_empty():   # two in flight are offered both ways, the faster first: a yes marks both, a no leaves the other way
				hits.append([c[0], i, j, m, t, c[1], c[2], c[3], c[4], c[5], speed[i]])
	if hits.is_empty():
		return
	hits.sort_custom(_first)
	var struck: Array = []   # struck this tick: it moves from the next one, so slot order never makes a chain
	for h in hits:
		_answer(S, h, struck)


static func _first(a: Array, b: Array) -> bool:
	if a[0] != b[0]:
		return a[0] < b[0]
	if a[10] != b[10]:
		return a[10] > b[10]
	if a[1] != b[1]:
		return a[1] < b[1]
	return a[2] < b[2]


## The first moment this tick that the two are within `touch`, both moving straight from where they were to where they are
## (x the short way round the planet, so the seam is no edge): the whole path, so a fast body can't pass through between
## ticks. [when (0 to 1), line x, line y (target less mover then), touch x, y, z (midway)], or [].
static func _touch(wm: Array, wt: Array, m, t, touch: float) -> Array:
	var ax: float = SimWrap.sdx(wm[1], wt[1])
	var ay: float = wt[2] - wm[2]
	var az: float = wt[3] - wm[3]
	var bx: float = SimWrap.sdx(m.x, t.x)
	var by: float = t.y - m.y
	var bz: float = t.z - m.z
	var s: float = 0.0
	if blind == 1:
		if bx * bx + by * by + bz * bz > touch * touch:
			return []
		s = 1.0
	elif ax * ax + ay * ay + az * az > touch * touch:
		var gx: float = bx - ax
		var gy: float = by - ay
		var gz: float = bz - az
		var qa: float = gx * gx + gy * gy + gz * gz
		var qb: float = 2.0 * (ax * gx + ay * gy + az * gz)
		var qc: float = ax * ax + ay * ay + az * az - touch * touch
		var disc: float = qb * qb - 4.0 * qa * qc
		if qa <= 0.0 or disc < 0.0:
			return []
		s = (-qb - sqrt(disc)) / (2.0 * qa)
		if s < 0.0 or s > 1.0:
			return []
	var lx: float = ax + (bx - ax) * s
	var ly: float = ay + (by - ay) * s
	var lz: float = az + (bz - az) * s
	var x: float = SimWrap.wrap(wm[1] + SimWrap.sdx(wm[1], m.x) * s + lx * 0.5)
	var y: float = wm[2] + (m.y - wm[2]) * s + ly * 0.5
	var z: float = wm[3] + (m.z - wm[3]) * s + lz * 0.5
	return [s, lx, ly, x, y, z]


## One touch. The director is asked how squarely they meet, then whether it's a hit; on a yes the mover loses its share
## (less for a graze), both are marked and the event goes out.
static func _answer(S: SimState, h: Array, struck: Array) -> void:
	var m = h[3]
	var t = h[4]
	var kt: int = S.fighters.find(t)
	if kt < 0 or t.out or struck.has(m) or not flying(m) or ((m.hitBits >> kt) & 1) != 0:
		return
	var v: PackedFloat64Array = velocity(m)
	var sp: float = SimDetMath.hypot(v[0], v[1])
	if sp <= 0.0:
		return
	var tv: PackedFloat64Array = velocity(t) if flying(t) else PackedFloat64Array([0.0, 0.0])
	var rx: float = v[0] - tv[0]
	var ry: float = v[1] - tv[1]
	var lx: float = h[5]
	var ly: float = h[6]
	if rx * lx + ry * ly <= 0.0 and (lx != 0.0 or ly != 0.0):
		return   # not coming closer
	var c: float = minf((rx * v[0] + ry * v[1]) / sp, _most)   # the closing speed as a square touch would have it, counted up to "most"
	if c < _least:
		return
	var mm: float = weightOf(m)
	var mt: float = weightOf(t)
	var line := PackedFloat64Array([lx, ly])
	var square: float = clampf(SimDir.bodySquare(m, t, line), 0.0, 1.0)   # asked first: bodyHit changes the struck one's speed
	var give: float = (1.0 + _bounce) * mm / (mm + mt) * c
	var push := PackedFloat64Array([v[0] / sp * give, v[1] / sp * give])   # a square touch's: the director scales it
	if not SimDir.bodyHit(S, m, t, push, line):
		return
	var km: int = S.fighters.find(m)   # by body, not by number: the struck one may have changed slot
	kt = S.fighters.find(t)
	m.hitBits |= 1 << kt
	m.hitLaunch = m.launchN
	t.hitBits |= 1 << km
	t.hitLaunch = t.launchN
	struck.append(t)
	# The mover loses what it gave, along its own way: never turned, never faster.
	var factor: float = maxf(sp - (1.0 + _bounce) * mt / (mm + mt) * c * square, 0.0) / sp
	var least: float = maxf(SimDir.bodyLeastSpeed(S, m), leastTest)   # a send toward a promised building still has to arrive
	var own: float = SimDetMath.hypot(m.vx, m.vy)   # in its own units, as the least speed is (a paced leg shows less)
	if least > 0.0 and own > 0.0:
		factor = maxf(factor, minf(least / own, 1.0))
	_slow(S, m, factor, least > 0.0)
	SimFx.bodyHit(S, km, kt, h[7], h[8], h[9], c * square, SimDir.bodySender(m), "")


## The mover goes on at `factor` of its speed. A slam is driven and keeps it; so does a body on an authored curve, which
## sets its own velocity again on its next step. A launch's paced first leg ends at the hit, so the loss isn't paced back
## up, except on a send that must still arrive: it stays on its course's forecast, which reads its own speed.
static func _slow(S: SimState, f, factor: float, arrives: bool) -> void:
	if factor >= 1.0:
		return
	if f.state == "juggled":
		SimJuggle.slow(S, f, factor)
		return
	if not arrives:
		SimFlight.struck(S, f)
	f.vx *= factor
	f.vy *= factor
	if f.slide > 0.0:
		f.slide *= factor
