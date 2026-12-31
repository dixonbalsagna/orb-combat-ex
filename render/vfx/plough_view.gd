class_name VfxPloughView
extends Node3D
## Draws the earth a ploughing body throws and the pile at its front (plough.gd holds them): two shapes, a clod and a sod flap, each one
## mesh instanced, so it is two draws however many pieces fly. A piece on the camera's side may cross a fighter; more than a third of
## one is covered only while plough.may_cover says so, and the rest of the pieces then pass behind. Reads only.

const BODY_W_BH := 0.7               # a fighter's outline, taken as a box, body heights
const BODY_H_BH := 1.0
const LYING := Vector3(1.1, 0.15, 0.6)      # a sliding body's box: how wide, how far above its ground it starts, how tall, body heights
const COVERED := 1.0 / 3.0           # over this much of it hidden, he is covered
const BEHIND := 40.0                 # where a piece over the limit goes: this far behind his line
const PIECE_SHADE := 0.72            # the faces turned from the camera
const PILE_ROOM := 300               # with every slot served, room past the thrown pieces' cap for the piles (30 lumps a sliding body at most), so none loses its pile

const CLOD: Array = [Vector2(-0.52, -0.06), Vector2(-0.34, 0.32), Vector2(-0.04, 0.2), Vector2(0.18, 0.46), Vector2(0.5, 0.1), Vector2(0.24, -0.38), Vector2(-0.22, -0.34)]
const SOD: Array = [Vector2(-0.52, -0.06), Vector2(-0.4, 0.2), Vector2(0.04, 0.24), Vector2(0.5, 0.12), Vector2(0.4, -0.1), Vector2(0.02, -0.26), Vector2(-0.3, -0.2)]

var clods := MultiMeshInstance3D.new()
var sods := MultiMeshInstance3D.new()
var drawn: int = 0                   # the tests
var ground_over: Callable = Callable()      # the tests: the ground's height at (x, z)
var calm: bool = false             # UI's Reduce flashing (vfx_layer sets it): flung chunks stand closer in brightness to what they pass
var _pane = null
var _field = null


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://render/vfx/shaders/plough.gdshader")
	for pair: Array in [[clods, _mesh(CLOD, 0.32, 0.72)], [sods, _mesh(SOD, 0.4, 0.4)]]:
		var at: MultiMeshInstance3D = pair[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = pair[1]
		mm.instance_count = int(VfxPlough.cfg()["cap"]) + (PILE_ROOM if VfxPlough.every_slot() else 0)
		mm.visible_instance_count = 0
		at.multimesh = mm
		at.material_override = m
		at.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		at.custom_aabb = AABB(Vector3(-40000.0, -12000.0, -1200.0), Vector3(80000.0, 60000.0, 2400.0))
		add_child(at)


## A broken lump one unit long, its head toward +x: the camera sees its outline (the face toward +z), cut back all round to a belt, so
## it has a top, a front and an underside in three tones. UV.x says the top colour or the walls', UV.y how light the face is.
## rim: how much of the outline's upper half the front face keeps (the rest is the top: a sod's grass is a broad rim).
static func _mesh(outline: Array, deep: float, rim: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var n: int = outline.size()
	var front: Array = []
	var belt: Array = []
	var back: Array = []
	for q: Vector2 in outline:
		var in_: Vector2 = Vector2(q.x * 0.82, q.y * (rim if q.y > 0.0 else 0.8))
		front.append(Vector3(in_.x, in_.y, deep))
		belt.append(Vector3(q.x, q.y, 0.0))
		back.append(Vector3(in_.x, in_.y, -deep))
	var add := func(a: Vector3, b: Vector3, c: Vector3, uv: Vector2) -> void:
		for v: Vector3 in [a, b, c]:
			verts.append(v)
			uvs.append(uv)
	for i in range(n):      # the two faces, fanned from the middle: the outline may be broken inward
		add.call(Vector3(0.0, 0.0, deep), front[i], front[(i + 1) % n], Vector2(0.0, 1.0))
		add.call(Vector3(0.0, 0.0, -deep), back[(i + 1) % n], back[i], Vector2(0.0, PIECE_SHADE))
	for i in range(n):
		var j: int = (i + 1) % n
		var mid: Vector2 = (outline[i] + outline[j]) * 0.5
		var edge: Vector2 = outline[j] - outline[i]
		var up: float = Vector2(-edge.y, edge.x).normalized().y      # the outline runs clockwise: this points out
		var uv := Vector2(1.0, 1.0) if up > 0.45 else (Vector2(0.0, PIECE_SHADE) if up < -0.3 or mid.x < -0.3 else Vector2(0.0, 0.86))
		for ring: Array in [front, back]:
			add.call(ring[i], belt[i], belt[j], uv)
			add.call(ring[i], belt[j], ring[j], uv)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


var _pile_y: Dictionary = {}


func _ground(S: SimState, x: float, z: float) -> float:
	if ground_over.is_valid():
		return ground_over.call(x, z)
	if _pane != null and _pane.has_method("ground_drawn"):
		return VfxGround.height(S, _pane, x, z)
	return WorldTerrain.groundY(S, x, z)


func update(plough: VfxPlough, S: SimState, cam_x: float, half_w: float, pane = null, host = null, alpha: float = 1.0) -> void:
	_pane = pane
	var tiles = pane.get("_tiles") if pane != null else null
	_field = tiles.field if tiles != null else null
	plough.field = _field
	var bh: float = VfxSkidSteps.BH
	var list: Array = []          # [x, y, z, size, turf, basis, side, top]
	var settle: Array = VfxPlough.cfg()["settle_ticks"]      # [every so many ticks while newly landed, for how long, every so many after]
	var nth: int = 0
	# a new piece reads two heights: at most 4 pieces a picture, the biggest first; y1 = INF marks one kept waiting
	# one budget of heights a picture for this file: births first, then the pile, then re-reads
	var left: int = 10
	var piled: int = 0
	for r in plough.runs:
		if r != null:
			piled += r.pile.size()
	if piled == 0:
		_pile_y.clear()
	var fresh: Array = []
	for q: VfxPlough.Piece in plough.pieces:
		if is_nan(q.y0) and not (q.y1 == INF and plough.tick - q.born > 3) and absf(SimWrap.sdx(cam_x, plough.at(q).x)) <= half_w + 200.0:
			fresh.append(q)
	fresh.sort_custom(func(m, n): return m.size > n.size)
	for j in fresh.size():
		var q: VfxPlough.Piece = fresh[j]
		if j < 4 and VfxGround.room(_pane, S.tick, 11):
			left -= 2
			q.y0 = _ground(S, q.x0, q.z0)
			q.y1 = _ground(S, q.x1, q.z1)
			q.read_tick = plough.tick
			q.seen = VfxGround.serial
		elif plough.tick - q.born <= 3:      # only a new throw is ever dropped: old ones are read when a picture has room
			q.y1 = INF
	for p: VfxPlough.Piece in plough.pieces:
		nth += 1
		var a: Dictionary = plough.at(p)
		if absf(SimWrap.sdx(cam_x, a.x)) > half_w + 200.0:
			continue
		if is_nan(p.y0):      # not read yet: shown a picture or two later, or (kept waiting too long) never
			continue
		elif a.k >= 1.0 and left > piled and VfxGround.room(_pane, S.tick, 12) and ((not p.late and plough.tick - p.born - p.air * 60.0 >= 60.0) or (plough.tick - p.read_tick >= (12 if plough.tick - p.born - p.air * 60.0 < 40.0 else 40) and VfxGround.touched(p.x1, p.seen))):      # lying: again only where a dig touched it, and one late look
			p.late = p.late or plough.tick - p.born - p.air * 60.0 >= 60.0
			p.read_tick = plough.tick
			p.seen = VfxGround.serial
			p.y1 = _ground(S, p.x1, p.z1)
			left -= 1
		var turn := Basis(Vector3(1.0, 0.0, 0.0), p.tip * a.k) * Basis(Vector3(0.0, 0.0, 1.0), -p.spin * p.air * (1.0 - a.k)) * Basis(Vector3(0.0, 1.0, 0.0), p.rot)
		if p.jet:      # down, a piece from a hand shrinks away
			var over: float = float(plough.tick - p.born) - p.air * 60.0
			turn = turn * Basis.from_scale(Vector3.ONE * clampf(1.0 - over / float(VfxPlough.cfg()["hands"]["linger_ticks"]), 0.0, 1.0))
		list.append([a.x, lerpf(p.y0, p.y1, a.k) + a.h + p.lift + p.size * 0.08, a.z, p.size, p.turf, turn, p.side, p.top, p.flat, p])
	for i in range(plough.runs.size()):      # the pile rides at the front, jostling as it goes
		var run = plough.runs[i]
		if run == null or run.pile.is_empty():
			continue
		var front: float = run.front
		var line: float = run.line
		var high: float = run.high
		if i < 4 and host != null and pane != null and pane.has_method("plough_edge") and not run.feet:      # the ground's own open edge, in this frame (Rendering keeps it for the first four slots; a later slot's pile rides at its own front)
			var e: Dictionary = pane.plough_edge(host, i, alpha)
			if not e.is_empty():
				run.edge = e.x           # and what is thrown ahead leaves from it too
				run.edge_tick = plough.tick
				front = e.x
				line = e.z
				high = plough.height(i, S, float(e.run) / maxf(float(e.run) + float(e.left), 1.0))
		var k: int = 0
		for h: VfxPlough.Heap in run.pile:
			k += 1
			var x: float = SimWrap.wrap(front + run.dir * h.ahead)
			if absf(SimWrap.sdx(cam_x, x)) > half_w + 200.0:
				continue
			var z: float = line + h.z
			var jig: float = sin(float(plough.tick) * 0.45 + float(k) * 2.1)
			var turn := Basis(Vector3(1.0, 0.0, 0.0), h.tip) * Basis(Vector3(0.0, 0.0, 1.0), -run.dir * (0.25 + 0.3 * h.up) + 0.12 * jig) * Basis(Vector3(0.0, 1.0, 0.0), h.rot)
			var rise: float = clampf(float(plough.tick - run.born + 1) / maxf(float(VfxPlough.cfg()["rise_ticks"]), 1.0), 0.0, 1.0)      # it comes up out of the ground
			# a lump with no budget this picture stands on its last height (a picture or two old); unread ones wait
			if left > 0 and VfxGround.room(_pane, S.tick, 12) and (not _pile_y.has(h) or (k + plough.tick) % 2 == 0 or left >= piled):
				_pile_y[h] = _ground(S, x, z)
				left -= 1
			if not _pile_y.has(h):
				continue
			list.append([x, float(_pile_y[h]) + high * h.up * rise * h.flat + h.size * (0.08 - 0.45 * (1.0 - rise) - 0.55 * (1.0 - h.flat)) + jig * bh * 0.03, z, h.size, h.turf, turn, h.side, h.top, h.flat, h])
	_keep_readable(plough, S, list, cam_x)
	var c: Dictionary = VfxPlough.cfg()["calm"]
	var soften: bool = calm and bool(c["enabled"])
	var n: Array = [0, 0]
	var meshes: Array = [clods.multimesh, sods.multimesh]
	drawn = 0
	for e: Array in list:
		var which: int = 1 if e[4] else 0
		var mm: MultiMesh = meshes[which]
		if n[which] >= mm.instance_count:
			continue
		mm.set_instance_transform(n[which], Transform3D((e[5] as Basis) * Basis.from_scale(_lumpy(float(e[3])) * Vector3(1.0, float(e[8]), 1.0)), Vector3(SimWrap.sdx(cam_x, e[0]), e[1], e[2])))
		var side: Color = e[6]
		var top: Color = e[7]
		if soften:      # the big ones first: a speck is left as it is
			var piece = e[9]
			if piece.soft.is_empty():
				var share: float = smoothstep(float(c["from_bh"]) * bh, float(c["full_bh"]) * bh, float(e[3]))
				var keep: float = float(c["keep_rock" if piece.stone else "keep"])      # rock chips can go further than earth before they read flat
				piece.soft = PackedColorArray([soft_tone(side, share, float(c["mid"]), keep), soft_tone(top, share, float(c["mid"]), keep)])
			side = piece.soft[0]
			top = piece.soft[1]
		mm.set_instance_color(n[which], side)
		mm.set_instance_custom_data(n[which], top)
		n[which] += 1
		drawn += 1
	for i in range(2):
		(meshes[i] as MultiMesh).visible_instance_count = n[i]


## A colour with its brightness drawn toward the middle, its hue kept: a light face comes down and a dark one comes up.
static func soft_tone(col: Color, share: float, mid: float, keep: float) -> Color:
	var lum: float = luminance(col)
	var want: float = mid + (lum - mid) * lerpf(1.0, keep, share)
	var k: float = pow(want / maxf(lum, 0.004), 1.0 / 2.2)
	return Color(minf(col.r * k, 1.0), minf(col.g * k, 1.0), minf(col.b * k, 1.0), col.a)


## How bright a colour is, as the eye and the flash guideline weigh it (0 black to 1 white).
static func luminance(col: Color) -> float:
	return 0.2126 * pow(col.r, 2.2) + 0.7152 * pow(col.g, 2.2) + 0.0722 * pow(col.b, 2.2)


## No two quite alike: each piece is stretched or squat by a little, taken from its size.
static func _lumpy(size: float) -> Vector3:
	var a: float = fposmod(size * 0.731, 1.0)
	var b: float = fposmod(size * 1.377, 1.0)
	return Vector3(0.8 + 0.45 * a, 0.72 + 0.5 * b, 1.0) * size


## How far above the match's height the pane draws this body (down, in Rendering's plough: it lies in the open ground). 0 with no pane.
func _drawn_off(i: int, f, cam_x: float) -> float:
	var views = _pane.get("fighter_views") if _pane != null else null
	var mats = _pane.get("mats") if _pane != null else null
	if views == null or mats == null or i >= views.size():
		return 0.0
	return mats.sag(SimWrap.sdx(cam_x, f.x), views[i].depth) - views[i].sag


## Camera-side pieces over a fighter: they may hide up to a third of him, and more only while he may be covered. The rest pass behind.
func _keep_readable(plough: VfxPlough, S: SimState, list: Array, cam_x: float = 0.0) -> void:
	var bh: float = VfxSkidSteps.BH
	for i in range(mini(plough.runs.size(), S.fighters.size())):
		var f = S.fighters[i]
		if i >= 4 and plough.runs[i] == null:
			continue
		var lies: bool = f.state == "down" or (f.state == "launched" and f.slide > 0.0 and not f.slideFeet)      # (on his feet he stands in it)
		var w: float = (LYING.x if lies else BODY_W_BH) * bh
		var tall: float = (LYING.z if lies else BODY_H_BH) * bh
		var free: bool = plough.may_cover(i, S)
		var y: float = f.y + _drawn_off(i, f, cam_x) + (LYING.y * bh if lies else 0.0)      # the match gives his feet: the box stands on them
		var hid: float = 0.0
		for e: Array in list:
			if e[2] <= f.z:
				continue
			var dx: float = SimWrap.sdx(f.x, e[0])
			var half: float = float(e[3]) * 0.5
			var ox: float = minf(dx + half, w * 0.5) - maxf(dx - half, -w * 0.5)
			var oy: float = minf(e[1] + half * 0.6 * e[8], y + tall) - maxf(e[1] - half * 0.6 * e[8], y)
			if ox <= 0.0 or oy <= 0.0:
				continue
			var share: float = ox * oy / (w * tall)
			if not free and hid + share > COVERED:
				e[2] = f.z - BEHIND
				continue
			hid += share
		plough.count_cover(i, hid > COVERED)


func clear() -> void:
	for at: MultiMeshInstance3D in [clods, sods]:
		if at.multimesh != null:
			at.multimesh.visible_instance_count = 0
	drawn = 0
