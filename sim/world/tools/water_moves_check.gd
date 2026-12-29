extends "res://sim/world/tools/check_base.gd"
## The older holes whose water a newer one changed (WorldStore.waterMoves), for the picture, and recordWater without the dug holes' water (holes = false): three holes in a line at a shore, the newest joining
## the older two, then taken back and another laid in its place. Ends on "WATERMOVESCHECK: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/water_moves_check.gd

const SIZE: float = 10.0

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _x(i: int) -> float:
	return float(posmod(i, SimConst.NC)) * SimConst.COL


var planet_: int = 7   # the planet the rows stand on: the first with a shore that fits (_find)


## Planet 7, then the data's pool in turn, until one has a shore that fits; its match, with its column in at_.
var at_: int = -1
func _find() -> SimState:
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/world.json"))
	var tried: Array = [7]
	for p in (w.random.pool as Array):
		if not tried.has(int(p)):
			tried.append(int(p))
	for p in range(1, 41):   # the stage: every one of today's first forty planets after the pool
		if not tried.has(p):
			tried.append(p)
	for p in tried:
		planet_ = p
		WorldPlanet.forget()
		var S: SimState = _match()
		at_ = _shore(S)
		if at_ >= 0:
			print("      planet %d has a shore that fits, at column %d" % [p, at_])
			return S
		print("      planet %d: no sea's edge on the line with 200 columns of gentle land (4 to 200 high) behind it" % p)
		SimCore.dispose(S)
	planet_ = 7
	return _match()


func _match() -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 1, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": planet_, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	return S


## The number of the crater record a dig at strip x lays, or -1.
func _dig(S: SimState, x: float) -> int:
	var n0: int = int(S.storeN)
	WorldCrater.dig(S, x, SIZE, S.fighters[0], "impact")
	for k in range(int(S.storeN) - 1, n0 - 1, -1):
		if int(S.store[k * WorldStore.STRIDE]) == WorldStore.KIND_CRATER:
			return k
	return -1


func _level(S: SimState, at: Array) -> float:
	return WorldStore.waterLevelAt(S, at[0], at[1], at[2])


## A column of gentle dry coast whose next column east is the sea's, with dry ground well behind it; -1 when the planet has none.
func _shore(S: SimState) -> int:
	for i in range(SimConst.NC):
		if WorldWater.builtCol(S, i) < WorldWater.SHORE_WET or WorldWater.builtCol(S, posmod(i + 1, SimConst.NC)) >= WorldWater.SHORE_WET:
			continue
		var fair: bool = true
		for d in range(4, 200, 8):
			var g: float = WorldWater.builtCol(S, posmod(i - d, SimConst.NC))
			fair = fair and g >= 4.0 and g < 200.0
		if fair:
			return i
	return -1


func _init() -> void:
	WorldFill.setFlood(true)
	var S: SimState = _find()
	var at: int = at_
	ok(at >= 0, "the staging: a shore with gentle land behind it (column %d)" % at)
	if at < 0:
		print("WATERMOVESCHECK: %d check(s) failed" % bad)
		end_check(1)
		return
	var probe: SimState = _match()
	var pk: int = _dig(probe, _x(at - 100))
	var r: float = float(probe.store[pk * WorldStore.STRIDE + 4])
	SimCore.dispose(probe)
	var sea: float = _x(at + 1)
	var a: int = _dig(S, SimWrap.wrap(sea - 2.9 * r))
	var b: int = _dig(S, SimWrap.wrap(sea - 1.6 * r))
	var ca: Array = [S.store[a * WorldStore.STRIDE + 1], S.store[a * WorldStore.STRIDE + 2], S.store[a * WorldStore.STRIDE + 3]]
	var cb: Array = [S.store[b * WorldStore.STRIDE + 1], S.store[b * WorldStore.STRIDE + 2], S.store[b * WorldStore.STRIDE + 3]]
	var dry_a: bool = _level(S, ca) <= WorldStore.DRY * 0.5
	var dry_b: bool = _level(S, cb) <= WorldStore.DRY * 0.5
	var keep: PackedFloat64Array = S.store.duplicate()
	var keep_n: int = S.storeN
	var keep_h: int = S.storeHash
	var before: Array = WorldStore.waterMoves(S).duplicate()
	var c: int = _dig(S, SimWrap.wrap(sea - 0.3 * r))
	var lc: float = float(S.store[c * WorldStore.STRIDE + WorldStore.O_WATER])
	ok(dry_a and dry_b and lc > WorldStore.DRY * 0.5, "the staging: the two holes inland dug dry, the newest at the shore holds water (radius %.0f, its level %.0f)" % [r, lc])
	var list: Array = WorldStore.waterMoves(S)
	var grown: Array = list.duplicate()
	ok(grown.size() == before.size() + 2 and grown.slice(0, before.size()) == before and grown.has([c, a]) and grown.has([c, b]), "the newest joins the older two: one entry each, after what was there (%s, before %s)" % [str(grown), str(before)])
	WorldStore._ix.clear()
	ok(WorldStore.waterMoves(S) == grown, "built again from the records alone, the same list (%s)" % str(WorldStore.waterMoves(S)))
	var lb: float = _level(S, cb)
	var h: float = lb - 50.0
	S.T += 30.0
	var all: float = WorldField.recordWater(S, cb[0], cb[1], cb[2], h)
	var none: float = WorldField.recordWater(S, cb[0], cb[1], cb[2], h, null, false)
	S.T -= 30.0
	ok(all > 1.0 and none == 0.0, "in the older hole once risen: %.1f deep, and %.1f without the dug holes' water" % [all, none])
	list = WorldStore.waterMoves(S)
	# the newest taken back, and a dry hole far off laid in its place: the same count of records, another history
	S.store = keep.duplicate()
	S.storeN = keep_n
	S.storeHash = keep_h
	SimField.pointAt(S, _x(at - 800))
	WorldStore.add(S, SimField.ox, SimField.oy, SimField.oz, 40.0, 10.0, 0.2, 1.0, 0, 0, S.T, 0)
	var after: Array = WorldStore.waterMoves(S)
	ok(int(S.storeN) == c + 1 and after == before and not is_same(after, list), "taken back and another in its place: the two entries are gone, and it is another Array (%s)" % str(after))
	# what it costs, the three at the shore among 100 records and then 1,000; the first read after the index is dropped is what a rollback pays
	S.store = keep
	S.storeN = keep_n
	S.storeHash = keep_h
	_dig(S, SimWrap.wrap(sea - 0.3 * r))
	var i: int = 1
	for size in [100, 1000]:
		while int(S.storeN) < size:
			SimField.pointAt(S, _x(at - 800 - 6 * i))
			WorldStore.add(S, SimField.ox, SimField.oy, SimField.oz, 40.0, 10.0, 0.2, 1.0, 0, 0, S.T, 0)
			i += 1
		WorldStore._ix.clear()
		var t0: int = Time.get_ticks_usec()
		var listed: int = WorldStore.waterMoves(S).size()
		var built: int = Time.get_ticks_usec() - t0
		t0 = Time.get_ticks_usec()
		for n in range(1000):
			WorldStore.waterMoves(S)
		print("  note: %d records, %d listed: waterMoves %.2f microseconds a call; %d microseconds to build the index again, as a rollback does" % [int(S.storeN), listed, float(Time.get_ticks_usec() - t0) / 1000.0, built])
	# the list at its worst: one newer record changing 1,000 older ones (a long chain of pools draining to the sea), each noted twice
	var ent: Dictionary = {"moved": {}, "moves": [], "noted": {}}
	var t1: int = Time.get_ticks_usec()
	for k in range(1000):
		WorldStore._note(ent, null, k, 0.0, 1000)
		WorldStore._note(ent, null, k, 0.0, 1000)
	var noted: int = Time.get_ticks_usec() - t1
	ok(ent.moves.size() == 1000 and ent.moves[999] == [1000, 999], "one record changing 1,000 older ones: 1,000 entries, none twice")
	print("  note: those 2,000 notes took %d microseconds" % noted)
	SimCore.dispose(S)
	print("WATERMOVESCHECK: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)
