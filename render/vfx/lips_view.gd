class_name VfxLipsView
extends Node3D
## Draws the torn turf and clods along a trench's lips (lips.gd holds them), all one mesh with the slabs' shader. Each lies whole on the
## ground as drawn, from the tick it is torn: no rise, no fade. One on the camera's side gives way while a body stands right over it.
## Reads only.

const ANCHOR := 4000.0                # the mesh is built about a point this coarse along the line
const REREAD := 30                    # frames a piece's shape is kept before the drawn ground is read again
const AGAIN_PER_FRAME := 4            # how many kept shapes may be made again in one frame (a new piece is made when it appears)
const BODY_BH := 0.9                  # a body this near along the line, and a camera-side piece this close to it in depth, is not drawn
const DEPTH_BH := 1.2
const BEHIND_BH := 1.5                 # the world opens the trench about its half width behind the body: a piece waits until that and this much more

var mesh_at := MeshInstance3D.new()
var drawn: int = 0                    # how many are drawn (the tests)
var ground_over: Callable = Callable()      # the tests: the ground's height at (x, z)
var _built: Dictionary = {}           # Piece -> [vertices, colours, the frame they were made, x from the anchor, z, yaw, the line has turned since, the planet's height under it, where the pane held that, the frame its shape last changed]
var _turn_tick: int = -1000           # the tick the line last turned under the kept shapes
var _next: int = 0                     # where the round of re-reads goes on from: each clod has its turn
var made_again: int = 0               # how many kept shapes were made again in the last frame (the tests)
var _anchor: float = INF
var _frame: int = 0
var _verts := PackedVector3Array()
var _cols := PackedColorArray()
var _sig: Array = []
var _turns: int = 0
var _yaw: float = 0.0                 # of the piece being built: how far it is turned, about (_ax, _az)
var _ax: float = 0.0
var _az: float = 0.0
var _field = null
var _pane = null
var _tiles = null


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://render/vfx/shaders/skid.gdshader")    # the ground's own placement, so a far piece doesn't float
	mesh_at.mesh = ArrayMesh.new()
	mesh_at.material_override = m
	mesh_at.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_at.custom_aabb = AABB(Vector3(-40000.0, -12000.0, -1200.0), Vector3(80000.0, 60000.0, 2400.0))
	add_child(mesh_at)


func _ground(S: SimState, x: float, z: float) -> float:
	if _yaw != 0.0:
		var at: Vector2 = VfxPin.turned(x, z, _ax, _az, _yaw)
		x = at.x
		z = at.y
	if ground_over.is_valid():
		return ground_over.call(x, z)
	if _pane != null and _pane.has_method("ground_drawn"):
		return _pane.ground_drawn(S, x, z)
	var y: float = WorldTerrain.groundY(S, x, z)
	if _field != null:
		var d: Vector3 = _field.dir_at(x, z, S.frame)
		var h: float = _field.height_at(d)
		if h != 0.0:
			y = h + (WorldStore.bowlsAt(S, d.x, d.y, d.z) if _field.field_world and int(S.storeN) > 0 else 0.0)
		if _tiles != null and z > 0.0:
			y = _tiles.drawn_at(d, y)
	return y


## Put a piece on the lip of the trench as it is cut: the first place out from the line, on its side, where the world's trench record digs
## less than dugMin (where the soil line ends). Read from the record, not the drawn tiles, which catch up over several frames. False while
## nothing is cut there yet.
func _place(S: SimState, p: VfxLips.Piece) -> bool:
	if _field == null or not _field.field_world or ground_over.is_valid():
		return true      # no cut to read: the trench's own half width stands
	var least: float = float(RenderCraterBands.data().get("dugMin", 8.0))
	var dug := func(u: float) -> bool:
		var at: Vector2 = VfxPin.turned(p.x, p.line + p.side * u, p.x, p.line, p.yaw)
		var d: Vector3 = _field.dir_at(at.x, at.y, S.frame)
		return -float(WorldStore.parts(S, d.x, d.y, d.z)[1]) > least
	if not dug.call(0.0):
		return false
	var bh: float = VfxSkidSteps.BH
	var lo: float = 0.0
	var hi: float = 0.0
	while hi < 8.0 * bh and dug.call(hi):
		lo = hi
		hi += 0.8 * bh
	for i in range(5):
		var m: float = (lo + hi) * 0.5
		if dug.call(m):
			lo = m
		else:
			hi = m
	var on: Vector2 = VfxPin.turned(p.x, p.line + p.side * maxf(lo + p.off, 0.6 * bh), p.x, p.line, p.yaw)      # out across the trench as it runs
	p.x = on.x
	p.z = on.y
	return true


func _make(S: SimState, p: VfxLips.Piece) -> Array:
	_verts = PackedVector3Array()
	_cols = PackedColorArray()
	var x0: float = SimWrap.sdx(_anchor, p.x)
	var n: int = p.base.size()
	var low: Array = []
	var high: Array = []
	var mid_y: float = _ground(S, p.x, p.z) if p.lay > 0.0 else 0.0
	_yaw = p.yaw
	_ax = p.x
	_az = p.z
	for i in range(n):
		var b: Vector2 = p.base[i]
		var h: Vector2 = p.head[i]
		var gb: float = _ground(S, SimWrap.wrap(p.x + b.x), p.z + b.y)
		var gh: float = _ground(S, SimWrap.wrap(p.x + h.x), p.z + h.y)
		if p.lay > 0.0:      # it lies as one piece: the wall's slope under it does not stand it on end
			gb = clampf(gb, mid_y - p.lay, mid_y + p.lay)
			gh = clampf(gh, mid_y - p.lay, mid_y + p.lay)
		low.append(Vector3(x0 + b.x, gb - 1.0, p.z + b.y))
		high.append(Vector3(x0 + h.x, gh + p.rise[i], p.z + h.y))
	_yaw = 0.0
	for i in range(n):      # the sides: the one turned to the camera is the fresh earth
		var j: int = (i + 1) % n
		var mid: Vector2 = (p.base[i] + p.base[j]) * 0.5
		var col: Color = p.front if mid.y > 0.0 else p.shade
		_tri(low[i], low[j], high[j], col)
		_tri(low[i], high[j], high[i], col)
	for i in range(1, n - 1):
		_tri(high[0], high[i], high[i + 1], p.top)
	if p.yaw != 0.0:
		_verts = VfxPin.turn_verts(_verts, x0, p.z, p.yaw)
	var yc: float = VfxPin.planet_y(_tiles, p.x, p.z) if not ground_over.is_valid() else 0.0
	return [_verts, _cols, _frame, x0, p.z, p.yaw, false, yc, VfxPin.held(_tiles, p.x, p.z, yc), _frame]


func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	_verts.append(a)
	_verts.append(b)
	_verts.append(c)
	_cols.append(col)
	_cols.append(col)
	_cols.append(col)


func _hidden(S: SimState, p: VfxLips.Piece) -> bool:
	if p.side < 0.0:
		return false
	var bh: float = VfxSkidSteps.BH
	for f in S.fighters:
		if absf(SimWrap.sdx(f.x, p.x)) < BODY_BH * bh and p.z - f.z < DEPTH_BH * bh:
			return true
	return false


func update(lips: VfxLips, S: SimState, cam_x: float, half_w: float, pane = null) -> void:
	_pane = pane
	_tiles = pane.get("_tiles") if pane != null else null
	_field = _tiles.field if _tiles != null else null
	lips.field = _field
	_frame += 1
	var anchor: float = floorf(cam_x / ANCHOR) * ANCHOR
	if lips.pin.turns != _turns:      # the line turned: the kept shapes go round with it, and the ground is read again once it has stopped
		_turns = lips.pin.turns
		_turn_tick = S.tick
		for made_: Array in _built.values():
			made_[6] = true
	_anchor = anchor
	var turning: bool = S.tick >= _turn_tick and S.tick - _turn_tick < VfxPin.SETTLED_TICKS
	made_again = 0
	var all := PackedVector3Array()
	var cols := PackedColorArray()
	var sig: Array = [anchor, _turns]
	var live: Dictionary = {}
	drawn = 0
	# which kept shapes are made again this frame: the next due ones in turn, round the whole lot (from the top of the list every time, the ones far down it would never have theirs)
	var pick: Dictionary = {}
	var n: int = lips.pieces.size()
	var seen: int = 0
	while not turning and seen < n and pick.size() < AGAIN_PER_FRAME:
		var q: VfxLips.Piece = lips.pieces[(_next + seen) % n]
		seen += 1
		var had = _built.get(q)
		if had != null and (bool(had[6]) or _frame - int(had[2]) >= REREAD) and absf(SimWrap.sdx(cam_x, q.x)) <= half_w + 200.0:
			pick[q] = true
	_next = (_next + seen) % maxi(n, 1)
	for p: VfxLips.Piece in lips.pieces:
		var made = _built.get(p)
		if made != null:
			live[p] = made      # kept while the piece is, in sight or not
		if absf(SimWrap.sdx(cam_x, p.x)) > half_w + 200.0 or _hidden(S, p):
			continue
		if not p.placed:      # once: it takes its place on the lip when the trench is its full width there, and stays
			var body = S.fighters[p.slot]
			if body.slide > 0.0 and absf(SimWrap.sdx(p.x, body.x)) < p.half + BEHIND_BH * VfxSkidSteps.BH:
				continue
			if not _place(S, p):
				continue
			p.placed = true
		if made == null:
			made = _make(S, p)
		elif pick.has(p):
			var had: Array = made
			made = _make(S, p)
			if made[0] == had[0]:      # nothing moved: the merged mesh stands
				made[9] = had[9]
			made_again += 1
		else:
			var x_now: float = SimWrap.sdx(_anchor, p.x)
			var lift: float = VfxPin.held(_tiles, p.x, p.z, made[7]) if turning else float(made[8])
			if x_now != float(made[3]) or p.z != float(made[4]) or p.yaw != float(made[5]) or lift != float(made[8]):
				made[0] = VfxPin.carried(made[0], made[3], made[4], made[5], x_now, p.z, p.yaw, lift - float(made[8]))
				made[3] = x_now
				made[4] = p.z
				made[5] = p.yaw
				made[8] = lift
		live[p] = made
		all.append_array(made[0])
		cols.append_array(made[1])
		sig.append(p.get_instance_id())
		sig.append(made[9])
		sig.append(made[8])
		drawn += 1
	_built = live
	mesh_at.position.x = SimWrap.sdx(cam_x, _anchor)
	if sig == _sig:
		return
	_sig = sig
	var mesh: ArrayMesh = mesh_at.mesh
	mesh.clear_surfaces()
	if not all.is_empty():
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = all
		arr[Mesh.ARRAY_COLOR] = cols
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func clear() -> void:
	if mesh_at.mesh != null:
		(mesh_at.mesh as ArrayMesh).clear_surfaces()
	_built.clear()
	_turn_tick = -1000
	_sig = []
	drawn = 0
