class_name DirChargeAround
extends RefCounted
## A long charge hits everybody around the player (Game Design, docs/design/what-a-charge-buys.md; docs/combat/pending/charge-around). Off on main: data/fight/horde.json chargeAround.enabled.
## A held B or right-stick strike let go at a flash with a reach (chargeAround.reachBh, by the flash) takes its worth off the body it strikes, as ever, and on the same tick chargeAround.share of it
## off every other pack body within that reach of the player. Each loses the swing it had begun. One with toughness left is shoved away from the player, or from throw.fromFlash on thrown off its
## feet (DirOffFeet); one it spends is beaten, as by any blow. It comes out on a miss too, and for a charge let go at nobody, charge.landTicks later, when a blow would have landed.
## It never touches a player, a beaten body, the ground or a building. One press, one blow: nothing follows by itself. No draw from S.rng.

const T_DUE: int = 232   # on a seat: the tick a charge let go at nobody comes out, plus 1; 0 none. Past every other slot (horde.gd's T_ list; 230 and 231 are its last), written only with the switch on
const T_FLASH: int = 233   # ... and the flash it was let go at

static var _force: int = -1   # tools: -1 the data's switch, 0 off, 1 on
static var SIN60: float = SimMathx.f64("3febb67ae8584caa")   # 0.8660254037844386


static func setForce(v: int) -> void:
	_force = v


static func _c() -> Dictionary:
	return DirHorde._c().get("chargeAround", {})


static func on() -> bool:
	return bool(_c().get("enabled", false)) if _force < 0 else _force == 1


## How far flash `lvl` reaches from the player, in units; 0 for a tap and a flash that hits one.
static func reach(lvl: int) -> float:
	if lvl < 1 or not on():
		return 0.0
	var r: Array = _c().reachBh
	return float(r[mini(lvl, r.size()) - 1]) * DirBands.BH


## Seat A's charged blow of flash lvl comes out on this tick, where they are. struck: the body it landed on, which has had its own share; null for a miss.
static func out(S: SimState, A, lvl: int, struck) -> void:
	var r: float = reach(lvl)
	if r <= 0.0:
		return
	var near: Array = []
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f != struck and _standing(f) and DirBands.dist(A, f) <= r:
			near.append(f)
	SimFx.cue(S, A, "horde_around", str(lvl), str(near.size()))   # (VFX and Animation: text the flash, source how many others it reached; x and y the player's middle, r how far it goes, in units)
	var e = S.out.fx[S.out.fx.size() - 1]
	e.x = A.x
	e.y = A.y + 0.5 * DirBands.BH
	e.r = r
	e.stage = lvl
	if near.size() > 0:
		DirOpenHand.touched(A)   # (it touched somebody: A may grab again, as after any blow)
	for f in near:
		if _standing(f):   # (who is near was settled before any of them moved)
			_hit(S, A, f, lvl)


## A pack body in the fight, or flying in: not parked, not sent, not beaten.
static func _standing(f) -> bool:
	return not f.out and f.hd != null and f.hd.kind != 0 and f.hd.phase >= 1 and f.hd.phase <= 5


static func _hit(S: SimState, A, M, lvl: int) -> void:
	var c: Dictionary = _c()
	var worth: float = DirHorde._blowWorth(3, lvl) * float(c.share)
	SimDamage.hit(S, null, A, M, float(DirBrawl.cfg().light.damage) * worth, {"kind": "medium", "weight": "medium", "region": "core"})
	M.hd.worth -= worth
	if M.hd.worth <= 0.0:
		if S.jugOn:
			DirHorde._break(S, A, M, 2, 0, lvl, _way(S, A, M, float(c.beaten.riseDeg)), "blow", 0, float(c.beaten.speed))
		else:
			var face: float = A.face
			A.face = SimMathx.jsign(SimWrap.sdx(A.x, M.x)) if SimWrap.sdx(A.x, M.x) != 0.0 else A.face
			DirHorde._fell(S, A, M, 2)   # (with no juggle it's sent the way the striker faces: turned to this one for it, and back)
			A.face = face
		return
	if M.hd.phase == 1:
		return   # still flying in: it's hurt and comes on, as from a shot
	DirHorde._spoil(S, M)   # the swing it had begun is off
	if DirHorde._tg(M, DirHorde.T_GROUND) != 0:
		DirHorde._ts(M, DirHorde.T_GROUND, 0)   # (knocked along the ground a moment ago: this takes it)
	if lvl >= int(c.throw.fromFlash):
		var w: PackedFloat64Array = _way(S, A, M, float(c.throw.riseDeg))
		if DirOffFeet.start(S, A, M, float(c.throw.speed) * w[0], float(c.throw.speed) * w[1]):
			return
	M.hd.phase = 5
	M.hd.t = S.tick + int(DirHorde._c().hold.heavy) + int(DirHorde._c().play.reelTicks)   # it reels as from a heavy
	var s: PackedFloat64Array = _way(S, A, M, 0.0)
	DirHorde._slideTo(S, M, s[0], s[1], float(c.shove.bh) * DirBands.BH, float(c.shove.ticks))
	SimFx.cue(S, M, "horde_knock", "heavy", SimHorde.KINDS[M.hd.kind])


## Straight away from the player's middle, a unit long. One on its floor leaves at riseDeg at least over the ground as it rises in the next body height, one in the air that isn't well below the
## player at riseDeg at least, and nobody goes straight up.
static func _way(S: SimState, A, M, riseDeg: float) -> PackedFloat64Array:
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var n: float = SimDetMath.hypot(dx, dy)
	var hx: float = SimMathx.jsign(dx) if dx != 0.0 else SimMathx.jsign(A.face)
	var ux: float = dx / n if n > 1.0e-6 else hx
	var uy: float = dy / n if n > 1.0e-6 else 0.0
	var a: float = riseDeg * SimMathx.PI / 180.0
	var wx: float = SimDetMath.cos(a)
	var wy: float = SimDetMath.sin(a)
	var floored: bool = M.y <= SimFighter.floorFor(S, M, M.x, M.z) + float(DirHorde._c().knock.standBh) * DirBands.BH
	if floored and DirFinish.overGround(S, M):
		var g: float = clampf((WorldTerrain.groundY(S, SimWrap.wrap(M.x + hx * DirBands.BH), M.z) - WorldTerrain.groundY(S, M.x, M.z)) / DirBands.BH, 0.0, 3.0)
		var q: float = SimDetMath.hypot(1.0, g)
		var lx: float = (wx - wy * g) / q   # (riseDeg turned up by the ground's own slope)
		wy = (wx * g + wy) / q
		wx = maxf(lx, 0.1)
	if uy < wy and (floored or uy >= -0.5):
		return PackedFloat64Array([hx * wx, wy])
	if absf(ux) < 0.5:   # (one right over or under the player: 30 degrees off straight, or it comes back down on them)
		return PackedFloat64Array([hx * 0.5, SimMathx.jsign(uy) * SIN60])
	return PackedFloat64Array([ux, uy])


## A charge let go with nobody to throw it at (DirHorde._chargeRelease): the swing at the air. What it does to those around comes when a blow would have landed.
static func swing(S: SimState, A, lvl: int) -> void:
	if reach(lvl) <= 0.0:
		return
	if DirHorde._tg(A, DirHorde.T_HOLD) != 0:
		DirHorde._ts(A, DirHorde.T_HOLD, 0)   # (one press, one blow: a button still down, let go by another press, doesn't fly off for a second one)
	var n: int = DirHorde._chargeLands(A)
	DirHorde._ts(A, T_DUE, S.tick + (n if n >= 0 else DirHorde._lead(3)) + 1)
	DirHorde._ts(A, T_FLASH, lvl)


## Such a swing is on its way (the guard is down meanwhile, as for any blow: DirHorde._handsFull).
static func coming(A) -> bool:
	return on() and DirHorde._tg(A, T_DUE) != 0


## A is down: the swing goes with it.
static func drop(A) -> void:
	if coming(A):
		DirHorde._ts(A, T_DUE, 0)


## Once a live tick for a seat that is up: the swing comes out at its time. A dodge or a press of guard calls it off, as it does a blow.
static func tick(S: SimState, A) -> void:
	if not coming(A):
		return
	var due: int = DirHorde._tg(A, T_DUE) - 1
	if A.input.dodge or A.input.guardPress:
		DirHorde._ts(A, T_DUE, 0)
		SimFx.cue(S, A, "horde_blow", "off", "")
	elif S.tick >= due:
		DirHorde._ts(A, T_DUE, 0)
		out(S, A, DirHorde._tg(A, T_FLASH), null)
