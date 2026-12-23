class_name RenderSlideHeap
extends RefCounted
## The heap a stopped body lies against (docs/rendering/slide-heap.md; Game Design, docs/design/ground-that-breaks.md section 1.9): loose earth, right across the end of his trench and as wide as it.
## World leaves a round cone ahead of the stop (WorldCrater.slideHeap) and a fallen building's rubble is the same kind of record, so the ground drew both alike: concrete, round, with a soft edge.
## Here the body's is drawn as a ridge: World's own height and slope on the line he slid along, so his feet meet what the match has, and the same slope carried out to both sides, smaller towards its
## ends and drawn back round the trench's pointed end. Worked out from the store's records alone: the pieces of trench cut in the heap's own tick say which way he went and how wide it was. A look: nothing in the match reads it.
## Drawn only with the data's enabled (data/render/slide-heap.json) and the crater bands on; the page words slideheap and noslideheap turn it on and off for one run.

const PATH: String = "res://data/render/slide-heap.json"
const BACK: int = 24          # how many records before the heap's its trench is looked for in
const FROM_TILE: float = 0.01

static var on: bool = false
static var _data: Dictionary = {}
static var _key := Vector2i(-1, 0)
static var _list: Array = []

class Heap:
	var k: int                  # its record
	var at: Vector3             # its middle, a planet direction
	var fore: Vector3           # the way he slid, along the ground there, and across it
	var across: Vector3
	var r: float                # World's radius and height
	var h: float
	var crest: float = 0.0      # how far the ridge runs to each side before it rounds off
	var wide: float = 1.0       # the trench's half width, and how far back the ridge is there
	var bend: float = 0.0
	var ends: float = 1.0        # and its size there, in shares of the middle's
	var bowls: Array = []       # the later craters near it: [middle, radius]
	var far: float              # past this from its middle it's nothing


static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = d if d is Dictionary else {}
	return _data


static func active() -> bool:
	return on and RenderCraterBands.on


## The heaps stopped bodies left, of the store as it is now. World writes a building's at the building's own planet point (WorldStructures._heapRecord), number for number, and a body's where he stopped.
static func of(S: SimState, R: float) -> Array:
	var key := Vector2i(int(S.storeN), int(S.storeHash))
	if key == _key:
		return _list
	_key = key
	_list = []
	var st: PackedFloat64Array = S.store
	for k in range(key.x):
		if int(st[k * WorldStore.STRIDE]) == WorldStore.KIND_HEAP and not _building(S, st, k * WorldStore.STRIDE):
			_list.append(shape(st, k, R, key.x))
	return _list


static func _building(S: SimState, st: PackedFloat64Array, o: int) -> bool:
	var at: PackedFloat64Array = S.bDir
	var i: int = at.find(st[o + 1])
	while i >= 0 and (i % 3 != 0 or at[i + 1] != st[o + 2] or at[i + 2] != st[o + 3]):
		i = at.find(st[o + 1], i + 1)
	return i >= 0


## Record k of a store that holds n, as it's drawn. Round, as World has it, where no trench was cut with it.
static func shape(st: PackedFloat64Array, k: int, R: float, n: int) -> Heap:
	var o: int = k * WorldStore.STRIDE
	var b := Heap.new()
	b.k = k
	b.at = Vector3(st[o + 1], st[o + 2], st[o + 3]).normalized()
	b.r = float(st[o + 4])
	b.h = float(st[o + 5])
	b.fore = b.at.cross(Vector3.UP if absf(b.at.y) < 0.9 else Vector3.RIGHT).normalized()
	var half: float = 0.0
	for j in range(k - 1, maxi(-1, k - 1 - BACK), -1):
		var q: int = j * WorldStore.STRIDE
		if int(st[q]) != WorldStore.KIND_TRENCH or st[q + 9] != st[o + 8]:   # (cut in the same tick: the slope at the end of his own trench)
			continue
		var mid := Vector3(st[q + 1] + st[q + 4], st[q + 2] + st[q + 5], st[q + 3] + st[q + 6]).normalized()
		if (mid - b.at).length() * R > b.r + 5.0 * WorldTrench.BH:
			continue
		if half == 0.0:
			b.fore = (b.at - mid).slide(b.at).normalized()
		half = maxf(half, float(st[q + 8]))
	b.across = b.at.cross(b.fore)
	if half > 0.0:
		b.wide = half
		b.crest = half * float(data().get("reach", 1.0))
		b.bend = float(data().get("bend", 1.0)) * WorldTrench.BH
		b.ends = clampf(float(data().get("ends", 0.8)), 0.1, 1.0)
	b.far = b.crest + b.r + b.bend * (b.crest / b.wide) * (b.crest / b.wide)
	for j in range(k + 1, n):
		var q: int = j * WorldStore.STRIDE
		if int(st[q]) == WorldStore.KIND_CRATER or int(st[q]) == WorldStore.KIND_MERGE:
			var c := Vector3(st[q + 1], st[q + 2], st[q + 3])
			if (c - b.at).length() * R < b.far + WorldStore.HEAP_DUG * float(st[q + 4]):
				b.bowls.append([c, float(st[q + 4])])
	return b


## The heap's height at a planet direction, less what a later crater took of it (WorldStore._tallest's rule). round: World's own cone.
static func height(b: Heap, d: Vector3, R: float, round_: bool = false) -> float:
	var p: Vector3 = (d - b.at) * R
	if p.length_squared() >= b.far * b.far:
		return 0.0
	var u2: float
	var part: float = 1.0
	if round_ or b.crest <= 0.0:
		u2 = p.length_squared() / (b.r * b.r)
	else:
		var w: float = p.dot(b.across)
		var c: float = clampf(w, -b.crest, b.crest)
		var t: float = absf(c) / b.wide
		var f: float = p.dot(b.fore) + b.bend * t * t
		part = lerpf(1.0, b.ends, minf(t, 1.0))
		u2 = ((w - c) * (w - c) + f * f) / (b.r * b.r * part * part)
	if u2 >= 1.0:
		return 0.0
	var left: float = 1.0
	for e in b.bowls:
		var t: float = clampf(((d - (e[0] as Vector3)).length() * R / float(e[1]) - 1.0) / (WorldStore.HEAP_DUG - 1.0), 0.0, 1.0)
		left = minf(left, t * t * (3.0 - 2.0 * t))
	return b.h * part * (1.0 - u2) * (1.0 - u2) * left


## Does any of them reach this planet direction?
static func over(list: Array, d: Vector3, R: float) -> bool:
	for b in list:
		if (d - b.at).length_squared() * R * R < b.far * b.far:
			return true
	return false


## The heaps' height at a planet direction where the match's own is rub: the ridges' where they're higher. Below 0 where a body's heap gives it (loose earth), above where a building's does.
static func at(list: Array, d: Vector3, rub: float, R: float) -> float:
	var most: float = 0.0
	var own: float = 0.0
	for b in list:
		most = maxf(most, height(b, d, R))
		own = maxf(own, height(b, d, R, true))
	if most > rub:
		return -most
	return -rub if own > 0.0 and own > rub - FROM_TILE else rub   # (a lower one lies in a building's)
