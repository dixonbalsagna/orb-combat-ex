extends RefCounted
## What of the buildings stands between the lens and a point, part by part as the tile ground draws them, and how each wall is drawn there: whole, see-through or cut away. For house_seen_check.gd
## and for readings of saved matches. It works out the building shader's own rule (building.gdshader: the see-through model, the holes) from what the shader is given.

const CLEAR: int = 0      # nothing in the way
const CUT: int = 1        # a wall is, and it's cut away there
const FILM: int = 2       # ... it's drawn see-through there
const HIDDEN: int = 3     # ... it's solid


## Where the shader draws a point of the plan (bend.gdshaderinc globe_place, a thing that turns with the planet).
static func place(tg, xr: float, y: float, z: float) -> Vector3:
	var r: float = tg._reff if tg._reff > 0.0 else tg.field.R
	var d: Vector3 = tg._m_sent * Vector3(cos(z / r) * sin(xr / r), cos(z / r) * cos(xr / r), sin(z / r))
	return d * (r + y) - Vector3(0.0, r, 0.0)


## A building's own frame in the pane's world: [the middle of its foot, across, up, toward its front], and its parts there: [low corner, high corner] each.
static func frame_of(S, pw, bi: int) -> Array:
	var pl = pw.planet
	var b = S.buildings[bi]
	var was: Array = (pl.source if pl.source != null else pl)._drawn[bi]   # (a split's second view keeps none of its own)
	if pl._top[bi] == -INF or not bool(was[2]):
		return []
	var zc: float = float(b.g.z) - (float(pl._back[bi]) if bi < pl._back.size() else 0.0)
	var bx: float = SimWrap.sdx(pw.view_cam_x, float(b.g.x))
	var down: float = (pl.fore_down.get(bi, Vector2.ZERO) as Vector2).x
	if down < 0.0:
		return []   # gone with its hill
	var base: float = WorldStructures.baseY(S, b) - down
	var o: Vector3 = place(pw._tiles, bx, base, zc)
	var up: Vector3 = (place(pw._tiles, bx, base + 100.0, zc) - o).normalized()
	var ax: Vector3 = place(pw._tiles, bx + 50.0, base, zc) - o
	ax = (ax - up * ax.dot(up)).normalized()
	var ps: Array = pl._parts[bi]
	var h: float = was[0]
	var cut_top: bool = int(b.floors) >= WorldBrunt.FLOORS_MIN and b.fmask != (1 << int(b.floors)) - 1
	var boxes: Array = []
	for j in range(ps.size()):
		var p: Array = ps[j]
		var sp: Array = RenderShapes.span(p, j == 0, h, b.h, int(was[1]), cut_top)
		if sp.is_empty():
			continue
		var mid := Vector3(float(p[RenderShapes.X]), 0.0, float(p[RenderShapes.Z]))
		var half := Vector3(0.5 * float(p[RenderShapes.W]), 0.0, 0.5 * float(p[RenderShapes.D]))
		boxes.append([mid - half + Vector3(0.0, minf(float(pl._foot[bi].x) - down - base, 0.0) if float(sp[0]) <= 0.0 else float(sp[0]), 0.0), mid + half + Vector3(0.0, float(sp[1]), 0.0)])
	return [o, ax, up, ax.cross(up), boxes]


## Is instance kk of building bi out of the picture with the hill it stands on (PlanetView.fore_houses)? As building.gdshader reads it: a place past the list's end puts it far under the ground.
static func gone(pl, bi: int, kk: int) -> bool:
	var r: float = ((pl._stub_tex0 if pl._row0[bi] >= 0 else pl._stub_tex)[0] as Image).get_pixelv(PlanetView.inst_xy(kk, 0, 1)).r
	return r >= 1.0e7 and r < 2.0e7 and int((r - 1.0e7 + 500.0) / 2000.0) > PlanetView.FORE_PLACES


## A falling building's tiers in the air (RenderCollapse), each a frame of its own as frame_of has them, with its instance last: Vector2i(building, instance) -> frame. From the transforms the view wrote (PlanetView.record_writes).
static func tiers_of(S, pw, bi: int) -> Dictionary:
	var out: Dictionary = {}
	var pl = pw.planet
	if not pl._coll.has(bi):
		return out
	var src = pl.source if pl.source != null else pl
	var down: float = maxf((pl.fore_down.get(bi, Vector2.ZERO) as Vector2).x, 0.0)
	for kk in (pl._coll[bi][1] as Dictionary).values():
		var t = src.writes.get(Vector2i(1 if pl._row0[bi] >= 0 else 0, kk), [null, null])[0]
		if t == null or gone(pl, bi, kk):
			continue
		var at := func(v: Vector3) -> Vector3:
			var p: Vector3 = (t as Transform3D) * v
			return place(pw._tiles, SimWrap.sdx(pw.view_cam_x, p.x), p.y - down, p.z)
		var o: Vector3 = at.call(Vector3(0.0, -0.5, 0.0))
		var up: Vector3 = at.call(Vector3(0.0, 0.5, 0.0)) - o
		var h: float = up.length()
		up = up.normalized()
		var ax: Vector3 = at.call(Vector3(0.5, -0.5, 0.0)) - o
		ax = (ax - up * ax.dot(up)).normalized()
		var hx: float = 0.5 * (t as Transform3D).basis.x.length()
		var hz: float = 0.5 * (t as Transform3D).basis.z.length()
		out[Vector2i(bi, kk)] = [o, ax, up, ax.cross(up), [[Vector3(-hx, 0.0, -hz), Vector3(hx, h, hz)]], kk]
	return out


## The building a frame's key is of: itself, or a tier's.
static func house(key) -> int:
	return (key as Vector2i).x if key is Vector2i else int(key)


## The walls of a building a straight line from p to the lens goes through, nearest the lens first: each a point of the pane's world. m: ... or passes within this of the sides and the top of.
static func walls(fr: Array, eye: Vector3, p: Vector3, m: float = 0.0) -> Array:
	var out: Array = []
	if fr.is_empty():
		return out
	var a := Vector3((p - fr[0]).dot(fr[1]), (p - fr[0]).dot(fr[2]), (p - fr[0]).dot(fr[3]))
	var e := Vector3((eye - fr[0]).dot(fr[1]), (eye - fr[0]).dot(fr[2]), (eye - fr[0]).dot(fr[3]))
	for part in fr[4]:
		var bx: Array = part if m == 0.0 else [(part[0] as Vector3) - Vector3(m, m, 0.0), (part[1] as Vector3) + Vector3(m, m, 0.0)]
		var t0: float = 0.0
		var t1: float = 1.0
		for k in range(3):
			var run: float = e[k] - a[k]
			if absf(run) < 1.0e-6:
				if a[k] < bx[0][k] or a[k] > bx[1][k]:
					t1 = -1.0
				continue
			var u: float = (bx[0][k] - a[k]) / run
			var w: float = (bx[1][k] - a[k]) / run
			t0 = maxf(t0, minf(u, w))
			t1 = minf(t1, maxf(u, w))
		if t0 < t1:
			out.append(p.lerp(eye, t1))
			if t0 > 0.0:
				out.append(p.lerp(eye, t0))
	return out


## Is a building not drawn at all, because it is too near the lens (RenderSeeThrough.lens_clear)?
static func too_near(S, pw, bi: int) -> bool:
	if pw._tiles == null or not RenderSeeThrough.acts(S):
		return false
	var reach: float = place(pw._tiles, SimWrap.sdx(pw.view_cam_x, float(S.buildings[bi].g.x)), 0.0, float(S.buildings[bi].g.z)).z + 0.5 * PlanetView._depth(S.buildings[bi]).y
	return pw.cam_rig.position.z - reach < RenderSeeThrough.lens_clear()


## How a building's wall at q is drawn in this pane: key is the building, or one of its tiers in the air.
static func drawn(S, pw, key, q: Vector3) -> int:
	var bi: int = house(key)
	var pl = pw.planet
	var cam: Camera3D = pw.cam_rig
	if too_near(S, pw, bi):
		return CUT
	var row0: bool = pl._row0[bi] >= 0
	var m: ShaderMaterial = pl._front_mat if row0 else pl._bld_mat
	var tx: Color = ((pl._stub_tex0 if row0 else pl._stub_tex)[0] as Image).get_pixelv(PlanetView.inst_xy((key as Vector2i).y if key is Vector2i else pl._inst[bi][0], 0, 1))
	var hv = m.get_shader_parameter("hole")
	if hv != null:
		var ht: Array = m.get_shader_parameter("hole_to")
		var hn: PackedVector2Array = m.get_shader_parameter("hole_near")
		var ev = m.get_shader_parameter("hole_edge")
		var edge: Vector2 = ev if ev != null else Vector2(0.8, 0.25)
		var ov = m.get_shader_parameter("hole_own")
		var at: Vector2 = cam.unproject_position(q)
		var deep: float = -(cam.global_transform.affine_inverse() * q).z
		for i in range(2):
			var h: Vector4 = hv[i]
			if h.w <= 0.0:
				continue
			var share: float = 1.0
			if ov != null and float(ov) > 0.5:
				var both: int = int(tx.a + 0.5)
				share = float(both % 256 if i == 0 else both / 256) / 255.0
			var to: Vector4 = ht[i]
			var a: Vector2 = cam.unproject_position(Vector3(h.x, h.y, h.z))
			var ab: Vector2 = cam.unproject_position(Vector3(to.x, to.y, to.z)) - a
			var t: float = clampf((at - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			if (at - a - ab * t).length() < lerpf(h.w, to.w, t) * edge.x * share and deep < lerpf(hn[i].x, hn[i].y, t):
				return CUT
	if tx.r >= 1.0e7 and tx.r < 2.0e7 and fposmod(tx.r - 1.0e7, 2000.0) >= 500.0 and q.z > RenderLook.GHOST_CUT:
		return FILM
	return HIDDEN


## The houses that stand near a pane's middle as drawn, behind the line or between it and the lens: building -> its frame.
static func near(S, pw, reach: float = 1600.0) -> Dictionary:
	var out: Dictionary = {}
	for bi in range(S.buildings.size()):
		if pw.planet._top[bi] == -INF and not pw.planet._coll.has(bi):
			continue
		var at: Vector3 = place(pw._tiles, SimWrap.sdx(pw.view_cam_x, float(S.buildings[bi].g.x)), 0.0, float(S.buildings[bi].g.z))
		if absf(at.x) < reach and at.z > -600.0 and at.z < pw.cam_rig.position.z + 400.0 and at.y > -1500.0:
			var fr: Array = frame_of(S, pw, bi)
			if not fr.is_empty():
				out[bi] = fr
			out.merge(tiers_of(S, pw, bi))
	return out


## Point p of a body: [how it's seen through everything in the way (the worst wall), the building or the tier that is worst].
static func through(S, pw, frames: Dictionary, p: Vector3) -> Array:
	var worst: int = CLEAR
	var by = -1
	for bi in frames:
		for q in walls(frames[bi], pw.cam_rig.position, p):
			var d: int = drawn(S, pw, bi, q)
			if d > worst:
				worst = d
				by = bi
	return [worst, by]


static func body(c: Vector3) -> Array:
	var h: float = 0.42 * FighterView.HEIGHT
	return [c, c + Vector3(0.0, h, 0.0), c - Vector3(0.0, h, 0.0), c + Vector3(0.4 * h, 0.0, 0.0), c - Vector3(0.4 * h, 0.0, 0.0)]


## How near the lens and how far from it a house's walls come: [the least depth, the most] of its corners toward the lens (the pane's z).
static func depths(fr: Array) -> Vector2:
	var out := Vector2(INF, -INF)
	for bx in fr[4]:
		for c in range(4):
			var z: float = ((fr[0] as Vector3) + (fr[1] as Vector3) * bx[c & 1].x + (fr[3] as Vector3) * bx[c >> 1].z).z
			out = Vector2(minf(out.x, z), maxf(out.y, z))
	return out


## Is any of a house's front cut away or drawn see-through? Looked at in 5 places across and 6 up its body. One too near the lens to be drawn isn't opened for anyone.
static func opened(S, pw, bi, fr: Array) -> bool:
	if too_near(S, pw, house(bi)):
		return false
	var bx: Array = fr[4][0]
	for u in range(5):
		for v in range(6):
			var q: Vector3 = (fr[0] as Vector3) + (fr[1] as Vector3) * lerpf(bx[0].x, bx[1].x, (float(u) + 0.5) / 5.0) + (fr[2] as Vector3) * lerpf(0.0, bx[1].y, (float(v) + 0.5) / 6.0) + (fr[3] as Vector3) * bx[1].z
			if not pw.cam_rig.is_position_behind(q) and drawn(S, pw, bi, q) != HIDDEN:
				return true
	return false
