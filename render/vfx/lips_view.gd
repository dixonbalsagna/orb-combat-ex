class_name VfxLipsView
extends Node3D
## Draws the torn turf and clods along a trench's lips (lips.gd holds them) with the slabs' shader, in meshes of CHUNK clods in the order
## they were torn, so a new one rebuilds only the last. Each lies whole on the ground as drawn: no rise, no fade. One on the camera's side
## gives way while a body stands right over it. A clod's shape is made once and the other pane takes it (lips.gd `shared`); only so many
## are placed and made in a frame, the newest first. Reads only.

const CHUNK := 64                     # clods to a mesh
const NEW_PER_FRAME := 6              # how many shapes a pane makes afresh for clods it has not drawn (one the other pane made costs it one read)
const PLACE_PER_FRAME := 6            # how many clods may take their place on the lip in a frame
const PLACE_WAIT := 3                 # ticks before a clod whose lip was not cut yet is asked again
const SAME_GROUND := 2.0              # the other pane's shape is taken when this pane draws the ground under its middle this close
const SHARED_AGE := 8                 # ticks: a re-read takes the other pane's read when it is this fresh
const LOOKED_AT := 48                 # how many kept shapes are looked at in a frame for one that is due
const REREAD := 30                    # frames a piece's shape is kept before the drawn ground is read again
const AGAIN_PER_FRAME := 4            # how many kept shapes may be made again in one frame
const BODY_BH := 0.9                  # a body this near along the line, and a camera-side piece this close to it in depth, is not drawn
const DEPTH_BH := 1.2
const BEHIND_BH := 1.5                 # the world opens the trench about its half width behind the body: a piece waits until that and this much more

var drawn: int = 0                    # how many are drawn (the tests)
var ground_over: Callable = Callable()      # the tests: the ground's height at (x, z)
var new_limit: int = NEW_PER_FRAME    # (the tests raise these)
var place_limit: int = PLACE_PER_FRAME
var _built: Dictionary = {}           # Piece -> [vertices about its own (x, z), colours, the frame they were read, the drawn ground at its middle, times read again, yaw, the line has turned since, the planet's height under it, where the pane held that]
var _waiting: Array = []              # clods not drawn yet, oldest first
var _chunks: Dictionary = {}          # serial / CHUNK -> {node, list (built, by serial), x, dirty, hidden, lo, hi}
var _count: int = 0                   # of lips.pieces at the last look, and its first and last serial
var _first: int = -1
var _last: int = -1
var _tried: Dictionary = {}           # Piece -> the tick its lip was asked for and was not cut
var _material: ShaderMaterial = null
var _turn_tick: int = -1000           # the tick the line last turned under the kept shapes
var _next: int = 0                    # where the round of re-reads goes on from: each clod has its turn
var made_again: int = 0               # how many kept shapes were read again in the last frame (the tests)
var _frame: int = 0
var _verts := PackedVector3Array()
var _cols := PackedColorArray()
var _turns: int = 0
var _yaw: float = 0.0                 # of the piece being built: how far it is turned, about (_ax, _az)
var _ax: float = 0.0
var _az: float = 0.0
var _field = null
var _pane = null
var _tiles = null


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = preload("res://render/vfx/shaders/skid.gdshader")    # the ground's own placement, so a far piece doesn't float


func _chunk(id: int) -> Dictionary:
	var c = _chunks.get(id)
	if c == null:
		var node := MeshInstance3D.new()
		node.mesh = ArrayMesh.new()
		node.material_override = _material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-40000.0, -12000.0, -1200.0), Vector3(80000.0, 60000.0, 2400.0))
		add_child(node)
		c = {"node": node, "list": [], "x": 0.0, "dirty": true, "hidden": 0, "lo": 0.0, "hi": 0.0}
		_chunks[id] = c
	return c


## Keep a clod in its mesh, in the order torn.
func _enter(p: VfxLips.Piece) -> void:
	var c: Dictionary = _chunk(p.serial / CHUNK)
	var list: Array = c.list
	if list.is_empty():
		c.x = p.x
		c.lo = 0.0
		c.hi = 0.0
	var at: int = list.size()
	while at > 0 and (list[at - 1] as VfxLips.Piece).serial > p.serial:
		at -= 1
	list.insert(at, p)
	var along: float = SimWrap.sdx(c.x, p.x)
	c.lo = minf(c.lo, along)
	c.hi = maxf(c.hi, along)
	c.dirty = true


## Every drawn point, about x = 0 of the camera last given (the tests).
func points() -> PackedVector3Array:
	var out := PackedVector3Array()
	var ids: Array = _chunks.keys()
	ids.sort()
	for id in ids:
		var node: MeshInstance3D = _chunks[id].node
		if (node.mesh as ArrayMesh).get_surface_count() > 0:
			out.append_array(Transform3D(Basis(), node.position) * ((node.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return out


func meshes() -> int:
	var n: int = 0
	for c: Dictionary in _chunks.values():
		n += mini((c.node.mesh as ArrayMesh).get_surface_count(), 1)
	return n


var _most: int = 0


func _ground(S: SimState, x: float, z: float) -> float:
	if _yaw != 0.0:
		var at: Vector2 = VfxPin.turned(x, z, _ax, _az, _yaw)
		x = at.x
		z = at.y
	if ground_over.is_valid():
		return ground_over.call(x, z)
	if _pane != null and _pane.has_method("ground_drawn"):
		return VfxGround.height(S, _pane, x, z, 600, _most)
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
	# the last step out that is still dug, of ten: looked for from the trench's own half width, not walked from the line
	var step_: float = 0.8 * bh
	var k: int = clampi(int(p.half / step_), 1, 9)
	if dug.call(float(k) * step_):
		while k < 9 and dug.call(float(k + 1) * step_):
			k += 1
	else:
		k -= 1
		while k > 0 and not dug.call(float(k) * step_):
			k -= 1
	var lo: float = float(k) * step_
	var hi: float = lo + step_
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


## A clod's shape on the drawn ground, about its own (x, z). One that lies on the ground (lay over 0) follows it only that far from its
## middle, so three corners give its slope; one hung over the edge is read at every corner.
func _make(S: SimState, p: VfxLips.Piece) -> Array:
	_verts = PackedVector3Array()
	_cols = PackedColorArray()
	var n: int = p.base.size()
	var low: Array = []
	var high: Array = []
	var mid_y: float = _ground(S, p.x, p.z)
	_yaw = p.yaw
	_ax = p.x
	_az = p.z
	var gx: float = 0.0      # the slope it lies on: fitted to three of its corners, not read at all of them
	var gz: float = 0.0
	if p.lay > 0.0:
		var sxx: float = 0.0
		var sxz: float = 0.0
		var szz: float = 0.0
		var sxg: float = 0.0
		var szg: float = 0.0
		for i: int in [0, n / 2, n - 1 if n < 4 else 1]:
			var q: Vector2 = p.base[i]
			var g: float = clampf(_ground(S, SimWrap.wrap(p.x + q.x), p.z + q.y) - mid_y, -p.lay, p.lay)
			sxx += q.x * q.x
			sxz += q.x * q.y
			szz += q.y * q.y
			sxg += q.x * g
			szg += q.y * g
		var det: float = sxx * szz - sxz * sxz
		if det > 1.0:
			gx = (sxg * szz - szg * sxz) / det
			gz = (szg * sxx - sxg * sxz) / det
	for i in range(n):
		var b: Vector2 = p.base[i]
		var h: Vector2 = p.head[i]
		var gb: float
		var gh: float
		if p.lay > 0.0:      # it lies as one piece: the wall's slope under it does not stand it on end
			gb = mid_y + clampf(gx * b.x + gz * b.y, -p.lay, p.lay)
			gh = mid_y + clampf(gx * h.x + gz * h.y, -p.lay, p.lay)
		else:      # hung over the edge: the ground under every corner
			gb = _ground(S, SimWrap.wrap(p.x + b.x), p.z + b.y)
			gh = _ground(S, SimWrap.wrap(p.x + h.x), p.z + h.y)
		low.append(Vector3(b.x, gb - 1.0, b.y))
		high.append(Vector3(h.x, gh + p.rise[i], h.y))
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
		_verts = VfxPin.turn_verts(_verts, 0.0, 0.0, p.yaw)
	var yc: float = VfxPin.planet_y(_tiles, p.x, p.z) if not ground_over.is_valid() else 0.0
	return [_verts, _cols, _frame, mid_y, 0, p.yaw, false, yc, VfxPin.held(_tiles, p.x, p.z, yc)]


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


## The other pane's shape of this clod, moved onto this pane's ground, or nothing: it is older than `after`, was made for another turn of
## the line, or this pane draws the ground under it elsewhere.
func _taken(lips: VfxLips, S: SimState, p: VfxLips.Piece, after: int) -> Array:
	var got = lips.shared.get(p)
	if got == null or int(got[0]) == get_instance_id() or int(got[2]) <= after or float(got[6]) != p.yaw or float(got[7]) != p.x or float(got[8]) != p.z:
		return []
	var up: float = _ground(S, p.x, p.z) - float(got[3])
	if absf(up) > SAME_GROUND:
		return []
	var v: PackedVector3Array = got[1][0]
	if up != 0.0:
		v = Transform3D(Basis(), Vector3(0.0, up, 0.0)) * v
	var yc: float = got[5]
	return [v, got[1][1], _frame, float(got[3]) + up, 0, p.yaw, false, yc, VfxPin.held(_tiles, p.x, p.z, yc)]


func _share(lips: VfxLips, p: VfxLips.Piece, made: Array) -> void:
	lips.shared[p] = [get_instance_id(), [made[0], made[1]], lips.tick, made[3], 0, made[7], p.yaw, p.x, p.z]


## Clods were torn or dropped since the last look: queue the new ones, forget the dropped ones.
func _listen(lips: VfxLips) -> void:
	var n: int = lips.pieces.size()
	var first: int = lips.pieces[0].serial if n > 0 else -1
	var last: int = lips.pieces[n - 1].serial if n > 0 else -1
	if n == _count and first == _first and last == _last:
		return
	var fresh: int = 0
	while fresh < n and lips.pieces[n - 1 - fresh].serial > _last:
		fresh += 1
	# how many of those last seen are older than the oldest now: the cap drops from that end
	var old: Array = []
	for id in _chunks:
		for p: VfxLips.Piece in _chunks[id].list:
			if p.serial >= first:
				break
			old.append(p)
	for p: VfxLips.Piece in _waiting:
		if p.serial >= first:
			break
		old.append(p)
	if n > 0 and n - fresh == _count - old.size():
		for p: VfxLips.Piece in old:
			if _built.erase(p):
				var c: Dictionary = _chunks[p.serial / CHUNK]
				c.list.erase(p)
				c.dirty = true
			else:
				_waiting.erase(p)
			lips.shared.erase(p)
			_tried.erase(p)
		for i in range(n - fresh, n):
			_waiting.append(lips.pieces[i])
	else:      # some have gone from the middle: take stock
		var had: Dictionary = _built
		var theirs: Dictionary = {}
		_built = {}
		_waiting = []
		for c: Dictionary in _chunks.values():
			c.list = []
			c.dirty = true
		for p: VfxLips.Piece in lips.pieces:
			if had.has(p):
				_built[p] = had[p]
				_enter(p)
			else:
				_waiting.append(p)
			if lips.shared.has(p):
				theirs[p] = lips.shared[p]
		lips.shared = theirs
		_tried = {}
	_count = n
	_first = first
	_last = last


func update(lips: VfxLips, S: SimState, cam_x: float, half_w: float, pane = null) -> void:
	_pane = pane
	_tiles = pane.get("_tiles") if pane != null else null
	_field = _tiles.field if _tiles != null else null
	lips.field = _field
	_frame += 1
	if lips.pin.turns != _turns:      # the line turned: the kept shapes go round with it, and the ground is read again once it has stopped
		_turns = lips.pin.turns
		_turn_tick = S.tick
		for made_: Array in _built.values():
			made_[6] = true
		for c: Dictionary in _chunks.values():
			c.dirty = true
			if not c.list.is_empty():
				c.x = (c.list[0] as VfxLips.Piece).x
				c.lo = 0.0
				c.hi = 0.0
				for p: VfxLips.Piece in c.list:
					c.lo = minf(c.lo, SimWrap.sdx(c.x, p.x))
					c.hi = maxf(c.hi, SimWrap.sdx(c.x, p.x))
	var turning: bool = S.tick >= _turn_tick and S.tick - _turn_tick < VfxPin.SETTLED_TICKS
	made_again = 0
	_listen(lips)
	var reach: float = half_w + 200.0
	# new ones, the newest first: they take their places and are made, so many a frame
	var made_new: int = 0
	var placed_now: int = 0
	var i: int = _waiting.size() - 1
	while i >= 0 and made_new < new_limit:
		var q: VfxLips.Piece = _waiting[i]
		i -= 1
		if absf(SimWrap.sdx(cam_x, q.x)) > reach or _hidden(S, q):
			continue
		if not q.placed:      # once: it takes its place on the lip when the trench is its full width there, and stays
			var body = S.fighters[q.slot]
			if placed_now >= place_limit or (body.slide > 0.0 and absf(SimWrap.sdx(q.x, body.x)) < q.half + BEHIND_BH * VfxSkidSteps.BH):
				continue
			if lips.tick - int(_tried.get(q, -100)) < PLACE_WAIT:
				continue
			if not _place(S, q):
				_tried[q] = lips.tick
				continue
			q.placed = true
			placed_now += 1
		var taken: Array = _taken(lips, S, q, -1)
		if taken.is_empty():
			if not VfxGround.room(_pane, S.tick, 6):      # not drawn yet: next picture
				continue
			VfxGround.short = false
			_most = 12
			taken = _make(S, q)
			_most = 0
			if VfxGround.short:      # part read (kept): drawn when whole
				continue
			_share(lips, q, taken)
			made_new += 1
		_built[q] = taken
		_waiting.remove_at(i + 1)
		_enter(q)
	# which kept shapes are read again: the next due ones in turn, round the whole lot (from the top of the list every time, the ones far down it would never have theirs)
	var n: int = lips.pieces.size()
	var seen: int = 0
	var picked: int = 0
	while not turning and seen < mini(n, LOOKED_AT) and picked < AGAIN_PER_FRAME:
		var q: VfxLips.Piece = lips.pieces[(_next + seen) % n]
		seen += 1
		var had = _built.get(q)
		if had == null or (not bool(had[6]) and _frame - int(had[2]) < REREAD) or absf(SimWrap.sdx(cam_x, q.x)) > reach or _hidden(S, q):
			continue
		picked += 1
		made_again += 1
		# made again: the first time, after a turn, and every time for one hung over the edge (its corners move when the lip does); a lying one after that only if the ground under its middle has moved
		if not bool(had[6]) and int(had[4]) > 0 and q.lay > 0.0 and absf(_ground(S, q.x, q.z) - float(had[3])) < 0.5:
			had[2] = _frame
			continue
		var got: Array = _taken(lips, S, q, lips.tick - SHARED_AGE)
		if got.is_empty():
			got = _make(S, q)
			_share(lips, q, got)
		got[4] = int(had[4]) + 1
		if got[0] != had[0]:
			_chunks[q.serial / CHUNK].dirty = true
		_built[q] = got
	_next = (_next + seen) % maxi(n, 1)
	# the meshes: one is rebuilt only when something of its own changed
	drawn = 0
	var bh: float = VfxSkidSteps.BH
	for id in _chunks.keys():
		var c: Dictionary = _chunks[id]
		var list: Array = c.list
		var node: MeshInstance3D = c.node
		if list.is_empty():
			node.queue_free()
			_chunks.erase(id)
			continue
		node.position.x = SimWrap.sdx(cam_x, c.x)
		if turning:
			for p: VfxLips.Piece in list:
				var made: Array = _built[p]
				var lift: float = VfxPin.held(_tiles, p.x, p.z, made[7])
				if p.yaw != float(made[5]) or lift != float(made[8]):
					made[0] = VfxPin.carried(made[0], 0.0, 0.0, made[5], 0.0, 0.0, p.yaw, lift - float(made[8]))
					made[5] = p.yaw
					made[8] = lift
					c.dirty = true
		# who gives way to a body standing over him: only a mesh with a body along it is asked
		var hidden: Dictionary = {}
		var sign_: int = 0
		for f in S.fighters:
			var along: float = SimWrap.sdx(c.x, f.x)
			if along < float(c.lo) - BODY_BH * bh or along > float(c.hi) + BODY_BH * bh:
				continue
			for p: VfxLips.Piece in list:
				if p.side > 0.0 and absf(SimWrap.sdx(f.x, p.x)) < BODY_BH * bh and p.z - f.z < DEPTH_BH * bh and not hidden.has(p):
					hidden[p] = true
					sign_ = (sign_ * 1000003 + p.serial + 1) & 0x7fffffffffff
		drawn += list.size() - hidden.size()
		if not c.dirty and sign_ == int(c.hidden):
			continue
		c.dirty = false
		c.hidden = sign_
		var all := PackedVector3Array()
		var cols := PackedColorArray()
		for p: VfxLips.Piece in list:
			if hidden.has(p):
				continue
			var made: Array = _built[p]
			all.append_array(Transform3D(Basis(), Vector3(SimWrap.sdx(c.x, p.x), 0.0, p.z)) * (made[0] as PackedVector3Array))
			cols.append_array(made[1])
		var mesh: ArrayMesh = node.mesh
		mesh.clear_surfaces()
		if not all.is_empty():
			var arr: Array = []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = all
			arr[Mesh.ARRAY_COLOR] = cols
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func clear() -> void:
	for c: Dictionary in _chunks.values():
		(c.node as MeshInstance3D).queue_free()
	_chunks.clear()
	_built.clear()
	_waiting = []
	_tried.clear()
	_count = 0
	_first = -1
	_last = -1
	_next = 0
	_turn_tick = -1000
	drawn = 0
