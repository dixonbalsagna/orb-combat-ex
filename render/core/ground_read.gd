class_name RenderGroundRead
extends RefCounted
## Where the graphics card itself puts the corners of the ground's tiles (docs/rendering/closed-rims.md, "On the card"). Two tiles that meet must put a shared corner in the same place to the last digit: a
## crack a last digit wide shows in no picture and no script can say what a card does. So the ground's own shaders run a second time with their answer written out as pixels, a bit each (tile_read.gdshaderinc,
## rim_pixel), and this compares every corner that two tiles draw.
##   <the game> -- --frames=300 --nointro --groundread=<file>       (it turns the closed edges on for itself, reads, writes the one file and stops)
## The file has counts and a verdict only: nothing of the computer, the player or the match. Verdicts: "same"; "apart"; "void", when nothing can be said (no picture was drawn, or a control wasn't caught).

const W: int = 1664          # 52 corners a row, 32 bits each; two rows a tile
const CORNERS: int = 100     # a tile's edge points, each once
const LIFT: float = 3.0      # units a corner may lie from where its tile has it: more, and the sheet isn't what it's taken for


static func run(main: Node, path: String) -> Dictionary:
	var out: Dictionary = {"schema": "render.ground-read/1", "verdict": "void", "why": "", "rows": []}
	var tg: RenderTileGround = main.pane._tiles
	if DisplayServer.get_name() == "headless" or tg == null or not tg.field.field_world:
		out.why = "nothing is drawn here" if tg != null else "this ground has no tiles"
		return _keep(out, path)
	var tree: SceneTree = main.get_tree()
	var fd: RenderTileField = tg.field
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	main.host.paused = true
	RenderTileGround.rims = true
	out["kept"] = fd.kept != null   # whether the second and third size came from the store (RenderTileStore): asked for with groundkept
	var quiet: int = 0
	for k in range(3000):
		await tree.process_frame
		quiet = quiet + 1 if fd.at_rest() else 0
		if quiet >= 8:
			break
	var stage: Array = _stage(main)
	for water in [false, true]:
		out.rows.append(await _read(tg, stage, water, "everything made", 0))
	for share in [0.2, 0.5]:
		await _missing(main, tg, rng, share)
		for water in [false, true]:
			out.rows.append(await _read(tg, stage, water, "%d of 100 tiles missing" % roundi(100.0 * share), 0))
	out.rows.append(await _read(tg, stage, false, "control: a last digit turned over", 1))
	RenderTileRims.alone = true
	await _missing(main, tg, rng, 0.3)
	out.rows.append(await _read(tg, stage, false, "control: no tile told of a wider one", 0))
	RenderTileRims.alone = false
	tg._split_at = Vector2i(-1, -1)
	(stage[0] as Node).queue_free()
	out.verdict = "same"
	for r in out.rows:
		var control: bool = str(r.what).begins_with("control")
		if r.why != "":
			out.verdict = "void"
			out.why = "%s: %s" % [r.what, r.why]
			break
		if control and int(r.apart) == 0:
			out.verdict = "void"
			out.why = "%s: it wasn't caught" % r.what
			break
		if not control and int(r.apart) > 0:
			out.verdict = "apart"
	return _keep(out, path)


static func _keep(out: Dictionary, path: String) -> Dictionary:
	for r in out.rows:
		print("GROUND READ %s, %s: %d tiles, %d places drawn by two or more, %d apart, by %.6f units at most%s" % [r.what, "water" if r.water else "ground", r.tiles, r.shared, r.apart, r.widest, "" if r.why == "" else " (void: %s)" % r.why])
	print("GROUND READ: %s, the second and third size %s%s" % [out.verdict, "from the store" if out.get("kept", false) else "from the 800 places", "" if out.why == "" else ", " + str(out.why)])
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		print("GROUND READ: the file couldn't be written")
	else:
		f.store_string(JSON.stringify(out, "\t") + "\n")
		f.close()
	return out


## Tiles let go at random, and the frame in which what's drawn follows. The fill makes a job of one a frame at most meanwhile.
static func _missing(main: Node, tg: RenderTileGround, rng: RandomNumberGenerator, share: float) -> void:
	var fd: RenderTileField = tg.field
	for q in range(fd._keys.size()):
		var key: int = fd._keys[q]
		if key >= 0 and RenderTileRims.level(key) > 0 and rng.randf() < share:
			fd._layer.erase(key)
			fd._keys[q] = -1
	fd.version += 1
	tg._walk_v = -1
	tg._split_at = Vector2i(-1, -1)
	await main.get_tree().process_frame
	await main.get_tree().process_frame


## A picture of its own, a point for each bit of each corner: [the viewport, its MultiMesh, its node].
static func _stage(main: Node) -> Array:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, RenderTileGround.MAX_TILES * 2)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	main.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var cam := Camera3D.new()
	cam.environment = env
	cam.near = 100.0
	cam.far = 90000.0
	vp.add_child(cam)
	cam.current = true
	var vs := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for c in range(CORNERS):
		var g: Vector2i = corner(c)
		for bit in range(32):
			vs.append(Vector3(float(g.x), 0.0, float(g.y)))
			uv.append(Vector2(g) / 25.0)
			uv2.append(Vector2(float(bit), float(c)))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arr)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = am
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-4.0e6, -4.0e6, -4.0e6), Vector3(8.0e6, 8.0e6, 8.0e6))
	vp.add_child(node)
	return [vp, mm, node]


## A tile's edge points by number, once round it.
static func corner(c: int) -> Vector2i:
	var k: int = c % 25
	return [Vector2i(k, 0), Vector2i(25, k), Vector2i(25 - k, 25), Vector2i(0, 25 - k)][c / 25]


## One reading of the tiles drawn now, by the ground's shader or the water's, with everything those were given.
static func _read(tg: RenderTileGround, stage: Array, water: bool, what: String, plant: int) -> Dictionary:
	var n: int = tg._drawn_w if water else tg._drawn
	var buf: PackedFloat32Array = (tg._buf_w if water else tg._buf).slice(0, n * 16)
	var r: Dictionary = {"what": what, "water": water, "tiles": n, "shared": 0, "apart": 0, "widest": 0.0, "why": ""}
	if n == 0:
		if not water:
			r.why = "no tile is drawn"
		return r
	var m: ShaderMaterial = (tg.water_mat if water else tg.mat).duplicate()
	m.shader = load("res://render/shaders/water_tile_read.gdshader" if water else "res://render/shaders/terrain_tile_read.gdshader")
	m.next_pass = null
	m.set_shader_parameter("rim_sheet", Vector2(stage[0].size))
	m.set_shader_parameter("rim_plant", plant)
	var mm: MultiMesh = stage[1]
	mm.instance_count = 0
	mm.instance_count = n
	mm.buffer = buf
	stage[2].material_override = m
	var hd: Vector3 = tg._hd
	var pv: Vector3 = tg._pv
	var sd: Vector3 = tg._sd
	var big: float = tg._reff
	(stage[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var im: Image = stage[0].get_texture().get_image()
	if im == null or im.get_width() != W:
		r.why = "the card gave no picture"
		return r
	im.convert(Image.FORMAT_RGB8)
	var px: PackedByteArray = im.get_data()
	var word := PackedByteArray()
	word.resize(12)
	var at: Dictionary = {}   # a place -> its three numbers as whole ones, and as units; the tile that said so first
	var seen: Dictionary = {}
	var wrong: int = 0
	for q in range(n):
		for c in range(CORNERS):
			var g: Vector2i = corner(c)
			var p: Array = RenderTileRims.point(buf, q * 16, g.x, g.y)
			var bits := [0, 0, 0]
			var i0: int = ((q * 2 + c / 52) * W + (c % 52) * 32) * 3
			for bit in range(32):
				for k in range(3):
					if px[i0 + bit * 3 + k] > 127:
						bits[k] |= 1 << bit
			for k in range(3):
				word.encode_u32(k * 4, bits[k])
			var v := Vector3(word.decode_float(0), word.decode_float(4), word.decode_float(8))
			var d: Vector3 = hd * v.x + pv * (v.y + big) + sd * v.z
			if not v.is_finite() or (d.normalized() - (p[1] as Vector3)).length() * big > LIFT:
				wrong += 1
				continue
			var had = at.get(p[4])
			if had == null:
				at[p[4]] = [bits, v, q]
				continue
			if had[2] == q:
				continue   # (two of a tile's own corners laid on one point)
			if not seen.has(p[4]):
				seen[p[4]] = false
			if had[0] != bits:
				seen[p[4]] = true
				r.widest = maxf(r.widest, ((had[1] as Vector3) - v).length())
	r.shared = seen.size()
	for k in seen:
		r.apart += 1 if seen[k] else 0
	if wrong > 0:
		r.why = "%d of %d corners aren't where their tile has them: the sheet isn't what it's taken for" % [wrong, n * CORNERS]
	elif r.shared == 0 and not water:
		r.why = "no place was drawn twice"
	return r
