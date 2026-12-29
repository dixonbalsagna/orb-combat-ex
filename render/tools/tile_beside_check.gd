extends SceneTree
## A new tile takes the points it shares with the finished tiles beside it from them (RenderTileField._beside): each of its arrays must be the same, to the byte, as with every point worked out.
## On planets 7 and 4 (big, the new kind), at an arena, a building, the shore and elsewhere, the three finest sizes, with all four tiles beside it made: untouched; with a crater, a burn and
## a trench across the edge it shares with one of them that the tiles haven't been told of yet; once they have; and with that one made anew.
## Controls: points taken whatever has changed since, and a tile beside it a unit too high, must both show.
##   godot --headless --path . --script res://render/tools/tile_beside_check.gd

const SHARED: int = RenderTileField.TEX * RenderTileField.TEX - (2 * RenderTileField.CELLS - RenderTileField.TEX) * (2 * RenderTileField.CELLS - RenderTileField.TEX)   # the points four tiles beside it have

var S: SimState
var fd: RenderTileField
var fails: int = 0


func _ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	fails += 0 if c else 1


## Tile k made whole and stored; its arrays, and how many points it took from the tiles beside it.
func _bake(k: int, alone: bool) -> Array:
	RenderTileField.read_all = alone
	var had: int = fd.beside_nodes
	fd._start(k)
	while not fd._fill_job(RenderTileField.clock_us(), 1000000000):
		pass
	RenderTileField.read_all = false
	return [[fd._job_h.duplicate(), fd._job_t.duplicate(), fd._job_c.duplicate(), fd._job_g.duplicate(), fd._job_b.duplicate(), fd._job_any_wet], fd.beside_nodes - had]


## Until every mark is in the tiles.
func _settle() -> bool:
	for turn in range(600):
		fd.fill(100000)
		if turn > 2 and fd._marks_n == int(S.storeN) and fd._cuts.is_empty() and fd._rebake.is_empty() and fd._ready.is_empty() and fd._hide_all.is_empty() and fd._job_key < 0:
			return true
	return false


func _arr(d: Vector3) -> Array:
	return [d.x, d.y, d.z]


func _init() -> void:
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
		fd.begin(S)
		while not fd.boot(100000):
			pass
		var spots: Array = [S.fighters[0].x, S.buildings[0].x, float(SimConst.NC) * SimConst.COL * 0.3]
		for i in range(SimConst.NC):
			if absf(WorldTerrain.groundY(S, float(i) * SimConst.COL) - WorldWater.SEA_LEVEL) < 40.0:
				spots.append(float(i) * SimConst.COL)
				break
		var n_tiles: int = 0
		var fine: int = 0
		var bad: Dictionary = {"untouched": [], "not told yet": [], "told": [], "one made anew": []}
		var took: Dictionary = {"untouched": 0, "not told yet": 0, "told": 0, "one made anew": 0}
		var any_seen: int = 0
		var high_seen: int = 0
		var wet: int = 0
		var late: int = 0
		for x in spots:
			for L in [RenderTileField.LEVELS - 1, RenderTileField.LEVELS - 2, RenderTileField.LEVELS - 3]:
				SimField.pointAt(S, SimWrap.wrap(x))
				var k: int = RenderTileField.key_at(Vector3(SimField.ox, SimField.oy, SimField.oz).normalized(), L)
				var n: int = RenderTileField.level_n(L)
				var f: int = k & 7
				var i: int = clampi((k >> 6) & 511, 1, n - 2)
				var j: int = clampi((k >> 15) & 511, 1, n - 2)
				k = f | (L << 3) | (i << 6) | (j << 15)
				var right: int = f | (L << 3) | ((i + 1) << 6) | (j << 15)
				n_tiles += 1
				fine += 1 if L >= RenderLook.TILE_GROOVE_LEVEL else 0
				late += 0 if _settle() else 1
				for b in [right, f | (L << 3) | ((i - 1) << 6) | (j << 15), f | (L << 3) | (i << 6) | ((j + 1) << 15), f | (L << 3) | (i << 6) | ((j - 1) << 15)]:
					_bake(b, true)
				var one: Array = _pair("untouched", k, bad, took)
				wet += 1 if one[5] else 0
				var slot: int = int(fd._layer[right])
				var was: PackedFloat32Array = (fd._hs[slot] as PackedFloat32Array).duplicate()
				var high: PackedFloat32Array = was.duplicate()
				for q in range(high.size()):
					high[q] += 1.0
				fd._hs[slot] = high
				high_seen += 1 if _bake(k, false)[0] != one else 0
				fd._hs[slot] = was
				var r: float = minf(0.3 * RenderTileField.edge() / float(n), 240.0)
				var mid: Vector3 = RenderTileField.node_dir(f, n, i, j, RenderTileField.CELLS, RenderTileField.CELLS / 2)
				var end: Vector3 = RenderTileField.node_dir(f, n, i, j, RenderTileField.CELLS, RenderTileField.CELLS / 2 + 6)
				WorldStore.add(S, mid.x, mid.y, mid.z, r, r * 0.35, 0.2, 1.0, 0, 0, S.T, 0)
				WorldStore.addScorch(S, _arr(end), r * 0.5, 12.0, 1.0, S.T, 0)
				WorldStore.addTrench(S, _arr(mid), _arr(end), 24.0, 60.0, S.T, 0)
				var dug: Array = _pair("not told yet", k, bad, took)
				RenderTileField.beside_any = true
				any_seen += 1 if L >= RenderLook.TILE_GROOVE_LEVEL and _bake(k, false)[0] != dug else 0
				RenderTileField.beside_any = false
				_bake(k, true)
				late += 0 if _settle() else 1
				_pair("told", k, bad, took)
				_bake(right, true)
				_pair("one made anew", k, bad, took)
		var p: String = "planet %d, " % planet
		for row in bad:
			_ok((bad[row] as Array).is_empty(), "%s%s: %d tiles, every array the same to the byte (not: %s); points taken, a tile: %.0f of %d" % [p, row, n_tiles, bad[row], float(took[row]) / float(n_tiles), SHARED])
		_ok(int(took["untouched"]) == SHARED * n_tiles, "%suntouched, every shared point is taken" % p)
		_ok(int(took["not told yet"]) == 0, "%swith a mark the tiles haven't been told of, none is" % p)
		_ok(int(took["told"]) > 0 and int(took["one made anew"]) > int(took["told"]), "%sonce they have, those the marks left alone are; more with one made anew" % p)
		_ok(late == 0, "%severy mark got into the tiles (%d times not)" % [p, late])
		_ok(wet > 0, "%ssome of these tiles have water (%d)" % [p, wet])
		_ok(any_seen == fine and fine > 0, "%scontrol: points taken whatever has changed show (%d of %d tiles that hold a trench)" % [p, any_seen, fine])
		_ok(high_seen == n_tiles, "%scontrol: a tile beside it a unit too high shows (%d of %d)" % [p, high_seen, n_tiles])
		SimCore.dispose(S)
	print("(%.0f s)" % (float(Time.get_ticks_msec() - t_all) / 1000.0))
	print("TILE BESIDE: %d check(s) failed" % fails)   # the gate reads this line whole (tools/gate.mjs --verdict)
	quit(1 if fails > 0 else 0)


## Tile k with every point worked out, then with what the tiles beside it have.
func _pair(row: String, k: int, bad: Dictionary, took: Dictionary) -> Array:
	var own: Array = _bake(k, true)[0]
	var got: Array = _bake(k, false)
	took[row] += int(got[1])
	for a in range(own.size()):
		if own[a] != got[0][a]:
			(bad[row] as Array).append("%d: %s" % [k, ["heights", "water", "bytes", "grooves", "bare ground", "any water"][a]])
	return own
