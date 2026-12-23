extends "res://sim/world/tools/check_base.gd"
## The throw's rows that need only the trench (docs/qa/throw-acceptance.md TH-4 to TH-7 and TH-19). For a tree with World's trench and
## its parked "all the way to the body" (docs/world/pending/trench-to-the-body). NOT in CI.
##   godot --headless --path <tree> --script res://qa/godot/throw_rows.gd [-- --case=th4,th56,th7,th19]
## Ends on "THROW ROWS: ...". Exit 1 on any FAIL or INVALID. The staged bodies are armed as a throw is (WorldBrunt.arm), so they carry the
## throw's mark; TH-4's skids are what computer matches fight, not throws.

const BH: float = 75.0
var T = null                 # sim/world/trench.gd, loaded by path so this file parses without it
var verdicts: PackedStringArray = []
var failed: int = 0


func row(name_: String, state: String, what: String) -> void:
	print("  %-7s %s: %s" % [state, name_, what])
	verdicts.append(name_ + " " + state)
	if state != "PASS":
		failed += 1


const STAGE: int = 4    # the staged throws' planet: the usual planet 7 has no ten open stretches (7 of 3,000 units, none of 5,000); planet 4 has 24 of 5,000

func _mk(ai: bool, seed_: int, planet: int = 7) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": ai, "p2": ai}, {"horde": false, "intro": false, "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "medium"})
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
	var along := PackedFloat64Array([0.0])   # world units (the points are directions from the planet's middle)
	for i in range(1, path.size()):
		along.append(along[i - 1] + (path[i] as Vector3).distance_to(path[i - 1]) * SimConst.W / TAU)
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
		var p: Vector3 = (path[j] as Vector3).lerp(path[j + 1], clampf((at - along[j]) / span, 0.0, 1.0)).normalized()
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
	print("  TH-4 (computer matches, 150 s each, seeds until 30 skids, 36 at most)")
	var n: int = 0
	var good: int = 0
	var wide: int = 0
	var ends: Dictionary = {}
	var started: int = 0
	var launches: int = 0
	var seeds: Array = [7, 3, 11, 19, 23, 31, 37, 41, 43, 47, 53, 59, 61, 67, 71, 73, 79, 83, 89, 97, 101, 103, 107, 109, 113, 127, 131, 137, 139, 149, 151, 157, 163, 167, 173, 179]
	var used: int = 0
	for sd in seeds:
		if n >= 30:
			break
		used += 1
		var S := _mk(true, sd)
		var open: Dictionary = {}       # fighter index -> the skid in progress
		var closing: Array = []         # [skid, ticks left before judging]
		for t in range(9000):
			var n0: int = S.storeN
			SimCore.step(S)
			var kinds: Dictionary = {}
			for e in S.out.fx:
				launches += 1 if str(e.type) == "launch" else 0
				if str(e.type) == "journey_end":
					kinds[int(e.actor)] = str(e.kind)
			S.out.fx.clear()
			S.out.feed.clear()
			for i in range(S.fighters.size()):
				var f = S.fighters[i]
				var now: bool = _skidding(f)
				if now and not open.has(i):
					started += 1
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
	print("    seeds %d, launches %d, skids begun %d, by how it ended (with its trench / skids): %s" % [used, launches, started, str(ends)])
	if n < 30:
		row("TH-4", "INVALID", "only %d skids longer than two columns (30 needed)" % n)
	elif wide == 0:
		row("TH-4", "INVALID", "control: no skid cut wider than today's one column, so the trench is not on")
	else:
		row("TH-4", "PASS" if good == n else "FAIL", "%d of %d fought skids have a trench from the touch to the stop" % [good, n])


# ------------------------------------------------------------------ staged throws (TH-5, TH-6, TH-7)

## Up to `want` flat, dry, empty stretches: [x, direction]. SPAN is ahead of the longest throw (about 60 body heights at tier 4).
const SPAN: float = 5000.0

func _spots(S: SimState, want: int) -> Array:
	var out: Array = []
	for i in range(int(SimConst.W / 320.0) * 2):
		if out.size() >= want:
			break
		var x: float = SimWrap.wrap(float(i / 2) * 320.0)
		var dir: float = 1.0 if i % 2 == 0 else -1.0
		var g: float = WorldTerrain.groundY(S, x)
		var ok_: bool = true
		for k in range(0, int(SPAN / 128.0) + 1):
			var xk: float = SimWrap.wrap(x + dir * 128.0 * float(k))
			if WorldTerrain.seaAt(S, xk) or absf(WorldTerrain.groundY(S, xk) - g) > 40.0 + 14.0 * float(k) or (k % 4 == 0 and not WorldStructures.along(S, SimWrap.wrap(xk - 256.0), SimWrap.wrap(xk + 256.0), 10.0).is_empty()):
				ok_ = false
				break
		if ok_ and out.all(func(s): return absf(SimWrap.sdx(float(s[0]), x)) > 1200.0):
			out.append([x, dir])
	return out


## One body thrown 20 degrees below level at a landing force (Combat's table), followed to its stop. how: "full" the data as it stands;
## "shallow" without trench.json thrown; "dry" digs nothing. stay: trench.json stayDown.
## heap: the most the ground rose past where it stopped (16 units a sample, up to 600 units on); look: the ground there.
func _throw(x: float, dir: float, force: float, tier: float, how: String, after: int = 0, stay: bool = true) -> Dictionary:
	T.setOn(true)
	var data: Dictionary = T.data()
	var body: Dictionary = data.body
	var deep: float = float(body.depthBH)
	var thrown: Dictionary = data.get("thrown", {})
	var wasThrown: bool = bool(thrown.get("enabled", false))
	var wasStay: bool = bool(data.get("stayDown", false))
	if how != "full":
		thrown["enabled"] = false
	if how == "dry":
		body["depthBH"] = 0.0
	data["stayDown"] = wasStay and stay
	var S := _mk(false, 7, STAGE)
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
	WorldBrunt.arm(S, f, by, {"throw": true})   # as a launch is armed: marks the body as thrown (with trench.json plow on) and clears the last flight
	S.out.fx.clear()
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
	var r := {"ticks": 0, "track": [], "depth": 0.0, "half": 0.0, "records": 0, "skid": false, "how": "", "off": 0.0, "floorCut": 0.0, "heap": 0.0, "look": "", "marked": f.splashed.has(WorldBrunt.MARK_THROWN), "added": 0.0, "force": 0.0, "touch": "", "lastHigh": 0.0}
	var first: int = S.storeN
	for _t in range(900):
		var n0: int = S.storeN
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		r.ticks += 1
		if r.force <= 0.0 and f.slide > 0.0:
			r.force = pow(f.slide / 900.0, 2.0)   # what it landed with: the speed along the ground, as Combat's table counts it
			r.touch = WorldContact.lookAt(S, f.x)
		r.skid = r.skid or _skidding(f)
		r.track.append([f.x, f.y, f.vx, f.vy, f.state])
		_records(S, n0, r)
		if f.state != "launched":
			break
	r.how = f.state
	var run_: float = dir * SimWrap.sdx(x, f.x)
	for q in r.track:   # how high over the ground as it was, on the last three body heights of the way: a hop, not a skid, when high
		var d_: float = dir * SimWrap.sdx(x, q[0])
		if d_ >= run_ - 3.0 * BH:
			r.lastHigh = maxf(r.lastHigh, (q[1] - before[clampi(int(d_ / 16.0), 0, before.size() - 1)]) / BH)
	for k in range(first, S.storeN):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_TRENCH:
			r.added += S.store[o + 7]   # every groove's depth added up: more of it where the deeper end was cut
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
		r.behind = _cut(S, _point(S, SimWrap.wrap(f.x - dir * 3.0 * BH)))
		r.ahead = 0.0
		for k in range(1, 25):   # a quarter of a body height at a time, to six ahead of him
			r.ahead = maxf(r.ahead, _cut(S, _point(S, SimWrap.wrap(f.x + dir * 0.25 * float(k) * BH))))
		r.state = f.state
	body["depthBH"] = deep
	thrown["enabled"] = wasThrown
	data["stayDown"] = wasStay
	SimCore.dispose(S)
	return r


func case_th56() -> void:
	print("  TH-5 and TH-6 (ten spots, tiers 1 to 4, Combat's forces 6.3 12 24 47, 20 degrees)")
	var S0 := _mk(false, 7, STAGE)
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
	var marked: int = 0
	var deeper: int = 0      # throws where trench.json thrown cut more than without it
	var apartDry: int = 0    # the note: against nothing dug, with stayDown off
	var total: int = 0
	for tier in range(4):
		var w: float = 0.0
		var d: float = 0.0
		var got: int = 0
		var landed: float = 0.0
		var looks: Dictionary = {}
		for spot in spots:
			var on_: Dictionary = _throw(spot[0], spot[1], force[tier], float(tier + 1), "full")
			var shallow: Dictionary = _throw(spot[0], spot[1], force[tier], float(tier + 1), "shallow")
			if not on_.skid:
				print("    tier %d spot %.0f: no skid (ended '%s' in %d ticks)" % [tier + 1, spot[0], on_.how, on_.ticks])
				continue
			total += 1
			got += 1
			cutting += 1 if on_.depth > 0.0 else 0
			landed += on_.force
			looks[on_.touch] = int(looks.get(on_.touch, 0)) + 1
			w += 2.0 * on_.half / BH
			d += on_.depth / BH
			marked += 1 if on_.marked else 0
			deeper += 1 if on_.added > shallow.added + 1.0 else 0
			var at: int = _parts(on_, shallow)
			if at >= 0:
				parted += 1
				print("    tier %d spot %.0f: parts from the run without the deeper end at tick %d (%d ticks against %d)" % [tier + 1, spot[0], at, on_.ticks, shallow.ticks])
			var low: Dictionary = _throw(spot[0], spot[1], force[tier], float(tier + 1), "full", 0, false)
			var none: Dictionary = _throw(spot[0], spot[1], force[tier], float(tier + 1), "dry", 0, false)
			var atDry: int = _parts(low, none)
			if atDry >= 0:
				apartDry += 1
				print("    note: tier %d spot %.0f, stayDown off: parts from the undug run at tick %d (%d ticks against %d)" % [tier + 1, spot[0], atDry, low.ticks, none.ticks])
		size.append([w / maxi(got, 1), d / maxi(got, 1), got])
		print("    tier %d: %d skids, mean width %.1f bh depth %.1f bh (table %.1f x %.1f)" % [tier + 1, got, size[tier][0], size[tier][1], table[tier][0], table[tier][1]])
		print("      landed with force %.1f (the table is for %.1f); ground touched %s" % [landed / maxi(got, 1), force[tier], str(looks)])
	if total < 30 or cutting == 0:
		row("TH-5", "INVALID", "%d skids, %d of them cut" % [total, cutting])
		row("TH-6", "INVALID", "control: the trench-on runs must cut (%d of %d did)" % [cutting, total])
		return
	# No verdict yet: the figures above are the deepest and widest cut anywhere, the row asks for mid-length; a body staged at a table force lands
	# with less; and the open stretches are not rock or soil.
	row("TH-5", "INVALID", "not judged: the staged bodies do not land with the table's force or on its ground (figures above are information)")
	print("    note (not a pass line): with stayDown off, %d of %d skids part from the undug run" % [apartDry, total])
	if marked < total or deeper == 0:
		row("TH-6", "INVALID", "control: %d of %d bodies marked as thrown, the deeper end cut more in %d" % [marked, total, deeper])
	else:
		row("TH-6", "PASS" if parted == 0 else "FAIL", "%d of %d skids part from the run with trench.json thrown off (every tick, 0.5 units); the deeper end cut more in %d" % [parted, total, deeper])


## The first tick at which two runs differ (place, speed, state or length), or -1.
func _parts(one: Dictionary, two: Dictionary) -> int:
	for t in range(maxi(one.track.size(), two.track.size())):
		if t >= one.track.size() or t >= two.track.size():
			return t
		var a: Array = one.track[t]
		var b: Array = two.track[t]
		if absf(SimWrap.sdx(a[0], b[0])) > 0.5 or absf(a[1] - b[1]) > 0.5 or absf(a[2] - b[2]) > 0.5 or absf(a[3] - b[3]) > 0.5 or a[4] != b[4]:
			return t
	return -1


func case_th19() -> void:
	print("  TH-19 (the heap past the stop, ten spots, tiers 1 to 4)")
	var S0 := _mk(false, 7, STAGE)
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
			var r: Dictionary = _throw(spot[0], spot[1], force[tier], float(tier + 1), "full")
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
		row("TH-19", "INVALID", "only %d skids on rock or soil (%d spots)" % [n, spots.size()])
	else:
		row("TH-19", "PASS" if good == n else "FAIL", "%d of %d heaps within 20%% of the ruled height" % [good, n])


func case_th7() -> void:
	print("  TH-7 (60 ticks after the stop; a throw that comes down from a hop is listed and not judged)")
	var S0 := _mk(false, 7, STAGE)
	var spots: Array = _spots(S0, 16)
	SimCore.dispose(S0)
	var n: int = 0
	var good: int = 0
	var dug: int = 0
	for spot in spots:
		var r: Dictionary = _throw(spot[0], spot[1], 24.0, 3.0, "full", 60)
		if not r.skid:
			continue
		if r.lastHigh > 0.5:
			print("    spot %.0f: came down from %.1f bh up, not judged (%d grooves left, depth %.2f bh)" % [spot[0], r.lastHigh, r.records, r.depth / BH])
			continue
		n += 1
		dug += 1 if r.behind > 0.1 * BH else 0
		# The trench slopes up to level under him (ground-that-breaks.md 1.9, "All the way to the body"): no more than 0.1 bh there, nor ahead.
		var ok_: bool = absf(r.off) <= 1.0 and r.floorCut <= 0.1 * BH and r.ahead <= 0.1 * BH and r.state != "launched"
		good += 1 if ok_ else 0
		print("    spot %.0f: %.1f off the ground, cut %.2f bh under him, %.2f ahead at most, %.2f three behind, state %s, moved %.0f%s" % [spot[0], r.off, r.floorCut / BH, r.ahead / BH, r.behind / BH, r.state, r.moved, "" if ok_ else "   <- NO"])
	if n < 8:
		row("TH-7", "INVALID", "only %d skids (%d spots)" % [n, spots.size()])
	elif dug < n:
		row("TH-7", "INVALID", "control: only %d of %d have a trench three body heights behind them" % [dug, n])
	else:
		row("TH-7", "PASS" if good == n else "FAIL", "%d of %d bodies stand on level ground at their trench's end, nothing dug ahead (all %d dug behind)" % [good, n, dug])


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
	if not T.data().has("thrown"):
		print("THROW ROWS: INVALID (trench.json has no thrown: World's trench-to-the-body is not in this tree)")
		end_check(1)
		return
	print("  staged on planet %d; trench on, plow %s, thrown %s, stayDown %s" % [STAGE, str(WorldContact.plowOn()), str(T.data().thrown.get("enabled", false)), str(T.data().get("stayDown", false))])
	for c in want:
		call("case_" + c)
	T.setOn(false)
	print("THROW ROWS: %s" % ", ".join(verdicts))
	end_check(0 if failed == 0 else 1)
