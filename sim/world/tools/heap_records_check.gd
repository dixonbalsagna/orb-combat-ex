extends "res://sim/world/tools/check_base.gd"
## Rubble heaps as planet records (craters.json globe.heapRecords; docs/world/heaps-as-records.md). Ends on "HEAP RECORDS: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/heap_records_check.gd [-- --negative-control]
## Off: a felled house lays its heap on the strip, as before. On: it lays one record at its own planet point, which stays there when the course turns; no standing neighbour is lifted; overlapping heaps take the taller;
## a later crater removes what lies in its bowl; the surface reads as rubble; the switch is in a replay's data hash. The negative control leaves the switch off in the "on" rows: they must fail.

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _mk(on: bool) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	WorldCraters.setHeapRecords(on and not control)
	return S


## Standing houses with room about them, nearest the fighter first.
func _houses(S: SimState) -> Array:
	var f = S.fighters[0]
	var found: Array = []
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.alive and b.fmask != 0 and b.pop > 0.0 and b.w >= 200.0:
			found.append([absf(SimWrap.sdx(f.x, b.x)) + absf(b.z), i])
	found.sort_custom(func(p, q): return p[0] < q[0])
	var out: Array = []
	for p in found:
		out.append(p[1])
	return out


func _q(S: SimState, i: int) -> Array:
	return [S.bDir[3 * i], S.bDir[3 * i + 1], S.bDir[3 * i + 2]]


## The made ground over the field at a planet point as the game has it: the store's marks there, and the strip's at the column the line now puts the point in.
func _made(S: SimState, q: Array) -> float:
	SimField.strip(S, q[0], q[1], q[2])
	var col: int = int(floor(SimWrap.wrap(SimField.sx) / SimConst.COL)) % SimConst.NC
	return WorldStore.heightDelta(S, q[0], q[1], q[2]) + S.deform[col]


func _fell(S: SimState, i: int) -> void:
	WorldStructures.collapse(S, S.buildings[i], S.fighters[0], "topple", S.buildings[i].x, 0.0)


func _falls(S: SimState) -> Array:
	return S.out.fx.filter(func(e): return e.type == "building_fall")


func _sum(a: PackedFloat32Array) -> float:
	var s: float = 0.0
	for v in a:
		s += absf(v)
	return s


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")

	print("off: as before")
	var A := _mk(false)
	WorldCraters.setHeapRecords(false)
	var n0: int = A.storeN
	var fell: int = 0
	for j in _houses(A):   # (a standing building anywhere across the strip pins its columns: in a dense town many falls add nothing)
		if A.buildings[j].row <= 1.0:
			_fell(A, j)
			fell += 1
		if _sum(A.rubble) > 0.0 or fell >= 60:
			break
	ok(A.storeN == n0 and _sum(A.rubble) > 0.0 and _sum(A.deform) > 0.0, "felled houses lay their heaps on the strip, no record (strip rubble %.0f after %d falls)" % [_sum(A.rubble), fell])
	var offCues: Array = _falls(A)
	ok(offCues.size() > 0 and offCues.all(func(e): return e.rubbleR == 0.0), "off: the building_fall cue names no record radius (%d cues, rubbleR 0 on each)" % offCues.size())
	var h0: String = WorldContact.dataHash()

	print("on%s" % (": the negative control leaves it off" if control else ""))
	var S := _mk(true)
	var i: int = _houses(S)[0]
	var q: Array = _q(S, i)
	var near_: Array = []
	for j in range(S.buildings.size()):
		var o = S.buildings[j]
		if j != i and o.alive and o.fmask != 0 and absf(SimWrap.sdx(o.x, S.buildings[i].x)) < 900.0:
			near_.append([j, WorldStore.heightDelta(S, S.bDir[3 * j], S.bDir[3 * j + 1], S.bDir[3 * j + 2])])
	n0 = S.storeN
	var cues0: int = _falls(S).size()
	_fell(S, i)
	var rec: bool = S.storeN == n0 + 1 and int(S.store[n0 * WorldStore.STRIDE]) == WorldStore.KIND_HEAP
	ok(rec and _sum(S.rubble) == 0.0 and _sum(S.deform) == 0.0, "a felled house lays one heap record and nothing on the strip")
	var crest: float = _made(S, q)
	var radius: float = S.store[n0 * WorldStore.STRIDE + 4] if rec else 0.0
	var cue: Array = _falls(S).slice(cues0)
	ok(cue.size() == 1 and int(cue[0].b) == i and radius > 0.0 and cue[0].rubbleR == radius and cue[0].rubble > 0.0, "the building_fall cue names the record's radius and the crest (rubbleR %.3f, the record %.3f, crest %.0f)" % [cue[0].rubbleR if cue.size() == 1 else -1.0, radius, cue[0].rubble if cue.size() == 1 else -1.0])
	ok(crest > 30.0, "the heap stands where the house stood (%.0f high, %.0f radius, the house %.0f wide)" % [crest, radius, S.buildings[i].w])
	var lifted: int = 0
	for p in near_:
		if absf(WorldStore.heightDelta(S, S.bDir[3 * p[0]], S.bDir[3 * p[0] + 1], S.bDir[3 * p[0] + 2]) - p[1]) > 0.01:
			lifted += 1
	ok(near_.size() > 0 and lifted == 0, "no standing neighbour is lifted (%d of %d)" % [lifted, near_.size()])
	ok(WorldStore.rubbleAt(S, q[0], q[1], q[2]) >= WorldContact.K_RUBBLE_MIN, "the ground there reads as rubble (%.0f)" % WorldStore.rubbleAt(S, q[0], q[1], q[2]))
	var pivot: float = S.fighters[0].x
	SimSwing._applyTurn(S.frame, pivot, 30.0)
	SimSwing._poses(S, true)
	ok(absf(_made(S, q) - crest) < 0.01, "after the course turns 30 degrees the heap is where it was on the planet (%.0f, was %.0f)" % [_made(S, q), crest])

	# a house far to the side of the first line: its heap is sized on the ground, not by its width on the strip map
	var F := _mk(true)
	var far: int = -1
	var crowd: int = -1
	var side: Array = []   # every standing building well to the side (the far towns' people sleep, so _houses doesn't list them)
	for j in range(F.buildings.size()):
		var bj = F.buildings[j]
		if bj.alive and bj.fmask != 0 and cos(bj.z / SimField.R) < 0.8:
			side.append(j)
	for j in side:
		if F.buildings[j].w < 150.0:
			continue
		var near_n: int = 0
		for k in side:
			if k != j and Vector3(F.bDir[3 * k] - F.bDir[3 * j], F.bDir[3 * k + 1] - F.bDir[3 * j + 1], F.bDir[3 * k + 2] - F.bDir[3 * j + 2]).length() * SimField.R < 2000.0:
				near_n += 1
		if near_n > crowd:
			crowd = near_n
			far = j
	var fw: float = F.buildings[far].w
	var co: float = cos(F.buildings[far].z / SimField.R)
	var fn: int = F.storeN
	var fnear: Array = []
	for j in range(F.buildings.size()):
		var o = F.buildings[j]
		if j != far and o.alive and o.fmask != 0 and Vector3(F.bDir[3 * j] - F.bDir[3 * far], F.bDir[3 * j + 1] - F.bDir[3 * far + 1], F.bDir[3 * j + 2] - F.bDir[3 * far + 2]).length() * SimField.R < 2000.0:
			fnear.append([j, WorldStore.heightDelta(F, F.bDir[3 * j], F.bDir[3 * j + 1], F.bDir[3 * j + 2])])
	_fell(F, far)
	var frec: bool = F.storeN == fn + 1
	var fr_: float = F.store[fn * WorldStore.STRIDE + 4] if frec else 0.0
	var flift: int = 0
	for p in fnear:
		if absf(WorldStore.heightDelta(F, F.bDir[3 * p[0]], F.bDir[3 * p[0] + 1], F.bDir[3 * p[0] + 2]) - p[1]) > 0.01:
			flift += 1
	ok(co < 0.8 and fnear.size() > 0 and frec and fr_ > 0.0 and fr_ <= fw * co + 0.5 and flift == 0, "a house far to the side (cos %.2f, %.0f wide on the map): its heap's radius %.0f is within its true width %.0f, and no neighbour is lifted (%d of %d)" % [co, fw, fr_, fw * co, flift, fnear.size()])

	# two neighbours down: the taller, not the sum
	var T := _mk(true)
	var list: Array = _houses(T)
	var a: int = list[0]
	var b: int = -1
	var best: float = 1.0e30
	for j in list.slice(1):
		var d: float = Vector2(SimWrap.sdx(T.buildings[a].x, T.buildings[j].x), T.buildings[j].z - T.buildings[a].z).length()
		if d < best:
			best = d
			b = j
	_fell(T, a)
	_fell(T, b)
	var qa: Array = _q(T, a)
	var qb: Array = _q(T, b)
	var peak: float = 0.0
	for k in range(T.storeN):
		if int(T.store[k * WorldStore.STRIDE]) == WorldStore.KIND_HEAP:
			peak = maxf(peak, T.store[k * WorldStore.STRIDE + 5])
	var most: float = 0.0
	for k in range(41):
		var t: float = float(k) / 40.0
		var m: Array = WorldPlanet._unit([qa[0] * (1.0 - t) + qb[0] * t, qa[1] * (1.0 - t) + qb[1] * t, qa[2] * (1.0 - t) + qb[2] * t])
		most = maxf(most, WorldStore.heightDelta(T, m[0], m[1], m[2]))
	ok(b >= 0 and most > 30.0 and most <= peak + 0.01, "two neighbours down (%.0f apart): the ground between is no higher than the taller heap (%.0f of %.0f)" % [best, most, peak])

	# many heaps under craters: the store's short cut (the cull and the batch reads) gives the same bits
	var G := _mk(true)
	var town: Array = _houses(G).slice(0, 40)
	for j in town:
		_fell(G, j)
	for k in range(0, town.size(), 4):
		var qk: Array = _q(G, town[k])
		WorldStore.add(G, qk[0], qk[1], qk[2], 250.0, 60.0, 8.0, 1.0, 0, 0, 0.0, 0)
	var at := PackedFloat64Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in range(2000):
		var qk2: Array = _q(G, town[k % town.size()])
		var m2: Array = WorldPlanet._unit([qk2[0] + rng.randf_range(-600.0, 600.0) / SimField.R, qk2[1] + rng.randf_range(-600.0, 600.0) / SimField.R, qk2[2] + rng.randf_range(-600.0, 600.0) / SimField.R])
		at.append_array(PackedFloat64Array(m2))
	var batchA: PackedFloat64Array = WorldStore.marksLessCarriedBatch(G, at)
	var differ: int = 0
	var rubble: int = 0
	for k in range(at.size() / 3):
		var x: float = at[3 * k]
		var y: float = at[3 * k + 1]
		var z: float = at[3 * k + 2]
		var h: float = WorldStore.heightDelta(G, x, y, z)
		var r: float = WorldStore.rubbleAt(G, x, y, z)
		var one: float = WorldStore.marksLessCarried(G, x, y, z)
		WorldStore.noCull = true
		WorldStore.noNear = true
		if WorldStore.heightDelta(G, x, y, z) != h or WorldStore.rubbleAt(G, x, y, z) != r or WorldStore.marksLessCarried(G, x, y, z) != one or batchA[k] != one:
			differ += 1
		WorldStore.noCull = false
		WorldStore.noNear = false
		if r > 0.0:
			rubble += 1
	ok(G.storeN >= 30 and rubble > 100 and differ == 0, "with %d records (heaps under craters) the short lists and the batch read the same bits as the whole box (%d of %d points differ; %d on rubble)" % [G.storeN, differ, at.size() / 3, rubble])

	# a crater over a heap removes it
	var U := _mk(true)
	var c: int = _houses(U)[0]
	_fell(U, c)
	var qc: Array = _q(U, c)
	var had: float = WorldStore.rubbleAt(U, qc[0], qc[1], qc[2])
	WorldStore.add(U, qc[0], qc[1], qc[2], 600.0, 100.0, 0.0, 1.0, 0, 0, 0.0, 0)
	var left: float = WorldStore.rubbleAt(U, qc[0], qc[1], qc[2])
	ok(had > 30.0 and left == 0.0 and absf(WorldStore.heightDelta(U, qc[0], qc[1], qc[2]) + 100.0) < 0.5, "a later crater removes the heap in its bowl (%.0f before, %.0f after; the bowl's floor %.1f)" % [had, left, WorldStore.heightDelta(U, qc[0], qc[1], qc[2])])

	# the landmarks' kept skylines take heap records in their stride
	var M: Array = qc
	var kept: Array = WorldLandmarks.inView(U, M, 300.0)
	_fell(U, _houses(U)[0])
	kept = WorldLandmarks.inView(U, M, 300.0)
	WorldLandmarks.noCache = true
	var walked: Array = WorldLandmarks.inView(U, M, 300.0)
	WorldLandmarks.noCache = false
	ok(kept == walked, "the landmarks' kept skylines answer as a fresh walk does after a fall")

	WorldCraters.setHeapRecords(not control)
	var h1: String = WorldContact.dataHash()
	WorldCraters.setHeapRecords(false)
	ok(h1 != h0 and WorldContact.dataHash() == h0, "the switch on is in a replay's data hash, and off it is as before")
	print("HEAP RECORDS: %d check(s) failed%s" % [bad, " (negative control)" if control else ""])
	end_check()
