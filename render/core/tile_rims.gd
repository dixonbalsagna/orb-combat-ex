class_name RenderTileRims
extends RefCounted
## Closed edges between the ground's tiles, whatever sizes lie side by side (docs/rendering/still-ground-build.md, part 1). Off: data/render/still-ground.json, rims.
##
## A point on a tile's edge that touches a wider tile IS that tile's own point there: its place, its height, its water and its light are read from the wider tile's layer, by the numbers the wider tile
## itself uses. So nothing is worked out twice and nothing can differ, not even where one of the two has a trench in it and the other can't hold one. Where the wide tile has no point, the edge's point
## moves to its nearest one down the edge, and the triangles beside it lean.
##
## A tile is told of three places only: its two outer sides and the corner between them. Its other two sides touch its own parent's other quarters, and those are drawn whenever it is.
##
## What that needs of the sizes (RenderTileGround._sizes): a tile is drawn in four only once all four are made, and no tile lies beside one more than a size wider. There are no stand-ins then: what
## isn't made yet is simply drawn at the wider size, edges and all.

const NONE := Vector3(-1.0, -1.0, -1.0)
const DA: Array = [-1, 0, 1, 0]   # the sides: low a, low b, high a, high b
const DB: Array = [0, -1, 0, 1]

static var lean: bool = true        # tests only: false, as until 2026-12-28: which tiles touch one is worked out when its edge is first laid, and all of a tile's edges are gone over for a groove in its middle (ground_gap_check --whole-edges)
static var ahead_us: int = 0        # a tool's reading: what working out the new tiles' neighbours cost this frame
static var unsealed: bool = false # tests only: copies keep the edges they were copied with (ground_rim_check --unsealed must fail)
static var seal_us: int = 0         # a tool's reading: what the last seal() cost
static var alone: bool = false    # tests only: no tile is told of a wider one beside it (ground_rim_check --alone must fail)


static func level(k: int) -> int:
	return (k >> 3) & 7


## The tile one size wider that it's a quarter of, and its own quarters.
static func parent(k: int) -> int:
	return RenderTileField.key_of(k & 7, level(k) - 1, ((k >> 6) & 511) >> 1, ((k >> 15) & 511) >> 1)


static func quarter(k: int, q: int) -> int:
	return RenderTileField.key_of(k & 7, level(k) + 1, ((k >> 6) & 511) * 2 + (q & 1), ((k >> 15) & 511) * 2 + (q >> 1))


## A place's names: [face, a, b], a and b in whole steps of which `full` make a face's side. One name inside a face, two on an edge of the cube, three at its corner.
static func names(f: int, full: int, a: int, b: int) -> Array:
	var out: Array = [[f, a, b]]
	if a > 0 and b > 0 and a < full and b < full:
		return out
	var fc: Array = RenderTileField.FACES[f]
	var q: Vector3 = (fc[0] as Vector3) * float(full) + (fc[1] as Vector3) * float(2 * a - full) + (fc[2] as Vector3) * float(2 * b - full)
	for g in range(6):
		var gc: Array = RenderTileField.FACES[g]
		if g != f and (gc[0] as Vector3).dot(q) == float(full):
			out.append([g, (int((gc[1] as Vector3).dot(q)) + full) / 2, (int((gc[2] as Vector3).dot(q)) + full) / 2])
	return out


## The middle of side s of a tile, named on face g, in half tiles.
static func _middle(k: int, s: int, g: int) -> Array:
	for nm in names(k & 7, 2 * RenderTileField.level_n(level(k)), 2 * ((k >> 6) & 511) + 1 + int(DA[s]), 2 * ((k >> 15) & 511) + 1 + int(DB[s])):
		if int(nm[0]) == g:
			return nm
	return []


## The tile of the same size across side s, over the cube's edges too.
static func beside(k: int, s: int) -> int:
	var L: int = level(k)
	var n: int = RenderTileField.level_n(L)
	var i: int = ((k >> 6) & 511) + int(DA[s])
	var j: int = ((k >> 15) & 511) + int(DB[s])
	if i >= 0 and j >= 0 and i < n and j < n:
		return RenderTileField.key_of(k & 7, L, i, j)
	var m: Array = names(k & 7, 2 * n, 2 * ((k >> 6) & 511) + 1 + int(DA[s]), 2 * ((k >> 15) & 511) + 1 + int(DB[s]))[1]
	return RenderTileField.key_of(int(m[0]), L, mini(int(m[1]) >> 1, n - 1), mini(int(m[2]) >> 1, n - 1))


## The tile drawn over tile k's place, if that's k itself or a wider one (split: the tiles drawn in four). Where k is itself in four, k.
static func drawn_over(k: int, split: Dictionary) -> int:
	while level(k) > 0:
		var p: int = parent(k)
		if split.has(p):
			break
		k = p
	return k


## What a tile is told: for its outer side along b, its outer side along a, and the corner between them, the wider tile whose points its own are there (word), or -1.
static func words(k: int, split: Dictionary, field: RenderTileField) -> Vector3:
	var out: Vector3 = NONE
	var L: int = level(k)
	if L == 0 or alone:
		return out
	var i: int = (k >> 6) & 511
	var j: int = (k >> 15) & 511
	for ax in range(2):
		var s: int = ax + (2 if ((i if ax == 0 else j) & 1) == 1 else 0)
		var c: int = drawn_over(beside(k, s), split)
		if level(c) < L:
			var m: Array = _middle(k, s, c & 7)
			out[ax] = _word(c, L, int(m[1]), int(m[2]), field)
	# the corner: the widest tile of all that touch it, and of those as wide the lowest key, so every finer tile there picks the same one
	var n: int = RenderTileField.level_n(L)
	var best: int = -1
	var at: Array = []
	for nm in names(k & 7, n, i + (i & 1), j + (j & 1)):
		for q in range(4):
			var gi: int = int(nm[1]) - 1 + (q & 1)
			var gj: int = int(nm[2]) - 1 + (q >> 1)
			if gi < 0 or gj < 0 or gi >= n or gj >= n:
				continue
			var c: int = drawn_over(RenderTileField.key_of(int(nm[0]), L, gi, gj), split)
			if level(c) < L and (best < 0 or level(c) < level(best) or (level(c) == level(best) and c < best)):
				best = c
				at = nm
	if best >= 0:
		out.z = _word(best, L, 2 * int(at[1]), 2 * int(at[2]), field)
	return out


## A wider tile and which of its points: its layer (10 bits; 0 for one whose points are kept, RenderTileStore: those are found by its place), its face (3), how many sizes wider (3), and for its two directions 0 its low side, 1 its high side, 2 the direction the edge runs in (2 each).
## a, b: the place in half tiles of size L on that tile's face.
static func _word(c: int, L: int, a: int, b: int, field: RenderTileField) -> float:
	var s: int = L - level(c)
	var ea: int = 2 if (a & 1) == 1 else (0 if a == (((c >> 6) & 511) << (s + 1)) else 1)
	var eb: int = 2 if (b & 1) == 1 else (0 if b == (((c >> 15) & 511) << (s + 1)) else 1)
	var lay: int = field.layer_of(c)
	return float((lay if lay < RenderTileField.POOL else 0) | ((c & 7) << 10) | (s << 13) | (ea << 16) | (eb << 18))


## ONE EDGE, ONE HEIGHT. Two tiles of one size side by side each keep the edge between them, and two things can part them:
## - a COPY. Where a trench is cut before the ground's fine tile is made, the tile stands as a copy of a wider one's ground (RenderTileField._draft), for as long as a view looks at it. A finished one beside it has
##   its own finer ground.
## - a HIT. One is laid on a tile that's there by a quicker sum than a tile made afresh has it by, and the two differ in the sixth digit.
## So each place of an edge is as one tile there has it: one with its own ground, and of those the lowest key; of copies alone, the one copied from the finest, then the lowest key. Every tile at a place finds the same one.
## since: the ground's own count (RenderTileField.version) when this was last done. Returns the count now.
static func seal(fd: RenderTileField, since: int) -> int:
	seal_us = 0
	ahead_us = 0
	if lean and not unsealed:
		_rounds_ahead(fd)
	if unsealed or fd.version == since:
		return fd.version
	if fd._drafts.is_empty() and fd.grooves == 0 and (fd._S == null or int(fd._S.storeN) == 0):   # nothing dug: every tile has its places by the same sum
		fd._to_seal.clear()
		return fd.version
	var t0: int = Time.get_ticks_usec()
	var ask: Dictionary = {}   # tile -> which of its sides and corners (_round)
	# (by a list of their own: the ground's log holds 64, and past that every tile there is was asked, which with the second and third size kept can be thousands)
	for k in fd._to_seal:
		var part: int = 255
		if lean and fd._to_seal[k] is Array:   # grooves: the rest of the tile is as it was, and its edges with it
			part = 0
			for rc in fd._to_seal[k]:
				part |= _parts_in(rc)
		if part == 255:
			ask[k] = 255
			var by: Dictionary = _round(k)[2]
			for o in by:
				ask[o] = int(ask.get(o, 0)) | int(by[o])
		elif part > 0:
			ask[k] = int(ask.get(k, 0)) | part
			var on: Array = _round(k)[3]
			for p in range(8):
				if part & (1 << p):
					for o in on[p]:
						ask[o[0]] = int(ask.get(o[0], 0)) | int(o[1])
	fd._to_seal.clear()
	for k in ask:   # (in any order: the tile a place is read from is never changed there)
		_seal(fd, k, ask[k])
	seal_us = Time.get_ticks_usec() - t0
	return fd.version


## Tile k among the ones of its size round it, over the cube's edges too, worked out once for a size of planet:
## [its four sides, each [the tile across it, that one's point beside this side's second, and the step to its next],
##  its four corners (0; high a; high b; both), each the other tiles that have it: [tile, its point there],
##  every tile that touches it, and which of that one's own sides (bits 0 to 3) and corners (4 to 7) do,
##  and the same by its own four sides and four corners: [tile, which of that one's]].
static var _rounds: Dictionary = {}
static var _rounds_of: int = -1

static func _round(k: int) -> Array:
	if _rounds_of != RenderTileField.LEVEL0:
		_rounds_of = RenderTileField.LEVEL0
		_rounds.clear()
	if _rounds.has(k):
		return _rounds[k]
	var C: int = RenderTileField.CELLS
	var sides: Array = []
	var corners: Array = []
	var by: Dictionary = {}
	var on: Array = [[], [], [], [], [], [], [], []]
	for s in range(4):
		var p: Array = _touch(k, [0, 1, C, 1][s], [1, 0, 1, C][s])[1]
		var q: Array = _touch(k, [0, 2, C, 2][s], [2, 0, 2, C][s])[1]
		var at: int = _spot(p[1], p[2])
		sides.append([p[0], at, _spot(q[1], q[2]) - at])
		var its: int = 1 if p[1] == 0 else (2 if p[2] == 0 else (4 if p[1] == C else 8))
		by[p[0]] = int(by.get(p[0], 0)) | its
		on[s].append([p[0], its])
	for c in range(4):
		var here: Array = []
		for at in _touch(k, (c & 1) * C, (c >> 1) * C):
			if at[0] != k:
				here.append([at[0], _spot(at[1], at[2])])
				var its: int = 16 << ((1 if at[1] == C else 0) + (2 if at[2] == C else 0))
				by[at[0]] = int(by.get(at[0], 0)) | its
				on[4 + c].append([at[0], its])
		corners.append(here)
	_rounds[k] = [sides, corners, by, on]
	return _rounds[k]


## The sides (bits 0 to 3) and corners (4 to 7) of a tile that a rect of its layer's points has a point of.
static func _parts_in(rc: PackedInt32Array) -> int:
	var far: int = RenderTileField.CELLS + 1
	var a: Array = [rc[0] <= 1 and rc[2] >= 1, rc[0] <= far and rc[2] >= far]
	var b: Array = [rc[1] <= 1 and rc[3] >= 1, rc[1] <= far and rc[3] >= far]
	var out: int = (1 if a[0] else 0) | (2 if b[0] else 0) | (4 if a[1] else 0) | (8 if b[1] else 0)
	for c in range(4):
		if a[c & 1] and b[c >> 1]:
			out |= 16 << c
	return out


## _round for the tiles that came, a few a frame and the newest first, so it's there when a blow falls on them.
static func _rounds_ahead(fd: RenderTileField) -> void:
	if fd.version == fd.rounds_at and fd.rounds_ask.is_empty():
		return
	var t0: int = Time.get_ticks_usec()
	if fd.version != fd.rounds_at:
		if _rounds_of != RenderTileField.LEVEL0 or fd._stored.is_empty() or int(fd._stored[0][0]) > fd.rounds_at + 1:
			for k in fd._layer:
				if not _rounds.has(k):
					fd.rounds_ask[k] = true
		else:
			for q in range(fd._stored.size() - 1, -1, -1):
				if int(fd._stored[q][0]) <= fd.rounds_at:
					break
				if not _rounds.has(int(fd._stored[q][1])):
					fd.rounds_ask[int(fd._stored[q][1])] = true
		fd.rounds_at = fd.version
	var ask: Array = fd.rounds_ask.keys()
	for q in range(mini(ask.size(), RenderLook.TILE_ROUNDS)):
		var k: int = ask[ask.size() - 1 - q]
		fd.rounds_ask.erase(k)
		if fd._layer.has(k):
			_round(k)
	if _rounds.size() > RenderLook.TILE_ROUNDS_KEPT:   # (a long match goes over far more ground than there are tiles at once)
		for k in _rounds.keys():
			if not fd._layer.has(k):
				_rounds.erase(k)
	ahead_us = Time.get_ticks_usec() - t0


## A tile's place a, b as a point of its layer.
static func _spot(a: int, b: int) -> int:
	return (b + 1) * RenderTileField.TEX + a + 1


## The tiles of its size that have tile k's place a, b: [key, its a there, its b there], k's own first.
static func _touch(k: int, a: int, b: int) -> Array:
	var L: int = level(k)
	var n: int = RenderTileField.level_n(L)
	var C: int = RenderTileField.CELLS
	var out: Array = [[k, a, b]]
	for nm in names(k & 7, n * C, ((k >> 6) & 511) * C + a, ((k >> 15) & 511) * C + b):
		var pa: int = nm[1]
		var pb: int = nm[2]
		for i in ([pa / C, pa / C - 1] if pa % C == 0 else [pa / C]):
			for j in ([pb / C, pb / C - 1] if pb % C == 0 else [pb / C]):
				if i < 0 or j < 0 or i >= n or j >= n:
					continue
				var o: int = RenderTileField.key_of(int(nm[0]), L, i, j)
				if o != k:
					out.append([o, pa - i * C, pb - j * C])
	return out


## Of two tiles, is o the one a place is read from? own: k's rank.
static func _before(fd: RenderTileField, o: int, k: int) -> bool:
	if not fd._layer.has(o):
		return false
	if not fd._drafts.has(o):
		return o < k or fd._drafts.has(k)
	if not fd._drafts.has(k):
		return false
	var a: int = int(fd._draft_of.get(o, 0))
	var b: int = int(fd._draft_of.get(k, 0))
	return a > b or (a == b and o < k)


## Can k's edge differ from o's? On ground nothing was ever dug in, two finished tiles have the same digits.
static func _may_differ(fd: RenderTileField, k: int, o: int) -> bool:
	if fd._drafts.has(k):
		return true
	for lay in [int(fd._layer[k]), int(fd._layer[o])]:
		if not (fd._gs[lay] as PackedFloat32Array).is_empty() or not (fd._bs[lay] as PackedFloat32Array).is_empty():
			return true
	return false


## Of tile k, the sides and corners named in `parts` (_round) take what the tile they're read from has there.
static func _seal(fd: RenderTileField, k: int, parts: int) -> void:
	if not fd._layer.has(k):
		return
	var C: int = RenderTileField.CELLS
	var T: int = RenderTileField.TEX
	var by: Array = _round(k)
	var runs: Array = []   # [the layer read from, its first point, its step, this tile's first point, its step, how many]
	for s in range(4):
		if parts & (1 << s) and _before(fd, by[0][s][0], k) and _may_differ(fd, k, by[0][s][0]):
			runs.append([int(fd._layer[by[0][s][0]]), by[0][s][1], by[0][s][2], _spot([0, 1, C, 1][s], [1, 0, 1, C][s]), T if s & 1 == 0 else 1, C - 1])
	for c in range(4):
		if parts & (16 << c):
			var best: Array = []
			for at in by[1][c]:
				if _before(fd, at[0], k if best.is_empty() else int(best[0])):
					best = at
			if not best.is_empty() and _may_differ(fd, k, best[0]):
				runs.append([int(fd._layer[best[0]]), best[1], 0, _spot((c & 1) * C, (c >> 1) * C), 0, 1])
	if runs.is_empty():
		return
	var copy: bool = fd._drafts.has(k)
	var slot: int = int(fd._layer[k])
	var hs: PackedFloat32Array = fd._hs[slot]
	var gs: PackedFloat32Array = fd._gs[slot]
	var cs: PackedByteArray = fd._cs[slot]
	var ws: PackedFloat32Array = fd._wets[slot]
	var ground: PackedFloat32Array = fd._drafts[k] if copy else PackedFloat32Array()
	var any: bool = false
	for r in runs:
		var oh: PackedFloat32Array = fd._hs[r[0]]
		var og: PackedFloat32Array = fd._gs[r[0]]
		var oc: PackedByteArray = fd._cs[r[0]]
		var ow: PackedFloat32Array = fd._wets[r[0]]
		var bare: bool = og.is_empty()
		var p: int = r[1]
		var q: int = r[3]
		var dp: int = r[2]
		var dq: int = r[4]
		for i in range(int(r[5])):
			var h: float = oh[p]
			var g: float = 0.0 if bare else og[p]
			var c: int = oc.decode_u32(p * 4)
			if h != hs[q] or c != cs.decode_u32(q * 4) or g != (0.0 if gs.is_empty() else gs[q]):
				any = true
				hs[q] = h
				cs.encode_u32(q * 4, c)
				if copy:
					ground[q] = h - g
				elif not ws.is_empty() and not ow.is_empty():
					ws[q] = ow[p]
				if gs.is_empty() and g != 0.0:
					gs.resize(T * T)
				if not gs.is_empty():
					gs[q] = g
			p += dp
			q += dq
	if any:
		fd._hs[slot] = hs
		fd._gs[slot] = gs
		fd._cs[slot] = cs
		if copy:
			fd._drafts[k] = ground
		elif not ws.is_empty():
			fd._wets[slot] = ws
		fd._cut_shown(k, fd._whole())


## A drawn tile's corner (a, b: 0 to 25) as the vertex stage has it (tile_point, tile_read.gdshaderinc), from its instance at o in the buffer:
## [where it lies on the tile, in the tile's points; its direction; the layer it's read from; its point there, the layer's first being 0; its place on the cube, in whole steps of the finest size's points].
static func point(buf: PackedFloat32Array, o: int, a: int, b: int) -> Array:
	var n := Vector3(buf[o], buf[o + 4], buf[o + 8])
	var u := Vector3(buf[o + 1], buf[o + 5], buf[o + 9])
	var size: float = buf[o + 11]
	var across: int = int(2.0 / size + 0.5)
	var ci: int = int((buf[o + 3] + 1.0) / size + 0.5)
	var cj: int = int((buf[o + 7] + 1.0) / size + 0.5)
	var lay: int = int(buf[o + 12] + 0.01)
	var own := Vector2(float(a), float(b))
	var pa: int = ci * RenderTileField.CELLS + a
	var pb: int = cj * RenderTileField.CELLS + b
	var on_a: bool = a == (ci & 1) * RenderTileField.CELLS
	var on_b: bool = b == (cj & 1) * RenderTileField.CELLS
	var word: float = buf[o + 10] if on_a and on_b else (buf[o + 2] if on_a else (buf[o + 6] if on_b else -1.0))
	var w: Vector3 = n.cross(u)
	if word >= 0.0 and on_a != on_b:   # one that goes down to the tile's own corner goes where the corner goes: an even wider tile may touch it there
		var by: int = (1 << ((int(word) >> 13) & 7)) - 1
		var ca: int = (ci & 1) * RenderTileField.CELLS
		var cb: int = (cj & 1) * RenderTileField.CELLS
		if (on_a and pb - (pb & by) == cj * RenderTileField.CELLS + cb) or (on_b and pa - (pa & by) == ci * RenderTileField.CELLS + ca):
			own = Vector2(float(ca), float(cb))
			pa = ci * RenderTileField.CELLS + ca
			pb = cj * RenderTileField.CELLS + cb
			on_a = true
			on_b = true
			word = buf[o + 10]
	if word >= 0.0:
		var k: int = int(word)
		var s: int = (k >> 13) & 7
		var ea: int = (k >> 16) & 3
		var eb: int = (k >> 18) & 3
		var full: int = across * RenderTileField.CELLS
		if ea == 2 or eb == 2:
			own -= Vector2(0.0, float(pb & ((1 << s) - 1))) if on_a else Vector2(float(pa & ((1 << s) - 1)), 0.0)
		var p: Vector3 = n * float(full) + u * float(2 * pa - full) + w * float(2 * pb - full)
		n = RenderTileField.FACES[(k >> 10) & 7][0]
		u = RenderTileField.FACES[(k >> 10) & 7][1]
		w = RenderTileField.FACES[(k >> 10) & 7][2]
		pa = ((int(p.dot(u)) + full) / 2) >> s
		pb = ((int(p.dot(w)) + full) / 2) >> s
		var from: int = ((cj if on_a else ci) >> s) * RenderTileField.CELLS
		a = pa - from if ea == 2 else ea * RenderTileField.CELLS
		b = pb - from if eb == 2 else eb * RenderTileField.CELLS
		across = across >> s
		lay = k & 1023
		if RenderTileStore.on:
			lay = kept_at((k >> 10) & 7, across, (pa - a) / RenderTileField.CELLS, (pb - b) / RenderTileField.CELLS, lay)
	var whole: float = float(across * RenderTileField.CELLS)
	var fine: int = RenderTileField.LEVEL0 * 16 / across
	var all: int = RenderTileField.LEVEL0 * 16 * RenderTileField.CELLS
	return [own, (n + u * _side(pa, whole) + w * _side(pb, whole)).normalized(), lay, Vector2i(a + 1, b + 1), n * float(all) + u * float(2 * pa * fine - all) + w * float(2 * pb * fine - all)]


## The place in RenderTileField's lists of the tile at i, j of `across` to a face's side, where its points are kept; else lay.
static func kept_at(f: int, across: int, i: int, j: int, lay: int) -> int:
	var L: int = 0
	while RenderTileField.level_n(L) < across:
		L += 1
	var q: int = RenderTileStore.place_of(RenderTileField.key_of(f, L, i, j))
	return lay if q < 0 else RenderTileField.POOL + q


## Along a face's side: exactly -1 and 1 at its ends, where the tangent of an eighth of a turn is a digit off and two faces would part.
static func _side(a: int, full: float) -> float:
	return -1.0 if a <= 0 else (1.0 if float(a) >= full else tan((-1.0 + 2.0 * float(a) / full) * PI / 4.0))
