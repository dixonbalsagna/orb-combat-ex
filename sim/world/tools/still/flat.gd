extends WorldStill.Land
## The made-up flat land of research/water-in-holes/water.js, for still_check: 384 x 160 columns of 32 units, joined left to right, whole sixteenths. Its ground, its open water and its blows are water.js's, line for line, so
## that the pass can be held to water.js's own answers. Records are the piles' dictionaries.

const NC: int = 384
const NR: int = 160
const COL: int = 32
const W: int = NC * COL
const CAP: int = 330 * 16
const JS_NONE: int = -32768

var ground := PackedInt32Array()
var level := PackedInt32Array()      # NONE where dry
var bowl := PackedInt32Array()
var groove := PackedInt32Array()
var rise := PackedInt32Array()
var now := PackedInt32Array()
var dug := PackedInt32Array()
var tile := PackedByteArray()        # which 16 x 16 blocks hold open water


func _init(base_: PackedInt32Array, lvl_: PackedInt32Array) -> void:
	ground = base_
	level = lvl_
	now = base_.duplicate()
	for a in [0]:
		bowl.resize(NC * NR)
		groove.resize(NC * NR)
		rise.resize(NC * NR)
		dug.resize(NC * NR)
	tile.resize((NC / 16) * (NR / 16))
	for c in range(NC * NR):
		if level[c] != WorldStill.NONE:
			tile[(c % NC) / 16 + (c / NC / 16) * (NC / 16)] = 1


static func sdx(a: int, b: int) -> int:
	var d: int = posmod(b - a, W)
	return d - W if d > W / 2 else d


func blowAt(r: Dictionary, i: int, j: int) -> int:
	var px: int = sdx(r.x, i * COL)
	var py: int = j * COL - r.y
	var q: int
	if r.kind == "bowl":
		q = (px * px + py * py) * 64 / (r.R * r.R) * 16
	else:
		var bx: int = sdx(r.x, r.x2)
		var by: int = r.y2 - r.y
		var len2: int = bx * bx + by * by
		var t: int = clampi(px * bx + py * by, 0, len2)
		var f: int = t * 1024 / len2
		var ex: int = px - ((bx * f) >> 10)
		var ey: int = py - ((by * f) >> 10)
		q = (ex * ex + ey * ey) * 64 / (r.R * r.R) * 16
	if q < 1024:
		return r.D * 16 * (1048576 - q * q) / 1048576
	if q < 2048 and r.rim > 0:
		var u: int = 2048 - q
		return -(r.rim * 16 * u * u / 1048576)
	return 0


## [first column, columns, first row, last row]
func boxOf(r: Dictionary, pad: int) -> Array:
	var m: int = r.R + (r.R >> 1) + pad
	if r.kind == "bowl":
		return [(r.x - m + W) / COL - NC, 2 * m / COL + 2, maxi(0, (r.y - m) / COL), mini(NR - 1, (r.y + m) / COL + 1)]
	var bx: int = sdx(r.x, r.x2)
	var lo: int = mini(0, bx)
	var hi: int = maxi(0, bx)
	return [(r.x + lo - m + W) / COL - NC, (hi - lo + 2 * m) / COL + 2, maxi(0, (mini(r.y, r.y2) - m) / COL), mini(NR - 1, (maxi(r.y, r.y2) + m) / COL + 1)]


func dig(r: Dictionary) -> void:
	var b: Array = boxOf(r, 0)
	for j in range(b[2], b[3] + 1):
		for a in range(0, b[1] + 1):
			var i: int = posmod(b[0] + a, NC)
			var v: int = blowAt(r, i, j)
			if v == 0:
				continue
			var c: int = i + j * NC
			if v > 0:
				if r.kind == "bowl":
					bowl[c] += v
				else:
					groove[c] = maxi(groove[c], v)
			else:
				rise[c] = maxi(rise[c], -v)
			dug[c] = mini(CAP, bowl[c] + groove[c])
			now[c] = ground[c] - dug[c] + (0 if dug[c] > 0 else rise[c])


func look(key: int) -> void:
	looks += 1
	g = now[key]
	lvl = level[key]
	cut = dug[key]


func nb(key: int, q: int, s: int) -> int:
	var i: int = key % NC
	var j: int = key / NC
	if q < 2:
		return posmod(i + (s if q == 0 else -s), NC) + j * NC
	j += s if q == 2 else -s
	return i + j * NC if j >= 0 and j < NR else -1


func cover(r, s: int, _rim: bool) -> Array:
	var keys := PackedInt32Array()
	var signs := PackedInt32Array()
	var b: Array = boxOf(r, 0)
	for J in range((b[2] + s - 1) / s, b[3] / s + 1):
		for I in range((b[0] + NC + s - 1) / s, (b[0] + NC + b[1]) / s + 1):
			var i: int = (I * s) % NC
			var v: int = blowAt(r, i, J * s)
			if v != 0:
				keys.append(i + J * s * NC)
				signs.append(1 if v > 0 else -1)
	return [keys, signs]


func columns(r) -> int:
	var c: int = r.R / COL
	return 22 * c * c / 7 if r.kind == "bowl" else (2 * r.half / COL) * (2 * r.R / COL)


func radius(r) -> int:
	return r.R


func mayFill(r) -> bool:
	var b: Array = boxOf(r, COL)
	for J in range(b[2] / 16, b[3] / 16 + 1):
		for a in range(0, b[1] + 16, 16):
			if tile[posmod(b[0] + mini(a, b[1]), NC) / 16 + J * (NC / 16)] == 1:
				return true
	return false


func touch(a, b) -> bool:
	var A: Array = boxOf(a, 0)
	var B: Array = boxOf(b, 0)
	if A[3] < B[2] or B[3] < A[2]:
		return false
	var d: int = posmod(B[0] - A[0], NC)
	return d <= A[1] or NC - d <= B[1]


func corners(key: int, s: int) -> PackedInt32Array:
	var i: int = key % NC
	var j: int = key / NC
	var x: int = i % s
	var y: int = j % s
	var fx: int = 1 if 2 * x >= s else 0
	var fy: int = 1 if 2 * y >= s else 0
	var out := PackedInt32Array()
	var xFirst: bool = absi(2 * x - s) <= absi(2 * y - s)
	for n in range(1 if s == 1 else 4):
		var m: int = n if xFirst else [0, 2, 1, 3][n]
		var bx: int = 1 - fx if m & 1 else fx
		var by: int = 1 - fy if m & 2 else fy
		if (bx == 1 and x == 0) or (by == 1 and y == 0):
			continue
		var J: int = j - y + by * s
		out.append((i - x + bx * s) % NC + J * NC)   # (a row past the map's foot is in no answer)
	return out
