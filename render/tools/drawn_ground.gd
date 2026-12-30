extends RefCounted
## The ground as a pane really DRAWS it (Rendering, 2026-12-22), for the checks that ask whether a body stands on it. Not RenderTileField.height_at: that answers from
## the finest tile the field holds, whether or not this pane draws it, and it is what the bodies' lift is worked out from, so a check that reads it can't see
## the two part. This reads the pane's own instance buffer (RenderTileGround._buf) and builds the triangle under a point as the vertex stage does
## (tile_vertex.gdshaderinc, tile_read.gdshaderinc): each corner's morph, the tile's data at the instance's own level, the strip rows' offset, the bowls as
## open as they are drawn, the foreground rule (RenderTileGround.fore_at, held to the shader's text by drawn_check.gd). It copies the shaders and calls nothing
## the bodies' lift uses. Headless tools only: no frame of the game calls it.


## tile_read.gdshaderinc tile_bowls, from the tile material's own uniforms.
static func bowls(tg, d: Vector3) -> float:
	var m: ShaderMaterial = tg.mat
	var got = m.get_shader_parameter("cb_n")
	var n: int = int(got) if got != null else 0
	if n <= 0:
		return 0.0
	var A = m.get_shader_parameter("cb_a")
	var B = m.get_shader_parameter("cb_b")
	var now: float = float(m.get_shader_parameter("cb_now"))
	var opn: float = float(m.get_shader_parameter("cb_open"))
	var rim: Vector2 = m.get_shader_parameter("cb_rim")
	var s: float = 0.0
	for k in range(n):
		var a: Vector4 = A[k]
		var b: Vector4 = B[k]
		var u: float = (d - Vector3(a.x, a.y, a.z)).length() * float(tg._reff) / a.w
		if u >= 1.0 + rim.y:
			continue
		var h: float = 0.0
		if u < 1.0:
			var t: float = 1.0 - u * u
			h = -b.x * t * t
			var lo: float = 1.0 - rim.x
			if u > lo:
				var q: float = (u - lo) / rim.x
				h += b.y * q * q * (3.0 - 2.0 * q)
		else:
			var w: float = (u - 1.0) / rim.y
			h = b.y * (1.0 - w * w * (3.0 - 2.0 * w))
		var o: float = clampf((now - b.z) / opn, 0.0, 1.0)
		s += h * o * o * (3.0 - 2.0 * o)
	return s


## tile_read.gdshaderinc tile_floor, from the tile material's own uniforms: what the new craters' level floors move the ground by where the tile has the height h, dug `dug` deep by its marks.
static func floors(tg, d: Vector3, h: float, dug: float, groove: float = 0.0) -> float:
	var old: float = dug if groove <= 0.0 else (dug - groove if dug - groove >= RenderTileField.NOTE_ROOM else 0.0)
	var deep: float = dug if groove <= 0.0 else old + groove
	var m: ShaderMaterial = tg.mat
	var got = m.get_shader_parameter("fl_n")
	var n: int = int(got) if got != null else 0
	if n <= 0:
		return 0.0
	var A = m.get_shader_parameter("fl_a")
	var B = m.get_shader_parameter("fl_b")
	var ease: float = float(m.get_shader_parameter("fl_ease"))
	var cut: float = 0.0
	var most: float = 0.0
	var all: float = 0.0
	var lev: float = 0.0
	var held: float = 0.0
	for k in range(n):
		var a: Vector4 = A[k]
		var b: Vector4 = B[k]
		var v: Vector3 = d - Vector3(a.x, a.y, a.z)
		var u: float = v.length() * a.w
		var w: float = 1.0 - clampf((u - 1.0) * ease, 0.0, 1.0)
		if w > 0.0:
			var may: float = _floor_most(m, k, v, u, 1.0 + 1.0 / ease, b.z) if b.w > 0.5 else 1.0e9
			held = maxf(held, may)
			w *= w * (3.0 - 2.0 * w)
			cut = minf(cut, b.y * maxf(w * minf(0.0, b.x - h - deep), -may))
			w *= b.y
			most = maxf(most, w)
			all += w
			lev += w * b.x
	if float(m.get_shader_parameter("fl_cut")) > 0.5:
		return minf(0.0, old + cut) - rim_over(m, d)
	return clampf(most * (lev / all - h), -held, held) if all > 0.0 else 0.0


## tile_read.gdshaderinc tile_rim_over, from the tile material's own uniforms.
static func rim_over(m: ShaderMaterial, d: Vector3) -> float:
	var A = m.get_shader_parameter("fl_a")
	var B = m.get_shader_parameter("fl_b")
	var C = m.get_shader_parameter("fl_rc")
	var O = m.get_shader_parameter("fl_ro")
	var w = m.get_shader_parameter("fl_rw")
	if C == null or O == null or w == null:
		return 0.0
	var over: float = 0.0
	for k in range(int(m.get_shader_parameter("fl_n"))):
		var c: Vector4 = C[k]
		var a: Vector4 = A[k]
		var u: float = (d - Vector3(a.x, a.y, a.z)).length() * a.w
		if c.w < 0.5 or u >= 1.0 + w.y:
			continue
		var p: float
		if u < 1.0:
			var t: float = 1.0 - u * u
			var q: float = maxf(u - 1.0 + w.x, 0.0) / w.x
			p = c.y * q * q * (3.0 - 2.0 * q) - c.x * t * t
		else:
			var q: float = (u - 1.0) / w.y
			p = c.y * (1.0 - q * q * (3.0 - 2.0 * q))
		if p <= 0.0:
			continue
		var deep_in: float = -1.0
		var mid_in: float = 0.0
		for j in range(int(c.z + 0.5), int(c.z + 0.5) + int(c.w + 0.5)):
			var o: Vector4 = O[j]
			var v: float = (d - Vector3(o.x, o.y, o.z)).length() * o.w
			if v < 1.0:
				deep_in = maxf(deep_in, (1.0 - v) * a.w * B[k].z / o.w)
				mid_in = maxf(mid_in, minf(1.0, 2.0 * (1.0 - v)))
		if deep_in >= 0.0:
			var slope: Vector2 = m.get_shader_parameter("fl_slope")
			var kept_p: float = maxf(0.0, minf(p - slope.x * deep_in, p * (1.0 - mid_in))) if w.z > 0.5 else 0.0
			over += B[k].y * (p - kept_p)
	return over


## tile_read.gdshaderinc tile_floor_most, from the tile material's own uniforms.
static func _floor_most(m: ShaderMaterial, k: int, v: Vector3, u: float, fade: float, rad: float) -> float:
	var e1: Vector4 = m.get_shader_parameter("fl_e1")[k]
	var e2: Vector4 = m.get_shader_parameter("fl_e2")[k]
	var h0: Vector4 = m.get_shader_parameter("fl_h0")[k]
	var h1: Vector4 = m.get_shader_parameter("fl_h1")[k]
	var to: Vector2 = m.get_shader_parameter("fl_slope")
	var a: float = v.dot(Vector3(e1.x, e1.y, e1.z))
	var b: float = v.dot(Vector3(e2.x, e2.y, e2.z))
	var all: float = 0.0
	var sum: float = 0.0
	for i in range(8):
		var w: float = pow(maxf(0.0, a * cos(float(i) * PI / 4.0) + b * sin(float(i) * PI / 4.0)), 4.0)
		all += w
		sum += w * (h0[i] if i < 4 else h1[i - 4])
	return maxf(to.y, to.x - (sum / all if all > 0.0 else 0.0)) * maxf(fade - u, 0.0) * rad


## Everything the vertex stage lays on every tile alike at a direction: the strip rows' offset and the bowls.
static func laid(S: SimState, pw, tg, d: Vector3) -> float:
	var z0: float = asin(clampf(d.dot(tg._sd0), -1.0, 1.0)) * float(tg._reff)
	var xw: float = SimWrap.wrap(pw.view_cam_x + atan2(d.dot(tg._hd0), d.dot(tg._pv0)) * float(tg._reff))
	return pw.planet.ground.offset_at(S, int(xw / SimConst.COL) % SimConst.NC, xw, z0) + bowls(tg, d)


## What the vertex stage has at point (x, y) of a layer: the height, and the four bytes beside it. From the store where the tile's size is kept there (RenderTileStore), so a check reads what is drawn and not what the
## tile was made with.
static func stored(tf, lay: int, x: int, y: int) -> Array:
	if lay >= RenderTileField.POOL:
		return [tf.kept.height(tf._keys[lay], x, y), tf.kept.bytes(tf._keys[lay], x, y)]
	return [tf._hs[lay][y * 28 + x], tf._cs[lay].decode_u32((y * 28 + x) * 4)]


## How deep the marks had dug a point, by its four bytes (tile_read.gdshaderinc tile_dug, line for line: RenderTileField.dug_of).
static func dug(word: int) -> float:
	var f: int = word >> 5 & 7
	var s: int = word >> 24 & 255
	return 4.0 * float(128 - s) + 0.5625 * float(f - 8 if f > 3 else f) if s < 128 else 0.28125 * float(f)


## One corner of the drawn mesh: [its place on the tile in cells, its height as drawn, that with no foreground rule]. own: the tile's own height, with the new craters' level floors (they're laid on what the tile
## has, so on two tiles they may differ), without what the vertex stage lays on every tile alike (laid): where only the step between two tiles is asked.
static func _corner(S: SimState, pw, tg, tf, o: int, a: int, b: int, own: bool = false) -> Array:
	var B: PackedFloat32Array = tg._buf
	if RenderTileGround.rims:
		var q: Array = rim_point(B, o, a, b)
		var at: Array = stored(tf, q[1], int(q[2]), int(q[3]))
		var hq: float = at[0]
		if int(q[6]) > RenderTileField.LEVEL0:   # (level 0's tiles take no marks)
			hq += floors(tg, q[4], hq, dug(int(at[1])))
		if own:
			return [q[0], hq, hq]
		var yq: float = hq + laid(S, pw, tg, q[4])
		return [q[0], tg.fore_at(yq, tg.chart(q[4])), yq]
	var n := Vector3(B[o], B[o + 4], B[o + 8])
	var u := Vector3(B[o + 1], B[o + 5], B[o + 9])
	var v := Vector3(B[o + 2], B[o + 6], B[o + 10])
	var px: float = B[o + 3]
	var py: float = B[o + 7]
	var size: float = B[o + 11]
	var lay: int = int(B[o + 12] + 0.01)
	var dl: float = floor(B[o + 15] / 16.0)
	var g := Vector2(float(a), float(b))
	var d0: Vector3 = _dir(n, u, v, px + g.x / 25.0 * size, py + g.y / 25.0 * size)
	var dist: float = atan2(d0.cross(tg._pv).length(), d0.dot(tg._pv)) * float(tg._reff)
	var mk: float = smoothstep(B[o + 13] * 1000.0, B[o + 14] * 1000.0, dist)
	var ox: float = fposmod(floor((px + 1.0) / size + 0.5), 2.0)
	var oy: float = fposmod(floor((py + 1.0) / size + 0.5), 2.0)
	var gm := Vector2(g.x - fposmod(g.x + ox, 2.0) * mk, g.y - fposmod(g.y + oy, 2.0) * mk)
	var sx: float = px + gm.x / 25.0 * size
	var sy: float = py + gm.y / 25.0 * size
	var dsize: float = 2.0 / (float(RenderTileField.LEVEL0) * pow(2.0, dl))
	var dg := Vector2((sx - (floor((px + 1.0) / dsize + 0.001) * dsize - 1.0)) / dsize * 25.0 + 1.0, (sy - (floor((py + 1.0) / dsize + 0.001) * dsize - 1.0)) / dsize * 25.0 + 1.0)
	var i0: int = int(floor(dg.x + 1.0e-4))   # (a node's own place, whatever the last bit)
	var j0: int = int(floor(dg.y + 1.0e-4))
	var fx: float = clampf(dg.x - float(i0), 0.0, 1.0)
	var fy: float = clampf(dg.y - float(j0), 0.0, 1.0)
	var hs: PackedFloat32Array = tf._hs[lay]
	var at := func(i: int, j: int) -> float: return hs[clampi(j, 0, 27) * 28 + clampi(i, 0, 27)]
	var h00: float = at.call(i0, j0)
	var h10: float = at.call(i0 + 1, j0)
	var h01: float = at.call(i0, j0 + 1)
	var h11: float = at.call(i0 + 1, j0 + 1)
	var h: float = h00 + fx * (h10 - h00) + fy * (h01 - h00) if fx + fy <= 1.0 else h11 + (1.0 - fx) * (h01 - h11) + (1.0 - fy) * (h10 - h11)
	var d: Vector3 = _dir(n, u, v, sx, sy)
	if dl > 0.5:   # (level 0's tiles take no marks)
		var cs: PackedByteArray = tf._cs[lay]
		var dug := func(i: int, j: int) -> float: return RenderTileField.dug_of(cs, clampi(j, 0, 27) * 28 + clampi(i, 0, 27))
		var e00: float = dug.call(i0, j0)
		var e10: float = dug.call(i0 + 1, j0)
		var e01: float = dug.call(i0, j0 + 1)
		var e11: float = dug.call(i0 + 1, j0 + 1)
		if RenderTileField.floor_at_points and (minf(fx, 1.0 - fx) > 0.001 or minf(fy, 1.0 - fy) > 0.001):   # between the ground's points: straight between what it is at them
			var cell: float = dsize / 25.0
			var x0: float = floor((px + 1.0) / dsize + 0.001) * dsize - 1.0 + float(i0 - 1) * cell
			var y0: float = floor((py + 1.0) / dsize + 0.001) * dsize - 1.0 + float(j0 - 1) * cell
			var add: float = 0.0
			for e in ([[1, 1, fx + fy - 1.0], [1, 0, 1.0 - fy], [0, 1, 1.0 - fx]] if fx + fy > 1.0 else [[0, 0, 1.0 - fx - fy], [1, 0, fx], [0, 1, fy]]):
				if float(e[2]) > 0.0:
					var q: int = clampi(j0 + int(e[1]), 0, 27) * 28 + clampi(i0 + int(e[0]), 0, 27)
					var gs: PackedFloat32Array = tf._gs[lay]
					add += float(e[2]) * floors(tg, _dir(n, u, v, x0 + float(e[0]) * cell, y0 + float(e[1]) * cell), hs[q], RenderTileField.dug_of(cs, q), maxf(-gs[q], 0.0) if tf._adds() and gs.size() == 784 else 0.0)
			h += add
		else:
			h += floors(tg, d, h, e00 + fx * (e10 - e00) + fy * (e01 - e00) if fx + fy <= 1.0 else e11 + (1.0 - fx) * (e01 - e11) + (1.0 - fy) * (e10 - e11), tf._groove_at(lay, clampi(j0, 0, 26) * 28 + clampi(i0, 0, 26), fx, fy))
	if own:
		return [gm, h, h]
	var y: float = h + laid(S, pw, tg, d)
	return [gm, tg.fore_at(y, tg.chart(d)), y]


## tile_read.gdshaderinc tile_point, line for line, on instance o's own numbers: a corner of a tile with closed rims (RenderTileRims). [its place on the tile, the layer it's read from, its point there (two), its
## direction, its place on the cube in the finest points (whole numbers, the same whichever tile asks), how many tiles of that layer's size to a face's side].
static func rim_point(B: PackedFloat32Array, o: int, i: int, j: int) -> Array:
	var n := Vector3(B[o], B[o + 4], B[o + 8])
	var u := Vector3(B[o + 1], B[o + 5], B[o + 9])
	var w: Vector3 = n.cross(u)
	var across: float = floor(2.0 / B[o + 11] + 0.5)
	var cell := Vector2(floor((B[o + 3] + 1.0) / B[o + 11] + 0.5), floor((B[o + 7] + 1.0) / B[o + 11] + 0.5))
	var g := Vector2(float(i), float(j))
	var a: Vector2 = cell * 25.0 + g
	var layer: int = int(B[o + 12] + 0.01)
	var own: Vector2 = g
	var on_a: bool = g.x == fposmod(cell.x, 2.0) * 25.0
	var on_b: bool = g.y == fposmod(cell.y, 2.0) * 25.0
	var word: float = B[o + 10] if on_a and on_b else (B[o + 2] if on_a else (B[o + 6] if on_b else -1.0))
	if word >= 0.0 and on_a != on_b:
		var outer := Vector2(fposmod(cell.x, 2.0) * 25.0, fposmod(cell.y, 2.0) * 25.0)
		var by: float = float(1 << ((int(word + 0.5) >> 13) & 7))
		var along: float = a.y if on_a else a.x
		if along - fposmod(along, by) == (cell.y * 25.0 + outer.y if on_a else cell.x * 25.0 + outer.x):
			g = outer
			a = cell * 25.0 + outer
			own = outer
			on_a = true
			on_b = true
			word = B[o + 10]
	if word >= 0.0:
		var k: int = int(word + 0.5)
		var full: float = across * 25.0
		var s: float = float(1 << ((k >> 13) & 7))
		var ea: int = (k >> 16) & 3
		var eb: int = (k >> 18) & 3
		if ea == 2 or eb == 2:
			own -= Vector2(0.0, fposmod(a.y, s)) if on_a else Vector2(fposmod(a.x, s), 0.0)
		var p: Vector3 = n * full + u * (2.0 * a.x - full) + w * (2.0 * a.y - full)
		var fc: Array = RenderTileField.FACES[(k >> 10) & 7]
		n = fc[0]
		u = fc[1]
		w = n.cross(u)
		a = Vector2(floor((p.dot(u) + full) * 0.5 / s), floor((p.dot(w) + full) * 0.5 / s))
		var from: float = floor((cell.y if on_a else cell.x) / s) * 25.0
		g = Vector2(a.x - from if ea == 2 else float(ea) * 25.0, a.y - from if eb == 2 else float(eb) * 25.0)
		across /= s
		layer = k & 1023
		if RenderTileStore.on:
			layer = RenderTileRims.kept_at((k >> 10) & 7, int(across), int(a.x - g.x) / 25, int(a.y - g.y) / 25, layer)
	var all: float = float(RenderTileField.LEVEL0) * 400.0
	var whole: Vector2 = a * floor(float(RenderTileField.LEVEL0) * 16.0 / across + 0.5)
	return [own, layer, int(g.x) + 1, int(g.y) + 1, (n + u * _side(whole.x, all) + w * _side(whole.y, all)).normalized(), n * all + u * (2.0 * whole.x - all) + w * (2.0 * whole.y - all), int(across)]


static func _side(a: float, full: float) -> float:
	return -1.0 if a <= 0.0 else (1.0 if a >= full else tan((-1.0 + 2.0 * a / full) * PI / 4.0))


## A drawn tile's third axis: with closed rims its place in the matrix holds what the tile is told of the wider ones beside it, and the other two give it.
static func third(B: PackedFloat32Array, o: int) -> Vector3:
	return Vector3(B[o], B[o + 4], B[o + 8]).cross(Vector3(B[o + 1], B[o + 5], B[o + 9]))


static func _dir(n: Vector3, u: Vector3, v: Vector3, s: float, t: float) -> Vector3:
	return (n + u * tan(s * PI / 4.0) + v * tan(t * PI / 4.0)).normalized()


## The place on the planet under what this pane draws at strip x and depth z: bend.gdshaderinc's globe_dir at its place on the plane, in the axes the mesh is laid with
## (tile_vertex.gdshaderinc hd, pv, sd). Not the match's frame: through a swing the picture's turn is its own.
static func under(pw, tg, x: float, z: float) -> Vector3:
	var ax: float = SimWrap.sdx(pw.view_cam_x, x) / float(tg._reff)
	var az: float = z / float(tg._reff)
	return ((tg._hd as Vector3) * (cos(az) * sin(ax)) + (tg._pv as Vector3) * (cos(az) * cos(ax)) + (tg._sd as Vector3) * sin(az)).normalized()


## The ground this pane's mesh draws at a planet direction: [height, the data's level, the mesh tile's width, the height with no foreground rule], or [] where no tile lies.
static func at(S: SimState, pw, tg, tf, d: Vector3) -> Array:
	for q in range(tg._drawn):
		var got: Array = on_tile(S, pw, tg, tf, q * 16, d)
		if not got.is_empty():
			return got
	return []


## ... as the drawn tile at place o of the instance buffer has it, or [] where it doesn't lie there. own: _corner's; kept: the corners already worked out (a caller that asks many places of one frame).
static func on_tile(S: SimState, pw, tg, tf, o: int, d: Vector3, own: bool = false, kept = null) -> Array:
	var B: PackedFloat32Array = tg._buf
	var w: float = d.dot(Vector3(B[o], B[o + 4], B[o + 8]))
	if w < 0.5:
		return []
	var s: float = atan(d.dot(Vector3(B[o + 1], B[o + 5], B[o + 9])) / w) / (PI / 4.0)
	var t: float = atan(d.dot(third(B, o)) / w) / (PI / 4.0)
	var p := Vector2((s - B[o + 3]) / B[o + 11], (t - B[o + 7]) / B[o + 11]) * 25.0
	if p.x < -1.001 or p.y < -1.001 or p.x > 25.001 or p.y > 25.001:   # (the morph moves a tile's near rim out by up to a cell, over the next one's far cells)
		return []
	for more in ([0, 1] if kept != null else [1]):   # (the cell itself first, then those round it)
		var c: Dictionary = {}
		for b in range(maxi(int(p.y) - more, 0), mini(int(p.y) + 1 + 2 * more, 25) + 1):
			for a in range(maxi(int(p.x) - more, 0), mini(int(p.x) + 1 + 2 * more, 25) + 1):
				var key: int = o * 1024 + a * 32 + b
				if kept != null and (kept as Dictionary).has(key):
					c[Vector2i(a, b)] = kept[key]
					continue
				c[Vector2i(a, b)] = _corner(S, pw, tg, tf, o, a, b, own)
				if kept != null:
					kept[key] = c[Vector2i(a, b)]
		for k in c:
			for tri in [[k, k + Vector2i(1, 0), k + Vector2i(0, 1)], [k + Vector2i(0, 1), k + Vector2i(1, 0), k + Vector2i(1, 1)]]:
				if not (c.has(tri[1]) and c.has(tri[2]) and c.has(tri[0])):
					continue
				var A: Vector2 = c[tri[0]][0]
				var U: Vector2 = (c[tri[1]][0] as Vector2) - A
				var V: Vector2 = (c[tri[2]][0] as Vector2) - A
				var det: float = U.cross(V)
				if absf(det) < 1.0e-6:
					continue
				var P: Vector2 = p - A
				var e1: float = P.cross(V) / det
				var e2: float = U.cross(P) / det
				if e1 >= -1.0e-4 and e2 >= -1.0e-4 and e1 + e2 <= 1.0002:
					var hh: Array = [0.0, 0.0]
					for q3 in [0, 1]:
						hh[q3] = c[tri[0]][q3 + 1] + e1 * (c[tri[1]][q3 + 1] - c[tri[0]][q3 + 1]) + e2 * (c[tri[2]][q3 + 1] - c[tri[0]][q3 + 1])
					return [hh[0], int(floor(B[o + 15] / 16.0)), B[o + 11] * RenderTileField.edge() * 1.5, hh[1]]
	return []


## A body's feet as this pane draws them: his view's own height, the planet's bend taken back out.
static func feet(pw, i: int, wx: float, z: float) -> float:
	return pw.fighter_views[i].position.y + pw.mats.sag(SimWrap.sdx(pw.view_cam_x, wx), z)
