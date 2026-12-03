class_name SimBox
extends RefCounted
## A building's footprint as it's drawn, after the line has swung (docs/architecture/pending/box-turn/plan.md).
##
## On a field world a swing turns the line, and each building's pose (b.x, b.z) is set in the line as it is now (SimSwing._poseThese,
## SimState._bindPoses). The view draws each building's corners from its plan in the first frame, through the planet (bend.gdshaderinc's
## globe_dir, SimField.placeIn's sums), turned with it. Carried into the line as it is now, that rectangle is turned, and away from the pivot
## sheared too, by the two frames' different latitudes. So a footprint here is the parallelogram with half edges A = (w/2) jA and B = (d/2) jB
## from the centre, in the strip: jA and jB are the first frame's strip axes at the building, in the strip as it is now (footAt, set with the
## pose; the record's fax, faz, fbx, fbz). Off a field world, and while the line is the first frame's, jA is (1, 0) and jB (0, 1) exactly,
## and every function here gives the square box's own sums, to the bit (sim/core/tools/box_turn_check.gd proves it on random points).
##
## Strip x runs along the line (offsets through SimWrap.sdx, results wrapped), strip z toward the camera. w is the footprint along its own x
## (A), d along its own z (B). A body is a box of half extents rx, rz, square to the strip (SimDepth's). Its own coordinates (u, v) run from
## the centre, -w/2 to w/2 and -d/2 to d/2 within it. A function with more than one result sets the outputs below, as SimField's do. Pure
## reads: nothing here writes the state.

const SAME_LINE: float = 1.0e-12   # the line's pole this near the first frame's (squared): the first frame's line, re-anchored at most: square, exactly

## Outputs
static var u: float = 0.0    # local(b, x, z): a strip point in the footprint's own coordinates, from its centre
static var v: float = 0.0
static var x: float = 0.0    # toStrip, pushOut: a strip point, x wrapped
static var z: float = 0.0
static var lo: float = 0.0   # span: the strip-x offsets from b.x between which a line meets the footprint
static var hi: float = 0.0
static var gu: float = 0.0   # gap: how far past its ends and past its front or back, square to them (0 within on that axis)
static var gv: float = 0.0
static var nx: float = 0.0   # axis, normal: a unit direction in the strip
static var nz: float = 0.0
static var hw: float = 0.0   # axis: that slab's half width, the body's half extents included
static var t0: float = 0.0   # cross: where the move enters and leaves (fractions of it), the entry's axis (-1: it starts inside) and its outward sign
static var t1: float = 0.0
static var k: int = -1
static var sg: float = 0.0

## framePair's: the first frame's pole, the line's now, their cross and dot, and whether it's the first frame's line.
static var _n0x: float = 0.0
static var _n0y: float = 0.0
static var _n0z: float = 1.0
static var _n1x: float = 0.0
static var _n1y: float = 0.0
static var _n1z: float = 1.0
static var _mx: float = 0.0
static var _my: float = 0.0
static var _mz: float = 0.0
static var _kk: float = 1.0
static var _same: bool = true


## ===================================================================== the footprint's axes, set with the pose
## Before a run of poses in S.frame.
static func framePair(S: SimState) -> void:
	var f0 = S.frame0 if S.frame0 != null else S.frame
	var fr = S.frame
	_n0x = f0.ty * f0.pz - f0.tz * f0.py
	_n0y = f0.tz * f0.px - f0.tx * f0.pz
	_n0z = f0.tx * f0.py - f0.ty * f0.px
	_n1x = fr.ty * fr.pz - fr.tz * fr.py
	_n1y = fr.tz * fr.px - fr.tx * fr.pz
	_n1z = fr.tx * fr.py - fr.ty * fr.px
	_mx = _n0y * _n1z - _n0z * _n1y
	_my = _n0z * _n1x - _n0x * _n1z
	_mz = _n0x * _n1y - _n0y * _n1x
	_kk = _n0x * _n1x + _n0y * _n1y + _n0z * _n1z
	var ex: float = _n1x - _n0x
	var ey: float = _n1y - _n0y
	var ez: float = _n1z - _n0z
	_same = ex * ex + ey * ey + ez * ez < SAME_LINE


## The footprint's axes of the building at planet point q in the line now, after framePair. b1 is q . (the line's pole), the pose's own sum.
## Writes S.bJ[4i ..]: jA (the first frame's strip x at q, in the strip now) and jB (its strip z).
##   At q the first frame's strip axes are, on the planet, cos(lat0) ex0 for x (the plate carree's) and ez0 for z, and the strip now reads a
##   step t on the planet as (t . ex1 / cos(lat1), t . ez1). With c and s the turn from ex0 to ex1 (ex0 = c ex1 + s ez1, ez0 = -s ex1 + c ez1):
##   jA = (cos0 c / cos1, cos0 s), jB = (-s / cos1, c). With a = q . n0, den = cos0 cos1, c = (n0.n1 - a b1) / den and s = q . (n0 x n1) / den.
static func footAt(S: SimState, i: int, qx: float, qy: float, qz: float, b1: float) -> void:
	var j: int = i * 4
	if _same:
		S.bJ[j] = 1.0
		S.bJ[j + 1] = 0.0
		S.bJ[j + 2] = 0.0
		S.bJ[j + 3] = 1.0
		return
	var a: float = qx * _n0x + qy * _n0y + qz * _n0z
	var e0: float = 1.0 - a * a
	var e1: float = 1.0 - b1 * b1
	if e0 <= 0.0 or e1 <= 0.0:   # at either frame's pole: a quarter of the planet off the line, never read by a fight; square
		S.bJ[j] = 1.0
		S.bJ[j + 1] = 0.0
		S.bJ[j + 2] = 0.0
		S.bJ[j + 3] = 1.0
		return
	var cos0: float = sqrt(e0)
	var cos1: float = sqrt(e1)
	var den: float = cos0 * cos1
	var cc: float = (_kk - a * b1) / den
	var ss: float = (qx * _mx + qy * _my + qz * _mz) / den
	S.bJ[j] = cos0 * cc / cos1
	S.bJ[j + 1] = cos0 * ss
	S.bJ[j + 2] = -ss / cos1
	S.bJ[j + 3] = cc


## The line isn't the first frame's: a swing has turned it, so a footprint can be turned, and lie over a street lane (SimFighter.contact).
## The same test as footAt's square rule, on the poles alone: a few sums.
static func lineTurned(S: SimState) -> bool:
	if S.frame == null or S.frame0 == null:
		return false
	var f0 = S.frame0
	var fr = S.frame
	var ex: float = (fr.ty * fr.pz - fr.tz * fr.py) - (f0.ty * f0.pz - f0.tz * f0.py)
	var ey: float = (fr.tz * fr.px - fr.tx * fr.pz) - (f0.tz * f0.px - f0.tx * f0.pz)
	var ez: float = (fr.tx * fr.py - fr.ty * fr.px) - (f0.tx * f0.py - f0.ty * f0.px)
	return ex * ex + ey * ey + ez * ez >= SAME_LINE


## footAt, for a caller without q . (the line's pole) to hand (SimState._bindPoses).
static func footQ(S: SimState, i: int, qx: float, qy: float, qz: float) -> void:
	footAt(S, i, qx, qy, qz, qx * _n1x + qy * _n1y + qz * _n1z)


## ===================================================================== reads
## A footprint read once a call (_load): square or not, and, turned, its axes, its two faces' unit normals and its own half widths on them.
static var _sq: bool = true
static var _fax: float = 1.0
static var _faz: float = 0.0
static var _fbx: float = 0.0
static var _fbz: float = 1.0
static var _det: float = 1.0
static var _e0x: float = 1.0   # its ends' normal (square to B, along A), and the footprint's own half width on it
static var _e0z: float = 0.0
static var _h0: float = 0.0
static var _e1x: float = 0.0   # its front's normal (square to A, along B), and its half width on it
static var _e1z: float = 1.0
static var _h1: float = 0.0
static var _hx: float = 0.0    # its bounding box's half extents along strip x and z
static var _hz: float = 0.0


static func _load(b) -> void:
	_loadJ(b.fax, b.faz, b.fbx, b.fbz, b.w, b.d)


static func _loadJ(ax: float, az: float, bx: float, bz: float, w: float, d: float) -> void:
	_sq = ax == 1.0 and az == 0.0 and bx == 0.0 and bz == 1.0
	var w2: float = w * 0.5
	var d2: float = d * 0.5
	if _sq:
		_hx = w2
		_hz = d2
		return
	_fax = ax
	_faz = az
	_fbx = bx
	_fbz = bz
	var det: float = ax * bz - bx * az
	var sgn: float = 1.0 if det >= 0.0 else -1.0
	_det = absf(det)
	var lb: float = sqrt(bx * bx + bz * bz)
	var la: float = sqrt(ax * ax + az * az)
	_e0x = sgn * bz / lb
	_e0z = -sgn * bx / lb
	_h0 = w2 * _det / lb
	_e1x = -sgn * az / la
	_e1z = sgn * ax / la
	_h1 = d2 * _det / la
	_hx = w2 * absf(ax) + d2 * absf(bx)
	_hz = w2 * absf(az) + d2 * absf(bz)


## Axis kk of the loaded footprint, turned, for a body of half extents rx, rz: sets nx, nz, hw.
static func _axisL(kk: int, rx: float, rz: float) -> void:
	match kk:
		0:
			nx = _e0x
			nz = _e0z
			hw = _h0 + rx * absf(nx) + rz * absf(nz)
		1:
			nx = _e1x
			nz = _e1z
			hw = _h1 + rx * absf(nx) + rz * absf(nz)
		2:
			nx = 1.0
			nz = 0.0
			hw = _hx + rx
		_:
			nx = 0.0
			nz = 1.0
			hw = _hz + rz


## Square to the strip: the footprint is a w by d box on strip x and z. A caller may keep the square box's own sums on this branch; every
## function here gives the same there.
static func square(b) -> bool:
	return b.fax == 1.0 and b.faz == 0.0 and b.fbx == 0.0 and b.fbz == 1.0


## Half the footprint's extent along strip x (its bounding box): the broad phases', the index's and a footing's.
static func halfX(b) -> float:
	_load(b)
	return _hx


## Half the footprint's extent along strip z (its bounding box).
static func halfZ(b) -> float:
	_load(b)
	return _hz


## Half the diagonal of a w by d footprint: the farthest a turn takes a corner from the centre (the index's reach; a shear away from the pivot
## only narrows a footprint along x: the first frame's latitude, from 1 down).
static func halfDiag(w: float, d: float) -> float:
	return 0.5 * sqrt(w * w + d * d)


## A strip point in the footprint's own coordinates, from its centre: sets u (along w) and v (along d).
static func local(b, px: float, pz: float) -> void:
	var dx: float = SimWrap.sdx(b.x, px)
	var dz: float = pz - b.z
	_load(b)
	if _sq:
		u = dx
		v = dz
		return
	var det: float = _fax * _fbz - _fbx * _faz
	u = (_fbz * dx - _fbx * dz) / det
	v = (_fax * dz - _faz * dx) / det


## The inverse: the footprint's own (uu, vv) as a strip point. Sets x (wrapped) and z.
static func toStrip(b, uu: float, vv: float) -> void:
	_load(b)
	if _sq:
		x = SimWrap.wrap(b.x + uu)
		z = b.z + vv
		return
	x = SimWrap.wrap(b.x + uu * _fax + vv * _fbx)
	z = b.z + uu * _faz + vv * _fbz


## Does a body of half extents rx, rz at strip (px, pz) overlap the footprint (its edges included)? Exact: the separating axes of the two.
static func meets(b, px: float, pz: float, rx: float, rz: float) -> bool:
	var dx: float = SimWrap.sdx(b.x, px)
	var dz: float = pz - b.z
	_load(b)
	if _sq:
		return absf(dx) <= b.w * 0.5 + rx and absf(dz) <= b.d * 0.5 + rz
	if absf(dx) > _hx + rx or absf(dz) > _hz + rz:
		return false
	if absf(dx * _e0x + dz * _e0z) > _h0 + rx * absf(_e0x) + rz * absf(_e0z):
		return false
	return absf(dx * _e1x + dz * _e1z) <= _h1 + rx * absf(_e1x) + rz * absf(_e1z)


## How far a strip point is from the footprint in plan (0 within it). Sets gu and gv: how far past its ends, and past its front or back, square
## to those faces (the nearest face is the larger).
static func gap(b, px: float, pz: float) -> float:
	var dx: float = SimWrap.sdx(b.x, px)
	var dz: float = pz - b.z
	_load(b)
	if _sq:
		u = dx
		v = dz
		gu = maxf(absf(u) - b.w * 0.5, 0.0)
		gv = maxf(absf(v) - b.d * 0.5, 0.0)
		return sqrt(gu * gu + gv * gv)
	gu = maxf(absf(dx * _e0x + dz * _e0z) - _h0, 0.0)
	gv = maxf(absf(dx * _e1x + dz * _e1z) - _h1, 0.0)
	if gu == 0.0 and gv == 0.0:
		return 0.0
	var w2: float = b.w * 0.5
	var d2: float = b.d * 0.5
	var best: float = INF   # outside: the nearest of its four edges
	var cs: Array = [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]
	for i in range(4):
		var p: Array = cs[i]
		var q: Array = cs[(i + 1) % 4]
		var ax: float = p[0] * _fax * w2 + p[1] * _fbx * d2
		var az: float = p[0] * _faz * w2 + p[1] * _fbz * d2
		var ex: float = q[0] * _fax * w2 + q[1] * _fbx * d2 - ax
		var ez: float = q[0] * _faz * w2 + q[1] * _fbz * d2 - az
		var t: float = clampf(((dx - ax) * ex + (dz - az) * ez) / (ex * ex + ez * ez), 0.0, 1.0)
		var fx: float = ax + ex * t - dx
		var fz: float = az + ez * t - dz
		best = minf(best, sqrt(fx * fx + fz * fz))
	return best


## Where a body of half extents rx, rz moving along strip x at depth pz overlaps the footprint: lo and hi, offsets from b.x. True when it does.
## When the line passes it in depth (the 2.5D reach rules, a blast's or a shot's), lo and hi are its whole width along x (halfX), as a square
## box's were at any depth, and it returns false.
static func span(b, pz: float, rx: float, rz: float) -> bool:
	_load(b)
	return _spanL(b.w, b.d, pz - b.z, rx, rz)


## span on the loaded footprint, dz the line's depth from its centre.
static func _spanL(w: float, d: float, dz: float, rx: float, rz: float) -> bool:
	if _sq:
		hi = w * 0.5 + rx
		lo = -hi
		return absf(dz) <= d * 0.5 + rz
	var hx: float = _hx + rx
	var l: float = -hx
	var h: float = hx
	var met: bool = absf(dz) <= _hz + rz
	if met:
		for a in range(2):   # its ends' and its front's slabs (strip x is the -hx to hx already taken, strip z the test above)
			_axisL(a, rx, rz)
			var off: float = dz * nz
			if nx != 0.0:
				var ta: float = (-hw - off) / nx
				var tb: float = (hw - off) / nx
				l = maxf(l, minf(ta, tb))
				h = minf(h, maxf(ta, tb))
			elif absf(off) > hw:
				met = false
		met = met and l <= h
	if not met:
		lo = -hx
		hi = hx
		return false
	lo = l
	hi = h
	return true


## ===================================================================== another frame
## A building's footprint in another frame fr (a plan's line: SimSwing.frameAt, DirSwing.actualFrame), read without writing anything: what a
## pose there would set, loaded for spanLoaded and halfZLoaded (call those next, with no other SimBox call between). True when it's square
## there. bi indexes S.bDir; with no planet point or no frame, the building's footprint as it stands.
static func footIn(S: SimState, fr, bi: int) -> bool:
	var b = S.buildings[bi]
	var q: PackedFloat64Array = S.bDir
	if fr == null or S.frame0 == null or bi * 3 + 2 >= q.size():
		_load(b)
		return _sq
	var f0 = S.frame0
	var n0x: float = f0.ty * f0.pz - f0.tz * f0.py
	var n0y: float = f0.tz * f0.px - f0.tx * f0.pz
	var n0z: float = f0.tx * f0.py - f0.ty * f0.px
	var n1x: float = fr.ty * fr.pz - fr.tz * fr.py
	var n1y: float = fr.tz * fr.px - fr.tx * fr.pz
	var n1z: float = fr.tx * fr.py - fr.ty * fr.px
	var ex: float = n1x - n0x
	var ey: float = n1y - n0y
	var ez: float = n1z - n0z
	if ex * ex + ey * ey + ez * ez < SAME_LINE:
		_loadJ(1.0, 0.0, 0.0, 1.0, b.w, b.d)
		return true
	var qx: float = q[bi * 3]
	var qy: float = q[bi * 3 + 1]
	var qz: float = q[bi * 3 + 2]
	var a: float = qx * n0x + qy * n0y + qz * n0z
	var b1: float = qx * n1x + qy * n1y + qz * n1z
	var e0: float = 1.0 - a * a
	var e1: float = 1.0 - b1 * b1
	if e0 <= 0.0 or e1 <= 0.0:
		_loadJ(1.0, 0.0, 0.0, 1.0, b.w, b.d)
		return true
	var cos0: float = sqrt(e0)
	var cos1: float = sqrt(e1)
	var den: float = cos0 * cos1
	var kk: float = n0x * n1x + n0y * n1y + n0z * n1z
	var cc: float = (kk - a * b1) / den
	var mx: float = n0y * n1z - n0z * n1y
	var my: float = n0z * n1x - n0x * n1z
	var mz: float = n0x * n1y - n0y * n1x
	var ss: float = (qx * mx + qy * my + qz * mz) / den
	_loadJ(cos0 * cc / cos1, cos0 * ss, -ss / cos1, cc, b.w, b.d)
	return _sq


## span on the footprint footIn loaded: dz is the line's depth from its centre there; w and d are the building's.
static func spanLoaded(w: float, d: float, dz: float, rx: float, rz: float) -> bool:
	return _spanL(w, d, dz, rx, rz)


## Half the loaded footprint's extent along strip z (footIn's).
static func halfZLoaded() -> float:
	return _hz


## The face x a body moving along strip x the way of dir (its sign) meets at depth pz. Square: b.x - dir w/2, the square box's own sums.
## Turned: its leading side where its box (SimDepth's half extents) first touches the footprint at that depth. With the body's extents the line
## meets a turned footprint at every depth the body can touch it, its extreme depth included (WorldBrunt.faceZ's): a bare line there touches
## only a corner, and rounding would pick between that corner and the bounding box (Encounter's review, 2026-12-01). It's the square box's
## face at no turn, so it doesn't jump at the first swing; where World's sweep stops the body, so an aim and its contact agree. A depth the body
## can't touch at all reads the whole width along x (span's), as a square box's did at any depth.
static func edge(b, pz: float, dir: float) -> float:
	if square(b):
		return SimWrap.wrap(b.x - dir * b.w * 0.5)
	SimDepth._ensure()
	span(b, pz, SimDepth.rx, SimDepth.rz)
	return SimWrap.wrap(b.x + (lo if dir > 0.0 else hi) + dir * SimDepth.rx)


## ... and the face x where it leaves it: its trailing side where its box last touches the footprint at that depth.
static func farEdge(b, pz: float, dir: float) -> float:
	if square(b):
		return SimWrap.wrap(b.x + dir * b.w * 0.5)
	SimDepth._ensure()
	span(b, pz, SimDepth.rx, SimDepth.rz)
	return SimWrap.wrap(b.x + (hi if dir > 0.0 else lo) - dir * SimDepth.rx)


## The slab tests' axes: 2 for a square footprint (strip x and z), 4 otherwise (its ends' and its front's normals, then strip x and z, where a
## body's face meets a corner). A sweep over axis(b, 0) to axis(b, axes(b) - 1) is exact for either.
static func axes(b) -> int:
	return 2 if square(b) else 4


## Axis kk of the footprint's slabs for a body of half extents rx, rz: its unit direction (nx, nz) in the strip and the slab's half width hw
## from the centre. 0: the normal of its ends (along A, square to B); 1: the normal of its front and back (along B, square to A); 2: strip x;
## 3: strip z. Square, 0 is strip x and 1 strip z, with the square box's own half widths.
static func axis(b, kk: int, rx: float, rz: float) -> void:
	_load(b)
	if _sq:
		if kk == 0 or kk == 2:
			nx = 1.0
			nz = 0.0
			hw = b.w * 0.5 + rx
		else:
			nx = 0.0
			nz = 1.0
			hw = b.d * 0.5 + rz
		return
	_axisL(kk, rx, rz)


## The face's outward normal in the strip: axis kk, sign sgn (+1 the far side along that axis, -1 the near). Sets nx, nz.
static func normal(b, kk: int, sgn: float) -> void:
	axis(b, kk, 0.0, 0.0)
	nx *= sgn
	nz *= sgn


## A body of half extents rx, rz moving in plan from strip (x0, z0) by (ddx, ddz) against the footprint: the slab method on its axes. True when
## it meets it within the move: t0 and t1 where it enters and leaves (fractions of the move), k the entry's axis and sg its outward sign. One that
## starts inside is met at t0 0 with k -1 (the caller takes the least penetration, pen). Ties go to the lower axis.
static func cross(b, x0: float, z0: float, ddx: float, ddz: float, rx: float, rz: float) -> bool:
	var px: float = SimWrap.sdx(b.x, x0)
	var pz: float = z0 - b.z
	var ta0: float = 0.0
	var ta1: float = 1.0
	var kk: int = -1
	var sgn: float = 0.0
	var inside: bool = true
	_load(b)
	var w2: float = b.w * 0.5
	var d2: float = b.d * 0.5
	for a in range(2 if _sq else 4):
		if _sq:
			nx = 1.0 if a == 0 else 0.0
			nz = 0.0 if a == 0 else 1.0
			hw = w2 + rx if a == 0 else d2 + rz
		else:
			_axisL(a, rx, rz)
		var p: float = px * nx + pz * nz
		var dd: float = ddx * nx + ddz * nz
		if p < -hw or p > hw:
			inside = false
		if absf(dd) < 1.0e-9:
			if p < -hw or p > hw:
				return false
			continue
		var ta: float = (-hw - p) / dd
		var tb: float = (hw - p) / dd
		var sa: float = -1.0
		if ta > tb:
			var tt: float = ta
			ta = tb
			tb = tt
			sa = 1.0
		if ta > ta0:
			ta0 = ta
			kk = a
			sgn = sa
		if tb < ta1:
			ta1 = tb
		if ta0 > ta1:
			return false
	t0 = 0.0 if inside else ta0
	t1 = ta1
	k = -1 if inside else kk
	sg = 0.0 if inside else sgn
	return inside or kk >= 0


## A body inside the footprint (meets): the axis it's least far into, and the way out. Sets k, sg, and that axis (nx, nz, hw).
static func pen(b, px: float, pz: float, rx: float, rz: float) -> void:
	var dx: float = SimWrap.sdx(b.x, px)
	var dz: float = pz - b.z
	var best: float = INF
	k = -1
	sg = 0.0
	_load(b)
	var w2: float = b.w * 0.5
	var d2: float = b.d * 0.5
	for a in range(2 if _sq else 4):
		if _sq:
			nx = 1.0 if a == 0 else 0.0
			nz = 0.0 if a == 0 else 1.0
			hw = w2 + rx if a == 0 else d2 + rz
		else:
			_axisL(a, rx, rz)
		var p: float = dx * nx + dz * nz
		var nearIn: float = p + hw   # how far past the near side
		var farIn: float = hw - p    # ... and the far
		var m: float = minf(nearIn, farIn)
		if m < best:
			best = m
			k = a
			sg = -1.0 if nearIn < farIn else 1.0
	axis(b, k, rx, rz)


## The body at strip (px, pz) moved out through the face on axis kk, sign sgn, to skin past it, along that axis only. Sets x (wrapped) and z.
## Square, an end (kk 0) moves x alone and a front or back (kk 1) z alone, by the square box's own sums.
static func pushOut(b, kk: int, sgn: float, px: float, pz: float, rx: float, rz: float, skin: float) -> void:
	if square(b) and kk <= 1:
		if kk == 0:
			x = SimWrap.wrap(b.x + sgn * (b.w * 0.5 + rx + skin))
			z = pz
		else:
			x = px
			z = b.z + sgn * (b.d * 0.5 + rz + skin)
		return
	axis(b, kk, rx, rz)
	var p: float = SimWrap.sdx(b.x, px) * nx + (pz - b.z) * nz
	var move: float = sgn * (hw + skin) - p
	x = SimWrap.wrap(px + move * nx)
	z = pz + move * nz
