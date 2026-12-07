class_name SimWell
extends RefCounted
## The gravity well (Orb's mechanic, 2026-11-08; the spec is docs/design/gravity-well-reading.md: "The numbers that make it
## true", S2's five rulings and Research's three questions). The core's side: each fighter's well (its radius by tier, heft
## and charge), the zone each fighter stands in against the rival's well (inside, the edge band, outside), and the draw with
## its three trial arms. The snap and its rules are Encounter's, on top: they read what this writes (docs/sim/well-api.md).
##
## The switch is data/fight/well.json "enabled" (off on main; on in Orb's build through tools/trial-switches.json), which
## SimCore.newMatch copies into S.wellOn unless the setup has its own "well". "wellDraw" ("rest", "capped" or "off") picks
## the draw's arm for a match, as QA's reads do. With the well off, no well state exists, nothing is hashed, and the file is
## not in a replay's data hash. No draw from S.rng anywhere here. The core may not name the director (the load split): the
## distance is measured here as the bands measure it, and the approach and the zip are read through SimDir.

const FILE: String = "res://data/fight/well.json"
## The well state the gameplay hash reads, only while S.wellOn (hash.gd).
const HASHED: Array = ["zone", "r", "chg", "ext", "quiet", "own", "dx", "dy"]
const BH: float = 75.0
const IN: int = 0
const EDGE: int = 1
const OUT: int = 2
## The draw's arms (S.wellDraw).
const DRAW_OFF: int = 0
const DRAW_REST: int = 1
const DRAW_CAPPED: int = 2
const DRAW_NAMES: Array = ["off", "rest", "capped"]

static var _d = null
static var _hash: String = ""
static var _errors: Array = []
static var on_: bool = false


static func _ensure() -> void:
	if _d != null:
		return
	_errors = []
	on_ = false
	var h := SimHash.Hasher.new()
	var j = FighterData._load(FILE, "fight/well.json") if FileAccess.file_exists(FILE) else null
	if not (j is Dictionary):
		_errors.append("fight/well.json: missing, or not an object")
		_d = {"enabled": false, "draw": {"mode": "rest"}}
		_hash = h.hex()
		return
	_d = j
	h.text("fight/well.json")
	FighterData._canon(h, j)
	_hash = h.hex()
	on_ = j.get("enabled") == true


static func enabled() -> bool:
	_ensure()
	return on_


static func cfg() -> Dictionary:
	_ensure()
	return _d


static func dataHash() -> String:
	_ensure()
	return _hash


static func errors() -> Array:
	_ensure()
	return _errors


## Tests only: read the file again on the next call.
static func reload() -> void:
	_d = null


## The draw's arm a setup asks for (its "wellDraw", else the data's draw.mode), as DRAW_*; an unknown name is the data's.
static func drawArm(setup_: Dictionary = {}) -> int:
	_ensure()
	var k: int = DRAW_NAMES.find(str(setup_.get("wellDraw", _d.get("draw", {}).get("mode", "rest"))))
	if k < 0:
		k = DRAW_NAMES.find(str(_d.get("draw", {}).get("mode", "rest")))
	return maxi(k, DRAW_OFF)


## Each fighter's well state for a new match (SimCore.newMatch). S.wellOn is set by the caller.
static func setup(S: SimState, setup_: Dictionary = {}) -> void:
	_ensure()
	S.wellDraw = drawArm(setup_) if S.wellOn else DRAW_REST
	for f in S.fighters:
		f.wel = SimState.WellState.new() if S.wellOn else null


## f's heft: the physics packet's weight, 100 at base. It isn't on a fighter yet, so it's heft.base plus heft.formStep for
## each form step he has taken (with forms on). Pure.
static func heft(S: SimState, f) -> float:
	var c: Dictionary = _d.size.heft
	var steps: int = f.form.step if SimForms.has(S, f) else 0
	return float(c.base) + float(c.formStep) * float(steps)


## f's own well, in units: 12.5 bh x sqrt(heft / 100) x (1 + tierStep x (tier - 1)) x (1 + chargeGrow x charge), held between
## minBh and maxBh (Game Design's numbers). Pure.
static func radius(S: SimState, f) -> float:
	var c: Dictionary = _d.size
	var r: float = float(c.baseBh) * BH
	r *= sqrt(heft(S, f) / float(c.heft.base))   # sqrt is exact (the determinism lint passes it); the exponent is Game Design's 0.5
	r *= 1.0 + float(c.tierStep) * (f.tier - 1.0)
	r *= 1.0 + float(c.chargeGrow) * float(f.wel.chg) / float(c.chargeRiseTicks)
	return SimMathx.jclamp(r, float(c.minBh) * BH, float(c.maxBh) * BH)


## A's zone against D's well now, straight from the distance and D's well as last written (for a press before the first
## write). Pure.
static func zoneNow(S: SimState, A, D) -> int:
	_ensure()
	return _zone(dist(A, D), radius(S, D), -1)


## The distance the wells are measured on, as the director's bands measure it (DirBands.dist): centre to centre, the shortest
## arc and the height together, in three axes when a depth is set. Measured here so that the core names no director class.
static func dist(a, b) -> float:
	if a.z != b.z and (a.zT != 0.0 or b.zT != 0.0):
		return SimDetMath.hypot(SimDetMath.hypot(SimWrap.sdx(a.x, b.x), b.y - a.y), b.z - a.z)
	return SimDetMath.hypot(SimWrap.sdx(a.x, b.x), b.y - a.y)


## The zone at distance d from a well of radius rj, for a fighter now in zone was (-1: none yet). An edge is crossed only
## half the hysteresis beyond it, as the bands do.
static func _zone(d: float, rj: float, was: int) -> int:
	var h: float = float(_d.zones.hysteresisBh) * BH * 0.5 if was >= 0 else 0.0
	if d <= rj + (h if was == IN else -h):
		return IN
	return EDGE if d <= rj + float(_d.zones.edgeBh) * BH + (h if (was == IN or was == EDGE) else -h) else OUT


## The other body of f's fight (slot k): the other of the pair. Bodies past the pair have no well to read (-1).
static func _other(S: SimState, k: int) -> int:
	if k >= 2 or S.fighters.size() < 2 or S.hordeOn:   # (the horde: slots 0 and 1 are partners, or one is away; no well in the first size)
		return -1
	return 1 - k


## The one writer. Once a live tick from SimCore's fight tick, after the control loop and before the bodies step, while
## S.wellOn. It reads every body as the tick began and then writes them all, so the slot order changes nothing. A face
## press is read inside the control loop, so it reads the zone written the tick before, as it reads last tick's band.
static func tick(S: SimState) -> void:
	var n: int = S.fighters.size()
	var sz: Dictionary = _d.size
	var rs := PackedFloat64Array()
	rs.resize(n)
	for k in n:
		var f = S.fighters[k]
		var up: bool = f.state == "charging" or f.beamCharge != null or f.wel.ext != 0   # a power-up, a beam's gather, or a charge of the director's (charged())
		f.wel.ext = 0
		f.wel.chg = mini(int(sz.chargeRiseTicks), f.wel.chg + 1) if up else maxi(0, f.wel.chg - ceili(float(sz.chargeRiseTicks) / float(sz.chargeFallTicks)))
		rs[k] = radius(S, f)
	var mv: Array = []   # the latches first, every body's, so each fighter's silence reads both from this tick (S2's review: in one loop slot 0 read the rival's from the last)
	for k in n:
		mv.append(_latch(S.fighters[k]))
	var zs := PackedInt32Array()
	zs.resize(n)
	var ds := PackedFloat64Array()
	ds.resize(n * 2)
	ds.fill(0.0)
	for k in n:
		var f = S.fighters[k]
		var j: int = _other(S, k)
		if j < 0:
			zs[k] = OUT
			f.wel.quiet = 0
			continue
		var o = S.fighters[j]
		var d: float = dist(f, o)
		zs[k] = _zone(d, rs[j], f.wel.zone)
		if bool(_d.zones.either) and zs[k] != IN and _zone(d, rs[k], o.wel.zone) == IN:
			zs[k] = IN   # the second reading of Orb's 13 November answer: either of you inside the other's well
		_draw(S, f, o, d, rs[j], ds, k, bool(mv[k]))
	for k in n:
		var w = S.fighters[k].wel
		w.zone = zs[k]
		w.r = roundi(rs[k])
		w.dx = roundi(ds[k * 2] * 16.0)
		w.dy = roundi(ds[k * 2 + 1] * 16.0)


## The director calls this where it moves a fighter without a rush or a state of its own (a knock-back's shove): no draw
## for him, or for the fighter who sent him, until he makes an input of his own. A no-op with the well off.
static func sent(f) -> void:
	if f.wel != null:
		f.wel.own = 0


## The director calls this once a tick while f holds a charge of the director's own (B's hold, a strike's stages): his well
## swells from the next tick, as it does for a power-up or a beam's gather. A no-op with the well off.
static func charged(f) -> void:
	if f.wel != null:
		f.wel.ext = 1


## The draw's movement this tick, units a second (the free flight's position step adds it). 0 with the well off.
static func drawX(S: SimState, f) -> float:
	return float(f.wel.dx) / 16.0 if (S.wellOn and f.wel != null) else 0.0


static func drawY(S: SimState, f) -> float:
	return float(f.wel.dy) / 16.0 if (S.wellOn and f.wel != null) else 0.0


## Whether f holds his stick away from o (the capped arm's halving): beyond awayDead, its part away from o at least
## awayShare of it.
static func heldAway(f, o) -> bool:
	var m: float = SimDetMath.hypot(f.heldMx, f.heldMy)
	if m <= float(_d.draw.awayDead):
		return false
	var away: float = -f.heldMx * SimMathx.jsign(SimWrap.sdx(f.x, o.x))
	return away >= float(_d.draw.awayShare) * m


## Whether f's hands are on anything this tick (the silence's other half): any held or pressed control, or a beam's gather.
static func _hands(f) -> bool:
	var i = f.input
	return i.guard or i.dash or i.light or i.heavy or i.sig or i.lightHeld or i.heavyHeld or i.sigHeld or i.rsHeld or i.rsStart \
		or i.dodge or i.dodgeHeld or i.sprint or i.escape or i.charge or i.power or i.contextHeld or i.context or f.beamCharge != null


## The latch, for every body before any silence is read: launched, down, dropped, stunned, or a rush with no target (a send's
## slide or drift; an approach's has one) clears it; his own input once free sets it again. Returns whether something else
## has him this tick. A rush with no target while his approach is in hand is his own: a capped or committed snap flies to a point
## (Encounter's snap rules), and its point rush ends before the approach does.
static func _latch(f) -> bool:
	var moved: bool = f.state == "launched" or f.state == "down" or f.state == "dropped" or f.stunTicks > 0 \
		or (f.rush != null and f.rush.tgt == null and not SimDir.approaching(f))
	if moved:
		f.wel.own = 0   # something else has him: no draw until he acts
	elif f.state == "free" and f.rush == null and (f.heldMx != 0.0 or f.heldMy != 0.0 or _hands(f)):
		f.wel.own = 1   # his own input, once free: the latch is his again
	return moved


## The draw: writes f's movement toward o into ds (units a second). "rest" (S2's ruling 2, the default) acts only in silence;
## "capped" (Game Design's arm) always, halved on a fighter holding away; "off" is draw 0 (Research's third arm). Never on a
## fighter something else is moving, never closer than stopBh.
static func _draw(S: SimState, f, o, d: float, r: float, ds: PackedFloat64Array, k: int, moved: bool) -> void:
	var dw: Dictionary = _d.draw
	var rest: bool = f.heldMx == 0.0 and f.heldMy == 0.0   # the stick as held, before any gate: a stun clears the intent's, not these
	var silent: bool = rest and not _hands(f) and f.state == "free" and f.rush == null and f.stunTicks == 0 \
		and S.game.ko == null and not SimDir.approaching(f) and not SimDir.approaching(o) and not SimDir.zipping(f) and not SimDir.zipping(o) \
		and f.wel.own == 1 and o.wel.own == 1   # no approach or zip in hand, his or the rival's (the defender isn't moved while a snap flies); and the rival's latch: nobody drifts after a fighter they sent
	f.wel.quiet = mini(int(dw.quietTicks), f.wel.quiet + 1) if silent else 0
	if S.wellDraw == DRAW_OFF or d > r:
		return
	var stop: float = float(dw.stopBh) * BH
	if d <= stop:
		return
	var share: float = float(f.wel.quiet) / float(dw.quietTicks)
	if S.wellDraw == DRAW_CAPPED:   # Game Design's arm: always on, halved on a fighter holding away; while the rival's approach flies, drawn to meet it, and not at all while he holds away or guards
		if SimDir.approaching(o):
			share = 0.0 if (heldAway(f, o) or f.input.guard) else 1.0
		else:
			share = 0.5 if heldAway(f, o) else 1.0
		if moved or f.state != "free" or f.rush != null or S.game.ko != null or SimDir.approaching(f) or SimDir.zipping(f):   # (and never during his own approach's crouch or zip: the tell stays still)
			share = 0.0
	if share <= 0.0:
		return
	var depth: float = SimMathx.jclamp((1.0 - d / r) / (1.0 - float(dw.fullAt)), 0.0, 1.0)
	var ease: float = SimMathx.jclamp((d - stop) / (float(dw.stopEaseBh) * BH), 0.0, 1.0)
	var sp: float = float(dw.cap) * SimFighter.flightSpeed(S, f, false) * depth * ease * share
	ds[k * 2] = SimWrap.sdx(f.x, o.x) / d * sp
	ds[k * 2 + 1] = (o.y - f.y) / d * sp
