class_name WorldPure
extends RefCounted
## State-free copies of the few Simulation reads the planet build calls, for a worker thread (docs/world/thread-step-grants.md, routes G1 and G2).
##
## SimDetMath.pow memoises in three statics and SimBox's reads pass their result through a dozen: a worker that called them would race the live
## match's tick. These return the same bits and write nothing. sim/world/tools/pure_check.gd pins each against the original on random inputs
## and fails (negative control) when a copy is made to differ, so a change to Simulation's version is caught here.


## SimDetMath.pow without its memo: the memo only ever holds a computed answer, so the answer is the same.
static func pow(x: float, y: float) -> float:
	if y == 2.0:
		return x * x
	if y == 0.0 or x == 1.0:
		return 1.0
	if x == 0.0:
		return 0.0 if y > 0.0 else INF
	if x < 0.0:
		return NAN
	return SimDetMath.exp(y * SimDetMath.log(x))


## SimBox.square(b): the footprint is a w by d box on strip x and z.
static func square(b) -> bool:
	return b.fax == 1.0 and b.faz == 0.0 and b.fbx == 0.0 and b.fbz == 1.0


## SimBox.halfX(b): half the footprint's extent along strip x (its bounding box).
static func halfX(b) -> float:
	var w2: float = b.w * 0.5
	if b.fax == 1.0 and b.faz == 0.0 and b.fbx == 0.0 and b.fbz == 1.0:
		return w2
	return w2 * absf(b.fax) + b.d * 0.5 * absf(b.fbx)


## SimBox.halfZ(b): half the footprint's extent along strip z.
static func halfZ(b) -> float:
	var d2: float = b.d * 0.5
	if b.fax == 1.0 and b.faz == 0.0 and b.fbx == 0.0 and b.fbz == 1.0:
		return d2
	return b.w * 0.5 * absf(b.faz) + d2 * absf(b.fbz)


## SimBox.meets(b, px, pz, rx, rz): whether a body of half extents rx, rz at strip point (px, pz) overlaps the footprint.
static func meets(b, px: float, pz: float, rx: float, rz: float) -> bool:
	var dx: float = SimWrap.sdx(b.x, px)
	var dz: float = pz - b.z
	var ax: float = b.fax
	var az: float = b.faz
	var bx: float = b.fbx
	var bz: float = b.fbz
	var w2: float = b.w * 0.5
	var d2: float = b.d * 0.5
	if ax == 1.0 and az == 0.0 and bx == 0.0 and bz == 1.0:
		return absf(dx) <= b.w * 0.5 + rx and absf(dz) <= b.d * 0.5 + rz
	var det: float = ax * bz - bx * az
	var sgn: float = 1.0 if det >= 0.0 else -1.0
	var adet: float = absf(det)
	var lb: float = sqrt(bx * bx + bz * bz)
	var la: float = sqrt(ax * ax + az * az)
	var e0x: float = sgn * bz / lb
	var e0z: float = -sgn * bx / lb
	var h0: float = w2 * adet / lb
	var e1x: float = -sgn * az / la
	var e1z: float = sgn * ax / la
	var h1: float = d2 * adet / la
	var hx: float = w2 * absf(ax) + d2 * absf(bx)
	var hz: float = w2 * absf(az) + d2 * absf(bz)
	if absf(dx) > hx + rx or absf(dz) > hz + rz:
		return false
	if absf(dx * e0x + dz * e0z) > h0 + rx * absf(e0x) + rz * absf(e0z):
		return false
	return absf(dx * e1x + dz * e1z) <= h1 + rx * absf(e1x) + rz * absf(e1z)
