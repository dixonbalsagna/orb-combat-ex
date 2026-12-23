extends SceneTree
## The first throw of a match on each of the 12 planets (the Executive Producer, 22 December 2026): the match as the game sets it up (the planet, World's baked start, the two entrance craters dug), a rival who does nothing where they
## stand, the right stick toward at the top stage, from either side of them, at tiers 1 to 4. One JSON line each ("T "): how far they slid, what ended it, the trench, and how far the ring turned.
##   copy into a tree's sim/director/tools/, set that tree to Orb's state, then:
##   godot --headless --path . --script res://sim/director/tools/first_throw.gd -- [--planets=1,2] [--tiers=1,2,3,4] [--trace=1] [--intro=skip|play|flat] [--off=N]
## --intro: skip, the entrance's end state as the game leaves it (the default); play, the entrance played out as the game does; flat, no entrance and no craters. --off: the rival stands this many bh further from the thrower's own start than the match puts them.
## --dish=R,D,K,ramp (needs SimIntro.dishShape, a scratch line: docs/combat/the-throw.md section 9): the entrance craters as dishes R units across the radius and D deep, their rim K of the depth high; ramp 0 takes them off the
## list the lip rule reads (leave.rimLift), so they are ground like any other. --energy=E: today's bowl at that energy.
## --arms=game,try with --try=<script>:<static>=<value> (several with commas; a data key is <script>:data/thrown/enabled=false, read through the script's data()): the same throws as the game is and with those statics set, so a cure is judged throw against throw.
## over and under: how far above and below the ground as drawn the body was while it still counted as sliding (bh), and for how many ticks by more than half a bh; still: of the ticks under, those the hit-stop held them there; dugIn: ticks a tumble, which cuts no trench, was more than a quarter of a bh under; rest: how far off the ground they are 90 ticks after it ended.
## deep3: the trench's depth 3 bh before the body, once it has stopped (bh), look3 the ground there, at3 how far before the body the reading really is, air3 whether the body was in the air over that spot (then nothing cut it), need3 Game Design's end size for that tier and ground.
## bare and dug: stretches [from, to] along the slide, from 4 bh past the touch to 3 bh before the stop and leaving out half a bh either side of a take-off or a landing: ground the body touched with less than a fifth of the end size (thin: less than half), and ground it flew over with more than a fifth of it (dugDeep: more than half). hops: [left at, landed at, tumbling when it left].
## under0: the trench's depth at the last spot the body touched, where it should be level.
## The trench is read from the planet's store of marks at the planet points the body passed, never at strip x: the ring may turn during a throw (World's finding, the same day).

const BH: float = 75.0


var dish: PackedFloat64Array = PackedFloat64Array()
var tries: Array = []   # [script, name, the value tried, the game's own]
const STEP: float = 0.25   # bh between two readings of the trench along the slide
const END: Array = [0.5, 0.7, 0.9, 1.2]   # Game Design's end size, bh deep on rock and soil (ground-that-breaks.md section 1.9)


func _init() -> void:
	var tiers: PackedStringArray = _arg("tiers", "1,2,3,4").split(",")
	for t in _arg("try", "").split(",", false):
		var kv: PackedStringArray = t.substr(t.rfind(":") + 1).split("=")
		tries.append([load(t.substr(0, t.rfind(":"))), kv[0], str_to_var(kv[1]), null])
	for want in _arg("dish", "").split("/"):   # several dishes in one run: a/b/c
		dish = PackedFloat64Array() if want == "" else PackedFloat64Array(Array(want.split(",")).map(func(v): return float(v)))
		for p in _arg("planets", "1,2,3,4,5,6,7,8,9,10,11,12").split(","):
			for side in ["on", "back"]:
				for t in tiers:
					for arm in _arg("arms", "game").split(","):
						var o: Dictionary = _one(int(p), side, int(t), arm == "try")
						o["dish"] = want
						o["arm"] = arm
						print("T " + JSON.stringify(o))
	print("FIRST THROW: done")
	quit(0)


## The entrance craters this run asks for, set on the sim's own statics (loaded first, so the file's numbers don't come back over them).
func _entrance() -> void:
	SimIntro._ensure()
	if _arg("energy", "") != "":
		SimIntro.craterE = float(_arg("energy", "1.5"))
	if dish.is_empty():
		return
	var e: float = pow(dish[0] / WorldCrater.R_BASE, 2.0)
	var today: float = dish[0] * WorldCrater.DEPTH_RATIO   # a bowl of this radius as the game digs it: its depth and its rim
	var t: float = clampf((e - WorldCrater.RIM_E_LOW) / (WorldCrater.RIM_E_HIGH - WorldCrater.RIM_E_LOW), 0.0, 1.0)
	var rim: float = minf(today * lerpf(WorldCrater.RIM_VOL_LOW, WorldCrater.RIM_VOL_HIGH, t * t * (3.0 - 2.0 * t)) * WorldCrater.RIM_H_PER_VOL, WorldCrater.RIM_DEPTH_MAX * today)
	SimIntro.craterE = e
	var sc: GDScript = load("res://sim/core/intro.gd")
	sc.set("dishShape", PackedFloat64Array([1.0, dish[1] / today, dish[2] * dish[1] / rim, 1.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0]))
	assert(sc.get("dishShape") != null, "this tree has no SimIntro.dishShape")


func _arg(name_: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name_ + "="):
			return a.substr(name_.length() + 3)
	return d


func _word(dir: int, start: bool, release: bool, held: bool, lvl: int) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = start
	i.rsRelease = release
	i.rsHeld = held
	i.rsDir = dir
	i.rsLevel = lvl
	return i


## The line's own axis: it moves by exactly as much as the ring turns, whatever point it turns about.
func _axis(S: SimState) -> Array:
	if S.frame == null:
		return []
	var f = S.frame
	return [f.ty * f.pz - f.tz * f.py, f.tz * f.px - f.tx * f.pz, f.tx * f.py - f.ty * f.px]


func _turn(a: Array, b: Array) -> float:
	if a.is_empty() or b.is_empty():
		return 0.0
	var cx: float = a[1] * b[2] - a[2] * b[1]
	var cy: float = a[2] * b[0] - a[0] * b[2]
	var cz: float = a[0] * b[1] - a[1] * b[0]
	return rad_to_deg(atan2(sqrt(cx * cx + cy * cy + cz * cz), a[0] * b[0] + a[1] * b[1] + a[2] * b[2]))


func _slope(S: SimState, x: float, d: float, bh: float) -> float:
	return rad_to_deg(atan((WorldTerrain.groundY(S, SimWrap.wrap(x + d * bh * BH)) - WorldTerrain.groundY(S, x)) / (bh * BH)))


func _arm(on: bool) -> void:
	for t in tries:
		var v = type_convert(t[2], typeof(t[3])) if on else t[3]
		if "/" in t[1]:
			_table(t)[t[1].get_slice("/", t[1].get_slice_count("/") - 1)] = v
		else:
			t[0].set(t[1], v)
		assert(_peek(t) == v, "not set: " + t[1])


## The dictionary a data key sits in, looked up each time (the match may have loaded the file again).
func _table(t: Array) -> Dictionary:
	var at: Dictionary = t[0].call(t[1].get_slice("/", 0))
	for k in range(1, t[1].get_slice_count("/") - 1):
		at = at[t[1].get_slice("/", k)]
	return at


func _peek(t: Array):
	return _table(t).get(t[1].get_slice("/", t[1].get_slice_count("/") - 1)) if "/" in t[1] else t[0].get(t[1])


## How deep the ground lies under the ground around it (bh): the trench, and a crater's bowl where the trench runs through one (there it is cut from the ground around, not from the bowl's floor).
func _depth(S: SimState, qx: float, qy: float, qz: float) -> float:
	var p: PackedFloat64Array = WorldStore.parts(S, qx, qy, qz)
	return (absf(p[1]) + maxf(0.0, -p[3] - p[4])) / BH


## A cut made 3 bh behind the body lies on the line as it is then. If the line has turned since the body passed, that is beside its track: aside, how far at most (bh); asideBh, along how much of the slide by more than 1 bh;
## aside3, at the stop; seen3, the depth 3 bh behind the body on the line as it is at the stop (deep3 is where the body really passed);
## seenBh, from there back along that line, how far the trench goes on at half the end size or more.
func _aside(S: SimState, r: Dictionary, ways: Array, behind: Array) -> void:
	var most: float = 0.0
	var long: float = 0.0
	var side: float = 0.0
	var was: float = 0.0
	var j: int = 0
	for b in behind:
		if b[0] < 0.0:
			continue
		while j + 1 < ways.size() and absf(ways[j + 1][0] - b[0]) <= absf(ways[j][0] - b[0]):
			j += 1
		var k: int = j   # between the two ticks round that distance
		if ways[j][0] < b[0] and j + 1 < ways.size():
			k = j + 1
		elif j > 0:
			k = j - 1
		var u: float = 0.0 if absf(ways[k][0] - ways[j][0]) < 1.0e-6 else clampf((b[0] - ways[j][0]) / (ways[k][0] - ways[j][0]), 0.0, 1.0)
		var dx: float = lerpf(ways[j][1], ways[k][1], u) - b[1]
		var dy: float = lerpf(ways[j][2], ways[k][2], u) - b[2]
		var dz: float = lerpf(ways[j][3], ways[k][3], u) - b[3]
		side = sqrt(dx * dx + dy * dy + dz * dz) * SimField.R / BH
		most = maxf(most, side)
		if side > 1.0:
			long += maxf(0.0, b[0] - was)
		was = b[0]
	r["aside"] = snappedf(most, 0.1)
	r["asideBh"] = snappedf(long, 0.1)
	r["aside3"] = snappedf(side, 0.1)
	if not behind.is_empty():
		r["seen3"] = snappedf(_depth(S, behind[-1][1], behind[-1][2], behind[-1][3]), 0.01)


## Adds a reading to the last stretch, or starts a new one.
func _span(list: Array, at: float) -> void:
	if not list.is_empty() and absf(at - list[-1][1]) <= 1.5 * STEP:
		list[-1][1] = snappedf(at, 0.01)
	else:
		list.append([snappedf(at - STEP, 0.01), snappedf(at, 0.01)])


func _need(look: String, tier: int) -> float:
	var g: Array = WorldTrench.data().ground.get(look, [1.0, 1.0, 9.0])
	return minf(END[tier - 1] * float(g[1]), float(g[2]))


func _one(planet: int, side: String, tier: int, tried: bool = false) -> Dictionary:
	var how: String = _arg("intro", "skip")
	var su: Dictionary = {"horde": false, "intro": {"play": true} if how == "play" else (false if how == "flat" else "skip"), "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "medium"}
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	var S: SimState = SimCore.createSim()
	_entrance()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	for t in tries:   # read once, when the first match has loaded the data
		if t[3] == null:
			t[3] = _peek(t)
			assert(t[3] != null, "no static " + t[1])
	_arm(tried)
	var dug: Array = []
	for c in S.craters:
		dug.append([snappedf(c.r, 1.0), snappedf(c.depth, 0.1), snappedf(c.rim, 0.1)])
	if dish.size() > 3 and dish[3] == 0.0:
		S.craters.clear()
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.ki = 100.0
		f.hp = 100000.0
	var none := SimIntent.new()
	for _k in range(1200):
		if S.intro == null or S.intro.left <= 0:
			break
		SimCore.step(S, [none, none])
		S.out.fx.clear(); S.out.feed.clear()
	A.tier = tier
	A.power = 50.0
	var on: float = 1.0 if SimWrap.sdx(A.x, D.x) >= 0.0 else -1.0
	var gap: float = absf(SimWrap.sdx(A.x, D.x)) / BH
	var d: float = on if side == "on" else -on
	D.x = SimWrap.wrap(D.x + on * float(_arg("off", "0")) * BH)
	A.x = SimWrap.wrap(D.x - d * 58.0)
	A.y = WorldTerrain.groundY(S, A.x, A.z)
	D.y = WorldTerrain.groundY(S, D.x, D.z)
	var r: Dictionary = {"planet": planet, "start": "none" if st.is_empty() else ("two" if st.two else "one"), "side": side, "tier": tier, "gap": snappedf(gap, 0.1), "fam": "", "plan": "", "how": "", "v": 0.0, "len": 0.0, "bounces": 0,
		"hits": [], "wet": 0, "offMost": 0, "offHigh": 0.0, "dug": dug, "slope2": 0.0, "slope20": 0.0, "turnHold": 0.0, "turn": 0.0, "turnAfter": 0.0, "over": 0.0, "under": 0.0, "overT": 0, "underT": 0, "still": 0, "dugIn": 0, "causes": {}}
	for _k in range(10):
		SimCore.step(S, [none, none])
		S.out.fx.clear(); S.out.feed.clear()
	var ax: Array = _axis(S)
	var dir: int = SimStrikeRead.RIGHT if d > 0.0 else SimStrikeRead.LEFT
	var held: int = 0
	var top: int = 0
	var gone := false
	for _k in range(420):
		var w: SimIntent = none
		if not gone and (top >= 6 or held >= 300):
			w = _word(dir, false, true, false, int(DirStick._reader().level_at(held)))
			gone = true
			r["held"] = held
			r["up"] = snappedf((D.y - WorldTerrain.groundY(S, D.x, D.z)) / BH, 0.01)
		elif not gone:
			w = _word(dir, held == 0, false, true, int(DirStick._reader().level_at(held)))
			held += 1
		A.ki = 100.0
		SimCore.step(S, [w, none])
		var a1: Array = _axis(S)
		_note(r, "turnHold", ax, a1, S)
		ax = a1
		if not gone and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 and DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT):
			top += 1
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "stick_full_send":
				r.fam = String(e.source)
			if String(e.type) == "launch_plan" and int(e.target) == 1:
				r.plan = String(e.chosen)
		S.out.fx.clear(); S.out.feed.clear()
		if D.state == "launched":
			break
	if D.state != "launched":
		r.how = "NOT SENT"
		_arm(false)
		SimCore.dispose(S)
		return r
	r.slope2 = snappedf(_slope(S, D.x, d, 2.0), 0.1)
	r.slope20 = snappedf(_slope(S, D.x, d, 20.0), 0.1)
	var n0: int = S.storeN
	var path: Array = []   # each tick on the ground: [bh slid, planet point, ground]
	var ways: Array = []   # ... and every tick from the first touch, in the air too
	var behind: Array = []
	var tx: float = NAN
	var off: int = 0
	var was: float = NAN
	var trace: bool = _arg("trace", "0") == "1"
	for k in range(900):
		var v0: float = D.slide
		var b0: float = D.bounces
		SimCore.step(S, [none, none])
		var a2: Array = _axis(S)
		_note(r, "turn", ax, a2, S)
		ax = a2
		for e in S.out.fx:
			var ty: String = String(e.type)
			if trace and e.get("actor") != null and int(e.actor) == 1:
				print("   +%d %s %s x %.0f v %.0f" % [k, ty, str(e.get("kind")), D.x, D.slide])
			if ty == "journey_end" and int(e.actor) == 1:
				r.how = String(e.kind)
				r.v = snappedf(v0, 1.0)
			elif ty == "building_hit" and int(e.actor) == 1:
				r.hits.append("building at %.0f" % (0.0 if is_nan(tx) else absf(SimWrap.sdx(tx, D.x)) / BH))
			elif ty in ["splash", "skim"] and (e.get("actor") == null or int(e.actor) == 1):
				r.hits.append("%s at %.0f" % [ty, 0.0 if is_nan(tx) else absf(SimWrap.sdx(tx, D.x)) / BH])
		S.out.fx.clear(); S.out.feed.clear()
		if D.state != "launched":
			r["end"] = String(D.state)
			break
		if D.bounces > b0:
			r.bounces += 1
		if WorldTerrain.seaAt(S, D.x) or WorldWater.surfaceAt(S, D.x) > WorldTerrain.groundY(S, D.x) + 1.0:
			r.wet += 1
		if D.slide > 0.0:
			if is_nan(tx):
				tx = D.x
				r["air"] = k
				r["lands"] = snappedf(D.slide, 1.0)
			off = 0
			var h: float = (D.y - WorldTerrain.groundY(S, D.x, D.z)) / BH
			r.over = maxf(r.over, snappedf(h, 0.01))
			r.under = maxf(r.under, snappedf(-h, 0.01))
			r.overT += 1 if h > 0.5 else 0
			r.underT += 1 if h < -0.5 else 0
			r.still += 1 if h < -0.5 and D.x == was else 0
			r.dugIn += 1 if h < -0.25 and D.tumbleT >= 0 else 0
			was = D.x
			if S.frame != null:
				SimField.pointIn(S.frame, D.x)
				path.append([absf(SimWrap.sdx(tx, D.x)) / BH, SimField.ox, SimField.oy, SimField.oz, WorldContact.lookAt(S, D.x)])
				ways.append(path[-1] + [false, D.tumbleT >= 0])
				SimField.pointIn(S.frame, SimWrap.wrap(D.x - d * 3.0 * BH))   # the spot 3 bh behind the body on the line as it is now
				behind.append([ways[-1][0] - 3.0, SimField.ox, SimField.oy, SimField.oz])
		elif not is_nan(tx):
			if S.frame != null:
				SimField.pointIn(S.frame, D.x)
				ways.append([absf(SimWrap.sdx(tx, D.x)) / BH, SimField.ox, SimField.oy, SimField.oz, WorldContact.lookAt(S, D.x), true, false])
			off += 1
			r.offMost = maxi(r.offMost, off)
			r.offHigh = maxf(r.offHigh, snappedf((D.y - WorldTerrain.groundY(S, D.x, D.z)) / BH, 0.01))
	r.len = 0.0 if is_nan(tx) else snappedf(absf(SimWrap.sdx(tx, D.x)) / BH, 0.1)
	_trench(S, r, n0, path, ways)
	_aside(S, r, ways, behind)
	var back: float = 3.0
	while S.frame != null and back < r.len:
		var xb: float = SimWrap.wrap(D.x - d * back * BH)
		SimField.pointIn(S.frame, xb)
		if _depth(S, SimField.ox, SimField.oy, SimField.oz) < 0.5 * _need(WorldContact.lookAt(S, xb), tier):
			break
		back += STEP
	r["seenBh"] = snappedf(back - 3.0, 0.1)
	for _k in range(90):
		SimCore.step(S, [none, none])
		S.out.fx.clear(); S.out.feed.clear()
		var a3: Array = _axis(S)
		_note(r, "turnAfter", ax, a3, S)
		ax = a3
	r["rest"] = [String(D.state), snappedf((D.y - WorldTerrain.groundY(S, D.x, D.z)) / BH, 0.01)]
	_arm(false)
	SimCore.dispose(S)
	return r


func _note(r: Dictionary, key: String, a: Array, b: Array, S: SimState) -> void:
	var t: float = _turn(a, b)
	if t > 0.001:
		r[key] = snappedf(float(r[key]) + t, 0.001)
		var c: String = key + ":" + (String(S.swing.cause) if S.swing != null else "?")
		r.causes[c] = snappedf(float(r.causes.get(c, 0.0)) + t, 0.001)


## The trench: its length over the planet from the pieces this throw cut (their own ends), and its depth where the body passed (the deepest groove of the store there).
func _trench(S: SimState, r: Dictionary, n0: int, path: Array, ways: Array) -> void:
	var long: float = 0.0
	var pieces: int = 0
	var most: float = 0.0
	for k in range(n0, S.storeN):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) != WorldStore.KIND_TRENCH or S.store[o + 8] <= SimConst.COL + 0.5:   # a roll's furrow is one column wide: not the trench
			continue
		pieces += 1
		most = maxf(most, S.store[o + 7])
		var dx: float = S.store[o + 1] - S.store[o + 4]
		var dy: float = S.store[o + 2] - S.store[o + 5]
		var dz: float = S.store[o + 3] - S.store[o + 6]
		long += 2.0 * asin(minf(1.0, sqrt(dx * dx + dy * dy + dz * dz) * 0.5)) * SimField.R / BH
	r["pieces"] = pieces
	var gap: float = 0.0   # undug ground between the end of a piece and the nearest later piece's start, most (bh): over 0, the trench is in pieces
	var step: float = 0.0   # the same between their middles: how far the trench steps aside
	for k in range(n0, S.storeN):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) != WorldStore.KIND_TRENCH or S.store[o + 8] <= SimConst.COL + 0.5:
			continue
		var clear: float = INF
		var mid: float = INF
		for j in range(k + 1, S.storeN):
			var q: int = j * WorldStore.STRIDE
			if int(S.store[q]) != WorldStore.KIND_TRENCH or S.store[q + 8] <= SimConst.COL + 0.5:
				continue
			var ex: float = S.store[o + 4] - S.store[q + 1]
			var ey: float = S.store[o + 5] - S.store[q + 2]
			var ez: float = S.store[o + 6] - S.store[q + 3]
			var apart: float = sqrt(ex * ex + ey * ey + ez * ez) * SimField.R
			mid = minf(mid, apart)
			clear = minf(clear, apart - S.store[o + 8] - S.store[q + 8])
		if clear < INF:
			gap = maxf(gap, clear / BH)
			step = maxf(step, mid / BH)
	r["gap3"] = snappedf(gap, 0.01)
	r["step3"] = snappedf(step, 0.01)
	r["trench"] = snappedf(long, 0.1)
	r["deepest"] = snappedf(most / BH, 0.01)
	var at: Array = []
	var looks: Array = []
	for q in path:
		if looks.is_empty() or looks[-1][0] != q[4]:
			looks.append([q[4], snappedf(q[0], 0.1)])
	for share in [0.1, 0.25, 0.5, 0.75, 0.95]:
		var best: Array = []
		for q in path:
			if best.is_empty() or absf(q[0] - share * r.len) < absf(best[0] - share * r.len):
				best = q
		if not best.is_empty():
			at.append(snappedf(absf(WorldStore.parts(S, best[1], best[2], best[3])[1]) / BH, 0.01))
	var three: Array = []   # Game Design's row 27b: 3 bh before the body, not where the trench ends
	for q in ways:
		if three.is_empty() or absf(r.len - 3.0 - q[0]) < absf(r.len - 3.0 - three[0]):
			three = q
	if r.len > 3.0 and not three.is_empty():
		r["deep3"] = snappedf(_depth(S, three[1], three[2], three[3]), 0.01)
		r["look3"] = three[4]
		r["at3"] = snappedf(r.len - three[0], 0.1)
		r["air3"] = three[5]
		r["need3"] = snappedf(_need(three[4], r.tier), 0.01)
	var hops: Array = []
	for i in range(1, ways.size()):
		if ways[i][5] and not ways[i - 1][5]:
			hops.append([snappedf(ways[i - 1][0], 0.01), -1.0, ways[i - 1][6]])
		elif ways[i - 1][5] and not ways[i][5] and not hops.is_empty():
			hops[-1][1] = snappedf(ways[i][0], 0.01)
	var bare: Array = []   # [from, to] along the slide
	var thin: Array = []
	var dug: Array = []
	var dugDeep: Array = []
	for i in range(1, ways.size()):   # between two ticks too: at full speed they are over a body height apart
		var a: Array = ways[i - 1]
		var b: Array = ways[i]
		var n: int = maxi(1, ceili(absf(b[0] - a[0]) / STEP))
		for k in range(1, n + 1):
			var u: float = float(k) / float(n)
			var at_: float = lerpf(a[0], b[0], u)
			if at_ < 4.0 or at_ > r.len - 3.0 or hops.any(func(h): return absf(at_ - h[0]) <= 0.5 or absf(at_ - h[1]) <= 0.5):
				continue
			var q: Array = [lerpf(a[1], b[1], u), lerpf(a[2], b[2], u), lerpf(a[3], b[3], u)]
			var w: float = sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2])
			var part: float = (absf(WorldStore.parts(S, q[0] / w, q[1] / w, q[2] / w)[1]) / BH if a[5] or b[5] else _depth(S, q[0] / w, q[1] / w, q[2] / w)) / _need(b[4], r.tier)
			if a[5] or b[5]:
				if part > 0.2:
					_span(dug, at_)
				if part > 0.5:
					_span(dugDeep, at_)
			else:
				if part < 0.2:
					_span(bare, at_)
				if part < 0.5:
					_span(thin, at_)
	r["bare"] = bare
	r["thin"] = thin
	r["dug"] = dug
	r["dugDeep"] = dugDeep
	r["hops"] = hops
	if not ways.is_empty():
		r["under0"] = snappedf(absf(WorldStore.parts(S, ways[-1][1], ways[-1][2], ways[-1][3])[1]) / BH, 0.01)
	r["deep"] = at   # bh deep at a tenth, a quarter, half, three quarters and all but the end of the slide
	r["ground"] = looks
