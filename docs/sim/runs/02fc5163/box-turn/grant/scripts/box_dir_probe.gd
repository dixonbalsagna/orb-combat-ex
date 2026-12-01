extends SceneTree
## Scratch probe (Simulation, box-turn grant): the director's turned branches run, and read the footprint as drawn. After a 30 degree turn, for
## buildings in the band near the fight: DirLaunch._wallAt's near edge and depth gap against SimBox's, _coneAt in the line as it stands against
## _wallAt, DirWalk._read finds a building whose edge is ahead, DirChase._sky and DirPhrase.placeClass answer. Not for the repo.

func _init() -> void:
	WorldClimate.useGen(3)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"intro": false, "planet": 7, "touch": 3, "planetGen": 3})
	var a = S.fighters[0]
	var o = S.fighters[1]
	SimSwing._applyTurn(S.frame, SimWrap.wrap(a.x + SimWrap.sdx(a.x, o.x) * 0.5), 30.0)
	SimSwing._poses(S, true)
	var n: int = 0
	var badWall: int = 0
	var badCone: int = 0
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if absf(b.z) > 3000.0 or SimBox.square(b) or not b.alive:
			continue
		n += 1
		for s in [-1.0, 1.0]:
			var w: PackedFloat64Array = DirLaunch._wallAt(o, b, s, 0.0)
			var want: float = SimWrap.sdx(o.x, SimBox.edge(b, float(o.z), s)) * s
			var offWant: float = maxf(0.0, absf(float(b.z) - float(o.z)) - SimBox.halfZ(b))
			if w[0] != want or w[1] != offWant:
				badWall += 1
			var c: PackedFloat64Array = DirLaunch._coneAt(S, o, bi, s, 0.0, S.frame)
			if absf(c[0] - w[0]) > 1.0e-6 or absf(c[1] - w[1]) > 1.0e-6:
				badCone += 1
	print("PROBE %d turned buildings: _wallAt off SimBox %d; _coneAt in the line as it stands off _wallAt %d" % [n, badWall, badCone])
	for side in [-1.0, 1.0]:
		var bi: int = DirWalk._read(S, o.x, float(o.z), side)
		var e: String = "none"
		if bi >= 0:
			var b = S.buildings[bi]
			e = "b %d (square %s): its near edge %.1f ahead" % [bi, str(SimBox.square(b)), SimWrap.sdx(o.x, SimBox.edge(b, float(o.z), side)) * side]
		print("PROBE walk read, side %.0f: %s" % [side, e])
	print("PROBE chase sky: %s; phrase place: %s" % [str(DirChase._sky(S, o)), DirPhrase.placeClass(S, a, o)])
	SimCore.dispose(S)
	quit(0)
