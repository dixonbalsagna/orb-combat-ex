extends "res://sim/world/tools/check_base.gd"
## The throw's rows that need only the trench (docs/qa/throw-acceptance.md TH-4 to TH-7 and TH-19). For a tree with World's parked trench applied
## (docs/world/pending/trench-by-force, then trench-paths). NOT in CI.
##   godot --headless --path <tree> --script res://qa/godot/throw_rows.gd [-- --case=th4,th56,th7,th19]
## Ends on "THROW ROWS: ...". Exit 1 on any FAIL or INVALID. It needs the patched tree: on main it does not parse (heightDeltaX has no `bare` yet).

const BH: float = 75.0
var T = null                 # sim/world/trench.gd, loaded by path so this file parses without it
var verdicts: PackedStringArray = []
var failed: int = 0


func row(name_: String, state: String, what: String) -> void:
	print("  %-7s %s: %s" % [state, name_, what])
	verdicts.append(name_ + " " + state)
	if state != "PASS":
		failed += 1


func _mk(ai: bool, seed_: int) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": ai, "p2": ai}, {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	return S


func _point(S: SimState, x: float) -> Vector3:
	SimField.pointAt(S, x)
	return Vector3(SimField.ox, SimField.oy, SimField.oz)


## How far the grooves alone lower a planet point (craters and everything else left out).
func _cut(S: SimState, p: Vector3) -> float:
	return WorldStore.heightDeltaX(S, p.x, p.y, p.z, -1, true, true) - WorldStore.heightDelta(S, p.x, p.y, p.z)


func _skidding(f) -> bool:
	return f.state == "launched" and f.slide > 0.0 and f.tumbleT < 0 and not f.slideFeet


## The widest and deepest trench record added since record n0.
func _records(S: SimState, n0: int, into: Dictionary) -> void:
	for k in range(n0, S.storeN):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_TRENCH:
			into.depth = maxf(into.depth, S.store[o + 7])
			into.half = maxf(into.half, S.store[o + 8])
			into.records += 1


# ------------------------------------------------------------------ TH-4: every fought skid has its trench

## One finished skid judged: the path sampled every half column; a sample counts as cut when the grooves take at least half the skid's
## depth there. The first and last cut samples must be within a half width and a column of the touch and of the stop, with no hole between.
func _judge(S: SimState, k: Dictionary) -> Dictionary:
	var path: Array = k.path
	var along := PackedFloat64Array([0.0])
	for i in range(1, path.size()):
		along.append(along[i - 1] + (path[i] as Vector3).distance_to(path[i - 1]))
	var length: float = along[along.size() - 1]
	var out := {"length": length, "gapStart": length, "gapEnd": length, "hole": 0.0, "ok": false}
	if k.depth <= 0.0:
		return out
	var first: float = -1.0
	var last: float = -1.0
	var j: int = 0
	var at: float = 0.0
	while at <= length:
		while j + 1 < path.size() - 1 and along[j + 1] < at:
			j += 1
		var span: float = maxf(along[j + 1] - along[j], 1.0e-6)
		var p: Vector3 = (path[j] as Vector3).lerp(path[j + 1], clampf((at - along[j]) / span, 0.0, 1.0))
		if _cut(S, p) >= 0.5 * float(k.depth):
			if last >= 0.0:
				out.hole = maxf(out.hole, at - last)
			if first < 0.0:
				first = at
			last = at
		at += SimConst.COL * 0.5
	if first >= 0.0:
		out.gapStart = first
		out.gapEnd = length - last
	var allow: float = float(k.half) + SimConst.COL
	out.ok = first >= 0.0 and out.gapStart <= allow and out.gapEnd <= allow and out.hole <= SimConst.COL
	return out


func case_th4() -> void:
	print("  TH-4 (computer matches, six seeds, 150 s each)")
	var n: int = 0
	var good: int = 0
	var wide: int = 0
	var ends: Dictionary = {}
	for sd in [7, 3, 11, 19, 23, 31]:
		var S := _mk(true, sd)
		var open: Dictionary = {}       # fighter index -> the skid in progress
		var closing: Array = []         # [skid, ticks left before judging]
		for t in range(9000):
			var n0: int = S.storeN
			SimCore.step(S)
			var kinds: Dictionary = {}
			for e in S.out.fx:
				if str(e.type) == "journey_end":
					kinds[int(e.actor)] = str(e.kind)
			S.out.fx.clear()
			S.out.feed.clear()
			for i in range(S.fighters.size()):
				var f = S.fighters[i]
				var now: bool = _skidding(f)
				if now and not open.has(i):
					open[i] = {"path": [], "depth": 0.0, "half": 0.0, "records": 0, "tick": t, "seed": sd, "who": i}
				if open.has(i):
					var k: Dictionary = open[i]
					k.path.append(_point(S, f.x))
					_records(S, n0, k)
					if not now:
						k.how = kinds.get(i, "tumble" if f.tumbleT >= 0 else f.state)
						open.erase(i)
						closing.append([k, 2])
			for c in range(closing.size() - 1, -1, -1):
				closing[c][1] -= 1
				_records(S, n0, closing[c][0])
				if closing[c][1] > 0:
					continue
				var k: Dictionary = closing[c][0]
				closing.remove_at(c)
				if k.path.size() < 2:
					continue
				var r: Dictionary = _judge(S, k)
				if r.length <= 2.0 * SimConst.COL:
					continue
				n += 1
				good += 1 if r.ok else 0
				wide += 1 if k.half > 1.5 * SimConst.COL else 0
				var e: Array = ends.get(k.how, [0, 0])
				ends[k.how] = [e[0] + (1 if r.ok else 0), e[1] + 1]
				print("    seed %d tick %d seat %d ended '%s': %.1f bh long, half width %.0f, depth %.0f, gap at start %.0f, at end %.0f, widest hole %.0f%s" % [k.seed, k.tick, k.who, k.how, r.length / BH, k.half, k.depth, r.gapStart, r.gapEnd, r.hole, "" if r.ok else "   <- NO"])
		SimCore.dispose(S)
	print("    by how it ended (with its trench / skids): %s" % str(ends))
	if n < 30:
		row("TH-4", "INVALID", "only %d skids longer than two columns (30 needed)" % n)
	elif wide == 0:
		row("TH-4", "INVALID", "control: no skid cut wider than today's one column, so the trench is not on")
	else:
		row("TH-4", "PASS" if good == n else "FAIL", "%d of %d fought skids have a trench from the touch to the stop" % [good, n])


# ------------------------------------------------------------------ staged throws (TH-5, TH-6, TH-7)

## Up to `want` flat, dry, empty stretches: [x, direction].
func _spots(S: SimState, want: int) -> Array:
	var out: Array = []
	for i in range(320):
		if out.size() >= want:
			break
		var x: float = SimWrap.wrap(float(i) * 320.0)
		var dir: float = 1.0 if out.size() % 2 == 0 else -1.0
		var far: float = x + dir * 9000.0
		if not WorldStructures.along(S, SimWrap.wrap(minf(x, far) - 600.0), SimWrap.wrap(maxf(x, far) + 600.0), 10.0).is_empty():
			continue
		var g: float = WorldTerrain.groundY(S, x)
		var ok_: bool = true
		for k in range(0, 40):
			var xk: float = SimWrap.wrap(x + dir * 128.0 * float(k))
			if WorldTerrain.seaAt(S, xk) or absf(WorldTerrain.groundY(S, xk) - g) > 40.0 + 14.0 * float(k):
				ok_ = false
				break
		if ok_ and (out.is_empty() or absf(SimWrap.sdx(float(out[out.size() - 1][0]), x)) > 2000.0):
			out.append([x, dir])
	return out


## One body thrown 20 degrees below level at a landing force (Combat's table), followed to its stop. dry: the trench digs nothing.
## heap: the most the ground rose past where it stopped (16 units a sample, up to 600 units on); look: the ground there.
func _throw(x: float, dir: float, force: float, tier: float, dry: bool, after: int = 0) -> Dictionary:
	T.setOn(true)
	var body: Dictionary = T.data().body
	var deep: float = float(body.depthBH)
	if dry:
		body["depthBH"] = 0.0
	var S := _mk(false, 7)
	S.powerOn = true
	var before := PackedFloat64Array()
	for k in range(600):
		before.append(WorldTerrain.groundY(S, SimWrap.wrap(x + dir * 16.0 * float(k))))
	var by = S.fighters[0]
	var f = S.fighters[1]
	by.tier = tier
	by.power = 50.0
	var speed: float = 900.0 * sqrt(force)
	f.launchBy = by
	f.launchT = 1.0
	f.launchTier = tier
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.x = x
	f.y = WorldTerrain.groundY(S, x) + 2.0
	f.vx = dir * speed * cos(deg_to_rad(20.0))
	f.vy = -speed * sin(deg_to_rad(20.0))
	f.slide = 0.0
	f.tumbleT = -1
	f.bounces = 0.0
	f.jContacts = 0
	f.jT = 0
	f.jLips = 0
	f.hopped = false
	f.stateT = 0.0
	var r := {"ticks": 0, "track": [], "depth": 0.0, "half": 0.0, "records": 0, "skid": false, "how": "", "off": 0.0, "floorCut": 0.0, "heap": 0.0, "look": ""}
	for _t in range(900):
		var n0: int = S.storeN
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		r.ticks += 1
		r.skid = r.skid or _skidding(f)
		r.track.append([f.x, f.y, f.vx, f.vy, f.state])
		_records(S, n0, r)
		if f.state != "launched":
			break
	r.how = f.state
	r.look = WorldContact.lookAt(S, f.x)
	var rest: int = int(maxf(0.0, dir * SimWrap.sdx(x, f.x)) / 16.0)
	for k in range(rest, mini(rest + 38, before.size())):
		r.heap = maxf(r.heap, WorldTerrain.groundY(S, SimWrap.wrap(x + dir * 16.0 * float(k))) - before[k])
	if after > 0:
		var x0: float = f.x
		for _t in range(after):
			SimCore.step(S)
			S.out.fx.clear()
			S.out.feed.clear()
		r.off = f.y - WorldTerrain.groundY(S, f.x)
		r.moved = absf(SimWrap.sdx(x0, f.x))
		r.floorCut = _cut(S, _point(S, f.x))
		r.state = f.state
	body["depthBH"] = deep
	SimCore.dispose(S)
	return r


func case_th56() -> void:
	print("  TH-5 and TH-6 (ten spots, tiers 1 to 4, Combat's forces 6.3 12 24 47, 20 degrees)")
	var S0 := _mk(false, 7)
	var spots: Array = _spots(S0, 10)
	SimCore.dispose(S0)
	if spots.size() < 10:
		row("TH-5", "INVALID", "only %d flat dry spots" % spots.size())
		row("TH-6", "INVALID", "only %d flat dry spots" % spots.size())
		return
	var force: Array = [6.3, 12.0, 24.0, 47.0]
	var table: Array = [[2.6, 0.8], [3.7, 1.2], [5.1, 1.6], [7.1, 2.3]]   # Combat's width x depth on rock, bh (soil is the same at tiers 3 and 4)
	var size: Array = []
	var parted: int = 0
	var cutting: int = 0
	var total: int = 0
	for tier in range(4):
		var w: float = 0.0
		var d: float = 0.0
		var got: int = 0
		for spot in spots:
			var on_: Dictionary = _throw(spot[0], spot[1], force[tier], float(tier + 1), false)
			var dry: Dictionary = _throw(spot[0], spot[1], force[tier], float(tier + 1), true)
			if not on_.skid:
				print("    tier %d spot %.0f: no skid (ended '%s' in %d ticks)" % [tier + 1, spot[0], on_.how, on_.ticks])
				continue
			total += 1
			got += 1
			cutting += 1 if on_.depth > 0.0 else 0
			w += 2.0 * on_.half / BH
			d += on_.depth / BH
			var at: int = -1
			for t in range(maxi(on_.track.size(), dry.track.size())):
				if t >= on_.track.size() or t >= dry.track.size():
					at = t
					break
				var a: Array = on_.track[t]
				var b: Array = dry.track[t]
				if absf(SimWrap.sdx(a[0], b[0])) > 0.5 or absf(a[1] - b[1]) > 0.5 or absf(a[2] - b[2]) > 0.5 or absf(a[3] - b[3]) > 0.5 or a[4] != b[4]:
					at = t
					break
			if at >= 0:
				parted += 1
				print("    tier %d spot %.0f: parts from the undug run at tick %d (%d ticks against %d)" % [tier + 1, spot[0], at, on_.ticks, dry.ticks])
		size.append([w / maxi(got, 1), d / maxi(got, 1), got])
		print("    tier %d: %d skids, mean width %.1f bh depth %.1f bh (table %.1f x %.1f)" % [tier + 1, got, size[tier][0], size[tier][1], table[tier][0], table[tier][1]])
	if total < 30 or cutting == 0:
		row("TH-5", "INVALID", "%d skids, %d of them cut" % [total, cutting])
		row("TH-6", "INVALID", "control: the trench-on runs must cut (%d of %d did)" % [cutting, total])
		return
	var near: bool = true
	for tier in [2, 3]:   # tiers 3 and 4: the table is the same on rock and soil, so the spot's ground does not matter
		near = near and size[tier][2] > 0 and absf(size[tier][0] - table[tier][0]) <= 0.2 * table[tier][0] and absf(size[tier][1] - table[tier][1]) <= 0.2 * table[tier][1]
	var grows: bool = size[3][0] > size[0][0] and size[3][1] > size[0][1]
	row("TH-5", "PASS" if near and grows else "FAIL", "tiers 3 and 4 within 20%% of the table: %s; the hardest is wider and deeper than the lightest: %s" % [str(near), str(grows)])
	row("TH-6", "PASS" if parted == 0 else "FAIL", "%d of %d skids part from the undug run (every tick, 0.5 units)" % [parted, total])


func case_th19() -> void:
	print("  TH-19 (the heap past the stop, ten spots, tiers 1 to 4)")
	var S0 := _mk(false, 7)
	var spots: Array = _spots(S0, 10)
	SimCore.dispose(S0)
	var want: Array = [0.4, 0.6, 0.8, 1.1]   # half the depth where the body touched (ground-that-breaks.md section 1.9)
	var force: Array = [6.3, 12.0, 24.0, 47.0]
	var n: int = 0
	var good: int = 0
	for tier in range(4):
		var sum: float = 0.0
		var got: int = 0
		for spot in spots:
			var r: Dictionary = _throw(spot[0], spot[1], force[tier], float(tier + 1), false)
			if not r.skid:
				continue
			if not (r.look == "rock" or r.look == "soil" or not T.data().ground.has(r.look)):
				print("    tier %d spot %.0f: %s, heap %.2f bh (not judged)" % [tier + 1, spot[0], r.look, r.heap / BH])
				continue
			n += 1
			got += 1
			sum += r.heap / BH
			good += 1 if absf(r.heap / BH - want[tier]) <= 0.2 * want[tier] else 0
		print("    tier %d: %d skids on rock or soil, mean heap %.2f bh (ruled %.1f)" % [tier + 1, got, sum / maxi(got, 1), want[tier]])
	if n < 20:
		row("TH-19", "INVALID", "only %d skids on rock or soil" % n)
	else:
		row("TH-19", "PASS" if good == n else "FAIL", "%d of %d heaps within 20%% of the ruled height" % [good, n])


func case_th7() -> void:
	print("  TH-7 (60 ticks after the stop)")
	var S0 := _mk(false, 7)
	var spots: Array = _spots(S0, 10)
	SimCore.dispose(S0)
	var n: int = 0
	var good: int = 0
	var floors: int = 0
	for spot in spots:
		var r: Dictionary = _throw(spot[0], spot[1], 24.0, 3.0, false, 60)
		if not r.skid:
			continue
		n += 1
		floors += 1 if r.floorCut > 0.0 else 0
		var ok_: bool = absf(r.off) <= 1.0 and r.floorCut > 0.0 and r.state != "launched"
		good += 1 if ok_ else 0
		print("    spot %.0f: %.1f off the ground, floor cut %.0f under him, state %s, moved %.0f%s" % [spot[0], r.off, r.floorCut, r.state, r.moved, "" if ok_ else "   <- NO"])
	if n < 8:
		row("TH-7", "INVALID", "only %d skids" % n)
	else:
		row("TH-7", "PASS" if good == n else "FAIL", "%d of %d bodies stand on their own trench's floor (%d had a floor cut under them)" % [good, n, floors])


func _init() -> void:
	WorldClimate.useGen(3)
	var want: PackedStringArray = ["th4", "th56", "th7", "th19"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			want = a.substr(7).split(",")
	if not ResourceLoader.exists("res://sim/world/trench.gd"):
		print("THROW ROWS: INVALID (no sim/world/trench.gd in this tree)")
		end_check(1)
		return
	T = load("res://sim/world/trench.gd")
	T.setOn(true)
	for c in want:
		call("case_" + c)
	T.setOn(false)
	print("THROW ROWS: %s" % ", ".join(verdicts))
	end_check(0 if failed == 0 else 1)
