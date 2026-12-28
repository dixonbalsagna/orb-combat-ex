class_name WorldStill
extends RefCounted
## Still water, worked out once (docs/world/still-water.md; Research's way 3, research/water-in-holes/water.js, square for square; data/biomes/still.json, off: nothing in the game calls this yet).
##
## When a hole opens, one pass over coarse squares finds which of them water can reach, how high it ends up standing and on which tick each pool is full. Nothing runs after that. A fight may read a square as dry until
## its pool is full, then at its still depth; the running-in is a picture made from `arrive` and never read. The sea, the lakes and the rivers keep their level whatever is dug.
##
## The answer is a pure function of the ordered records and the planet: nothing here is hashed, saved or sent. A rollback cuts the answers back to the records that are left (Answers.cut) and the older water stands again.
##
## Heights are whole sixteenths of a unit, so every comparison is exact. A square is a node of the field's own 32-unit lattice (six faces; WorldField.dirOf at 4 nodes a cell), every `s`-th node each way (s = 2: 64 units).
## The pass asks the ground only through Land, so the check can run the same pass on made-up flat ground and hold it to water.js.

const PATH := "res://data/biomes/still.json"
const SCHEMA := "biomes.still/1"
const Q: int = 16                 # sixteenths in a unit
const NONE: int = -(1 << 30)      # no water, no level
const HIGH: int = 1 << 30         # no lip found yet
const DRY: int = 0                # what a square is: healthy and dry
const DUG: int = 1                # ... dry land once, dug now
const OPEN: int = 2               # ... the sea, a lake or a river
const BLOWN: int = 3              # ... open water this blow threw out
const PACK: int = 20              # a heap entry is key << PACK | square
const LOW: int = (1 << PACK) - 1

static var _d: Dictionary = {}
static var _loaded: bool = false
static var _errors: Array = []
static var K_ON: bool = false
static var K_LEAST: int = 2
static var K_FIRST: int = 256
static var K_MAX: int = 1024
static var K_STREAM: int = 14 * Q
static var K_FALL: int = 6 * Q
static var K_DELAY: int = 10
static var K_FLAT: int = 20
static var K_SPEED: int = 14
static var K_FILL_MIN: int = 30
static var K_FILL_MAX: int = 240
static var K_QUICK: float = 300.0


static func data() -> Dictionary:
	if not _loaded:
		_load()
	return _d


static func dataErrors() -> Array:
	if not _loaded:
		_load()
	return _errors


static func on() -> bool:
	if not _loaded:
		_load()
	return K_ON


static func _load() -> void:
	_loaded = true
	_d = {}
	_errors = []
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		_errors.append("still.json: cannot open " + PATH)
		return
	var j = JSON.parse_string(f.get_as_text())
	if not (j is Dictionary) or j.get("schema", "") != SCHEMA:
		_errors.append("still.json: not a %s object" % SCHEMA)
		return
	for k in ["enabled", "least", "first", "maxCells", "stream", "fall", "delayTicks", "flat", "speed", "fillMin", "fillMax", "quickRise"]:
		if not j.has(k):
			_errors.append("still.json: %s is missing" % k)
			return
	_d = j
	K_ON = bool(j.enabled)
	K_LEAST = int(j.least)
	K_FIRST = int(j.first)
	K_MAX = int(j.maxCells)
	K_STREAM = int(j.stream) * Q
	K_FALL = int(j.fall) * Q
	K_DELAY = int(j.delayTicks)
	K_FLAT = int(j.flat)
	K_SPEED = int(j.speed)
	K_FILL_MIN = int(j.fillMin)
	K_FILL_MAX = int(j.fillMax)
	K_QUICK = float(j.quickRise)


## ===================================================================== the ground, as the pass asks for it
## A square is a whole number (its key). Records are whatever the land knows them by: the store's indices on the planet.
class Land extends RefCounted:
	var g: int = 0           # look()'s answer: the ground now,
	var lvl: int = NONE      # ... the level of the open water that stood here before any blow (NONE: dry land),
	var cut: int = 0         # ... and how far the blows have lowered the ground (never below 0)
	var maxS: int = 1 << 20  # the widest square this land has
	var looks: int = 0       # squares read (a count for tools)

	func look(_key: int) -> void:
		pass

	## The square s columns away: q 0 and 1 are one axis (up, down), 2 and 3 the other; -1 where there is none.
	func nb(_key: int, _q: int, _s: int) -> int:
		return -1

	## The squares of stride s a record touches, in a fixed order: [keys, +1 dug or -1 thrown up]. `rim`: the thrown-up ones are wanted.
	func cover(_r, _s: int, _rim: bool) -> Array:
		return [PackedInt32Array(), PackedInt32Array()]

	func columns(_r) -> int:     # about how many 32-unit columns the record digs
		return 0

	func radius(_r) -> int:      # its radius, or a groove's half width, units
		return 0

	func mayFill(_r) -> bool:    # the quick "no"
		return true

	func touch(_a, _b) -> bool:  # could the two records' ground meet?
		return true

	## The corners of the stride-s square round a key, the nearest first: up to four keys.
	func corners(_key: int, _s: int) -> PackedInt32Array:
		return PackedInt32Array()


## ===================================================================== one answer
class Layer extends RefCounted:
	var recs: Array = []
	var t0: int = 0
	var s: int = 2
	var at: Dictionary = {}               # key -> index into the lists below
	var cells := PackedInt32Array()       # the squares, by key
	var H := PackedInt32Array()           # the level the water ends up at, or NONE
	var G := PackedInt32Array()           # the ground there
	var still := PackedInt32Array()       # ticks after t0 at which a fight may read it
	var stream := PackedByteArray()       # 1: a thin run of water, which keeps its depth over finer ground, not its level
	var pool := PackedInt32Array()        # which pool it is in, or -1
	var arrive := PackedInt32Array()      # sixteenths of a tick after the delay at which the first water gets here (the picture's)
	var fresh := PackedByteArray()        # 1: this water is new
	var old := PackedInt32Array()         # the level that stood here before
	var pools: Array = []                 # {low, level, vol, cells, fill, first, full}
	var wet: int = 0
	var top: int = NONE
	var looks: int = 0
	var pops: int = 0
	var tries: int = 1                    # how many square sizes were tried


## The answers so far, oldest first. What a fight reads, and what the next answer takes as standing water.
class Answers extends RefCounted:
	var land: Land
	var layers: Array = []

	func _init(l: Land) -> void:
		land = l

	## Which square of an answer speaks for `key`, whose ground is g: the nearest, or if that one is dry the next nearest of the four round it whose water stands above this ground. -1: none is in the answer.
	func speaks(l: Layer, key: int, g: int) -> int:
		var first: int = -1
		for c in land.corners(key, l.s):
			var h: int = l.at.get(c, -1)
			if h < 0:
				continue
			if l.H[h] != NONE and levelBy(l, h, g) != NONE:
				return h
			if first < 0:
				first = h
		return first

	func levelBy(l: Layer, h: int, g: int) -> int:
		if h < 0 or l.H[h] == NONE:
			return NONE
		var v: int = mini(l.top, g + l.H[h] - l.G[h]) if l.stream[h] == 1 else l.H[h]
		return v if v > g else NONE

	## The level the water ends up at by the newest answer that knows the square, or NONE.
	func levelAt(key: int, g: int) -> int:
		for n in range(layers.size() - 1, -1, -1):
			var h: int = speaks(layers[n], key, g)
			if h >= 0:
				return levelBy(layers[n], h, g)
		return NONE

	## THE READ FOR A FIGHT: the depth of still water at a square on a tick, sixteenths. Before a pool is full it reads what stood there before the blow. (Open water is the caller's: the sea and the records.)
	func depthAt(key: int, g: int, tick: int) -> int:
		for n in range(layers.size() - 1, -1, -1):
			var l: Layer = layers[n]
			var h: int = speaks(l, key, g)
			if h >= 0 and tick >= l.t0 + l.still[h]:
				var v: int = levelBy(l, h, g)
				return 0 if v == NONE else v - g
		return 0

	## An older hole with water in it that this record's ground could meet?
	func beside(r) -> bool:
		for l in layers:
			if l.wet > 0:
				for o in l.recs:
					if land.touch(o, r):
						return true
		return false

	## A rollback: only the first n answers stand.
	func cut(n: int) -> void:
		layers.resize(mini(n, layers.size()))


## The holes of one tick, or of a few: those that touch share one answer. Which holes share is by tick, so it is the same for everyone.
static func groups(land: Land, recs: Array) -> Array:
	var out: Array = []
	for r in recs:
		var one: Array = []
		var rest: Array = []
		for g in out:
			var hit: bool = false
			for o in g:
				if land.touch(o, r):
					hit = true
					break
			if hit:
				one.append_array(g)
			else:
				rest.append(g)
		one.append(r)
		rest.append(one)
		out = rest
	return out


## The whole answer in one go.
static func solve(ans: Answers, recs: Array, t0: int, stride: int = 0, cap: int = 0) -> Layer:
	var j := Job.new(ans, recs, t0, stride, cap)
	while not j.run(1 << 30):
		pass
	return j.layer


## ===================================================================== the pass
## run(units) does about `units` of work (one a step, LOOK a square read) and is true when the answer is in ans.layers. The answer doesn't depend on how the work is cut up; it must be finished within the delay.
class Job extends RefCounted:
	const LOOK: int = 8                  # a square read counts as this many steps

	var ans: Answers
	var land: Land
	var recs: Array
	var layer: Layer
	var s: int = 0
	var cap: int = 0
	var phase: int = 0
	var left: int = 0
	var n: int = 0                       # where the phase's loop has got to
	var ri: int = 0                      # which record's squares are being taken
	var cov: Array = []
	var covAt: int = 0
	var near: bool = false
	var water: bool = false
	var tries: int = 1
	var pops: int = 0
	var looks: int = 0
	var id: Dictionary = {}              # key -> square
	var cell := PackedInt32Array()
	var G := PackedInt32Array()
	var OL := PackedInt32Array()         # the open water's level there
	var CUT := PackedInt32Array()
	var KIND := PackedByteArray()
	var NB := PackedInt32Array()         # four neighbours a square, -2 until asked
	var region := PackedInt32Array()     # the squares of the hole and of every older hole joined to it
	var inR := PackedByteArray()
	var blown := PackedByteArray()
	var W := PackedInt32Array()          # how high water could stand before it ran off
	var H := PackedInt32Array()          # how high it does
	var T := PackedInt32Array()
	var P := PackedInt32Array()
	var fresh := PackedByteArray()
	var old := PackedInt32Array()
	var srcs := PackedInt32Array()
	var inflow: int = 0
	var heap := PackedInt64Array()

	func _init(a: Answers, rs: Array, t: int, stride: int = 0, cap_: int = 0) -> void:
		if not WorldStill._loaded:
			WorldStill._load()
		ans = a
		land = a.land
		recs = rs
		layer = Layer.new()
		layer.recs = rs
		layer.t0 = t
		cap = cap_ if cap_ > 0 else WorldStill.K_MAX
		s = stride
		if s == 0:
			s = WorldStill.K_LEAST
			var size: int = 0
			var thin: int = 1 << 30
			for r in rs:
				size += land.columns(r)
				thin = mini(thin, land.radius(r))
			while size / (s * s) > WorldStill.K_FIRST and 2 * s * 32 * 3 <= thin and 2 * s <= land.maxS:   # wider squares for a big hole, but always three to the radius of the smallest
				s *= 2

	func _push(key: int, k: int) -> void:
		var v: int = (key << PACK) | k
		var i: int = heap.size()
		heap.append(v)
		while i > 0:
			var p: int = (i - 1) >> 1
			var pv: int = heap[p]
			if pv <= v:
				break
			heap[i] = pv
			i = p
		heap[i] = v

	func _pop() -> int:
		var out: int = heap[0]
		var m: int = heap.size() - 1
		var v: int = heap[m]
		heap.resize(m)
		if m > 0:
			var i: int = 0
			var c: int = 1
			while c < m:
				var cv: int = heap[c]
				if c + 1 < m and heap[c + 1] < cv:
					c += 1
					cv = heap[c]
				if cv >= v:
					break
				heap[i] = cv
				i = c
				c = 2 * i + 1
			heap[i] = v
		pops += 1
		return out

	## The square of a key, read the first time it is asked for.
	func _at(key: int) -> int:
		var k: int = id.get(key, -1)
		if k >= 0:
			return k
		land.look(key)
		looks += 1
		left -= LOOK
		k = cell.size()
		id[key] = k
		cell.append(key)
		G.append(land.g)
		CUT.append(land.cut)
		var open: bool = land.lvl != NONE and land.g < land.lvl
		OL.append(land.lvl if open else NONE)
		KIND.append(OPEN if open else (DUG if land.cut >= 1 and land.lvl == NONE else DRY))
		inR.append(0)
		blown.append(0)
		for q in range(4):
			NB.append(-2)
		return k

	func _nb(k: int, q: int) -> int:
		var v: int = NB[k * 4 + q]
		if v == -2:
			var key: int = land.nb(cell[k], q, s)
			v = _at(key) if key >= 0 else -1
			NB[k * 4 + q] = v
		return v

	## The same, but a square nobody has read stays unread (-1).
	func _nbKnown(k: int, q: int) -> int:
		var v: int = NB[k * 4 + q]
		if v == -2:
			return id.get(land.nb(cell[k], q, s), -1)
		return v

	func _take(k: int) -> void:
		if inR[k] == 0:
			inR[k] = 1
			region.append(k)

	func _again() -> void:   # too many squares: start over with squares twice as wide
		s *= 2
		tries += 1
		water = false
		id.clear()
		cell.clear()
		G.clear()
		OL.clear()
		CUT.clear()
		KIND.clear()
		NB.clear()
		region.clear()
		inR.clear()
		blown.clear()
		ri = 0
		cov = []
		phase = 1

	func run(units: int) -> bool:
		left = units
		while left > 0 and phase < 12:
			match phase:
				0: _may()
				1: _seeds()
				2: _grow()
				3: _lips()
				4: _heldBack()
				5: _inlets()
				6: _runIn()
				7: _what()
				8: _sources()
				9: _pools()
				10: _arrivals()
				11: _write()
		return phase >= 12

	func _may() -> void:
		n = 0
		phase = 11
		for r in recs:
			if land.mayFill(r) or ans.beside(r):
				phase = 1
				break

	## 1. the squares of the holes
	func _seeds() -> void:
		while ri < recs.size():
			if cov.is_empty():
				near = ans.beside(recs[ri])
				cov = land.cover(recs[ri], s, near)
				covAt = 0
			var keys: PackedInt32Array = cov[0]
			var signs: PackedInt32Array = cov[1]
			while covAt < keys.size():
				if left <= 0:
					return
				left -= 1
				var up: bool = signs[covAt] < 0
				if up and not near:
					covAt += 1
					continue
				var k: int = _at(keys[covAt])
				covAt += 1
				if up:   # a new rim can change the lip of an older hole
					for q in range(4):
						var m: int = _nb(k, q)
						if m >= 0 and KIND[m] == DUG:
							_take(m)
					continue
				blown[k] = 1
				if KIND[k] == OPEN:
					KIND[k] = BLOWN
					water = true
				if KIND[k] != DRY:
					_take(k)
			ri += 1
			cov = []
		n = 0
		phase = 2

	## ... and every older hole joined to them
	func _grow() -> void:
		while n < region.size():
			if left <= 0:
				return
			left -= 1
			var k: int = region[n]
			n += 1
			for q in range(4):
				var m: int = _nb(k, q)
				if m < 0:
					continue
				if KIND[m] == DUG:
					_take(m)
				elif KIND[m] >= OPEN:
					water = true
			if region.size() > cap and s < 16 and 2 * s <= land.maxS:
				_again()
				return
		if not water:
			n = 0
			phase = 11
			return
		var m0: int = cell.size()
		W.resize(m0)
		W.fill(HIGH)
		H.resize(m0)
		H.fill(NONE)
		n = 0
		phase = 3

	## 2. how high water could stand on each square before it ran off over healthy ground, or out into open water
	func _lips() -> void:
		while n < region.size():
			if left <= 0:
				return
			left -= 1
			var k: int = region[n]
			n += 1
			if KIND[k] != DUG:
				continue
			var c: int = HIGH
			for q in range(4):
				var m: int = NB[k * 4 + q]
				if m < 0:
					continue
				var kd: int = KIND[m]
				if kd >= OPEN:
					c = mini(c, OL[m])
				elif kd == DRY:
					c = mini(c, G[m])
			if c < HIGH:
				W[k] = maxi(c, G[k])
				_push(W[k], k)
		phase = 4

	func _heldBack() -> void:
		while not heap.is_empty():
			if left <= 0:
				return
			left -= 1
			var e: int = _pop()
			var k: int = e & LOW
			var w: int = W[k]
			if (e >> PACK) > w:
				continue
			for q in range(4):
				var m: int = NB[k * 4 + q]
				if m < 0 or KIND[m] != DUG:
					continue
				var v: int = maxi(w, G[m])
				if v < W[m]:
					W[m] = v
					_push(v, m)
		n = 0
		phase = 5

	## 3. how high it does stand: run in from open water, never above the water it came from. Where it runs on downhill its top falls away gently, and stays under the old ground.
	func _give(k: int, head: int) -> void:
		var g: int = G[k]
		if g >= head:
			return
		var c: int = CUT[k]
		var rest: int = W[k] if W[k] > g else g + mini(WorldStill.K_STREAM, c >> 1)
		var v: int = mini(head, maxi(rest, mini(head - WorldStill.K_FALL * s, g + c - (c >> 2))))
		if v > g and v > H[k]:
			H[k] = v
			_push(-v, k)

	func _inlets() -> void:
		while n < region.size():
			if left <= 0:
				return
			left -= 1
			var k: int = region[n]
			n += 1
			if KIND[k] == BLOWN:
				H[k] = OL[k]
				continue
			for q in range(4):
				var m: int = NB[k * 4 + q]
				if m >= 0 and KIND[m] >= OPEN:
					_give(k, OL[m])
		phase = 6

	func _runIn() -> void:
		while not heap.is_empty():
			if left <= 0:
				return
			left -= 1
			var e: int = _pop()
			var k: int = e & LOW
			if -(e >> PACK) < H[k]:
				continue
			for q in range(4):
				var m: int = NB[k * 4 + q]
				if m >= 0 and KIND[m] == DUG:
					_give(m, H[k])
		var m0: int = cell.size()
		fresh.resize(m0)
		fresh.fill(0)
		old.resize(m0)
		old.fill(NONE)
		P.resize(m0)
		P.fill(-1)
		T.resize(m0)
		T.fill(HIGH)
		n = 0
		phase = 7

	## 4. what is new water: a square that already held some and wasn't hit counts as a source
	func _what() -> void:
		while n < region.size():
			if left <= 0:
				return
			left -= 1
			var k: int = region[n]
			n += 1
			old[k] = OL[k] if KIND[k] == BLOWN else ans.levelAt(cell[k], G[k])
			fresh[k] = 1 if H[k] != NONE and (old[k] == NONE or blown[k] == 1) else 0
		n = 0
		phase = 8

	func _sources() -> void:
		while n < region.size():
			if left <= 0:
				return
			left -= 1
			var k: int = region[n]
			n += 1
			if fresh[k] == 0:
				continue
			for q in range(4):
				var m: int = NB[k * 4 + q]
				if m < 0:
					continue
				var src: int = OL[m] if KIND[m] == OPEN else (H[m] if inR[m] == 1 and fresh[m] == 0 else NONE)
				if src != NONE and G[k] < src:
					inflow += src - G[k]
					srcs.append(k)
		n = 0
		phase = 9

	## The pools, how much each has to take in, and how long that takes.
	func _pools() -> void:
		while n < region.size():
			if left <= 0:
				return
			var k0: int = region[n]
			n += 1
			left -= 1
			if fresh[k0] == 0 or P[k0] >= 0:
				continue
			var p: int = layer.pools.size()
			var list := PackedInt32Array([k0])
			var vol: int = 0
			var low: int = G[k0]
			var held: bool = false
			P[k0] = p
			var h: int = 0
			while h < list.size():
				var k: int = list[h]
				h += 1
				var hk: int = H[k]
				vol += hk - G[k]
				low = mini(low, G[k])
				if KIND[k] == BLOWN or W[k] > G[k]:
					held = true
				for q in range(4):
					var m: int = NB[k * 4 + q]
					if m >= 0 and inR[m] == 1 and fresh[m] == 1 and P[m] < 0 and absi(H[m] - hk) <= WorldStill.K_FALL * s + 8:
						P[m] = p
						list.append(m)
			left -= h
			var fill: int = WorldStill.K_FILL_MIN
			if held:
				fill = maxi(fill, mini(WorldStill.K_FILL_MAX, vol * s * 32 / (maxi(1, inflow) * WorldStill.K_SPEED)))
			layer.pools.append({"low": low, "level": H[k0], "vol": vol, "cells": h, "fill": fill, "first": -1, "full": 0})
		for k in srcs:
			if T[k] > 0:
				T[k] = 0
				_push(0, k)
		phase = 10

	## 5. when the water gets to each square: spread from the sources; a pool lets water past only once it is full
	func _arrivals() -> void:
		var step: int = WorldStill.K_FLAT * s
		var slant: int = step * 181 / 128
		while not heap.is_empty():
			if left <= 0:
				return
			left -= 1
			var e: int = _pop()
			var k: int = e & LOW
			var t: int = e >> PACK
			if t > T[k]:
				continue
			var pk: int = P[k]
			var p: Dictionary = layer.pools[pk]
			if p.first < 0:
				p.first = t
				p.full = t + p.fill * 16
			var hk: int = H[k]
			var past: int = maxi(t, p.full)
			for q in range(8):   # the four beside it, then the four at its corners
				var m: int
				if q < 4:
					m = NB[k * 4 + q]
				else:
					m = NB[k * 4 + (q & 1)]
					if m >= 0:
						m = _nbKnown(m, 2 if q & 2 else 3)
				if m < 0 or inR[m] == 0 or fresh[m] == 0 or G[m] >= hk:
					continue
				var v: int = (t if P[m] == pk else past) + (step if q < 4 else slant)
				if v < T[m]:
					T[m] = v
					_push(v, m)
		for p in layer.pools:
			if p.first < 0:
				p.first = 0
				p.full = p.fill * 16
		n = 0
		phase = 11

	## 6. write it down
	func _write() -> void:
		var l: Layer = layer
		var m0: int = region.size()
		var wetRun: bool = not W.is_empty()
		if n == 0 or l.cells.is_empty():
			n = 0
			l.s = s
			l.cells.resize(m0)
			l.G.resize(m0)
			l.H.resize(m0)
			l.H.fill(NONE)
			l.still.resize(m0)
			l.stream.resize(m0)
			l.pool.resize(m0)
			l.pool.fill(-1)
			l.arrive.resize(m0)
			l.fresh.resize(m0)
			l.old.resize(m0)
			l.old.fill(NONE)
		while n < m0:
			if left <= 0:
				return
			left -= 1
			var h: int = n
			var k: int = region[h]
			n += 1
			l.cells[h] = cell[k]
			l.at[cell[k]] = h
			l.G[h] = G[k]
			if not wetRun:
				continue
			var hk: int = H[k]
			l.H[h] = hk
			l.pool[h] = P[k]
			l.old[h] = old[k]
			l.fresh[h] = fresh[k]
			if hk != NONE:
				l.wet += 1
				l.top = maxi(l.top, hk)
				if KIND[k] == DUG and W[k] <= G[k] and hk - G[k] <= WorldStill.K_STREAM:
					l.stream[h] = 1
			if fresh[k] == 1:
				l.arrive[h] = mini(32000, T[k])
				l.still[h] = mini(2000, WorldStill.K_DELAY + (int(l.pools[P[k]].full) + 15) / 16)
			elif hk != old[k]:
				l.still[h] = WorldStill.K_DELAY + 60
		l.looks = looks
		l.pops = pops
		l.tries = tries
		ans.layers.append(l)
		phase = 12
