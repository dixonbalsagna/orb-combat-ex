class_name VfxBeamStream
extends RefCounted
## The beam drawn as a stream (Simulation's brief 6, sim/core/beam_seg.gd; docs/vfx/beam-stream.md). The sim holds the beam as a chain of straight segments (`Beam.seg`, five floats each: x and y from the origin, the
## velocity a tick, the emission step; oldest, the front, first), so a steered beam bends. This lays the beam's own three prisms along that chain: the same meshes, materials, widths and look, no draw call more; the
## beam shader's `bent` branch puts each ring of the prism on the chain (shaders/beam_core.gdshaderinc). Presentation only: it reads the beam and writes nothing; no random number.
## A beam with no segments (the stream switched off, or any other beam) is never touched here.

const STRIDE: int = 5
const CULL_PAD: float = 16384.0
const POINTS: int = 26           # the points the chain is drawn through, at equal steps along it: the prism's rows (24 rings and its two ends), and the shader's `pts`
const MAX_PIECES: int = 2        # a chain the ground has cut is drawn as its two longest pieces


## Whether beam b is a stream to draw.
static func on(b) -> bool:
	return b != null and b.get("segOn") == true


## The chain's unbroken pieces, each from its hand end to its front end, in units from the beam's origin. Two segments are joined only when they were emitted one after the other (as the sim's touch reads them).
## upto: keep nothing farther than this from the origin (below 0: everything).
static func pieces(b, upto: float = -1.0) -> Array:
	var seg: PackedFloat64Array = b.seg
	var n: int = seg.size() / STRIDE
	var out: Array = []
	var cur := PackedVector2Array()
	for j in range(n - 1, -1, -1):           # newest (at the hand while it pours) first
		var o: int = j * STRIDE
		if j < n - 1 and seg[o + STRIDE + 4] != seg[o + 4] + 1.0:
			if cur.size() > 1:
				out.append(cur)
			cur = PackedVector2Array()
		var p := Vector2(seg[o], seg[o + 1])
		if upto >= 0.0 and p.length() > upto + 1.0:
			continue
		cur.append(p)
	if cur.size() > 1:
		out.append(cur)
	return out


## The length along a polyline.
static func length_of(pts: PackedVector2Array) -> float:
	var l: float = 0.0
	for i in range(1, pts.size()):
		l += pts[i - 1].distance_to(pts[i])
	return l


## The polyline as `count` points at equal steps along it.
static func resample(pts: PackedVector2Array, count: int = POINTS) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(count)
	var total: float = length_of(pts)
	if pts.size() < 2 or total <= 0.0:
		out.fill(pts[0] if pts.size() > 0 else Vector2.ZERO)
		return out
	var i: int = 1
	var before: float = 0.0
	for k in range(count):
		var s: float = total * float(k) / float(count - 1)
		while i < pts.size() - 1 and before + pts[i - 1].distance_to(pts[i]) < s:
			before += pts[i - 1].distance_to(pts[i])
			i += 1
		var l: float = pts[i - 1].distance_to(pts[i])
		out[k] = pts[i - 1].lerp(pts[i], clampf((s - before) / l, 0.0, 1.0) if l > 0.0 else 0.0)
	return out


## The longest pieces of b's chain, longest first, MAX_PIECES at most.
static func drawn_pieces(b, upto: float = -1.0) -> Array:
	var ps: Array = pieces(b, upto)
	ps.sort_custom(func(p, q): return length_of(p) > length_of(q))
	if ps.size() > MAX_PIECES:
		ps.resize(MAX_PIECES)
	return ps


## Draw stream b from slot n of Rendering's beam view; returns the next free slot. view: the BeamView; a head effect (`front`) rides on the longest piece's front while the beam is still travelling.
## k: the beam's strength; z: the pane's zoom; t: the sim's clock; bright: the register's word, as for a straight beam.
static func draw(view, n: int, b, cam_x: float, z: float, k: float, bright: bool, t: float, host) -> int:
	var short: bool = VfxBeamLook.is_short(b)
	var col: Color = RenderLook.col(b.col)
	var base := Vector2(SimWrap.sdx(cam_x, b.ox), b.oy)
	var first: bool = true
	for pc in drawn_pieces(b, float(b.stopAt)):
		var l: float = length_of(pc)
		if l < 1.0:
			continue
		var rs: PackedVector2Array = resample(pc)
		var zs := PackedFloat32Array()
		zs.resize(POINTS)
		for i in range(POINTS):
			zs[i] = float(b.oz) + float(b.zs) * rs[i].length()
			rs[i] += base
		var at_hand: bool = pc[0].length() < 2.0
		var dir: Vector2 = (rs[POINTS - 1] - rs[0]).normalized() if rs[POINTS - 1].distance_to(rs[0]) > 0.001 else Vector2(b.ux, b.uy)
		# the straight beam's own call sets the three layers' materials for a beam this long; the bend then lays them along the chain
		var half: float = VfxBeamWidth.half(b, t)
		view._beam(n, rs[0], rs[0] + dir * l, b.w, col, k, z, bright, zs[0], zs[POINTS - 1], b.A, String(b.col), t, at_hand, short, -1, null, half)
		bend(view._pool[n], rs, zs, l, b.A, b.w, z, short, half, view.thin_k)
		if first and b.p < 1.0 and host != null and host.vfx.energy_heads_enabled:
			var v := Vector2(b.seg[2], b.seg[3])
			var e: Vector2 = rs[POINTS - 1]
			view._front.add(b, e - (v.normalized() if v.length() > 0.001 else dir) * l, e, z, k, zs[POINTS - 1])
		first = false
		n += 1
	return n


## Lay a slot's three prisms along `pts` (POINTS of them, hand end first, in the view's units) with their depths, length l. who, w, z, short: as the straight beam's width is worked out.
static func bend(layers: Array, pts: PackedVector2Array, depths: PackedFloat32Array, l: float, who, w: float, z: float, short: bool, half: float = -1.0, thin: float = 1.0) -> void:
	var v := PackedVector3Array()
	v.resize(POINTS)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for i in range(POINTS):
		v[i] = Vector3(pts[i].x, pts[i].y, depths[i])
		lo = lo.min(v[i])
		hi = hi.max(v[i])
	for j in range(layers.size()):
		var mi: MeshInstance3D = layers[j]
		var th: float = VfxBeamLook.thickness(who, w, j, z, short, l, half) * thin
		var m: ShaderMaterial = mi.material_override
		m.set_shader_parameter("bent", 1.0)
		m.set_shader_parameter("pts", v)
		m.set_shader_parameter("bent_w", th)
		m.set_shader_parameter("bent_d", minf(th, VfxBeamLook.edge("depth_cap")) if half > 0.0 else -1.0)
		m.set_shader_parameter("bent_ext", minf(th * 0.5, VfxBeamLook.edge("overhang")) if half > 0.0 else -1.0)
		m.set_shader_parameter("bent_len", maxf(l, 1.0))
		mi.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, RenderLook.Z_BEAMS))
		var pad := Vector3.ONE * th * 2.0
		mi.custom_aabb = AABB(lo - pad, hi - lo + pad * 2.0)
		mi.visible = true
		mi.set_meta("bent", true)


## A slot's prism that was bent goes back to being a straight one (its next straight beam lays it out).
static func straight(mi: MeshInstance3D) -> void:
	mi.extra_cull_margin = CULL_PAD      # the planet's placement draws a beam away from its flat bounds (shaders/beam_core.gdshaderinc)
	if mi.has_meta("bent"):
		(mi.material_override as ShaderMaterial).set_shader_parameter("bent", 0.0)
		mi.custom_aabb = AABB()
		mi.remove_meta("bent")
