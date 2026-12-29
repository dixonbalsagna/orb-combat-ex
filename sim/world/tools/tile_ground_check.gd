extends SceneTree
## A tile made with its own ground handed to the store's flatten (WorldStore.givenG) is the same, byte for byte, as one made reading it again. Whole tiles, the finest and two levels coarser,
## on planets 7 and 4 (big, changed): at an arena, in towns, at the sea and elsewhere; untouched, then with 10 and 30 craters a place; holes filling with water; deeper holes.
## Controls: a wrong ground and a missing record must show.
##   godot --headless --path . --script res://sim/world/tools/tile_ground_check.gd

var S: SimState
var fd
var fails: int = 0


func _ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	fails += 0 if c else 1


func _make(k: Array, given: bool) -> Array:
	WorldStore.noGiven = not given
	RenderTileField.all_water = not given
	fd._start(k[0])
	while fd._fill_job(fd.clock_us(), 1000000000) == false:
		pass
	WorldStore.noGiven = false
	RenderTileField.all_water = false
	var out: Array = []
	for p in fd.get_property_list():
		var n: String = p.name
		if n.begins_with("_job_") and typeof(fd.get(n)) >= TYPE_PACKED_BYTE_ARRAY:
			out.append(n)
			out.append(fd.get(n).duplicate())
	return out


func _field_ready() -> void:
	fd.begin(S)
	while not fd.boot(100000):
		pass


func _key(dir: Vector3, L: int) -> Array:
	return [RenderTileField.key_at(dir, L)]


func _match_read(at: Array) -> Array:   # what the match reads at these points
	var out: Array = []
	for x in at:
		for off in [-60.0, 0.0, 45.0]:
			SimField.pointAt(S, SimWrap.wrap(x + off))
			out.append(WorldStore.partsX(S, SimField.ox, SimField.oy, SimField.oz, -1))
	return out


## Every level draws the sea's floor where the match has it: tiles over deep water, their nodes against the match's own ground. Levels 1 and 2 read a lattice node as it
## stands, without the deep seas, so their floor stood up to some hundreds of units over the finer levels'.
func _sea_floor(planet: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + planet
	var seed_: int = int(S.frame.seed)
	var gen: int = int(S.frame.gen)
	for L in [0, 1, 2, 3]:
		var keys: Array = []
		for t in range(4000):
			if keys.size() >= 4:
				break
			var dir: Vector3 = Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			if SimField.heightOf(seed_, gen, 1, dir.x, dir.y, dir.z) < -450.0:
				var k: int = RenderTileField.key_at(dir, L)
				if not keys.has(k):
					keys.append(k)
		var nodes: int = 0
		var bad: int = 0
		var worst: float = 0.0
		for k in keys:
			var n: int = RenderTileField.level_n(L)
			var f: int = int(k) & 7
			var i: int = (int(k) >> 6) & 511
			var j: int = (int(k) >> 15) & 511
			fd._start(int(k))
			for a in range(0, RenderTileField.CELLS + 1, 5):
				for b in range(0, RenderTileField.CELLS + 1, 5):
					var d: Vector3 = RenderTileField.node_dir(f, n, i, j, a, b)
					var want: float = WorldField.applyRecords(S, d.x, d.y, d.z, SimField.heightOf(seed_, gen, 1, d.x, d.y, d.z))
					if want > -450.0 or fd._job_band:
						continue
					var off: float = absf(float(fd._field_node(f, n, i, j, a, b)[0]) - want)
					nodes += 1
					bad += 1 if off > 4.0 else 0
					worst = maxf(worst, off)
			fd._job_key = -1
		_ok(nodes > 0 and bad == 0, "planet %d, level %d: the drawn floor of the deep sea is the match's: %d of %d nodes off (worst %.0f units)" % [planet, L, bad, nodes, worst])


func _init() -> void:
	RenderTileField.read_all = true   # no tile takes points from another here: one made 500 too high would hand them on
	var t_all: int = Time.get_ticks_msec()
	for planet in [7, 4]:
		WorldFill.setFlood(true)
		WorldDeep.setOn(true)
		WorldRanges.setOn(true)
		WorldCraters.setCutOnly(true)
		WorldCraters.setFlattenHeld(true)
		S = SimCore.createSim()
		SimCore.newMatch(S, 1, {"p1": true, "p2": true}, {"horde": false, "planet": planet, "touch": 1, "planetGen": 3, "planetSize": "big", "intro": false})
		fd = RenderTileField.new()
		_field_ready()
		var span: float = float(SimConst.NC) * SimConst.COL
		_sea_floor(planet)
		var spots: Array = [S.fighters[0].x, S.buildings[0].x, S.buildings[S.buildings.size() / 2].x, span * 0.3]
		for i in range(SimConst.NC):
			if absf(WorldTerrain.groundY(S, float(i) * SimConst.COL) - WorldWater.SEA_LEVEL) < 40.0:
				spots.append(float(i) * SimConst.COL)
				break
		var keys: Array = []
		for x0 in spots:
			for off in [0.0, 500.0]:
				SimField.pointAt(S, SimWrap.wrap(x0 + off))
				var dir: Vector3 = Vector3(SimField.ox, SimField.oy, SimField.oz).normalized()
				for L in [RenderTileField.LEVELS - 1, RenderTileField.LEVELS - 2, RenderTileField.LEVELS - 3]:
					var k: Array = _key(dir, L)
					if not keys.has(k):
						keys.append(k)
		var lakes: int = 0
		var wet_lakes: int = 0
		for rec in S.fieldRecs:   # lakes' own tiles: with a lake the water is still asked
			if str(rec.k) == "lake" and lakes < 4:
				lakes += 1
				var lk: Array = _key(Vector3(rec.c[0], rec.c[1], rec.c[2]).normalized(), RenderTileField.LEVELS - 1)
				if not keys.has(lk):
					keys.append(lk)
				_make(lk, true)
				for v in fd._job_t:
					if v > 0.0:
						wet_lakes += 1
						break
		_ok(wet_lakes > 0, "planet %d: control: a lake's tile still has its water (%d of %d)" % [planet, wet_lakes, lakes])
		var rng := RandomNumberGenerator.new()
		rng.seed = planet
		var dry: int = 0
		for t in range(5000):   # and some with records but no lake or river, where the asking is left out
			var dk: Array = _key(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), RenderTileField.LEVELS - 1 - t % 3)
			if dry < 20 and fd._recs_reach(dk[0]) == [true, false] and not keys.has(dk):
				keys.append(dk)
				dry += 1
		_ok(dry > 0, "planet %d: tiles where the water is left out are among them (%d)" % [planet, dry])
		var before: Array = []
		for state in [0, 10, 30]:
			WorldCraters.deepOverride = 1 if state == 30 else -1   # the last twenty of each place with deeper holes on
			if state > 0:
				for x0 in spots:
					for c in range(state - (10 if state == 30 else 0)):
						WorldCrater.dig(S, SimWrap.wrap(x0 + float(c % 10 - 5) * 160.0), 30.0, S.fighters[0], "impact", 0.0, 1.0, false)
				for turn in range(400):
					fd.fill(100000)
			var name: String = "planet %d, %d craters a place" % [planet, state]
			var differ: Array = []
			var wrong: int = 0
			var changed: int = 0
			var now: Array = []
			var read_before: Array = _match_read(spots)
			var left: int = 0
			for n in range(keys.size()):
				var slow: Array = _make(keys[n], false)
				var fast: Array = _make(keys[n], true)
				left += 0 if is_nan(WorldStore.givenG) else 1
				left += 0 if _match_read(spots) == read_before else 1
				now.append(fast)
				for i in range(0, slow.size(), 2):
					if slow[i + 1] != fast[i + 1] and not differ.has(slow[i]):
						differ.append(slow[i])
				WorldStore.givenOff = 500.0
				wrong += 1 if _make(keys[n], true) != fast else 0
				WorldStore.givenOff = 0.0
				changed += 1 if not before.is_empty() and before[n] != fast else 0
			_ok(differ.is_empty() and not now[0].is_empty(), "%s: %d tiles, %d arrays each, the same bytes both ways %s" % [name, keys.size(), now[0].size() / 2, differ])
			_ok(left == 0, "%s: after a tile the handed ground is cleared and the match reads what it read before (%d times not)" % [name, left])
			if state > 0:
				_ok(changed > 0, "%s: the craters reach the tiles (%d of %d changed)" % [name, changed, keys.size()])
				_ok(wrong > 0, "%s: control: a ground 500 wrong shows (%d of %d)" % [name, wrong, keys.size()])
				var had: int = S.storeN
				var seen: int = 0
				for drop in range(1, 21):
					S.storeN = had - drop
					for n in range(keys.size()):
						seen += 1 if _make(keys[n], true) != now[n] else 0
					S.storeN = had
					if seen > 0:
						break
				_ok(seen > 0, "%s: control: a missing record shows" % name)
			before = now
		WorldCraters.deepOverride = -1
		var wet: int = 0
		for x0 in spots:
			for c in range(10):
				SimField.pointAt(S, SimWrap.wrap(x0 + float(c % 10 - 5) * 160.0))
				wet += 1 if WorldStore.waterLevelAt(S, SimField.ox, SimField.oy, SimField.oz) > WorldStore.DRY * 0.5 else 0
		_ok(wet > 0, "planet %d: some of the holes hold water (%d crater middles)" % [planet, wet])
		SimCore.dispose(S)
	print("TILE GROUND: %d check(s) failed, %.0f s" % [fails, float(Time.get_ticks_msec() - t_all) / 1000.0])
	quit(1 if fails > 0 else 0)


