class_name VfxSkidView
extends Node3D
## Draws what a skid leaves beside its trench (skid.gd holds it) (docs/vfx/ground-breaks.md, "A skid that tears a trench"). A torn block of the
## ground (Art, 12-22): tipped, its far end up the way the body went, its low end flush with the ground; its own top turned to the camera
## (turf, or road with its line) over its layers, a solid dark wedge under the raised end with chips at its mouth, no square corner. A sod is a
## long ragged strip. Each hinges up in 5 ticks (Audio's thud) and stays. All one mesh. Nothing tall stands in front of the fighters' line
## (Camera's rule). Reads only.

const HINGE_TICKS := 5.0              # up and settled: Audio's thud
const BAND := 0.3                     # of a block's thickness: the upper layer under its surface
const ANCHOR := 4000.0                # the blocks' mesh is built about a point this coarse along the line
const REREAD := 30                    # frames a settled block's shape is kept before the drawn ground is read again
const LINE := Color(0.72, 0.70, 0.60)  # the road's centre line on a torn piece of paving

var slabs := MeshInstance3D.new()      # every torn block, one mesh
var blocks: int = 0                    # how many are drawn (the tests)
const TURNING_REREAD := 8              # ... and how old, in frames, a shape in front of the line must be to be made again while the line turns
const AGAIN_PER_FRAME := 2             # how many kept shapes may be made again in one frame (a new or rising block is made when it needs it)
var _built: Dictionary = {}            # Piece -> [vertices, colours, the frame they were made, rising, x from the anchor, z, yaw, the line has turned since, the planet's height under it, where the pane held that, the frame its shape last changed]
var _turn_tick: int = -1000            # the tick the line last turned under the kept shapes
var made_again: int = 0                # how many kept shapes were made again in the last frame (the tests)
var _anchor: float = INF
var _frame: int = 0
var _sig: Array = []
var _turns: int = 0                         # the emitter's count of line turns the kept shapes belong to
var _yaw: float = 0.0                       # of the piece being built: how far it is turned, about (_ax, _az)
var _ax: float = 0.0
var _az: float = 0.0
var ground_over: Callable = Callable()      # the tests: the ground's height at (x, z)
var _verts := PackedVector3Array()
var _cols := PackedColorArray()


static func _mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://render/vfx/shaders/skid.gdshader")    # the ground's own placement, so a far piece doesn't float
	return m


func _ready() -> void:
	slabs.mesh = ArrayMesh.new()
	slabs.material_override = _mat()
	slabs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slabs.custom_aabb = AABB(Vector3(-40000.0, -12000.0, -1200.0), Vector3(80000.0, 60000.0, 2400.0))
	add_child(slabs)


## A flat or a four-sided face, one colour.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		_verts.append(v)
		_cols.append(col)


## One block in the mesh's own space (x from the anchor, y and z as the world's), its tilt at this age.
func _block(S: SimState, p: VfxSkid.Piece, tilt: float) -> void:
	var x0: float = SimWrap.sdx(_anchor, p.x)
	var front: float = p.z + p.d * 0.5
	var rear: float = front - p.d
	var y0: float = _ground(S, p.x, front)
	var fall: float = _ground(S, p.x, rear) - y0      # the ground beside the line slopes: the back edge goes with it
	var ca: float = cos(tilt)
	var sa: float = sin(tilt)
	var show: float = p.t * VfxSkid.TOP_SHOW
	# (along the block, down from its surface) to the world, at a depth; lift raises the top's back edge toward the camera's view
	var at := func(u: float, v: float, z: float, lift: float) -> Vector3:
		return Vector3(x0 + p.dir * (u * ca - (v + lift) * sa), y0 + fall * (front - z) / p.d + u * sa + (v + lift) * ca, z)
	var n: int = p.top.size()
	for i in range(n - 1):
		var a: Vector2 = p.top[i]
		var b: Vector2 = p.top[i + 1]
		var am: float = maxf(a.y - p.t * BAND, -p.t)
		var bm: float = maxf(b.y - p.t * BAND, -p.t)
		# the layers: the one under the surface follows the torn edge, the lower one is the rest
		_quad(at.call(a.x, a.y, front, 0.0), at.call(b.x, b.y, front, 0.0), at.call(b.x, bm, front, 0.0), at.call(a.x, am, front, 0.0), p.col)
		_quad(at.call(a.x, am, front, 0.0), at.call(b.x, bm, front, 0.0), at.call(b.x, -p.t, front, 0.0), at.call(a.x, -p.t, front, 0.0), p.low)
		# the skin: the ground it was, turned to the camera
		_quad(at.call(a.x, a.y, front, 0.0), at.call(b.x, b.y, front, 0.0), at.call(b.x, b.y, rear, show), at.call(a.x, a.y, rear, show), p.cover)
		if p.road and i == 0:
			var far_u: float = p.top[n - 2].x * 0.9
			var near_u: float = far_u * 0.2
			var drop: float = p.top[n - 2].y
			var lz0: float = front - p.d * 0.45
			var lz1: float = front - p.d * 0.62
			_quad(at.call(near_u, 0.0, lz0, show * 0.45 + 1.0), at.call(far_u, drop, lz0, show * 0.45 + 1.0), at.call(far_u, drop, lz1, show * 0.62 + 1.0), at.call(near_u, 0.0, lz1, show * 0.62 + 1.0), LINE)
	var end: Vector2 = p.top[n - 1]
	_quad(at.call(end.x, end.y, front, 0.0), at.call(end.x, -p.t, front, 0.0), at.call(end.x, -p.t, rear, show), at.call(end.x, end.y, rear, show), p.low)
	# the dark wedge under the raised end: all that lies between the block's underside and the ground, so no sky or grass shows through
	var heel: Vector3 = at.call(0.0, -p.t, front - 3.0, 0.0)
	var tip: Vector3 = at.call(p.w, -p.t, front - 3.0, 0.0)
	var g0: float = _ground(S, SimWrap.wrap(_anchor + heel.x), front - 3.0)
	var g1: float = _ground(S, SimWrap.wrap(_anchor + tip.x), front - 3.0)
	if tip.y > g1:
		var foot := Vector3(heel.x, minf(g0, heel.y) - 6.0, front - 3.0)
		var mouth := Vector3(tip.x, g1 - 6.0, front - 3.0)
		_quad(heel, tip, mouth, foot, p.deep)
		_quad(tip, Vector3(tip.x, tip.y + fall, rear), Vector3(tip.x, g1 + fall - 6.0, rear), mouth, p.deep)
	for k in range(p.bits.size()):
		var bit: Array = p.bits[k]
		var bx: float = x0 + p.dir * float(bit[0])
		var s: float = float(bit[1])
		var bz: float = front + 4.0 + 3.0 * float(k)
		var by: float = _ground(S, SimWrap.wrap(_anchor + bx), bz)
		_quad(Vector3(bx - s * 0.6, by - 2.0, bz), Vector3(bx - s * 0.2, by + s * 0.7, bz), Vector3(bx + s * 0.35, by + s * 0.55, bz), Vector3(bx + s * 0.6, by - 2.0, bz), p.col if k % 2 == 0 else p.cover)


## Whether the ground behind the line falls away where this sod was torn, so that it would not be seen there.
func _falls(S: SimState, p: VfxSkid.Piece) -> bool:
	var drop: float = 0.0
	for k: float in [0.15, 0.5, 0.85]:
		var x: float = SimWrap.wrap(p.x + p.dir * p.w * k)
		drop += (_ground(S, x, p.line + p.half) - _ground(S, x, p.line - p.half - p.d)) / 3.0
	return drop > VfxSkid.SOD_FALL_BH * VfxSkidSteps.BH


## A sod: a long ragged strip of turf torn up and dropped, humped and drooping, a thin soil side under its turf and blades of grass along it.
## It never stands. Where the ground behind the line falls away it lies nearly flat on the camera's side instead, on the ground as drawn there.
## grow: rising, 0 to 1.
func _sod(S: SimState, p: VfxSkid.Piece, grow: float) -> void:
	var bh: float = VfxSkidSteps.BH
	if p.near < 0:
		p.near = 1 if _falls(S, p) else 0
	var near: bool = p.near == 1
	var x0: float = SimWrap.sdx(_anchor, p.x)
	var front: float = p.line + p.half + p.d if near else p.z + p.d * 0.5
	var rear: float = front - p.d
	var n: int = p.top.size()
	var peak: float = 0.0
	for pt: Vector2 in p.top:
		peak = maxf(peak, pt.y)
	if near:
		grow *= minf(1.0, (VfxSkid.SOD_NEAR_BH - VfxSkid.SOD_SHOW_BH) * bh / maxf(peak, 1.0))
	# the ground under each point of its line, at both edges: a long strip follows it
	var gf := PackedFloat32Array()
	var gr := PackedFloat32Array()
	for pt: Vector2 in p.top:
		var x: float = SimWrap.wrap(p.x + p.dir * pt.x)
		VfxGround.short = false
		_most = 12
		var f_y: float = _drawn(S, x, front) + 1.5 if near else _ground(S, x, front)
		var r_y: float = _drawn(S, x, rear) + 1.5 if near else _ground(S, x, rear)
		_most = 0
		if VfxGround.short:
			_cut = true
			break
		gf.append(f_y)
		gr.append(r_y)
	n = gf.size()
	if n < 2:
		return
	var show: float = VfxSkid.SOD_SHOW_BH * bh     # the turf seen from over it
	var turf: Color = p.cover.darkened(0.2)
	var under := PackedFloat32Array()
	for i in range(n):      # no even thickness: it was torn
		var t: float = p.t * (0.55 + 0.9 * fposmod(float(i) * 0.618 + p.x * 0.013, 1.0))
		under.append(maxf(p.top[i].y * grow - (0.0 if i == 0 or i == n - 1 else t), -3.0))
	var at := func(i: int, v: float) -> Vector3:      # point i of its line, v over the ground at the front edge
		return Vector3(x0 + p.dir * p.top[i].x, gf[i] + v, front)
	var back := func(i: int, v: float) -> Vector3:
		return Vector3(x0 + p.dir * p.top[i].x, gr[i] + v, rear)
	for i in range(n - 1):
		var av: float = p.top[i].y * grow
		var bv: float = p.top[i + 1].y * grow
		var am: float = lerpf(av, under[i], 0.4)
		var bm: float = lerpf(bv, under[i + 1], 0.4)
		_quad(at.call(i, av), at.call(i + 1, bv), at.call(i + 1, bm), at.call(i, am), turf)       # the turf's lip
		_quad(at.call(i, am), at.call(i + 1, bm), at.call(i + 1, under[i + 1]), at.call(i, under[i]), p.col)   # its soil
		if not near and i >= 1 and i <= n - 3:      # shadow only under the hump
			_quad(at.call(i, under[i]), at.call(i + 1, under[i + 1]), at.call(i + 1, -5.0), at.call(i, -5.0), p.deep)
		_quad(at.call(i, av), at.call(i + 1, bv), back.call(i + 1, bv + show), back.call(i, av + show), p.cover)
		# blades of grass along both edges, only where it can stand a little
		var room: float = 0.0 if near else p.tuft * grow
		for edge in [[0.0, turf], [show, p.cover]]:
			var fr: float = fposmod(float(i) * 0.37 + p.x * 0.021 + float(edge[0]) * 0.11, 1.0)
			if fr > 0.8 or room <= 0.0:
				continue
			var q: float = 0.2 + 0.6 * fr
			var u: float = lerpf(p.top[i].x, p.top[i + 1].x, q)
			var high_edge: bool = float(edge[0]) > 0.0
			var gy: float = lerpf(gr[i], gr[i + 1], q) if high_edge else lerpf(gf[i], gf[i + 1], q)
			var y: float = gy + lerpf(av, bv, q) + float(edge[0]) - 1.0
			var z: float = rear if high_edge else front + 1.0
			var w: float = room * 0.8
			_quad(Vector3(x0 + p.dir * (u - w), y, z), Vector3(x0 + p.dir * (u + p.dir * w * (fr - 0.4)), y + room * (0.55 + 0.45 * fr), z), Vector3(x0 + p.dir * (u + w * 0.25), y + room * 0.3, z), Vector3(x0 + p.dir * (u + w), y, z), edge[1])


## Put the blocks in sight into the one mesh: a settled block's shape is kept, a rising one is remade.
func _blocks(sk: VfxSkid, S: SimState, cam_x: float, half_w: float) -> void:
	_frame += 1
	var anchor: float = floorf(cam_x / ANCHOR) * ANCHOR
	if sk.pin.turns != _turns:      # the line turned: the kept shapes go round with it, and the ground is read again once it has stopped
		_turns = sk.pin.turns
		_turn_tick = S.tick
		for made_: Array in _built.values():
			made_[7] = true
	_anchor = anchor
	var turning: bool = S.tick >= _turn_tick and S.tick - _turn_tick < VfxPin.SETTLED_TICKS
	var again: int = AGAIN_PER_FRAME
	made_again = 0
	var all := PackedVector3Array()
	var cols := PackedColorArray()
	var sig: Array = [anchor, _turns]
	var live: Dictionary = {}
	blocks = 0
	for p: VfxSkid.Piece in sk.pieces:
		var made = _built.get(p)
		if made != null:
			live[p] = made      # kept while the piece is, in sight or not
		if absf(SimWrap.sdx(cam_x, p.x)) > half_w + 400.0:
			continue
		var age: float = float(sk.tick - p.born)
		var rising: bool = age < HINGE_TICKS
		var fresh: bool = made == null or rising or bool(made[3])
		# (through a turn too for a block or a strip in front of the line, each in its turn: they are long, and the near ground slopes away under them)
		if not fresh and again > 0 and ((bool(made[7]) or _frame - int(made[2]) >= REREAD) if not turning else (p.z > 0.0 and _frame - int(made[2]) >= TURNING_REREAD)):
			fresh = true
			again -= 1
			made_again += 1
		if fresh and not VfxGround.room(_pane, S.tick, 7):      # the rest next picture; a built one keeps its shape
			if made == null:
				continue
			fresh = false
		if fresh:
			# hinges up from the ground, a little past its tilt, and back on the thud
			var up: float = 1.1 * sin(clampf(age / 3.0, 0.0, 1.0) * PI * 0.5) if age < 3.0 else lerpf(1.1, 1.0, clampf((age - 3.0) / (HINGE_TICKS - 3.0), 0.0, 1.0))
			_verts = PackedVector3Array()
			_cols = PackedColorArray()
			_yaw = p.yaw
			_cut = false
			_ax = p.x
			_az = p.z
			if p.shape == "sod":
				_sod(S, p, up)
			else:
				_block(S, p, p.ang * up)
			_yaw = 0.0
			if p.yaw != 0.0:
				_verts = VfxPin.turn_verts(_verts, SimWrap.sdx(_anchor, p.x), p.z, p.yaw)
			var yc: float = VfxPin.planet_y(_tiles, p.x, p.z) if not ground_over.is_valid() else 0.0
			var had = made
			made = [_verts, _cols, _frame, rising or _cut, SimWrap.sdx(_anchor, p.x), p.z, p.yaw, false, yc, VfxPin.held(_tiles, p.x, p.z, yc), _frame]
			if had != null and made[0] == had[0]:      # nothing moved: the merged mesh stands
				made[10] = had[10]
		else:
			var x_now: float = SimWrap.sdx(_anchor, p.x)
			var lift: float = VfxPin.held(_tiles, p.x, p.z, made[8]) if turning else float(made[9])
			if x_now != float(made[4]) or p.z != float(made[5]) or p.yaw != float(made[6]) or lift != float(made[9]):
				made[0] = VfxPin.carried(made[0], made[4], made[5], made[6], x_now, p.z, p.yaw, lift - float(made[9]))
				made[4] = x_now
				made[5] = p.z
				made[6] = p.yaw
				made[9] = lift
		live[p] = made
		all.append_array(made[0])
		cols.append_array(made[1])
		sig.append(p.get_instance_id())
		sig.append(made[10])
		sig.append(made[9])
		blocks += 1
	_built = live
	slabs.position.x = SimWrap.sdx(cam_x, _anchor)
	if sig == _sig:
		return
	_sig = sig
	var mesh: ArrayMesh = slabs.mesh
	mesh.clear_surfaces()
	if not all.is_empty():
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = all
		arr[Mesh.ARRAY_COLOR] = cols
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


var _field = null      # the drawing pane's tile ground (RenderTileField), read only; null: the sim's ground
var _pane = null       # the pane itself: its ground_drawn answers for any depth, where it has one (Rendering's sliding-body)
var _tiles = null      # and its drawer (RenderTileGround), for the ground as drawn in front of the line


## The ground's height where a piece stands, as this pane draws it: beside the line the drawn ground can sit well over the sim's.
var _most: int = 0      # above 0 while a strip is read: its budget
var _cut: bool = false


func _ground(S: SimState, x: float, z: float) -> float:
	if _yaw != 0.0:
		var at: Vector2 = VfxPin.turned(x, z, _ax, _az, _yaw)
		x = at.x
		z = at.y
	if ground_over.is_valid():
		return ground_over.call(x, z)
	if _pane != null and _pane.has_method("ground_drawn"):
		return VfxGround.height(S, _pane, x, z, 600, _most)      # the triangle on the screen, the near ground held down as drawn
	if _field != null:
		var d: Vector3 = _field.dir_at(x, z, S.frame)
		var h: float = _field.height_at(d)
		if h != 0.0:
			# the crater bowls are drawn by the ground's vertex stage, over its tiles (read only: WorldStore.bowlsAt)
			return h + (WorldStore.bowlsAt(S, d.x, d.y, d.z) if _field.field_world and int(S.storeN) > 0 else 0.0)
	return WorldTerrain.groundY(S, x, z)


## In front of the line the pane pulls its ground down under the sight line: what lies there lies on that (drawn_at, Camera's read).
func _drawn(S: SimState, x: float, z: float) -> float:
	var y: float = _ground(S, x, z)
	if _tiles == null or ground_over.is_valid() or _pane.has_method("ground_drawn"):
		return y
	var at: Vector2 = VfxPin.turned(x, z, _ax, _az, _yaw) if _yaw != 0.0 else Vector2(x, z)
	return _tiles.drawn_at(_field.dir_at(at.x, at.y, S.frame), y)


func clear() -> void:
	if slabs.mesh != null:
		(slabs.mesh as ArrayMesh).clear_surfaces()
	_built.clear()
	_turn_tick = -1000
	_sig = []
	blocks = 0


func update(sk: VfxSkid, S: SimState, cam_x: float, half_w: float, pane = null) -> void:
	_pane = pane
	_tiles = pane.get("_tiles") if pane != null else null
	_field = _tiles.field if _tiles != null else null
	sk.field = _field
	_blocks(sk, S, cam_x, half_w)
