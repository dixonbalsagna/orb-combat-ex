extends "res://sim/world/tools/check_base.gd"
# The lake dig (World, GW2; sim/world/waterrec.gd _digLake, _twins and dugGround, sim/world/field.gd applyRecords, data/biomes/field.json plans.lakeDig when a data row adds it; docs/world/lake-dig.md). With plans.lakeSpill a lake sits at
# its spill level, which on nearly every generator lake is far under the ring plan's (docs/world/lake-shore.md): honest water, almost no lakes. The dig cuts each lake's planned footprint into a bowl instead: ground at most
# maxDepth over the level and joined to the seed is dug, the floor falls from the new shore at no more than slope, no dug point is deeper than maxDepth, higher ground stays shore or island, and a lake whose dug water is under
# minNodes is not dug. The code carries the numbers (WorldWaterRec.DIG_DEFAULTS) and the data row switches it on; this check forces it on, so it tests the code whether or not the row has landed. On planets 7, 12 and 3:
# 0 open shore links on the dug ground; no dug point deeper than maxDepth (every dug node, at the node and inside its cell, on the ground the game reads: the field plus every record, pads included); the bowl no steeper than
# slope; more water than the spill alone; the ground does not step along an edge of the cube's faces where a bowl crosses it; and the controls that must fail: the lakes as the plan made them (no spill, no dig) have open shore
# links, a dig twice as deep as the ruling is deeper than 300, a dig without the edge twins steps, and minNodes above every lake or the dig off gives the spill's water. Plus the buildings standing in the dug lakes.
#   godot --headless --path . --script res://sim/world/tools/lake_dig_check.gd
var fails: int = 0


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


func _edgeNode(F: WorldField.Field, idx: int) -> bool:
	var s2: int = F.side * F.side
	var rem: int = idx - (idx / s2) * s2
	var j: int = rem / F.side
	var i: int = rem - j * F.side
	return i == 0 or i == F.N or j == 0 or j == F.N


## One planet's lakes under a spill and a dig switch (spill 0/1, dig 0/1): lakes, dug lakes, water nodes, dug nodes, open shore links on the ground the lake leaves, the worst, the deepest dug point (every dug node, at the node and
## inside its cell, on the ground the game reads), the steepest bowl, the dug nodes on a face edge, the biggest step of the dug amount across an edge, and the match's build time.
func _read(planet: int, touch: int, spill: int, dig: int) -> Dictionary:
	WorldClimate.useGen(3)
	WorldWaterRec.spillOverride = spill
	WorldWaterRec.digOverride = dig
	WorldFieldCache.enabledOverride = 0
	WorldPlanet.forget()
	WorldWaterRec.digLog.clear()
	WorldWaterRec.digEdgeAliases = 0
	var S := SimCore.createSim()
	var t0: int = Time.get_ticks_msec()
	SimCore.newMatch(S, 4, {}, {"planet": planet, "touch": touch, "planetGen": 3, "intro": false, "horde": false})
	var ms: int = Time.get_ticks_msec() - t0
	var P := WorldPlanet.make(planet)
	var F: WorldField.Field = WorldField.of(P)
	var s2: int = F.side * F.side
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var lakes: int = 0
	var dugLakes: int = 0
	var nn: int = 0
	var nd: int = 0
	var edge: int = 0
	var open: int = 0
	var worst: float = 0.0
	var deepest: float = 0.0
	var steep: float = 0.0
	var edgeDug: int = 0
	var edgeStep: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for rec in S.fieldRecs:
		if str(rec.k) != "lake":
			continue
		lakes += 1
		var level: float = float(rec.level)
		var dug: Dictionary = rec.get("dug", {})
		if not dug.is_empty():
			dugLakes += 1
		nd += dug.size()
		for idx in rec.nodes:
			nn += 1
			var gi: float = float(dug.get(idx, F.h[idx]))
			if gi >= level - 1.0:
				continue
			var cf: int = int(idx) / s2
			var rem: int = int(idx) - cf * s2
			var j: int = rem / F.side
			var i: int = rem - j * F.side
			for nb in [[i - 1, j], [i + 1, j], [i, j - 1], [i, j + 1]]:
				var ni: int = WorldWaterRec._nodeAcross(F, cf, nb[0], nb[1])
				if not rec.nodes.has(ni):
					edge += 1
					var gn: float = float(dug.get(ni, F.h[ni]))
					if gn < level - 1.0:
						open += 1
						worst = maxf(worst, level - gn)
		# the deepest dug point: the ground the records give (the field, the lake's bowl, the pads and lots) at every dug node's point and at points inside its cell, against the field's
		for idx in dug:
			var cf2: int = int(idx) / s2
			var rem2: int = int(idx) - cf2 * s2
			var j2: int = rem2 / F.side
			var i2: int = rem2 - j2 * F.side
			var a: Array = WorldField.dirOf(cf2, i2, j2, F.N)
			var b: Array = WorldField.dirOf(cf2, mini(i2 + 1, F.N), mini(j2 + 1, F.N), F.N)
			for k in range(3):
				var d: Array = a
				if k == 1:
					d = b
				elif k == 2:
					var t: float = rng.randf()
					d = [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]
					var ln: float = sqrt(d[0] * d[0] + d[1] * d[1] + d[2] * d[2])
					d = [d[0] / ln, d[1] / ln, d[2] / ln]
				var h0: float = WorldField.height(P, d[0], d[1], d[2])
				var h1: float = WorldField.applyRecords(S, d[0], d[1], d[2], h0, P)
				if h1 < h0 - 0.01:
					deepest = maxf(deepest, level - h1)
			# a dug node on an edge of the cube's faces: the dug amount just inside the face and just across the edge must agree
			if _edgeNode(F, int(idx)):
				edgeDug += 1
				var ii: int = i2 + (1 if i2 == 0 else (-1 if i2 == F.N else 0))
				var jj: int = j2 + (1 if (j2 == 0 and ii == i2) else (-1 if (j2 == F.N and ii == i2) else 0))
				var pi: Array = WorldField.dirOf(cf2, ii, jj, F.N)
				var amt: Array = []
				for sgn in [1.0, -1.0]:
					var q: Array = [a[0] + sgn * 0.002 * (pi[0] - a[0]), a[1] + sgn * 0.002 * (pi[1] - a[1]), a[2] + sgn * 0.002 * (pi[2] - a[2])]
					var lq: float = sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2])
					q = [q[0] / lq, q[1] / lq, q[2] / lq]
					var hq: float = WorldField.height(P, q[0], q[1], q[2])
					amt.append(hq - WorldWaterRec.dugGround(F, rec, q[0], q[1], q[2], hq))
				edgeStep = maxf(edgeStep, absf(float(amt[0]) - float(amt[1])))
		for idx in dug:
			var cf3: int = int(idx) / s2
			var rem3: int = int(idx) - cf3 * s2
			var j3: int = rem3 / F.side
			var i3: int = rem3 - j3 * F.side
			for nb in [[i3 + 1, j3], [i3, j3 + 1]]:
				if nb[0] > F.N or nb[1] > F.N:
					continue
				var ni3: int = cf3 * s2 + nb[1] * F.side + nb[0]   # the next node on the same face (a pair across a face edge is two faces' numbers)
				if dug.has(ni3):
					var da: Array = WorldField.dirOf(cf3, i3, j3, F.N)
					var db: Array = WorldField.dirOf(cf3, nb[0], nb[1], F.N)
					var run: float = R * sqrt((da[0] - db[0]) * (da[0] - db[0]) + (da[1] - db[1]) * (da[1] - db[1]) + (da[2] - db[2]) * (da[2] - db[2]))
					if run > 1.0:
						steep = maxf(steep, absf(float(dug[idx]) - float(dug[ni3])) / run)
	var res: Dictionary = {"lakes": lakes, "dugLakes": dugLakes, "nodes": nn, "dug": nd, "edge": edge, "open": open, "worst": worst, "deepest": deepest, "steep": steep, "ms": ms, "edgeDug": edgeDug, "edgeStep": edgeStep, "aliases": WorldWaterRec.digEdgeAliases}
	SimCore.dispose(S)
	return res


## The buildings standing in lake or river water deeper than 1 (and the deepest) with the places laid on the whole planet (plans.everywhere) and the trim at 8 (plans.lakeMax), the spill on, the dig off or on.
func _buildings(planet: int, touch: int, dig: int, trim: float = 8.0) -> Array:
	WorldClimate.useGen(3)
	WorldPlan.everywhereOverride = 1
	WorldPlan.lakeMaxOverride = trim
	WorldWaterRec.spillOverride = 1
	WorldWaterRec.digOverride = dig
	WorldFieldCache.enabledOverride = 0
	WorldPlanet.forget()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {}, {"planet": planet, "touch": touch, "planetGen": 3, "intro": false, "horde": false})
	var wet: int = 0
	var worst: float = 0.0
	var n: int = 0
	for i in range(S.buildings.size()):
		if not S.buildings[i].alive or i * 3 + 2 >= S.bDir.size():
			continue
		n += 1
		var w: float = WorldField.recordWater(S, S.bDir[i * 3], S.bDir[i * 3 + 1], S.bDir[i * 3 + 2], SimField.buildingGround(S, i))
		if w > 1.0:
			wet += 1
			worst = maxf(worst, w)
	SimCore.dispose(S)
	WorldPlan.everywhereOverride = -1
	WorldPlan.lakeMaxOverride = -2.0
	WorldPlan.digCornersOff = false
	return [n, wet, worst]


## The buildings in the dug lakes' water over 1 with the trim, the corner test and the draw-down all off: what the control must find.
func _unguarded(planet: int, touch: int) -> int:
	WorldPlan.digCornersOff = true
	WorldWaterRec.drainOverride = 0   # the draw-down off too: it would save the building the control is there to find
	var bc: Array = _buildings(planet, touch, 1, -1.0)
	WorldWaterRec.drainOverride = -1
	WorldPlan.digCornersOff = false
	return int(bc[1])


func _init() -> void:
	WorldPin.oldOpening()   # the old opening: this check's rows stand on the old ring (planet.json touchClear 0 for this run)
	var cases: Array = [[7, 3], [12, 1], [3, 2]]
	var cfg: Dictionary = WorldWaterRec.DIG_DEFAULTS
	var maxD: float = float(cfg.maxDepth)
	var slope: float = float(cfg.slope)
	var keyed: bool = WorldField.data().get("plans", {}).has("lakeDig")
	print("      plans.lakeDig in the shipped data: %s (this check forces the dig on with the code's numbers)" % ("a row is there" if keyed else "no key: off"))
	var tot_open: int = 0
	var worst_deep: float = 0.0
	var worst_steep: float = 0.0
	var water_spill: int = 0
	var water_dig: int = 0
	var dug_lakes: int = 0
	var all_lakes: int = 0
	var dug_nodes: int = 0
	var edge_dug: int = 0
	var edge_step: float = 0.0
	var aliases: int = 0
	for c in cases:
		var sp: Dictionary = _read(int(c[0]), int(c[1]), 1, 0)
		var dg: Dictionary = _read(int(c[0]), int(c[1]), 1, 1)
		print("      planet %d touch %d: %d lakes; spill only: %d water nodes; dug: %d lakes dug, %d water nodes, %d dug nodes (%d on a face edge, %d twins stored), %d of %d shore links open (worst %.1f), deepest dug point %.1f, steepest bowl %.3f, edge step %.2f; the match is made in %d ms (spill only %d)" % [c[0], c[1], sp.lakes, sp.nodes, dg.dugLakes, dg.nodes, dg.dug, dg.edgeDug, dg.aliases, dg.open, dg.edge, dg.worst, dg.deepest, dg.steep, dg.edgeStep, dg.ms, sp.ms])
		tot_open += int(dg.open)
		worst_deep = maxf(worst_deep, float(dg.deepest))
		worst_steep = maxf(worst_steep, float(dg.steep))
		water_spill += int(sp.nodes)
		water_dig += int(dg.nodes)
		dug_lakes += int(dg.dugLakes)
		all_lakes += int(dg.lakes)
		dug_nodes += int(dg.dug)
		edge_dug += int(dg.edgeDug)
		edge_step = maxf(edge_step, float(dg.edgeStep))
		aliases += int(dg.aliases)
	ok(dug_lakes > 0 and dug_nodes > 0, "the dig digs: %d of %d lakes dug (%d dug nodes)" % [dug_lakes, all_lakes, dug_nodes])
	ok(water_dig > water_spill, "and holds more water than the spill alone: %d water nodes against %d" % [water_dig, water_spill])
	ok(tot_open == 0, "0 open shore links on the dug ground: %d" % tot_open)
	ok(worst_deep <= maxD + 1.0, "no dug point is deeper than %.0f under its lake's level (the deepest %.1f, every dug node sampled)" % [maxD, worst_deep])
	ok(worst_steep <= slope, "the bowl is no steeper than %.2f between its nodes (the steepest %.3f)" % [slope, worst_steep])
	print("      face edges: %d dug nodes lie on an edge of the cube's faces, %d twins stored, the biggest step of the dug amount across an edge %.2f" % [edge_dug, aliases, edge_step])
	ok(edge_step <= 3.0, "the ground does not step across an edge of the cube's faces where a bowl crosses it (the dug amount differs by %.2f at most, the dig being up to 300)" % edge_step)
	# the controls that must fail: the instruments see what they are asked to see
	var plan: Dictionary = {}
	var pp: int = 7
	for pl in [7, 3, 4, 5, 9, 11, 12, 1]:   # a planet whose lakes, as the plan made them, do stand open
		pp = pl
		plan = _read(pl, 3, 0, 0)   # no spill, no dig
		if int(plan.open) > 100:
			break
	ok(int(plan.open) > 100, "control (no walls): the lakes as the plan made them have %d open shore links, so the row above can fail" % int(plan.open))
	WorldWaterRec.digCfgOverride = {"maxDepth": 1000.0, "slope": 2.0}
	var deep: Dictionary = {}
	var dp: int = 7
	for pl in [7, 3, 4, 5, 9, 11, 12, 1]:   # a planet with a lake the dig can take past the limit
		dp = pl
		deep = _read(pl, 3, 1, 1)
		if float(deep.deepest) > maxD + 1.0:
			break
	WorldWaterRec.digCfgOverride = {"maxDepth": 100.0}
	var shallow: Dictionary = _read(dp, 3, 1, 1)
	WorldWaterRec.digCfgOverride = {}
	ok(float(deep.deepest) > maxD + 1.0, "control (at most 300): a dig allowed to 1,000 on a steeper bowl is deeper than 300 (%.0f), so the depth row can fail" % float(deep.deepest))
	ok(float(shallow.deepest) <= 101.0 and float(shallow.deepest) < worst_deep, "control: a dig allowed to 100 stays within it (%.1f) and the depth is read, not assumed" % float(shallow.deepest))
	if edge_dug > 0:
		WorldWaterRec.digNoTwins = true
		var notw: float = 0.0
		for c in cases:
			var r2: Dictionary = _read(int(c[0]), int(c[1]), 1, 1)
			notw = maxf(notw, float(r2.edgeStep))
		WorldWaterRec.digNoTwins = false
		ok(notw > 3.0, "control (edges): without the twins the ground steps across an edge by %.1f, so the edge row can fail" % notw)
	else:
		print("      (no dug node of the 12 lakes lies on a face edge: the edge row has nothing to read here, and its control cannot run)")
	WorldWaterRec.digCfgOverride = {"minNodes": 100000}
	var none: Dictionary = _read(7, 3, 1, 1)
	WorldWaterRec.digCfgOverride = {}
	var off: Dictionary = _read(7, 3, 1, 0)
	ok(int(none.dugLakes) == 0 and int(none.nodes) == int(off.nodes), "control: minNodes above every lake digs no lake and gives the spill's water (%d dug lakes, %d against %d nodes)" % [none.dugLakes, none.nodes, off.nodes])
	ok(int(off.dugLakes) == 0, "control: the dig off digs nothing")
	if not keyed:
		var unkeyed: Dictionary = _read(7, 3, 1, -1)
		ok(int(unkeyed.dugLakes) == 0 and int(unkeyed.nodes) == int(off.nodes), "with no plans.lakeDig key in the data the dig is off, and the lakes are the spill's (%d nodes)" % int(unkeyed.nodes))
	# the buildings standing in the dug lakes: the places laid on the whole planet, the trim at 8, the spill on; the bowl is cut before the pads, so a laid building sits on a flattened floor
	var bsum_off: int = 0
	var bsum_nocorner: int = 0
	var bsum_on: int = 0
	var bworst: float = 0.0
	for c in cases:
		var bo: Array = _buildings(int(c[0]), int(c[1]), 0)
		var bn: Array = _buildings(int(c[0]), int(c[1]), 1)
		bsum_nocorner += _unguarded(int(c[0]), int(c[1]))
		print("      planet %d touch %d, places on the whole planet, lakeMax 8: dig off %d buildings, %d in water over 1 (deepest %.1f); dig on %d buildings, %d in water over 1 (deepest %.1f)" % [c[0], c[1], bo[0], bo[1], bo[2], bn[0], bn[1], bn[2]])
		bsum_off += int(bo[1])
		bsum_on += int(bn[1])
		bworst = maxf(bworst, float(bn[2]))
	ok(bsum_on == 0 and bworst <= 1.0, "no building stands in water over 1 in the dug lakes: the footprint's eight corners are tested (%d with the dig, %d without it; the deepest %.1f)" % [bsum_on, bsum_off, bworst])
	bsum_nocorner += _unguarded(3, 0)   # a landing whose far towns (laid square to the line, far-streets) put buildings in the dug lakes' water when unguarded: the three above do not all
	ok(bsum_nocorner > bsum_on, "control: without the trim, the corner test and the draw-down %d building(s) stand in the dug lakes' water over 1, so the row can fail" % bsum_nocorner)
	WorldWaterRec.spillOverride = -1
	WorldWaterRec.digOverride = -1
	WorldWaterRec.digCfgOverride = {}
	WorldWaterRec.digNoTwins = false
	WorldPlan.lakeMaxOverride = -2.0
	WorldPlan.everywhereOverride = -1
	WorldFieldCache.enabledOverride = -1
	print("LAKEDIG: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
