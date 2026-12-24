class_name VfxPin
extends RefCounted
## What lies on the ground keeps its place on the planet. An emitter keeps each piece by its strip x and depth z on the sim's line; when
## the line turns (a swing, a ring merging), each kept place is put back: where its planet point lies on the line now, and turned by as
## much as the line has, so it stays where the trench is (the way crack_mesh.gd holds its cracks). Reads S.frame only.

const STEP := 75.0      # units along the old line, to read which way it now runs

var turns: int = 0      # how many times the line has moved under the kept places (a view remakes what it holds)
var _now = null         # the frame the kept places belong to
var _old = null


## Call once a tick, before places are read or added. True when the line has moved since the last call: then move() every kept place.
func due(S: SimState) -> bool:
	if S.frame == null:
		_now = null
		return false
	if _now == null:
		_now = S.frame.copy()
		return false
	if VfxCrackMesh.same_frame(_now, S.frame):
		return false
	_old = _now
	_now = S.frame.copy()
	turns += 1
	return true


## A kept (x, z) on the old line: [x, z] on the line now, and the angle its x axis has turned by (x toward z).
func move(x: float, z: float) -> PackedFloat64Array:
	var a: PackedFloat64Array = strip(_now, dir(_old, x, z))
	var b: PackedFloat64Array = strip(_now, dir(_old, SimWrap.wrap(x + STEP), z))
	return PackedFloat64Array([a[0], a[1], atan2(b[1] - a[1], SimWrap.sdx(a[0], b[0]))])


## The planet's direction at strip x, depth z on a line: the line's point turned toward the camera by z / R (SimField.placeIn's sums).
static func dir(fr, x: float, z: float) -> PackedFloat64Array:
	var a: float = SimWrap.sdx(fr.x0, x) / SimField.R
	var c: float = cos(a)
	var s: float = sin(a)
	var b: float = z / SimField.R
	var cb: float = cos(b)
	var sb: float = sin(b)
	return PackedFloat64Array([
		(fr.px * c + fr.tx * s) * cb + (fr.ty * fr.pz - fr.tz * fr.py) * sb,
		(fr.py * c + fr.ty * s) * cb + (fr.tz * fr.px - fr.tx * fr.pz) * sb,
		(fr.pz * c + fr.tz * s) * cb + (fr.tx * fr.py - fr.ty * fr.px) * sb])


## Its inverse: a direction's [strip x, depth z] on a line (SimField.stripIn's sums).
static func strip(fr, q: PackedFloat64Array) -> PackedFloat64Array:
	var nz: float = asin(clampf(q[0] * (fr.ty * fr.pz - fr.tz * fr.py) + q[1] * (fr.tz * fr.px - fr.tx * fr.pz) + q[2] * (fr.tx * fr.py - fr.ty * fr.px), -1.0, 1.0))
	var along: float = atan2(q[0] * fr.tx + q[1] * fr.ty + q[2] * fr.tz, q[0] * fr.px + q[1] * fr.py + q[2] * fr.pz)
	return PackedFloat64Array([SimWrap.wrap(fr.x0 + SimField.R * along), SimField.R * nz])


## A mesh's vertices (x from an anchor, z the world's), turned by yaw about the upright through (ax, az).
static func turn_verts(verts: PackedVector3Array, ax: float, az: float, yaw: float) -> PackedVector3Array:
	var c: float = cos(yaw)
	var s: float = sin(yaw)
	for i in range(verts.size()):
		var v: Vector3 = verts[i]
		var dx: float = v.x - ax
		var dz: float = v.z - az
		verts[i] = Vector3(ax + dx * c - dz * s, v.y, az + dx * s + dz * c)
	return verts


## A place (x, z) of a piece anchored at (ax, az) and turned by yaw: its offset from the anchor, turned.
static func turned(x: float, z: float, ax: float, az: float, yaw: float) -> Vector2:
	var dx: float = SimWrap.sdx(ax, x)
	var dz: float = z - az
	var c: float = cos(yaw)
	var s: float = sin(yaw)
	return Vector2(SimWrap.wrap(ax + dx * c - dz * s), az + dx * s + dz * c)


## Kept vertices of a piece carried to where the piece is now (x from the mesh's anchor, z the world's, turned by yaw): a rigid move about the upright
## through it, so no ground triangle is read while the line turns. from and to: [x, z, yaw]. Heights are the planet's and stay, but for up: how much the pane's
## near ground has moved under it (held, below).
static func carried(verts: PackedVector3Array, fx: float, fz: float, fyaw: float, tx: float, tz: float, tyaw: float, up: float = 0.0) -> PackedVector3Array:
	var turn := Basis(Vector3.UP, -(tyaw - fyaw))      # (Basis turns z toward x; yaw is x toward z)
	return Transform3D(turn, Vector3(tx, up, tz) - turn * Vector3(fx, 0.0, fz)) * verts


## Ticks without a turn before the line is taken to have stopped.
const SETTLED_TICKS := 3


## Where the pane holds a planet height y at strip x and depth z: in front of the line it pulls its near ground down under the sight line, and what lies there
## goes down with it (RenderTileGround.drawn_at, Camera's read: a point, not a triangle). tiles: the pane's ground; null, or behind the line: y itself.
static func held(tiles, x: float, z: float, y: float) -> float:
	if tiles == null or z <= 0.0:
		return y
	return tiles.drawn_at(tiles.under(x, z), y)


## The planet's own height there, as the tiles have it (what held is asked about).
static func planet_y(tiles, x: float, z: float) -> float:
	return tiles.field.height_at(tiles.under(x, z)) if tiles != null else 0.0
