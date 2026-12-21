extends "res://sim/world/tools/check_base.gd"
# PROBE (scratch): one cold build of a planet at a size and generation: stage A (SimPlanetLoad), stage B (the match's world, newMatch piece by piece), memory, and the statics each stage wrote.
#   godot --headless --path . --script res://sim/world/tools/build_probe.gd -- size gen [census]

const Census = preload("res://sim/world/tools/statics_census.gd")


func _mb() -> float:
	return float(OS.get_static_memory_usage()) / 1048576.0


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var size: String = a[0] if a.size() > 0 else "medium"
	var gen: int = int(a[1]) if a.size() > 1 else 3
	var census: bool = a.has("census")
	var setup: Dictionary = {"planet": 7, "touch": 3, "planetGen": gen, "planetSize": size, "horde": false, "intro": false, "v2": [true, true], "assists": [[], []]}
	SimPlanetLoad.strict = false
	var m0: float = _mb()
	var s0: Dictionary = Census.snapshot() if census else {}
	var t0: int = Time.get_ticks_usec()
	var job: SimPlanetLoad.Job = SimPlanetLoad.beginFor(setup)
	var tb: int = Time.get_ticks_usec()
	job.finishNow()
	var tA: int = Time.get_ticks_usec()
	var m1: float = _mb()
	var s1: Dictionary = Census.snapshot() if census else {}
	Engine.set_meta("pwt", {})
	Engine.set_meta("pwlast", Time.get_ticks_usec())
	var S: SimState = SimCore.createSim()
	var j = SimCore.beginMatch(S, 11, {"p1": false, "p2": false}, setup)
	var pieces: int = 0
	var longest: int = 0
	var longestPhase: int = -1
	var phaseUs: Dictionary = {}
	var tB0: int = Time.get_ticks_usec()
	var worldPieces: Array = []   # [usec, stage] of the stepped planet world's pieces (WorldPlanetWorld.GenJob): the frame the host would spend on each
	while true:
		var ph: int = j.phase
		var stg: int = j.pgj.stage if j.pgj != null else -1
		var q0: int = Time.get_ticks_usec()
		var fin: bool = j.step()
		var dq: int = Time.get_ticks_usec() - q0
		pieces += 1
		phaseUs[ph] = int(phaseUs.get(ph, 0)) + dq
		if stg >= 0:
			worldPieces.append([dq, stg])
		if dq > longest:
			longest = dq
			longestPhase = ph
		if fin:
			break
	var tB: int = Time.get_ticks_usec()
	var m2: float = _mb()
	var s2: Dictionary = Census.snapshot() if census else {}
	print("BUILD size=%s gen=%d cols=%d" % [size, gen, WorldPlanetSize.colsOf(setup)])
	print("  stage A: begin %.0f ms, run %.0f ms (total %.0f ms), phase %s, units %d" % [float(tb - t0) / 1000.0, float(tA - tb) / 1000.0, float(tA - t0) / 1000.0, job.phase, job.total])
	print("  stage B: %.0f ms in %d pieces; longest piece %.0f ms (phase %d); by phase ms %s" % [float(tB - tB0) / 1000.0, pieces, float(longest) / 1000.0, longestPhase, str(phaseUs.keys().map(func(k): return "%d:%.0f" % [k, float(phaseUs[k]) / 1000.0]))])
	worldPieces.sort_custom(func(x, y): return x[0] > y[0])
	var top: Array = []
	for q in worldPieces.slice(0, 6):
		top.append("%.0f ms (stage %d)" % [float(q[0]) / 1000.0, q[1]])
	var byStage: Dictionary = {}
	for q in worldPieces:
		var e: Array = byStage.get(q[1], [0, 0])
		e[0] += q[0]
		e[1] += 1
		byStage[q[1]] = e
	var sparts: Array = []
	for st in byStage:
		sparts.append("stage %d: %.0f ms in %d" % [st, float(byStage[st][0]) / 1000.0, byStage[st][1]])
	print("  world stages: ", "; ".join(PackedStringArray(sparts)))
	var ms8: int = 0
	var ms50: int = 0
	for q in worldPieces:
		ms8 += 1 if q[0] > 14000 else 0
		ms50 += 1 if q[0] > 50000 else 0
	print("  world pieces: %d; over 14 ms %d, over 50 ms %d; longest six: %s" % [worldPieces.size(), ms8, ms50, ", ".join(PackedStringArray(top))])
	var pw: Dictionary = Engine.get_meta("pwt", {})
	var parts: Array = []
	for k in pw:
		parts.append("%s %.0f" % [k, float(pw[k]) / 1000.0])
	print("  stage B world piece ms: ", ", ".join(parts))
	print("  static memory MB: start %.0f, after A %.0f (+%.0f), after B %.0f (+%.0f); buildings %d, trees %d, fieldRecs %d" % [m0, m1, m1 - m0, m2, m2 - m1, S.buildings.size(), S.trees.size(), S.fieldRecs.size()])
	if census:
		var wa: Array = Census.diff(s0, s1)
		var wb: Array = Census.diff(s1, s2)
		print("  CENSUS statics: %d; written by stage A: %d; by stage B: %d" % [s0.size(), wa.size(), wb.size()])
		print("  WRITTEN BY A: ", ", ".join(PackedStringArray(wa)))
		print("  WRITTEN BY B (not already by A): ", ", ".join(PackedStringArray(wb)))
	SimCore.dispose(S)
	if census:
		var setup2: Dictionary = setup.duplicate()
		setup2["planet"] = 12
		var u0: int = Time.get_ticks_usec()
		var job2: SimPlanetLoad.Job = SimPlanetLoad.beginFor(setup2)
		job2.finishNow()
		var u1: int = Time.get_ticks_usec()
		var S2: SimState = SimCore.createSim()
		SimCore.newMatch(S2, 11, {"p1": false, "p2": false}, setup2)
		var u2: int = Time.get_ticks_usec()
		var s3: Dictionary = Census.snapshot()
		var w3: Array = Census.diff(s2, s3)
		print("  WARM BUILD of another seed (12): A %.0f ms, B %.0f ms; statics written: %d" % [float(u1 - u0) / 1000.0, float(u2 - u1) / 1000.0, w3.size()])
		print("  WRITTEN BY A WARM BUILD: ", ", ".join(PackedStringArray(w3)))
		SimCore.dispose(S2)
	end_check(0)
