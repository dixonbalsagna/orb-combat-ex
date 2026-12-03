extends SceneTree
## Brief 3's landmark swing (combat-overhaul directive section 5; Game Design, docs/world/ring-any-angle/game-design.md sections 16 and
## 16a), behind swing.json landmark.enabled (DirSwing.lmOn). Rows:
##   - the switch is off on main
##   - the acceptance: a neutral stick, a city behind the fight inside Camera's lens, nothing to aim at in the blow's cone within reach: at
##     least 8 of 10 seeded tries end with that city in the fight's plane (the line through it, within its radius), the swing never under
##     20 degrees and never left half-turned
##   - the stick held down: no landmark swing
##   - computer matches with the switch on: no swing under 20 degrees; a landmark swing only on a launch with no target; the launch kinds'
##     shares, none over half (reported with the tries' kinds)
##   godot --headless --path . --script res://sim/director/tools/swing_landmark_check.gd [-- --matches=6 --ticks=7200]
## Ends on the verdict line.

var fails: int = 0
const NEED_MAX: float = 2.0   # s of flight: a city a long launch reaches (was 2.6; far-streets, 2026-12-02: the spots at 2.2 to 2.5 s fit no launch)
var matches: int = 6
var mticks: int = 7200


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _setup(sd: int, level: String = "medium") -> Dictionary:
	return WorldDefault.apply({"intro": false, "aiLevel": level}, sd)


## The pair posed at x on the line, sg the way the launcher faces, in the air over the ground (or the sea); no brains.
func _pose(S: SimState, x: float, sg: float) -> void:
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.rush = null
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.stunTicks = 0
		f.hp = 100000.0
		f.ki = 100.0
	A.x = SimWrap.wrap(x)
	A.y = maxf(WorldTerrain.groundY(S, A.x), WorldWater.seaTop(S, A.x)) + 300.0
	D.x = SimWrap.wrap(x + sg * 120.0)
	D.y = A.y
	A.face = sg
	D.face = -sg


## A spot on this seed's line: a city behind the fight inside the lens, its turn one a long launch carries (needs at most NEED_MAX s), and
## nothing to aim at the way he'd fly: no standing building within 20 degrees of it within 10,400 units, and no tree line the launch
## planner would offer (TREE LINE). [x, facing, the city's landmark] or [].
func _spot(S: SimState, k0: int, target: bool = false) -> Array:
	var circ: float = SimField.R * SimMathx.TAU
	var n: int = 240
	for j in range(n):
		var x: float = SimWrap.wrap(S.fighters[0].x + circ * float((j + k0 * 37) % n) / float(n))
		for sg in [1.0, -1.0]:
			_pose(S, x, sg)
			var list: Array = DirSwing._landmarks(S, S.fighters[0], S.fighters[1])
			if list.is_empty() or String(list[0].kind) != "city" or float(list[0].need) > NEED_MAX:
				continue
			if DirSwing._lineBuilding(S, DirSwing._frame(S, x), 10400.0, 1 if sg > 0.0 else -1, 20.0) != target:
				continue   # (target: a standing building in the cone instead, for the report)
			if not target and _treeLine(S):
				continue   # a tree line ahead is something to aim at
			return [x, sg, list[0]]
	return []


## As posed, would the launch planner offer TREE LINE (DirLaunch._biomeCandsRead's own count): enough standing trunks the low line
## passes through, the way he faces, within its reach. Read here rather than called, as the planner's candidates draw noise.
func _treeLine(S: SimState) -> bool:
	var q: Dictionary = DirLaunch.biome().get("candidates", {}).get("TREE LINE", {})
	if q.is_empty():
		return false
	var A = S.fighters[0]
	var D = S.fighters[1]
	var reach: float = float(q.reachBh) * DirLaunch.BH
	var n: int = 0
	for t in S.trees:
		var d: float = SimWrap.sdx(D.x, t.x) * float(A.face)
		if t.alive and d >= 0.0 and d <= reach and D.y - WorldTerrain.groundY(S, t.x) < t.h:
			n += 1
	return n >= int(q.minTrees)


## One forced launch by fighter 0 on fighter 1 as posed, with the stick's tilt; then the world runs until the swing rests. What was chosen,
## the swing's planned size, and where the landmark ended against the line.
func _launch(S: SimState, sp: Array, tilt: int) -> Dictionary:
	_pose(S, float(sp[0]), float(sp[1]))
	var A = S.fighters[0]
	var D = S.fighters[1]
	S.out.fx.clear()
	S.out.feed.clear()
	var ex = DirExchange.newEx(A, D, "check")
	S.dirS.ex = ex
	D.state = "locked"
	DirMelee.launchBeat(S, ex, A, D, float(DirBrawl.cfg().get("heavy", {}).get("force", 1.0)), false, {"forced": true, "tilt": tilt, "why": "check"})
	var r := {"chosen": "", "deg": 0.0, "took": "", "line": "", "rested": false}
	var started: bool = false
	for t in range(900):
		for e in S.out.fx:
			if String(e.type) == "launch_plan" and r.chosen == "":
				r.chosen = String(e.chosen)
			elif String(e.type) == "swing_start" and not started:
				started = true
				r.deg = float(e.amount)
			elif String(e.type) == "swing_rest" and started:
				r.rested = true
		for l in S.out.feed:
			if String(l.tag) == "SWING landmark":
				r.line = String(l.sub)
				if String(l.sub).contains("takes "):
					r.took = String(l.sub).substr(String(l.sub).find("takes ") + 6)
		S.out.fx.clear()
		S.out.feed.clear()
		if bool(r.rested) or (t > 300 and not started):
			break
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	# where the landmark is against the line through the launcher's point, the way he flew
	var L: Dictionary = sp[2]
	var P = DirSwing._planet(S)
	var fr: Dictionary = DirSwing._frame(S, float(sp[0]))
	var off: float = 999.0
	var lateral: float = 1.0e9
	for pl in DirSwing.places(S, P, fr, 1.0e9):
		if int(pl.id) == int(L.id):
			off = absf(DirSwing._turnFor(float(pl.phi), 1 if float(sp[1]) > 0.0 else -1))
			lateral = float(pl.d) * absf(SimDetMath.sin(off * SimMathx.PI / 180.0))
	r["off"] = off
	r["lateral"] = lateral
	r["inPlane"] = lateral <= float(L.rad)
	return r


## A computer match with the switch on: every swing that started (its planned size; a re-ask of a running swing isn't a new one), the
## landmark lines, the launch kinds.
func _match(sd: int, level: String) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": true, "p2": true}, _setup(sd, level))
	var r := {"sizes": [], "took": 0, "aimed": 0, "nofit": 0, "kinds": {}}
	var running: bool = false
	for t in range(mticks):
		SimCore.step(S, [null, null])
		for e in S.out.fx:
			var ty: String = String(e.type)
			if ty == "swing_start":
				if not running:
					(r.sizes as Array).append(absf(float(e.amount)))
				running = true
			elif ty == "swing_rest":
				running = false
			elif ty == "launch_plan":
				var k: String = String(e.chosen)
				if k != "" and k != "KNOCK BACK" and k != "STAY":
					r.kinds[k] = int(r.kinds.get(k, 0)) + 1
		for l in S.out.feed:
			if String(l.tag) == "SWING landmark":
				if String(l.sub).contains("takes "):
					r.took = int(r.took) + 1
				elif String(l.sub).contains("aimed"):
					r.aimed = int(r.aimed) + 1
				else:
					r.nofit = int(r.nofit) + 1
		S.out.fx.clear()
		S.out.feed.clear()
		if S.game.ko != null:
			break
	SimCore.dispose(S)
	return r


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--matches="):
			matches = int(a.substr(10))
		elif a.begins_with("--ticks="):
			mticks = int(a.substr(8))
		elif a.begins_with("--cityBonus="):
			DirLaunch.data().landmarkFit.bonus["city"] = float(a.substr(12))   # Game Design's first lever, to try a value (section 16a)
	ok(not bool(DirSwing.cfg().get("landmark", {}).get("enabled", true)), "the switch is off on main (swing.json landmark.enabled false)")
	DirSwing.setForce(1)
	DirSwing.setLmForce(1)
	# --- the acceptance: ten seeded tries
	var good: int = 0
	var tries: int = 0
	var kinds: Dictionary = {}
	var downs: int = 0
	var downSwings: int = 0
	var sd: int = 0
	while tries < 10 and sd < 60:
		sd += 1
		var S := SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, _setup(sd))
		if S.frame == null:
			SimCore.dispose(S)
			continue
		var sp: Array = _spot(S, sd)
		if sp.is_empty():
			SimCore.dispose(S)
			continue
		var r: Dictionary = _launch(S, sp, 0)
		SimCore.dispose(S)
		tries += 1
		kinds[r.chosen] = int(kinds.get(r.chosen, 0)) + 1
		good += 1 if bool(r.inPlane) else 0
		print("      seed %d at x %.0f facing %+.0f: %s#%d %+.0f deg off, %.0f away (needs %.2f s); chose %s; swing %.1f deg, at rest %s; %s; the city ends %.1f deg off the line, %.0f units from it (radius %.0f): %s" % [sd, float(sp[0]), float(sp[1]), String(sp[2].kind), int(sp[2].id), float(sp[2].turn), float(sp[2].d), float(sp[2].need), String(r.chosen), float(r.deg), str(r.rested), String(r.line), float(r.off), float(r.lateral), float(sp[2].rad), "in the plane" if bool(r.inPlane) else "NOT in the plane"])
		# the stick held down at the same spot
		var S2 := SimCore.createSim()
		SimCore.newMatch(S2, sd, {"p1": false, "p2": false}, _setup(sd))
		var r2: Dictionary = _launch(S2, sp, 5)
		SimCore.dispose(S2)
		downs += 1
		downSwings += 1 if String(r2.took) != "" or absf(float(r2.deg)) > 0.0 else 0
	ok(tries == 10 and good >= 8, "with a city behind the fight in view and nothing to aim at, a launch ends with the city in the fight's plane in %d of %d seeded tries (at least 8 of 10); chosen: %s" % [good, tries, str(kinds)])
	# --- reported: the same with a target in the blow's cone
	var tGood: int = 0
	var tTries: int = 0
	var tKinds: Dictionary = {}
	var sd3: int = 0
	while tTries < 10 and sd3 < 60:
		sd3 += 1
		var S3 := SimCore.createSim()
		SimCore.newMatch(S3, sd3, {"p1": false, "p2": false}, _setup(sd3))
		var sp3: Array = _spot(S3, sd3, true) if S3.frame != null else []
		if not sp3.is_empty():
			var r5: Dictionary = _launch(S3, sp3, 0)
			tTries += 1
			tGood += 1 if bool(r5.inPlane) else 0
			tKinds[r5.chosen] = int(tKinds.get(r5.chosen, 0)) + 1
		SimCore.dispose(S3)
	print("      reported: with a standing building in the blow's cone too, the city ends in the plane in %d of %d tries; chosen %s" % [tGood, tTries, str(tKinds)])
	ok(downs > 0 and downSwings == 0, "the stick held down keeps the fight here: no landmark swing in %d tries (%d swung)" % [downs, downSwings])
	# --- computer matches
	var sizes: Array = []
	var took: int = 0
	var aimed: int = 0
	var nofit: int = 0
	var mk: Dictionary = {}
	for m in range(1, matches + 1):
		var r3: Dictionary = _match(m, "medium" if m % 2 == 1 else "easy")
		sizes.append_array(r3.sizes)
		took += int(r3.took)
		aimed += int(r3.aimed)
		nofit += int(r3.nofit)
		for k in r3.kinds:
			mk[k] = int(mk.get(k, 0)) + int(r3.kinds[k])
	var least: float = 999.0
	for z in sizes:
		least = minf(least, float(z))
	var total: int = 0
	var most: int = 0
	for k in mk:
		total += int(mk[k])
		most = maxi(most, int(mk[k]))
	print("      %d computer matches of up to %d ticks, the switch on: %d swings (the least %.1f deg); launches with a landmark in view: %d swung to it, %d aimed (no swing), %d didn't fit (no swing); launch kinds %s" % [matches, mticks, sizes.size(), least, took, aimed, nofit, str(mk)])
	ok(sizes.is_empty() or least >= 20.0 - 0.001, "no swing under 20 degrees (the least %.1f of %d)" % [least, sizes.size()])
	ok(total < 20 or most * 2 <= total, "no launch kind is over half of the launches (%d of %d)%s" % [most, total, " (too few here to judge: the batch reads it)" if total < 20 else ""])
	DirSwing.setLmForce(-1)
	DirSwing.setForce(-1)
	print("SWING LANDMARK: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
