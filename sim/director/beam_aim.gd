class_name DirBeamAim
extends RefCounted
## A beam fires where the stick aims (docs/controls/beam-aim-feel.md; behind beamPlays.front.aim.enabled, off). RB and the right stick only: the
## signature is aimed at him, always (beam-answers.md).
##  - While he charges, his aim is the stick's sector (rsAim, 0 to 31, 0 is right and counter-clockwise), for the arm and the beam's elevation in
##    the view: aimDeg, and the cue beam_aim each time it moves. With no direction locked at the hold's start (rsDir 0: the shared keyboard's
##    strike key or a pad's strike button with nothing held) a stick at rest (0) is no direction, not right: no aim, a shot at him.
##  - The throw takes rsAim on the release edge; with nothing there (0 is also right), the last aim he held (none for a hold at rest).
##  - Within assistDeg of the line to him it's a shot at him, as today: it can be answered, and it reaches him. Wider than that it goes where it
##    was aimed and misses him: it carves what it crosses, the exchange ends at once, and the cue beam_wide says so.
## State: integers on f.act.dirI after DirChaseTap's.

const B_AIM: int = 0     # the sector he's aiming now, plus 1; 0 none
const B_THROW: int = 1   # the sector thrown, plus 1 (bits 0 to 5); bits 6 up: the exchange it was bound to (its index, plus 1), 0 unbound
const THROW_MASK: int = 63
const B_N: int = 2

static var _force: int = -1   # tools: -1 the data's switch, 0 off, 1 on
static var blindBind: bool = false   # tests only: a throw read as before, bound or not


static func setForce(v: int) -> void:
	_force = v


static func cfg() -> Dictionary:
	return DirBeamPlay.frontCfg().get("aim", {})


static func on() -> bool:
	return DirBeamPlay.stationary() and (bool(cfg().get("enabled", false)) if _force < 0 else _force == 1)


static var _at_b: int = -1
static func _b() -> int:
	if _at_b < 0:
		_at_b = DirChaseTap._b() + DirChaseTap.T_N
	return _at_b


static func _g(f, k: int) -> int:
	var d: PackedInt32Array = f.act.dirI
	var i: int = _b() + k
	return d[i] if i < d.size() else 0


static func _s(f, k: int, v: int) -> void:
	DirPlane._size(f)
	if f.act.dirI.size() < _b() + B_N:
		f.act.dirI.resize(_b() + B_N)
	f.act.dirI[_b() + k] = v


## Each live tick of a beam's hold (DirStick.tick): the aim follows the stick. Sector 0 is both right and no direction: with no direction
## locked at the hold's start (rsDir 0) and the stick at rest it is no aim, so the beam goes at him whichever side he's on (Controls' record
## f6a728cb: on the shared keyboard a strike key held alone fired right, wide of a rival on the left). A direction locked at the start keeps 0 as
## right: the right stick swept round to it.
static func holding(S: SimState, f, i) -> void:
	if not on() or not i.rsHeld or (int(i.rsMask) & DirStick.LT) != 0:
		return
	var a: int = 0 if (int(i.rsDir) == SimStrikeRead.NONE and int(i.rsAim) == 0) else int(i.rsAim) + 1
	if a != _g(f, B_AIM):
		_s(f, B_AIM, a)
		if a != 0:
			SimFx.cue(S, f, "beam_aim", "", str(a - 1))


## The hold's let go (DirStick._beamGo): the aim the throw takes. 0 on the release edge is nothing there (a right stick let go is at rest
## whatever it locked), so the held aim goes: none for a hold at rest (holding), a shot at him.
static func thrown(f, i) -> void:
	if not on():
		return
	var a: int = (int(i.rsAim) + 1) if (i.rsRelease and int(i.rsAim) != 0) else _g(f, B_AIM)
	_s(f, B_THROW, a)
	_s(f, B_AIM, 0)


## His aim in degrees while he holds a beam (0 is toward +x on the screen, counter-clockwise), or NAN when he isn't aiming: for the arm and the
## beam's elevation in the view.
static func aimDeg(f) -> float:
	var a: int = _g(f, B_AIM)
	return NAN if a == 0 else float(a - 1) * 11.25


## The release's beam has started its exchange (DirBeamMove.tryFire, DirBeamPlay.fromStick): the throw is this beam's. A throw that is never
## bound (the release was refused, dropped or fired no beam) is nobody's: the next beam doesn't take it (the stand-in's read, A1).
static func bind(S: SimState, f, ex) -> void:
	if not on() or ex == null:
		return
	var a: int = _g(f, B_THROW) & THROW_MASK
	if a != 0 and f.ai != null and ex.D != null and _off(a, f.x, f.y, ex.D.x, ex.D.y):
		_s(f, B_THROW, 0)   # the computer's stick only ever aims at its rival: a throw no longer at him is stale (its release waited on
		return               # another exchange while he crossed over; s476's neutral_aim seed 2 fired 79 degrees wide): a shot at him
	if a != 0:
		_s(f, B_THROW, a | ((ex.n + 1) << 6))


## Is sector a (plus 1) more than assistDeg off the way from (ox, oy) to (tx, ty)? Pure.
static func _off(a: int, ox: float, oy: float, tx: float, ty: float) -> bool:
	var r: float = float(a - 1) * 11.25 * SimMathx.PI / 180.0
	var dx: float = SimWrap.sdx(ox, tx)
	var dy: float = ty - oy
	var L: float = SimDamage.jor(SimDetMath.hypot(dx, dy), 1.0)
	return (SimDetMath.cos(r) * dx + SimDetMath.sin(r) * dy) / L < SimDetMath.cos(float(cfg().assistDeg) * SimMathx.PI / 180.0)


## At the beam's fire (DirBeamPlay.fire): the direction it was thrown, or [] for a shot at him (none thrown, a throw that isn't this beam's,
## or within assistDeg of him). The throw is used once.
static func wide(S: SimState, A, ox: float, oy: float, tx: float, ty: float) -> Array:
	if not on():
		return []
	var raw: int = _g(A, B_THROW)
	_s(A, B_THROW, 0)
	var a: int = raw & THROW_MASK
	if a == 0:
		return []
	if not blindBind:
		var ex = DirBrawl.exOf(S)
		if (raw >> 6) == 0 or ex == null or (raw >> 6) - 1 != ex.n:
			return []   # a throw its own release never fired (refused, dropped): not this beam's, so a shot at him
	var deg: float = float(a - 1) * 11.25
	var r: float = deg * SimMathx.PI / 180.0
	var ux: float = SimDetMath.cos(r)
	var uy: float = SimDetMath.sin(r)
	var dx: float = SimWrap.sdx(ox, tx)
	var dy: float = ty - oy
	var L: float = SimDamage.jor(SimDetMath.hypot(dx, dy), 1.0)
	var cosOff: float = (ux * dx + uy * dy) / L
	if cosOff >= SimDetMath.cos(float(cfg().assistDeg) * SimMathx.PI / 180.0):
		return []   # near enough: at him
	return [ux, uy]
