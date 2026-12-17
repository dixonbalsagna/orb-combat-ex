class_name VfxCrackMesh
extends RefCounted
## Builds one crack set's mesh (docs/vfx/plan.md section 3): each Line (crack_gen.gd) becomes flat strips draped on the
## ground as drawn (GroundField.ground_at, the CPU twin of the terrain shader), so a crack follows a bowl's wall and
## rim. A line is up to three strips: the dark throat, broken edges a little wider and lighter, and (fissures only) a
## thin lit lip on the far side. The mesh is built once and shared by every pane.
##
## Vertices sit on the crack's centre line; the offset to each side is in CUSTOM0 (ox, oz, u, born) and applied by
## shaders/crack.gdshader, which also widens it to a least thickness on screen (the ground is seen at a grazing angle) and grows
## the web outward from the set's origin: u is the point's distance from the origin over the reach, born the sim time
## it began. Positions are local to the set's origin x, so the mesh has small numbers however far round the planet it is.

const FLAGS: int = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

var reach: float = 1.0       # the farthest a line goes from the origin (world units), for culling and the growth front
var tris: int = 0
var lines_used: int = 0
var aabb := AABB()
var drape: bool = false               # the crack-drape switch (vfx_hub.gd `crack_drape`): off, a set is built as it always was, once; on, it is kept and laid again when the ground under it moves
# Kept to lay the strips again when the ground under them moves (the drawn ground goes on changing: finer tiles stream in, and a later blow digs across a set):
var centre := PackedVector3Array()    # every line's points: (x from the origin, the ground's full read there, z)
var tile0 := PackedFloat32Array()     # ... the tile's own height under each when it was read (empty off the tile ground)
var tile_now := PackedFloat32Array()  # ... and under each as the strips lie now
var lim := PackedVector2Array()       # ... and how low and high a strip may lie there
var vert_at := PackedInt32Array()     # per vertex, its point
var _arrays: Array = []
# Fixed to the planet (a field world's line turns in a swing; the set must stay where its crater is):
var frame_b = null                    # the sim's frame (a copy) when the set was built: the line its local x and z belong to
var o_dir := Vector3.ZERO             # the planet direction of the set's origin
var ex_b := Vector3.ZERO              # ... and, there, the direction of the strip's x and of its z when it was built
var ez_b := Vector3.ZERO


## origin_x: the set's origin (wrapped world x). lines: Array of VfxCrackGen.Line. born: sim time the set began.
## Returns an ArrayMesh, or null when nothing is left to draw (every line ended in water, say).
func build(S: SimState, ground: GroundField, origin_x: float, lines: Array, born: float, biome: String = "plains") -> ArrayMesh:
	reach = 1.0
	for ln in lines:
		for p in ln.pts:
			reach = maxf(reach, p.length())
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var cust := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var core: Color = Color(VfxPalette.crack(biome), VfxLook.CRACK_A_CORE)
	var edge: Color = Color(VfxPalette.dust(biome, "shadow"), VfxLook.CRACK_A_EDGE)
	var lip: Color = Color(VfxPalette.lip(biome), VfxLook.CRACK_A_LIP)
	lines_used = 0
	if drape and ground.tile_field != null and S.frame != null:
		frame_b = S.frame.copy()
		var fb: Array = ground.tile_field.frame_at(origin_x, frame_b)
		o_dir = fb[0]
		ex_b = fb[1]
		ez_b = fb[2]
	for ln in lines:
		var pts: PackedVector2Array = _dry_part(S, origin_x, _subdivide(ln.pts, VfxLook.CRACK_SEG))
		if pts.size() < 2:
			continue
		if drape:
			# Nothing is laid in front of the fighters' line: there the drawn ground is held down under the camera's sight line, by far more than a strip can follow (and it moves with the camera).
			# A few units of depth can't be seen at this angle, so the part of a line that runs toward the camera lies just behind the line, where the ground is drawn as it is.
			for i in range(pts.size()):
				pts[i] = Vector2(pts[i].x, minf(pts[i].y, VfxLook.CRACK_FRONT_Z))
		lines_used += 1
		# Height along the line, once: the strips share the centre line.
		var hs := PackedFloat32Array()
		var first: int = centre.size()
		for p in pts:
			var wx: float = SimWrap.wrap(origin_x + p.x)
			var g0: float = WorldTerrain.groundY(S, wx)      # the ground the fighters stand on here: the drawn height is kept near it
			var h: float = ground.ground_at(S, wx, p.y)
			if not is_finite(h):
				h = g0
			var span := Vector2(g0 - VfxLook.CRACK_DOWN_MAX, g0 + VfxLook.CRACK_UP_MAX)
			hs.append(clampf(h, span.x, span.y))
			if drape:
				centre.append(Vector3(p.x, h, p.y))
				lim.append(span)
				if ground.tile_field != null:
					tile0.append(tile_at(S, ground, wx, p.y, frame_b))
		# Broken edges under the throat under the lip, so the order of drawing is the order of the strips.
		_strip(verts, cols, cust, uvs, idx, pts, hs, ln.w0 * (1.9 if ln.fissure else 1.7), 0.0, edge, VfxLook.CRACK_EDGE_PX, born, reach)
		_strip(verts, cols, cust, uvs, idx, pts, hs, ln.w0, 0.0, core, VfxLook.CRACK_CORE_PX, born, reach)
		if ln.fissure:
			_strip(verts, cols, cust, uvs, idx, pts, hs, ln.w0 * 0.22, -ln.w0 * 0.42, lip, VfxLook.CRACK_LIP_PX, born, reach)
		while drape and vert_at.size() < verts.size():     # each strip is two vertices a point, in the line's order
			vert_at.append(first + ((vert_at.size() - verts.size()) % (pts.size() * 2) + pts.size() * 2) % (pts.size() * 2) / 2)
	if verts.is_empty():
		return null
	tris = idx.size() / 3
	tile_now = tile0.duplicate()
	_arrays.resize(Mesh.ARRAY_MAX)
	_arrays[Mesh.ARRAY_VERTEX] = verts
	_arrays[Mesh.ARRAY_COLOR] = cols
	_arrays[Mesh.ARRAY_CUSTOM0] = cust
	_arrays[Mesh.ARRAY_TEX_UV] = uvs
	_arrays[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = _mesh()
	if not drape:
		_arrays = []     # nothing lays it again: the arrays are not kept
	return m


## The crack-drape switch's words: `--crackdrape=1` on the command line, `?crackdrape=1` on a page (0 turns it off), only where the game honours its bypass words (UiHud.bypass_allowed).
## "" when there is none.
static func drape_word() -> String:
	if not UiHud.bypass_allowed():
		return ""
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('crackdrape') || ''", true))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--crackdrape="):
			return a.substr(13)
	return ""


func _mesh() -> ArrayMesh:
	var verts: PackedVector3Array = _arrays[Mesh.ARRAY_VERTEX]
	var lo: Vector3 = verts[0]
	var hi: Vector3 = verts[0]
	for v in verts:
		lo = lo.min(v)
		hi = hi.max(v)
	var w: float = reach * 0.6 + 400.0
	aabb = AABB(Vector3(lo.x - w, lo.y - 400.0, lo.z - 2500.0), Vector3(hi.x - lo.x + 2.0 * w, hi.y - lo.y + 800.0, hi.z - lo.z + 5000.0))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays, [], {}, FLAGS)
	m.custom_aabb = aabb
	return m


## The tile's own height under a point (the tile ground's finest loaded tile there): cheap, and the part of the ground that goes on changing by itself.
static func tile_at(S: SimState, ground: GroundField, wx: float, z: float, fr = null) -> float:
	return ground.tile_field.height_at(ground.tile_field.dir_at(wx, z, fr if fr != null else S.frame))


## Whether two frames are the same line.
static func same_frame(a, b) -> bool:
	if a == null or b == null:
		return a == b
	return a.px == b.px and a.py == b.py and a.pz == b.pz and a.tx == b.tx and a.ty == b.ty and a.tz == b.tz and a.x0 == b.x0


## A planet direction's place on a line (tile_field.dir_at's inverse): strip x along it and z across it, in units.
static func strip_of(tf, fr, d: Vector3) -> Vector2:
	var p0 := Vector3(fr.px, fr.py, fr.pz)
	var t0 := Vector3(fr.tx, fr.ty, fr.tz)
	var x: float = SimWrap.wrap(fr.x0 + atan2(d.dot(t0), d.dot(p0)) * tf.R)
	var f: Array = tf.frame_at(x, fr)
	return Vector2(x, asin(clampf(d.dot(f[2]), -1.0, 1.0)) * tf.R)


## Where this set lies in the sim's frame as it is now, when the line has turned since it was built (a swing): [x, z of its origin, then the four numbers that turn its local x and z into the line's],
## so the set stays on its place on the planet. Empty while the line is the one it was built on (then it lies where it was built), and off the tile ground.
func placement(S: SimState, ground: GroundField, origin_x: float) -> Array:
	if frame_b == null or S.frame == null or ground.tile_field == null or same_frame(frame_b, S.frame):
		return []
	var tf = ground.tile_field
	var fr = S.frame
	var xz: Vector2 = strip_of(tf, fr, o_dir)
	var x: float = xz.x
	var f: Array = tf.frame_at(x, fr)
	var zr: float = xz.y / tf.R
	var exn: Vector3 = f[1]
	var ezn: Vector3 = (-(f[0] as Vector3) * sin(zr) + (f[2] as Vector3) * cos(zr)).normalized()
	return [x, zr * tf.R, ex_b.dot(exn), ez_b.dot(exn), ex_b.dot(ezn), ez_b.dot(ezn)]


## Whether the tile under any of a few points (every `step`th from `from`) has moved CRACK_STALE since the strips were laid.
func tile_moved(S: SimState, ground: GroundField, origin_x: float, from: int, step: int) -> bool:
	if tile_now.size() != centre.size():
		return false
	for k in range(from, centre.size(), maxi(step, 1)):
		if absf(tile_at(S, ground, SimWrap.wrap(origin_x + centre[k].x), centre[k].z, frame_b) - tile_now[k]) > VfxLook.CRACK_STALE:
			return true
	return false


## Whether a full read of the ground at a few points disagrees with where the strips lie: what a later blow's dig does (the tile's own moves apart).
func dug(S: SimState, ground: GroundField, origin_x: float) -> bool:
	if frame_b != null and not same_frame(frame_b, S.frame):
		return false      # the line has turned since: a read of the ground here would be on the new line (a later dig is not looked for)
	var step: int = maxi(centre.size() / VfxLook.CRACK_DUG_SAMPLES, 1)
	for k in range(0, centre.size(), step):
		var wx: float = SimWrap.wrap(origin_x + centre[k].x)
		var was: float = centre[k].y + ((tile_at(S, ground, wx, centre[k].z) - tile0[k]) if tile0.size() == centre.size() else 0.0)
		var now: float = ground.ground_at(S, wx, centre[k].z)
		if is_finite(now) and absf(now - was) > VfxLook.CRACK_STALE:
			return true
	return false


## The strips laid again on the tile as it is now (the same points, the rest of the read as it was): no full read of the ground.
func relay(S: SimState, ground: GroundField, origin_x: float) -> ArrayMesh:
	var hs := PackedFloat32Array()
	hs.resize(centre.size())
	for k in range(centre.size()):
		var t: float = tile_at(S, ground, SimWrap.wrap(origin_x + centre[k].x), centre[k].z, frame_b)
		tile_now[k] = t
		hs[k] = clampf(centre[k].y + t - tile0[k], lim[k].x, lim[k].y)
	var verts: PackedVector3Array = _arrays[Mesh.ARRAY_VERTEX]
	for v in range(verts.size()):
		verts[v].y = hs[vert_at[v]]
	_arrays[Mesh.ARRAY_VERTEX] = verts
	return _mesh()


## The part of a line from its source that stays on dry ground (a crack does not run across a lake).
static func _dry_part(S: SimState, origin_x: float, pts: PackedVector2Array) -> PackedVector2Array:
	for i in range(pts.size()):
		if WorldWater.surfaceAt(S, SimWrap.wrap(origin_x + pts[i].x)) != WorldWater.DRY:
			return pts.slice(0, i)
	return pts


## One strip along a polyline: two vertices per point at the centre line (shifted by zshift across the depth, for the lip),
## with the half-width offsets and the least on-screen thickness in CUSTOM0, and UV = (u, born). Width tapers from w.
static func _strip(verts: PackedVector3Array, cols: PackedColorArray, cust: PackedFloat32Array, uvs: PackedVector2Array, idx: PackedInt32Array, pts: PackedVector2Array, hs: PackedFloat32Array, w: float, zshift: float, col: Color, px: float, born: float, set_reach: float) -> void:
	var n: int = pts.size()
	var base: int = verts.size()
	for i in range(n):
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[mini(i + 1, n - 1)]
		var t: Vector2 = (b - a).normalized()
		var nrm := Vector2(-t.y, t.x)
		var f: float = float(i) / float(n - 1)
		var taper: float = 1.0 - 0.85 * pow(f, 1.3)   # thick at the source, a fine point only at the far end
		var hw: float = 0.5 * w * taper
		var c: Vector2 = pts[i]
		var u: float = clampf(c.length() / set_reach, 0.0, 1.0)
		for s in [-1.0, 1.0]:
			verts.append(Vector3(c.x, hs[i], c.y + zshift))
			cols.append(col)
			cust.append(nrm.x * hw * s)
			cust.append(nrm.y * hw * s)
			cust.append(px * maxf(taper, 0.3))
			cust.append(0.0)
			uvs.append(Vector2(u, born))
	for i in range(n - 1):
		var k: int = base + i * 2
		idx.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))


## Cut a polyline into pieces no longer than max_seg, so heights sampled at its vertices follow the ground between them
## (a strip is flat between its vertices; a bowl's rim or apron curves faster than a long strip can follow).
static func _subdivide(pts: PackedVector2Array, max_seg: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() == 0:
		return out
	out.append(pts[0])
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var n: int = maxi(1, int(ceil(a.distance_to(b) / max_seg)))
		for k in range(1, n + 1):
			out.append(a.lerp(b, float(k) / float(n)))
	return out
