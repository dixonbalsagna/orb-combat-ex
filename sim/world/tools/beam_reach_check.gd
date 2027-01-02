extends "res://sim/director/tools/beam_push_check.gd"
## beam_reach (stages.json beamReach): Combat's real beams down the same streets with the limit off and on. No house falls past the reach; within it at least 9 in 10
## of today's. A house the thrown enemy strikes is not the beam's and is not counted.
## Run: godot --headless --path . --script res://sim/world/tools/beam_reach_check.gd     Needs Combat's beam-push-5 and beam-counts.


const BODY_BH: float = 12.0   # a house this near the thrown body as it falls is the body's own (landing, slide), which the beam's limit does not bind


## The houses that fell with no body's blow, each as [bh from the firer, bh from where the enemy hung, bh from his body as it fell] to its nearest face; the enemy offBh off. The pour is _street's (beam_push_check.gd).
func _fallen(x: float, st: int, tier: int, offBh: float = 5.0) -> Array:
	DirHorde.setPushForce(1)
	var S := _stage([[5.0, 0.0, 1]], {"juggle": true, "bodyHit": true})
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	A.tier = tier
	A.ki = 100.0
	M.hd.worth = 1.0
	M.x = SimWrap.wrap(x + offBh * BH)
	M.y = SimFighter.floorFor(S, M, M.x, M.z)
	A.x = x
	A.y = M.y
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	WorldCraters.parsed()["bodyDepth"] = {"enabled": true}   # a thrown body's own blows are not the beam's subject: they reach what they pass near
	var stood: Array = S.buildings.filter(func(b): return b.alive)
	var x0: float = A.x
	var z0: float = float(A.z) if S.depthOn else 0.0
	var mx: float = M.x
	DirBeamMove._s(A, DirBeamMove.M_FIRED, st)
	DirBeamSpace.fire(S, A, st)
	var beam = S.beams[S.beams.size() - 1]
	var ux: float = SimWrap.sdx(beam.ox, M.x)
	var uy: float = M.y + DirBeamSpace.CHEST - beam.oy
	var n: float = SimDetMath.hypot(ux, uy)
	beam.ux = ux / n
	beam.uy = uy / n
	beam.aimX = beam.ux
	beam.aimY = beam.uy
	beam.len = beam.reachS
	if beam.segOn:
		SimBeamSeg.start(S, beam, beam.ux, beam.uy, false)
	var hit := {}
	var went: bool = false
	var up: Array = stood.filter(func(b): return absf(SimWrap.sdx(x0, b.x)) < 250.0 * BH)
	var splash: Dictionary = {}   # house -> true: a neighbour of a house the body hit (fighter.splashed, brunt.gd)
	var beside: Dictionary = {}   # house -> how far the enemy's body was, in bh, on the tick it came down
	for t in range(360):
		if not went:
			A.power = 0.0 if st < 3 or tier > 1 else 100.0
			A.ki = 100.0
			M.hd.phase = 5
			M.hd.t = S.tick + 1000
		var i := SimIntent.new()
		i.mode = 0
		SimCore.step(S, [i, null, null, null, null])
		went = went or DirHorde.broken(M) or M.out or M.hd.phase == 6
		for e in S.out.fx:
			if e.type == "building_hit" and int(e.actor) >= 0 and S.fighters[int(e.actor)] == M:
				hit[int(e.b)] = true
		S.out.fx.clear()
		S.out.feed.clear()
		for bi in M.splashed:
			splash[int(bi)] = true
		for u in range(up.size() - 1, -1, -1):
			var h = up[u]
			if not h.alive:
				beside[int(h.idx)] = SimDetMath.hypot(maxf(0.0, absf(SimWrap.sdx(M.x, h.x)) - SimBox.halfX(h)), maxf(0.0, absf(h.z - (float(M.z) if S.depthOn else 0.0)) - SimBox.halfZ(h))) / BH
				up.remove_at(u)
	var out: Array = []
	for b in stood:
		if not b.alive and not hit.has(int(b.idx)):
			out.append([SimDetMath.hypot(maxf(0.0, absf(SimWrap.sdx(x0, b.x)) - SimBox.halfX(b)), maxf(0.0, absf(b.z - z0) - SimBox.halfZ(b))) / BH, SimDetMath.hypot(maxf(0.0, absf(SimWrap.sdx(mx, b.x)) - SimBox.halfX(b)), maxf(0.0, absf(b.z - z0) - SimBox.halfZ(b))) / BH, (-1.0 if splash.has(int(b.idx)) else float(beside.get(int(b.idx), INF)))])
	SimCore.dispose(S)
	return out


## body_depth: a thrown body's blow beside a house takes it; the same blow 30 bh in front of it takes it with the switch off and not with it on.
func _body() -> void:
	var P: Dictionary = WorldCraters.parsed()
	var was: Dictionary = (P.get("bodyDepth", {"enabled": false}) as Dictionary).duplicate()
	var stood: Array = []
	for on in [false, true]:
		for back in [0.0, 30.0]:
			P["bodyDepth"] = {"enabled": on}
			var S := _stage([])
			var picks: Array = S.buildings.filter(func(b): return b.alive and b.kind == "house" and b.landmark == 0 and absf(b.z) < 100.0 * BH)
			var h = picks[0]
			WorldStructures.bodyArea(S, h.x, WorldStructures.baseY(S, h) + 5.0, 6.0 * BH, 1.0e9, S.fighters[0], 0.0, h.z + back * BH)
			stood.append(h.alive)
			SimCore.dispose(S)
	P["bodyDepth"] = was
	ok(not stood[0] and not stood[2], "a body's blow beside a house takes it, body_depth off and on")
	ok(not stood[1], "control: with body_depth off it also takes a house 30 bh behind it")
	ok(stood[3], "with body_depth on the house 30 bh behind it stands")


## The parent's start-up sets the switches, calls its row lists and ends; only this file's rows run.
func _rows() -> void:
	pass


func _slope() -> void:
	pass


func _against() -> void:
	pass


func _runs() -> void:
	var br: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/stages.json")).beamReach
	var reach: Array = br.bh
	var G := _stage([])
	var at: Array = _streets(G, 4)
	SimCore.dispose(G)
	ok(at.size() >= 2, "streets on planet 7: %s" % str(at))
	var pastOff: int = 0
	var pastOn: int = 0
	var withinOff: int = 0
	var withinOn: int = 0
	for tier in [1, 2, 3, 4]:
		var limit: float = float(reach[tier - 1]) + 1.0   # (the beam leaves from his hand, within 1 bh of him)
		var circle: float = float(br.hitBh[tier - 1]) + 1.0
		var row: Array = [0, 0, 0, 0]
		for st in [1, 3]:
			for p in at:
				WorldStructures.setBeamReach(false)
				var off: Array = _fallen(float(p[0]), st, tier)
				WorldStructures.setBeamReach(true)
				var on: Array = _fallen(float(p[0]), st, tier)
				for d in off:
					var near: bool = d[0] <= limit or d[1] <= circle
					if near or d[2] > BODY_BH:
						row[0 if near else 1] += 1
				for d in on:
					var near: bool = d[0] <= limit or d[1] <= circle
					if near or d[2] > BODY_BH:
						row[2 if near else 3] += 1
					if not near:
						print("    past%s: form %d, flash %d, street x %.0f: %.1f bh, his body %.1f bh off (-1: splashed)" % [" (splash of a house he hit)" if d[2] < 0.0 else (" (by his body: landing or slide)" if d[2] <= BODY_BH else " (the beam's)"), tier, st, float(p[0]), d[0], d[2]])
		print("  form %d, reach %d bh: fell on allowed ground / past it, off %d / %d, on %d / %d" % [tier, int(reach[tier - 1]), row[0], row[1], row[2], row[3]])
		withinOff += row[0]
		pastOff += row[1]
		withinOn += row[2]
		pastOn += row[3]
	# A long shot: the enemy 20 bh off at form 1 (reach 10). The place it strikes is still hurt, and nothing else past the reach.
	var at_him: int = 0
	var beyond: int = 0
	for st in [1, 3]:
		for p in at:
			WorldStructures.setBeamReach(true)
			for d in _fallen(float(p[0]), st, 1, 20.0):
				if d[0] > float(reach[0]) + 1.0:
					if d[1] <= float(br.hitBh[0]) + 1.0:
						at_him += 1
					else:
						beyond += 1
	ok(at_him > 0 and beyond == 0, "enemy 20 bh off at form 1: houses beside him fall (%d), none past the reach outside the circle (%d)" % [at_him, beyond])
	WorldStructures.setBeamReach(false)
	ok(pastOff > 0, "control: with the limit off houses fall past the reach (%d)" % pastOff)
	_body()
	ok(pastOn == 0, "with it on, none does (%d)" % pastOn)
	ok(withinOff > 0 and 10 * withinOn >= 9 * withinOff, "on the allowed ground at least 9 in 10 of today's fall (%d of %d)" % [withinOn, withinOff])
