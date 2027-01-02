extends SceneTree
## The glaciers over the cold rivers' sources (WorldGlacier; rivers.json major.ice), read on the field as the game reads it. A glacier lies on the head, reaches down to the water with nothing between, is
## whole up its tongue, keeps off every place, raises no ground, and is gone with the switch off. Controls spoil a glacier and must fail.
##   godot --headless --path . --script res://sim/world/tools/glacier_check.gd

const BH: float = 75.0
const PLANETS: Array = [7, 4, 5, 9, 1, 2, 3, 6]

var bad: int = 0


func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c:
		bad += 1


static func _pt(p: PackedFloat64Array, i: int) -> Array:
	return [p[3 * i], p[3 * i + 1], p[3 * i + 2]]


static func _fine(P, q: Array) -> int:
	return WorldField.fine(P, q[0], q[1], q[2])


static func _isIce(P, q: Array) -> bool:
	return _fine(P, q) == WorldClimate.F_ICE_SHEET


## q moved `d` units across the way from a to b.
static func _aside(P, a: Array, b: Array, q: Array, d: float) -> Array:
	var v: Array = WorldGlacier._tangent(q, [b[0] - a[0], b[1] - a[1], b[2] - a[2]])
	var s: Array = [q[1] * v[2] - q[2] * v[1], q[2] * v[0] - q[0] * v[2], q[0] * v[1] - q[1] * v[0]]
	return WorldGlacier._unit([q[0] + s[0] * d / P.R, q[1] + s[1] * d / P.R, q[2] + s[2] * d / P.R])


## The faults of one glacier on one river, as the field reads now: [no ice at the head, breaks between the head and the water, breaks up the tongue, the tongue's length in bh].
static func _faults(P, r: Dictionary, G: Dictionary) -> Array:
	var head: Array = [r.xyz[0], r.xyz[1], r.xyz[2]]   # the water's start: the snout
	var noHead: int = 0 if _isIce(P, head) and _isIce(P, _pt(r.ice, 0)) else 1
	var foot: int = 0
	var along: float = 0.0
	var want: float = float(WorldRivers.data().major.ice.foot) * BH - 1.0
	var k: int = 1
	while k < r.level.size() and along < want:
		var a: Array = [r.xyz[3 * k - 3], r.xyz[3 * k - 2], r.xyz[3 * k - 1]]
		var b: Array = [r.xyz[3 * k], r.xyz[3 * k + 1], r.xyz[3 * k + 2]]
		for f in [0.5, 1.0]:
			var q: Array = WorldGlacier._unit([a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f])
			if not _isIce(P, q):
				foot += 1
			for side in ([-1.0, 1.0] if f == 0.5 else []):   # the ground beside the water where it comes out, too (the foot tapers to the water's edge at its tip)
				if not _isIce(P, _aside(P, a, b, q, side * (0.5 * float(r.w[k]) + 37.0))):
					foot += 1
		along += WorldGlacier._chord(a, b, P.R)
		k += 1
	var p: PackedFloat64Array = G.p
	var n: int = G.w.size()
	var first: int = 0
	for i in range(n):
		if WorldGlacier._chord(_pt(p, i), head, P.R) < 1.0:
			first = i
	var breaks: int = 0
	var length: float = 0.0
	for i2 in range(first, n - 1):
		var a2: Array = _pt(p, i2)
		var b2: Array = _pt(p, i2 + 1)
		length += WorldGlacier._chord(a2, b2, P.R)
		for f2 in [0.25, 0.5, 0.75, 1.0]:
			if not _isIce(P, WorldGlacier._unit([a2[0] + (b2[0] - a2[0]) * f2, a2[1] + (b2[1] - a2[1]) * f2, a2[2] + (b2[2] - a2[2]) * f2])):
				breaks += 1
	return [noHead, foot, breaks, length / BH]


func _init() -> void:
	WorldClimate.useGen(3)
	WorldRivers.setOn(true)
	ok(WorldRivers.dataErrors().is_empty(), "rivers.json is clean (%s)" % [WorldRivers.dataErrors()])
	ok(not bool(WorldRivers.data().enabled), "the rivers ship off")
	var count: int = 0
	var noHead: int = 0
	var foot: int = 0
	var breaks: int = 0
	var lengths: Array = []
	var inPlace: int = 0
	var raised: int = 0
	var offIce: int = 0
	var blockBad: int = 0
	var lakeIce: int = 0
	var lakes: int = 0
	var firstBad: int = 0
	var kept = null   # one planet, river and glacier for the controls
	for seed_ in PLANETS:
		var P = WorldPlanet.make(seed_)
		var list: Array = WorldRivers.majorsOf(P)
		var F = WorldField.of(P)
		F.ice = null
		var first: float = WorldField.height(P, 1.0, 0.0, 0.0)   # this read lays them
		var firstFine: int = F.ofine
		if first != WorldField.height(P, 1.0, 0.0, 0.0) or firstFine != F.ofine:
			firstBad += 1
		var ice: Array = F.ice if F.ice != null else []
		var g: int = 0
		for r in list:
			if not r.cold:
				lakes += 1
				WorldRivers.K_MAJ_ICE = false
				var bare: bool = _isIce(P, [r.xyz[0], r.xyz[1], r.xyz[2]])
				WorldRivers.K_MAJ_ICE = true
				if _isIce(P, [r.xyz[0], r.xyz[1], r.xyz[2]]) and not bare:
					lakeIce += 1
				continue
			var G: Dictionary = ice[g]
			g += 1
			count += 1
			var f: Array = _faults(P, r, G)
			noHead += f[0]
			foot += f[1]
			breaks += f[2]
			lengths.append(f[3])
			if kept == null and f[3] > 10.0:
				kept = [P, r, G]
			# no new height, and nothing with the switch off
			for i in range(G.w.size()):
				var q: Array = _pt(G.p, i)
				var hOn: float = WorldField.height(P, q[0], q[1], q[2])
				WorldRivers.K_MAJ_ICE = false
				var hOff: float = WorldField.height(P, q[0], q[1], q[2])
				var offFine: int = _fine(P, q)
				WorldRivers.K_MAJ_ICE = true
				if hOn != hOff:
					raised += 1
				if offFine == WorldClimate.F_ICE_SHEET and absf(q[1]) < 0.7:
					offIce += 1
			# a renderer's block reads the same ice at a node
			var q0: Array = [r.xyz[0], r.xyz[1], r.xyz[2]]
			WorldField._locate(q0[0], q0[1], q0[2], F.N)
			var face: int = WorldField._lf
			var i0: int = clampi(int(WorldField._la) - 4, 0, F.N - 9)
			var j0: int = clampi(int(WorldField._lb) - 4, 0, F.N - 9)
			var blk: Dictionary = WorldField.block(F, face, i0, j0, 8)
			for j in range(9):
				for i2 in range(9):
					var d: Array = WorldField.dirOf(face, i0 + i2, j0 + j, F.N)
					var want: bool = WorldGlacier.at(P, F.ice, d[0], d[1], d[2])
					if want and int(blk.f[j * 9 + i2]) != WorldClimate.F_ICE_SHEET:
						blockBad += 1
		for pi in range(P.px.size()):
			var c: Array = [P.px[pi], P.py[pi], P.pz[pi]]
			var probes: Array = [c]
			var v: Array = WorldGlacier._tangent(c, [0.3, 0.5, 0.8])
			for turn in range(4):
				var w: Array = WorldGlacier._turn(c, WorldGlacier._turn(c, WorldGlacier._turn(c, v, 2 if turn > 0 else 0), 1 if turn > 1 else 0), 2 if turn > 2 else 0)
				probes.append(WorldGlacier._unit([c[0] + w[0] * P.rad[pi] / P.R, c[1] + w[1] * P.rad[pi] / P.R, c[2] + w[2] * P.rad[pi] / P.R]))
			for q2 in probes:
				if WorldGlacier.at(P, ice, q2[0], q2[1], q2[2]):
					inPlace += 1
		var again: Array = WorldGlacier.lay(P, list)
		ok(again.size() == ice.size() and (ice.is_empty() or again[0].p == ice[0].p), "planet %d: laid twice alike (%d glacier(s))" % [seed_, ice.size()])
	lengths.sort()
	var long10: int = 0
	for l in lengths:
		if l >= 10.0:
			long10 += 1
	print("  note: %d glaciers over %d planets; tongues %.0f to %.0f bh, %.0f in the middle; %d of 10 bh or more" % [count, PLANETS.size(), lengths[0], lengths[lengths.size() - 1], lengths[lengths.size() / 2], long10])
	ok(count > 0 and noHead == 0, "every cold source is under ice (%d are not)" % noHead)
	ok(foot == 0, "the ice reaches down to the water and lies either side of it (%d points bare)" % foot)
	ok(breaks == 0, "the tongue is whole (%d breaks)" % breaks)
	ok(2 * long10 >= count, "half of them or more have a tongue of 10 bh or more (%d of %d)" % [long10, count])
	ok(inPlace == 0, "none lies on a town, a city or a volcano (%d points do)" % inPlace)
	ok(raised == 0, "the ground stands where it stood (%d points moved)" % raised)
	ok(offIce == 0, "switched off, no ice is left in warm latitudes (%d points)" % offIce)
	ok(blockBad == 0, "a renderer's block reads the same ice (%d nodes do not)" % blockBad)
	ok(firstBad == 0, "the read that lays them answers as the next one does (%d planets do not)" % firstBad)
	ok(lakeIce == 0, "no ice on a lake's source (%d of %d lake-sourced rivers on these planets)" % [lakeIce, lakes])
	_controls(kept)
	print("GLACIER: %d check(s) failed" % bad)
	quit(1 if bad > 0 else 0)


func _controls(kept) -> void:
	if kept == null:
		ok(false, "control: no long glacier to spoil")
		return
	var P = kept[0]
	var r: Dictionary = kept[1]
	var G: Dictionary = kept[2]
	var F = WorldField.of(P)   # asked again: the field the reads use now
	WorldField.fine(P, 1.0, 0.0, 0.0)
	var was = F.ice
	F.ice = []
	var none: Array = _faults(P, r, G)
	ok(none[0] == 1, "control: no glacier fails 'every cold source is under ice'")
	var head: Array = [r.xyz[0], r.xyz[1], r.xyz[2]]
	var first: int = 0
	for i in range(G.w.size()):
		if WorldGlacier._chord(_pt(G.p, i), head, P.R) < 1.0:
			first = i
	var cut: Dictionary = G.duplicate()
	cut.p = G.p.slice(3 * (first + 3))   # the foot, the head and the first two steps taken away
	cut.w = G.w.slice(first + 3)
	for k in range(cut.w.size()):
		cut.w[k] = 40.0
	F.ice = [cut]
	var bare: Array = _faults(P, r, G)
	ok(bare[1] > 0, "control: a glacier that stops short of the water fails 'reaches down to the water' (%d)" % bare[1])
	ok(bare[2] > 0, "control: a thin one with its foot gone fails 'the tongue is whole' (%d)" % bare[2])
	F.ice = was
