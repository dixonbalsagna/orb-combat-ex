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
## --chase=none,tap,fly: what the thrower does from the release on. none, nothing (the default); tap, X until the chase starts, and nothing after; fly, the stick held at them and sprinting. A chase that catches the body mid-slide sends it on,
## which ends the throw read here: how CAUGHT, and caught how far along the slide. turn: how far the ring turned from the send on; turnRest, from 10 ticks after the release on (its ease: Game Design's
## docs/world/ring-any-angle/game-design.md section 17); turnSlide, the same but no sooner than the first touch. Both stop short of the tick the body stops or is caught, which ends the hold. sentAfter: ticks from the release to the send.
## The trench's readings are trench_read.gd's, copied beside this file; its head says what each is.

const Trench = preload("trench_read.gd")
const BH: float = 75.0


var dish: PackedFloat64Array = PackedFloat64Array()
var tries: Array = []   # [script, name, the value tried, the game's own]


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
					for chase in _arg("chase", "none").split(","):
						for arm in _arg("arms", "game").split(","):
							var o: Dictionary = _one(int(p), side, int(t), arm == "try", chase)
							o["dish"] = want
							o["arm"] = arm
							o["chase"] = chase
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


func _one(planet: int, side: String, tier: int, tried: bool = false, chase: String = "none") -> Dictionary:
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
		"hits": [], "wet": 0, "offMost": 0, "offHigh": 0.0, "dug": dug, "slope2": 0.0, "slope20": 0.0, "turnHold": 0.0, "turn": 0.0, "turnAfter": 0.0, "turnSlide": 0.0, "turnRest": 0.0, "over": 0.0, "under": 0.0, "overT": 0, "underT": 0, "still": 0, "dugIn": 0, "causes": {}}
	for _k in range(10):
		SimCore.step(S, [none, none])
		S.out.fx.clear(); S.out.feed.clear()
	var ax: Array = _axis(S)
	var dir: int = SimStrikeRead.RIGHT if d > 0.0 else SimStrikeRead.LEFT
	var held: int = 0
	var top: int = 0
	var gone := false
	var since: int = 0   # ticks since the release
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
		since += 1 if gone else 0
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
	r["sentAfter"] = since
	var n0: int = S.storeN
	var read := Trench.new()
	var n1: int = D.launchN
	var started := false
	var tx: float = NAN
	var off: int = 0
	var was: float = NAN
	var trace: bool = _arg("trace", "0") == "1"
	for k in range(900):
		var v0: float = D.slide
		var b0: float = D.bounces
		SimCore.step(S, [_chase(chase, k, d, started), none])
		var a2: Array = _axis(S)
		_note(r, "turn", ax, a2, S)
		since += 1
		if since > Trench.EASE and D.launchN == n1 and D.state == "launched":
			r.turnRest += _turn(ax, a2)
			r.turnSlide += 0.0 if is_nan(tx) else _turn(ax, a2)
		ax = a2
		for e in S.out.fx:
			var ty: String = String(e.type)
			if trace and e.get("actor") != null and int(e.actor) == 1:
				print("   +%d %s %s x %.0f v %.0f" % [k, ty, str(e.get("kind")), D.x, D.slide])
			if ty == "cue" and String(e.kind) == "chase" and int(e.actor) == 0:
				started = true
				r["chased"] = r.get("chased", []) + ["%s +%d" % [e.text, k]]
			if ty == "journey_end" and int(e.actor) == 1:
				r.how = String(e.kind)
				r.v = snappedf(v0, 1.0)
			elif ty == "building_hit" and int(e.actor) == 1:
				r.hits.append("building at %.0f" % (0.0 if is_nan(tx) else absf(SimWrap.sdx(tx, D.x)) / BH))
			elif ty in ["splash", "skim"] and (e.get("actor") == null or int(e.actor) == 1):
				r.hits.append("%s at %.0f" % [ty, 0.0 if is_nan(tx) else absf(SimWrap.sdx(tx, D.x)) / BH])
		S.out.fx.clear(); S.out.feed.clear()
		if D.launchN != n1:   # the thrower's chase caught them: this throw's trench is as long as it gets
			r.how = "CAUGHT"
			r["caught"] = -1.0 if read.ways.is_empty() else snappedf(read.ways[-1][0], 0.1)
			r["caughtAir"] = not read.ways.is_empty() and read.ways[-1][5]
			break
		if D.state != "launched":
			r["end"] = String(D.state)
			break
		read.tick(S, D, d)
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
		elif not is_nan(tx):
			off += 1
			r.offMost = maxi(r.offMost, off)
			r.offHigh = maxf(r.offHigh, snappedf((D.y - WorldTerrain.groundY(S, D.x, D.z)) / BH, 0.01))
	r.turnRest = snappedf(r.turnRest, 0.001)
	r.turnSlide = snappedf(r.turnSlide, 0.001)
	read.done(S, r, n0, d, tier, null if r.how == "CAUGHT" else D)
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


## What the thrower does k ticks after the send.
func _chase(how: String, k: int, d: float, started: bool) -> SimIntent:
	var i := SimIntent.new()
	if how == "tap" and not started and k % 12 == 0:   # tapped again until it takes
		i.light = true
	elif how == "fly":
		i.mx = d
		i.sprint = true
	return i


func _note(r: Dictionary, key: String, a: Array, b: Array, S: SimState) -> void:
	var t: float = _turn(a, b)
	if t > 0.001:
		r[key] = snappedf(float(r[key]) + t, 0.001)
		var c: String = key + ":" + (String(S.swing.cause) if S.swing != null else "?")
		r.causes[c] = snappedf(float(r.causes.get(c, 0.0)) + t, 0.001)
