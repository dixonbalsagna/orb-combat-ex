extends SceneTree
## Scratch probe (Simulation, box-turn): the cost. The pose loop over every building (SimSwing._poses all) with and without footprints, and
## SimBox.meets / span on turned against square footprints, per call. Not for the repo.

func _init() -> void:
	WorldClimate.useGen(3)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"intro": false, "planet": 7, "touch": 3, "planetGen": 3})
	var sqList: Array = []
	for b in S.buildings:
		if absf(b.z) < 3000.0:
			sqList.append(b)
	var t9: int = Time.get_ticks_usec()
	var h9: int = 0
	for i in range(200000):
		var b = sqList[i % sqList.size()]
		if SimBox.meets(b, b.x + float(i % 97) * 3.0 - 150.0, b.z + float(i % 89) * 3.0 - 130.0, 40.0, 40.0):
			h9 += 1
	print("COST square, before the turn (%d in the band): meets %.3f us a call (%d hits)" % [sqList.size(), float(Time.get_ticks_usec() - t9) / 200000.0, h9])
	var a = S.fighters[0]
	SimSwing._applyTurn(S.frame, SimWrap.wrap(a.x + SimWrap.sdx(a.x, S.fighters[1].x) * 0.5), 30.0)
	var n: int = S.buildings.size()
	var reps: int = 40
	var j: PackedFloat64Array = S.bJ
	for round_ in range(3):
		S.bJ = j
		var t0: int = Time.get_ticks_usec()
		for r in range(reps):
			SimSwing._poses(S, true)
		var withF: float = float(Time.get_ticks_usec() - t0) / float(reps)
		S.bJ = PackedFloat64Array()   # no footprints: the loop as on main
		t0 = Time.get_ticks_usec()
		for r in range(reps):
			SimSwing._poses(S, true)
		var without: float = float(Time.get_ticks_usec() - t0) / float(reps)
		print("COST poses of all %d buildings: %.0f us with footprints, %.0f without (+%.0f%%)" % [n, withF, without, (withF / without - 1.0) * 100.0])
	S.bJ = j
	SimSwing._poses(S, true)
	var turned: Array = []
	var sq: Array = []
	for b in S.buildings:
		if absf(b.z) < 3000.0:
			if SimBox.square(b):
				sq.append(b)
			else:
				turned.append(b)
	var calls: int = 200000
	for kind in ["turned", "square"]:
		var list: Array = turned if kind == "turned" else sq
		if list.is_empty():
			print("COST no %s footprints in the band" % kind)
			continue
		var t1: int = Time.get_ticks_usec()
		var hits: int = 0
		for i in range(calls):
			var b = list[i % list.size()]
			if SimBox.meets(b, b.x + float(i % 97) * 3.0 - 150.0, b.z + float(i % 89) * 3.0 - 130.0, 40.0, 40.0):
				hits += 1
		var tm: float = float(Time.get_ticks_usec() - t1) / float(calls)
		t1 = Time.get_ticks_usec()
		for i in range(calls):
			var b = list[i % list.size()]
			SimBox.span(b, b.z + float(i % 89) * 3.0 - 130.0, 40.0, 40.0)
		var ts: float = float(Time.get_ticks_usec() - t1) / float(calls)
		print("COST %s (%d in the band): meets %.3f us a call, span %.3f us (%d hits)" % [kind, list.size(), tm, ts, hits])
	SimCore.dispose(S)
	quit(0)
