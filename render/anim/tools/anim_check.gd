extends SceneTree
## Animation check (slice A1, docs/animation/pose-pipeline.md sections 8.6 and 10). Real AI matches run through the full
## scene, one tick per frame, on the templates' dynamic profile:
## 1. the gameplay hash is the same with the mannequin on and off, for both timing styles (render only);
## 2. no bone rotation is ever NaN;
## 3. timing fidelity: on the frame of every blow's contact the solved pose is the contact key (max angle error);
## 4. strikes and reactions actually play (counts), and every part came from a known key set;
## 5. (A2) the contact solve runs and the striking limb ends within 2 units of the defender on average; the per-part mix is a fourth mode;
## 6. nothing under render/anim/ assigns to the sim state S (a static scan).
##   godot --path . --script res://render/anim/tools/anim_check.gd [-- --seeds=4,12345 --ticks=4200 --part=1/3]
## `--part=i/n` runs that share of the sections (see SECTIONS), `--set=push` the short list (see SETS), and `--parts-selftest` proves the shares are the whole, with no match played.

const DT := 1.0 / 60.0

var seeds: Array = [4, 12345]
var max_ticks: int = 4200
var main: Node
var report_out: String = ""
var report: Dictionary = {"runs": [], "sections": []}
var part_i: int = 0
var part_n: int = 0   # 0: the whole check
var set_name: String = ""   # --set=<name>: a short list from SETS
var fails: Array = []
var checks: int = 0
var _press_default: bool = true   # RenderAnim.press_styles as the run started (the shipped default, unless a flag on the command line changed it): the tests that end by restoring it restore this


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(s): return int(s))
		elif a.begins_with("--ticks="):
			max_ticks = int(a.substr(8))
		elif a.begins_with("--report="):
			report_out = a.substr(9)
		elif a.begins_with("--set="):
			set_name = a.substr(6)
			if not SETS.has(set_name):
				print("ANIM CHECK: no set named %s" % set_name)
				quit(2)
				return
		elif a.begins_with("--part="):
			var pt: PackedStringArray = a.substr(7).split("/")
			part_i = int(pt[0])
			part_n = int(pt[1]) if pt.size() == 2 else 0
			if part_n < 1 or part_i < 1 or part_i > part_n:
				print("ANIM CHECK: --part=i/n wants 1 <= i <= n, got %s" % a.substr(7))
				quit(2)
				return
	if OS.get_cmdline_user_args().has("--parts-selftest"):
		_parts_selftest.call_deferred()
		return
	RenderAnim.is_enabled()   # reads --press-styles and --no-press-styles
	_press_default = RenderAnim.press_styles
	DirData.templatesProfile = "dynamic"
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


## A test that stages a body "on the ground" at y = 0 stages a hovering one: the match is a planet and the tests' x (500 to 1900) is deep sea whose bed is 2,633 units under y = 0, and the checks that read the
## body's own stance (the press-tick anticipation, the lunge's crouch, the styles, the medium wind, the energy reach) were set on that hovering body. A fighter in play mostly STANDS, and with the water family's
## floor on far more (a free fighter's floor in the ring's own water is its surface less his feet), and a standing stance is lower and leans (the head 11 units ahead of the pelvis against 4, the pelvis at 32
## against 37), so what a layer adds to it reads differently. These checks run on a standing body, `_standing`: his feet on the sim's own floor (`WorldWater.floorAt`, the ground with the floor off). Every other
## test keeps the y = 0 it had.
var _standing: bool = false

func _stage_y(S: SimState, x: float) -> float:
	return WorldWater.floorAt(S, x) if _standing else 0.0


## GW1a pins (docs/animation/pending/gw1a-pins/README.md). Main's data now carries the 9 November switches, and seven of these tests stage a body or a hold by hand on the way the game played BEFORE one of them: each of those
## tests holds that one switch OFF for its own run and puts it back after (an in-place edit of the loaded row or the tools' own setter, never a data file), and says why here. The ON path is covered by its own rows
## (the water floor's ON path is `_test_water_stance`; the flight strikes' own rows wait in the flight-strikes park; the grapple director ON has no row here, it is read in live matches and by the grip clips).
##   water floor (`WorldFill.setFloor`): the slope row digs a crater and the follow-through and solve-carry rows hold a body at y = 0 over deep sea, and each measures the motion of a body on dry ground or in the air. With the
##   floor ON (and water v2's fill and the director's water on with it: any one of the three off puts the row right again) the crater is flooded and the sea is a floor, so that body stands on the water (the slope row's ankles are
##   a water depth off the ground, the others' pelvis steps are the standing body's), another stance than the rows were written for.
##   grapple director (`grapple.enabled` in data/director/interrupts.json, `DirGrapple.on`): the grip-feed and grip-throw rows feed a hold into `AnimFighter._feed_from` BY HAND (the seam the tests have) while the sim
##   holds no grapple; with the director ON the live feed (`AnimFighter._feed`) runs every frame, reads "no grapple" from `DirGrapple.now` and ends the hold the test just fed, so no stage ever shows.
##   flight strikes (`DirZip.setFsForce`): the zip-view rows start a plain zip by `DirZip.start` and an AI exit; with flight strikes ON the zip is the one grammar of paths read from the left stick and the staged exit
##   is not the path's, so every exit comes out "home".
##   globe ground (`RenderTileGround.on`, the default since Orb's decision 3 of 2026-11-13): the water-stance row picks a sea cell out of `S.water`, and on the globe ground the match is a planet slice whose `S.water` is all zero
##   (the sea lives in the tile field), so the row finds no water and stands nobody on it. It runs on the strip ground, the world it reads the sim's water from; the globe ground's own stance on water is `_test_water_stance_globe` and `tools/water_tile_check.gd`.
##   the default world (`WorldDefault`, GW1b): once a match with no planet plays planet 7, the strip ground alone is not the hand-made world, so the same pin holds the arena too (`WorldDefault.setForTest`) and gives the mode back after.
func _pin_floor_off() -> bool:
	var was: bool = WorldFill.floorOn()
	WorldFill.setFloor(false)
	return was


func _pin_floor_restore(was: bool) -> void:
	WorldFill.setFloor(was)


func _pin_grapple_off() -> bool:
	var g: Dictionary = DirGrapple.cfg()
	var was: bool = bool(g.get("enabled", false))
	g["enabled"] = false
	return was


func _pin_grapple_restore(was: bool) -> void:
	DirGrapple.cfg()["enabled"] = was


func _pin_flight_strikes_off() -> int:
	DirZip.setFsForce(0)
	return -1


func _pin_flight_strikes_restore(was: int) -> void:
	DirZip.setFsForce(was)


func _pin_strip_ground() -> Array:
	var was: Array = [RenderTileGround.on, WorldDefault.mode(), WorldDefault.K_RANDOM]
	RenderTileGround.on = false
	WorldDefault.setForTest("arena", false)   # GW1b: a match with no planet plays planet 7 (data/biomes/world.json mode); the hand-made arena is the world that has S.water
	return was


func _pin_strip_ground_restore(was: Array) -> void:
	RenderTileGround.on = bool(was[0])
	WorldDefault.setForTest(String(was[1]), bool(was[2]))


func _test_slope() -> void:
	var pin := _pin_floor_off()
	_test_slope_run()
	_pin_floor_restore(pin)


func _test_follow_through() -> void:
	var pin := _pin_floor_off()
	_test_follow_through_run()
	_pin_floor_restore(pin)


func _test_solve_carry() -> void:
	var pin := _pin_floor_off()
	_test_solve_carry_run()
	_pin_floor_restore(pin)


func _test_grip_feed() -> void:
	var pin := _pin_grapple_off()
	_test_grip_feed_run()
	_pin_grapple_restore(pin)


func _test_grip_throw() -> void:
	var pin := _pin_grapple_off()
	_test_grip_throw_run()
	_pin_grapple_restore(pin)


func _test_zip_view() -> void:
	var pin := _pin_flight_strikes_off()
	_test_zip_view_run()
	_pin_flight_strikes_restore(pin)


func _test_water_stance() -> void:
	var pin := _pin_strip_ground()
	_test_water_stance_run()
	_pin_strip_ground_restore(pin)


## Window 9b pin (docs/animation/pending/w9b-anim-pins/README.md). World's opening band (data/biomes/planet.json touchClear, touchReach) now opens the default match at a town's edge, and the tests that stage bodies by hand were
## written on the opening before it. At the town's edge their y = 0 is 146 units INSIDE the ground (it was 307 over the sea), the ground 60 units along from a seat is 100 higher, and a pack body is still flying at up to 2,000 a
## second when a scene catches it. Seven rows failed on that, and others passed on a buried body. So every test after the seeded matches runs on the opening it was written on (in memory, never the data file); the seeded matches keep
## the shipped opening. Not WorldPin.oldOpening (touchClear 0): the horde rows are newer than that opening and two of them fail on it.
const PIN_OPENING := {"touchClear": 4876.0, "touchReach": 6600.0}

func _pin_opening() -> void:
	for k in PIN_OPENING:
		WorldPlanet.cfg()[k] = PIN_OPENING[k]
	WorldPlanet.forget()   # planets are memoised by seed and copy the data when made


func _expect(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails.append(what)


func _scan_writes() -> void:
	var re := RegEx.new()
	re.compile("(^|[^\\w.])(S|f|ex)\\.[\\w.\\[\\]]+\\s*([+\\-*/]?=)[^=]")
	var d := DirAccess.open("res://render/anim")
	var n := 0
	for fn in d.get_files():
		if not fn.ends_with(".gd"):
			continue
		var lines: PackedStringArray = FileAccess.get_file_as_string("res://render/anim/" + fn).split("\n")
		for i in range(lines.size()):
			var l: String = lines[i].strip_edges()
			if l.begins_with("#") or l.begins_with("##"):
				continue
			n += 1
			_expect(re.search(l) == null, "%s:%d assigns to the sim state: %s" % [fn, i + 1, l])
	print("static scan: %d code lines in render/anim/ read the sim and never assign to it" % n)


## The defensive and clash beats on a stub exchange (no match needed, so a parry is forced): each layer must pull the
## pose toward its own key and leave the fighters it is not for alone.
func _test_beats() -> void:
	var beats: Array = [
		{"op": "wind", "t": 0.0, "args": {}},
		{"op": "strike", "t": 0.3, "args": {"a": "A"}},
		{"op": "slip", "t": 1.0, "args": {}},
		{"op": "dodge", "t": 1.5, "args": {}},
		{"op": "guardBreak", "t": 2.0, "args": {}},
		{"op": "clashWave", "t": 2.5, "args": {}},
		{"op": "dodge", "t": 3.0, "args": {"side": "cross", "dur": 0.15}},
	]
	# [role, cancel, time, the pose that must come, true if it must come]
	var cases: Array = [
		["D", false, 0.25, "def.parry_ready", true], ["A", false, 0.25, "def.parry_ready", false],
		["D", true, 0.34, "def.parry", true], ["A", true, 0.34, "react.rebuff", true],
		["D", false, 1.1, "def.slip", true], ["A", false, 1.1, "def.slip", false],
		["D", false, 1.6, "def.blink_in", true], ["A", false, 1.6, "def.blink_in", false],
		["D", false, 3.04, "def.hop", true], ["D", false, 3.12, "def.drop", true], ["A", false, 3.04, "def.hop", false],
		["D", false, 2.1, "def.guard_break", true], ["A", false, 2.1, "def.guard_break", false],
		["D", false, 2.6, "clash.push", true], ["A", false, 2.6, "clash.push", true],
		["D", false, 3.6, "def.parry_ready", false],
	]
	for c in cases:
		var af := AnimFighter.new(0)
		af._beat_layers({"beats": beats, "cancel": c[1]}, c[0], 0.0, c[2])
		var key: AnimPose = AnimData.pose(c[3])
		var before := 0.0
		var after := 0.0
		for i in range(AnimRig.N):
			before += Quaternion.IDENTITY.angle_to(key.q[i])
			after += af.q[i].angle_to(key.q[i])
		if c[4]:
			_expect(after < before * 0.6, "beat test: %s at %.2f s (cancel %s, role %s) did not pull toward %s (%.2f of %.2f)" % [c[0], c[2], c[1], c[0], c[3], after, before])
		else:
			_expect(after > before * 0.99, "beat test: role %s at %.2f s moved toward %s though the beat is not its own" % [c[0], c[2], c[3]])
	print("beat test: %d cases on a stub exchange (parry forced)" % cases.size())


## The transformation's three beats, in each version, without a match: the gather compresses, the break is exactly the break
## pose on its first tick, the settle holds the settle pose, and the last tick is back on the base pose.
func _test_form() -> void:
	var n := 0
	for v in ["full", "short", "live"]:
		var spec: Dictionary = AnimData.forms[v]
		var g: int = int(spec.gather)
		var b: int = int(spec["break"])
		var tot: int = g + b + int(spec.settle)
		var poses: Dictionary = {}
		for k in AnimData.form_poses:
			poses[k] = AnimData.pose(String(AnimData.form_poses[k]))
		var base: AnimPose = AnimData.pose("stance.aggressive")
		var steps: Array = [["gather", float(g - 1)], ["break", float(g) + 0.5], ["settle", float(g + b) + minf(float(spec.hold) * 0.5, 4.0) + 1.0]]
		for st in steps:
			var af := AnimFighter.new(0)
			af._base = base.q.duplicate()
			af._base_hips = base.hips
			af._base_curl = base.curl
			for i in range(AnimRig.N):
				af.q[i] = base.q[i]
			af.hips = base.hips
			af._form_pose(spec, st[1], v == "live")
			var key: AnimPose = poses[st[0]]
			var d_base := 0.0
			var d_after := 0.0
			for i in range(AnimRig.N):
				d_base += base.q[i].angle_to(key.q[i])
				d_after += af.q[i].angle_to(key.q[i])
			var tol: float = 0.05 if st[0] == "break" else (0.7 if (st[0] == "gather" and v == "live") else 0.45)
			_expect(d_after <= d_base * tol + 0.001, "form test: %s %s beat at tick %.1f is %.2f from its pose (the base is %.2f)" % [v, st[0], st[1], d_after, d_base])
			n += 1
		var af2 := AnimFighter.new(0)
		af2._base = base.q.duplicate()
		af2._base_hips = base.hips
		af2._base_curl = base.curl
		af2._form_pose(spec, float(tot) - 0.5, v == "live")
		var back := 0.0
		for i in range(AnimRig.N):
			back += af2.q[i].angle_to(base.q[i])
		_expect(back < 0.3, "form test: %s ends %.2f rad from the base pose" % [v, back])
		n += 1
	print("form test: %d checks (full, short, live: gather, break, settle, end)" % n)


## Battle damage on a real match, the wear set by hand on a fresh one (a test: this match's hash is not compared): fighter 0 has
## both arms and both legs broken, fighter 1 is worn and then fresh. The broken arm must hang when no blow is being thrown, no
## blow may use the broken limb, the stance must sag toward the brink and the worn fighter must breathe harder than the fresh one.
func _test_wounds() -> void:
	# Every part is a controlled case that cannot depend on how a live match plays (the sim changes under it: launches, embeds, skids): a match is started only for
	# the fighters' records, and the animation is driven directly.
	var live_was: bool = RenderAnim.wave1_live
	RenderAnim.wave1_live = false
	RenderAnim.enabled = true
	RenderAnim.style_override = ""
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	for i in range(30):
		main.frame(DT)
	var a = S.fighters[0]
	var b = S.fighters[1]
	var at: int = int(a.wd.stageAt[2])
	a.wear = [0, 0, at, at]
	a.stage = [0, 0, 3, 3]
	b.wear = [0, int(at * 0.85), 0, 0]
	b.stage = [0, 2, 0, 0]
	var s2: int = AnimRig.index["spine_2"]
	# 1. a broken arm hangs: a fighter standing calm (no blow, no sequence, no ragdoll) with his right or left arm broken, over a second of sim time
	var hang_n := 0
	var hang_ok := 0
	for slot_i in [0, 1]:
		var afa := AnimFighter.new(slot_i)
		afa._wound_read(a)
		var limp: AnimPose = AnimData.pose("wound.arm_limp", not afa._hang_right)
		var fo: int = AnimRig.index["forearm_" + ("r" if afa._hang_right else "l")]
		var stub: Dictionary = {"state": "free", "vx": 0.0}
		for tk in range(60):
			afa.q = AnimData.pose("stance.aggressive").q.duplicate()
			afa.hips = AnimData.pose("stance.aggressive").hips
			afa._part = ""
			afa._wound_limbs(stub, float(tk) * DT)
			hang_n += 1
			if afa.q[fo].angle_to(limp.q[fo]) < 0.3:
				hang_ok += 1
	_expect(hang_n > 0 and hang_ok == hang_n, "wound test: the broken arm hung on %d of %d calm frames" % [hang_ok, hang_n])
	# 3. a fighter at the brink is drawn toward the sagging stance more than a fresh one: the same fighter, the same state, only the sim's brink progress differs
	var sag0: AnimPose = AnimData.pose("wound.sag")
	var dists: Array = []
	for brink in [1.0, 0.0]:
		var afb := AnimFighter.new(1)
		b.state = "free"
		afb._wound_read(b)
		afb._brinkp = brink
		afb._tq = AnimPose.identity_q()
		afb._bkey = -1   # rebuild the target now
		afb._bkey2 = -1
		afb._target_base(S, b, S.T)
		var dw := 0.0
		for nm0 in ["spine_1", "spine_2", "head", "pelvis"]:
			var i0: int = AnimRig.index[nm0]
			dw += afb._tq[i0].angle_to(sag0.q[i0])
		dists.append(dw)
	var d_worn: float = dists[0]
	var d_fresh: float = dists[1]
	_expect(d_worn < d_fresh * 0.9, "wound test: the stance did not sag toward the brink (%.3f against %.3f)" % [d_worn, d_fresh])
	# 2. no blow uses a broken limb: one match, and only if it threw blows with the arm broken (counted when it did; the number must be 0)
	var afm: AnimFighter = RenderAnim.fighter(S, a)
	for i in range(600):
		main.frame(DT)
	_expect(int(afm.debug["wound_bad"]) == 0, "wound test: %d blows used a broken limb (of %d)" % [afm.debug["wound_bad"], afm.debug["wound_strikes"]])
	# the breath of a worn fighter against a fresh one, in a controlled setup (the same fighter, the same four seconds, only the wear differs):
	# a live match plays differently whenever the sim changes, so the chest of whoever happened to be standing in it is not a measure
	b.state = "free"
	var ranges: Array = []
	for wear_b in [[0, int(at * 0.85), 0, 0], [0, 0, 0, 0]]:
		b.wear = wear_b
		b.stage = [0, 2, 0, 0] if int(wear_b[1]) > 0 else [0, 0, 0, 0]
		var afc := AnimFighter.new(1)
		afc._wound_read(b)
		var lo_c := 9.0
		var hi_c := -9.0
		for tk in range(240):
			afc.q = AnimPose.identity_q()
			afc._wear_motion(b, float(tk) * DT)
			var angc: float = afc.q[s2].angle_to(Quaternion.IDENTITY)
			lo_c = minf(lo_c, angc)
			hi_c = maxf(hi_c, angc)
		ranges.append(hi_c - lo_c)
	_expect(float(ranges[0]) > float(ranges[1]) * 1.2, "wound test: the worn fighter's chest moves %.3f, the fresh one's %.3f" % [ranges[0], ranges[1]])
	print("wound test: broken arm hung on %d of %d calm frames, %d blows by the broken limb, stance sag %.3f against %.3f fresh, chest range worn %.3f fresh %.3f (controlled)" % [hang_ok, hang_n, afm.debug["wound_bad"], d_worn, d_fresh, ranges[0], ranges[1]])
	RenderAnim.wave1_live = live_was


## A broken arm hangs heavy while the body is thrown about: with the same kicks, a broken arm swings a third as far as the good one beside it.
func _test_heavy_arm() -> void:
	var swing: Array = []
	for broken in [false, true]:
		var af := AnimFighter.new(0)
		af._arm_broken = broken
		af._hang_right = true
		af._rd.reset()
		for i in range(AnimRagdoll.N):
			af._rd.th[i] = 0.5
		var q1: Array[Quaternion] = AnimPose.identity_q()
		af._rd.apply(q1, 1.0, af._rd_scale())
		var ix: Dictionary = AnimRig.index
		swing.append([q1[ix["upper_arm_r"]].angle_to(Quaternion.IDENTITY), q1[ix["upper_arm_l"]].angle_to(Quaternion.IDENTITY)])
	_expect(float(swing[1][0]) < float(swing[0][0]) * 0.5 and absf(float(swing[1][1]) - float(swing[0][1])) < 0.001, "heavy arm test: the broken arm swings %.2f against %.2f (the good arm %.2f and %.2f)" % [swing[1][0], swing[0][0], swing[1][1], swing[0][1]])
	print("heavy arm test: a broken arm swings %.2f rad where the same arm unbroken swings %.2f; the good arm is untouched" % [swing[1][0], swing[0][0]])


## The flight lead (docs/animation/pose-pipeline.md 9.23, GB-006): a fast launched body that has stopped tumbling flies head first along its velocity whatever angle the
## spin left it at, and is let go when the launch ends; a fighter carried fast by position (a knockback) with his head against the way he goes is stood up to the tilt cap.
func _test_flight_lead() -> void:
	_expect(not AnimData.flight.is_empty() and AnimData.flight.has("tilt"), "flight lead test: data/anim/flight.json did not load")
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	var f = S.fighters[0]
	var saved_on: bool = RenderAnim.flight_lead
	var base: AnimPose = AnimData.pose("stance.aggressive")
	var lead_on: float = 0.0
	var lead_off: float = 0.0
	var left_over: float = 1.0
	for on in [true, false]:
		RenderAnim.flight_lead = on
		var af := AnimFighter.new(0)
		af.vface = 1.0
		f.state = "launched"
		f.slide = 0.0
		f.vx = -900.0
		f.vy = 300.0
		f.rot = 2.6   # turned over: the head on the far side
		f.spin = 0.4
		for k in range(45):
			af.q = base.q.duplicate()
			af.hips = base.hips
			af.root_off = Vector3.ZERO
			f.rot += f.spin / 60.0
			af._lead_layer(S, f, 1.0 / 60.0)
		AnimPose.fk(af.q, af.hips, af.gq, af.gp)
		var ax: Vector3 = af.gp[AnimRig.index["head"]] - af.gp[AnimRig.index["pelvis"]]
		var c: float = cos(-f.rot)
		var sn: float = sin(-f.rot)
		var w := Vector2(ax.x * c - ax.y * sn, ax.x * sn + ax.y * c).normalized()
		var d: float = w.dot(Vector2(f.vx, f.vy).normalized())
		if on:
			lead_on = d
			# the launch ends: the turn is let go
			f.state = "free"
			f.vx = 0.0
			f.vy = 0.0
			f.rot = 0.0
			f.spin = 0.0
			for k in range(90):
				af.q = base.q.duplicate()
				af.hips = base.hips
				af.root_off = Vector3.ZERO
				af._lead_layer(S, f, 1.0 / 60.0)
			left_over = absf(af._lead_d)
		else:
			lead_off = d
	RenderAnim.flight_lead = saved_on
	_expect(lead_on > 0.9 and lead_off < 0.5, "flight lead test: the head leads %.2f with the lead on (want over 0.9) and %.2f with it off (want under 0.5: the sim's own angle)" % [lead_on, lead_off])
	_expect(left_over < 0.01, "flight lead test: the turn was not let go after the launch (%.3f rad left)" % left_over)
	# a knockback carries him back by position with his head toward the blow: the folded body is stood up to the tilt cap
	var fold: AnimPose = AnimData.pose("move.sprint")   # head forward, body level: the worst case
	var ak := AnimFighter.new(0)
	ak.vface = 1.0
	f.state = "locked"
	f.slide = 0.0
	f.rot = 0.0
	f.spin = 0.0
	f.x = 1000.0
	f.y = _stage_y(S, f.x)
	var tilt_ok: float = 99.0
	for k in range(30):
		S.tick += 1
		f.x -= 9.0   # backward, 540 u/s, while the pose leans forward
		ak.q = fold.q.duplicate()
		ak.hips = fold.hips
		ak.root_off = Vector3.ZERO
		ak._lead_layer(S, f, 1.0 / 60.0)
	AnimPose.fk(ak.q, ak.hips, ak.gq, ak.gp)
	var kx: Vector3 = ak.gp[AnimRig.index["head"]] - ak.gp[AnimRig.index["pelvis"]]
	tilt_ok = absf(rad_to_deg(atan2(kx.x, kx.y)))
	_expect(tilt_ok < 45.0, "flight lead test: a body laid out against a knockback was only stood up to %.0f degrees of tilt (want under 45)" % tilt_ok)
	print("flight lead test: head leads %.2f along the velocity (the sim's own angle %.2f), let go after the launch, a knockback fold stood up to %.0f degrees" % [lead_on, lead_off, tilt_ok])
	f.state = "free"

## The zip's pitch against the flight lead (AnimZip._off_the_feet): a rush that backs out and down is pitched after the lead has stood the body up, and tipped it back onto its feet. With the cap the body
## stays at the lead's tilt; a head-first dive, a climb and a launched body are drawn exactly as without it.
func _test_zip_lead_cap() -> void:
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	var f = S.fighters[0]
	var saved: bool = RenderAnim.zip_lead_cap
	var fold: AnimPose = AnimData.pose("move.sprint")   # head forward, body level
	var cap: float = float(AnimData.flight.get("tilt", 35.0))
	var cases := [["backing down", -12.0, -11.0, "free"], ["diving forward", 12.0, -11.0, "free"], ["climbing forward", 12.0, 11.0, "free"], ["launched", -12.0, -11.0, "launched"]]
	var read := {}
	for on in [true, false]:
		RenderAnim.zip_lead_cap = on
		for c in cases:
			var af := AnimFighter.new(0)
			af.vface = 1.0
			af.zip = {"travelling": true}
			f.state = c[3]
			f.rush = null
			f.slide = 0.0
			f.rot = 0.0
			f.spin = 0.0
			f.vx = 0.0
			f.vy = 0.0
			f.x = 1000.0
			f.y = _stage_y(S, f.x) + 600.0
			var worst: float = 0.0
			var poses: Array = []
			for k in range(20):
				S.tick += 1
				f.x += float(c[1])
				f.y += float(c[2])
				af.q = fold.q.duplicate()
				af.hips = fold.hips
				af.root_off = Vector3.ZERO
				af._lead_layer(S, f, 1.0 / 60.0)
				AnimZip.orient(af, S, f, 1.0 / 60.0)
				AnimPose.fk(af.q, af.hips, af.gq, af.gp)
				var kx: Vector3 = af.gp[AnimRig.index["head"]] - af.gp[AnimRig.index["pelvis"]]
				if k >= 6:
					worst = maxf(worst, absf(rad_to_deg(atan2(kx.x, kx.y))))
				poses.append([af.q[0], af.root_off])
			read["%s %s" % [c[0], on]] = [worst, poses]
	RenderAnim.zip_lead_cap = saved
	f.state = "free"
	var held: float = read["backing down true"][0]
	var tipped: float = read["backing down false"][0]
	_expect(held <= cap + 2.0, "zip lead cap: a body backing out and down is tilted %.0f degrees, feet leading (want the lead's %.0f at most)" % [held, cap])
	_expect(tipped > 50.0, "zip lead cap: without the cap the same rush reads %.0f degrees (want over 50: the fault this row is for is not reproduced)" % tipped)
	for name in ["diving forward", "climbing forward", "launched"]:
		_expect(str(read[name + " true"][1]) == str(read[name + " false"][1]), "zip lead cap: %s is drawn differently with the cap on" % name)
	print("zip lead cap: backing out and down %.0f degrees of tilt (without the cap %.0f); a dive, a climb and a launch the same either way" % [held, tipped])


## The launch pair live (docs/animation/pair-live.md): a roster id plays as its fighter of data/anim/fighters.json (PROTAGONIST the protagonist, RIVAL the antihero, the neutral id rival too);
## his waves are baked and his pick lists and entries built; in a real match his blows are his own key sets (pr and ph for the protagonist, w1 and rb for the rival); the energy
## cues and shots start the sequence or hold of his role; a far taunt is one of his own gestures and is cut like the shared one.
## The press styles (docs/animation/press-styles.md, RenderAnim.press_styles, default ON): each style on each launch fighter through a hand-fed
## exchange. The style layer sits on top of the contact key (a few hundredths of a radian on the spine), a styled blow is never worse
## for the joints than the plain one, the contact point is held through a tech blow's beat, VFX's hand-off (press, press_pose, press_path)
## is filled, and the flag moves no gameplay hash.
func _press_scene(S: SimState, who: String, kind: String, beats: Array) -> Dictionary:
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.id = "PROTAGONIST" if who == "protagonist" else "RIVAL"
	f1.id = "RIVAL" if who == "protagonist" else "PROTAGONIST"
	RenderAnim._fighters.clear()
	f0.x = 500.0
	f1.x = 560.0
	for f in [f0, f1]:
		f.y = _stage_y(S, f.x)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
	var ex := DirExchange.newEx(f0, f1, kind)
	ex.n = 931
	ex.tag = "CHK"
	for b in beats:
		DirExchange.schedule(ex, float(b[0]) / 60.0, "strike", {"a": "A", "dmg": float(b[3]), "piece": String(b[1]), "style": String(b[2]), "o": {"big": float(b[3]) >= 40.0}})
	S.dirS.ex = ex
	var sent: Array = []
	for _b in beats:
		sent.append(false)
	var res := {"styles": {}, "phases": {}, "viol": 0, "nan": 0, "ring": 0, "path": 0, "dx_max": 0.0, "tip_drift": 0.0}
	var tip_at_contact := Vector3.ZERO
	var have_tip := false
	var n_ticks: int = int(float(beats[beats.size() - 1][0]) + 40.0)
	for k in range(n_ticks):
		S.tick = 1000 + k
		S.T = 200.0 + float(k) / 60.0
		ex.t = float(k) / 60.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		for bi in range(beats.size()):
			if not sent[bi] and k >= int(beats[bi][0]):
				sent[bi] = true
				var de := SimState.FxEvent.new()
				de.type = "damage"
				de.victim = 1.0
				de.attacker = 0.0
				de.kind = "heavy" if float(beats[bi][3]) >= 40.0 else "light"
				de.amount = float(beats[bi][3])
				de.region = "core"
				RenderAnim.consume(S, [de])
		var af0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(af0.q[i].x) or is_nan(af0.q[i].w):
				res.nan += 1
		for stage in af0.audit:
			res.viol += (af0.audit[stage] as Array).size()
		res["ring"] = maxi(int(res.ring), af0.press_ring.size())
		res["path"] = maxi(int(res.path), af0.press_path.size())
		if not af0.press.is_empty():
			res.styles[String(af0.press.style)] = true
			res.phases[String(af0.press.phase)] = true
			if String(af0.press.phase) == "load" and int(af0.press.ordinal) == 0:
				res["load_ticks"] = maxi(int(res.get("load_ticks", 0)), int(af0.press.ticks_to_contact))
			res.dx_max = maxf(float(res.dx_max), absf(float(af0.press.dx)))
			if k == int(beats[0][0]):
				tip_at_contact = af0.socket(String(af0.press.bone))
				have_tip = true
			elif have_tip and k <= int(beats[0][0]) + 8 and String(af0.press.style) == "tech":
				res.tip_drift = maxf(float(res.tip_drift), af0.socket(String(af0.press.bone)).distance_to(tip_at_contact))
	var af: AnimFighter = RenderAnim.fighter(S, f0)
	res["err"] = float(af.debug.get("contact_err_max", 0.0))
	res["frames"] = int(af.debug.get("contact_frames", 0))
	return res


## The brawl's riposte and its stagger (docs/animation/press-styles.md section 12), against hand-staged cues (the sim sends none yet). A blocker's perfect block (or reversal) cue, the riposte cue, the blow's beat with
## `riposte` (or `reversal`, `sure`), and the stagger cue for the rival with its ticks. `solve_every` 2 solves every second tick (consume still runs every tick), to compare the ragdoll's raw state at one and two.
func _rip_scene(S: SimState, who: String, block: String, kind: String, stag_n: int, solve_every: int = 1, reduced: bool = false) -> Dictionary:
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.id = "PROTAGONIST" if who == "protagonist" else "RIVAL"
	f1.id = "RIVAL" if who == "protagonist" else "PROTAGONIST"
	RenderAnim._fighters.clear()
	RenderAnim.reduced_motion = reduced
	for f in [f0, f1]:
		f.x = 500.0 if f == f0 else 560.0
		f.y = _stage_y(S, f.x)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.stunTicks = 0
	var contact: int = 60
	var ex := DirExchange.newEx(f0, f1, "heavy" if kind == "heavy" else "light")
	ex.n = 940
	ex.tag = "LAB"
	var bargs := {"a": "A", "dmg": 66.0 if kind == "heavy" else 26.0, "piece": "strike.haymaker" if kind == "heavy" else "strike.cross", "o": {"big": kind == "heavy"}, "sure": true}
	bargs["reversal" if block == "reversal" else "riposte"] = true
	DirExchange.schedule(ex, float(contact) / 60.0, "strike", bargs)
	S.dirS.ex = ex
	var res := {"viol": 0, "nan": 0, "rip_seen": 0, "ttc_at_contact": 99, "sure": false, "press_riposte": false, "load_ttc": 99, "fade": [], "seq": {}, "seq_after": "x", "watch": -1, "err": 0.0, "cue_only": 0, "stag_id": "", "stag_dur": 0.0, "stag_fit": false, "stag_end": -1}
	var f1_seq_seen := false
	var n_ticks: int = contact + stag_n + 30
	for k in range(n_ticks):
		S.tick = 1000 + k
		S.T = 200.0 + float(k) / 60.0
		ex.t = float(k) / 60.0
		var evs: Array = []
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		evs.append(te)
		if k == 20:
			var bc := SimState.FxEvent.new()
			bc.type = "cue"
			bc.actor = 0.0
			bc.kind = block
			bc.tick = S.tick
			evs.append(bc)
		if k == 24:
			var rc := SimState.FxEvent.new()
			rc.type = "cue"
			rc.actor = 0.0
			rc.target = 1.0
			rc.kind = "riposte"
			rc.text = "heavy" if kind == "heavy" else "light"
			rc.n = contact - k
			rc.tick = S.tick
			evs.append(rc)
		if k == contact:
			var sc := SimState.FxEvent.new()
			sc.type = "cue"
			sc.actor = 1.0
			sc.target = 0.0
			sc.kind = "stagger"
			sc.text = block
			sc.n = stag_n
			sc.tick = S.tick
			evs.append(sc)
			f1.stunTicks = stag_n   # the sim's own stun: the old watch would see it
		RenderAnim.consume(S, evs)
		if k % solve_every != 0:
			continue
		var af0: AnimFighter = RenderAnim.solve(S, f0)
		var af1: AnimFighter = RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(af0.q[i].x) or is_nan(af0.q[i].w) or is_nan(af1.q[i].x) or is_nan(af1.q[i].w):
				res.nan += 1
		for stage in af0.audit:
			res.viol += (af0.audit[stage] as Array).size()
		for stage in af1.audit:
			res.viol += (af1.audit[stage] as Array).size()
		if not af0.riposte.is_empty():
			res.rip_seen += 1
			if bool(af0.riposte.get("cue", false)):
				res.cue_only += 1
			elif int(af0.riposte.ticks_to_contact) == 0:
				res.ttc_at_contact = 0
		if not af0.press.is_empty():
			res.sure = res.sure or bool(af0.press.get("sure", false))
			res.press_riposte = res.press_riposte or bool(af0.press.get("riposte", false))
			if String(af0.press.phase) == "load" and int(af0.press.ordinal) == 0:
				res.load_ttc = mini(int(res.load_ttc) if int(res.load_ttc) != 99 else 99, 99)
				res["load_first"] = maxi(int(res.get("load_first", 0)), int(af0.press.ticks_to_contact))
		if k >= contact - 8 and k <= contact + 1:
			res.fade.append(af0._rip_fade(S, f0, S.T))
		if not af1._seq.is_empty() and String(af1._seq.id).begins_with("s3.stagger_"):
			f1_seq_seen = true
			res.stag_id = String(af1._seq.id)
			res.stag_dur = float(af1._seq.dur) * 60.0
			res.stag_fit = bool(af1._seq.get("fit", false))
			res.watch = af1._stun_watch
		elif f1_seq_seen and res.stag_end < 0:
			res.stag_end = k - contact
		res["err"] = float(af0.debug.get("contact_err_max", 0.0))
	var th: Array = []
	for f in [f0, f1]:
		var a: AnimFighter = RenderAnim.fighter(S, f)
		for i in range(AnimRagdoll.N):
			th.append(a._rd.th[i])
		th.append(a._rd.out_w)
		for i in range(5):
			th.append(a._sx[i])
		th.append(a._look)
	res["th"] = th
	RenderAnim.reduced_motion = false
	return res


func _test_riposte() -> void:
	_expect(AnimData.press.has("riposte") and AnimData.press.riposte.has("windup") and AnimData.press.riposte.has("fade"), "riposte: data/anim/press_styles.json has no riposte block")
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var audit_was: bool = RenderAnim.joint_audit
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.joint_audit = true
	RenderAnim.ground_feet = false
	AnimData.ensure_fighter("PROTAGONIST")
	AnimData.ensure_fighter("RIVAL")
	var summary: Array = []
	for who in ["protagonist", "antihero"]:
		for case in [["perfect_block", "light", 20], ["perfect_block", "heavy", 40], ["reversal", "light", 20], ["reversal", "heavy", 40]]:
			var block: String = case[0]
			var kind: String = case[1]
			var n: int = case[2]
			var tag: String = "riposte %s %s %s n %d" % [who, block, kind, n]
			RenderAnim.press_styles = true
			var a: Dictionary = _rip_scene(S, who, block, kind, n)
			_expect(int(a.nan) == 0 and int(a.viol) == 0, "%s: %d NaN rotations, %d joint violations" % [tag, int(a.nan), int(a.viol)])
			_expect(int(a.rip_seen) > 5 and int(a.ttc_at_contact) == 0, "%s: the riposte was exposed for %d solves and did not reach 0 ticks to contact (%d)" % [tag, int(a.rip_seen), int(a.ttc_at_contact)])
			_expect(bool(a.press_riposte) and bool(a.sure), "%s: press.riposte %s and press.sure %s on the blow (both must be true)" % [tag, str(a.press_riposte), str(a.sure)])
			# the wind-up is cut: the blow's load phase starts at most 5 ticks (a light) or 6 (a heavy) before the contact
			_expect(int(a.get("load_first", 99)) <= (6 if kind == "heavy" else 5), "%s: the riposte winds up %d ticks ahead of its contact (the cut is %d)" % [tag, int(a.get("load_first", 99)), int(AnimData.press.riposte.windup[kind])])
			_expect(float(a.err) < 0.2, "%s: the blow is %.3f rad from its contact key" % [tag, float(a.err)])
			# the block pose fades out over the fade ticks and is gone on the contact tick
			var fd: Array = a.fade
			var mono: bool = true
			for i in range(1, fd.size()):
				mono = mono and float(fd[i]) <= float(fd[i - 1]) + 0.0001
			_expect(mono and float(fd[0]) > 0.99 and float(fd[fd.size() - 2]) < 0.01, "%s: the block's fade is %s (1 at the start of the fade, 0 on contact, never rising)" % [tag, str(fd)])
			# the stagger: the rival's step 3 stagger fitted to n, the old watch cleared, still the cue's sequence five ticks later
			var sid: String = "s3.stagger_blocked" if block == "perfect_block" else "s3.stagger_countered"
			_expect(String(a.stag_id) == sid and absf(float(a.stag_dur) - float(n)) < 0.01 and bool(a.stag_fit) and int(a.watch) == 0, "%s: stagger %s fitted %s to %.1f ticks (want %s at %d), watch %d" % [tag, String(a.stag_id), str(a.stag_fit), float(a.stag_dur), sid, n, int(a.watch)])
			_expect(int(a.stag_end) >= n - 2 and int(a.stag_end) <= n + 4, "%s: the stagger ended %d ticks after the cue (want %d)" % [tag, int(a.stag_end), n])
			summary.append("%s %s n%d: load %d ticks ahead" % [block, kind, n, int(a.get("load_first", 99))])
	# reduced motion does not shorten the stagger (it is the sim's time)
	RenderAnim.press_styles = true
	var rm: Dictionary = _rip_scene(S, "protagonist", "perfect_block", "light", 20, 1, true)
	_expect(absf(float(rm.stag_dur) - 20.0) < 0.01, "riposte: reduced motion plays the stagger for %.1f ticks (the sim's 20)" % float(rm.stag_dur))
	# the stagger cue wins over the old watch whichever comes first: a perfect_block cue after the stagger cue sets no watch (same tick)
	# one tick a frame against two: the ragdoll's raw state agrees to the same tolerance as the ragdoll test
	var r1: Dictionary = _rip_scene(S, "protagonist", "perfect_block", "heavy", 40, 1)
	var r2: Dictionary = _rip_scene(S, "protagonist", "perfect_block", "heavy", 40, 2)
	var dmax: float = 0.0
	for i in range(mini(r1.th.size(), r2.th.size())):
		dmax = maxf(dmax, absf(float(r1.th[i]) - float(r2.th[i])))
	_expect(dmax <= RD_FRAME_TOL, "riposte: the ragdoll state differs by %s between one tick a frame and two (tolerance %s)" % [str(dmax), str(RD_FRAME_TOL)])
	# the flag off: the beat plays as any blow (no cut, no press), the cue still exposes the riposte for VFX and the stagger still plays
	RenderAnim.press_styles = false
	var off: Dictionary = _rip_scene(S, "antihero", "perfect_block", "light", 20)
	_expect(not bool(off.press_riposte) and String(off.stag_id) == "s3.stagger_blocked" and int(off.rip_seen) > 5, "riposte: with the press styles off press.riposte is %s, the stagger %s, the riposte exposed for %d solves" % [str(off.press_riposte), String(off.stag_id), int(off.rip_seen)])
	RenderAnim.press_styles = styles_was
	RenderAnim.joint_audit = audit_was
	RenderAnim.ground_feet = ground_was
	S.dirS.ex = null
	print("riposte: %s; the block fades out over the data's ticks, press.sure and press.riposte exposed, the stagger fitted to n (20 and 40) for both builds, one tick a frame against two within %s" % [", ".join(summary.slice(0, 3)), str(RD_FRAME_TOL)])


## The flurry look study's three strengths (docs/animation/flurry-study.md): X light (speed), Y medium, B super, and the burst's gap rule. `contacts` are ticks; `extra` is merged into every beat (windup).
var _tier_dist: float = 60.0    # how far apart a tier scene stages the two (the closing rule's slack beyond striking distance is added to it)
var _tier_dy: float = 0.0   # how much higher than the attacker a tier scene stages the defender
var _tier_damage: bool = false   # a tier scene sends the damage event of every blow, so the defender reacts as in the study scene (the heads close on each other in a run)


func _tier_scene(S: SimState, who: String, style: String, pieces: Array, contacts: Array, extra: Dictionary = {}, kind: String = "light") -> Dictionary:
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.id = "PROTAGONIST" if who == "protagonist" else ("REFERENCE" if who == "common" else "RIVAL")   # `common`: the training dummy (data/anim/fighters.json `common`)
	f1.id = "RIVAL" if who == "protagonist" else "PROTAGONIST"
	RenderAnim._fighters.clear()
	var key: String = String(AnimData.ensure_fighter(String(f0.id)))
	AnimData.ensure_fighter(String(f1.id))
	var su_pre: String = "pu.su_" if who == "protagonist" else ("gd.su_" if who == "common" else "ru.su_")   # the super-heavy tier is parked (no fighter's wave list names it): every piece of it is findable by name
	var rc_pre: String = "pk." if who == "protagonist" else "rk."   # the energy-in-reach pieces (C2t) are parked too
	for kid in AnimData.keysets:
		if String(kid).begins_with(su_pre) or String(kid).begins_with(rc_pre):
			AnimData.pair_lists[key].by_name[String(kid).substr(3)] = String(kid)
	for pre in ["pm.", "rm."]:
		for nm2 in ["palm_rise", "back_chop", "fist_chop", "palm_heave", "gut_rise", "fist_sweep", "arm_chop", "plate_drop"]:
			if AnimData.keysets.has(pre + nm2):
				AnimData.pair_lists[key].by_name[pre + nm2] = pre + nm2
	f0.x = 500.0
	f1.x = 500.0 + _tier_dist
	for f in [f0, f1]:
		f.y = _stage_y(S, f.x)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
	f1.y += _tier_dy
	var ex := DirExchange.newEx(f0, f1, kind)
	ex.n = 970
	ex.tag = "TIER"
	for i in range(contacts.size()):
		var bargs := {"a": "A", "dmg": 20.0 if kind == "light" else 60.0, "piece": "strike." + String(pieces[i % pieces.size()]), "style": style, "o": {"big": kind == "heavy"}}
		bargs.merge(extra, true)
		if bargs.has("_hands"):
			bargs["hand"] = String((bargs["_hands"] as Array)[i % (bargs["_hands"] as Array).size()])   # the arm of each blow of a run
			bargs.erase("_hands")
		DirExchange.schedule(ex, float(contacts[i]) / 60.0, "strike", bargs)
	S.dirS.ex = ex
	var res := {"reach": [], "nan": 0, "screen": 0, "ghosts": 0, "squash": 0.0, "lead": 0.0, "load_first": [], "load_run": 0, "err": 0.0, "frames": 0, "parts": [], "exc": [], "sides": []}
	var hi_run: int = 0
	var hi_max: int = 0
	var wrist_min: float = 1.0e9
	var hi_early: int = 0
	var peak_y: float = -1.0e9
	var peak_apart: float = 0.0
	var dev_sum: float = 0.0
	var dev_n: int = 0
	var arm_idx: Array = []
	for bn in ["upper_arm_r", "forearm_r", "upper_arm_l", "forearm_l"]:
		arm_idx.append(AnimRig.index[bn])
	var hxr: Array = []   # the forward reach of each hand on every tick, from the pelvis (to find how far the striking hand draws back between contacts)
	var hxl: Array = []
	var limbs: Array = []
	var cset: Dictionary = {}
	for c in contacts:
		cset[int(c)] = true
	var run: int = 0
	var seen_first: Dictionary = {}
	for k in range(int(contacts[contacts.size() - 1]) + 50):
		S.tick = 1000 + k
		S.T = 200.0 + float(k) / 60.0
		ex.t = float(k) / 60.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		if _tier_damage and cset.has(k):
			var dmg_e := SimState.FxEvent.new()
			dmg_e.type = "damage"
			dmg_e.victim = 1.0
			dmg_e.attacker = 0.0
			dmg_e.kind = kind
			dmg_e.amount = 20.0 if kind == "light" else 60.0
			dmg_e.region = "core"
			RenderAnim.consume(S, [dmg_e])
		var af0: AnimFighter = RenderAnim.solve(S, f0)
		var af1t: AnimFighter = RenderAnim.solve(S, f1)
		if _bn_on:
			_bend_sample(who, k, af0)
		for i in range(AnimRig.N):
			if is_nan(af0.q[i].x) or is_nan(af0.q[i].w):
				res.nan += 1
		res.screen += AnimJoints.violations(af0.q, af0._rd.shape_key).size()
		if k >= int(contacts[0]) - 2:
			var hg: float = (float(f1.x) - float(f0.x)) + af1t.vface * af1t.socket("head").x - af0.vface * af0.socket("head").x   # the world gap between the two heads (the defender is drawn mirrored)
			if hg < float(res.get("hmin", 1.0e9)):
				res["hmin"] = hg
				res["hmin_k"] = k - int(contacts[0])
		if not af0.press.is_empty():
			var stl: Dictionary = res.get("styles", {})
			stl[String(af0.press.style)] = true
			res["styles"] = stl
		res["hold_max"] = maxf(float(res.get("hold_max", 0.0)), af0.hold_coil)
		if k >= int(contacts[0]) - 30 and k <= int(contacts[0]) + 4:
			var fl: Array = res.get("feet", [])
			fl.append([k - int(contacts[0]), af0.socket("foot_r").y, af0.socket("foot_l").y, af0.socket("pelvis").y])   # [ticks to the contact, the right foot's height, the left's, the pelvis's]
			res["feet"] = fl
		if af0.burst_set > 0.5:
			res["set_ticks"] = int(res.get("set_ticks", 0)) + 1
			res["set_first"] = mini(int(res.get("set_first", 9999)), k)
			res["set_last"] = maxi(int(res.get("set_last", 0)), k)
			res["set_apart"] = minf(float(res.get("set_apart", 1.0e9)), af0.socket("hand_r").distance_to(af0.socket("hand_l")))
			res["set_top"] = maxf(float(res.get("set_top", 0.0)), maxf(af0.socket("hand_r").y, af0.socket("hand_l").y))
		if not af0.press.is_empty():
			res.ghosts = maxi(int(res.ghosts), int(af0.press.ghosts))
			res.squash = maxf(float(res.squash), float(af0.press.squash))
			res.lead = maxf(float(res.lead), absf(float(af0.press.dx)))
			var bl: int = int(af0.press.blow)
			if String(af0.press.phase) == "load":
				run += 1
				if not seen_first.has(bl):
					seen_first[bl] = true
					res.load_first.append(int(af0.press.ticks_to_contact))
			else:
				if run > int(res.load_run):
					res.load_run = run
				run = 0
			if cset.has(k):
				# on the blow's own contact tick (a tight burst never shows the "contact" phase: the next blow's window has opened)
				res.parts.append(af0._part)
				res.sides.append(bool(af0.press.side))
				limbs.append(String(af0.press.limb))
		if k >= int(contacts[0]) - 2 and k <= int(contacts[contacts.size() - 1]) + 2 and af0._base.size() == AnimRig.N:
			var dv: float = 0.0
			for ai in arm_idx:
				dv += af0.q[ai].angle_to(af0._base[ai])
			dev_sum += dv
			dev_n += 1
		if k >= int(contacts[0]) - 28 and k <= int(contacts[0]) - 7:
			wrist_min = minf(wrist_min, af0.socket("hand_r").distance_to(af0.socket("hand_l")))
		var topy: float = maxf(maxf(af0.socket("hand_r").y, af0.socket("hand_l").y), maxf(af0.socket("foot_r").y, af0.socket("foot_l").y))
		var hy: float = maxf(af0.socket("hand_r").y, af0.socket("hand_l").y)
		if hy > peak_y:
			peak_y = hy
			peak_apart = af0.socket("hand_r").distance_to(af0.socket("hand_l"))
		if topy > 80.0 and not cset.has(k) and k < int(contacts[0]) - 6:
			hi_early += 1
		if topy > 80.0 and not cset.has(k):
			hi_run += 1
			hi_max = maxi(hi_max, hi_run)
		else:
			hi_run = 0
		if (k >= int(contacts[0]) - 34 and k <= int(contacts[0]) and (k - int(contacts[0])) % 4 == 0) or (k > int(contacts[0]) and k <= int(contacts[0]) + 14 and (k - int(contacts[0])) % 2 == 0):
			var pv: Vector3 = af0.socket("pelvis")
			var tr := {"dt": k - int(contacts[0]), "ph": String(af0.press.get("phase", "")), "ks": af0._part, "px": af0.socket("pelvis").x, "tw": absf(af0.socket("upper_arm_r").x - af0.socket("upper_arm_l").x)}
			for sn in ["hand_r", "hand_l", "foot_r", "foot_l"]:
				tr[sn] = (af0.socket(sn) - pv).snapped(Vector3(0.1, 0.1, 0.1))
			tr["hgap"] = (float(f1.x) - float(f0.x)) + af1t.vface * af1t.socket("head").x - af0.vface * af0.socket("head").x   # the world gap between the two heads (the defender is drawn mirrored)
			var el: Vector3 = af0.socket("forearm_r")
			var hd: Vector3 = af0.socket("hand_r")
			tr["fa"] = rad_to_deg(atan2(hd.y - el.y, hd.x - el.x))   # the forearm's angle in the side view (0 level, up positive): a line is level, a flick rises, a sweep falls
			tr["abs_hand_r"] = af0.socket("hand_r").y
			tr["abs_hand_l"] = af0.socket("hand_l").y
			tr["pv_y"] = pv.y
			if not res.has("trace"):
				res["trace"] = []
			res["trace"].append(tr)
		hxr.append(af0.socket("hand_r").x - af0.socket("pelvis").x)
		hxl.append(af0.socket("hand_l").x - af0.socket("pelvis").x)
		var lfix: float = float(af0.debug.get("limit_fix", 0.0))   # what the solve's last pass had to pull back this frame (radians, the worst joint)
		res["fix_max"] = maxf(float(res.get("fix_max", 0.0)), lfix)
		res["march"] = maxf(float(res.get("march", 0.0)), af0.march_w)
		res["bob"] = maxf(float(res.get("bob", 0.0)), af0.press_bob)
		if lfix > deg_to_rad(20.0):
			res["fix_n20"] = int(res.get("fix_n20", 0)) + 1
		if lfix > deg_to_rad(10.0):
			res["fix_n10"] = int(res.get("fix_n10", 0)) + 1
		if lfix > deg_to_rad(30.0):
			res["fix_n30"] = int(res.get("fix_n30", 0)) + 1
			var fl: Array = res.get("fix_log", [])
			fl.append("k%d (contact %d) %.0f deg, press %s, B %s, D %s" % [k, int(contacts[0]), rad_to_deg(lfix), str(af0.press.get("phase", "")), str(af0.audit.get("B", "")), str(af0.audit.get("D", ""))])
			res["fix_log"] = fl
		res.err = float(af0.debug.get("contact_err_max", 0.0))
		res["gap"] = float(af0.debug.get("gap_max", 0.0))   # how far short of the target the hand ends at the contact, in units
		res.frames = int(af0.debug.get("contact_frames", 0))
	# the excursion of each blow: how much farther the hand is at its contact than at its deepest point since the last one
	for i in range(1, contacts.size()):
		var arr: Array = hxl if (i < limbs.size() and String(limbs[i]).ends_with("l")) else hxr
		var lo: float = 1.0e9
		for k2 in range(int(contacts[i - 1]) + 2, int(contacts[i])):
			lo = minf(lo, float(arr[k2]))
		res.exc.append(float(arr[mini(int(contacts[i]) + 1, arr.size() - 1)]) - lo)
	if run > int(res.load_run):
		res.load_run = run
	res["hi_max"] = hi_max
	res["wrist_gather"] = wrist_min
	res["hi_early"] = hi_early
	res["peak_apart"] = peak_apart
	res["dev"] = dev_sum / maxf(1.0, float(dev_n))
	return res


## Legal h05 on a chamber pose (a wind-up of 12 ticks or more is a held pose): the loaded limb at shoulder height or lower (a leg may be chambered), never a hand at a hip, never both hands together
## (shoulder width, 20, apart at least), no limb above 80, no crossed forearms. Reads the pose's authored targets.
func _h05_chamber(pid: String) -> Array:
	var out: Array = []
	if not AnimData.raw.has(pid):
		return ["no pose " + pid]
	var d: Dictionary = AnimData.raw[pid]
	var hr = d.get("hand_r")
	var hl = d.get("hand_l")
	for hv in [["right", hr], ["left", hl]]:
		var h = hv[1]
		if h != null and float(h[0]) <= 14.0 and float(h[1]) >= 24.0 and float(h[1]) <= 44.0:
			out.append("the %s hand is at a hip" % hv[0])
	if hr != null and hl != null:
		var dd: float = Vector3(float(hr[0]) - float(hl[0]), float(hr[1]) - float(hl[1]), float(hr[2]) - float(hl[2])).length()
		if dd < 20.0:
			out.append("both hands together (%.0f apart)" % dd)
		if float(hr[2]) < -2.0 and float(hl[2]) > 2.0:
			out.append("the forearms are crossed")
	for k in ["hand_r", "hand_l", "foot_r", "foot_l"]:
		var v = d.get(k)
		if v != null and float(v[1]) > 80.0:
			out.append("%s is above 80 (%.0f)" % [k, float(v[1])])
	return out


## A real zip, in a real sim (Encounter's DirZip: docs/director/zip-z1.md), started by the director's own function on a staged pair, the AI at its easiest so nobody answers. `exit_ai` is the AI zipper's
## exit (0 back, 1 the far side, 2 above, 3 away); `hook` is called each tick with (S, zipper, tick since the start) and may end the zip another way. Returns what the body did, tick by tick.
func _zip_live(seed: int, heavy: bool, exit_ai: int, hook = null, ticks_after: int = 40, rival_ans: int = 0, ans_at: int = 6, level: String = "easy") -> Dictionary:
	load("res://sim/director/ai.gd").set("level", level)
	RenderAnim._fighters.clear()
	_sm(seed, {"p1": true, "p2": true})
	for i in range(6):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var z0 = S.fighters[0]
	var z1 = S.fighters[1]
	S.dirS.ex = null
	z0.x = 500.0
	z1.x = 500.0 + 450.0
	for f in [z0, z1]:
		f.y = WorldWater.floorAt(S, f.x)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.stunTicks = 0
		f.ki = 100.0
	DirZip.start(S, z0, z1, heavy, S.tick)
	DirZip._s(z0, DirZip.AI_EXIT, exit_ai)
	if rival_ans > 0:
		DirZip._s(z1, DirZip.AI_ANS, rival_ans)
		DirZip._s(z1, DirZip.AI_AT, S.tick + ans_at)
	var res := {"phases": [], "frames": 0, "drawn_in": 0, "drawn_out": 0, "gap_zip": 0, "nan": 0, "screen": 0, "reads": [], "end": "", "exit": "", "pass": "", "via": "", "tilt": 0.0, "depth": 0.0, "pos": [], "states": [], "blows": 0, "dropped_ticks": 0, "drop_seen": false, "plan": {}, "arrived_hold": 0}
	var t_zip: int = 0
	var after: int = 0
	var started := false
	var af: AnimFighter = null
	for k in range(900):
		main.frame(1.0 / 60.0)
		af = RenderAnim.fighter(S, z0)
		var r: Dictionary = DirZip.read(S, z0)
		res.frames += 1
		for i in range(AnimRig.N):
			if is_nan(af.q[i].x) or is_nan(af.q[i].w):
				res.nan += 1
		res.screen += AnimJoints.violations(af.q, af._rd.shape_key).size()
		if not r.is_empty():
			started = true
			t_zip += 1
			if (res.phases as Array).is_empty() or String(res.phases[res.phases.size() - 1]) != String(r.phase):
				res.phases.append(String(r.phase))
				if res.plan.is_empty():
					res.plan = {"tell": int(r.tell), "in": int(r["in"]), "hd": int(r.hd), "out": int(r.out), "reading": String(r.reading)}
			res.reads.append(r)
			if String(r.phase) == "in" and not af.zip.is_empty() and String(af.zip.phase) == "in":
				res.drawn_in += 1
			if String(r.phase) == "out" and not af.zip.is_empty() and String(af.zip.phase) == "out":
				res.drawn_out += 1
			if af.zip.is_empty():
				res.gap_zip += 1
				res["gap_at"] = String(r.phase) + str(int(r.n))
			if String(r.phase) == "reach" and int(r.blow) == 0 and bool(af.zip.get("live", false)):
				res.arrived_hold += 1
			if int(r.blow) == 1:
				res.blows = 1
			res.exit = String(r.exit) if String(r.exit) != "" else res.exit
			res["pass"] = String(r["pass"]) if String(r["pass"]) != "" else res["pass"]
			res.via = String(r.via) if String(r.via) != "" else res.via
			res.tilt = maxf(float(res.tilt), absf(af._zip_tilt))
			res.depth = maxf(float(res.depth), absf(af._zip_depth))
			if hook != null:
				hook.call(S, z0, t_zip)
		res.pos.append(Vector2(z0.x, z0.y))
		res.states.append(String(z0.state))
		if z0.state == "dropped":
			res.dropped_ticks += 1
			res.drop_seen = true
		if not af._drop.is_empty():
			res["drawn_drop"] = int(res.get("drawn_drop", 0)) + 1
		if started and r.is_empty():
			after += 1
			if String(res.end) == "":
				res.end = af._zip_last_end
			if after > ticks_after:
				break
	res["hash"] = str(SimHash.stateHash(S).gameplay)
	res["af"] = af
	RenderAnim.reduced_motion = false
	return res


## A hook that ends the live zip the way the director would, once the zip is in `phase_name` for 2 ticks: `why` is the end word (stopped, outrun, shot or down); down also drops him (SimFighter.drop), as a shot on the way out does.
func _zhook(phase_name: String, why: String, drop: bool = false) -> Callable:
	var st := {"done": false}
	return func(S, z, t):
		var r: Dictionary = DirZip.read(S, z)
		if st.done or r.is_empty() or String(r.phase) != phase_name or int(r.n) < 2:
			return
		st.done = true
		DirZip._end(S, z, why)
		var vx: float = z.vx
		var vy: float = z.vy
		z.rush = null
		if drop:
			SimFighter.drop(S, z, int(DirZip.cfg().knockdownTicks), vx, vy)


## The zip's view (docs/animation/zip.md sections 9 to 15; the EP's Z1 brief): the body from the tell to the exit on real zips of the director, every zip_end word, the drop and the three exits.
func _test_zip_view_run() -> void:
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.press_styles = true
	var ai_was = load("res://sim/director/ai.gd").get("level")
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.ground_feet = false
	var summary: Array = []
	# 1. the tell to the exit, a strike and a heavy, on the four exits the AI zipper holds (back, the far side, above, away)
	var kinds: Dictionary = {}
	for sc in [[false, 0], [false, 1], [false, 2], [false, 3], [true, 0], [true, 1]]:
		var r: Dictionary = _zip_live(4, sc[0], sc[1])
		var tag: String = "zip view %s exit %d" % ["heavy" if sc[0] else "strike", sc[1]]
		var n_in: int = 0
		var n_out: int = 0
		for rd in r.reads:
			n_in += 1 if String(rd.phase) == "in" else 0
			n_out += 1 if String(rd.phase) == "out" else 0
		_expect(r.phases == ["tell", "in", "reach", "out"], "%s: the phases are %s" % [tag, str(r.phases)])
		_expect(int(r.nan) == 0 and int(r.screen) == 0, "%s: %d NaN, %d joint violations on screen" % [tag, int(r.nan), int(r.screen)])
		# Legal RL-076: the way in and the way out are each drawn on at least 4 ticks, the body present on every tick of the zip (the one tick the zip starts on is the sim's own: it began before the first frame)
		_expect(n_in >= 4 and n_out >= 4 and int(r.drawn_in) == n_in and int(r.drawn_out) == n_out, "%s: the way in is %d ticks and was drawn on %d, the way out %d and %d (4 each at least, all drawn)" % [tag, n_in, int(r.drawn_in), n_out, int(r.drawn_out)])
		_expect(int(r.gap_zip) <= 1, "%s: the zip's layers were missing on %d ticks (at %s)" % [tag, int(r.gap_zip), str(r.get("gap_at", "-"))])
		_expect(String(r.end) == "done" and int(r.blows) == 1, "%s: the zip ended %s with %d blows (done and 1 wanted)" % [tag, String(r.end), int(r.blows)])
		_expect(int(r.arrived_hold) >= (11 if sc[0] else 3), "%s: the body held its arrival for %d ticks before the blow (the sim's 4 or 12 ticks after arriving)" % [tag, int(r.arrived_hold)])
		var key: String = "%s/%s/%s" % [String(r.exit), String(r["pass"]), String(r.via)]
		kinds["%s %d" % ["heavy" if sc[0] else "strike", sc[1]]] = {"key": key, "tilt": float(r.tilt), "depth": float(r.depth), "exit": String(r.exit), "pos": r.pos}
		summary.append("%s %d: %s tilt %.2f depth %.0f" % ["heavy" if sc[0] else "strike", sc[1], key, float(r.tilt), float(r.depth)])
	# 2. the three exits read apart: home goes back (a back-step), the far side goes through (a run over him, drawn in front of him), a point goes round (a run, tilted along its path)
	var home: Dictionary = kinds["strike 0"]
	var far: Dictionary = kinds["strike 1"]
	var pt: Dictionary = kinds["strike 2"]
	_expect(String(home.exit) == "home" and String(far.exit) == "far" and String(pt.exit) == "point", "zip view: the exits came out %s, %s and %s" % [String(home.exit), String(far.exit), String(pt.exit)])
	_expect(String(home.key) != String(far.key) and String(far.key) != String(pt.key) and String(home.key) != String(pt.key) or (float(far.tilt) > float(home.tilt) + 0.1 and float(pt.tilt) > float(home.tilt) + 0.1), "zip view: the three exits do not differ in via, pass or tilt (%s, %s, %s)" % [String(home.key), String(far.key), String(pt.key)])
	_expect(float(far.depth) >= float(AnimData.zip.get("pass_depth", {}).get("z", 24.0)) - 0.01, "zip view: a far-side pass is drawn %.1f toward the camera, not %.1f (the pass depth)" % [float(far.depth), float(AnimData.zip.get("pass_depth", {}).get("z", 24.0))])
	_expect(float(home.depth) == 0.0 and float(home.tilt) < 0.2, "zip view: a home exit tilts %.2f and is drawn %.1f in front (a back-step is neither)" % [float(home.tilt), float(home.depth)])
	# 3. the pass names map to entries (over, round, under), and a read's entries and pass are what the body plays
	var fi: AnimFighter = AnimFighter.new(0)
	fi.pair_key = "protagonist"
	var fake := {"phase": "out", "n": 1, "len": 10, "tell": 6, "in": 7, "hd": 10, "out": 10, "reading": "speed", "btn": "x", "blow": 1, "via": "run", "pass": "", "entry_in": "", "entry_out": "", "dist_bh": 6.0, "exit": "far", "x": 0.0, "y": 0.0}
	var want := {"over": "arc_dive", "round": "pivot", "under": "pivot"}
	for pk in want:
		fake["pass"] = pk
		var zz: Dictionary = AnimZip._from_read(fi, fake, 5.0)
		_expect(String(zz.entry_out) == String(want[pk]) and int(zz.T4) == 6 + 7 + 10 + 10 and absf(float(zz.t0) - (5.0 - float(zz.tk) / 60.0)) < 0.0001, "zip view: pass %s plays %s (wanted %s), T4 %d" % [pk, String(zz.entry_out), String(want[pk]), int(zz.T4)])
	# 4. every zip_end word has a look
	var rs: Dictionary = {}
	rs["stopped"] = _zip_live(4, false, 0, _zhook("in", "stopped"))
	rs["outrun"] = _zip_live(4, false, 0, _zhook("in", "outrun"))
	rs["shot"] = _zip_live(4, false, 0, _zhook("in", "shot"))
	for why in ["stopped", "outrun", "shot"]:
		var r2: Dictionary = rs[why]
		_expect(String(r2.end) == why and int(r2.nan) == 0 and int(r2.screen) == 0, "zip view %s: the end was %s, %d NaN, %d joint violations on screen" % [why, String(r2.end), int(r2.nan), int(r2.screen)])
	var ov: int = int((rs["outrun"].af as AnimFighter).debug.get("overcommits", 0))
	_expect(ov >= 1, "zip view outrun: the zipper was not carried past off balance (overcommits %d)" % ov)
	var ov0: int = int((rs["stopped"].af as AnimFighter).debug.get("overcommits", 0))
	_expect(ov0 == 0, "zip view stopped: the zipper was carried past (overcommits %d)" % ov0)
	# countered: a light pressed inside the arrival's window (a strike), a heavy for a heavy; caught: the hard AI's punish after the blow
	var cs: Dictionary = _zip_live(4, false, 0, null, 30, 3, 10)
	_expect(String(cs.end) == "countered" and int(cs.nan) == 0 and int(cs.screen) == 0, "zip view countered: the end was %s, %d NaN, %d violations" % [String(cs.end), int(cs.nan), int(cs.screen)])
	var ch: Dictionary = {}
	for sd in [4, 5, 6, 7, 8, 9, 10, 11]:
		var cr: Dictionary = _zip_live(sd, false, 0, null, 30, 0, 6, "hard")
		if String(cr.end) == "caught":
			ch = cr
			break
	_expect(not ch.is_empty() and int(ch.nan) == 0 and int(ch.screen) == 0, "zip view caught: no zip of eight seeds against the hard AI ended caught (the punish)")
	var cf: AnimFighter = cs.af
	# 5. a drop: shot down on the way out, falls for the sim's ticks, lands soft, recovers
	var dn: Dictionary = _zip_live(4, false, 0, _zhook("out", "down", true), 60)
	var daf: AnimFighter = dn.af
	# the sim's drop is knockdownTicks long, and with the water interrupt on (data/director/interrupts.json water.enabled) a drop that ends in water is brought up and counts as landed, so it can be shorter: the
	# check is that the drop is the sim's own and the body draws it as long as it lasts, not that the sim's drop is never cut short
	var water_cut: bool = bool((JSON.parse_string(FileAccess.get_file_as_string("res://data/director/interrupts.json")) as Dictionary).get("water", {}).get("enabled", false))
	var kd: int = int(DirZip.cfg().knockdownTicks)
	_expect(bool(dn.drop_seen) and (int(dn.dropped_ticks) == kd or (water_cut and int(dn.dropped_ticks) > 0 and int(dn.dropped_ticks) < kd)) and absi(int(dn.get("drawn_drop", 0)) - int(dn.dropped_ticks)) <= 2 and int(dn.nan) == 0 and int(dn.screen) == 0, "zip view down: dropped %d ticks (the sim's %d, shorter only with the water interrupt: %s), drawn %d, %d NaN, %d violations on screen" % [int(dn.dropped_ticks), kd, str(water_cut), int(dn.get("drawn_drop", 0)), int(dn.nan), int(dn.screen)])
	# the body's drop is gone and the sim let him up ("free" after the last tick dropped). The run's last state is the sim's: with the water interrupt on the drop ends early and the AI's next exchange can start inside
	# the 60 ticks after it (states: dropped x24, free x28, locked x10 with the family on; free x38 with it off), which is not a drop left on the body
	var after_drop: bool = false
	var up: bool = false
	for si in range(dn.states.size()):
		if String(dn.states[si]) == "dropped":
			after_drop = true
			up = false
		elif after_drop and String(dn.states[si]) == "free":
			up = true
	_expect(String(dn.end) == "down" and daf._drop.is_empty() and up, "zip view down: end %s, the drop %s at the end, up after the drop %s (the last state %s)" % [String(dn.end), str(daf._drop), str(up), String(dn.states[dn.states.size() - 1])])
	_expect(int(daf.debug.get("drops", 0)) == 1, "zip view down: %d drops seen" % int(daf.debug.get("drops", 0)))
	# 6. a rendered run and the sim alone end in the same gameplay hash
	RenderAnim.enabled = false
	var off: Dictionary = _zip_live(4, true, 1)
	RenderAnim.enabled = true
	var on_: Dictionary = _zip_live(4, true, 1)
	_expect(String(off.hash) == String(on_.hash), "zip view: the gameplay hash differs with the animation off (%s) and on (%s)" % [String(off.hash), String(on_.hash)])
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	load("res://sim/director/ai.gd").set("level", ai_was if ai_was != null else "medium")
	print("zip view: %s; every end word (stopped, outrun, shot, countered, caught, down) has a look; a drop falls %d ticks and recovers; the way in and out are drawn on every tick" % [" | ".join(summary), int(DirZip.cfg().knockdownTicks)])


func _test_flurry_tiers() -> void:
	AnimData.load_every_wave()
	var dig_was: bool = RenderAnim.dig_in
	var ease_was: bool = RenderAnim.fighter_ease
	RenderAnim.fighter_ease = false   # the narrowing is the global row's: each fighter's own ease is tested in _test_round10
	RenderAnim.dig_in = false   # this test is about the burst's narrowing (arm distance from guard): the held X's dig-in moves the legs and is tested in _test_cells
	var P: Dictionary = AnimData.press.get("styles", {})
	_expect(P.has("medium") and P.has("super") and P.has("speed"), "flurry tiers: press_styles.json needs the speed, medium and super rows")
	var sp: Dictionary = P.get("speed", {})
	var bu: Dictionary = P.get("burst", {})
	var md: Dictionary = P.get("medium", {})
	var su: Dictionary = P.get("super", {})
	# the three strengths are ordered in the data: the lead, the squash, the ghosts and the wind-up grow from X to Y to B
	_expect(float(su.stretch.lead) > float(md.stretch.lead) and float(md.stretch.lead) > float(sp.stretch.lead), "flurry tiers: the stretch lead is not ordered X < Y < B")
	_expect(float(su.squash) > float(md.squash) and float(md.squash) > float(sp.squash), "flurry tiers: the squash is not ordered X < Y < B")
	_expect(int(su.ghosts) <= 2 and int(md.ghosts) <= 2 and int(bu.ghosts) <= 2, "flurry tiers: a new row has more than 2 ghosts of a limb (Legal f01: at most 2 at any instant)")
	_expect(int(su.prof.load_ticks.heavy) > int(md.prof.load_ticks.heavy) and int(md.prof.load_ticks.heavy) > int(sp.prof.load_ticks.heavy), "flurry tiers: the wind-up is not ordered X < Y < B")
	# the gap rule: monotone, the data's floor at its `from`, 1 from its `to`, and a mash at 6 ticks or more is today's
	var ga: Dictionary = bu.get("gap_amp", {})
	_expect(not ga.is_empty() and float(ga.to) <= 12.0 and not sp.has("gap_amp"), "flurry tiers: the burst row has no gap_amp, or the live speed row carries one (an ordinary mash must not be narrowed)")
	var fi: AnimFighter = AnimFighter.new(0)
	var prev: float = 0.0
	var mono: bool = true
	for g in [2.0, 4.0, 5.0, 6.0, 8.0, 11.0, 15.0]:
		var a: float = fi._gap_amp(bu, g)
		mono = mono and a >= prev - 0.0001
		prev = a
	_expect(mono and absf(fi._gap_amp(bu, float(ga.get("from", 3))) - float(ga.get("min", 0.55))) < 0.001 and fi._gap_amp(bu, float(ga.get("to", 11))) > 0.999 and fi._gap_amp(bu, 5.0) < 0.999, "flurry tiers: the gap rule is not monotone, or does not run from its floor to 1")
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	var summary: Array = []
	for who in ["protagonist", "antihero"]:
		var tag: String = "flurry tiers %s" % who
		# the held-X burst: one blow every 3 ticks slowing to one every 10 (gaps 3 3 3 4 4 5 6 7 8 10), straight blows
		var bc: Array = [30, 34, 38, 43, 49, 57, 68, 83]   # gaps 4 4 5 6 8 11 15: three under 6 in a row at the opening (Legal f04)
		var run6: int = 0
		var max6: int = 0
		for i in range(1, bc.size()):
			run6 = run6 + 1 if int(bc[i]) - int(bc[i - 1]) < 6 else 0
			max6 = maxi(max6, run6)
		_expect(max6 <= 3, "%s: the burst runs %d blows in a row under 6 ticks apart (f04 allows 3)" % [tag, max6])
		var burst: Dictionary = _tier_scene(S, who, "burst", ["cross", "pm.palm_rise" if who == "protagonist" else "rm.gut_rise", "pm.back_chop" if who == "protagonist" else "rm.fist_sweep", "palm_heel", "spear_hand", "pm.fist_chop" if who == "protagonist" else "rm.arm_chop", "pm.palm_heave" if who == "protagonist" else "rm.plate_drop", "jab"], bc)
		_expect(int(burst.nan) == 0 and int(burst.screen) == 0 and int(burst.frames) == bc.size(), "%s: the burst has %d NaN, %d joint violations on screen, %d of %d contacts" % [tag, int(burst.nan), int(burst.screen), int(burst.frames), bc.size()])
		var sides: Array = burst.sides
		var alt: bool = sides.size() == bc.size()
		for i in range(1, sides.size()):
			alt = alt and sides[i] != sides[i - 1]
		_expect(alt, "%s: the burst's hands do not alternate (%s; f05)" % [tag, str(sides)])
		# the narrowing: the same straight blow drawn back farther when it is thrown slower (a controlled pair of scenes; the pieces of the real burst differ in how far they draw back)
		var tight: Dictionary = _tier_scene(S, who, "burst", ["cross", "palm_heel", "spear_hand"], [30, 34, 38, 43])
		var plain: Dictionary = _tier_scene(S, who, "speed", ["cross", "palm_heel", "spear_hand"], [30, 34, 38, 43])
		var slow: Dictionary = _tier_scene(S, who, "burst", ["cross", "palm_heel", "spear_hand"], [30, 42, 54, 66])
		var slow_plain: Dictionary = _tier_scene(S, who, "speed", ["cross", "palm_heel", "spear_hand"], [30, 42, 54, 66])
		var early: float = float(tight.dev)
		var late: float = float(slow.dev)
		# the same blows at the same tight gaps carry the arms less far from their guard in the burst than in a plain mash, and a slow burst is not narrowed at all
		_expect(float(tight.dev) < 0.93 * float(plain.dev) and absf(float(slow.dev) - float(slow_plain.dev)) < 0.02 * maxf(0.1, float(slow_plain.dev)), "%s: the burst's narrowing: tight %.3f against a plain mash %.3f, slow %.3f against %.3f (arm distance from guard, rad)" % [tag, float(tight.dev), float(plain.dev), float(slow.dev), float(slow_plain.dev)])
		# a mash at 6 ticks is today's: no narrowing
		var mash: Dictionary = _tier_scene(S, who, "speed", ["cross"], [30, 36, 42, 48, 54, 60])
		var mm: Array = mash.exc
		_expect(float(mm[mm.size() - 1]) > late - 5.0 and int(mash.screen) == 0, "%s: a 6-tick mash draws back %.1f against the slow burst's %.1f (it must not be narrowed)" % [tag, float(mm[mm.size() - 1]), late])
		# Y mash, medium, every 14 ticks; B mash, super, every 28, on the provisional pieces
		var ym: Dictionary = _tier_scene(S, who, "medium", ["double_palm", "roundhouse", "cross_arm_ram", "spinning_heel"], [34, 48, 62, 76], {}, "heavy")
		var bm: Dictionary = _tier_scene(S, who, "super", ["su_drive", "su_turn"] if who == "protagonist" else ["su_ram", "su_heel"], [44, 72, 100, 128], {}, "heavy")
		for sc in [["Y mash", ym, 4], ["B mash", bm, 4]]:
			var r: Dictionary = sc[1]
			_expect(int(r.nan) == 0 and int(r.screen) == 0 and int(r.frames) == int(sc[2]), "%s: %s has %d NaN, %d joint violations on screen, %d of %d contacts" % [tag, sc[0], int(r.nan), int(r.screen), int(r.frames), int(sc[2])])
			_expect(float(r.err) < 0.25, "%s: %s contact pose is %.3f rad from the key" % [tag, sc[0], float(r.err)])
		_expect(String(bm.parts[0]).begins_with("pu.su_") or String(bm.parts[0]).begins_with("ru.su_"), "%s: the B mash played %s, not the provisional pieces" % [tag, str(bm.parts)])
		# the three read apart by size: the super reaches and leads farther than the medium, the medium farther than the light, and each wind-up starts where the data says
		var mx_b: float = 0.0
		var mx_y: float = 0.0
		for v in bm.reach:
			mx_b = maxf(mx_b, float(v))
		for v in ym.reach:
			mx_y = maxf(mx_y, float(v))
		_expect(float(bm.lead) > float(ym.lead) and float(ym.lead) >= float(mash.lead) and int(bm.ghosts) >= int(ym.ghosts), "%s: lead %.1f, %.1f, %.1f and ghosts %d, %d are not ordered B > Y >= X" % [tag, float(bm.lead), float(ym.lead), float(mash.lead), int(bm.ghosts), int(ym.ghosts)])
		_expect(int(bm.load_first[1]) >= 16 and int(ym.load_first[1]) >= 6 and int(ym.load_first[1]) < int(bm.load_first[1]), "%s: the wind-ups start %d (B) and %d (Y) ticks before contact (B from the press, 16 or more)" % [tag, int(bm.load_first[1]), int(ym.load_first[1])])
		# held: the wind-up keeps coiling for the whole hold, the blow goes on release
		var yh: Dictionary = _tier_scene(S, who, "medium", ["roundhouse"], [66], {"windup": 42}, "heavy")
		var bh: Dictionary = _tier_scene(S, who, "super", ["su_drive" if who == "protagonist" else "su_ram"], [86], {"windup": 62}, "heavy")
		# Legal h05 on every wind-up of 12 ticks or more: a limb above 80 only in the last 6 ticks (the super pieces, the two holds), the chambers at shoulder height or lower and never at a hip
		_expect(int(bm.hi_max) <= 6 and int(bh.hi_max) <= 6 and int(yh.hi_max) <= 6, "%s: a limb stays above 80 for %d, %d and %d ticks before a contact (h05 allows the last 6)" % [tag, int(bm.hi_max), int(bh.hi_max), int(yh.hi_max)])
		for cid in (["pu.su_drive", "pu.su_turn"] if who == "protagonist" else ["ru.su_ram", "ru.su_heel"]):
			var iss: Array = _h05_chamber(cid + ".chamber")
			_expect(iss.is_empty(), "%s: %s breaks h05 as drawn (%s)" % [tag, cid, ", ".join(iss)])
		_expect(int(yh.load_run) >= 38 and int(bh.load_run) >= 56 and int(yh.screen) == 0 and int(bh.screen) == 0 and int(yh.nan) + int(bh.nan) == 0, "%s: held Y coils %d ticks (want 38 or more), held B %d (56 or more), violations %d and %d" % [tag, int(yh.load_run), int(bh.load_run), int(yh.screen), int(bh.screen)])
		summary.append("%s: the burst at gaps 4 4 5 carries the arms %.2f rad from guard against a plain mash's %.2f (a slow burst is not narrowed), super lead %.0f against medium %.0f" % [who, early, float(plain.dev), float(bm.lead), float(ym.lead)])
	# informational, for Legal (h05 on a 28-tick wind-up): how long a limb stays above 80 and what the chamber breaks, for the three stand-ins Legal asked to see drawn
	for who2 in ["protagonist", "antihero"]:
		var gl: Array = []
		for gp in ["double_palm", "cross_arm_ram", "double_hammer"]:
			var gr: Dictionary = _tier_scene(S, who2, "super", [gp], [70], {"windup": 28}, "heavy")
			gl.append("%s %d ticks above 80, wrists %.1f apart through the gather, %.1f at the peak (%s)" % [gp, int(gr.hi_max), float(gr.wrist_gather), float(gr.peak_apart), ", ".join(_h05_chamber(("pr." if who2 == "protagonist" else "w1.") + gp + ".chamber"))])
			if gp == "double_hammer":
				# RL-105: the hands a shoulder width (20) apart at the peak, and the peak inside the last 6 ticks
				_expect(int(gr.hi_early) == 0 and int(gr.hi_max) <= 6 and float(gr.peak_apart) >= 20.0, "flurry tiers %s: the double hammer's peak: %d ticks above 80 before the last 6, hands %.1f apart (need none early, at least 20 apart)" % [who2, int(gr.hi_early), float(gr.peak_apart)])
			if gp == "cross_arm_ram":
				# RL-105: the second forearm must not meet or cross the first until the last 6 ticks before the strike: the wrists more than 7 apart through the gather
				_expect(float(gr.wrist_gather) > 7.0, "flurry tiers %s: the crossed-arm ram's wrists come within %.1f of each other in the gather (they must stay over 7 until the last 6 ticks)" % [who2, float(gr.wrist_gather)])
		print("flurry tiers, 28-tick gathers (%s): %s" % [who2, "; ".join(gl)])
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	print("flurry tiers: %s; held Y and B coil for the whole hold; the tiers are ordered X < Y < B in the data and on the body" % " | ".join(summary))
	RenderAnim.dig_in = dig_was
	RenderAnim.fighter_ease = ease_was


## Legal's h05 on the real wind-up (RL-105; the held lint judges the chamber pose, this the path to it): every medium (on 12 ticks) and every piece of the super-heavy tier (on 28) of both fighters
## keeps every limb at 80 or lower until the last 6 ticks before the contact, with every contact solved, no NaN and nothing past a joint limit on screen. The flagged mediums are judged on 28.
func _test_windups() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	var wu: Dictionary = AnimHeldLint.windups()
	var worst: String = ""
	var judged: int = 0
	var fol_max: float = 0.0
	for who in ["protagonist", "antihero"]:
		var pre: String = "pr." if who == "protagonist" else "w1."
		var spre: String = "pu." if who == "protagonist" else "ru."
		var epre: String = "pk." if who == "protagonist" else "rk."
		var names: Array = []
		for cid in wu:
			var sid: String = String(wu[cid].strike)
			if sid.begins_with(pre) or sid.begins_with(spre) or sid.begins_with(epre):
				var held_only: bool = ["double_hammer", "double_palm", "cross_arm_ram", "drop_kick", "spinning_elbow", "spinning_back_kick", "spinning_heel"].has(sid.substr(3))   # Combat's w1 to w3: held-Y only, judged on the long wind-up
				names.append([sid.substr(3), bool(wu[cid].super) or held_only])
		names.sort()
		for nm in names:
			var sup: bool = bool(nm[1])
			var r: Dictionary = _tier_scene(S, who, "super" if sup else "medium", [String(nm[0])], [64], {"windup": 28 if sup else 12, "hand": "r"}, "heavy")
			judged += 1
			if bool(nm[1]) and String(nm[0]).begins_with("su_"):
				# the launcher (C2t): the same heavy on a 14-tick wind-up with the tell cut to its last third; the same rules hold
				# the heavy's held charge (Game Design: B still down at 32 ticks keeps charging, full at 44, by itself at 70): 62 ticks of wind-up, loaded in plain sight, nothing above 80 early, every contact solved
				var rhd: Dictionary = _tier_scene(S, who, "super", [String(nm[0])], [96], {"windup": 62, "hand": "r"}, "heavy")
				judged += 1
				if int(rhd.hi_early) > 0 or int(rhd.nan) > 0 or int(rhd.screen) > 0 or int(rhd.frames) != 1 or float(rhd.err) >= 0.25 or float(rhd.get("hold_max", 0.0)) < 0.6:
					worst += "%s %s held 62 ticks (%d ticks above 80 early, %d NaN, %d on screen, %d of 1 contacts, error %.3f, loaded to %.2f: it must keep loading, 0.6 or more); " % [who, String(nm[0]), int(rhd.hi_early), int(rhd.nan), int(rhd.screen), int(rhd.frames), float(rhd.err), float(rhd.get("hold_max", 0.0))]
				var rl: Dictionary = _tier_scene(S, who, "super", [String(nm[0])], [64], {"windup": 14, "hand": "r"}, "heavy")
				judged += 1
				if int(rl.hi_early) > 0 or int(rl.nan) > 0 or int(rl.screen) > 0 or int(rl.frames) != 1 or float(rl.err) >= 0.25:
					worst += "%s %s on 14 ticks (%d ticks above 80 early, %d NaN, %d on screen, %d of 1 contacts, error %.3f); " % [who, String(nm[0]), int(rl.hi_early), int(rl.nan), int(rl.screen), int(rl.frames), float(rl.err)]
			if bool(nm[1]) and String(nm[0]).begins_with("su_"):
				# Legal (super-heavy screen): a hand held up after the blow is a held raise (b09, h05; L1 lowers at once): by 6 ticks after the contact at or below 76, and never above 80 in the 14 after
				for tr in r.get("trace", []):
					if int(tr.dt) >= 6:
						for hk in ["abs_hand_r", "abs_hand_l"]:
							var hy: float = float(tr[hk])
							fol_max = maxf(fol_max, hy)
							if hy > (76.0 if int(tr.dt) == 6 else 80.0):
								worst += "%s %s: a hand is at %.0f %d ticks after the contact (76 or lower by 6, 80 after); " % [who, String(nm[0]), hy, int(tr.dt)]
			if int(r.hi_early) > 0 or int(r.nan) > 0 or int(r.screen) > 0 or int(r.frames) != 1 or float(r.err) >= 0.25:
				worst += "%s %s (%d ticks above 80 before the last 6, %d NaN, %d on screen, %d of 1 contacts, error %.3f); " % [who, String(nm[0]), int(r.hi_early), int(r.nan), int(r.screen), int(r.frames), float(r.err)]
	_expect(worst == "", "windups (h05): %s" % worst)
	_expect(judged >= 40, "windups: only %d wind-ups were judged" % judged)
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	print("windups: %d medium and heavy wind-ups judged on the real solve: no limb above 80 before the last 6 ticks, every contact solved; after a super-heavy's blow no hand is above %.0f from 6 ticks on" % [judged, fol_max])


## Many bodies (nine-cells-look.md section 5; `AnimMany`): a body's rival is the one in his exchange, else the nearest; with two bodies it is the other one, always; two stand-ins in a ring about the pair are solved
## with the real two for 300 ticks: each picks the nearest real fighter, the waiting repertoire shows (circle, guard, step in, settle; a flinch when a blow lands near), no joint is past a limit on a stand-in,
## no NaN, and the real pair's own rival is still his partner.
func _test_many_bodies() -> void:
	AnimData.load_every_wave()
	RenderAnim._fighters.clear()
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	var two_ok: bool = true
	for k in range(120):
		main.frame(1.0 / 60.0)
		var a0: AnimFighter = RenderAnim.fighter(S, S.fighters[0])
		two_ok = two_ok and a0._opponent(S, S.fighters[0]) == S.fighters[1] and a0._opponent(S, S.fighters[1]) == S.fighters[0]
	_expect(two_ok, "many bodies: with two bodies each one's rival is the other")
	var stands: Array = AnimMany.make(S, 2)
	var kinds := {}
	var nearest_ok: bool = true
	var partner_ok: bool = true
	var bad: int = 0
	var nan: int = 0
	var in_exchange: int = 0
	for k in range(300):
		main.frame(1.0 / 60.0)
		AnimMany.step(S, stands, 1.0 / 60.0)
		var ex = S.dirS.ex
		if ex != null:
			in_exchange += 1
			var a1: AnimFighter = RenderAnim.fighter(S, ex.A)
			partner_ok = partner_ok and a1._opponent(S, ex.A) == ex.D and a1._opponent(S, ex.D) == ex.A
		for st in stands:
			var af: AnimFighter = RenderAnim.fighter(S, st)
			var near = null
			var nd: float = 1.0e18
			for o in S.fighters:
				if o != st:
					var d: float = absf(SimWrap.sdx(st.x, o.x))
					if d < nd:
						nd = d
						near = o
			if ex == null or (ex.A != st and ex.D != st):
				nearest_ok = nearest_ok and af._opponent(S, st) == near
			if af.waiting_kind != "":
				kinds[af.waiting_kind] = int(kinds.get(af.waiting_kind, 0)) + 1
			bad += AnimJoints.violations(af.q, af._rd.shape_key).size()
			for qq in af.q:
				if is_nan(qq.x) or is_nan(qq.w):
					nan += 1
		AnimMany.detach(S, stands)
	_expect(nearest_ok, "many bodies: a stand-in outside the exchange looks at the nearest")
	_expect(partner_ok, "many bodies: the two in the exchange are each other's rival, with four bodies in the list")
	_expect(bad == 0 and nan == 0, "many bodies: %d joint violations and %d NaN on the stand-ins" % [bad, nan])
	_expect(in_exchange > 40 and kinds.has("circle") and kinds.has("guard") and kinds.has("step_in"), "many bodies: the waiting repertoire showed %s over %d exchange ticks" % [str(kinds), in_exchange])
	print("many bodies: 2 stand-ins about the pair for 300 ticks, waiting %s, %d joint violations" % [str(kinds), bad])


## The heavy's tell sinks (the nine cells' look audit, number 1): on the 28-tick wind-up the pelvis goes down 5 units or more by the end of the tell for a step, a turn or an unwind, and a fall (which
## rises to come down) does not sink. Read off the real solve's trace of the pelvis, 32 ticks before the contact (not started) against the lowest point up to 4 before it.
## The tenth round and the moveset distinction (docs/animation/tenth-round.md): each fighter's ease keeps the one clock (hold + follow + recover of every row sums to the global row's) and differs the way
## the pipeline says (the Protagonist's overshoot is greater and his follow longer, the Anti-hero's is a dead stop with a longer hold); the cash-in is a 2-tick heavy with no sink; a held hit's flinch hangs
## and is kept past 0.7 s; the air tech is a sequence that plays; a ring guard's interjection cue shows its tell and the chase cue dives the chaser and clears at its end.
func _test_round10() -> void:
	AnimData.load_every_wave()
	RenderAnim._fighters.clear()
	for st in ["speed", "burst", "medium", "super"]:
		var g: Dictionary = AnimData.press.styles[st].prof
		var gs: int = int(g.get("hold_ticks", 0)) + int(g.follow_ticks) + int(g.recover_ticks)
		var sums := {}
		var rows := {}
		for who in ["protagonist", "antihero"]:
			var af := AnimFighter.new(0)
			af.pair_key = who
			rows[who] = af._style_row(st)
			var pr: Dictionary = rows[who].prof
			sums[who] = int(pr.get("hold_ticks", 0)) + int(pr.follow_ticks) + int(pr.recover_ticks)
		_expect(sums.protagonist == gs and sums.antihero == gs, "ease %s: the clock is the global row's (%d): protagonist %d, antihero %d" % [st, gs, int(sums.protagonist), int(sums.antihero)])
		if st == "super":
			_expect(rows.protagonist.prof == rows.antihero.prof, "ease super: the heavy is thrown the same way by both (no ease)")
			continue
		_expect(float(rows.protagonist.prof.get("overshoot", 0.0)) > float(rows.antihero.prof.get("overshoot", 0.0)) and int(rows.antihero.prof.get("hold_ticks", 0)) >= int(rows.protagonist.prof.get("hold_ticks", 0)), "ease %s: fluid against snappy (overshoot %.2f against %.2f, hold %d against %d)" % [st, float(rows.protagonist.prof.get("overshoot", 0.0)), float(rows.antihero.prof.get("overshoot", 0.0)), int(rows.protagonist.prof.get("hold_ticks", 0)), int(rows.antihero.prof.get("hold_ticks", 0))])
	var ease_was: bool = RenderAnim.fighter_ease
	RenderAnim.fighter_ease = false
	var af0 := AnimFighter.new(0)
	af0.pair_key = "antihero"
	_expect(float(af0._style_row("speed").prof.overshoot) == float(AnimData.press.styles.speed.prof.overshoot), "ease: with the switch off the global row plays")
	RenderAnim.fighter_ease = ease_was
	var ci: Dictionary = af0._press_prof({}, "super", {"cash_in": true})
	_expect(int(ci.load_ticks.heavy) == 2 and int(ci.snap_ticks) == 0, "cash-in: a 2-tick heavy (%s)" % str(ci.load_ticks))
	# a held hit: the flinch is kept past 0.7 s for the hang, and the same hit without a hang is not
	RenderAnim.hit_variants = false   # the hang is the plain flinch's own length
	var h1 := AnimFighter.new(1)
	var h2 := AnimFighter.new(1)
	h1.on_hit(0.0, "chest", true, 0.5, "light", Vector2.ZERO, 0.6, 1, 0.1, 0)
	h2.on_hit(0.0, "chest", true, 0.5, "light", Vector2.ZERO, 0.6, 1, 0.0, 0)
	h1._reaction_layer(0.75)
	h2._reaction_layer(0.75)
	RenderAnim.hit_variants = true
	_expect(h1._reacts.size() == 1 and h2._reacts.size() == 0, "held hit: the flinch hangs (%d kept with a hang, %d without)" % [h1._reacts.size(), h2._reacts.size()])
	var ent: bool = AnimData.entries.has("rt.air_tech") and AnimData.pose_exists("rt.interject.tell") and AnimData.pose_exists("rt.chase.dive")
	_expect(ent, "round 10: the air tech sequence and the interjection and chase poses are baked")
	var h3 := AnimFighter.new(1)
	h3.on_tech(1.0)
	_expect(String(h3._seq.get("id", "")) == "rt.air_tech" and h3.tech_cue == 1.0, "air tech: the sequence plays")
	# the interjection and the chase, on the real solve with two stand-in bodies about the pair
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	for k in range(120):
		main.frame(1.0 / 60.0)
	var stands: Array = AnimMany.make(S, 2)
	var shown: int = 0
	var chased: bool = false
	var cleared: bool = false
	for k in range(60):
		main.frame(1.0 / 60.0)
		AnimMany.step(S, stands, 1.0 / 60.0)
		var st0 = stands[0]
		var sa: AnimFighter = RenderAnim.fighter(S, st0)
		if k == 5:
			sa.on_windup("interject", "guard", 18, S.tick + 18, 0, S.T, S.tick)
		if k == 40:
			sa.on_chase("start", 0, 0, S.T)
		if k > 5 and sa.waiting_kind == "interject":
			shown += 1
		if k == 50 and sa.chase_state == "start":
			chased = true
			sa.on_chase("end", 0, 0, S.T)
		if k == 53 and sa.chase_state == "":
			cleared = true
		AnimMany.detach(S, stands)
	_expect(shown >= 8, "interjection: the guard shows his tell for %d ticks (8 or more)" % shown)
	_expect(chased and cleared, "chase: the dive starts on the cue and clears at the end (%s, %s)" % [str(chased), str(cleared)])
	print("round 10: ease keeps the clock; cash-in 2 ticks; held hit hangs; air tech plays; interjection tell shown %d ticks; chase dive starts and clears" % shown)


func _test_pieces() -> void:
	AnimData.load_every_wave()
	RenderAnim._fighters.clear()
	# the mannequin and the guards play the common pool: the same key sets by the same names
	_expect(AnimData.ensure_fighter("REFERENCE") == "common" and AnimData.ensure_fighter("guard") == "common", "pieces: the training dummy and the guard play the common row (%s, %s)" % [AnimData.ensure_fighter("REFERENCE"), AnimData.ensure_fighter("guard")])
	_expect(AnimData.ensure_fighter("PROTAGONIST") == "protagonist" and AnimData.ensure_fighter("RIVAL") == "antihero", "pieces: the pair keeps its own rows")
	var cl: Dictionary = AnimData.pair_lists["common"]
	var shared_ok: bool = true
	for nm in ["jab", "cross", "backfist", "stomp", "uppercut", "palm_heel", "axe_kick", "rib_shot", "plate_drop", "su_sole_fall"]:
		if not cl.by_name.has(nm) or not AnimData.keysets.has(String(cl.by_name[nm])):
			shared_ok = false
			print("  pieces: the common row has no key set named ", nm)
	_expect(shared_ok, "pieces: the common row names the shared strikes (w1.*, rb.*, rm.*) and the guards' heavy")
	_expect(AnimData.resolve_strike("common", "strike.cross") == "w1.cross" and AnimData.resolve_strike("common", "strike.su_sole_fall") == "gd.su_sole_fall", "pieces: a beat's piece reaches the same key set for the dummy as for the Anti-hero")
	# Combat's new pieces: each is findable by its name, in no pick list, and its contact is solved
	var table := {"protagonist": ["su_blade_fall", "su_palm_arm", "palm_turn"], "antihero": ["jab_fist", "cross_fist", "spear_fist", "su_fist_unwind"], "common": ["su_sole_fall"]}
	var pre := {"protagonist": "pv.", "antihero": "rq.", "common": "gd."}
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	for who in table:
		for nm in table[who]:
			var id: String = String(pre[who]) + String(nm)
			var lst: Dictionary = AnimData.pair_lists[who]
			var listed: bool = (lst.light as Array).has(id) or (lst.heavy as Array).has(id)
			_expect(AnimData.keysets.has(id) and String(lst.by_name.get(nm, "")) == id and not listed, "pieces: %s is findable by name and in no pick list (listed: %s)" % [id, str(listed)])
			var heavy: bool = String(AnimData.keysets[id].weight) == "heavy"
			var sc: Dictionary = _tier_scene(S, who, "super" if heavy else "speed", [nm], [44, 80] if heavy else [30, 50], {}, "heavy" if heavy else "light")
			_expect(int(sc.nan) == 0 and int(sc.screen) == 0 and int(sc.frames) == 2 and float(sc.err) < 0.25 and String(sc.parts[0]) == id, "pieces: %s plays (%d NaN, %d joint violations on screen, contact %.3f rad, played %s)" % [id, int(sc.nan), int(sc.screen), float(sc.err), str(sc.parts)])
	# the beam's cast poses, one a fighter, and the generic pair for a body with none
	var cp := AnimFighter.new(0)
	cp.pair_key = "protagonist"
	var ca := AnimFighter.new(1)
	ca.pair_key = "antihero"
	var cc := AnimFighter.new(0)
	cc.pair_key = "common"
	_expect(cp._cast_id("fire") == "bm.hold.fire_protagonist" and ca._cast_id("charge") == "bm.hold.charge_antihero" and cc._cast_id("fire") == "beam.fire", "pieces: each fighter casts in his own pose, a body with none in the generic one")
	# the cash-in has its own row, which reaches VFX as the super style
	var af0 := AnimFighter.new(0)
	af0.pair_key = "antihero"
	var ci: Dictionary = af0._press_prof({}, "cash_in", {"cash_in": true})
	_expect(AnimData.press.styles.has("cash_in") and int(ci.load_ticks.heavy) == 2 and int(ci.snap_ticks) == 0 and float(AnimData.press.styles.cash_in.squash) == 0.0, "pieces: the cash-in row loads in 2 ticks with no snap and no sink (%s)" % str(ci.load_ticks))
	# the chase's agreed cue: k the blow's number, n an absolute tick; arrive eases the dive out
	var ch := AnimFighter.new(0)
	ch.on_chase("start", 0, 0, 1.0, 100)
	ch.on_chase("blow", 3, 140, 1.5, 120)
	_expect(ch.chase_n == 3 and ch.chase_tick == 140 and ch.chase_state == "blow", "chase: blow 3 is in k (%d) and its contact tick in n (%d)" % [ch.chase_n, ch.chase_tick])
	ch.on_chase("arrive", 0, 150, 1.6, 130)
	_expect(ch.chase_tick == 150 and ch.chase_state == "blow" and ch._chase_arrived_t == 1.6, "chase: arrive keeps the state and records the tick")
	# the opening (the eleventh round): the head snapped back and the arms thrown open, for a few ticks
	var op = AnimData.entries.get("lq.open")
	_expect(op != null and String(op.phases[0].pose) == "lq.open.snap" and String(op.phases[1].pose) == "lq.open.open" and int(op.phases[0].ticks) + int(op.phases[1].ticks) < 12, "opening: the stagger begins with the snap and the open arms, under 12 ticks in all")
	print("pieces: the common row, the new pieces, the cast poses, the cash-in row, the chase cue and the opening")


## The limb planner's plane search (docs/animation/solve-cost.md): `AnimPose._plan_limb` works out what every candidate plane shares once, takes the 72 planes' sines and cosines from a table, and
## evaluates a candidate with the twist, swing and limit shared (`AnimJoints.plan_eval`). It must give the numbers the one-at-a-time version gave, bit for bit; the reference below is that version
## (the code as it was at d34dbbc4), run beside it on seeded random limbs, targets, poles and shapes, with the plane search (an illegal asked-for plane) among them.
func _ref_plane_eval(a0: Vector3, a1: Vector3, phi: float, u: Vector3, l1: float, d: float, cos_a: float, sin_a: float, psi: float, P: Quaternion, s: float, a: int, shape: String) -> Vector3:
	var e_off: Vector3 = u * (l1 * cos_a) + (a0 * cos(phi) + a1 * sin(phi)) * (l1 * sin_a)
	var u1: Vector3 = e_off.normalized()
	var u2: Vector3 = (u * d - e_off).normalized()
	var w: Vector3 = u2 - u1 * u1.dot(u2)
	if w.length() < 0.0001:
		return Vector3.ZERO
	w = w.normalized() * s
	var yb: Vector3 = -u1
	var qa: Quaternion = Basis(w, yb, w.cross(yb)).get_rotation_quaternion()
	var ql: Quaternion = P.inverse() * qa
	var ex: Vector2 = AnimJoints.excess_at(ql, a, shape, psi)
	var tw: float = AnimJoints.twist_of(ql, AnimJoints.axis_of[a])
	var rg: Vector2 = AnimJoints.twist_range_at(a, shape, psi)
	var sa: float = AnimJoints.swing_of(ql, tw, AnimJoints.axis_of[a])
	var strain: float = pow(tw / maxf(absf(rg.y) if tw >= 0.0 else absf(rg.x), 0.05), 2.0) + pow(sa / maxf(AnimJoints._limit_of(ql, a, tw, AnimJoints.axis_of[a], shape), 0.05), 2.0)
	return Vector3(ex.x + ex.y, tw, strain)


func _ref_plan_limb(gq: Array[Quaternion], gp: PackedVector3Array, a: int, b: int, c: int, target: Vector3, pole: Vector3, s: float, shape: String, ease: bool = false) -> Dictionary:
	var A: Vector3 = gp[a]
	var l1: float = (gp[b] - A).length()
	var l2: float = (gp[c] - gp[b]).length()
	var to: Vector3 = target - A
	var u: Vector3 = to.normalized()
	# the joint bends no further than its limit: a target nearer than that is met as near as the limb may fold
	var dmin: float = absf(l1 - l2) + 0.01
	var pmax: float = AnimJoints.hinge_max[b] * AnimJoints.scale_of(shape, "hinge")
	if pmax < PI - 0.05:
		dmin = maxf(dmin, sqrt(maxf(l1 * l1 + l2 * l2 + 2.0 * l1 * l2 * cos(pmax), 0.0)))
	var d: float = clampf(to.length(), dmin, l1 + l2 - 0.01)
	var tgt: Vector3 = A + u * d
	var cos_a: float = (l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d)
	var sin_a: float = sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var cos_b: float = clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0)
	var psi: float = PI - acos(cos_b)   # the flexion at the joint
	var pv: Vector3 = pole - A
	pv = pv - u * pv.dot(u)
	pv = pv.normalized() if pv.length() > 0.001 else Vector3(0, 0, 1)
	var P: Quaternion = gq[AnimRig.parent[a]]
	var rs := Quaternion(Vector3(0, -1, 0), P.inverse() * u)
	var a0: Vector3 = P * (rs * Vector3(-s, 0, 0))   # about the neutral apex: where the joint points when the bone has no twist
	a0 = (a0 - u * a0.dot(u)).normalized()
	var a1: Vector3 = u.cross(a0)
	# the asked-for plane, eased to the neutral one as the limb straightens (its tiny bend could point anywhere and turn the foot or the hand over): a limb
	# going from bent to straight must not jump between the two planes
	var phi0: float = atan2(u.dot(a0.cross(pv)), a0.dot(pv))
	if ease:
		phi0 *= smoothstep(0.08, 0.30, psi)   # (the runtime solves: a limb must not jump between the two planes as it straightens; the bake keeps the hard switch below)
	var phi: float = phi0
	var ev: Vector3 = _ref_plane_eval(a0, a1, phi0, u, l1, d, cos_a, sin_a, psi, P, s, a, shape)
	if not ease and psi < 0.21:
		phi = 0.0
		ev = _ref_plane_eval(a0, a1, 0.0, u, l1, d, cos_a, sin_a, psi, P, s, a, shape)
	elif ev.x > 0.0001:
		# a limb whose asked-for plane is illegal takes the legal plane nearest to it
		var best: float = 1.0e9
		var bphi: float = 0.0
		var k: int = 0
		while k < 72:
			var ph: float = -PI + float(k) * (TAU / 72.0)
			var e2: Vector3 = _ref_plane_eval(a0, a1, ph, u, l1, d, cos_a, sin_a, psi, P, s, a, shape)
			var dist: float = absf(wrapf(ph - phi0, -PI, PI))
			# the legal plane that strains the joint least (twist and swing each as a share of their range), nearer the asked-for one on a tie: a tuck
			# takes the hip folded forward, not the leg swung back to its limit
			var score: float = e2.x * 100.0 + e2.z + 0.35 * dist
			if score < best:
				best = score
				bphi = ph
			k += 1
		phi = bphi
		ev = _ref_plane_eval(a0, a1, phi, u, l1, d, cos_a, sin_a, psi, P, s, a, shape)
	var E: Vector3 = A + u * (l1 * cos_a) + (a0 * cos(phi) + a1 * sin(phi)) * (l1 * sin_a)
	return {"E": E, "tgt": tgt, "phi": phi, "excess": ev.x, "twist": ev.y, "psi": psi}


func _test_plan_limb_same() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var poses: Array = []
	for id in ["stance.aggressive", "stance.defensive", "stance.evasive", "stance.escape", "move.dash", "approach.launch"]:
		if AnimData.pose_exists(id):
			poses.append(id)
	var shapes: Array = [""]
	for k in AnimJoints.shape_scale.keys():
		shapes.append(String(k))
	var limbs: Array = [["upper_arm_r", "forearm_r", "hand_r", 1.0], ["upper_arm_l", "forearm_l", "hand_l", 1.0], ["thigh_r", "shin_r", "foot_r", -1.0], ["thigh_l", "shin_l", "foot_l", -1.0]]
	var gq: Array[Quaternion] = []
	var gp := PackedVector3Array()
	gq.resize(AnimRig.N)
	gp.resize(AnimRig.N)
	var cases: int = 0
	var differ: Array = []
	var scans0: int = AnimPose.plan_scans
	for pid in poses:
		var p: AnimPose = AnimData.pose(pid)
		AnimPose.fk(p.q, p.hips, gq, gp)
		for lb in limbs:
			var a: int = AnimRig.index[lb[0]]
			var b: int = AnimRig.index[lb[1]]
			var c: int = AnimRig.index[lb[2]]
			var reach: float = (gp[b] - gp[a]).length() + (gp[c] - gp[b]).length()
			for n in range(90):
				var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
				var tgt: Vector3 = gp[a] + dir * reach * rng.randf_range(0.2, 1.15)
				var pole: Vector3 = gp[b] + Vector3(rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0))
				var shp: String = String(shapes[rng.randi_range(0, shapes.size() - 1)])
				var ease: bool = rng.randf() < 0.5
				var pn: Dictionary = AnimPose._plan_limb(gq, gp, a, b, c, tgt, pole, float(lb[3]), shp, ease)
				var pr: Dictionary = _ref_plan_limb(gq, gp, a, b, c, tgt, pole, float(lb[3]), shp, ease)
				cases += 1
				for key in ["E", "tgt", "phi", "excess", "twist", "psi"]:
					if pn[key] != pr[key]:
						differ.append("%s %s %s %s: %s against %s" % [pid, lb[0], shp, key, str(pn[key]), str(pr[key])])
						break
	var scans: int = AnimPose.plan_scans - scans0
	_expect(differ.is_empty(), "plan limb: the plan is the one-at-a-time version's, bit for bit (%d random limbs; not: %s)" % [cases, str(differ.slice(0, 3))])
	_expect(scans >= 150, "plan limb: the plane search was run in %d of the %d cases (150 asked for)" % [scans, cases])
	print("plan limb: %d random limbs over %d poses and %d shapes, %d of them through the 72-plane search: the same numbers as the one-at-a-time version" % [cases, poses.size(), shapes.size(), scans])


func _arm_wings(id: String) -> int:
	var p: AnimPose = AnimData.pose(id)
	var gq: Array[Quaternion] = []
	var gp := PackedVector3Array()
	gq.resize(AnimRig.N)
	gp.resize(AnimRig.N)
	AnimPose.fk(p.q, p.hips, gq, gp)
	var n: int = 0
	for side in ["r", "l"]:
		var sh: Vector3 = gp[AnimRig.index["upper_arm_" + side]]
		var el: Vector3 = gp[AnimRig.index["forearm_" + side]]
		var wr: Vector3 = gp[AnimRig.index["hand_" + side]]
		var flex: float = 180.0 - rad_to_deg((sh - el).normalized().angle_to((wr - el).normalized()))
		if flex > 50.0 and el.y > sh.y + 2.0 and el.y - wr.y > 8.0 and el.x < sh.x - 4.0:
			n += 1
	return n


func _test_arms() -> void:
	AnimData.load_every_wave()
	# the chicken wing (homework 4: "arms still seem to bend in weird, unnatural ways"): an elbow carried above and behind its shoulder with the forearm hanging down from it
	var wings: int = 0
	var total: int = 0
	var worst: Array = []
	for id in AnimData.poses:
		var s: String = String(id)
		if not (s.ends_with(".contact") or s.ends_with(".follow")):
			continue
		total += 1
		var w: int = _arm_wings(s)
		wings += w
		if w > 0 and worst.size() < 8:
			worst.append(s)
	_expect(wings <= 8, "arms: %d chicken-wing arms in the %d strike contact and follow keys (8 or fewer; 57 before the pose bake's wing fix): %s" % [wings, total, str(worst)])
	# the air tech (the tenth round; homework 4: "his legs fold up and look strange"): no tuck, the feet stay low
	var tech_ok: bool = true
	for pid in ["rt.air_tech.spread", "rt.air_tech.brace"]:
		var p: AnimPose = AnimData.pose(pid)
		var gq: Array[Quaternion] = []
		var gp := PackedVector3Array()
		gq.resize(AnimRig.N)
		gp.resize(AnimRig.N)
		AnimPose.fk(p.q, p.hips, gq, gp)
		var fy: float = maxf(gp[AnimRig.index["foot_r"]].y, gp[AnimRig.index["foot_l"]].y)
		if fy > 20.0:
			tech_ok = false
			print("  arms: the air tech's %s lifts a foot to %.1f" % [pid, fy])
	_expect(tech_ok, "arms: the air tech keeps both feet low (no tuck)")
	# the mash's beat: the pelvis dips on each blow of a run, never on a tap
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	for who in ["protagonist", "antihero"]:
		var tap: Dictionary = _tier_scene(S, who, "speed", ["cross"], [30])
		var mash: Dictionary = _tier_scene(S, who, "speed", ["cross", "palm_heel", "spear_hand"], [30, 36, 42, 48, 54, 60])
		var ymash: Dictionary = _tier_scene(S, who, "medium", ["double_palm", "roundhouse", "cross_arm_ram"], [34, 48, 62, 76], {}, "heavy")
		_expect(float(tap.get("bob", 0.0)) == 0.0 and float(mash.get("bob", 0.0)) >= 1.0 and float(ymash.get("bob", 0.0)) >= 1.5, "arms: %s the beat is %.2f on a tap, %.2f on an X mash and %.2f on a Y mash" % [who, float(tap.get("bob", 0.0)), float(mash.get("bob", 0.0)), float(ymash.get("bob", 0.0))])
	print("arms: wings %d of %d keys, the air tech's feet low, the mash's beat" % [wings, total])


func _test_pulls() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	# a beam's aim turns both upper arms; the turn is shortened until neither is past its limit (live seed 4 tick 1121 had the last pass pull one 77 degrees)
	var bad: int = 0
	for pid in ["bm.hold.fire_protagonist", "bm.hold.charge_protagonist", "bm.hold.fire_antihero", "bm.hold.charge_antihero", "beam.fire", "beam.charge"]:
		for alpha in [-1.2, -0.6, 0.0, 0.6, 1.2]:
			var af := AnimFighter.new(0)
			af.q = AnimData.pose(pid).q.duplicate()
			af._aim_arms(alpha, 1.0)
			for nm in ["upper_arm_l", "upper_arm_r"]:
				var e: Vector2 = AnimJoints.ball_excess(af.q, AnimRig.index[nm], af._rd.shape_key)
				if e.x + e.y > 0.02:
					bad += 1
	_expect(bad == 0, "pulls: a beam's aim leaves an upper arm past its limit in %d of 60 cases" % bad)
	# the heavies' kicks at their own striking distance: no frame of the last pass pulling over 30 degrees (the pose's own lunge used to leave the hip past the target)
	var dad := DirAccess.open("res://data/anim/waves")
	var offs := {}
	for fn in dad.get_files():
		if String(fn).ends_with(".manifest.json"):
			var mm = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/waves/" + String(fn)))
			for st in mm.get("strikes", []):
				offs[String(st.id)] = float(st.get("offset", 58.0))
	var dist_was: float = _tier_dist
	for pc in [["protagonist", "su_edge_step", "pu.su_edge_step"], ["protagonist", "su_edge_unwind", "pu.su_edge_unwind"], ["antihero", "su_heel", "ru.su_heel"]]:
		_tier_dist = float(offs.get(String(pc[2]), 58.0))
		var r: Dictionary = _tier_scene(S, String(pc[0]), "super", [String(pc[1])], [44], {"windup": 28}, "heavy")
		_expect(int(r.get("fix_n30", 0)) == 0, "pulls: %s at its own range (%.0f) has %d frames of the last pass pulling over 30 degrees" % [String(pc[2]), _tier_dist, int(r.get("fix_n30", 0))])
	# a defender closer than a kick's range: the body gives ground instead of the thigh being pulled back through its limit (data sockets.json limbs.foot.min_fwd)
	var retreat_was: bool = RenderAnim.kick_retreat
	var limits_was: bool = RenderAnim.source_limits
	var closes := {}
	for on in [false, true]:
		RenderAnim.kick_retreat = on
		RenderAnim.source_limits = on
		_tier_dist = 38.0
		var tot: int = 0
		for nm in ["front_kick", "snap_round", "side_kick"]:
			tot += int(_tier_scene(S, "protagonist", "medium", [nm], [44], {"windup": 12}, "heavy").get("fix_n30", 0))
		closes[on] = tot
	RenderAnim.kick_retreat = retreat_was
	RenderAnim.source_limits = limits_was
	_expect(int(closes[true]) == 0 and int(closes[false]) > int(closes[true]), "pulls: three kicks at 38 units pull the last pass over 30 degrees on %d frames without the retreat and the source limits and %d with them" % [int(closes[false]), int(closes[true])])
	# the arm version of the retreat (its own switch `RenderAnim.hand_retreat`, data limbs.hand.min_fwd): a defender at 24 units, nearer than a jab's range, leaves the blow short of him by
	# a few units; the body giving ground brings the fist to him
	var hand_was: bool = RenderAnim.hand_retreat
	var gaps := {}
	for on in [false, true]:
		RenderAnim.hand_retreat = on
		_tier_dist = 24.0
		var g: float = 0.0
		for nm in ["jab", "cross", "palm_heel", "spear_hand", "hook"]:
			g = maxf(g, float(_tier_scene(S, "antihero", "speed", [nm], [30], {}, "light").get("gap", 0.0)))
		gaps[on] = g
	RenderAnim.hand_retreat = hand_was
	_expect(float(gaps[true]) <= 3.0 and float(gaps[false]) > float(gaps[true]) + 2.0, "pulls: a hand blow at 24 units ends %.1f short of the defender without the arm's retreat and %.1f with it" % [float(gaps[false]), float(gaps[true])])
	_tier_dist = dist_was
	print("pulls: a beam's aim stays inside the limits; the three heavies' kicks need no big correction at their range")


# ---- the wide net (homework 4b): the bends that read as wrong, sampled on every tick of the nine cells; and the styles' distinctness measured on the same samples
const CELLS := ["xtap", "xmash", "xhold", "ytap", "ymash", "yhold", "btap", "bmash", "bhold"]
const CELL_CONTACTS := {"xtap": [30], "xmash": [30, 36, 42, 48, 54, 60, 66, 72], "xhold": [30, 46, 50, 54, 59, 65, 73, 84], "ytap": [44], "ymash": [34, 48, 62, 76, 90], "yhold": [66], "btap": [60], "bmash": [44, 72, 100, 128], "bhold": [86]}
var _bn_on: bool = false
var _bn_tag: String = ""
var _bn_rows: Array = []


## One tick of a fighter, kept for the scans: the joints of both arms and legs in the model's frame, the wrist's and the upper arm's local rotations, the stage D audit (what the layers
## left past a limit before the last pass), the last pass's correction, and which arm is striking.
func _bend_sample(who: String, k: int, af: AnimFighter) -> void:
	var r := {"tag": _bn_tag, "who": who, "k": k}
	var ix: Dictionary = AnimRig.index
	r["pel"] = af.socket("pelvis")
	r["head"] = af.socket("head")
	for side in ["r", "l"]:
		var d := {}
		d["hand_a"] = rad_to_deg(2.0 * acos(clampf(absf(af.q[ix["hand_" + side]].w), 0.0, 1.0)))
		d["hand_q"] = af.q[ix["hand_" + side]]
		d["ua_q"] = af.q[ix["upper_arm_" + side]]
		var sh: Vector3 = af.socket("upper_arm_" + side)
		var el: Vector3 = af.socket("forearm_" + side)
		var wr: Vector3 = af.socket("hand_" + side)
		d["sh"] = sh
		d["el"] = el
		d["wr"] = wr
		d["flex"] = 180.0 - rad_to_deg((sh - el).normalized().angle_to((wr - el).normalized()))
		var hp: Vector3 = af.socket("thigh_" + side)
		var kn: Vector3 = af.socket("shin_" + side)
		var ft: Vector3 = af.socket("foot_" + side)
		d["hip"] = hp
		d["kn"] = kn
		d["ft"] = ft
		d["kflex"] = 180.0 - rad_to_deg((hp - kn).normalized().angle_to((ft - kn).normalized()))
		r[side] = d
	var sl: String = ""
	if (af._ci_w > 0.01 or af._part != "") and String(af._ci_limb).contains("_"):
		sl = String(af._ci_limb).substr(String(af._ci_limb).length() - 1)
		if af._ci_side:
			sl = "l" if sl == "r" else "r"
	r["strike"] = sl
	r["ttc"] = int(af.press.get("ticks_to_contact", 99)) if not af.press.is_empty() else 99
	r["D"] = (af.audit.get("D", []) as Array).duplicate()
	r["fix"] = rad_to_deg(float(af.debug.get("limit_fix", 0.0)))
	_bn_rows.append(r)


## The nine cells of both fighters at the frame rate (`same_piece`: every style of a button throws the same piece, so what differs is the style and not the piece).
func _run_cells(same_piece: bool) -> void:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var press_was: bool = RenderAnim.press_styles
	var audit_was: bool = RenderAnim.joint_audit
	var dmg_was: bool = _tier_damage
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.press_styles = true
	RenderAnim.joint_audit = true
	RenderAnim.ground_feet = false
	_tier_damage = true
	_bn_on = true
	_bn_rows.clear()
	for who in ["protagonist", "antihero"]:
		var burst: Array = ["cross", "pm.palm_rise", "palm_heel", "spear_hand", "pm.back_chop", "jab"] if who == "protagonist" else ["cross", "rm.gut_rise", "palm_heel", "spear_hand", "rm.arm_chop", "jab"]
		var sup: Array = ["su_drive", "su_turn"] if who == "protagonist" else ["su_ram", "su_heel"]
		var med: Array = ["double_palm", "roundhouse", "cross_arm_ram", "spinning_heel", "axe_kick"]
		var xl: Array = ["cross", "palm_heel", "spear_hand"]
		var xm: Array = ["cross", "palm_heel", "spear_hand", "jab"]
		var btap: Array = ["su_edge_unwind"] if who == "protagonist" else ["su_plate"]
		var yhold: Array = ["roundhouse"]
		if same_piece:
			burst = ["cross"]
			sup = [sup[0]]
			med = ["double_palm"]
			xl = ["cross"]
			xm = ["cross"]
			btap = sup
			yhold = med
		_bn_tag = "xtap"
		_tier_scene(S, who, "speed", xl, CELL_CONTACTS.xtap, {}, "light")
		_bn_tag = "xmash"
		_tier_scene(S, who, "speed", xm, CELL_CONTACTS.xmash, {}, "light")
		_bn_tag = "xhold"
		_tier_scene(S, who, "burst", burst, CELL_CONTACTS.xhold, {}, "light")
		_bn_tag = "ytap"
		_tier_scene(S, who, "medium", med, CELL_CONTACTS.ytap, {"windup": 12}, "heavy")
		_bn_tag = "ymash"
		_tier_scene(S, who, "medium", med, CELL_CONTACTS.ymash, {}, "heavy")
		_bn_tag = "yhold"
		_tier_scene(S, who, "medium", yhold, CELL_CONTACTS.yhold, {"windup": 42}, "heavy")
		_bn_tag = "btap"
		_tier_scene(S, who, "super", btap, CELL_CONTACTS.btap, {"windup": 28}, "heavy")
		_bn_tag = "bmash"
		_tier_scene(S, who, "super", sup, CELL_CONTACTS.bmash, {}, "heavy")
		_bn_tag = "bhold"
		_tier_scene(S, who, "super", [sup[0]], CELL_CONTACTS.bhold, {"windup": 62}, "heavy")
	_bn_on = false
	RenderAnim.press_styles = press_was
	RenderAnim.joint_audit = audit_was
	RenderAnim.ground_feet = ground_was
	_tier_damage = dmg_was


## The counts of each kind of bend over the samples: wing (the elbow up and behind its shoulder, the forearm hanging), hyper (an elbow or knee bent the wrong way), overfold (past its end),
## wrist70 (a wrist turned past 70 degrees), wristjerk (a wrist turned 35 degrees in one tick), uajerk (an upper arm turned 45 degrees in one tick), elbowflip (the elbow's plane turned
## 80 degrees in one tick), kneein (a planted knee 5 units in off the hip-to-foot line, bent), stageD (what the layers left past a limit before the last pass), pull20 (frames the last pass
## corrected by more than 20 degrees); and f_ the three that are the FREE arm's (the arm that is not striking).
func _bend_counts() -> Dictionary:
	var c := {"wing": 0, "hyper": 0, "overfold": 0, "wrist70": 0, "wristjerk": 0, "uajerk": 0, "elbowflip": 0, "kneein": 0, "stageD": 0, "pull20": 0, "f_uajerk": 0, "f_elbowflip": 0, "f_wing": 0, "arrival_uajerk": 0, "arrival_elbowflip": 0}
	var groups := {}
	for r in _bn_rows:
		var key: String = "%s:%s" % [r.tag, r.who]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(r)
	for key in groups:
		var prev := {}
		for r in groups[key]:
			if float(r.fix) > 20.0:
				c.pull20 += 1
			for e in r.D:
				var w: String = String(e[0])
				if w == "hinge wrong way":
					c.hyper += 1
				elif w == "hinge past end":
					c.overfold += 1
				else:
					c.stageD += 1
			for side in ["r", "l"]:
				var d: Dictionary = r[side]
				var free: bool = String(r.strike) != side
				var arrival: bool = int(r.ttc) >= 0 and int(r.ttc) <= 2   # the two ticks to a blow's contact, and the contact tick: the blow's own deadline (the sim announces most blows fewer than four ticks ahead)
				var tor: Vector3 = r.head - r.pel
				var upright: bool = absf(tor.x) < 0.6 * tor.y   # a wing is a bend judged against up: a body laid over in flight or a fall has none
				if upright and float(d.flex) > 50.0 and d.el.y > d.sh.y + 2.0 and d.el.y - d.wr.y > 8.0 and d.el.x < d.sh.x - 4.0:
					c.wing += 1
					if free:
						c.f_wing += 1
				if float(d.hand_a) > 70.0:
					c.wrist70 += 1
				var line: Vector3 = d.ft - d.hip
				var t: float = clampf((d.kn - d.hip).dot(line) / maxf(line.length_squared(), 0.001), 0.0, 1.0)
				var on_line: Vector3 = d.hip + line * t
				var lat: float = (d.kn.z - on_line.z) * (1.0 if side == "r" else -1.0)
				if lat < -5.0 and float(d.kflex) > 30.0 and d.ft.y < 8.0:
					c.kneein += 1
				if prev.has(side):
					var p: Dictionary = prev[side]
					if rad_to_deg((d.hand_q as Quaternion).angle_to(p.hand_q)) > 35.0:
						c.wristjerk += 1
					if rad_to_deg((d.ua_q as Quaternion).angle_to(p.ua_q)) > 45.0:
						c.uajerk += 1
						if free:
							if arrival:
								c.arrival_uajerk += 1
							else:
								c.f_uajerk += 1
					var a1: Vector3 = (d.wr - d.sh).normalized()
					var e1: Vector3 = (d.el - d.sh) - a1 * (d.el - d.sh).dot(a1)
					var b1: Vector3 = (p.wr - p.sh).normalized()
					var e0: Vector3 = (p.el - p.sh) - b1 * (p.el - p.sh).dot(b1)
					if float(d.flex) > 35.0 and float(p.flex) > 35.0 and e1.length() > 3.0 and e0.length() > 3.0 and rad_to_deg(e1.angle_to(e0)) > 80.0:
						c.elbowflip += 1
						if free:
							if arrival:
								c.arrival_elbowflip += 1
							else:
								c.f_elbowflip += 1
				prev[side] = d
	return c


func _test_bends() -> void:
	AnimData.load_every_wave()
	_run_cells(false)
	var c: Dictionary = _bend_counts()
	# the thresholds are what the scan read after the fixes (before them: wing 58, overfold 4, uajerk 151, elbowflip 64, stageD 115, pull20 38), with a little room. The arm's snaps in the two
	# ticks to a blow's contact ("arrival") are the blow's own deadline (the sim announces most blows fewer than four ticks ahead): counted, bounded, not removed
	_expect(int(c.hyper) == 0 and int(c.overfold) == 0, "bends: an elbow or a knee bent the wrong way or past its end on %d + %d frames of the nine cells (0 allowed)" % [int(c.hyper), int(c.overfold)])
	_expect(int(c.wrist70) == 0 and int(c.wristjerk) == 0, "bends: a wrist past 70 degrees on %d frames and turned 35 degrees in a tick on %d (0 allowed)" % [int(c.wrist70), int(c.wristjerk)])
	_expect(int(c.kneein) == 0, "bends: a planted knee in off its line on %d frames (0 allowed)" % int(c.kneein))
	_expect(int(c.stageD) <= 4 and int(c.pull20) <= 2, "bends: %d frames left past a limit by the layers (4 or fewer), %d the last pass corrected by over 20 degrees (2 or fewer)" % [int(c.stageD), int(c.pull20)])
	_expect(int(c.f_uajerk) <= 6 and int(c.f_elbowflip) <= 3, "bends: the free arm's upper arm turned 45 degrees in one tick outside the blow's last two ticks on %d frames (6 or fewer) and its elbow's plane flipped on %d (3 or fewer)" % [int(c.f_uajerk), int(c.f_elbowflip)])
	_expect(int(c.arrival_uajerk) <= 75 and int(c.arrival_elbowflip) <= 35, "bends: the free arm's snaps in the last two ticks to a contact: %d upper-arm turns of 45 degrees (75 or fewer; 65 before) and %d elbow flips (35 or fewer; 29 before)" % [int(c.arrival_uajerk), int(c.arrival_elbowflip)])
	_expect(int(c.f_wing) <= 24 and int(c.wing) <= 62, "bends: the free arm a chicken wing on %d frames (24 or fewer; 19 before), either arm on %d (62 or fewer; 58 before)" % [int(c.f_wing), int(c.wing)])
	print("bends: nine cells x two fighters at 60 Hz, %s" % str(c))


## The body's lead-in (docs/animation/lead-in.md): a listed blow's body (hips, spine, legs, free arm) eases into the contact key over the last ticks instead of taking it on the one tick, and the contact
## tick itself is the same. Every blow of the split's Y and B pools is listed (50 key sets, docs/animation/lead-in.md); a blow outside them plays the same with and without it.
func _lead_run(S: SimState, who: String, style: String, piece: String, contacts: Array, extra: Dictionary, on: bool) -> Array:
	RenderAnim.lead_in = on
	_bn_rows.clear()
	_bn_tag = piece
	_tier_scene(S, who, style, [piece], contacts, extra, "heavy")
	return _bn_rows.duplicate()


func _test_lead_in() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var press_was: bool = RenderAnim.press_styles
	var ground_was: bool = RenderAnim.ground_feet
	var on_was: bool = RenderAnim.lead_in
	RenderAnim.press_styles = true
	RenderAnim.ground_feet = false
	_tier_damage = true
	_bn_on = true
	var cases := [
		["antihero", "medium", "stomp", [34, 48, 62], 48],
		["protagonist", "medium", "stomp", [34, 48, 62], 48],
		["antihero", "super", "su_ram", [44, 72, 100], 72],
		["protagonist", "super", "su_drive", [44, 72, 100], 72],
		["antihero", "medium", "rising_knee", [34, 48, 62], 48],
		["protagonist", "medium", "haymaker", [34, 48, 62], 48],
		["antihero", "super", "su_knee", [44, 72, 100], 72],
		["protagonist", "super", "su_knee_legs", [44, 72, 100], 72],
	]
	var worst_end: float = 0.0
	var line: Array = []
	for cs in cases:
		var off: Array = _lead_run(S, cs[0], cs[1], cs[2], cs[3], {}, false)
		var on: Array = _lead_run(S, cs[0], cs[1], cs[2], cs[3], {}, true)
		var c: int = int(cs[4])
		var by_off := {}
		var by_on := {}
		for r in off:
			by_off[int(r.k)] = r
		for r in on:
			by_on[int(r.k)] = r
		var step_off: float = float(by_off[c].pel.x) - float(by_off[c - 1].pel.x)
		var step_on: float = float(by_on[c].pel.x) - float(by_on[c - 1].pel.x)
		var free: String = "l" if String(by_on[c].strike) == "r" else "r"
		var ua := func(by: Dictionary) -> float:
			var a: Quaternion = by[c][free].ua_q
			var b: Quaternion = by[c - 1][free].ua_q
			return rad_to_deg(2.0 * acos(clampf(absf(a.dot(b)), 0.0, 1.0)))
		var turn_off: float = ua.call(by_off)
		var turn_on: float = ua.call(by_on)
		# the contact tick is the key it always was: the pelvis and both hands within half a unit of where they were
		var end: float = (by_on[c].pel - by_off[c].pel).length()
		for side in ["r", "l"]:
			end = maxf(end, (by_on[c][side].wr - by_off[c][side].wr).length())
		worst_end = maxf(worst_end, end)
		_expect(step_on <= 0.6 * step_off and turn_on <= 0.5 * turn_off, "lead-in: %s %s: the pelvis steps %.1f on the contact tick (%.1f without) and the free upper arm turns %.0f degrees (%.0f without); at most 0.6 and 0.5 of the before" % [cs[0], cs[2], step_on, step_off, turn_on, turn_off])
		_expect(end <= 0.5, "lead-in: %s %s: the contact tick moved by %.2f units (0.5 allowed)" % [cs[0], cs[2], end])
		line.append("%s %.1f/%.1f %.0f/%.0f" % [cs[2], step_on, step_off, turn_on, turn_off])
	# every row names a key set and keeps its lists in range (at most six ticks, each a weight from 0 to 1)
	var rows: Dictionary = AnimData.lead_in.get("pieces", {})
	var bad_rows: Array = []
	for id in rows:
		if not AnimData.keysets.has(id):
			bad_rows.append("%s (no such key set)" % id)
			continue
		for k in ["weights", "arm", "solve"]:
			if rows[id].has(k):
				var ls: Array = rows[id][k]
				var ok: bool = ls.size() >= 1 and ls.size() <= 6
				for w in ls:
					ok = ok and float(w) >= 0.0 and float(w) <= 1.0
				if not ok:
					bad_rows.append("%s %s" % [id, k])
	_expect(bad_rows.is_empty() and rows.size() >= 49, "lead-in: %d rows (49 or more: every blow of the split's Y and B pools but the two-handed double hammer, whose peak is the blow's picture), every one a key set with lists of 1 to 6 weights in 0 to 1: %s" % [rows.size(), str(bad_rows.slice(0, 4))])
	# a blow that is not listed plays the same with it as without
	var same: float = 0.0
	for pc in [["antihero", "medium", "double_palm"], ["protagonist", "medium", "spear_hand"]]:
		var off2: Array = _lead_run(S, pc[0], pc[1], pc[2], [34, 48, 62], {}, false)
		var on2: Array = _lead_run(S, pc[0], pc[1], pc[2], [34, 48, 62], {}, true)
		_expect(off2.size() == on2.size() and off2.size() > 0, "lead-in: %s %s was sampled both ways" % [pc[0], pc[2]])
		for i in range(mini(off2.size(), on2.size())):
			same = maxf(same, (off2[i].pel - on2[i].pel).length())
			for side in ["r", "l"]:
				same = maxf(same, (off2[i][side].wr - on2[i][side].wr).length())
	_expect(same == 0.0, "lead-in: a blow that is not listed differs by %.4f units with the lead-in on (0 allowed)" % same)
	RenderAnim.lead_in = on_was
	_bn_on = false
	RenderAnim.press_styles = press_was
	RenderAnim.ground_feet = ground_was
	print("lead-in: pelvis step and free upper-arm turn on the contact tick, with and without: %s; contact tick off by at most %.2f units; unlisted blows identical (%.4f)" % [", ".join(PackedStringArray(line)), worst_end, same])


## The follow-through (docs/animation/follow-through.md): in a mashed string the next blow's wind-up takes over while the last blow's contact solve is still in force, and the pelvis used to be pulled 10
## to 20 units in the one tick it let go; now it lets go over a few. A listed blow's body also sinks and drives on after the contact. The contact tick is the same pose, and a single blow that is not listed
## plays the same with and without it.
func _follow_run(S: SimState, who: String, style: String, piece: String, contacts: Array, on: bool) -> Array:
	RenderAnim.follow_through = on
	_bn_rows.clear()
	_bn_tag = piece
	_tier_scene(S, who, style, [piece], contacts, {}, "heavy")
	return _bn_rows.duplicate()


func _test_follow_through_run() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var press_was: bool = RenderAnim.press_styles
	var ground_was: bool = RenderAnim.ground_feet
	var ft_was: bool = RenderAnim.follow_through
	RenderAnim.press_styles = true
	RenderAnim.ground_feet = false
	_tier_damage = true
	_bn_on = true
	var line: Array = []
	var worst_end: float = 0.0
	for cs in [["antihero", "super", "su_ram"], ["protagonist", "super", "su_drive"], ["antihero", "super", "su_heel"], ["protagonist", "super", "su_blade_jaw"]]:
		var off: Array = _follow_run(S, cs[0], cs[1], cs[2], [44, 72, 100], false)
		var on: Array = _follow_run(S, cs[0], cs[1], cs[2], [44, 72, 100], true)
		var by_off := {}
		var by_on := {}
		for r in off:
			by_off[int(r.k)] = r
		for r in on:
			by_on[int(r.k)] = r
		var c: int = 72
		var step_off: float = 0.0
		var step_on: float = 0.0
		for k in range(c + 1, c + 14):
			step_off = maxf(step_off, absf(float(by_off[k].pel.x) - float(by_off[k - 1].pel.x)))
			step_on = maxf(step_on, absf(float(by_on[k].pel.x) - float(by_on[k - 1].pel.x)))
		var end: float = (by_on[c].pel - by_off[c].pel).length()
		worst_end = maxf(worst_end, end)
		_expect(step_on <= 12.0 and step_on <= 0.75 * step_off, "follow-through: %s %s: the pelvis steps at most %.1f units a tick in the 13 ticks after the second blow's contact (%.1f without; at most 12 and 0.75 of the before)" % [cs[0], cs[2], step_on, step_off])
		_expect(end <= 0.5, "follow-through: %s %s: the second contact tick moved by %.2f units (0.5 allowed)" % [cs[0], cs[2], end])
		line.append("%s %.1f/%.1f" % [cs[2], step_on, step_off])
	# one blow that is not listed, thrown alone: the same with it as without
	var same: float = 0.0
	for pc in [["antihero", "medium", "twin_spear"], ["protagonist", "medium", "spear_hand"]]:   # two light blows no follow-through row lists (double_palm was one until the heavy rows were added, 2026-12-18)
		var off2: Array = _follow_run(S, pc[0], pc[1], pc[2], [44], false)
		var on2: Array = _follow_run(S, pc[0], pc[1], pc[2], [44], true)
		_expect(off2.size() == on2.size() and off2.size() > 0, "follow-through: %s was sampled both ways" % pc[2])
		for i in range(mini(off2.size(), on2.size())):
			same = maxf(same, (off2[i].pel - on2[i].pel).length())
			for side in ["r", "l"]:
				same = maxf(same, (off2[i][side].wr - on2[i][side].wr).length())
	_expect(same == 0.0, "follow-through: a lone blow that is not listed differs by %.4f units with the follow-through on (0 allowed)" % same)
	# the rows: every one names a key set, with a drive and a dip of a few units over at most 20 ticks
	var rows: Dictionary = AnimData.follow_through.get("pieces", {})
	var bad_rows: Array = []
	for id in rows:
		var r: Dictionary = rows[id]
		if not AnimData.keysets.has(id) or float(r.get("drive", 0.0)) < 0.0 or float(r.get("drive", 0.0)) > 8.0 or float(r.get("dip", 0.0)) < 0.0 or float(r.get("dip", 0.0)) > 6.0 or float(r.get("ticks", 10)) < 4.0 or float(r.get("ticks", 10)) > 20.0:
			bad_rows.append(id)
	_expect(bad_rows.is_empty() and rows.size() >= 50, "follow-through: %d rows (50 or more), each a key set with a drive of 0 to 8, a dip of 0 to 6 and 4 to 20 ticks: %s" % [rows.size(), str(bad_rows.slice(0, 4))])
	RenderAnim.follow_through = ft_was
	_bn_on = false
	RenderAnim.press_styles = press_was
	RenderAnim.ground_feet = ground_was
	print("follow-through: biggest pelvis step in the 13 ticks after a mashed string's second contact, with and without: %s; second contact tick off by at most %.2f units; a lone unlisted blow identical (%.4f); %d rows" % [", ".join(PackedStringArray(line)), worst_end, same, rows.size()])


## The solve's carry and the striking arm's release (docs/animation/solve-carry.md): the body of a listed blow drives on after the contact through the contact solve, so the hand stays where it landed while the
## pelvis goes the row's drive further than without one (the old route, through the target, let the solve take part of it back); and the striking arm's upper arm turns at most 36 degrees a tick in the thirteen
## ticks after the contact, where the solve and the follow key used to hand it over in a pop.
func _carry_run(S: SimState, who: String, style: String, piece: String, mode: int) -> Array:
	var saved: Dictionary = AnimData.follow_through.duplicate(true)
	if mode == 0:
		for id in AnimData.follow_through.get("pieces", {}):
			AnimData.follow_through["pieces"][id]["drive"] = 0.0   # mode 0: no drive at all
	RenderAnim.carry_solve = mode == 2
	_bn_rows.clear()
	_bn_tag = piece
	_tier_scene(S, who, style, [piece], [60], {}, "heavy")
	AnimData.follow_through = saved
	return _bn_rows.duplicate()


func _test_solve_carry_run() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var press_was: bool = RenderAnim.press_styles
	var ground_was: bool = RenderAnim.ground_feet
	var cs_was: bool = RenderAnim.carry_solve
	RenderAnim.press_styles = true
	RenderAnim.ground_feet = false
	_tier_damage = true
	_bn_on = true
	var c: int = 60
	var line: Array = []
	var ua := func(by: Dictionary, k: int, side: String) -> float:
		var a: Quaternion = by[k][side].ua_q
		var b: Quaternion = by[k - 1][side].ua_q
		return rad_to_deg(2.0 * acos(clampf(absf(a.dot(b)), 0.0, 1.0)))
	for cs in [["antihero", "su_ram"], ["antihero", "su_fist_heave"], ["protagonist", "su_drive"], ["protagonist", "su_palm_arm"]]:
		var by0 := {}
		var by1 := {}
		var by2 := {}
		for r in _carry_run(S, cs[0], "super", cs[1], 0):
			by0[int(r.k)] = r
		for r in _carry_run(S, cs[0], "super", cs[1], 1):
			by1[int(r.k)] = r
		for r in _carry_run(S, cs[0], "super", cs[1], 2):
			by2[int(r.k)] = r
		var side: String = String(by2[c].strike)
		var gain_old: float = 0.0
		var gain_new: float = 0.0
		var drift_none: float = 0.0
		var drift_new: float = 0.0
		for k in range(c + 1, c + 7):
			gain_old = maxf(gain_old, float(by1[k].pel.x) - float(by0[k].pel.x))
			gain_new = maxf(gain_new, float(by2[k].pel.x) - float(by0[k].pel.x))
		for k in range(c + 1, c + 5):
			drift_none = maxf(drift_none, absf(float(by0[k][side].wr.x) - float(by0[c][side].wr.x)))
			drift_new = maxf(drift_new, absf(float(by2[k][side].wr.x) - float(by2[c][side].wr.x)))
		var end: float = (by2[c].pel - by0[c].pel).length()
		_expect(gain_new >= 3.0 and gain_new >= gain_old, "solve carry: %s %s: the drive takes the pelvis %.1f units further than no drive in the 6 ticks after the contact (%.1f by the old route; at least 3, and no less than the old)" % [cs[0], cs[1], gain_new, gain_old])
		_expect(drift_new <= drift_none + 1.0, "solve carry: %s %s: the striking hand drifts %.1f units from where it landed in the 4 ticks after (%.1f with no drive; at most 1 more)" % [cs[0], cs[1], drift_new, drift_none])
		_expect(end <= 0.5, "solve carry: %s %s: the contact tick moved by %.2f units (0.5 allowed)" % [cs[0], cs[1], end])
		line.append("%s %.1f/%.1f drift %.1f/%.1f" % [cs[1], gain_new, gain_old, drift_new, drift_none])
	var rel_line: Array = []
	for cs in [["antihero", "su_hook"], ["antihero", "su_plate"], ["antihero", "su_hammer"]]:
		var by_off2 := {}
		var by_on2 := {}
		for r in _carry_run(S, cs[0], "super", cs[1], 1):
			by_off2[int(r.k)] = r
		for r in _carry_run(S, cs[0], "super", cs[1], 2):
			by_on2[int(r.k)] = r
		var side2: String = String(by_on2[c].strike)
		var w_off: float = 0.0
		var w_on: float = 0.0
		for k in range(c + 1, c + 14):
			w_off = maxf(w_off, ua.call(by_off2, k, side2))
			w_on = maxf(w_on, ua.call(by_on2, k, side2))
		_expect(w_on <= 36.0 and w_on <= w_off, "solve carry: %s: the striking upper arm turns at most %.0f degrees a tick after the contact (%.0f without; at most 36 and no more than without)" % [cs[1], w_on, w_off])
		rel_line.append("%s %.0f/%.0f" % [cs[1], w_on, w_off])
	var ft: Dictionary = AnimData.follow_through
	_expect(float(ft.get("release_deg", 0.0)) >= 10.0 and float(ft.get("release_deg", 0.0)) <= 90.0, "solve carry: release_deg is in 10 to 90")
	RenderAnim.carry_solve = cs_was
	_bn_on = false
	RenderAnim.press_styles = press_was
	RenderAnim.ground_feet = ground_was
	print("solve carry: the drive takes the pelvis this far past no drive (solve route / old route), and the striking hand drifts (with / none): %s; striking upper arm worst turn after the contact, with and without: %s" % [", ".join(PackedStringArray(line)), ", ".join(PackedStringArray(rel_line))])


## The pulled frames (homework 4b): every key set of both fighters, at the study's 60 units and at its own striking range, none of them with a frame of the last pass pulling over 30 degrees,
## at most two over 20.
## The contact-key pass (docs/animation/guard-pass.md): the free hand of every strike's contact key is within its goal of the stance guard (20 units for a hand blow, 30 for a kick, in the chest's frame).
func _test_guard() -> void:
	var rs: Array = preload("res://render/anim/tools/guard_scan.gd").rows(20.0, 30.0, false)
	var over: Array = []
	var worst: float = 0.0
	for r in rs:
		worst = maxf(worst, float(r.err))
		if float(r.err) > float(r.goal):
			over.append("%s %.1f" % [r.id, float(r.err)])
	_expect(over.is_empty(), "guard: %d of %d free hands on a contact key are past their goal from the stance guard (worst %.1f; 0 allowed; before the pass 28 of 149): %s" % [over.size(), rs.size(), worst, str(over.slice(0, 5))])
	# the pass is data: every row of data/anim/guard_pass.json names a contact key that exists
	var gp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/guard_pass.json")).get("contacts", {})
	var missing: Array = []
	for id in gp:
		if not AnimData.poses.has(id):
			missing.append(id)
	_expect(missing.is_empty(), "guard: every row of the pass names a contact key that is baked (%s missing)" % str(missing.slice(0, 4)))
	print("guard: %d free hands, worst %.1f from the guard, %d rows in the pass" % [rs.size(), worst, gp.size()])


## RG0 (docs/animation/ragdoll-physics-paper.md): a launch flails its own way, the same way on every replay; a hit on the back arches and a hit on the front folds.
func _test_ragdoll_vary() -> void:
	AnimRagdoll.setup()
	var run := func(slot: int, n: int, flights: int) -> PackedFloat32Array:
		var rd := AnimRagdoll.new()
		rd.set_flail_seed(slot, n, flights)
		rd.w_flail = 1.0
		for k in range(40):
			rd.step(1.0 / 60.0, Vector2(900.0, 0.0), Vector2.ZERO, 0.85, 1.0, 5.0 + float(k) / 60.0)
		return rd.th.duplicate()
	var a: PackedFloat32Array = run.call(0, 1, 1)
	var a2: PackedFloat32Array = run.call(0, 1, 1)
	var b: PackedFloat32Array = run.call(0, 2, 2)
	var c: PackedFloat32Array = run.call(1, 1, 1)
	var d_ab: float = 0.0
	var d_ac: float = 0.0
	var d_aa: float = 0.0
	for i in range(AnimRagdoll.N):
		d_ab = maxf(d_ab, absf(a[i] - b[i]))
		d_ac = maxf(d_ac, absf(a[i] - c[i]))
		d_aa = maxf(d_aa, absf(a[i] - a2[i]))
	_expect(d_aa == 0.0 and d_ab > 0.05 and d_ac > 0.05, "ragdoll variety: the same launch flails the same way (%.4f apart), another launch (%.3f rad) and another fighter (%.3f rad) differently" % [d_aa, d_ab, d_ac])
	var h0: float = AnimRagdoll.hash01(3, 7, 11)
	_expect(h0 >= 0.0 and h0 <= 1.0 and h0 == AnimRagdoll.hash01(3, 7, 11) and h0 != AnimRagdoll.hash01(3, 7, 12), "ragdoll variety: the hash is in 0 to 1 and the same for the same integers")
	var fold := AnimRagdoll.new()
	fold.crumple(1.0, 1.0, 1.0)
	var arch := AnimRagdoll.new()
	arch.crumple(1.0, 1.0, -1.0)
	_expect(fold.om[1] * arch.om[1] < 0.0 and fold.om[0] * arch.om[0] < 0.0, "ragdoll side: the spine and the head go opposite ways for a hit on the front (%.2f, %.2f) and on the back (%.2f, %.2f)" % [fold.om[1], fold.om[0], arch.om[1], arch.om[0]])
	var af := AnimFighter.new(0)
	af.vface = 1.0
	af._rd_rot = PI * 0.5
	var s_front: float = af._hit_side(0.0, 1.0)
	af._rd_rot = -PI * 0.5
	var s_back: float = af._hit_side(0.0, 1.0)
	af._rd_rot = 0.0
	var s_feet: float = af._hit_side(0.0, 1.0)
	_expect(s_front > 0.9 and s_back < -0.9 and s_feet == 1.0, "ragdoll side: a body turned chest-down on the floor reads %.2f (front), turned back-down %.2f (back), upright %.2f (feet first: a plain fold)" % [s_front, s_back, s_feet])
	print("ragdoll variety: launches differ by %.3f rad, the same one repeats exactly, the side of the hit picks fold or arch" % d_ab)


## Flail families and the launch's own power (docs/animation/ragdoll-families.md). Six families, each its own way of going limp or fighting the air, picked by a hash of the slot and the launch number; a light pop flails gently and a full send frantically.
## The flail alone (the springs' target, no pose), 90 ticks, the head, spine, arms, legs and out-of-plane joints measured by how far they swing.
func _rg_fam_run(launch_n: int, speed: float) -> Dictionary:
	var rd := AnimRagdoll.new()
	rd.n_on = AnimRagdoll.N
	rd.set_flail_seed(0, launch_n, 1, speed)
	rd.w_flail = 1.0
	var act := [0.0, 0.0, 0.0, 0.0, 0.0]   # how fast each group moves: the mean angular speed over the flail, rad a second
	var cnt := [0, 0, 0, 0, 0]
	var hist: Array = []
	for k in range(90):
		rd.step(1.0 / 60.0, Vector2(900.0, 0.0), Vector2.ZERO, 0.85, 1.0, 5.0 + float(k) / 60.0)
		hist.append(rd.th.duplicate())
		for i in range(AnimRagdoll.N):
			var g: int = AnimRagdoll.group_of[i]
			act[g] += absf(rd.om[i])
			cnt[g] += 1
	for g in range(5):
		act[g] = float(act[g]) / maxf(float(cnt[g]), 1.0)
	return {"fam": rd.fam_idx, "hist": hist, "sw": act, "dur": rd.fam_dur * rd.launch_dur, "amp": rd.launch_amp}


func _test_ragdoll_families() -> void:
	AnimRagdoll.setup()
	var bad: Array = []
	var by_fam: Dictionary = {}
	for n in range(1, 80):
		var r: Dictionary = _rg_fam_run(n, 1500.0)
		if not by_fam.has(int(r.fam)):
			by_fam[int(r.fam)] = r
	if by_fam.size() != AnimRagdoll.families.size():
		bad.append("%d of %d families came up in 80 launches" % [by_fam.size(), AnimRagdoll.families.size()])
	# two families differ when some joint's whole trajectory differs: the rms of the difference over the flail, the most of any joint
	var worst: float = 1.0e9
	var keys: Array = by_fam.keys()
	for a in range(keys.size()):
		for b in range(a + 1, keys.size()):
			var d: float = 0.0
			for i in range(AnimRagdoll.N):
				var ss: float = 0.0
				for k in range(90):
					var df: float = float(by_fam[keys[a]].hist[k][i]) - float(by_fam[keys[b]].hist[k][i])
					ss += df * df
				d = maxf(d, sqrt(ss / 90.0))
			worst = minf(worst, d)
	if worst < 0.25:
		bad.append("two families are within %.2f rad (rms) of each other in every joint (0.25 wanted)" % worst)
	# a light pop against a full send: the same launch, the flail wider and longer
	var light: Dictionary = _rg_fam_run(3, 450.0)
	var full: Dictionary = _rg_fam_run(3, 2600.0)
	var sl: float = 0.0
	var sf: float = 0.0
	for g in range(5):
		sl += float(light.sw[g])
		sf += float(full.sw[g])
	if sf < 1.35 * sl or float(full.dur) < 1.5 * float(light.dur):
		bad.append("a full send moves %.2f against %.2f rad a second for a light pop and lasts %.2f against %.2f (1.35 and 1.5 times wanted)" % [sf, sl, float(full.dur), float(light.dur)])
	_expect(bad.is_empty(), "ragdoll families: six distinct flails, a full send wider and longer than a light pop: %s" % str(bad))
	print("ragdoll families: %d families, the closest pair %.2f rad apart (rms) in their most different joint; light pop %.1f rad a second of motion (summed over the groups) for %.2f s of flail scale, full send %.1f for %.2f" % [by_fam.size(), worst, sl, float(light.dur), sf, float(full.dur)])


## RG1: the ragdoll has weight. A heavier body moves less for the same blow, a higher tier moves it more, and a blow travels down the body (the head first, the legs last).
func _test_ragdoll_weight() -> void:
	AnimRagdoll.setup()
	var rd := AnimRagdoll.new()
	rd.weighted = true
	rd.tier = 1.0
	rd.mass = 1.0
	var g1: float = rd.gain()
	rd.mass = 1.3
	var g_heavy: float = rd.gain()
	rd.mass = 1.0
	rd.tier = 4.0
	var g_t4: float = rd.gain()
	rd.tier = 2.5
	var g_t25: float = rd.gain()
	rd.weighted = false
	var g_off: float = rd.gain()
	_expect(absf(g1 - 1.0) < 0.001 and g_heavy < g1 and g_t4 > 1.5 and g_t25 > g1 and g_t25 < g_t4 and g_off == 1.0, "ragdoll weight: gain is %.2f at tier 1, %.2f for a body 1.3 times heavier, %.2f at tier 2.5, %.2f at tier 4, %.2f with weighting off" % [g1, g_heavy, g_t25, g_t4, g_off])
	var a := AnimRagdoll.new()
	a.weighted = true
	a.crumple(1.0, 1.0, 1.0)
	var head0: float = a.om[0]
	var sh_l: int = 9
	a.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, 0.0, 1.0, 0.0)
	a.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, 0.0, 1.0, 0.0)
	var spine_2: float = a.om[1]
	var shin_2: float = a.om[sh_l]
	for _k in range(5):
		a.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, 0.0, 1.0, 0.0)
	var shin_7: float = a.om[sh_l]
	_expect(head0 != 0.0 and spine_2 != 0.0 and shin_2 == 0.0 and shin_7 != 0.0, "ragdoll lag: after a crumple the head moves at once (%.2f), the spine by 2 ticks (%.2f), the shin not yet (%.2f) and by 7 ticks it does (%.2f)" % [head0, spine_2, shin_2, shin_7])
	var b := AnimRagdoll.new()
	b.weighted = false
	b.crumple(1.0, 1.0, 1.0)
	_expect(b.om[sh_l] != 0.0, "ragdoll lag: with weighting off every degree of freedom takes the blow at once, as before")
	print("ragdoll weight: gain %.2f to %.2f by tier, %.2f for a heavier body; a blow reaches the head, then the spine, then the legs" % [g1, g_t4, g_heavy])


## RG3 (docs/animation/ragdoll-physics-paper.md): six degrees of freedom out of the plane, behind RenderAnim.rd_oop. Off, the body never leaves its plane; on, a flail and a hit turn it about its long axis, no joint goes past a limit, and
## none sits at its limit for as long as a tenth of a second (a twist saturated in a tumble reads as a stuck rag).
func _test_ragdoll_oop() -> void:
	AnimRagdoll.setup()
	_expect(AnimRagdoll.N == 18 and AnimRagdoll.N_BASE == 12, "ragdoll oop: eighteen degrees of freedom, the first twelve the sagittal ones")
	var run := func(n_on: int) -> Dictionary:
		var rd := AnimRagdoll.new()
		rd.n_on = n_on
		rd.set_flail_seed(0, 3, 1)
		rd.w_flail = 1.0
		rd.hit(40.0, 10.0, 1.0, 1, 0.6, -0.4)
		rd.crumple(1.0, 1.0, -1.0)
		var stuck: int = 0
		var stuck_max: int = 0
		var oop_peak: float = 0.0
		for k in range(180):
			rd.step(1.0 / 60.0, Vector2(900.0, 100.0), Vector2(0.0, 0.0), 0.85, 1.0, 5.0 + float(k) / 60.0)
			var at_limit: bool = false
			for i in range(AnimRagdoll.N_BASE, AnimRagdoll.N):
				oop_peak = maxf(oop_peak, absf(rd.th[i]))
				var lim: float = AnimRagdoll.hi[i] if rd.th[i] >= 0.0 else -AnimRagdoll.lo[i]
				if absf(rd.th[i]) >= 0.98 * lim:
					at_limit = true
			stuck = stuck + 1 if at_limit else 0
			stuck_max = maxi(stuck_max, stuck)
		return {"peak": oop_peak, "stuck": stuck_max}
	var off: Dictionary = run.call(AnimRagdoll.N_BASE)
	var on: Dictionary = run.call(AnimRagdoll.N)
	_expect(float(off.peak) == 0.0 and float(on.peak) > 0.1 and int(on.stuck) < 6, "ragdoll oop: off the six stay at 0 (%.3f), on they turn the body up to %.2f rad and none sits at its limit for more than %d ticks (6 allowed)" % [float(off.peak), float(on.peak), int(on.stuck)])
	# every extreme turn of the six, applied to a standing pose, is cut inside the joint limits
	var viol: int = 0
	var rd2 := AnimRagdoll.new()
	rd2.n_on = AnimRagdoll.N
	for sgn in [-1.0, 1.0]:
		for i in range(AnimRagdoll.N_BASE, AnimRagdoll.N):
			rd2.reset()
			rd2.th[i] = (AnimRagdoll.hi[i] if sgn > 0.0 else AnimRagdoll.lo[i])
			var q1: Array[Quaternion] = AnimData.pose("stance.aggressive").q.duplicate()
			rd2.apply(q1, 1.0)
			viol += AnimJoints.violations(q1, rd2.shape_key).size()
	_expect(viol == 0, "ragdoll oop: the six at their extremes leave %d joints past a limit on the guard stance (0 allowed)" % viol)
	_expect(RenderAnim.rd_oop == true, "ragdoll oop: the switch is on by default (Orb, 2026-10-25: turn them on)")
	print("ragdoll oop: on, the body turns up to %.2f rad out of its plane; off, none; no joint past a limit at the extremes" % float(on.peak))


## RG2 (docs/animation/ragdoll-physics-paper.md section 3a): the mid-air skid. A launched fighter flying fast is laid out head first; the sim's brake event braces him against his velocity (the body leans back, the feet toward the travel), the
## weight follows the deceleration he shows, no joint goes past a limit, and when the brake ends he is let go within the exit ramp. The same fighter without the event stays head first.
func _test_air_brake() -> void:
	AnimData.load_every_wave()
	var lean_of := func(af: AnimFighter, f) -> float:
		var head: Vector3 = af.head_center()
		var pel: Vector3 = af.socket("pelvis")
		var d := Vector2((head.x - pel.x) * af.vface, head.y - pel.y)
		var c: float = cos(-f.rot)
		var s: float = sin(-f.rot)
		var a := Vector2(d.x * c - d.y * s, d.x * s + d.y * c)
		return rad_to_deg(atan2(a.x, a.y))
	var run := func(brake: bool) -> Dictionary:
		_sm(4, {"p1": false, "p2": false})
		for i in range(10):
			main.frame(1.0 / 60.0)
		var S: SimState = main.host.S
		var f0 = S.fighters[0]
		var f1 = S.fighters[1]
		RenderAnim._fighters.clear()
		f0.id = "PROTAGONIST"
		f1.id = "RIVAL"
		f0.x = 500.0
		f1.x = 2600.0
		f0.y = 300.0
		f1.y = _stage_y(S, f1.x)
		f0.vx = 1600.0
		f0.vy = 0.0
		f0.state = "launched"
		f0.slide = 0.0
		var res := {"lean_coast": 0.0, "lean_brake": 0.0, "w_max": 0.0, "viol": 0, "braking_ticks": 0, "w_end": 1.0, "nan": 0}
		var af0: AnimFighter = null
		for k in range(90):
			S.tick = 2000 + k
			S.T = 300.0 + float(k) / 60.0
			if brake and k == 30:
				var ev := SimState.FxEvent.new()
				ev.type = "air_brake"
				ev.actor = 0.0
				ev.text = "start"
				ev.kind = "released"
				ev.amount = 1600.0
				RenderAnim.consume(S, [ev])
			if brake and k == 60:
				var ev2 := SimState.FxEvent.new()
				ev2.type = "air_brake"
				ev2.actor = 0.0
				ev2.text = "end"
				ev2.kind = "released"
				RenderAnim.consume(S, [ev2])
			if brake and k >= 30 and k < 60:
				f0.vx = maxf(f0.vx - 40.0, 0.0)   # 2,400 u/s2 of braking
			f0.x += f0.vx / 60.0
			var te := SimState.FxEvent.new()
			te.type = "tick"
			te.dt = 1.0 / 60.0
			te.frozen = false
			RenderAnim.consume(S, [te])
			af0 = RenderAnim.solve(S, f0)
			RenderAnim.solve(S, f1)
			for i in range(AnimRig.N):
				if is_nan(af0.q[i].x) or is_nan(af0.q[i].w):
					res.nan += 1
			res.viol += AnimJoints.violations(af0.q, af0._rd.shape_key).size()
			if k == 29:
				res.lean_coast = absf(lean_of.call(af0, f0))
			if k == 50:
				res.lean_brake = absf(lean_of.call(af0, f0))
			res.w_max = maxf(float(res.w_max), af0._ab_w)
			if af0.braking():
				res.braking_ticks += 1
			if k == 75:
				res.w_end = af0._ab_w
		return res
	var on: Dictionary = run.call(true)
	var off: Dictionary = run.call(false)
	_expect(int(on.nan) == 0 and int(on.viol) == 0, "air brake: no NaN (%d) and no joint past a limit (%d) through the skid" % [int(on.nan), int(on.viol)])
	_expect(float(on.w_max) > 0.9 and int(on.braking_ticks) >= 24 and int(off.braking_ticks) == 0, "air brake: the skid weight reaches %.2f over %d ticks with the event and never without it (%d)" % [float(on.w_max), int(on.braking_ticks), int(off.braking_ticks)])
	_expect(float(on.lean_brake) < 55.0 and float(on.lean_brake) > 8.0 and float(off.lean_coast) > 70.0 and float(on.lean_brake) < float(on.lean_coast) - 25.0, "air brake: laid out head first at %.0f degrees from upright while coasting, braced at %.0f against the velocity while braking (under 55)" % [float(on.lean_coast), float(on.lean_brake)])
	_expect(float(on.w_end) < 0.05, "air brake: the skid is let go within its exit ramp after the event ends (weight %.2f 15 ticks on)" % float(on.w_end))
	print("air brake: laid out at %.0f degrees, braced at %.0f, let go inside the ramp; none of it without the sim's event" % [float(on.lean_coast), float(on.lean_brake)])


## RG4 (docs/animation/ragdoll-physics-paper.md section 4; Game Design's chain, docs/design/buildings.md section 7.3): a scripted chain through a tower (the face, a slab he breaks, the ceiling, a slab again, the lodge) with World's contacts
## handed to the fighter by the scan, since World has no such event yet (the render reads `kind` as the surface, and `nx`, `ny`, `punch`, `stop`, `vn`, `vt` as the paper asks). Nothing may be NaN or past a limit, the ceiling plays the slam and then the rebound, the lodge plays the climb and ends, and no bone turns more than 25 degrees in a tick from the climb on (the hand-off; the sudden stop at the lodge whips the arms, and that is meant), nor more than 45 through the
## chain (a hit's own flail is quick).
func _test_chain() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = "PROTAGONIST"
	f1.id = "RIVAL"
	f0.x = 500.0
	f1.x = 2600.0
	f0.y = 200.0
	f1.y = _stage_y(S, f1.x)
	f0.vx = 1400.0
	f0.vy = 300.0
	f0.state = "launched"
	f0.slide = 0.0
	var C: Dictionary = AnimData.chain
	var seen := {}
	var nan: int = 0
	var viol: int = 0
	var maxrot: float = 0.0
	var maxhand: float = 0.0
	var prev: Array[Quaternion] = []
	var seq_end: int = -1
	var ev_at := {10: ["face", false, -1.0, 0.0, 1500.0, 15], 25: ["floor", true, 0.0, 1.0, 900.0, 0], 40: ["ceiling", true, 0.0, -1.0, 700.0, 0], 55: ["floor", true, 0.0, 1.0, 500.0, 0]}
	for k in range(190):
		S.tick = 3000 + k
		S.T = 400.0 + float(k) / 60.0
		var afc: AnimFighter = RenderAnim.fighter(S, f0)
		if ev_at.has(k):
			var d: Array = ev_at[k]
			afc.on_interior_contact({"surface": String(d[0]), "punch": bool(d[1]), "nx": float(d[2]), "ny": float(d[3]), "vn": float(d[4]), "vt": 200.0, "stop": int(d[5]), "k": k}, S.T)
		if k == 70:
			afc.on_lodge(0.7, S.T)
			f0.vx = 0.0   # lodged: the breach holds him where he is
			f0.vy = 0.0
		f0.x += f0.vx / 60.0
		f0.vx *= 0.985
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		var af0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		if not af0._seq.is_empty():
			seen[String(af0._seq.id)] = true
		elif seen.has("lg.climb") and seq_end < 0:
			seq_end = k
		for i in range(AnimRig.N):
			if is_nan(af0.q[i].x) or is_nan(af0.q[i].w):
				nan += 1
		viol += AnimJoints.violations(af0.q, af0._rd.shape_key).size()
		if prev.size() == AnimRig.N and k > 2:
			for i in range(AnimRig.N):
				var dr: float = prev[i].angle_to(af0.q[i])
				maxrot = maxf(maxrot, dr)
				if k >= 112:
					maxhand = maxf(maxhand, dr)   # the climb and the stand: after the 0.7 s hold that begins at tick 70
		prev = af0.q.duplicate()
	_expect(not C.is_empty() and seen.has("ce.slam") and seen.has("ce.rebound") and seen.has("lg.climb") and seen.has("gc.bounce"), "chain: the face, the ceiling (slam then rebound) and the lodge each play their sequence (%s)" % str(seen.keys()))
	_expect(nan == 0 and viol == 0, "chain: no NaN (%d) and no joint past a limit (%d) through five contacts and the lodge" % [nan, viol])
	_expect(seq_end > 0 and seq_end < 190, "chain: the lodge's climb ends and hands him back (at tick %d)" % seq_end)
	_expect(rad_to_deg(maxhand) <= 25.0 and rad_to_deg(maxrot) <= 45.0, "chain: no bone turns more than %.1f degrees in a tick from the climb on (25 allowed: the hand-off) or %.1f through the whole chain (45: a hit's own flail)" % [rad_to_deg(maxhand), rad_to_deg(maxrot)])
	print("chain: face, slab, ceiling, slab, lodge: slam, rebound and climb play, the hand-off at tick %d, the largest turn in a tick %.1f degrees (%.1f from the climb on)" % [seq_end, rad_to_deg(maxrot), rad_to_deg(maxhand)])


## C0 and C1 of the clinch (docs/animation/clinch-sizing.md): the partner pick, the regions a hold takes, and the thrower's side of the eight throws.
## The partner is the exchange's other fighter, else the nearest body by the shortest arc (not the first in the list: with four bodies the first is often the wrong one). The hold regions are the places Legal allows (collar,
## shoulders, upper arms, the waist, the ankles; g01: never the throat) and the back for a pin. The throws: every pose exists and is inside the joint limits, the hands apart by 16 or more where Legal asks, no arm crossed (h09).
func _test_grapple_c0_c1() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	var stands: Array = AnimMany.make(S, 2)
	f0.x = 1000.0
	f1.x = 1900.0
	for st in stands:
		st.y = _stage_y(S, st.x)
		S.fighters.append(st)
	stands[0].x = 1300.0
	stands[1].x = 2500.0
	var af0 := AnimFighter.new(0)
	var near = af0._opponent(S, f0)
	S.dirS.ex = null
	var near_ok: bool = near != f1 and near != f0
	var ex := DirExchange.newEx(f0, f1, "light")
	S.dirS.ex = ex
	var ex_ok: bool = af0._opponent(S, f0) == f1 and af0._opponent(S, f1) == f0
	S.dirS.ex = null
	AnimMany.detach(S, stands)
	_expect(near_ok and ex_ok, "grapple C0: with four bodies the partner is the nearest by the arc when there is no exchange (%s) and the exchange's other fighter when there is (%s)" % [str(near_ok), str(ex_ok)])
	# the regions of a hold
	var af := AnimFighter.new(0)
	af.q = AnimData.pose("stance.aggressive").q.duplicate()
	af.hips = AnimData.pose("stance.aggressive").hips
	var gq: Array[Quaternion] = []
	var gp := PackedVector3Array()
	gq.resize(AnimRig.N)
	gp.resize(AnimRig.N)
	AnimPose.fk(af.q, af.hips, gq, gp)
	AnimPose.fk(af.q, af.hips, af.gq, af.gp)
	af._full_fk = true
	var neck: Vector3 = gp[AnimRig.index["neck"]]
	var head: Vector3 = af.head_center()
	var bad: Array = []
	for rn in ["collar_r", "collar_l", "shoulder_r", "shoulder_l", "upper_arm_r", "upper_arm_l", "waist", "ankle_r", "ankle_l", "back"]:
		if not AnimData.sockets.get("regions", {}).has(rn):
			bad.append(rn + " missing")
			continue
		var pt: Vector3 = af._region_point(rn)
		if not (is_finite(pt.x) and is_finite(pt.y) and is_finite(pt.z)):
			bad.append(rn + " not finite")
		elif rn.begins_with("collar") or rn.begins_with("shoulder") or rn.begins_with("upper_arm"):
			if pt.distance_to(neck) < 7.0 or pt.distance_to(head) < 12.0:
				bad.append("%s %.1f from the neck, %.1f from the head" % [rn, pt.distance_to(neck), pt.distance_to(head)])
	_expect(bad.is_empty(), "grapple C0: the ten hold regions exist and none is within 7 of the neck or 12 of the head (g01) %s" % str(bad))
	# the throws
	var T: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/throws.json"))
	var wmin: float = float(T.get("wrists_apart_min", 16.0))
	var ids := {}
	for send in T.sends:
		for who in T.sends[send]:
			ids[String(T.sends[send][who])] = true
	var lost: Array = []
	var viol: int = 0
	var crossed: Array = []
	var near_hands: Array = []
	var posed: int = 0
	for id in ids:
		if not AnimData.entries.has(id):
			lost.append(id)
			continue
		for ph in AnimData.entries[id].phases:
			var p: AnimPose = AnimData.pose(String(ph.pose))
			posed += 1
			viol += AnimJoints.violations(p.q, "P").size()
			var q2: Array[Quaternion] = []
			var p2 := PackedVector3Array()
			q2.resize(AnimRig.N)
			p2.resize(AnimRig.N)
			AnimPose.fk(p.q, p.hips, q2, p2)
			var hr: Vector3 = p2[AnimRig.index["hand_r"]]
			var hl: Vector3 = p2[AnimRig.index["hand_l"]]
			if hr.z < hl.z:
				crossed.append(String(ph.pose))
			if (AnimData.raw[String(ph.pose)].get("_legal", []) as Array).has("wrists_apart") and hr.distance_to(hl) < wmin:
				near_hands.append("%s %.1f" % [String(ph.pose), hr.distance_to(hl)])
	_expect(lost.is_empty() and posed == 24, "grapple C1: the eight throws are sequences of three poses each (%d poses; missing %s)" % [posed, str(lost)])
	_expect(viol == 0, "grapple C1: the throw poses leave %d joints past a limit (0 allowed)" % viol)
	_expect(crossed.is_empty() and near_hands.is_empty(), "grapple C1: no arm crossed (%s) and no hands under %.0f apart where Legal asks (%s)" % [str(crossed), wmin, str(near_hands)])
	var grips: Dictionary = T.get("grip", {})
	var gbad: Array = []
	for id2 in grips:
		if String(id2).begins_with("_"):
			continue
		for hand in grips[id2]:
			if not AnimData.sockets.get("regions", {}).has(String(grips[id2][hand])):
				gbad.append("%s %s" % [id2, hand])
	_expect(gbad.is_empty(), "grapple C1: every grip names a region that exists %s" % str(gbad))
	print("grapple: the partner pick and ten hold regions (C0), %d throw poses clean (C1)" % posed)


## The charge's held flight pose does not ride a flight: a fighter charging in place keeps it, one carried off at speed (a rush, a lunge, a drift, a bounce) loses it at once (lead_scan found him laid out feet first at 718 u/s on the
## launcher build's heavy, holding `ag.hold.charge_heavy`).
func _test_charge_cut() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = "PROTAGONIST"
	f1.id = "RIVAL"
	f0.x = 500.0
	f1.x = 2600.0
	f0.y = _stage_y(S, f0.x)
	f1.y = _stage_y(S, f1.x)
	f0.vx = 0.0
	f0.vy = 0.0
	f0.state = "free"
	var held_still: int = 0
	var cut_at: int = -1
	var af0: AnimFighter = null
	for k in range(80):
		S.tick = 4000 + k
		S.T = 500.0 + float(k) / 60.0
		if k == 4:
			RenderAnim.fighter(S, f0).on_agency("charge_heavy", S.T, {})
		if k >= 40:
			f0.x += 718.0 / 60.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		af0 = RenderAnim.solve(S, f0)
		if k >= 8 and k < 40 and af0._ag_t0 >= 0.0:
			held_still += 1
		if k >= 40 and cut_at < 0 and af0._ag_t0 < 0.0:
			cut_at = k
	_expect(held_still == 32 and cut_at >= 40 and cut_at <= 41, "charge cut: the charge pose is held for %d of 32 ticks standing and let go at tick %d of the carry (40 is its first tick; at most 41)" % [held_still, cut_at])
	print("charge cut: held while he stands, let go %d ticks after he is carried at 718 u/s" % (cut_at - 40))


## C2 of the clinch (docs/animation/clinch-sizing.md): the grip layer. Two fighters tied up (the read the sim will send, handed to both by the scan): each hand lands on its region of the other (the shortfall within the data's gap
## budget), no joint is past a limit, the bodies do not pass through one another (pair_clear: the bone capsules of one against the other's, the gripping forearms apart, to within 1.5 units: two arms crossing in a hold touch), the hands never lace (g02: 8 or more between one's hand
## and the other's), and the heads and torsos keep a forearm's length of air (g06). It also scans the spacing from 26 to 46 units and prints, for each grade of the grip, the least spacing at which all of that holds: the
## table Simulation holds the pair to.
func _seg_dist(p1: Vector3, p2: Vector3, q1: Vector3, q2: Vector3) -> float:
	var d1: Vector3 = p2 - p1
	var d2: Vector3 = q2 - q1
	var r: Vector3 = p1 - q1
	var a: float = d1.dot(d1)
	var e: float = d2.dot(d2)
	var fq: float = d2.dot(r)
	var s: float = 0.0
	var t: float = 0.0
	if a <= 0.00001 and e <= 0.00001:
		return r.length()
	if a <= 0.00001:
		t = clampf(fq / e, 0.0, 1.0)
	else:
		var c: float = d1.dot(r)
		if e <= 0.00001:
			s = clampf(-c / a, 0.0, 1.0)
		else:
			var b: float = d1.dot(d2)
			var den: float = a * e - b * b
			s = clampf((b * fq - c * e) / den, 0.0, 1.0) if den > 0.00001 else 0.0
			t = (b * s + fq) / e
			if t < 0.0:
				t = 0.0
				s = clampf(-c / a, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((b - c) / a, 0.0, 1.0)
	return (p1 + d1 * s).distance_to(q1 + d2 * t)


func _segs_of(af: AnimFighter, f) -> Array:
	# [name, from, to, radius] in world space (x with the facing, y, z): the torso, the head, the upper arms, the thighs and shins (the forearms are the grip's own contact and are left out)
	var out: Array = []
	var wp := func(n: String) -> Vector3:
		var s: Vector3 = af.socket(n)
		return Vector3(f.x + af.vface * s.x, f.y + s.y, s.z)
	var hc: Vector3 = af.head_center()
	var head := Vector3(f.x + af.vface * hc.x, f.y + hc.y, hc.z)
	out.append(["torso", wp.call("pelvis"), wp.call("neck"), 6.5])
	out.append(["head", head, head, 5.0])
	for sd in ["r", "l"]:
		out.append(["upper_arm_" + sd, wp.call("upper_arm_" + sd), wp.call("forearm_" + sd), 3.5])
		out.append(["thigh_" + sd, wp.call("thigh_" + sd), wp.call("shin_" + sd), 4.5])
		out.append(["shin_" + sd, wp.call("shin_" + sd), wp.call("foot_" + sd), 3.5])
	return out


func _grip_scene(grade: float, spacing: float, kind: String = "tie", grips: Dictionary = {"hand_r": "collar_r", "hand_l": "upper_arm_l"}, role_b: String = "holder") -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = "PROTAGONIST"
	f1.id = "RIVAL"
	f0.x = 1000.0
	f1.x = 1000.0 + spacing
	f0.y = _stage_y(S, f0.x)
	f1.y = _stage_y(S, f1.x)
	f0.vx = 0.0
	f1.vx = 0.0
	f0.state = "locked"
	f1.state = "locked"
	var res := {"nan": 0, "viol": 0, "gap": 0.0, "clear": 1.0e9, "laced": 1.0e9, "g06": 1.0e9, "hand_d": 0.0}
	var a0: AnimFighter = null
	var a1: AnimFighter = null
	for k in range(18):
		S.tick = 5000 + k
		S.T = 600.0 + float(k) / 60.0
		if k == 2:
			RenderAnim.fighter(S, f0).on_hold({"partner": 1, "kind": kind, "role": "holder", "grade": grade, "side": "l", "grips": grips}, S.T)
			RenderAnim.fighter(S, f1).on_hold({"partner": 0, "kind": kind, "role": role_b, "grade": -grade, "side": "r", "grips": grips if role_b == "holder" else {}}, S.T)
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		a0 = RenderAnim.solve(S, f0)
		a1 = RenderAnim.solve(S, f1)
		for af in [a0, a1]:
			for i in range(AnimRig.N):
				if is_nan(af.q[i].x) or is_nan(af.q[i].w):
					res.nan += 1
			res.viol += AnimJoints.violations(af.q, af._rd.shape_key).size()
	res.gap = maxf(float(a0.debug.get("grip_gap_max", 0.0)), float(a1.debug.get("grip_gap_max", 0.0)))
	var sa: Array = _segs_of(a0, f0)
	var sb: Array = _segs_of(a1, f1)
	for x in sa:
		for y in sb:
			var cl: float = _seg_dist(x[1], x[2], y[1], y[2]) - float(x[3]) - float(y[3])
			if cl < float(res.clear):
				res["worst"] = "%s / %s" % [x[0], y[0]]
			res.clear = minf(float(res.clear), cl)
			if (String(x[0]) == "torso" or String(x[0]) == "head") and (String(y[0]) == "torso" or String(y[0]) == "head"):
				res.g06 = minf(float(res.g06), cl)
	for h0 in ["hand_r", "hand_l"]:
		for h1 in ["hand_r", "hand_l"]:
			var p0: Vector3 = a0.socket(h0)
			var p1: Vector3 = a1.socket(h1)
			var w0 := Vector3(f0.x + a0.vface * p0.x, f0.y + p0.y, p0.z)
			var w1 := Vector3(f1.x + a1.vface * p1.x, f1.y + p1.y, p1.z)
			res.laced = minf(float(res.laced), w0.distance_to(w1))
	return res


func _test_grip() -> void:
	AnimData.load_every_wave()
	var table: Array = []
	var worst_nan: int = 0
	var worst_viol: int = 0
	var worst_gap_at_40: float = 0.0
	var all_ok_by: Dictionary = {}
	for grade in [-1.0, 0.0, 1.0]:
		var least: float = -1.0
		var most: float = -1.0
		for spacing in range(26, 47, 2):
			var r: Dictionary = _grip_scene(grade, float(spacing))
			worst_nan += int(r.nan)
			worst_viol += int(r.viol)
			if spacing == 40:
				worst_gap_at_40 = maxf(worst_gap_at_40, float(r.gap))
			var ok: bool = float(r.gap) <= float(AnimData.clinch.get("gap_budget", 3.0)) and float(r.clear) >= -1.5 and float(r.laced) >= 8.0 and float(r.g06) >= 15.0
			if ok and least < 0.0:
				least = float(spacing)
			if ok:
				most = float(spacing)
		table.append([grade, least, most])
		all_ok_by[grade] = least
	_expect(worst_nan == 0 and worst_viol == 0, "grip: no NaN (%d) and no joint past a limit (%d) through the tie-up at every grade and spacing from 26 to 46" % [worst_nan, worst_viol])
	var fits: bool = true
	for row in table:
		if float(row[1]) < 0.0 or float(row[2]) - float(row[1]) < 4.0:
			fits = false   # a window of at least 4 units for the sim to hold the pair in
	_expect(fits, "grip: each grade has a window of 4 units or more (least and most spacing) where the hands land (gap within the budget), the bodies clear to within 1.5 (arms crossing in a hold touch: a bone capsule is a fat model of an arm), no hands laced (8) and heads and torsos a forearm apart (15): %s" % str(table))
	# every kind of hold once, at 34 units: no NaN, no joint past a limit, the hands on their regions (the refused grip over-reaches by design)
	var kinds := {
		"pummel": [{"hand_r": "collar_r", "hand_l": "upper_arm_l"}, "holder"],
		"brace": [{"hand_r": "collar_r"}, "holder"],
		"pin": [{"hand_r": "shoulder_r", "hand_l": "upper_arm_l"}, "held"],
		"carry": [{"hand_r": "collar_r", "hand_l": "waist"}, "holder"],
		"strain": [{"hand_r": "collar_r", "hand_l": "waist"}, "holder"],
		"whiff": [{"hand_r": "collar_r"}, "holder"],
		"apart": [{}, "holder"]}
	var kbad: Array = []
	for kd in kinds:
		var kr: Dictionary = _grip_scene(0.0, 34.0, kd, kinds[kd][0], kinds[kd][1])
		if int(kr.nan) > 0 or int(kr.viol) > 0 or (kd != "whiff" and float(kr.gap) > float(AnimData.clinch.get("gap_budget", 3.0))):
			kbad.append("%s nan %d viol %d gap %.1f" % [kd, int(kr.nan), int(kr.viol), float(kr.gap)])
	_expect(kbad.is_empty(), "grip: each kind of hold (pummel, brace, pin with the pinned body's brace, carry, strain, the refused grip, the push apart) is clean at 34 units %s" % str(kbad))
	print("grip: the least and most spacing (units) that hold the gap, the clearance, g02 and g06, by grade behind, even, ahead: [grade, least, most] %s; the largest shortfall at 40 units %.1f" % [str(table), worst_gap_at_40])


## Recoil exits and ricochets (docs/combat/choreography-feel.md; data/anim/recoil.json). Each kind plays on the struck fighter's own body at the cue's landing tick: a back flip turns the whole body once, backward (the head goes
## back first), through upside down, and lands upright; a handspring puts the hands to the ground at the top; a back tuck and a flip are inverted at the middle; a wall ricochet turns the feet to face the wall; a skip does not turn.
## Nothing may be NaN or past a limit, the exit ends on its tick and hands the body back clean, and the sim's position is never moved (the layer only turns and lifts the drawn body).
func _recoil_probe(kind: String, ticks: int, nx: float, ny: float, who: String) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1070.0
	f0.y = _stage_y(S, f0.x)
	f1.y = _stage_y(S, f1.x)
	f0.state = "free"
	f1.state = "free"
	f0.vx = 0.0
	var res := {"nan": 0, "viol": 0, "min_head": 1.0e9, "low": 1.0e9, "min_hand": 1.0e9, "turn": 0.0, "first_back": 0.0, "end_head": 0.0, "feet_dot": -1.0, "x_moved": 0.0, "ended": false, "recoiled": 0}
	var prev_ang: float = 0.0
	var have_prev: bool = false
	var unwrapped: float = 0.0
	var a0: AnimFighter = null
	for k in range(ticks + 8):
		S.tick = 7000 + k
		S.T = 800.0 + float(k) / 60.0
		if k == 2:
			RenderAnim.fighter(S, f0).on_recoil(kind, ticks, S.T, nx, ny)
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		a0 = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		var pel: Vector3 = a0.socket("pelvis")
		var hd: Vector3 = a0.head_center()
		var dv := Vector2((hd.x - pel.x) * a0.vface, hd.y - pel.y)
		var ang: float = atan2(dv.x, dv.y)   # 0 upright, positive leaning toward +x (forward on screen when he faces right)
		if have_prev:
			unwrapped += wrapf(ang - prev_ang, -PI, PI)
		prev_ang = ang
		have_prev = true
		if k >= 2 and k < 2 + ticks:
			res.min_head = minf(float(res.min_head), hd.y - pel.y)
			res.min_hand = minf(float(res.min_hand), minf(a0.socket("hand_r").y, a0.socket("hand_l").y))
			res.low = minf(float(res.low), minf(hd.y - 9.0, minf(a0.socket("hand_r").y, a0.socket("hand_l").y)))
			var u: float = float(k - 2) / float(ticks)
			if u > 0.2 and u < 0.3 and absf(res.first_back) < 0.001:
				res.first_back = dv.x
			if u > 0.38 and u < 0.46:
				var feet: Vector3 = (a0.socket("foot_r") + a0.socket("foot_l")) * 0.5 - pel
				var fd := Vector2(feet.x * a0.vface, feet.y).normalized()
				res.feet_dot = maxf(float(res.feet_dot), fd.dot(Vector2(-nx, -ny)))
		res.x_moved = maxf(float(res.x_moved), absf(f0.x - 1000.0))
	res.turn = unwrapped
	res.end_head = (a0.head_center().y - a0.socket("pelvis").y)
	res.ended = not a0.recoiling()
	res.recoiled = int(a0.debug.get("recoils", 0))
	return res


func _test_recoil() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		for kd in ["backflip", "tuck", "handspring"]:
			var tk: int = {"backflip": 24, "tuck": 16, "handspring": 18}[kd]
			var r: Dictionary = _recoil_probe(kd, tk, 0.0, 1.0, who)
			seen.append("%s %s turn %.1f head %.0f hand %.0f" % [who.substr(0, 1), kd, rad_to_deg(float(r.turn)), float(r.min_head), float(r.min_hand)])
			if int(r.nan) > 0 or int(r.viol) > 0 or not bool(r.ended) or int(r.recoiled) != 1:
				bad.append("%s %s: nan %d viol %d ended %s recoiled %d" % [who, kd, int(r.nan), int(r.viol), str(r.ended), int(r.recoiled)])
			# one whole turn, backward (the head goes back first), upside down at the middle, upright at the end, and the sim's x never moved
			if absf(absf(float(r.turn)) - TAU) > 0.5 or float(r.first_back) >= 0.0 or float(r.min_head) > -12.0 or float(r.end_head) < 12.0 or float(r.x_moved) > 0.001:
				bad.append("%s %s: turn %.0f deg, first_back %.1f, lowest head %.1f, end head %.1f, moved %.3f" % [who, kd, rad_to_deg(float(r.turn)), float(r.first_back), float(r.min_head), float(r.end_head), float(r.x_moved)])
	for who2 in ["PROTAGONIST", "RIVAL"]:
		for kd2 in ["backflip", "tuck", "handspring"]:
			for tk2 in [8, 12, 18, 24]:
				var r2: Dictionary = _recoil_probe(kd2, tk2, 0.0, 1.0, who2)
				if int(r2.viol) > 0 or int(r2.nan) > 0 or not bool(r2.ended) or absf(absf(float(r2.turn)) - TAU) > 0.5:
					bad.append("%s %s over %d ticks: viol %d nan %d turn %.0f" % [who2, kd2, tk2, int(r2.viol), int(r2.nan), rad_to_deg(float(r2.turn))])
				# no body point below the ground (hands at the fingertips, the head a head's radius under its centre) with no path under it: nothing sinks through the floor at any duration
				if float(r2.low) < -1.0:
					bad.append("%s %s over %d ticks: the lowest point is %.1f under the ground" % [who2, kd2, tk2, -float(r2.low)])
	var hs: Dictionary = _recoil_probe("handspring", 18, 0.0, 1.0, "PROTAGONIST")
	if float(hs.min_hand) > 8.0:
		bad.append("handspring: the hands come no nearer the ground than %.1f (8 or under: they take it)" % float(hs.min_hand))
	var wl: Dictionary = _recoil_probe("ricochet_wall", 14, 1.0, 0.0, "PROTAGONIST")
	if float(wl.feet_dot) < 0.85 or int(wl.nan) > 0 or int(wl.viol) > 0 or not bool(wl.ended):
		bad.append("wall: the feet face the wall by %.2f (0.85 needed), nan %d viol %d ended %s" % [float(wl.feet_dot), int(wl.nan), int(wl.viol), str(wl.ended)])
	var sk: Dictionary = _recoil_probe("skip", 10, 0.0, 1.0, "PROTAGONIST")
	if absf(float(sk.turn)) > 0.6 or float(sk.min_head) < 10.0 or int(sk.viol) > 0 or not bool(sk.ended):
		bad.append("skip: turn %.0f, lowest head %.1f, viol %d" % [rad_to_deg(float(sk.turn)), float(sk.min_head), int(sk.viol)])
	var gr: Dictionary = _recoil_probe("ricochet_ground", 12, 0.0, 1.0, "PROTAGONIST")
	if int(gr.nan) > 0 or int(gr.viol) > 0 or not bool(gr.ended):
		bad.append("ground ricochet: nan %d viol %d ended %s" % [int(gr.nan), int(gr.viol), str(gr.ended)])
	_expect(bad.is_empty(), "recoil: every exit plays clean and does what it should: %s" % str(bad))
	print("recoil: %s; wall feet %.2f, handspring hands %.1f" % [" | ".join(seen), float(wl.feet_dot), float(hs.min_hand)])


## The shake by weight (rulings-2026-10-22 5b and section 6). A hit-stop's shake follows its weight (a mashed light's 2 ticks a little over half the profile's, 8 ticks as before, 24 at 1.6), and a blow that flows with no stop
## of its own (a mash's later blows) shakes the struck body a little for 6 ticks, drawn only; a guard and a blow with a stop of its own add nothing past the stop.
func _shiver_probe(stop_ticks: int, hit_stop: int, kind: String, ticks: int, hold: int = -1) -> Array:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	RenderAnim._fighters.clear()
	RenderAnim.debug_checks = true
	var out: Array = []
	var hl: int = stop_ticks if hold < 0 else hold
	var af: AnimFighter = RenderAnim.fighter(S, f0)
	for k in range(ticks):
		S.tick = 9000 + k
		S.T = 900.0 + float(k) / 60.0
		if k == 2:
			if hit_stop >= 0:
				af.on_hit(S.T, "core", true, 0.3, kind, Vector2(-1, 0), 0.4, S.tick, 0.0, 0, hit_stop)
		S.dirS.stop = float(stop_ticks) / 60.0 if (stop_ticks > 0 and k >= 2 and k < 2 + hl) else 0.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = S.dirS.stop > 0.0
		RenderAnim.consume(S, [te])
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		out.append(float(a0.debug.get("shiver", 0.0)))
	RenderAnim.debug_checks = false
	return out


func _test_shake() -> void:
	var bad: Array = []
	var peak: Dictionary = {}
	for n in [2, 3, 5, 8, 12, 24]:
		var o: Array = _shiver_probe(n, n, "heavy", 40, 30)   # the stop held 30 ticks at that weight, so the peak is over many jitters
		peak[n] = (o.slice(2, 32) as Array).max()
	var base: float = float(peak[8])
	if base < 0.05:
		bad.append("the 8-tick stop does not shake at all (%.3f)" % base)
	else:
		if float(peak[2]) / base > 0.62 or float(peak[2]) / base < 0.4:
			bad.append("a 2-tick stop shakes %.2f of the 8-tick one (about 0.5 wanted)" % (float(peak[2]) / base))
		if float(peak[24]) / base < 1.4:
			bad.append("a 24-tick stop shakes %.2f of the 8-tick one (1.6 at most, 1.4 at least)" % (float(peak[24]) / base))
		if float(peak[12]) < float(peak[8]) * 1.1 or float(peak[5]) > float(peak[8]) or float(peak[3]) > float(peak[5]) * 1.001:
			bad.append("the shake does not rise with the stop: %s" % str(peak))
	# a blow with no stop of its own: a small shake for the contact, gone in 6 ticks
	var fl: Array = _shiver_probe(0, 0, "light", 20)
	var fl_peak: float = (fl.slice(2, 6) as Array).max()
	var fl_after: float = (fl.slice(10, 20) as Array).max()
	if fl_peak < 0.04 or fl_peak > base * 0.8:
		bad.append("a flowing light's shake is %.3f against the 8-tick stop's %.3f (small but there)" % [fl_peak, base])
	if fl_after > 0.001:
		bad.append("a flowing blow's shake lasts past 6 ticks (%.3f at tick 8 on)" % fl_after)
	var gd: Array = _shiver_probe(0, 0, "guard", 12)
	if (gd as Array).max() > 0.001:
		bad.append("a guarded blow shakes (%.3f)" % (gd as Array).max())
	var st: Array = _shiver_probe(4, 4, "light", 20)
	if (st.slice(2 + 4, 20) as Array).max() > 0.001:
		bad.append("a blow with a stop of its own shakes past it (%.3f)" % (st.slice(6, 20) as Array).max())
	_expect(bad.is_empty(), "the shake by weight: %s" % str(bad))
	print("shake by weight: stops 2 %.2f, 3 %.2f, 5 %.2f, 8 %.2f, 12 %.2f, 24 %.2f; a flowing light %.2f, gone by tick 10 (%.3f)" % [peak[2], peak[3], peak[5], peak[8], peak[12], peak[24], fl_peak, fl_after])


## The press-tick anticipation (docs/animation/press-ack.md). A press that has to wait is committed to on its own tick: the body leans and sets (a light), moves its weight and winds a shoulder (a heavy) or sinks (a signature) over 6 ticks,
## holds while the wait runs, and lets go over 6 ticks, or at once when the exchange starts (a blow taken, the wind-up cue). Nothing may be NaN or past a limit, and the body is exactly the idle stand again after it.
func _ack_probe(cell: String, who: String, wait: int, ticks: int, hit_at: int, off: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1180.0
	f0.y = _stage_y(S, f0.x)
	f1.y = _stage_y(S, f1.x)
	f0.state = "free"
	f1.state = "free"
	f0.vx = 0.0
	RenderAnim.press_ack = not off
	var res := {"nan": 0, "viol": 0, "lean_peak": 0.0, "drop_peak": 0.0, "rest_diff": 0.0, "cleared_at": -1, "hold_diff": 0.0}
	var base_head: Array = []
	var a0: AnimFighter = null
	for k in range(ticks):
		S.tick = 8000 + k
		S.T = 850.0 + float(k) / 60.0
		if k == 4:
			RenderAnim.fighter(S, f0).on_press_ack(cell, -1 if wait < 0 else 8000 + 4 + wait, wait, S.T)
		if hit_at >= 0 and k == hit_at:
			RenderAnim.fighter(S, f0).on_hit(S.T, "core", true, 0.3, "light", Vector2(-1, 0), 0.4, S.tick, 0.0, 0)
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		a0 = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		var pel: Vector3 = a0.socket("pelvis")
		var hd: Vector3 = a0.head_center()
		base_head.append([(hd.x - pel.x) * a0.vface, pel.y, hd.y])
		if res.cleared_at < 0 and k > 4 and a0._ack.is_empty():
			res.cleared_at = k
	res["samples"] = base_head
	RenderAnim.press_ack = true
	return res


## The beam's shove (docs/animation/beam-shove.md): Encounter's cue beam_shove on the one thrown back, a slide of `dur` ticks the sim carries (a rush). The body is thrown back, digs in (the pelvis sinks, the lean shows) and comes up as the
## slide ends; nothing may be NaN or past a limit, it must be gone a few ticks after the slide, and with the flag off nothing is drawn.
func _shove_probe(who: String, dur: int, off: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1060.0
	f0.y = WorldWater.floorAt(S, f0.x, f0.z)
	f1.y = WorldWater.floorAt(S, f1.x, f1.z)
	f0.state = "free"
	f1.state = "free"
	f0.vx = 0.0
	RenderAnim.beam_shove = not off
	var res := {"nan": 0, "viol": 0, "samples": [], "cleared_at": -1}
	for k in range(60):
		S.tick = 9000 + k
		S.T = 900.0 + float(k) / 60.0
		if k == 4:
			f0.rush = SimState.Rush.new()
			f0.rush.end = S.T + float(dur) / 60.0
			RenderAnim.fighter(S, f0).on_beam_shove(S.T, float(dur) / 60.0)
		if k == 4 + dur:
			f0.rush = null
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		var pel: Vector3 = a0.socket("pelvis")
		var hd: Vector3 = a0.head_center()
		res.samples.append([(hd.x - pel.x) * a0.vface, pel.y])
		if res.cleared_at < 0 and k > 4 and String(a0._seq.get("id", "")) != "sv.shove":
			res.cleared_at = k
	RenderAnim.beam_shove = true
	return res


## The stick's pre-read (docs/animation/stick-pre.md): the host's {dir, depth} for 5 ticks before a request starts eases the direction's quick piece's chamber in; the request starting (a wind-up in the exchange) lets it go
## over the exit ramp; a pre-read that never becomes a request is let go after stale_ticks; with the flag off, or an empty pre-read, nothing is drawn. Nothing past a limit, no NaN, and it never moves the sim.
func _pre_probe(who: String, dir: int, mode: String, off: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1070.0
	f0.y = WorldWater.floorAt(S, f0.x, f0.z)
	f1.y = WorldWater.floorAt(S, f1.x, f1.z)
	f0.state = "free"
	f1.state = "free"
	RenderAnim.stick_pre = not off
	var res := {"nan": 0, "viol": 0, "samples": [], "cleared_at": -1, "x": f0.x}
	for k in range(70):
		S.tick = 9500 + k
		S.T = 950.0 + float(k) / 60.0
		var lean: bool = k >= 4 and k < 9 if mode == "request" else (k >= 4 and k < 40 if mode == "stale" else k >= 4 and k < 9)
		RenderAnim.strike_pre = {0: {"dir": dir, "depth": 1.0}} if (lean and mode != "none") else {}
		if mode == "request" and k == 9:
			RenderAnim.fighter(S, f0).on_windup("start", "", 7.0, S.tick + 7, 0, S.T, S.tick)   # the request has started: the sim's wind-up cue
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		var pel: Vector3 = a0.socket("pelvis")
		var hd: Vector3 = a0.head_center()
		res.samples.append([(hd.x - pel.x) * a0.vface, pel.y, a0._pre_w])
		if mode == "request" and k == 9:
			pass
	S.dirS.ex = null
	RenderAnim.strike_pre = {}
	RenderAnim.stick_pre = true
	res["moved"] = absf(f0.x - float(res.x))
	return res


func _test_stick_pre() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		for dir in [1, 2, 3, 4]:
			var on: Dictionary = _pre_probe(who, dir, "plain", false)
			var off: Dictionary = _pre_probe(who, dir, "plain", true)
			var shown: float = 0.0
			for k in range(on.samples.size()):
				shown = maxf(shown, absf(float(on.samples[k][0]) - float(off.samples[k][0])) + absf(float(on.samples[k][1]) - float(off.samples[k][1])))
			var rest: float = float(on.samples[69][2])
			seen.append("%s dir %d: shows %.1f, weight at rest %.3f" % [who.substr(0, 1), dir, shown, rest])
			if int(on.nan) > 0 or int(on.viol) > 0:
				bad.append("%s dir %d: nan %d viol %d" % [who, dir, int(on.nan), int(on.viol)])
			if shown < 1.0:
				bad.append("%s dir %d: the pre-read shows %.2f units (1 wanted)" % [who, dir, shown])
			if rest > 0.0:
				bad.append("%s dir %d: the pose is still on 60 ticks after the pre-read went (%.3f)" % [who, dir, rest])
			if float(on.moved) != 0.0:
				bad.append("%s dir %d: the sim's position moved" % [who, dir])
	# the request starts: it lets go (the weight falls to 0 inside the exit ramp and a few ticks), a stale one lets go too, an empty one draws nothing
	var rq: Dictionary = _pre_probe("PROTAGONIST", 1, "request", false)
	if float(rq.samples[9 + 12][2]) > 0.0:
		bad.append("a request starting leaves the pre-read on 12 ticks later (%.3f)" % float(rq.samples[21][2]))
	var st: Dictionary = _pre_probe("PROTAGONIST", 1, "stale", false)
	if float(st.samples[4 + 10 + 14][2]) > 0.0 or float(st.samples[39][2]) > 0.0:
		bad.append("a pre-read that never became a request is still drawn after its stale ticks (%.3f)" % float(st.samples[39][2]))
	var none: Dictionary = _pre_probe("PROTAGONIST", 1, "none", false)
	for k in range(none.samples.size()):
		if float(none.samples[k][2]) != 0.0:
			bad.append("an empty pre-read drew a pose")
			break
	_expect(bad.is_empty(), "stick pre-read: each direction of each fighter eases its piece in before the request, lets go as it starts or lapses, within limits: %s" % str(bad))
	print("stick pre-read: %s" % " | ".join(seen))


func _test_beam_shove() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		for dur in [15, 9]:
			var on: Dictionary = _shove_probe(who, dur, false)
			var off: Dictionary = _shove_probe(who, dur, true)
			var sink: float = 0.0
			var lean: float = 0.0
			for k in range(on.samples.size()):
				sink = maxf(sink, float(off.samples[k][1]) - float(on.samples[k][1]))
				lean = maxf(lean, absf(float(on.samples[k][0]) - float(off.samples[k][0])))
			var rest: float = 0.0
			for k in range(50, 60):
				rest = maxf(rest, absf(float(on.samples[k][0]) - float(off.samples[k][0])) + absf(float(on.samples[k][1]) - float(off.samples[k][1])))
			seen.append("%s %d ticks: sink %.1f lean %.1f rest %.2f cleared %d" % [who.substr(0, 1), dur, sink, lean, rest, int(on.cleared_at)])
			if int(on.nan) > 0 or int(on.viol) > 0:
				bad.append("%s %d: nan %d viol %d" % [who, dur, int(on.nan), int(on.viol)])
			if sink < 6.0:
				bad.append("%s %d: the dig-in sinks the pelvis %.1f (6 wanted)" % [who, dur, sink])
			if rest > 0.35 or int(on.cleared_at) < 0:
				bad.append("%s %d: not back to the stand after the slide (diff %.2f, cleared %d)" % [who, dur, rest, int(on.cleared_at)])
	_expect(bad.is_empty(), "beam shove: the body is thrown back and digs in for the slide, within limits, and is gone after: %s" % str(bad))
	print("beam shove: %s" % " | ".join(seen))


## The snap on the body (docs/animation/snap-poses.md), through the real event path with hand-made cues (the sim's well is not needed): the lunge's cue marked `snap` starts the dart (pitched up at a rival above), each
## `snap_miss` text plays its own recovery, `charge_in_place` holds the coil until charge_light, charge_feint (no peel) or a blow ends it. Each shows, stays inside the joints, keeps a grounded foot on the floor, ramps with no
## pop and hands back. A lunge cue that is not marked changes nothing, and so does --no-snap-poses.
func _snap_cue(S: SimState, slot: int, kind: String, text: String, source: String, amount: float, n: int) -> SimState.FxEvent:
	var e := SimState.FxEvent.new()
	e.type = "cue"
	e.tick = S.tick
	e.actor = float(slot)
	e.kind = kind
	e.text = text
	e.source = source
	e.target = float(1 - slot)
	e.amount = amount
	e.n = n
	return e


## what: dart, dart_up, plain (a lunge with no mark), miss_commit, miss_drift, miss_escape, place, place_go (charge_light at 40), place_feint (charge_feint at 40), hit (drift, struck at 12)
func _snap_probe(who: String, what: String, on: bool, reduced: bool = false) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1700.0
	f0.y = WorldWater.floorAt(S, f0.x, f0.z)
	f1.y = f0.y + (500.0 if what == "dart_up" else 0.0)
	f0.state = "free"
	f1.state = "free"
	f0.vx = 0.0
	f0.vy = 0.0
	f0.rush = null
	S.dirS.ex = null
	RenderAnim.snap_poses = on
	var was_reduced: bool = RenderAnim.reduced_motion
	RenderAnim.reduced_motion = reduced
	var res := {"nan": 0, "viol": 0, "samples": [], "foot": [], "peel": false}
	for k in range(100):
		S.tick = 9000 + k
		S.T = 900.0 + float(k) / 60.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		var evs: Array = [te]
		if what == "dart" or what == "dart_up" or what == "plain":
			if k == 4:
				evs.append(_snap_cue(S, 0, "lunge_light", "lunge", "" if what == "plain" else "snap", 6.0, 20))
			if k == 10:
				f0.rush = SimState.Rush.new()
				f0.rush.tgt = f1
				f0.rush.off = -60.0
				f0.rush.end = S.T + 20.0 / 60.0
			if k == 30:
				f0.rush = null
		elif what.begins_with("miss_") or what == "hit":
			if k == 4:
				evs.append(_snap_cue(S, 0, "snap_miss", "drift" if what == "hit" else what.substr(5), "", 4.0, 0))
			if what == "hit" and k == 12:
				var d := SimState.FxEvent.new()
				d.type = "damage"
				d.tick = S.tick
				d.victim = 0
				d.attacker = 1
				d.kind = "light"
				d.region = "torso"
				d.amount = 20.0
				evs.append(d)
		else:
			if k == 4:
				evs.append(_snap_cue(S, 0, "charge_in_place", "light", "", 0.0, 0))
			if k == 40 and what == "place_go":
				evs.append(_snap_cue(S, 0, "charge_light", "charge", "", 0.0, 12))
				f0.rush = SimState.Rush.new()
				f0.rush.end = S.T + 12.0 / 60.0
			if k == 52 and what == "place_go":
				f0.rush = null
			if k == 40 and what == "place_feint":
				evs.append(_snap_cue(S, 0, "charge_feint", "", "", 0.0, 0))
		RenderAnim.consume(S, evs)
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		res.samples.append([a0.head_center() - a0.socket("pelvis"), a0.socket("pelvis"), a0.socket("hand_r"), a0.socket("hand_l")])
		res.foot.append(minf(a0.socket("foot_r").y, a0.socket("foot_l").y))
		if String(a0._ag_kind) == "charge_feint":
			res.peel = true
	RenderAnim.snap_poses = true
	RenderAnim.reduced_motion = was_reduced
	return res


## the largest of the four reads between two runs at each tick
func _snap_diff(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k in range(a.samples.size()):
		var d: float = 0.0
		for j in range(4):
			d = maxf(d, ((a.samples[k][j] as Vector3) - (b.samples[k][j] as Vector3)).length())
		out.append(d)
	return out


func _test_snap_poses() -> void:
	_standing = true
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		var line: Array = []
		var shapes: Dictionary = {}
		for what in ["dart", "dart_up", "miss_commit", "miss_drift", "miss_escape", "place"]:
			var on: Dictionary = _snap_probe(who, what, true)
			var off: Dictionary = _snap_probe(who, what, false)
			var d: Array = _snap_diff(on, off)
			var peak: float = 0.0
			var step: float = 0.0
			var head_step: float = 0.0   # the head and the pelvis: the body itself, which a ramp must not jump
			var at: Array = [0, 0]
			for k in range(d.size()):
				peak = maxf(peak, float(d[k]))
				if k > 4:
					for j in range(4):
						# what the layer adds to this tick's movement: the plain run's own motion (the idle's sweeps) is not the layer's
						var dv: float = ((on.samples[k][j] as Vector3) - (on.samples[k - 1][j] as Vector3)).length() - ((off.samples[k][j] as Vector3) - (off.samples[k - 1][j] as Vector3)).length()
						if j < 2 and dv > head_step:
							head_step = dv
							at[0] = k
						elif j >= 2 and dv > step:
							step = dv
							at[1] = k
			shapes[what] = on
			line.append("%s %.0f (a tick: body %.1f, hands %.1f)" % [what, peak, head_step, step])
			if int(on.nan) > 0 or int(on.viol) > int(off.viol):
				bad.append("%s %s: nan %d, joints past a limit %d (the plain run %d)" % [who, what, int(on.nan), int(on.viol), int(off.viol)])
			if peak < 8.0:
				bad.append("%s %s: moves the body %.1f units at most (8 wanted)" % [who, what, peak])
			if head_step > 12.0 or step > 24.0:
				bad.append("%s %s: a jump in one tick (head or pelvis %.1f at %d, 12 at most; a hand %.1f at %d, 24 at most)" % [who, what, head_step, int(at[0]), step, int(at[1])])
			if what != "place" and float(d[d.size() - 1]) > 0.6:
				bad.append("%s %s: not handed back at the end (%.2f)" % [who, what, float(d[d.size() - 1])])
			if what == "miss_drift" or what == "place":
				for k in range(20, 24):
					if absf(float(on.foot[k])) > 8.0:
						bad.append("%s %s: the lower foot is %.1f off the floor at tick %d" % [who, what, float(on.foot[k]), k])
						break
		# the three misses and the dart are different things
		var apart: float = 99.0
		for pair in [["miss_commit", "miss_drift"], ["miss_commit", "miss_escape"], ["miss_drift", "miss_escape"]]:
			var m: Array = _snap_diff(shapes[pair[0]], shapes[pair[1]])
			var most: float = 0.0
			for k in range(6, 24):
				most = maxf(most, float(m[k]))
			apart = minf(apart, most)
		if apart < 8.0:
			bad.append("%s: two of the misses differ by %.1f units at most (8 wanted)" % [who, apart])
		# a rival above: the dart tips up
		var up_y: float = (shapes["dart_up"].samples[24][0] as Vector3).y
		var flat_y: float = (shapes["dart"].samples[24][0] as Vector3).y
		if up_y - flat_y < 2.0:
			bad.append("%s: the dart at a rival above does not tip up (head over pelvis %.1f against %.1f level)" % [who, up_y, flat_y])
		# an unmarked lunge is the lunge as before, bit for bit
		var p_on: Array = _snap_diff(_snap_probe(who, "plain", true), _snap_probe(who, "plain", false))
		for k in range(p_on.size()):
			if float(p_on[k]) > 0.001:
				bad.append("%s: a lunge that is not marked snap differs by %.3f at tick %d" % [who, float(p_on[k]), k])
				break
		# what ends them
		var hit: Array = _snap_diff(_snap_probe(who, "hit", true), _snap_probe(who, "hit", false))
		if float(hit[24]) > 0.6:
			bad.append("%s: a blow at tick 12 leaves the miss on at tick 24 (%.2f)" % [who, float(hit[24])])
		for how in ["place_go", "place_feint"]:
			var r_on: Dictionary = _snap_probe(who, how, true)
			var r_off: Dictionary = _snap_probe(who, how, false)
			var dd: Array = _snap_diff(r_on, r_off)
			if how == "place_feint":
				if r_on.peel:
					bad.append("%s: a charge let go from its place plays the flight's peel" % who)
				# the plain run peels (the agency's feint), so compare against its own stand once both are done
				if float(dd[80]) > 0.6:
					bad.append("%s %s: still on 40 ticks after (%.2f)" % [who, how, float(dd[80])])
			elif float(dd[70]) > 0.6:
				bad.append("%s %s: still on 30 ticks after (%.2f)" % [who, how, float(dd[70])])
		# reduced motion draws it smaller
		var p_full: float = ((_snap_probe(who, "place", true).samples[50][1] as Vector3) - (_snap_probe(who, "place", false).samples[50][1] as Vector3)).length()
		var p_less: float = ((_snap_probe(who, "place", true, true).samples[50][1] as Vector3) - (_snap_probe(who, "place", false, true).samples[50][1] as Vector3)).length()
		if p_less > 0.8 * p_full:
			bad.append("%s: reduced motion draws the held charge's sink %.1f against %.1f" % [who, p_less, p_full])
		seen.append("%s: %s; misses apart %.0f" % [who.substr(0, 1), ", ".join(line), apart])
	_expect(bad.is_empty(), "the snap's body: dart, three misses and the charge in place show, stay in the joints, keep the floor and hand back: %s" % str(bad))
	print("snap poses: %s" % " | ".join(seen))
	_standing = false


## The charge planted in place (docs/animation/charge-plant.md), on the real sim with grabCharge forced on: slot `slot` holds B (or the strike stick toward) from tick 0 to `rel` from 8 body heights, every event fed to
## the bodies. The look comes on `delay_ticks` after the sim's `charge_plant` (the ticks Controls holds the pulse for), the crouch held under it; a slow tap let go before shows nothing of it; it ends with the charge;
## with the switch off nothing is drawn.
func _plant_probe(slot: int, stick: bool, rel: int, on: bool, gc: int = 1, ticks: int = 110) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gc)
	SimInputData.load_and_apply()
	var level: String = DirAI.level
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": slot != 0, "p2": slot != 1}, {"intro": false, "v2": [true, true], "horde": false, "well": false})
	var P = S.fighters[slot]
	var C = S.fighters[1 - slot]
	C.ai = null
	for f in S.fighters:
		f.hp = 100000.0
		f.ki = 100.0
	C.x = SimWrap.wrap(P.x + (1.0 if slot == 0 else -1.0) * (float(DirData.contact().offset) + 8.0 * DirInterrupt.BH))
	C.y = P.y
	for _t in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	RenderAnim._fighters.clear()
	RenderAnim.plant_poses = on
	var res := {"plant": -1, "samples": [], "inplace": [], "nan": 0, "viol": 0, "ks": "", "delay_hz": 0}
	for t in range(ticks):
		var i := SimIntent.new()
		if stick:
			i.rsStart = t == 0
			i.rsHeld = t < rel
			i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(S.fighters[slot].x, S.fighters[1 - slot].x) >= 0.0 else SimStrikeRead.LEFT
			i.rsRelease = t == rel
			i.rsLevel = 1 if t >= 12 else 0
		else:
			i.sig = t == 0
			i.sigHeld = t < rel
		var ij: Array = [SimIntent.new(), SimIntent.new()]
		ij[slot] = i
		SimCore.step(S, ij)
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "charge_plant" and int(e.actor) == slot and int(res.plant) < 0:
				res.plant = t
		RenderAnim.consume(S, S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		var a: AnimFighter = RenderAnim.solve(S, S.fighters[slot])
		RenderAnim.solve(S, S.fighters[1 - slot])
		for b in range(AnimRig.N):
			if is_nan(a.q[b].x) or is_nan(a.q[b].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a.q, a._rd.shape_key).size()
		res.samples.append([a.head_center() - a.socket("pelvis"), a.socket("pelvis"), a.socket("hand_r"), a.socket("hand_l")])
		res.inplace.append(DirBrawl.inPlace(S.fighters[slot]))
		if not a._cp.is_empty() and String(a._cp.ks) != "":
			res.ks = String(a._cp.ks)
	SimCore.dispose(S)
	DirAI.level = level
	DirInterrupt.setGrabChargeForce(-1)
	RenderAnim.plant_poses = true
	return res


## The charged strike held in Pile-On (docs/animation/pile-charge.md), on the real sim with the switch forced on: a tap shows nothing, a hold comes on and stays, a pack blow takes it away
## (one more than charge.shrugsLight lets it outlast; those leave it on), a release throws the blow out of it.
## `how`: "B" or "stick"; `rel`: the tick it is let go; `spoil`: the tick a pack blow lands on the seat (-1 none); `blows`: how many land, one a tick from there.
func _pile_probe(slot: int, how: String, rel: int, on: bool, spoil: int = -1, blows: int = 1) -> Dictionary:
	SimInputData.load_and_apply()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": true, "intro": false})
	RenderAnim._fighters.clear()
	RenderAnim.pile_charge = on
	var A = S.fighters[slot]
	var k: int = -1
	for t in range(500):
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		RenderAnim.consume(S, S.out.fx)
		S.out.fx.clear()
		for f in S.fighters:
			f.hp = f.maxhp
		for i in range(S.fighters.size()):
			RenderAnim.solve(S, S.fighters[i])
		if k < 0 and t > 150:
			for i in range(SimHorde.seats, S.fighters.size()):
				if S.fighters[i].hd.phase == 2 and not S.fighters[i].out:
					k = i
					break
		if k >= 0:
			break
	var out: Dictionary = {"staged": k >= 0, "marks": [], "cues": [], "viol": 0, "nan": 0, "picks": [], "w": [], "covered": 0}
	if k < 0:
		return out
	var M = S.fighters[k]
	var af: AnimFighter = RenderAnim.fighter(S, A)
	var had: Array = af._hs_pick.keys()
	for t in range(rel + 70):
		A.hp = A.maxhp
		A.ki = 100.0
		A.power = 100.0
		M.hd.phase = 5   # it reels the whole time, held in front of the seat
		M.hd.t = S.tick + 1000
		M.hd.worth = 500.0
		M.x = SimWrap.wrap(A.x + 1.5 * DirBands.BH)
		M.y = A.y
		M.vx = 0.0
		M.vy = 0.0
		S.horde.mark[slot] = k
		for q in range(SimHorde.seats, SimHorde.placeEnd()):
			S.fighters[q].hd.ready = S.tick + 600
		var i := SimIntent.new()
		i.mode = 0
		if t <= rel:
			if how == "B":
				i.sig = t == 0
				i.sigHeld = t < rel
			else:
				i.rsStart = t == 0
				i.rsHeld = t < rel
				i.rsRelease = t == rel
				i.rsDir = SimStrikeRead.RIGHT
		if spoil >= 0 and t >= spoil and t < spoil + blows:
			S.horde.mark[k] = slot
			M.hd.phase = 3
			M.x = SimWrap.wrap(A.x + SimMathx.jsign(A.face) * 0.6 * DirBands.BH)
			DirHorde._strike(S, M)
		var ij: Array = [SimIntent.new(), SimIntent.new(), null, null, null]
		ij[slot] = i
		SimCore.step(S, ij)
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_charge" and int(e.actor) == slot:
				out.cues.append(String(e.text))
		RenderAnim.consume(S, S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		for n in range(S.fighters.size()):
			RenderAnim.solve(S, S.fighters[n])
		out.viol += AnimJoints.violations(af.q, "").size()
		for b in range(AnimRig.N):
			if is_nan(af.q[b].x) or is_nan(af.q[b].w):
				out.nan += 1
		if af._contact_now and not af._pc.is_empty() and af._pc_ks == "" and float(af._pc.end) >= 0.0:
			out.covered += 1
		out.marks.append([af.socket("hand_r"), af.socket("hand_l"), af.socket("head"), af.socket("pelvis")])
	for key in af._hs_pick:
		if not had.has(key):
			out.picks.append(String(af._hs_pick[key]))
	out.pair = af.pair_key
	return out


func _pile_diff(a: Dictionary, b: Dictionary) -> Array:
	var d: Array = []
	for t in range(mini(a.marks.size(), b.marks.size())):
		var m: float = 0.0
		for q in range(4):
			m = maxf(m, (a.marks[t][q] as Vector3).distance_to(b.marks[t][q]))
		d.append(m)
	return d


## Pile-On's held X (docs/animation/pending/held-x-look): the flurry's blows draw as one on one's burst, the set before the stream, the legs planted between blows, and at
## a broken body each blow is the director's own piece. On the real sim with Combat's switch forced on; a mashed X is the control.
func _held_x_run(hold: bool, worth: float, jug: bool) -> Dictionary:
	var S: SimState = _hz_start(12345)
	for i in range(60):
		main.frame(1.0 / 60.0)
	var R = S.horde
	R.rest = 0
	R.wave = 1
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 99
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 1000000
	var A = S.fighters[0]
	var top: float = -1.0e9
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(A.x + float(j) * 100.0)))
	A.y = top + 3.0 * DirBands.BH
	A.face = 1.0
	A.state = "free"
	A.rush = null
	A.vx = 0.0
	A.vy = 0.0
	A.ki = 100.0
	for n in range(SimHorde.places):
		var k: int = SimHorde.seats + n
		var f = S.fighters[k]
		if n == 0:
			SimHorde.fresh(S, k, String(SimHorde.packCfg(1).fighter), SimWrap.wrap(A.x + DirBands.BH), A.y)
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = 1
			f.hd.worth = worth
			f.hd.phase = 5
			f.hd.t = S.tick + 1000000
			f.vx = 0.0
			f.vy = 0.0
			f.face = -1.0
			S.horde.mark[k] = 0
		elif not f.out:
			DirHorde._away(S, k, "check")
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		if S.fighters[k].out:
			S.fighters[k].hd.t = S.tick + 1000000
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	S.jugOn = jug
	RenderAnim._fighters.clear()
	var out := {"set": 0.0, "blows": 0, "burst": 0, "as_burst": 0, "low": 0, "picks": 0, "drawn": 0, "styles": {}}
	var last_at: int = 0
	for t in range(-2, 90):
		A.hp = A.maxhp
		var i := SimIntent.new()
		i.mode = 0
		if t >= 0:
			i.light = t == 0 if hold else t % 10 == 0
			i.lightHeld = true if hold else t % 10 < 3
		main.host.film_in = [i, null]
		main.frame(1.0 / 60.0)
		var af: AnimFighter = RenderAnim.fighter(S, A)
		if t >= 4 and t < 16:
			out.set = maxf(out.set, af.burst_set)
		if not af.press.is_empty() and t >= 18:
			var st: String = String(af.press.get("style", ""))
			out.styles[st] = int(out.styles.get(st, 0)) + 1
			if st == "burst" and String(af.press.get("limb", "")).begins_with("hand") and af.dig_w < 0.7:
				out.low += 1
		if DirHorde.heldBlow(A) > 0 and int(A.hd.at) != last_at and af._hs_ex != null:
			last_at = int(A.hd.at)
			var args: Dictionary = {}
			for b in af._hs_ex.beats:
				if b.op == "strike":
					args = b.args
			out.blows += 1
			if int(args.get("burst", 0)) == DirHorde.heldBlow(A) - 1:
				out.burst += 1
			var pick: String = DirHorde.pressPiece(S, A)
			if pick != "":
				out.picks += 1
				if String(args.get("press", "")) == pick:
					out.drawn += 1
	main.host.film_in = [null, null]
	return out


func _test_held_x_pile() -> void:
	var was: int = DirHorde._heldForce
	DirHorde.setHeldForce(1)
	var hold: Dictionary = _held_x_run(true, 1000.0, false)
	var mash: Dictionary = _held_x_run(false, 1000.0, false)
	var air: Dictionary = _held_x_run(true, 2.0, true)
	DirHorde.setHeldForce(was)
	var bad: Array = []
	if int(hold.blows) < 8 or int(hold.burst) != int(hold.blows):
		bad.append("held: %d of %d flurry blows carry their burst number" % [hold.burst, hold.blows])
	if int(hold.styles.get("burst", 0)) < 40:
		bad.append("held: drawn as %s, not the burst" % str(hold.styles))
	if float(hold.set) < 0.8:
		bad.append("held: the set before the stream reaches %.2f" % hold.set)
	if int(hold.low) > 0:
		bad.append("held: the legs come up between blows on %d ticks" % hold.low)
	if mash.styles.has("burst") or float(mash.set) > 0.0 or int(mash.blows) != 0:
		bad.append("mashed: %s, set %.2f, %d flurry blows" % [str(mash.styles), mash.set, mash.blows])
	if int(air.picks) < 1 or int(air.drawn) != int(air.picks):
		bad.append("at a broken body: %d of the director's %d picks drawn" % [air.drawn, air.picks])
	_expect(bad.is_empty(), "Pile-On's held X is one on one's burst, set and planted, with the director's piece at a broken body; a mash is not: %s" % str(bad))
	print("held X in Pile-On: %d blows, %d burst, set %.2f; mashed %s; broken body %d of %d picks drawn" % [hold.blows, hold.burst, hold.set, str(mash.styles), air.drawn, air.picks])


## A pack body knocked off its feet (DirOffFeet: state "dropped", still phase 5, its time set to the whole fall) draws the fall with no reel over it; one struck and
## standing still reels. The dropped body is read beside the same drop at a phase that cannot reel (2, in the crowd): the two must be the same pose.
func _off_feet_run(phase: int, down: bool) -> Dictionary:
	var S: SimState = _hz_start(12345)
	for i in range(60):
		main.frame(1.0 / 60.0)
	var R = S.horde
	R.rest = 0
	R.up = 99
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 1000000
	var A = S.fighters[0]
	var k: int = SimHorde.seats
	var M = S.fighters[k]
	var top: float = -1.0e9
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(A.x + float(j) * 100.0)))
	A.y = top + 8.0 * DirBands.BH
	for n in range(SimHorde.seats + 1, SimHorde.placeEnd()):
		if not S.fighters[n].out:
			DirHorde._away(S, n, "check")
		S.fighters[n].hd.t = S.tick + 1000000
	SimHorde.fresh(S, k, String(SimHorde.packCfg(1).fighter), SimWrap.wrap(A.x + 2.0 * DirBands.BH), A.y)
	M.out = false
	SimHorde.clearBody(M.hd)
	M.hd.kind = 1
	M.hd.worth = 99.0
	M.hd.phase = 2
	M.hd.t = S.tick + 1000000
	M.face = -1.0
	S.horde.mark[k] = 0
	RenderAnim._fighters.clear()
	for i in range(30):
		main.frame(1.0 / 60.0)
	var was: int = int(RenderAnim.fighter(S, M).debug.get("horde_reels", 0))
	if down:
		SimFighter.drop(S, M, 240, 600.0, 300.0)
	M.hd.phase = phase
	M.hd.t = S.tick + 240
	for i in range(12):
		M.hd.phase = phase   # (the sim's own turn-taking must not move it off the phase being read)
		main.frame(1.0 / 60.0)
	var af: AnimFighter = RenderAnim.fighter(S, M)
	var res := {"q": af.q.duplicate(), "reels": int(af.debug.get("horde_reels", 0)) - was, "state": M.state, "face": af.vface, "face_after": af.vface}
	# lying (no speed along the ground), the seat goes past it: its facing is held
	A.x = SimWrap.wrap(M.x + 3.0 * DirBands.BH)
	for i in range(8):
		M.hd.phase = phase
		M.vx = 0.0
		main.frame(1.0 / 60.0)
	res.face_after = af.vface
	return res


func _test_off_feet_no_reel() -> void:
	var down: Dictionary = _off_feet_run(5, true)
	var plain: Dictionary = _off_feet_run(2, true)
	var stood: Dictionary = _off_feet_run(5, false)
	var apart: float = 0.0
	var reel: float = 0.0
	var idle: Dictionary = _off_feet_run(2, false)
	for i in range(AnimRig.N):
		apart = maxf(apart, (down.q[i] as Quaternion).angle_to(plain.q[i]))
		reel = maxf(reel, (stood.q[i] as Quaternion).angle_to(idle.q[i]))
	var bad: Array = []
	if String(down.state) != "dropped" or String(plain.state) != "dropped":
		bad.append("the staged body is %s / %s, not dropped" % [down.state, plain.state])
	if int(down.reels) != 0 or apart > 0.05:
		bad.append("knocked off its feet: %d reels begun, %.2f rad from the fall with no reel" % [down.reels, apart])
	if int(stood.reels) < 1 or reel < 0.2:
		bad.append("struck and standing: %d reels begun, %.2f rad from standing" % [stood.reels, reel])
	if float(down.face) != -1.0 or float(down.face_after) != float(down.face):
		bad.append("lying, the seat past it: face %.0f before, %.0f after (held, toward where the blow came from)" % [down.face, down.face_after])
	if float(stood.face_after) == float(stood.face):
		bad.append("standing, the seat past it: it did not turn to it (face %.0f)" % stood.face_after)
	_expect(bad.is_empty(), "a pack body knocked off its feet falls with no reel over it; one struck and standing still reels: %s" % str(bad))
	print("off its feet: %.3f rad from the plain fall; a standing reel %.2f rad from standing" % [apart, reel])


## A tapped B's raise starts at the press (agency.json charge_plant.early): on the staged pack, a tap of 3 ticks and one of 8 both have the striking limb at the top by tick 9, and with the
## switch off (today's raise) neither does. The piece is said at the press here as Combat's half will say it (on_b_piece).
func _test_tap_raise() -> void:
	AnimData.load_every_wave()
	var was_p: bool = RenderAnim.horde_poses
	var was_s: bool = RenderAnim.horde_strikes
	var was_c: bool = RenderAnim.pile_charge
	RenderAnim.horde_poses = true
	RenderAnim.horde_strikes = true
	RenderAnim.pile_charge = true
	DirHorde.setChargeForce(1)
	var E: Dictionary = AnimData.agency.charge_plant.early
	var was_on: bool = bool(E.enabled)
	var late: Array = []
	var early: Array = []
	var said: Array = []
	for slot in [0, 1]:
		for rel in [3, 8]:
			var got: Array = []
			for on in [false, true]:
				E.enabled = on
				got.append(_tap_raise_probe(slot, rel))
			var who: String = "%s tap %d" % ["P" if slot == 0 else "R", rel]
			said.append("%s: %.0f deg off the top today, %.0f with it (%s)" % [who, got[0].off, got[1].off, got[1].ks])
			if not (got[1].off <= 25.0):
				late.append("%s %.0f" % [who, got[1].off])
			if not (got[0].off > 25.0):
				early.append("%s %.0f" % [who, got[0].off])
	E.enabled = was_on
	RenderAnim.horde_poses = was_p
	RenderAnim.horde_strikes = was_s
	RenderAnim.pile_charge = was_c
	DirHorde.setChargeForce(-1)
	print("tap raise: " + "; ".join(said))
	_expect(late.is_empty(), "tap raise: the striking limb is at the top by tick 9 on a tap of 3 and of 8 ticks (within 25 degrees); late: %s" % str(late))
	_expect(early.is_empty(), "tap raise, the control: with the switch off today's raise is not at the top by tick 9; it was for: %s" % str(early))


## The least the striking limb's bones are from the piece's chamber over ticks 1 to 9 after a press of B held `rel` ticks, in degrees, and the piece.
func _tap_raise_probe(slot: int, rel: int) -> Dictionary:
	SimInputData.load_and_apply()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": true, "intro": false})
	RenderAnim._fighters.clear()
	var A = S.fighters[slot]
	var k: int = -1
	for t in range(500):
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		RenderAnim.consume(S, S.out.fx)
		S.out.fx.clear()
		for f in S.fighters:
			f.hp = f.maxhp
		for i in range(S.fighters.size()):
			RenderAnim.solve(S, S.fighters[i])
		if t > 150:
			for i in range(SimHorde.seats, S.fighters.size()):
				if S.fighters[i].hd.phase == 2 and not S.fighters[i].out:
					k = i
					break
		if k >= 0:
			break
	var out: Dictionary = {"off": 999.0, "ks": "not staged"}
	if k < 0:
		return out
	var M = S.fighters[k]
	var af: AnimFighter = RenderAnim.fighter(S, A)
	var piece: String = String(DirRecipe.rec().pools[DirRecipe.poolKey(A)]["brawl.heavy.advance"][0].id)
	var id: String = AnimData.resolve_strike(af.pair_key, piece)
	if not AnimData.keysets.has(id):
		out.ks = "no piece " + piece
		return out
	out.ks = id
	var ks: Dictionary = AnimData.keysets[id]
	var limb: String = String(ks.limb)
	var sd: String = "l" if limb.ends_with("_l") else "r"
	var names: Array = ["thigh_" + sd, "shin_" + sd] if (limb.begins_with("foot") or limb.begins_with("knee")) else ["upper_arm_" + sd, "forearm_" + sd]
	var top: AnimPose = AnimData.pose(String(ks["keys"][0]["pose"]), false)
	for t in range(10):
		A.hp = A.maxhp
		A.ki = 100.0
		A.power = 100.0
		M.hd.phase = 5
		M.hd.t = S.tick + 1000
		M.hd.worth = 500.0
		M.x = SimWrap.wrap(A.x + 1.5 * DirBands.BH)
		M.y = A.y
		M.vx = 0.0
		M.vy = 0.0
		S.horde.mark[slot] = k
		for q in range(SimHorde.seats, SimHorde.placeEnd()):
			S.fighters[q].hd.ready = S.tick + 600
		var i := SimIntent.new()
		i.mode = 0
		i.sig = t == 0
		i.sigHeld = t < rel
		var ij: Array = [SimIntent.new(), SimIntent.new(), null, null, null]
		ij[slot] = i
		SimCore.step(S, ij)
		if t == 0:
			af.on_b_piece(piece, S.T, S.tick)
		RenderAnim.consume(S, S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		for n in range(S.fighters.size()):
			RenderAnim.solve(S, S.fighters[n])
		if t == 0:
			continue
		var worst: float = 0.0
		for b in names:
			var bi: int = AnimRig.index[b]
			worst = maxf(worst, rad_to_deg(2.0 * acos(clampf(absf(af.q[bi].dot(top.q[bi])), 0.0, 1.0))))
		out.off = minf(float(out.off), worst)
	return out


func _test_pile_charge() -> void:
	AnimData.load_every_wave()
	var was_p: bool = RenderAnim.horde_poses
	var was_s: bool = RenderAnim.horde_strikes
	var was_c: bool = RenderAnim.pile_charge
	RenderAnim.horde_poses = true
	RenderAnim.horde_strikes = true
	DirHorde.setChargeForce(1)
	DirHorde.setSpoilsForce(0)   # (the pose of a charge that's lost: with horde.json spoils on a small blow never ends one)
	var bad: Array = []
	var seen: Array = []
	var ch: Dictionary = DirHorde._c().charge
	var outlasts: int = int(ch.shrug.hits) if bool(ch.get("shrugsLight", false)) else 0   # the light hits a charge outlasts from its first flash (Encounter's charge.shrugsLight)
	var blows: int = 1 + outlasts
	for slot in [0, 1]:
		for how in ["B", "stick"]:
			var who: String = "%s %s" % ["P" if slot == 0 else "R", how]
			var tap: Array = [_pile_probe(slot, how, 2, true), _pile_probe(slot, how, 2, false)]
			var on: Dictionary = _pile_probe(slot, how, 40, true)
			var off: Dictionary = _pile_probe(slot, how, 40, false)
			var sp: Array = [_pile_probe(slot, how, 60, true, 20, blows), _pile_probe(slot, how, 60, false, 20, blows)]
			if not bool(on.staged) or not on.cues.has("start") or not on.cues.has("release"):
				bad.append("%s: not staged (cues %s)" % [who, str(on.cues)])
				continue
			var dt: Array = _pile_diff(tap[0], tap[1])
			var tapped: float = dt.max() if not dt.is_empty() else 99.0
			var d: Array = _pile_diff(on, off)
			var by: int = -1
			for t in range(d.size()):
				if float(d[t]) > 8.0:
					by = t
					break
			var held: float = 0.0
			for t in range(20, 39):
				held = maxf(held, float(d[t]))
			var ds: Array = _pile_diff(sp[0], sp[1])
			var after: float = 0.0
			for t in range(24, mini(ds.size(), 40)):
				after = maxf(after, float(ds[t]))
			var kept: float = 99.0   # the hold after as many hits as it outlasts: the pose stays on
			if outlasts > 0:
				var sh: Array = [_pile_probe(slot, how, 60, true, 20, outlasts), _pile_probe(slot, how, 60, false, 20, outlasts)]
				var dk: Array = _pile_diff(sh[0], sh[1])
				for t in range(24, mini(dk.size(), 40)):
					kept = minf(kept, float(dk[t]))
				if not sh[0].cues.has("shrug") or sh[0].cues.has("spoiled") or kept < 8.0:
					bad.append("%s: a hit the charge outlasts took the hold away: %.1f units left (cues %s)" % [who, kept, str(sh[0].cues)])
			var jump: float = 0.0   # the hands on the ticks the hold gives way to the blow (the blow's own snap at contact comes later)
			for t in range(39, 46):
				for q in range(2):
					jump = maxf(jump, (on.marks[t][q] as Vector3).distance_to(on.marks[t - 1][q]))
			var thrown: String = String(on.picks[0]) if not on.picks.is_empty() else ""
			var want: bool = false
			if how == "stick":
				want = thrown == String(AnimData.agency.charge_plant.stick.toward.get(on.pair, "")) or thrown == AnimData.resolve_strike(on.pair, String(DirRecipe.rec().pools[("protagonist" if slot == 0 else "rival")].get("stick.charged.toward", [{}])[0].get("id", "")))
			else:
				for row in DirRecipe.rec().pools["protagonist" if slot == 0 else "rival"]["brawl.heavy.held"]:
					want = want or thrown == AnimData.resolve_strike(on.pair, String(row.id))
			seen.append("%s: on by %d, %.0f off, throws %s; tap %.2f, after a spoil %.2f, hands %.0f a tick at the release" % [who, by, held, thrown, tapped, after, jump])
			if tapped > 0.01:
				bad.append("%s: a tap drew %.2f units of charge" % [who, tapped])
			if by < 4 or by > 12 or held < 10.0:
				bad.append("%s: the hold shows at tick %d (4 to 12 wanted), %.1f units at most" % [who, by, held])
			if after > 1.0:
				bad.append("%s: %.1f units of charge left after the pack blow (cues %s)" % [who, after, str(sp[0].cues)])
			if jump > 25.0:
				bad.append("%s: a hand moves %.1f units in a tick as the hold is let go" % [who, jump])
			if not want:
				bad.append("%s: the released blow is %s, not a charged piece" % [who, thrown])
			if int(on.nan) > 0 or int(on.viol) > int(off.viol) or int(on.covered) > 0:
				bad.append("%s: nan %d, joints past a limit %d (without it %d), contact covered %d" % [who, int(on.nan), int(on.viol), int(off.viol), int(on.covered)])
	DirHorde.setChargeForce(-1)
	DirHorde.setSpoilsForce(-1)
	RenderAnim.pile_charge = was_c
	RenderAnim.horde_poses = was_p
	RenderAnim.horde_strikes = was_s
	RenderAnim._fighters.clear()
	_expect(bad.is_empty(), "pile charge: a tap shows nothing, a hold is up by tick 12, a pack blow clears it (one more than the charge outlasts), the release throws a charged piece (%s)" % str(bad))
	print("pile charge: %s" % " | ".join(seen))


func _test_charge_plant() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	var delay: int = int(AnimData.agency.get("charge_plant", {}).get("delay_ticks", 4))
	if delay != SimHaptics.PLANT_LOOK_TICKS:
		bad.append("the look waits %d ticks and the pad's pulse %d" % [delay, SimHaptics.PLANT_LOOK_TICKS])
	for slot in [0, 1]:
		for stick in [false, true]:
			var who: String = "%s %s" % ["P" if slot == 0 else "R", "stick" if stick else "B"]
			var on: Dictionary = _plant_probe(slot, stick, 60, true)
			var off: Dictionary = _plant_probe(slot, stick, 60, false)
			var plant: int = int(on.plant)
			if plant < 0:
				bad.append("%s: held, he never planted" % who)
				continue
			var d: Array = _snap_diff(on, off)
			var shown: int = -1
			for k in range(plant + delay, d.size()):
				if float(d[k]) > 8.0:
					shown = k
					break
			var after: int = -1
			for k in range(60, d.size()):
				if float(d[k]) < 0.6:
					after = k
					break
			var peak: float = 0.0
			for k in range(plant + delay + 6, 58):
				peak = maxf(peak, float(d[k]))
			seen.append("%s: plants %d, shows %d, %s, %.0f off the stand, gone by %d" % [who, plant, shown, on.ks, peak, after])
			if int(on.nan) > 0 or int(on.viol) > int(off.viol):
				bad.append("%s: nan %d, joints past a limit %d (without it %d)" % [who, int(on.nan), int(on.viol), int(off.viol)])
			if shown < plant + delay or shown > plant + delay + 8 or peak < 10.0:
				bad.append("%s: planted at %d, the charge shows at %d (%d to %d wanted), %.1f units at most" % [who, plant, shown, plant + delay, plant + delay + 8, peak])
			var last: int = 74 if stick else 90   # B let go closes in with the loaded arm (about 16 ticks, and the blow's hit-stop holds the clock as it eases away); the stick's cell is thrown on the spot
			if after < 0 or after > last:
				bad.append("%s: let go at 60, still drawn at tick %d (wanted by %d)" % [who, after, last])
			var row: Dictionary = AnimData.agency.charge_plant.stick.toward if stick else AnimData.agency.charge_plant.b
			var want: String = String(row["protagonist" if slot == 0 else "antihero"])
			if String(on.ks) != want:
				bad.append("%s: draws %s, the data names %s" % [who, on.ks, want])
			# between the plant and the look he is still down in the crouch, not stood up
			var k0: int = plant + delay - 1
			if (on.samples[k0][1] as Vector3).y > (off.samples[plant - 2][1] as Vector3).y + 2.0:
				bad.append("%s: he stands up between the plant and the look (pelvis %.1f against the crouch's %.1f)" % [who, (on.samples[k0][1] as Vector3).y, (off.samples[plant - 2][1] as Vector3).y])
			# a slow tap, let go two ticks after the plant: no charge is ever drawn
			var tap: Dictionary = _plant_probe(slot, stick, plant + 2, true, 1, 60)
			if String(tap.ks) != "":
				bad.append("%s: let go at %d (planted %d), a charge was drawn (%s)" % [who, plant + 2, plant, tap.ks])
		# the switch off: no plant, and the bodies are bit for bit the same
		var g_on: Array = _snap_diff(_plant_probe(slot, false, 60, true, 0), _plant_probe(slot, false, 60, false, 0))
		for k in range(g_on.size()):
			if float(g_on[k]) > 0.001:
				bad.append("slot %d, grabCharge off: differs by %.3f at tick %d" % [slot, float(g_on[k]), k])
				break
	_expect(bad.is_empty(), "the charge planted in place: it shows 4 ticks after the plant with the crouch held under it, never for a slow tap, ends with the charge and draws nothing with the switch off: %s" % str(bad))
	print("charge plant: %s" % " | ".join(seen))


## A held charge the sim hands on or takes (docs/animation/charge-plant.md), on the real sim with grabCharge forced on: slot `slot` holds B (`dir` 0) or the right stick `dir` in reach from tick 0 to `rel`. At `at` (not -1) the rival is put
## 5.5 body heights past striking distance, so the brawl ends around the charge; 14 ticks later, `then`: "dodge", "guard" or "stagger". flip: the drawn side is swapped as the carry is told (does the planted pose follow it).
func _held_probe(slot: int, dir: int, at: int, rel: int, then: String = "", on: bool = true, flip: bool = false, high: float = 0.0) -> Dictionary:
	DirInterrupt.setGrabChargeForce(1)
	SimInputData.load_and_apply()
	var level: String = DirAI.level
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": slot != 0, "p2": slot != 1}, {"intro": false, "v2": [true, true], "horde": false, "well": false})
	var P = S.fighters[slot]
	var C = S.fighters[1 - slot]
	C.ai = null
	for f in S.fighters:
		f.hp = 100000.0
		f.ki = 100.0
	var side: float = 1.0 if slot == 0 else -1.0
	C.x = SimWrap.wrap(P.x + side * float(DirData.contact().offset))
	if high > 0.0:
		P.y = WorldWater.floorAt(S, P.x, P.z) + high
	C.y = P.y
	for _t in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	RenderAnim._fighters.clear()
	RenderAnim.plant_poses = on
	var res := {"clock": [], "rush": [], "feet": [], "carry": -1, "gone": -1, "samples": [], "cp": [], "side": [], "cpside": [], "nan": 0, "viol": 0, "hash": ""}
	var was: bool = false
	for t in range(rel + 30):
		var toP: float = SimMathx.jsign(SimWrap.sdx(C.x, P.x))
		var i := SimIntent.new()
		if dir == 0:
			i.sig = t == 0
			i.sigHeld = t < rel
		else:
			i.rsStart = t == 0
			i.rsHeld = t < rel
			i.rsDir = SimStrikeRead.UP if dir == SimStrikeRead.UP else (SimStrikeRead.RIGHT if toP < 0.0 else SimStrikeRead.LEFT)
			i.rsRelease = t == rel
			i.rsLevel = 3 if t >= 46 else (2 if t >= 28 else (1 if t >= 12 else 0))
		if t == at:
			C.x = SimWrap.wrap(P.x - toP * (float(DirData.contact().offset) + 5.5 * DirInterrupt.BH))
		if at >= 0 and t == at + 14:
			i.dodge = then == "dodge"
			i.guard = then == "guard"
			i.guardPress = then == "guard"
			if then == "stagger":
				P.stunTicks = 30
		var ij: Array = [SimIntent.new(), SimIntent.new()]
		ij[slot] = i
		SimCore.step(S, ij)
		var a: AnimFighter = RenderAnim.fighter(S, P)
		var told: bool = false
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "charge_plant" and int(e.actor) == slot and String(e.source) == "carried" and int(res.carry) < 0:
				res.carry = t
				told = true
		if told and flip:
			a._held_side = not a._held_side
		var side_was: bool = a._held_side
		RenderAnim.consume(S, S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		a = RenderAnim.solve(S, P)
		RenderAnim.solve(S, C)
		for b in range(AnimRig.N):
			if is_nan(a.q[b].x) or is_nan(a.q[b].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a.q, a._rd.shape_key).size()
		res.samples.append([a.head_center() - a.socket("pelvis"), a.socket("pelvis"), a.socket("hand_r"), a.socket("hand_l")])
		var held: bool = DirBrawl.inPlace(P)
		if was and not held and int(res.gone) < 0:
			res.gone = t
		was = held
		res.cp.append(not a._cp.is_empty())
		res.side.append(side_was)
		res.cpside.append(bool(a._cp.get("side", false)))
		res.rush.append(P.rush != null)
		res.clock.append(S.T)
		res.feet.append([a.socket("foot_r") - a.socket("pelvis"), a.socket("foot_l") - a.socket("pelvis")])
	res.hash = str(SimHash.stateHash(S).gameplay)
	SimCore.dispose(S)
	DirAI.level = level
	DirInterrupt.setGrabChargeForce(-1)
	RenderAnim.plant_poses = true
	return res


func _held_dist(a: Array, b: Array) -> float:
	var d: float = 0.0
	for i in range(a.size()):
		d += (a[i] as Vector3).distance_to(b[i] as Vector3)
	return d


## The tremble of a full charge: the mean distance of the pelvis along x, over ticks k0 to k1, from the same run drawn with the tremble set to nothing (the pose moves as it loads, so its own steps say nothing).
func _held_shake(r: Dictionary, still: Dictionary, k0: int, k1: int) -> float:
	var d: float = 0.0
	for k in range(k0, k1 + 1):
		d += absf((r.samples[k][1] as Vector3).x - (still.samples[k][1] as Vector3).x)
	return d / float(maxi(k1 - k0 + 1, 1))


func _test_charge_held() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	# the carry is Encounter's: on a tree whose sim can't carry the stick's charge, only a planted one is asked about
	var tremble: float = float(AnimData.agency.charge_plant.tremble)
	var sc: GDScript = load("res://sim/director/stick.gd")
	var carry: bool = false
	for m in sc.get_script_method_list():
		if String(m.name) == "carryOut":
			carry = true
	for slot in [0, 1]:
		for dir in [0, SimStrikeRead.UP, SimStrikeRead.RIGHT]:
			var who: String = "%s %s" % ["P" if slot == 0 else "R", "B" if dir == 0 else ("stick up" if dir == SimStrikeRead.UP else "stick toward")]
			# planted from a lunge: full, it trembles, B and the stick alike (the stick's flash has no cue: the sim's stage says it)
			if dir != SimStrikeRead.UP:
				var pl: Dictionary = _plant_probe(slot, dir != 0, 90, true)
				AnimData.agency.charge_plant.tremble = 0.0
				var pl0: Dictionary = _plant_probe(slot, dir != 0, 90, true)
				AnimData.agency.charge_plant.tremble = tremble
				var j0: float = _held_shake(pl, pl0, int(pl.plant) + 7, int(pl.plant) + 13)
				var j1: float = _held_shake(pl, pl0, 50, 66)   # full at 44 (B) and 28 (the stick); in place it goes by itself at 70
				if j1 < 0.1 or j0 > 0.01:
					bad.append("%s planted: full, it trembles %.2f a tick against %.2f while loading" % [who, j1, j0])
			if not carry:
				continue
			# B goes by itself at 70 ticks, so it is carried at 46 (full at 44) and let go at 66; a carried stick never goes by itself
			var at: int = 46 if dir == 0 else 60
			var rel: int = 66 if dir == 0 else 100
			var on: Dictionary = _held_probe(slot, dir, at, rel)
			var c: int = int(on.carry)
			if c < 0:
				bad.append("%s: the brawl ended around the charge and nothing said it was carried" % who)
				continue
			var off: Dictionary = _held_probe(slot, dir, at, rel, "", false)
			if String(on.hash) != String(off.hash):
				bad.append("%s: drawing it changes the sim" % who)
			if int(on.nan) > 0 or int(on.viol) > int(off.viol):
				bad.append("%s: nan %d, joints past a limit %d (without it %d)" % [who, int(on.nan), int(on.viol), int(off.viol)])
			# no sag: from the brawl's pose straight to the charge's, never further off than it started
			var goal: Array = on.samples[c + 14]
			var start: float = _held_dist(on.samples[c - 1], goal)
			var worst: float = 0.0
			for k in range(c, c + 11):
				worst = maxf(worst, _held_dist(on.samples[k], goal))
			if worst > maxf(start, 6.0) + 6.0:
				bad.append("%s: carried at %d, it strays %.0f units from the charge it goes to (it started %.0f off)" % [who, c, worst, start])
			AnimData.agency.charge_plant.tremble = 0.0
			var still: Dictionary = _held_probe(slot, dir, at, rel)
			AnimData.agency.charge_plant.tremble = tremble
			var j: float = _held_shake(on, still, c + 8, c + 18)
			if j < 0.1:
				bad.append("%s: full before the brawl ended, it trembles %.2f a tick after" % [who, j])
			# the brawl's side
			var fl: Dictionary = _held_probe(slot, dir, at, rel, "", true, true)
			var mirror: float = _held_dist(on.samples[c + 14], fl.samples[c + 14])
			if bool(on.cpside[c]) != bool(on.side[c]) or bool(fl.cpside[c]) != bool(fl.side[c]) or bool(on.cpside[c]) == bool(fl.cpside[c]) or mirror < 4.0:
				bad.append("%s: the brawl drew side %s and %s swapped, the charge drew %s and %s (%.0f units apart)" % [who, str(on.side[c]), str(fl.side[c]), str(on.cpside[c]), str(fl.cpside[c]), mirror])
			# what takes him gives way at once
			var lost: Array = []
			for then in ["stagger", "dodge", "guard"]:
				var r: Dictionary = _held_probe(slot, dir, at, rel, then)
				var g: int = int(r.gone)
				if g < 0 or bool(r.cp[g + 2]):
					bad.append("%s: %s at %d, the charge is gone from the sim at %d and still drawn 2 ticks on" % [who, then, at + 14, g])
				lost.append("%s %d" % [then, g])
			# let go, it eases away (it isn't cut)
			var rg: int = int(on.gone)
			if rg < rel or not bool(on.cp[rg + 2]):
				bad.append("%s: let go at %d (the sim at %d), the charge is cut, not eased away" % [who, rel, rg])
			seen.append("%s: carried %d, %.0f off at the start and %.0f at worst, trembles %.2f, sides %.0f apart, lost by %s" % [who, c, start, worst, j, mirror, ", ".join(lost)])
	if carry:
		for slot in [0, 1]:
			var who: String = "P" if slot == 0 else "R"
			# the closing flight: the loaded arm goes with him, and is gone within 2 ticks of arriving
			var fr: Dictionary = _held_probe(slot, 0, 46, 66)
			var k0: int = fr.rush.find(true, 66)
			var k1: int = k0
			while k0 >= 0 and k1 < fr.rush.size() and bool(fr.rush[k1]):
				k1 += 1
			if k0 < 0 or k1 - k0 < 3:
				bad.append("%s: let go at 66 from 5.5 bh, no closing flight to look at (%d to %d)" % [who, k0, k1])
				continue
			var drift: float = 0.0
			for k in range(k0 + 1, k1):
				drift = maxf(drift, ((fr.samples[k][2] as Vector3) - (fr.samples[k][1] as Vector3)).distance_to((fr.samples[65][2] as Vector3) - (fr.samples[65][1] as Vector3)))
			var kg: int = k1   # in the sim's own time: a blow's hit-stop holds the clock, and the charge eases away on it
			while kg < fr.clock.size() - 1 and float(fr.clock[kg]) < float(fr.clock[k1 - 1]) + 3.0 * SimConst.DT - 0.00001:
				kg += 1
			if drift > 14.0 or not bool(fr.cp[k1 - 1]) or bool(fr.cp[kg]):
				bad.append("%s: on the closing flight (%d to %d) the loaded hand moves %.0f units, or the charge isn't let go within 3 ticks of the sim's clock on arrival" % [who, k0, k1, drift])
			# in the air the legs are the flight's and the arms the charge's
			var up_on: Dictionary = _held_probe(slot, 0, 46, 66, "", true, false, 220.0)
			var up_off: Dictionary = _held_probe(slot, 0, 46, 66, "", false, false, 220.0)
			var feet: float = _held_dist(up_on.feet[60], up_off.feet[60])
			var hands: float = _held_dist([up_on.samples[60][2], up_on.samples[60][3]], [up_off.samples[60][2], up_off.samples[60][3]])
			if feet > 6.0 or hands < 8.0:
				bad.append("%s: charging in the air, the feet are %.0f units off the flight's and the hands %.0f" % [who, feet, hands])
			seen.append("%s: flight %d ticks, hand moves %.0f; in the air feet %.0f off flight, hands %.0f" % [who, k1 - k0, drift, feet, hands])
	# the sim's word for how a charge ended (the wind-up's end): read directly, so it holds on a sim that doesn't send it for a planted charge yet
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": true}, {"intro": false, "v2": [true, true], "horde": false, "well": false})
	RenderAnim._fighters.clear()
	var a: AnimFighter = RenderAnim.fighter(S, S.fighters[0])
	var said: Array = []
	for row in [[2, ""], [0, ""], [3, ""], [4, "reach"], [1, "reach"]]:   # 2, the rival ended it, is what a player meets most
		a.windup_cue = {"text": "start", "T": 1.0}
		a._cp = {"drop": "none"}
		a.on_windup("end", "", 0.0, 0, int(row[0]), 2.0)
		var kept: bool = float(a.windup_cue.T) == 1.0
		if String(a._cp.drop) != String(row[1]) or kept != (int(row[0]) == 0):
			said.append("end %d: the planted charge hears '%s', the wind-up cue %s" % [int(row[0]), String(a._cp.drop), "kept" if kept else "replaced"])
	SimCore.dispose(S)
	_expect(said.is_empty(), "how a charge ended reaches the planted pose, and a charge he ended himself leaves the press pose's cue alone: %s" % str(said))
	_expect(bad.is_empty(), "a held charge handed on or taken: it goes straight from the brawl's pose on the brawl's side, trembles once full for either hand, gives way at once to a stagger, a dodge or a guard, eases away on a release: %s" % str(bad))
	print("charge held: %s" % (" | ".join(seen) if carry else "planted only (this sim carries no stick charge)"))


## A charge planted in the open that a brawl takes in (docs/animation/charge-plant.md), on the real sim with grabCharge forced on: slot `slot` holds B (`dir` 0) or the right stick `dir` from 8 body heights; at tick 30 the rival is put
## at striking distance and throws a light, so a brawl starts and takes the charge. `from` is the tick it stops being in place. He lets go at tick 56.
func _handin_probe(slot: int, dir: int, seed: int, press: bool = true) -> Dictionary:
	DirInterrupt.setGrabChargeForce(1)
	SimInputData.load_and_apply()
	var level: String = DirAI.level
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": slot != 0, "p2": slot != 1}, {"intro": false, "v2": [true, true], "horde": false, "well": false})
	var P = S.fighters[slot]
	var C = S.fighters[1 - slot]
	C.ai = null
	for f in S.fighters:
		f.hp = 100000.0
		f.ki = 100.0
	C.x = SimWrap.wrap(P.x + (1.0 if slot == 0 else -1.0) * (float(DirData.contact().offset) + 8.0 * DirInterrupt.BH))
	C.y = P.y
	for _t in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	RenderAnim._fighters.clear()
	var res := {"from": -1, "plant": -1, "samples": [], "side": [], "cp": [], "nan": 0, "viol": 0, "brawl": false, "cp_side": false}
	var was: bool = false
	for t in range(72):
		var toP: float = SimMathx.jsign(SimWrap.sdx(C.x, P.x))
		var i := SimIntent.new()
		if dir == 0:
			i.sig = t == 0
			i.sigHeld = t < 56
		else:
			i.rsStart = t == 0
			i.rsHeld = t < 56
			i.rsRelease = t == 56
			i.rsDir = SimStrikeRead.UP if dir == SimStrikeRead.UP else (SimStrikeRead.RIGHT if toP < 0.0 else SimStrikeRead.LEFT)
			i.rsLevel = 3 if t >= 46 else (2 if t >= 28 else (1 if t >= 12 else 0))
		var j := SimIntent.new()
		if t == 30:
			C.x = SimWrap.wrap(P.x - toP * float(DirData.contact().offset))
			C.y = P.y
			j.light = press
			S.dirS.exN += (seed - 11) * 3   # changes how soon the brawl starts, so the four seeds take both ways in: full, and before full
		var ij: Array = [SimIntent.new(), SimIntent.new()]
		ij[slot] = i
		ij[1 - slot] = j
		SimCore.step(S, ij)
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "charge_plant" and int(e.actor) == slot and int(res.plant) < 0:
				res.plant = t
		RenderAnim.consume(S, S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		# the brawl names a blow's hand by its number in the string, and an even one is drawn mirrored: every blow of his is named so here, so the planted side has to be kept against it
		if t >= 30 and S.dirS.ex != null:
			for bt in S.dirS.ex.beats:
				if not bt.done and bt.op == "strike" and bt.args != null and String(bt.args.get("a", "")) == ("A" if P == S.dirS.ex.A else "D"):
					bt.args["hand"] = "l"
		var a: AnimFighter = RenderAnim.solve(S, P)
		RenderAnim.solve(S, C)
		for b in range(AnimRig.N):
			if is_nan(a.q[b].x) or is_nan(a.q[b].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a.q, a._rd.shape_key).size()
		res.samples.append([a.head_center() - a.socket("pelvis"), a.socket("pelvis"), a.socket("hand_r"), a.socket("hand_l")])
		res.side.append(a._held_side)
		res.cp.append(not a._cp.is_empty())
		var held: bool = DirBrawl.inPlace(P)
		if was and not held and int(res.from) < 0:
			res.from = t
			var ex = S.dirS.ex
			res.brawl = ex != null and (ex.A == P or ex.D == P) and DirBrawl.isBrawl(ex)
			res.cp_side = bool(a._cp.get("side", false))
		was = held
	SimCore.dispose(S)
	DirAI.level = level
	DirInterrupt.setGrabChargeForce(-1)
	return res


## The pose alone: head and hands from the pelvis, so the brawl's step toward the rival (which moves the whole body) isn't counted.
func _pose_dist(a: Array, b: Array) -> float:
	return (a[0] as Vector3).distance_to(b[0]) + ((a[2] as Vector3) - (a[1] as Vector3)).distance_to((b[2] as Vector3) - (b[1] as Vector3)) + ((a[3] as Vector3) - (a[1] as Vector3)).distance_to((b[3] as Vector3) - (b[1] as Vector3))


func _test_charge_handin() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	var taken: int = 0
	for slot in [0, 1]:
		for dir in [0, SimStrikeRead.UP, SimStrikeRead.RIGHT]:
			var who: String = "%s %s" % ["P" if slot == 0 else "R", "B" if dir == 0 else ("stick up" if dir == SimStrikeRead.UP else "stick toward")]
			var line: Array = []
			for seed in [11, 12, 13, 14]:
				var r: Dictionary = _handin_probe(slot, dir, seed)
				var h: int = int(r.from)
				if h < 0 or not bool(r.brawl):
					continue   # this sim doesn't hand it in (a stick charge, before stick-charge), or the light didn't start a brawl
				taken += 1
				var goal: Array = r.samples[h + 11]
				var start: float = _held_dist(r.samples[h - 1], goal)
				var worst: float = 0.0
				for k in range(h, h + 11):
					worst = maxf(worst, _held_dist(r.samples[k], goal))
				var swapped: int = 0
				for k in range(h, h + 12):
					if bool(r.side[k]) != bool(r.cp_side):
						swapped += 1
				if swapped > 0:
					bad.append("%s seed %d: handed in at %d, the brawl draws the other side on %d of 12 ticks" % [who, seed, h, swapped])
				if dir != 0 and worst > maxf(start, 6.0) + 6.0:
					bad.append("%s seed %d: handed in at %d, it strays %.0f units from the pose it goes to (it started %.0f off)" % [who, seed, h, worst, start])
				if int(r.nan) > 0:
					bad.append("%s seed %d: nan %d" % [who, seed, int(r.nan)])
				# held on in the brawl, B looks as it did (it doesn't stand idle holding a full charge); let go, the pose is gone as the blow comes
				if dir == 0:
					# against the same run with no brawl, tick for tick (the charge is still loading, so the pose before the hand-over is not the one to hold to)
					var ctrl: Dictionary = _handin_probe(slot, dir, seed, false)
					var off: float = 0.0
					for k in range(h, h + 12):
						off = maxf(off, _pose_dist(r.samples[k], ctrl.samples[k]))
					worst = off
					if off > 14.0:   # the planted pose is laid at 0.95: a twentieth of the blow under it shows through
						bad.append("%s seed %d: held in the brawl (from %d) he is %.0f units from the charge as it would be in the open" % [who, seed, h, off])
				if bool(r.cp[63]):
					bad.append("%s seed %d: let go at 56, the planted pose is still drawn at 63" % [who, seed])
				line.append("%d at %d: %.0f then %.0f" % [seed, h, start, worst])
			seen.append("%s: %s" % [who, ", ".join(line) if not line.is_empty() else "not handed in"])
	if taken < 8:
		bad.append("only %d hand-ins to look at" % taken)
	_expect(bad.is_empty(), "a charge planted in the open that a brawl takes in stays on its side and goes straight to the brawl's pose: %s" % str(bad))
	print("charge hand-in: %d taken | %s" % [taken, " | ".join(seen)])


## The brawl's charged stick (docs/animation/brawl-charged-release.md), on the real sim: slot `slot` starts a brawl with a light and holds the right stick `dir` from tick 33 to 75. While held past the dwell the body is
## nearer the charged piece's chamber than without the fix; on the damage tick of the release the striking hand is out at its contact (the blow sends the rival and ends the brawl on that tick); the sim is bit for bit
## the same with the fix off.
func _brawl_charge_probe(slot: int, dir: int, on: bool) -> Dictionary:
	SimInputData.load_and_apply()
	var level: String = DirAI.level
	var profile: String = DirData.templatesProfile
	DirData.templatesProfile = "dynamic"
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": slot != 0, "p2": slot != 1}, {"intro": false, "v2": [true, true], "horde": false})
	var P = S.fighters[slot]
	var C = S.fighters[1 - slot]
	C.ai = null
	for f in S.fighters:
		f.hp = 100000.0
		f.ki = 100.0
	var toward: float = 1.0 if slot == 0 else -1.0
	C.x = SimWrap.wrap(P.x + toward * float(DirData.contact().offset))
	C.y = P.y
	for _t in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	RenderAnim._fighters.clear()
	RenderAnim.brawl_charge = on
	var res := {"hit": -1, "hold": [], "at_hit": [], "reach": 0.0, "ks": "", "nan": 0, "viol": 0, "gone": false, "hash": ""}
	var released: int = -1
	for t in range(100):
		var i := SimIntent.new()
		i.light = t == 8
		i.lightHeld = t >= 8 and t < 11
		i.rsStart = t == 33
		i.rsHeld = t >= 33 and t < 75
		i.rsDir = SimStrikeRead.DOWN if dir == 2 else (SimStrikeRead.RIGHT if SimWrap.sdx(P.x, C.x) >= 0.0 else SimStrikeRead.LEFT)
		i.rsRelease = t == 75
		i.rsLevel = 1 if t >= 45 else 0
		var ij: Array = [SimIntent.new(), SimIntent.new()]
		ij[slot] = i
		SimCore.step(S, ij)
		var landed: bool = false
		for e in S.out.fx:
			if e.type == "cue" and int(e.actor) == slot and String(e.kind) == "stick_release":
				released = t
			if e.type == "damage" and int(e.attacker) == slot and String(e.kind) != "impact" and released >= 0 and int(res.hit) < 0:
				res.hit = t
				landed = true
		RenderAnim.consume(S, S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		var a: AnimFighter = RenderAnim.solve(S, P)
		RenderAnim.solve(S, C)
		for b in range(AnimRig.N):
			if is_nan(a.q[b].x) or is_nan(a.q[b].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a.q, a._rd.shape_key).size()
		var pts: Array = [a.socket("hand_r"), a.socket("hand_l"), a.socket("foot_r"), a.socket("foot_l")]
		if t >= 62 and t <= 70:
			res.hold = pts
		if landed or (int(res.hit) >= 0 and t == int(res.hit) + 1):
			res.at_hit = pts
			res.gone = S.dirS.ex == null
			res.reach = maxf(absf((pts[0] as Vector3).x), maxf(absf((pts[1] as Vector3).x), maxf(absf((pts[2] as Vector3).x), absf((pts[3] as Vector3).x))))
		if a._sh_ks != "":
			res.ks = a._sh_ks
	res.hash = str(SimHash.stateHash(S).gameplay)
	SimCore.dispose(S)
	DirAI.level = level
	DirData.templatesProfile = profile
	RenderAnim.brawl_charge = true
	return res


func _pose_pts(id: String, mirrored: bool = false) -> Array:
	var p: AnimPose = AnimData.pose(id, mirrored)
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var gp := PackedVector3Array()
	gp.resize(AnimRig.N)
	AnimPose.fk(p.q, p.hips, gq, gp)
	return [gp[AnimRig.index["hand_r"]], gp[AnimRig.index["hand_l"]], gp[AnimRig.index["foot_r"]], gp[AnimRig.index["foot_l"]]]


## how far two sets of hands are apart (the hands carry the chamber's read; the feet are the ground's)
func _hands_apart(a: Array, b: Array) -> float:
	return ((a[0] as Vector3) - (b[0] as Vector3)).length() + ((a[1] as Vector3) - (b[1] as Vector3)).length()


## The brawl's enders (docs/animation/brawl-charged-release.md): a blow that sends the rival ends the brawl on the tick it lands, so its contact is drawn by the landed layer, and the contact solve puts the
## striking limb on him. Staged: two lights, then the finisher of the brawl by `how`: "launcher" (a B tapped into an open launcher window, the window and the rival's stun written by hand), "full" (B held to full
## charge), "stick" (the right stick's toward charge). `aim` is the limb and the region to measure, "" on the first run (read off the blow as drawn).
func _brawl_ender_probe(slot: int, how: String, on: bool, aim: Dictionary) -> Dictionary:
	SimInputData.load_and_apply()
	var profile: String = DirData.templatesProfile
	DirData.templatesProfile = "dynamic"
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": slot != 0, "p2": slot != 1}, {"intro": false, "v2": [true, true], "horde": false})
	var P = S.fighters[slot]
	var C = S.fighters[1 - slot]
	C.ai = null
	for f in S.fighters:
		f.hp = 100000.0
		f.ki = 100.0
	C.x = SimWrap.wrap(P.x + (1.0 if slot == 0 else -1.0) * float(DirData.contact().offset))
	C.y = P.y
	for _t in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	RenderAnim._fighters.clear()
	var was: Array = [RenderAnim.brawl_aim, RenderAnim.ender_contact, RenderAnim.ender_heavy]
	RenderAnim.brawl_aim = on
	RenderAnim.ender_contact = on
	RenderAnim.ender_heavy = on
	var spark_at: float = -1.0e12   # the height of the hit's spark, as the sim sends it on the damage tick
	var res := {"gone": false, "drawn": false, "peak": -1000.0, "spark": -1000.0, "rise": false, "off_x": 0.0, "over_y": 0.0, "dist": -1.0, "limb": "", "target": "", "viol": 0, "nan": 0, "hit": -1, "hash": ""}
	for t in range(130):
		var i := SimIntent.new()
		var lt: bool = t >= 8 and t < 40 and (t - 8) % 16 < 3
		if how == "stick":
			lt = t >= 8 and t < 11
		i.light = lt and (t - 8) % 16 == 0
		i.lightHeld = lt
		if how == "stick":
			i.rsStart = t == 33
			i.rsHeld = t >= 33 and t < 75
			i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(P.x, C.x) >= 0.0 else SimStrikeRead.LEFT
			i.rsRelease = t == 75
			i.rsLevel = 1 if t >= 45 else 0
		else:
			var hold: int = 3 if how == "launcher" else 50
			i.sig = t == 40
			i.sigHeld = t >= 40 and t < 40 + hold
			if t == 40:
				C.stunTicks = 40
				DirBrawl._s(P, DirBrawl.LC_UNTIL, S.tick + 40)
		var ij: Array = [SimIntent.new(), SimIntent.new()]
		ij[slot] = i
		var ex0 = S.dirS.ex
		SimCore.step(S, ij)
		var hit: bool = false
		for e in S.out.fx:
			if e.type == "damage" and int(e.attacker) == slot and String(e.kind) != "impact":
				hit = true
			if e.type == "spark" and String(e.col) == "#fff3c0" and absf(SimWrap.sdx(C.x, e.x)) < 1.0:
				spark_at = float(e.y)
		RenderAnim.consume(S, S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		var a: AnimFighter = RenderAnim.solve(S, P)
		var o: AnimFighter = RenderAnim.solve(S, C)
		for b in range(AnimRig.N):
			if is_nan(a.q[b].x) or is_nan(a.q[b].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a.q, a._rd.shape_key).size()
		if hit and t > 40 and ex0 != null and S.dirS.ex != ex0:
			res.gone = true
			res.hit = t
			res.drawn = int(a.debug.get("landed_draws", 0)) > 0
			var limb: String = String(aim.get("limb", ""))
			var target: String = String(aim.get("target", ""))
			if limb == "" and not a._rl.is_empty():
				limb = String(a._rl.limb)
				if bool(a._rl.side) and limb.contains("_"):
					limb = limb.substr(0, limb.length() - 1) + ("l" if limb.ends_with("r") else "r")
				target = String(a._rl.target)
			if not a._rl.is_empty() and a._rl.has("shown"):
				limb = String(a._rl.shown)
				target = String(a._rl.shown_target)
				res.rise = bool(a._rl.rise)
			res.limb = limb
			res.target = target
			var sk: Dictionary = AnimData.sockets.get("limbs", {}).get(limb.get_slice("_", 0), {})
			if not sk.is_empty() and String(sk.get("mode", "ik")) == "ik":
				o._full_fk = false
				var rp: Vector3 = o._region_point(target)
				var mx: float = (SimWrap.sdx(P.x, C.x) + o.vface * rp.x) * a.vface
				var surf: float = float(AnimData.sockets.get("regions", {}).get(target, {}).get("surface", 6.5))
				var h: Vector3 = a.socket(limb)
				res.dist = Vector2(mx - surf - float(sk.get("end_len", 6.0)) - h.x, (C.y - P.y) + rp.y - h.y).length()
				res.off_x = absf(mx - surf - float(sk.get("end_len", 6.0)) - h.x)
				res.over_y = h.y - ((C.y - P.y) + rp.y)
				res.spark = Vector2(SimWrap.sdx(P.x, C.x) * a.vface - h.x, (spark_at - P.y) - h.y).length()   # how far the hand is from the blow's spark (no spark sent: far, and the row says so)
				# the ticks after: the freeze, then the follow-through; how high the hand gets over his jaw
				var jaw: float = (C.y - P.y) + o._region_point("jaw").y
				for _k in range(22):
					SimCore.step(S, [SimIntent.new(), SimIntent.new()])
					RenderAnim.consume(S, S.out.fx)
					S.out.fx.clear()
					S.out.feed.clear()
					a = RenderAnim.solve(S, P)
					RenderAnim.solve(S, C)
					res.viol += AnimJoints.violations(a.q, a._rd.shape_key).size()
					res.peak = maxf(float(res.peak), a.socket(limb).y - jaw)
			break
	res.hash = str(SimHash.stateHash(S).gameplay)
	RenderAnim.brawl_aim = was[0]
	RenderAnim.ender_contact = was[1]
	RenderAnim.ender_heavy = was[2]
	DirData.templatesProfile = profile
	SimCore.dispose(S)
	return res


func _test_brawl_enders() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for slot in [0, 1]:
		# an arm launcher of each fighter is the rising strike: staged by key set, since which piece the sim draws is its own affair
		var forced: String = RenderAnim.force_keyset
		RenderAnim.force_keyset = "pu.su_blade_jaw" if slot == 0 else "ru.su_plate"
		var rise: Dictionary = _brawl_ender_probe(slot, "launcher", true, {})
		RenderAnim.force_keyset = forced
		if not bool(rise.drawn) or not bool(rise.rise):
			bad.append("%s: an arm launcher is not drawn as the rising strike (drawn %s)" % ["P" if slot == 0 else "R", str(rise.drawn)])
		elif float(rise.spark) > 16.0 or float(rise.peak) < 0.0:
			bad.append("%s: the rising hand is %.1f from the spark on the hit and gets at most %.1f over his jaw after" % ["P" if slot == 0 else "R", float(rise.spark), float(rise.peak)])
		seen.append("%s rise: %s, on the hit %.0f from the spark, then %.0f over his jaw" % ["P" if slot == 0 else "R", rise.limb, float(rise.spark), float(rise.peak)])
		for how in ["launcher", "full", "stick"]:
			var who: String = "%s %s" % ["P" if slot == 0 else "R", how]
			var on: Dictionary = _brawl_ender_probe(slot, how, true, {})
			var off: Dictionary = _brawl_ender_probe(slot, how, false, on)
			if not bool(on.gone):
				bad.append("%s: the staging no longer ends the brawl on its hit" % who)
				continue
			if String(on.hash) != String(off.hash):
				bad.append("%s: the sim differs with the fix on (%s against %s)" % [who, on.hash, off.hash])
			seen.append("%s: %s to his %s, %.0f from him (was %.0f)" % [who, on.limb, on.target, float(on.dist), float(off.dist)])
			if not bool(on.drawn):
				bad.append("%s: the contact was not drawn on the damage tick" % who)
			if how == "launcher" and bool(on.rise):
				# the rising strike goes up through him: the hand is over his chin's line and level with it or above
				if float(on.spark) > 16.0:
					bad.append("%s: on the hit the rising hand is %.1f from the spark" % [who, float(on.spark)])
				seen[-1] += " (rising, %.0f from the spark)" % float(on.spark)
			elif float(on.dist) >= 0.0 and float(on.dist) > 12.0 and float(on.dist) > 0.5 * float(off.dist):
				bad.append("%s: the %s is %.1f from the rival on the damage tick (%.1f without the fix)" % [who, on.limb, float(on.dist), float(off.dist)])
			if int(on.nan) > 0 or int(on.viol) > int(off.viol):
				bad.append("%s: nan %d, joints past a limit %d (without it %d)" % [who, int(on.nan), int(on.viol), int(off.viol)])
	_expect(bad.is_empty(), "a brawl's enders: the contact is drawn on the damage tick and the striking limb is on the rival, the sim unmoved: %s" % str(bad))
	print("brawl enders: %s" % " | ".join(seen))


func _test_brawl_charge() -> void:
	AnimData.load_every_wave()
	var aim_was: Array = [RenderAnim.brawl_aim, RenderAnim.ender_contact]
	RenderAnim.brawl_aim = false   # this row reads the pose as authored; the aim at the rival is _test_brawl_enders'
	RenderAnim.ender_contact = false
	var bad: Array = []
	var seen: Array = []
	for slot in [0, 1]:
		for dir in [3, 2]:
			var who: String = "%s %s" % ["P" if slot == 0 else "R", "toward" if dir == 3 else "down"]
			var on: Dictionary = _brawl_charge_probe(slot, dir, true)
			var off: Dictionary = _brawl_charge_probe(slot, dir, false)
			if String(on.hash) != String(off.hash):
				bad.append("%s: the sim differs with the fix on (%s against %s)" % [who, on.hash, off.hash])
			if int(on.hit) < 0 or String(on.ks) == "":
				bad.append("%s: no charged blow to read (hit %d, held key set '%s')" % [who, int(on.hit), on.ks])
				continue
			var ks: Dictionary = AnimData.keysets[String(on.ks)]
			# a blow is thrown with either hand (the strike's side): each read is against whichever of the pose and its mirror it is nearer
			var held_on: float = 1.0e9
			var held_off: float = 1.0e9
			var hit_on: float = 1.0e9
			var hit_off: float = 1.0e9
			var mirror_of: Array = [false, false]
			# the held pose: the piece's own chamber, or where the planted charge has its own sequence for this direction, that sequence's poses
			var fighter_key: String = "protagonist" if slot == 0 else "antihero"
			var seq: String = String(AnimData.agency.charge_plant.stick.get(DirStick.NAMES[dir], {}).get(fighter_key, ""))
			var chambers: Array = []
			if AnimData.entries.has(seq):
				for ph in AnimData.entries[seq].phases:
					chambers.append(String(ph.pose))
			else:
				chambers.append(String(ks.keys[0].pose))
			for m in [false, true]:
				for pose_name in chambers:
					var chamber: Array = _pose_pts(pose_name, m)
					if _hands_apart(on.hold, chamber) < held_on:
						held_on = _hands_apart(on.hold, chamber)
						mirror_of[0] = m
					held_off = minf(held_off, _hands_apart(off.hold, chamber))
				var contact: Array = _pose_pts(String(ks.keys[1].pose), m)
				if _hands_apart(on.at_hit, contact) < hit_on:
					hit_on = _hands_apart(on.at_hit, contact)
					mirror_of[1] = m
				hit_off = minf(hit_off, _hands_apart(off.at_hit, contact))
			if bool(on.gone) and mirror_of[0] != mirror_of[1]:
				bad.append("%s: the chamber is held on one side and the blow lands with the other" % who)
			seen.append("%s %s: held %.0f from its chamber (was %.0f), at the hit %.0f from its contact (was %.0f), exchange gone %s" % [who, on.ks, held_on, held_off, hit_on, hit_off, str(on.gone)])
			if int(on.nan) > 0 or int(on.viol) > int(off.viol):
				bad.append("%s: nan %d, joints past a limit %d (without it %d)" % [who, int(on.nan), int(on.viol), int(off.viol)])
			if held_on > 0.6 * held_off + 4.0:
				bad.append("%s: held, the hands are %.1f from the charged chamber (%.1f without the fix)" % [who, held_on, held_off])
			if bool(on.gone) and (hit_on > 10.0 or hit_on > 0.6 * hit_off + 4.0):
				bad.append("%s: on the damage tick the hands are %.1f from the contact (%.1f without the fix)" % [who, hit_on, hit_off])
	_expect(bad.is_empty(), "the brawl's charged stick: the charged chamber while held, the contact on the damage tick, and the sim unmoved: %s" % str(bad))
	print("brawl charge: %s" % " | ".join(seen))
	RenderAnim.brawl_aim = aim_was[0]
	RenderAnim.ender_contact = aim_was[1]


func _test_press_ack() -> void:
	_standing = true
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		for cell in ["x", "y", "b"]:
			var on: Dictionary = _ack_probe(cell, who, 20, 50, -1, false)
			var off: Dictionary = _ack_probe(cell, who, 20, 50, -1, true)
			var lean: float = 0.0
			var drop: float = 0.0
			for k in range(on.samples.size()):
				lean = maxf(lean, absf(float(on.samples[k][0]) - float(off.samples[k][0])))
				drop = maxf(drop, float(off.samples[k][1]) - float(on.samples[k][1]))
			var rest: float = 0.0
			for k in range(40, 50):
				rest = maxf(rest, absf(float(on.samples[k][0]) - float(off.samples[k][0])) + absf(float(on.samples[k][1]) - float(off.samples[k][1])))
			# nothing pops: the part the pose adds to the stand never changes by more than 0.6 of its whole size in one tick (the 6-tick ramps in and out, solved on twos: a pop is 0.7 or more)
			var step: float = 0.0
			var total: float = 0.0
			for k in range(1, on.samples.size()):
				var dk: float = (float(on.samples[k][0]) - float(off.samples[k][0])) - (float(on.samples[k - 1][0]) - float(off.samples[k - 1][0]))
				var dh: float = (float(on.samples[k][1]) - float(off.samples[k][1])) - (float(on.samples[k - 1][1]) - float(off.samples[k - 1][1]))
				step = maxf(step, Vector2(dk, dh).length())
				total = maxf(total, Vector2(float(on.samples[k][0]) - float(off.samples[k][0]), float(on.samples[k][1]) - float(off.samples[k][1])).length())
			if step > 0.6 * total:
				bad.append("%s %s: the anticipation changes the body by %.2f of its %.2f units in one tick (0.6 at most)" % [who, cell, step, total])
			var early: float = absf(float(on.samples[8][0]) - float(off.samples[8][0])) + absf(float(on.samples[8][1]) - float(off.samples[8][1]))
			seen.append("%s %s lean %.1f drop %.1f rest %.2f cleared %d" % [who.substr(0, 1), cell, lean, drop, rest, int(on.cleared_at)])
			if int(on.nan) > 0 or int(on.viol) > 0:
				bad.append("%s %s: nan %d viol %d" % [who, cell, int(on.nan), int(on.viol)])
			# it must show: a few units of lean or of sink by the end of the ramp; and be gone, to the idle stand, after the wait and the exit
			if early < 1.2:
				bad.append("%s %s: shows %.2f units 4 ticks in (1.2 wanted)" % [who, cell, early])
			if rest > 0.35 or int(on.cleared_at) < 0:
				bad.append("%s %s: not back to the stand after the wait (diff %.2f, cleared %d)" % [who, cell, rest, int(on.cleared_at)])
	# a blow taken ends it at once: let go over its 6 ticks from the hit, not at the end of the wait
	var hit: Dictionary = _ack_probe("x", "PROTAGONIST", 30, 50, 12, false)
	if int(hit.cleared_at) < 0 or int(hit.cleared_at) > 12 + 8:
		bad.append("a blow taken at tick 12 leaves it on until tick %d (20 at most)" % int(hit.cleared_at))
	# a wait under min_wait shows nothing
	var tiny: Dictionary = _ack_probe("y", "PROTAGONIST", 2, 20, -1, false)
	if int(tiny.cleared_at) != 5:
		bad.append("a 2-tick wait started an anticipation (cleared at %d: 5 means it never started)" % int(tiny.cleared_at))
	_expect(bad.is_empty(), "press-tick anticipation: every cell and fighter plays clean, shows and hands back: %s" % str(bad))
	print("press-tick anticipation: %s" % " | ".join(seen))
	_standing = false


## The beam struggle's dig-in (docs/animation/struggle-dig-in.md). With the meeting point past the middle the fighter it pushes back digs in (the pelvis sinks, the drawn body is dragged back) and trembles; the winner leans in a
## little; an even point and no point show nothing; and it all eases away when the struggle ends, with nothing popping. Nothing may be NaN or past a limit, and the sim's position is never moved.
func _struggle_probe(who: String, mid: float, ticks: int, end_at: int, off: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1180.0
	f0.y = _stage_y(S, f0.x)
	f1.y = _stage_y(S, f1.x)
	f0.state = "free"
	f1.state = "free"
	RenderAnim.struggle_dig = not off
	var res := {"nan": 0, "viol": 0, "moved": 0.0}
	var s0: Array = []
	var s1: Array = []
	for k in range(ticks):
		S.tick = 8500 + k
		S.T = 870.0 + float(k) / 60.0
		if k < end_at and mid != -9.0:
			var c := SimState.Clash.new()
			c.A = f0
			c.D = f1
			c.t0 = S.T
			c.dur = 3.0
			c.mid = mid
			S.game.clash = c
		else:
			S.game.clash = null
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		var a1: AnimFighter = RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a1.q[i].x):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size() + AnimJoints.violations(a1.q, a1._rd.shape_key).size()
		s0.append([a0.socket("pelvis").x, a0.socket("pelvis").y])
		s1.append([a1.socket("pelvis").x, a1.socket("pelvis").y])
		res.moved = maxf(float(res.moved), absf(f0.x - 1000.0) + absf(f1.x - 1180.0))
	S.game.clash = null
	RenderAnim.struggle_dig = true
	res["a"] = s0
	res["d"] = s1
	return res


## The firing hand in a struggle that ends in a blast (Combat; beamStruggle.burst): out for as long as the beam pours, however old it is, and the winner's through the blow's freeze and
## 12 ticks after. A stick still held from the struggle doesn't bring it down; a new press does, and so does a stick let go and moved again. The beam stays in the list through the freeze, a hair under its life,
## as the sim leaves it. `does`: held, press or again (from live tick 3), or blast: a press on the blast's own tick, which lies in his input through the freeze and isn't a new one. `aim`: the beam's angle.
func _hand_probe(who: String, off: bool, live: int, does: String, aim: float = 0.0) -> Dictionary:
	RenderAnim.beam_hand = not off
	DirBeam.burstForce = 1
	var S: SimState = main.host.S
	var af: AnimFighter = _beam_scene(S, who, aim, 9.0, 0.2)
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	var fresh: Vector3 = af.socket("hand_r")
	var b = S.beams[0]
	b.clashing = true
	b.t = 3.0
	var res := {"fired": 0.0, "won": [], "nan": 0}
	var step := func(frozen: bool, evs: Array) -> void:
		S.tick += 1
		if not frozen:
			S.T += 1.0 / 60.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 0.0 if frozen else 1.0 / 60.0
		te.frozen = frozen
		RenderAnim.consume(S, evs + [te])
		RenderAnim.solve(S, f0)
	var c := SimState.Clash.new()
	c.A = f0
	c.D = f1
	c.t0 = S.T
	c.dur = 4.0
	c.mid = 0.6
	S.game.clash = c
	for k in range(12):
		step.call(false, [])
	af = RenderAnim.solve(S, f0)
	res.fired = af.socket("hand_r").distance_to(fresh)
	S.game.clash = null
	b.life = 4.0
	b.t = 4.0 - 1.0e-14   # dur worth of ticks, summed: the beam outlives the struggle by the freeze
	var i := SimIntent.new()
	i.mx = 1.0       # the left stick still held from the struggle
	f0.input = i
	var e := SimState.FxEvent.new()
	e.type = "cue"
	e.kind = "beam_end"
	e.text = "time"
	e.source = "burst"
	e.actor = 0.0
	e.target = 1.0
	for k in range(4 + live):
		if does == "blast":
			i.light = k < 4
		if k == 4:
			S.beams.clear()
		if k >= 4 + 3 and does != "blast":
			i.light = does == "press" and k == 4 + 3
			i.mx = 0.0 if (does == "again" and k < 4 + 6) else 1.0
		step.call(k < 4, [e] if k == 0 else [])
		af = RenderAnim.solve(S, f0)
		res.won.append(not af._won.is_empty())
		for q in af.q:
			res.nan += int(is_nan(q.x))
		if k == 3:
			res["freeze"] = af.socket("hand_r").distance_to(fresh)
	f0.input = SimIntent.new()
	DirBeam.burstForce = -1
	RenderAnim.beam_hand = true
	return res


func _test_won_hand() -> void:
	var follow_was: bool = RenderAnim.won_follow
	var hand_was: bool = RenderAnim.beam_hand
	RenderAnim.beam_hand = true
	for follow in [true, false]:
		for runs in [0, 30]:   # the blast (the beam ends there), and through (it runs on)
			RenderAnim.won_follow = follow
			_sm(7, {"p1": false, "p2": false})
			var S: SimState = main.host.S
			var f = S.fighters[0]
			var af: AnimFighter = RenderAnim.fighter(S, f)
			af._fired = {"pose": af._cast_id("fire"), "alpha": 0.0, "mixed": []}
			af.on_beam_won(S)
			f.state = "free"
			f.rush = null
			S.dirS.ex = null
			f.input = null
			var t0: float = S.T
			var down: int = -1
			var gone: int = -1
			for n in range(80):
				S.T = t0 + n * SimConst.DT
				if n < runs:
					af._won_beam(S)
				af._won_layer(S, f)
				if down < 0 and (af._won.is_empty() or float(af.debug.get("won_w", 1.0)) < 0.999):
					down = n
				if gone < 0 and (af._won.is_empty() or float(af.debug.get("won_w", 1.0)) < 0.01):
					gone = n
			var good: bool = down >= runs and down <= runs + 4 and gone >= 0 and gone <= runs + 8
			if follow:
				_expect(good, "a won struggle, beam running %d ticks on: the hand starts down at tick %d (within 4 of its end)" % [runs, down])
			else:
				_expect(not good, "control, the fixed count: beam running %d ticks on, the hand starts down at tick %d (outside)" % [runs, down])
	var idle: AnimFighter = RenderAnim.fighter(main.host.S, main.host.S.fighters[0])
	idle._won = {}
	idle._won_beam(main.host.S)
	_expect(idle._won.is_empty(), "a beam still running after the hand is down is let be")
	RenderAnim.won_follow = follow_was
	RenderAnim.beam_hand = hand_was


func _test_beam_hand() -> void:
	_test_won_hand()
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		var held: Dictionary = _hand_probe(who, false, 26, "held")
		var fw: bool = RenderAnim.won_follow
		RenderAnim.won_follow = false
		var old: Dictionary = _hand_probe(who, false, 26, "held")
		RenderAnim.won_follow = fw
		var off: Dictionary = _hand_probe(who, true, 26, "held")
		var press: Dictionary = _hand_probe(who, false, 26, "press")
		var again: Dictionary = _hand_probe(who, false, 26, "again")
		var blast: Dictionary = _hand_probe(who, false, 26, "blast")
		var tilt: Array = []
		for aim in [0.785, -0.785]:
			var r: Dictionary = _hand_probe(who, false, 26, "held", float(aim))
			tilt.append(float(r.freeze))
			if float(r.freeze) > 8.0:
				bad.append("%s: aimed at %.0f degrees the hand moves %.1f units as the blast lands" % [who, rad_to_deg(float(aim)), r.freeze])
		seen.append("%s: aimed up and down, %.1f and %.1f units in the freeze; a press on the blast's tick, up %d ticks" % [who, tilt[0], tilt[1], (blast.won as Array).count(true)])
		var up := func(r: Dictionary) -> int: return (r.won as Array).count(true)
		seen.append("%s: the hand %.1f units from where it fired at 3 s (without: %.1f), %.1f in the freeze (%.1f); up %d ticks held, %d pressed, %d let go and moved, %d without" % [who, held.fired, off.fired, held.freeze, off.freeze, up.call(held), up.call(press), up.call(again), up.call(off)])
		if float(held.fired) > 6.0 or float(off.fired) < 12.0 or float(held.freeze) > 8.0 or float(off.freeze) < 12.0:
			bad.append("%s: the hand isn't held out" % who)
		if absi(int(up.call(held)) - 12) > 1 or absi(int(up.call(old)) - 24) > 1 or int(up.call(press)) != 7 or int(up.call(blast)) != int(up.call(held)) or int(up.call(again)) != 10 or int(up.call(off)) != 0 or int(held.nan) + int(press.nan) + int(again.nan) > 0:
			bad.append("%s: up for %d held, %d pressed, %d moved again, %d pressed on the blast's tick and %d with it off" % [who, up.call(held), up.call(press), up.call(again), up.call(blast), up.call(off)])
	_expect(bad.is_empty(), "beam hand: out while the beam pours, the winner's through the freeze and 8 ticks after (control, the fixed count: 12 after); a new press or a stick moved again ends it, a stick still held doesn't: %s (%s)" % [str(bad), " | ".join(seen)])
	print("beam hand: %s" % " | ".join(seen))


func _test_struggle() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		var on: Dictionary = _struggle_probe(who, 0.9, 80, 999, false)   # D is being pushed back
		var off: Dictionary = _struggle_probe(who, 0.9, 80, 999, true)
		var d_drop: float = float(off.d[79][1]) - float(on.d[79][1])
		var d_back: float = float(off.d[79][0]) - float(on.d[79][0])
		var a_lean: float = float(on.a[79][0]) - float(off.a[79][0])
		var a_drop: float = absf(float(off.a[79][1]) - float(on.a[79][1]))
		seen.append("%s loser drop %.1f back %.1f, winner lean %.1f drop %.1f" % [who.substr(0, 1), d_drop, d_back, a_lean, a_drop])
		if int(on.nan) > 0 or int(on.viol) > 0 or float(on.moved) > 0.001:
			bad.append("%s: nan %d viol %d moved %.3f" % [who, int(on.nan), int(on.viol), float(on.moved)])
		if d_drop < 3.0 or d_back < 5.0:
			bad.append("%s: the loser digs in by %.1f down and %.1f back (3 and 5 wanted)" % [who, d_drop, d_back])
		if a_lean < 1.0 or a_lean > 4.0 or a_drop > 1.0:
			bad.append("%s: the winner leans %.1f and sinks %.1f (1 to 4 forward, no sink)" % [who, a_lean, a_drop])
		# the mirror: A losing
		var mir: Dictionary = _struggle_probe(who, 0.1, 80, 999, false)
		if float(off.a[79][1]) - float(mir.a[79][1]) < 3.0:
			bad.append("%s: with the point at 0.1 the first fighter does not dig in (%.1f)" % [who, float(off.a[79][1]) - float(mir.a[79][1])])
		# even and none: nothing
		var even: Dictionary = _struggle_probe(who, 0.5, 60, 999, false)
		var none: Dictionary = _struggle_probe(who, -1.0, 60, 999, false)
		var base: Dictionary = _struggle_probe(who, -9.0, 120, 999, false)
		for k in [30, 59]:
			for o in [even, none]:
				if absf(float(o.d[k][0]) - float(base.d[k][0])) > 0.3 or absf(float(o.d[k][1]) - float(base.d[k][1])) > 0.3:
					bad.append("%s: an even point or none changes the body at tick %d" % [who, k])
		# it ends: eased back, in small steps
		var endr: Dictionary = _struggle_probe(who, 0.9, 120, 50, false)
		var rest: float = absf(float(endr.d[119][0]) - float(base.d[119][0])) + absf(float(endr.d[119][1]) - float(base.d[119][1]))
		var step: float = 0.0
		for k in range(1, 120):
			step = maxf(step, Vector2(float(endr.d[k][0]) - float(endr.d[k - 1][0]), float(endr.d[k][1]) - float(endr.d[k - 1][1])).length())
		if rest > 0.6 or step > 3.0:
			bad.append("%s: after the struggle the body is %.2f off the stand and moves %.2f in a tick (0.6 and 3 at most)" % [who, rest, step])
	_expect(bad.is_empty(), "the beam struggle's dig-in: the pushed fighter digs in and is dragged back, the winner leans, it eases away: %s" % str(bad))
	print("struggle dig-in: %s" % " | ".join(seen))


## The grip fed from the sim as five stages (docs/animation/grip-stages.md). A catch's tell shows the catcher's reach and the caught nothing; the clinch is the tie-up, and the grade (-2 to 2) mixes the bodies in a step at a time:
## the leader at two ahead sets his hips (lower than at one ahead), the one at two behind caves (up on the heels); a pummel swims a hand in and out; the end lets the hold go. Nothing may pop (the largest move of a pelvis
## in a tick), no NaN, no joint past a limit, the hands stay within the grip budget on their regions, and the sim's position is never moved.
func _grip_feed_run(who: String) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1034.0
	f0.y = _stage_y(S, f0.x)
	f1.y = _stage_y(S, f1.x)
	f0.state = "locked"
	f1.state = "locked"
	var res := {"nan": 0, "viol": 0, "gap": 0.0, "caught_shows": 0, "moved": 0.0}
	var p0: Array = []
	var p1: Array = []
	var a0: AnimFighter = null
	var a1: AnimFighter = null
	for k in range(130):
		S.tick = 9500 + k
		S.T = 900.0 + float(k) / 60.0
		var g0: Dictionary = {}
		var g1: Dictionary = {}
		if k >= 4 and k < 14:
			g0 = {"mode": "tell", "role": "catcher", "grip": 0, "pulse": 0, "t0": 9504}
			g1 = {"mode": "tell", "role": "caught", "grip": 0, "pulse": 0, "t0": 9504}
		elif k >= 14 and k < 104:
			var gr: int = 0 if k < 40 else (1 if k < 62 else 2)
			g0 = {"mode": "clinch", "role": "catcher", "grip": gr, "pulse": 0, "t0": 9514}
			g1 = {"mode": "clinch", "role": "caught", "grip": -gr, "pulse": 0, "t0": 9514}
		a0 = RenderAnim.fighter(S, f0)
		a1 = RenderAnim.fighter(S, f1)
		a0._feed_from(S, f0, g0, S.T)
		a1._feed_from(S, f1, g1, S.T)
		if k == 78:
			a0.on_grip_pummel("step", S.T)
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		a0 = RenderAnim.solve(S, f0)
		a1 = RenderAnim.solve(S, f1)
		if k >= 4 and k < 14 and not a1._gr.is_empty():
			res.caught_shows += 1
		for af in [a0, a1]:
			for i in range(AnimRig.N):
				if is_nan(af.q[i].x) or is_nan(af.q[i].w):
					res.nan += 1
			res.viol += AnimJoints.violations(af.q, af._rd.shape_key).size()
		if k >= 30 and k < 100:
			res.gap = maxf(float(res.gap), maxf(float(a0.debug.get("grip_gap_max", 0.0)), float(a1.debug.get("grip_gap_max", 0.0))))
		p0.append([a0.socket("pelvis").x, a0.socket("pelvis").y])
		p1.append([a1.socket("pelvis").x, a1.socket("pelvis").y])
		res.moved = maxf(float(res.moved), absf(f0.x - 1000.0) + absf(f1.x - 1034.0))
	res["p0"] = p0
	res["p1"] = p1
	return res


func _test_grip_feed_run() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		var r: Dictionary = _grip_feed_run(who)
		if int(r.nan) > 0 or int(r.viol) > 0 or float(r.moved) > 0.001:
			bad.append("%s: nan %d viol %d moved %.3f" % [who, int(r.nan), int(r.viol), float(r.moved)])
		if int(r.caught_shows) > 0:
			bad.append("%s: the caught shows a hold in the catch's tell (%d frames)" % [who, int(r.caught_shows)])
		# the five stages: the leader's hips go down a step at a time, the one behind's come up; the top step is lower than the one before it
		var y_even: float = float(r.p0[38][1])
		var y_one: float = float(r.p0[60][1])
		var y_two: float = float(r.p0[98][1])
		var b_even: float = float(r.p1[38][1])
		var b_two: float = float(r.p1[98][1])
		seen.append("%s leader hips even %.1f one ahead %.1f set %.1f; behind caves %.1f to %.1f; grip gap %.2f" % [who.substr(0, 1), y_even, y_one, y_two, b_even, b_two, float(r.gap)])
		if not (y_one < y_even - 0.8 and y_two < y_one - 1.5):
			bad.append("%s: the leader's hips do not go down a stage at a time (%.1f, %.1f, %.1f)" % [who, y_even, y_one, y_two])
		if b_two < b_even + 1.0:
			bad.append("%s: the one two behind does not cave up (%.1f to %.1f)" % [who, b_even, b_two])
		if float(r.gap) > 4.0:
			bad.append("%s: the hands end %.2f short of their regions (4 allowed, 3 the budget)" % [who, float(r.gap)])
		# nothing pops: a pelvis never moves more than 2.5 units in a tick, through the reach into the tie-up, the steps, the pummel and the end
		var step: float = 0.0
		for k in range(1, 130):
			step = maxf(step, Vector2(float(r.p0[k][0]) - float(r.p0[k - 1][0]), float(r.p0[k][1]) - float(r.p0[k - 1][1])).length())
			step = maxf(step, Vector2(float(r.p1[k][0]) - float(r.p1[k - 1][0]), float(r.p1[k][1]) - float(r.p1[k - 1][1])).length())
		if step > 2.5:
			bad.append("%s: a pelvis moves %.2f units in a tick (2.5 at most)" % [who, step])
		# the end lets go: back to the standing body
		var rest: float = absf(float(r.p0[129][1]) - float(r.p0[0][1])) + absf(float(r.p0[129][0]) - float(r.p0[0][0]))
		if rest > 1.0:
			bad.append("%s: the leader is %.2f off his stand after the hold ends" % [who, rest])
	_expect(bad.is_empty(), "the grip as five stages: the reach, the tie-up by grade, the pummel, the set and the cave, the end: %s" % str(bad))
	print("grip stages: %s" % " | ".join(seen))


## The moving pair's hold (kind tow, data/anim/clinch.json tow; off in main, on here for its own run). Carried by hand and read where the view draws the two: the
## holder's hands on their regions and the space between the bodies, level and tipped 45 up and down, both ways; a held body placed one tick late (the case a hand
## reading alone would pass, the arms following it); and the switch off.
func _tow_probe(v: float, ang: float, side: float, lag: int, on: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	AnimData.clinch["tow"]["enabled"] = on
	var dir := Vector2(cos(deg_to_rad(ang)) * side, sin(deg_to_rad(ang)))
	var from := Vector2(1000.0, _stage_y(S, 1000.0) + 1200.0)
	var out := {"hands": {}, "space": 0.0, "tilt": 0.0, "u": 0.0, "nan": 0}
	for k in range(60):
		S.tick = 9700 + k
		S.T = 920.0 + float(k) / 60.0
		S.dirS.ex = null
		var p0: Vector2 = from + dir * v * float(k) / 60.0
		var p1: Vector2 = p0 + Vector2(34.0 * side, 0.0) - dir * v * float(lag) / 60.0
		for e in [[f0, p0, int(side)], [f1, p1, -int(side)]]:
			var f = e[0]
			f.x = SimWrap.wrap(e[1].x)
			f.y = e[1].y
			f.vx = dir.x * v
			f.vy = dir.y * v
			f.rot = 0.0
			f.state = "locked"
			f.stance = 0
			f.face = e[2]
		if k == 4:
			RenderAnim.fighter(S, f0).on_hold({"partner": 1, "kind": "tow", "role": "holder", "grade": 0.0, "side": "l", "grips": {}}, S.T)
			RenderAnim.fighter(S, f1).on_hold({"partner": 0, "kind": "tow", "role": "held", "grade": 0.0, "side": "l", "grips": {}}, S.T)
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		RenderAnim.face_for(S, f0)
		RenderAnim.face_for(S, f1)
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		var a1: AnimFighter = RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if not a0.q[i].is_finite() or not a1.q[i].is_finite():
				out.nan += 1
		if k < 40:
			continue
		for h in AnimData.clinch.tow.grips:
			var d: float = (a0._meet_screen(f0, a0.vface, a0.socket(h), f0) - a0._meet_screen(f1, a1.vface, a1._region_point(String(AnimData.clinch.tow.grips[h])), f0)).length()
			out.hands[h] = maxf(float(out.hands.get(h, 0.0)), d)
		var b0: Vector2 = a0._meet_screen(f0, a0.vface, a0.root_off + AnimRig.rest_local[1] + a0.hips, f0)
		var b1: Vector2 = a0._meet_screen(f1, a1.vface, a1.root_off + AnimRig.rest_local[1] + a1.hips, f0)
		out.space = (b1 - b0).length()
		out.tilt = rad_to_deg(a0._tow_tilt)
		out.u = a0._tow_u
	return out


func _test_tow() -> void:
	var pin := _pin_grapple_off()
	_test_tow_run()
	_pin_grapple_restore(pin)


func _test_tow_run() -> void:
	if not AnimData.clinch.has("tow"):
		_expect(false, "the moving pair: data/anim/clinch.json has no tow block")
		return
	var was: bool = bool(AnimData.clinch.tow.get("enabled", false))
	var bad: Array = []
	var still: Dictionary = _tow_probe(0.0, 0.0, 1.0, 0, true)
	var level: Dictionary = _tow_probe(1750.0, 0.0, 1.0, 0, true)
	if int(still.nan) > 0 or float(still.u) > 0.001 or absf(float(still.tilt)) > 0.001:
		bad.append("standing: nan %d drive %.2f tilt %.1f" % [still.nan, still.u, still.tilt])
	if float(level.u) < 0.999 or absf(float(level.tilt)) > 0.1:
		bad.append("level flight: drive %.2f (1 wanted), tilt %.1f (0 wanted)" % [level.u, level.tilt])
	for h in level.hands:
		if float(level.hands[h]) > 9.0 or float(still.hands[h]) > 9.0:
			bad.append("%s ends %.1f from its region flying, %.1f standing (9 at most)" % [h, level.hands[h], still.hands[h]])
	for c in [[45.0, 1.0], [-45.0, 1.0], [45.0, -1.0], [-45.0, -1.0]]:
		var r: Dictionary = _tow_probe(1750.0, c[0], c[1], 0, true)
		var want: float = minf(float(AnimData.clinch.tow.tilt_max_deg), absf(c[0])) * signf(c[0]) * c[1]
		if int(r.nan) > 0 or absf(float(r.tilt) - want) > 0.5:
			bad.append("at %d flying %s: nan %d, the lean %.1f (%.1f wanted)" % [int(c[0]), "right" if c[1] > 0.0 else "left", r.nan, r.tilt, want])
		# one lean for the two: tipped, nothing moves against anything else
		for h in r.hands:
			if absf(float(r.hands[h]) - float(level.hands[h])) > 1.0:
				bad.append("at %d flying %s: %s is %.1f from its region (level %.1f)" % [int(c[0]), "right" if c[1] > 0.0 else "left", h, r.hands[h], level.hands[h]])
		if absf(float(r.space) - float(level.space)) > 1.5:
			bad.append("at %d flying %s: the bodies %.1f apart (level %.1f)" % [int(c[0]), "right" if c[1] > 0.0 else "left", r.space, level.space])
	# the spacing reading is the one that sees a late body
	var late: Dictionary = _tow_probe(1000.0, 0.0, 1.0, 1, true)
	if absf(float(late.space) - float(level.space)) < 6.0:
		bad.append("a held body placed one tick late reads %.1f apart against %.1f: the spacing row would not see it" % [late.space, level.space])
	var off: Dictionary = _tow_probe(1750.0, 45.0, 1.0, 0, false)
	if float(off.u) > 0.0 or absf(float(off.tilt)) > 0.0:
		bad.append("switched off, a tow read still drives (%.2f) or leans (%.1f)" % [off.u, off.tilt])
	AnimData.clinch["tow"]["enabled"] = was
	_expect(bad.is_empty(), "the moving pair: hands on and bodies spaced, level and tipped 45, a late body seen, nothing when off: %s" % str(bad))
	print("tow: hands flying %s standing %s, bodies %.1f apart, one tick late %.1f" % [str(level.hands), str(still.hands), level.space, late.space])


## The grapple's end as a throw (docs/animation/grip-stages.md; data/anim/throws.json). The grapple_end cue (throw_across, thrown_up, thrown_down, reversal) plays the thrower's own sequence (both fighters, all four sends and the
## send past him) from the tick the sim sends the other body, and the hold lets go without the hands chasing him. Nothing may be NaN or past a limit, the sequence plays and ends, and nothing pops.
func _throw_probe(who: String, text: String, past: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1034.0
	f0.y = _stage_y(S, f0.x)
	f1.y = _stage_y(S, f1.x)
	f0.state = "locked"
	f1.state = "locked"
	var res := {"nan": 0, "viol": 0, "played": 0, "seq": "", "chased": 0, "step": 0.0, "rest": 0.0}
	var prev := Vector2.ZERO
	var base := Vector2.ZERO
	for k in range(70):
		S.tick = 9800 + k
		S.T = 910.0 + float(k) / 60.0
		var af0: AnimFighter = RenderAnim.fighter(S, f0)
		var af1: AnimFighter = RenderAnim.fighter(S, f1)
		var g0: Dictionary = {}
		var g1: Dictionary = {}
		if k >= 4 and k < 30:
			g0 = {"mode": "clinch", "role": "catcher", "grip": 2, "pulse": 0, "t0": 9804}
			g1 = {"mode": "clinch", "role": "caught", "grip": -2, "pulse": 0, "t0": 9804}
		af0._feed_from(S, f0, g0, S.T)
		af1._feed_from(S, f1, g1, S.T)
		if k == 30:
			af0.on_grip_throw(text, past, S.T)
			res.seq = String(af0._seq.get("id", ""))
			f1.x = 1034.0 + 200.0   # the other body has gone
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		af0 = RenderAnim.solve(S, f0)
		af1 = RenderAnim.solve(S, f1)
		for af in [af0, af1]:
			for i in range(AnimRig.N):
				if is_nan(af.q[i].x) or is_nan(af.q[i].w):
					res.nan += 1
			res.viol += AnimJoints.violations(af.q, af._rd.shape_key).size()
		var pel := Vector2(af0.socket("pelvis").x, af0.socket("pelvis").y)
		if k == 0:
			base = pel
		if k > 0:
			res.step = maxf(float(res.step), (pel - prev).length())
		prev = pel
		if k >= 30 and k < 46 and not af0._seq.is_empty():
			res.played += 1
		if k > 31 and int(af0.debug.get("grips", 0)) > 0 and k < 60:
			pass
	res.rest = (prev - base).length()
	var a0b: AnimFighter = RenderAnim.fighter(S, f0)
	res["grips_after"] = int(a0b.debug.get("grips", 0))
	return res


func _test_grip_throw_run() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		for tx in [["throw_across", false], ["throw_across", true], ["thrown_up", false], ["thrown_down", false], ["reversal", false]]:
			var r: Dictionary = _throw_probe(who, String(tx[0]), bool(tx[1]))
			seen.append("%s %s%s -> %s" % [who.substr(0, 1), String(tx[0]), " past" if bool(tx[1]) else "", String(r.seq).replace("zq.", "")])
			if String(r.seq) == "":
				bad.append("%s %s: no throw sequence started" % [who, String(tx[0])])
			if int(r.nan) > 0 or int(r.viol) > 0:
				bad.append("%s %s: nan %d viol %d" % [who, String(tx[0]), int(r.nan), int(r.viol)])
			if float(r.step) > 8.0:
				bad.append("%s %s: a pelvis moves %.2f units in a tick (8 at most: a throw is a quick blow, and the snappy profile solves on twos)" % [who, String(tx[0]), float(r.step)])
			if float(r.rest) > 2.0:
				bad.append("%s %s: the thrower is %.2f off his stand after the throw" % [who, String(tx[0]), float(r.rest)])
	# nothing for a parting: the push-off, the time and a lapse are not throws
	var none: Dictionary = _throw_probe("PROTAGONIST", "push_off", false)
	if String(none.seq) != "":
		bad.append("a push-off started a throw sequence (%s)" % String(none.seq))
	_expect(bad.is_empty(), "the grapple's end as a throw: every send plays the thrower's own sequence clean and hands back: %s" % str(bad))
	print("grip throws: %s" % " | ".join(seen))


## The per-tick work (docs/animation/tick-cost.md): the ragdoll step and the cloth and follow-through springs worked out once a tick give the same bodies, bit for bit, as the versions before (`--no-tick-fast`). One seeded match (seed 1), each fighter launched by hand in it (the sim's own `doLaunch`, so the flail is in the comparison whatever the seeded fight does), drawn both ways, a hash of every bone rotation, the hips, the ragdoll's angles and speeds and the springs after every frame.
const TICK_SENDS: Array = [300, 700]   # the tick each fighter is launched at (0 first): a seeded fight alone launched nobody once the game moved (2026-11-28)


func _tick_hash(fast: bool, ticks: int) -> Array:
	RenderAnim.tick_fast = fast
	_sm(1, {"p1": true, "p2": true})
	var h: int = 7
	var launched: int = 0
	var sent: int = 0
	while main.host.ticks < ticks:
		if sent < TICK_SENDS.size() and main.host.ticks >= int(TICK_SENDS[sent]):
			var s: SimState = main.host.S
			s.dirS.ex = null
			SimDir.doLaunch(s, s.fighters[1 - sent], s.fighters[sent], {"name": "KNOCK BACK", "ux": 0.6, "uy": 0.8}, 1400.0)
			sent += 1
		main.frame(1.0 / 60.0)
		var S: SimState = main.host.S
		for f in S.fighters:
			var af: AnimFighter = RenderAnim.fighter(S, f)
			for qq in af.q:
				h = (h * 1000003 + hash(qq)) & 0x7fffffffffff
			for v in [af.hips, af.root_off]:
				h = (h * 1000003 + hash(v)) & 0x7fffffffffff
			for arr in [af._rd.th, af._rd.om, af._fw_x, af._fw_v, af._sx, af._sv]:
				for v in arr:
					h = (h * 1000003 + hash(v)) & 0x7fffffffffff
			if String(f.state) == "launched":
				launched += 1
	RenderAnim.tick_fast = true
	return [h, launched]


## Standing on the water (docs/animation/water-stance.md). With World's floor on a fighter in deep water stands on the sheet, far above the bed, and the render's "how high off the ground" reads used the bed: at 120 deep he read as
## flying, dropped his guard stance and took the airborne idle. They read the floor now. The pair is set down on the ring's own water at several depths with the floor on: at every depth neither is held in the air (the
## airborne idle weight is 0, the ground read says grounded), the same as on dry ground; with the floor off, the same pair on the bed reads the same.
func _water_stance_probe(S: SimState, col: int, floor_on: bool) -> Dictionary:
	WorldFill.setFloor(floor_on)
	var res := {"air": 0.0, "grounded": 0, "h": 0.0}
	for i in range(2):
		var f = S.fighters[i]
		f.x = SimWrap.wrap((float(col) + 0.5) * SimConst.COL + 60.0 * float(i))
		f.y = WorldWater.floorAt(S, f.x)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.rush = null
	S.dirS.ex = null
	for k in range(60):
		main.frame(1.0 / 60.0)
		for i in range(2):
			var f = S.fighters[i]
			f.y = WorldWater.floorAt(S, f.x)
			f.vy = 0.0
	for i in range(2):
		var af: AnimFighter = RenderAnim.fighter(S, S.fighters[i])
		res.air = maxf(res.air, af._air_w)
		res.grounded += 1 if af._gl_grounded else 0
		res.h = maxf(res.h, S.fighters[i].y - WorldWater.floorAt(S, S.fighters[i].x))
	return res


func _test_water_stance_run() -> void:
	RenderAnim._fighters.clear()
	_sm(7, {"p1": false, "p2": false})
	for i in range(6):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var bad: Array = []
	var seen: Array = []
	for want in [20.0, 60.0, 120.0, 600.0]:
		var best: int = -1
		for i in range(SimConst.NC):
			if S.water[i] >= WorldWater.MIN_DEPTH and (best < 0 or absf(S.water[i] - want) < absf(S.water[best] - want)):
				best = i
		if best < 0:
			continue
		var d: float = S.water[best]
		if seen.has(snappedf(d, 1.0)):
			continue
		seen.append(snappedf(d, 1.0))
		for on in [true, false]:
			RenderAnim._fighters.clear()
			var r: Dictionary = _water_stance_probe(S, best, on)
			if r.air > 0.0 or r.grounded != 2 or r.h > 8.0:
				bad.append("depth %.0f floor %s: airborne weight %.2f, grounded %d of 2, %.0f off the floor" % [d, str(on), r.air, r.grounded, r.h])
	WorldFill.setFloor(false)
	_expect(bad.is_empty() and seen.size() >= 1, "standing on the water: the pair at %s deep holds the ground stance with the floor on and off: %s" % [str(seen), str(bad)])
	print("water stance: depths %s, no fighter read as airborne on the floor" % str(seen))


## The stance on water on the globe ground (docs/animation/water-tile-check.md). `_test_water_stance` picks its water out of S.water, which is all zero on a planet slice, so it runs on the strip ground; this is its globe-ground twin: the
## match is the planet slice the globe ground starts (`RenderTileGround.on`), the pair is put at a deep sea place, a place where the sim waits at a lake's level, and a place below sea level the sim calls dry (a wade), with the water floor
## on, and the body must read as standing (no airborne weight, both grounded, within 8 units of the floor) at each. Where the feet are against the DRAWN water is `tools/water_tile_check.gd`'s (it needs the tile field).
## The row stands on the planet's old opening: the default fight now opens on a forest shore (planet.json touchClear), where the ring has no lake to stand a pair on. So the opening is pinned for this row (touchClear 0 in memory and
## the memoised planets forgotten, as World's WorldPin.oldOpening does) and put back after it; the stance does not depend on where the fight opens, only on there being water of each kind to stand on.
func _test_water_stance_globe() -> void:
	var was_tiles: bool = RenderTileGround.on
	var was_floor: bool = WorldFill.floorOn()
	var was_touch = WorldPlanet.cfg().get("touchClear", 0.0)
	WorldPlanet.cfg()["touchClear"] = 0.0
	WorldPlanet.forget()
	RenderTileGround.on = true
	RenderAnim._fighters.clear()
	_sm(7, {"p1": false, "p2": false})
	for i in range(6):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var bad: Array = []
	var seen: Array = []
	if S.frame == null:
		bad.append("the match is not a planet slice (S.frame is null)")
	var want := {"deep sea": [], "lake": [], "wade": []}
	for c in range(SimConst.NC):
		var x: float = (float(c) + 0.5) * SimConst.COL
		var g: float = WorldTerrain.groundY(S, x)
		var sea: bool = WorldTerrain.seaAt(S, x)
		WorldFill.setFloor(true)
		var fl: float = WorldWater.floorAt(S, x)
		var wide := true
		for d in [-96.0, 96.0, 192.0]:   # the pair stands 60 apart: the neighbours must be the same kind
			if WorldTerrain.seaAt(S, x + float(d)) != sea:
				wide = false
		if not wide:
			continue
		if sea and g < -100.0 and absf(fl) < 0.01 and (want["deep sea"] as Array).is_empty():
			(want["deep sea"] as Array).append(c)
		elif sea and absf(fl) > 0.01 and (want["lake"] as Array).is_empty():
			(want["lake"] as Array).append(c)
		elif not sea and g < WorldWater.SHORE_WET and (want["wade"] as Array).is_empty():
			(want["wade"] as Array).append(c)
	for kind in want:
		var cols: Array = want[kind]
		if cols.is_empty():
			bad.append("no %s place on this planet's ring to stand a pair on" % kind)
			continue
		RenderAnim._fighters.clear()
		var r: Dictionary = _water_stance_probe(S, int(cols[0]), true)
		seen.append("%s col %d: airborne %.2f, grounded %d, %.1f off the floor" % [kind, int(cols[0]), r.air, r.grounded, r.h])
		if r.air > 0.0 or r.grounded != 2 or r.h > 8.0:
			bad.append("%s (column %d): airborne weight %.2f, grounded %d of 2, %.0f off the floor" % [kind, int(cols[0]), r.air, r.grounded, r.h])
	WorldFill.setFloor(was_floor)
	RenderTileGround.on = was_tiles
	WorldPlanet.cfg()["touchClear"] = was_touch
	WorldPlanet.forget()
	_expect(bad.is_empty(), "standing on the water, globe ground: the pair holds the ground stance at a deep sea, a lake and a wade with the floor on: %s" % str(bad))
	print("water stance, globe ground: %s" % " | ".join(seen))


func _test_tick_fast() -> void:
	var fast: Array = _tick_hash(true, 1200)
	var before: Array = _tick_hash(false, 1200)
	_expect(int(fast[0]) == int(before[0]), "per-tick work: the poses with the work worked out once a tick are the poses before it, bit for bit (hash %d against %d)" % [int(fast[0]), int(before[0])])
	_expect(int(fast[1]) >= 40, "per-tick work: the match used to compare them holds launched fighters (%d launched samples, 40 wanted), so the ragdoll's flail is in the comparison" % int(fast[1]))
	print("per-tick work: seed 1, 1200 ticks, hash %d both ways, %d launched samples" % [int(fast[0]), int(fast[1])])


## The incremental bake's queue (docs/animation/incremental-bake.md). A queued pose exists before it is baked, is baked in order a slice at a time or at once when asked for, and is exactly the pose the eager bake makes of the same sketch;
## the pick-list work queued for a fighter is done when something asks for it. (The whole-game comparison is tools/bake_check.gd: the same hash eager and lazy.)
func _test_incremental_bake() -> void:
	AnimData.load_all()
	var bad: Array = []
	var src: String = "stance.aggressive"
	var sk: Dictionary = AnimData.raw[src]
	var want: AnimPose = AnimPose.bake("zz.bake.want", sk)
	AnimData._queue("zz.bake.a", sk)
	AnimData._queue("zz.bake.b", sk)
	AnimData._queue("zz.bake.c", sk)
	if AnimData.poses.has("zz.bake.a") or not AnimData.pose_exists("zz.bake.a") or AnimData.bake_idle():
		bad.append("a queued pose must exist and not be baked yet")
	# one slice bakes at least one, in order
	AnimData.bake_pending(0)
	if not AnimData.poses.has("zz.bake.a") or AnimData.poses.has("zz.bake.c"):
		bad.append("a slice of 0 microseconds bakes exactly the first queued pose")
	# asked for out of order: baked on the spot
	var pc: AnimPose = AnimData.pose("zz.bake.c")
	if pc == null or not AnimData.poses.has("zz.bake.c") or AnimData.poses.has("zz.bake.b"):
		bad.append("asking for the last queued pose bakes that one only")
	AnimData.bake_all()
	if not AnimData.bake_idle() or not AnimData.poses.has("zz.bake.b"):
		bad.append("bake_all leaves the queue empty and every pose baked")
	var same: bool = true
	for nm in ["zz.bake.a", "zz.bake.b", "zz.bake.c"]:
		var p: AnimPose = AnimData.poses[nm]
		for i in range(AnimRig.N):
			if not p.q[i].is_equal_approx(want.q[i]):
				same = false
		if not p.hips.is_equal_approx(want.hips):
			same = false
	if not same:
		bad.append("a queued pose is not the pose the eager bake makes of the same sketch")
	for nm in ["zz.bake.a", "zz.bake.b", "zz.bake.c"]:
		AnimData.poses.erase(nm)
	# the fighter's queued waves and lists: done on demand
	if AnimData.lazy:
		bad.append("the tools bake eagerly (lazy is off under -s)")
	var was: bool = AnimData.lazy
	AnimData.lazy = true
	var key: String = AnimData.ensure_fighter("REFERENCE")
	var queued: int = AnimData._work.size()
	var ready: bool = AnimData.pair_ready(key) if key != "" else true
	AnimData.lazy = was
	AnimData.bake_all()
	if key != "" and (not ready or not AnimData.pair_lists.has(key) or not AnimData._work.is_empty()):
		bad.append("a fighter's queued work is run when his pick lists are asked for")
	_expect(bad.is_empty(), "incremental bake: a queued pose exists, bakes in order or on demand, is the eager pose, and a fighter's queued waves run when asked for: %s" % str(bad))
	print("incremental bake: the queue holds, orders and drains; the eager and lazy poses are identical; %d pieces queued for one fighter" % queued)


## The bake's order and pace (docs/animation/bake-pace.md; data/anim/bake_order.json). The queue bakes the poses a fight asks for first, in the order its first seconds ask for them, and a slice does not
## start a pose that would take it past its budget unless the slice has baked nothing; the poses are the same ones in any order (the eager pose of the same sketch).
func _test_bake_order() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	# the data: every id names a pose, no id twice, every cost is of a ranked or unranked pose that exists
	var seen: Dictionary = {}
	for id in AnimData.bake_rank:
		if not AnimData.raw.has(id):
			bad.append("first: %s is not a pose" % id)
	var firsts: Array = AnimData._read("bake_order.json").get("first", [])
	for id in firsts:
		if seen.has(id):
			bad.append("first: %s twice" % id)
		seen[id] = true
	for id in AnimData.bake_cost:
		if not AnimData.raw.has(id) or int(AnimData.bake_cost[id]) < 100:
			bad.append("cost: %s is not a pose or is under 0.1 ms" % id)
	_expect(firsts.size() >= 300 and AnimData.bake_cost.size() >= 900, "bake order: %d ranked poses (300 or more), %d costed (900 or more: every pose of the pair)" % [firsts.size(), AnimData.bake_cost.size()])
	var sk: Dictionary = AnimData.raw["stance.aggressive"]
	var want: AnimPose = AnimPose.bake("zz.order.want", sk)
	var rank_was: Dictionary = AnimData.bake_rank
	var cost_was: Dictionary = AnimData.bake_cost
	var on_was: bool = AnimData.bake_order_on
	var order_of := func(on: bool) -> Array:
		AnimData.bake_order_on = on
		AnimData.bake_rank = {"zz.order.a": 5, "zz.order.b": 1}
		AnimData.bake_cost = {}
		for id in ["zz.order.a", "zz.order.b", "zz.order.c"]:
			AnimData.poses.erase(id)
			AnimData._queue(id, sk)
		var got: Array = []
		for i in range(3):
			AnimData.bake_pending(0)   # one pose a slice
			for id in ["zz.order.a", "zz.order.b", "zz.order.c"]:
				if AnimData.poses.has(id) and not got.has(id):
					got.append(id)
		return got
	var on: Array = order_of.call(true)
	var off: Array = order_of.call(false)
	if on != ["zz.order.b", "zz.order.a", "zz.order.c"]:
		bad.append("ranked poses bake first, by rank: %s" % str(on))
	if off != ["zz.order.a", "zz.order.b", "zz.order.c"]:
		bad.append("--no-bake-order keeps the order they were queued in: %s" % str(off))
	for id in ["zz.order.a", "zz.order.b", "zz.order.c"]:
		var p: AnimPose = AnimData.poses[id]
		for i in range(AnimRig.N):
			if not p.q[i].is_equal_approx(want.q[i]):
				bad.append("%s is not the pose the eager bake makes of the same sketch" % id)
				break
		AnimData.poses.erase(id)
	# a dear pose that would overshoot the slice waits for a slice of its own; a slice that has baked nothing takes it
	AnimData.bake_order_on = true
	AnimData.bake_rank = {"zz.order.a": 0, "zz.order.b": 1}
	AnimData.bake_cost = {"zz.order.b": 50000}
	for id in ["zz.order.a", "zz.order.b"]:
		AnimData._queue(id, sk)
	AnimData.bake_pending(2000)
	var first_slice: bool = AnimData.poses.has("zz.order.a") and not AnimData.poses.has("zz.order.b")
	AnimData.bake_pending(2000)
	var second_slice: bool = AnimData.poses.has("zz.order.b")
	if not first_slice or not second_slice:
		bad.append("a dear pose waits for a slice of its own (the first slice: %s, the second: %s)" % [str(first_slice), str(second_slice)])
	for id in ["zz.order.a", "zz.order.b"]:
		AnimData.poses.erase(id)
	AnimData.bake_rank = rank_was
	AnimData.bake_cost = cost_was
	AnimData.bake_order_on = on_was
	AnimData.bake_all()
	_expect(bad.is_empty(), "bake order: %s" % str(bad))
	print("bake order: %d ranked and %d costed poses; ranked poses bake first by rank, a dear pose waits for its own slice, every pose is the eager pose; --no-bake-order keeps the old order" % [firsts.size(), AnimData.bake_cost.size()])


## The missing-pose lookup (docs/animation/cloud-reports/2026-10-28-pose-drain.md): a pose asked for while fighters' waves are queued loads only the wave that holds it, and an id no
## queued wave holds loads none. That is the same data as the in-order load only because no two waves (nor a wave and the base files) share an id, checked here for every kind a
## wave registers; and the lookup finds a pose by its key in the file's text, so every wave pose's key must be written `"id": {`.
func _test_pose_lookup() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var held: Dictionary = {}   # kind -> id -> the file that first held it
	var base_p: Dictionary = AnimData._read("poses.json").get("poses", {})
	var base_k: Dictionary = AnimData._read("keysets.json").get("keysets", {})
	held["poses"] = {}
	held["keysets"] = {}
	held["entries"] = {}
	held["cues"] = {}
	for id in base_p:
		held.poses[id] = "poses.json"
	for id in base_k:
		held.keysets[id] = "keysets.json"
	var da := DirAccess.open(AnimData.DIR + "waves")
	var names: Array = []
	for fn in da.get_files():
		if fn.ends_with(".poses.json"):
			names.append(fn.trim_suffix(".poses.json"))
	names.sort()
	for wn in names:
		var txt: String = FileAccess.get_file_as_string(AnimData.DIR + "waves/" + wn + ".poses.json")
		var wp: Dictionary = JSON.parse_string(txt).get("poses", {})
		for id in wp:
			if not txt.contains("\"" + id + "\": {"):
				bad.append("%s: pose %s not written as its key" % [wn, id])
		var sets: Array = [["poses", wp]]
		for pair in [["keysets", "keysets", "keysets"], ["sequences", "sequences", "entries"], ["entries", "entries", "entries"], ["cues", "cues", "cues"]]:
			var fp: String = AnimData.DIR + "waves/" + wn + "." + pair[0] + ".json"
			if FileAccess.file_exists(fp):
				sets.append([pair[2], JSON.parse_string(FileAccess.get_file_as_string(fp)).get(pair[1], {})])
		for st in sets:
			for id in st[1]:
				if held[st[0]].has(id):
					bad.append("%s %s in both %s and %s" % [st[0], id, held[st[0]][id], wn])
				held[st[0]][id] = wn
	# the lookup itself, on two real waves put back in the queue: the later one asked for loads alone; an unknown id loads nothing
	var wa: String = "depth1"
	var wb: String = "beam1"
	var idb: String = ""
	for id in AnimData.wave_of:
		if AnimData.wave_of[id] == wb:
			idb = id
			break
	if idb == "" or not AnimData._waves_done.has(wa):
		bad.append("the lookup's test waves %s and %s are not in the data" % [wa, wb])
	else:
		var want: AnimPose = AnimData.poses[idb]
		var was: bool = AnimData.lazy
		AnimData.lazy = true
		for wn in [wa, wb]:
			AnimData._waves_done.erase(wn)
			for id in AnimData.wave_of.keys():
				if AnimData.wave_of[id] == wn:
					AnimData.poses.erase(id)
					AnimData.mirrors.erase(id)
			AnimData._work.append({"k": "wave", "wn": wn})
		AnimData._absent.clear()
		var d0: int = AnimData.bake_drains
		var e0: int = AnimData.bake_early
		if not AnimData.pose_exists(idb) or AnimData._waves_done.has(wa) or not AnimData._waves_done.has(wb) or AnimData.bake_early != e0 + 1:
			bad.append("a pose of the second queued wave loads that wave alone")
		if AnimData.pose_exists("zz.lookup.none") or AnimData._waves_done.has(wa) or not AnimData._absent.has("zz.lookup.none"):
			bad.append("an id no queued wave holds loads none and is remembered")
		if AnimData.bake_drains != d0 or AnimData._work.size() < 2:
			bad.append("the lookup ran the queue")
		AnimData.lazy = was
		AnimData.bake_all()
		var got: AnimPose = AnimData.poses.get(idb)
		if got == null or not AnimData._waves_done.has(wa) or not AnimData._wave_text.is_empty():
			bad.append("the queue's own turn loads the rest and hands back every file's text")
		else:
			for i in range(AnimRig.N):
				if not got.q[i].is_equal_approx(want.q[i]):
					bad.append("the pose loaded early differs from the in-order one")
					break
	_expect(bad.is_empty(), "missing-pose lookup: no id is shared between waves, every wave pose is found by its key, and a lookup loads only the wave that holds it: %s" % str(bad.slice(0, 8)))
	print("missing-pose lookup: %d waves, no shared ids; the lookup loaded one wave of two and none for an unknown id" % names.size())


## A fighter's pick lists asked for before the queue got to them (docs/animation/cloud-reports/2026-10-28-pair-ready.md): only his own queued waves are loaded and his lists built;
## the other fighter's work stays queued. The lists are those of the in-order run only because a fighter's lists read no key set outside his own waves and keysets.json
## (checked here for every fighter: a manifest strike is a key set with his waves alone exactly when it is one with every wave), and the waves share no ids (_test_pose_lookup).
func _test_pair_ready() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var base_k: Dictionary = AnimData._read("keysets.json").get("keysets", {})
	var all_k: Dictionary = base_k.duplicate()
	var da := DirAccess.open(AnimData.DIR + "waves")
	for fn in da.get_files():
		if fn.ends_with(".keysets.json"):
			all_k.merge(AnimData._read("waves/" + fn).get("keysets", {}))
	var names_of: Dictionary = {}
	for key in AnimData.fighters_cfg:
		var names: Array = []
		var wv: Dictionary = AnimData.fighters_cfg[key].get("waves", {})
		for k in wv:
			if wv[k] is Array:
				names.append_array(wv[k])
			else:
				names.append(String(wv[k]))
		names.append_array(AnimData.pair.get("shared", []))
		names_of[key] = names
		var own_k: Dictionary = base_k.duplicate()
		for wn in names:
			if FileAccess.file_exists(AnimData.DIR + "waves/" + String(wn) + ".keysets.json"):
				own_k.merge(AnimData._read("waves/" + String(wn) + ".keysets.json").get("keysets", {}))
		for wn in names:
			if FileAccess.file_exists(AnimData.DIR + "waves/" + String(wn) + ".manifest.json"):
				for st in AnimData._read("waves/" + String(wn) + ".manifest.json").get("strikes", []):
					if all_k.has(String(st.id)) != own_k.has(String(st.id)):
						bad.append("%s: %s's strike %s is a key set only with another fighter's waves" % [key, wn, st.id])
	# the early build itself: one own wave of each queued again, then the lists of the one queued second asked for
	var kp: String = "protagonist"
	var kr: String = "antihero"
	var wp: String = "protag1"
	var wr: String = "rival1"
	if not names_of.has(kp) or not names_of.has(kr) or not names_of[kp].has(wp) or not names_of[kr].has(wr):
		bad.append("the early build's test fighters or waves are not in the data")
	else:
		var want: Dictionary = {}
		var keep: Dictionary = {}
		for key in [kp, kr]:
			keep[key] = AnimData.pair_lists.get(key)
			AnimData._build_lists(key, names_of[key])
			want[key] = JSON.stringify(AnimData.pair_lists[key])
			AnimData.pair_lists.erase(key)
		var was: bool = AnimData.lazy
		var own: bool = AnimData.pair_own
		AnimData.lazy = true
		AnimData.pair_own = true
		for pr in [[kp, wp], [kr, wr]]:
			AnimData._waves_done.erase(pr[1])
			for id in AnimData.wave_of.keys():
				if AnimData.wave_of[id] == pr[1]:
					AnimData.poses.erase(id)
					AnimData.mirrors.erase(id)
			AnimData._work.append({"k": "wave", "wn": pr[1]})
			AnimData._work.append({"k": "lists", "key": pr[0], "names": names_of[pr[0]]})
		var w0: int = AnimData.pair_early_waves
		var d0: int = AnimData.bake_drains
		if not AnimData.pair_ready(kr) or not AnimData._waves_done.has(wr) or AnimData._waves_done.has(wp) or AnimData.pair_lists.has(kp) or AnimData.pair_early_waves != w0 + 1:
			bad.append("the second fighter's lists load his own wave alone and build his lists alone")
		if AnimData._work.size() != 3 or String(AnimData._work[0].wn) != wp or AnimData.bake_drains != d0:
			bad.append("the first fighter's work stays queued, in order, and the second's turns are left to do nothing")
		if JSON.stringify(AnimData.pair_lists.get(kr, {})) != want[kr]:
			bad.append("the lists built early differ from the in-order ones")
		AnimData.bake_all()
		if JSON.stringify(AnimData.pair_lists.get(kp, {})) != want[kp] or not AnimData._waves_done.has(wp) or not AnimData._work.is_empty():
			bad.append("the queue's own turn builds the first fighter's lists as in order")
		AnimData.lazy = was
		AnimData.pair_own = own
		for key in keep:
			if keep[key] != null:
				AnimData.pair_lists[key] = keep[key]
	_expect(bad.is_empty(), "pair_ready: a fighter's lists read only his own waves, and asked for early they load only his waves and match the in-order lists: %s" % str(bad.slice(0, 8)))
	print("pair_ready: %d fighters read only their own key sets; the early ask loaded one wave of two and left the other fighter queued" % names_of.size())


## The mid-band lunge's wind-up crouch (docs/animation/lunge-crouch.md). From the lunge cue on its own tick the body deepens into the cell's pose over the cue's ticks (light 6, heavy 10, the return's 10), and hands over to the travel
## with no snap: the pose is let go over its exit ramp when the rush begins, and the body is exactly the stand again after. A wind-up of 3 to 5 ticks is drawn over 6; under 3 nothing. Nothing may be NaN or past a limit.
func _lunge_probe(who: String, weight: String, wind: int, ticks: int, off: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1250.0
	f0.y = _stage_y(S, f0.x)
	f1.y = _stage_y(S, f1.x)
	f0.state = "free"
	f1.state = "free"
	RenderAnim.press_ack = not off
	var res := {"nan": 0, "viol": 0, "samples": [], "cleared_at": -1}
	for k in range(ticks):
		S.tick = 8700 + k
		S.T = 880.0 + float(k) / 60.0
		if k == 4:
			RenderAnim.fighter(S, f0).on_lunge_crouch(weight, wind, S.T)
		if k == 4 + wind:
			f0.rush = SimState.Rush.new()   # the travel begins: the layer lets go
			f0.rush.tgt = f1
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		var pel: Vector3 = a0.socket("pelvis")
		var hd: Vector3 = a0.head_center()
		res.samples.append([(hd.x - pel.x) * a0.vface, pel.y])
		if res.cleared_at < 0 and k > 4 and a0._ack.is_empty():
			res.cleared_at = k
	RenderAnim.press_ack = true
	return res


func _test_lunge_crouch() -> void:
	_standing = true
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		for spec in [["light", 6], ["light", 5], ["heavy", 10], ["return", 10]]:
			var weight: String = String(spec[0])
			var wind: int = int(spec[1])
			var on: Dictionary = _lunge_probe(who, weight, wind, 40, false)
			var off: Dictionary = _lunge_probe(who, weight, wind, 40, true)
			var excursion: float = 0.0
			var step: float = 0.0
			var early: float = 0.0
			for k in range(on.samples.size()):
				var d := Vector2(float(on.samples[k][0]) - float(off.samples[k][0]), float(on.samples[k][1]) - float(off.samples[k][1]))
				excursion = maxf(excursion, d.length())
				if k >= 1:
					var dp := Vector2(float(on.samples[k - 1][0]) - float(off.samples[k - 1][0]), float(on.samples[k - 1][1]) - float(off.samples[k - 1][1]))
					step = maxf(step, (d - dp).length())
				if k == 4 + wind - 1:
					early = d.length()
			var rest: float = Vector2(float(on.samples[39][0]) - float(off.samples[39][0]), float(on.samples[39][1]) - float(off.samples[39][1])).length()
			seen.append("%s %s %d ticks: crouch %.1f at the end, rest %.2f, step %.2f of %.1f" % [who.substr(0, 1), weight, wind, early, rest, step, excursion])
			if int(on.nan) > 0 or int(on.viol) > 0:
				bad.append("%s %s: nan %d viol %d" % [who, weight, int(on.nan), int(on.viol)])
			if early < 2.5:
				bad.append("%s %s: the crouch is %.2f units deep at the end of its wind-up (2.5 wanted)" % [who, weight, early])
			if rest > 0.35 or int(on.cleared_at) < 0:
				bad.append("%s %s: not back to the stand after the travel starts (diff %.2f, cleared %d)" % [who, weight, rest, int(on.cleared_at)])
			if step > 0.6 * excursion:
				bad.append("%s %s: the body changes by %.2f of its %.2f units in one tick (0.6 at most)" % [who, weight, step, excursion])
	var tiny: Dictionary = _lunge_probe("PROTAGONIST", "light", 2, 20, false)
	if int(tiny.cleared_at) != 5:
		bad.append("a 2-tick crouch was drawn (cleared at %d: 5 means it never started)" % int(tiny.cleared_at))
	_expect(bad.is_empty(), "the lunge's wind-up crouch: drawn over the cue's ticks, handed to the travel without a snap, gone after: %s" % str(bad))
	print("lunge crouch: %s" % " | ".join(seen))
	_standing = false


## Flight locomotion (docs/animation/flight-locomotion.md). A free fighter in the air leans into an acceleration on a spring that overshoots, flares when he stops hard from speed, coils at a dash's press, banks into a curve and breathes
## in the hover; none of it while he is busy. The sim's velocity is driven here with its own smoothing (fighter.gd: k = 1 - 0.0008^dt toward the stick's speed). Nothing may be NaN or past a limit, and nothing pops.
func _loco_run(who: String, course: Array, ticks: int, off: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1900.0
	f0.y = WorldWater.floorAt(S, f0.x, f0.z) + 400.0
	f1.y = WorldWater.floorAt(S, f1.x, f1.z)
	f0.state = "free"
	f1.state = "free"
	f0.face = 1.0
	f0.vx = 0.0
	f0.vy = 0.0
	RenderAnim.flight_loco = not off
	var res := {"nan": 0, "viol": 0, "lean": [], "flare": [], "bank": [], "hover": [], "head": [], "pel": [], "hips": [], "moved": 0.0}
	var k_s: float = 1.0 - pow(0.0008, 1.0 / 60.0)
	for k in range(ticks):
		S.tick = 9100 + k
		S.T = 930.0 + float(k) / 60.0
		var seg: Array = course[0]
		for c in course:
			if k >= int(c[0]):
				seg = c
		var mx: float = float(seg[1])
		var my: float = float(seg[2])
		var dash: bool = bool(seg[3])
		var sp: float = 1300.0 if dash else 430.0
		f0.input.dash = dash
		f0.vx += (mx * sp - f0.vx) * k_s
		f0.vy += (my * sp * 0.85 - f0.vy) * k_s
		f0.y += f0.vy / 60.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		RenderAnim.debug_checks = true
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		RenderAnim.debug_checks = false
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		res.lean.append(float(a0.debug.get("loco_lean", 0.0)))
		res.flare.append(float(a0.debug.get("loco_flare", 0.0)))
		res.bank.append(float(a0.debug.get("loco_bank", 0.0)))
		res.hover.append(float(a0.debug.get("loco_hover", 0.0)))
		var pel: Vector3 = a0.socket("pelvis")
		var hd: Vector3 = a0.head_center()
		res.head.append((hd.x - pel.x) * a0.vface)
		res.pel.append(pel.y)
		res.hips.append(hd.y)
		res.moved = maxf(float(res.moved), absf(f0.x - 1000.0))
	RenderAnim.flight_loco = true
	return res


func _test_locomotion() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	# hover 0-59, cruise right 60-129, dash 130-199, stop 200-279, an arc up and over 280-339, a reversal 340-389, hover 390-479
	var course: Array = [[0, 0.0, 0.0, false], [60, 1.0, 0.0, false], [130, 1.0, 0.0, true], [200, 0.0, 0.0, false], [280, 1.0, 1.0, false], [310, 1.0, -1.0, false], [340, -1.0, 0.0, false], [390, 0.0, 0.0, false]]
	for who in ["PROTAGONIST", "RIVAL"]:
		var on: Dictionary = _loco_run(who, course, 600, false)
		var off: Dictionary = _loco_run(who, course, 600, true)
		if int(on.nan) > 0 or int(on.viol) > 0:
			bad.append("%s: nan %d viol %d" % [who, int(on.nan), int(on.viol)])
		# the lean: forward in the cruise's acceleration, back in the stop, and the spring overshoots (it crosses zero after the stop's back lean)
		var lean_acc: float = (on.lean.slice(62, 90) as Array).max()
		var lean_brake: float = (on.lean.slice(200, 235) as Array).min()
		var lean_after: float = (on.lean.slice(222, 280) as Array).max()
		var forward: float = 0.0
		for k in range(62, 90):
			forward = maxf(forward, float(on.head[k]) - float(off.head[k]))
		seen.append("%s accel lean %.2f (head forward %.1f), brake %.2f then %.2f, flare %.2f, bank %.2f, hover %.2f" % [who.substr(0, 1), lean_acc, forward, lean_brake, lean_after, (on.flare as Array).max(), maxf((on.bank as Array).max(), -(on.bank as Array).min()), (on.hover as Array).max()])
		if lean_acc < 0.35 or forward < 1.2:
			bad.append("%s: the acceleration leans %.2f and the head goes %.1f forward (0.35 and 1.2 wanted)" % [who, lean_acc, forward])
		if lean_brake > -0.3:
			bad.append("%s: the stop leans back only %.2f (0.25 wanted)" % [who, -lean_brake])
		if lean_after < 0.02:
			bad.append("%s: the lean does not overshoot after the stop (%.3f)" % [who, lean_after])
		# the flare in the stop from the dash, and none in the cruise's start
		if (on.flare.slice(200, 240) as Array).max() < 0.3:
			bad.append("%s: no braking flare after the dash (%.2f)" % [who, (on.flare.slice(200, 240) as Array).max()])
		if (on.flare.slice(60, 100) as Array).max() > 0.05:
			bad.append("%s: a flare in the cruise's start (%.2f)" % [who, (on.flare.slice(60, 100) as Array).max()])
		# the dash's coil: the weight goes down and back at the press, before the speed is up
		var dip: float = 0.0
		for k in range(131, 142):
			dip = maxf(dip, float(off.hips[k]) - float(on.hips[k]))
		if dip < 0.8:
			bad.append("%s: the dash's coil dips the head only %.2f at the press (0.8 wanted)" % [who, dip])
		# the bank: in the arc
		var bk: float = 0.0
		for k in range(285, 345):
			bk = maxf(bk, absf(float(on.bank[k])))
		if bk < 0.25:
			bad.append("%s: the arc banks only %.2f (0.25 wanted)" % [who, bk])
		# the hover breathes: the head moves through a breath, and not at speed
		var hmin: float = 1.0e9
		var hmax: float = -1.0e9
		for k in range(440, 600):
			hmin = minf(hmin, float(on.hips[k]) - float(off.hips[k]))
			hmax = maxf(hmax, float(on.hips[k]) - float(off.hips[k]))
		if hmax - hmin < 0.3:
			bad.append("%s: the hover does not breathe (the head moves %.2f)" % [who, hmax - hmin])
		if (on.hover.slice(160, 190) as Array).max() > 0.05:
			bad.append("%s: the hover breathes at dash speed (%.2f)" % [who, (on.hover.slice(160, 190) as Array).max()])
		# nothing pops: the head and pelvis change by 4 units a tick at most against the plain run (a stop from a dash), and the sim's position is what the course made it
		var step: float = 0.0
		for k in range(1, 600):
			var d1 := Vector2(float(on.head[k]) - float(off.head[k]), float(on.hips[k]) - float(off.hips[k]))
			var d0 := Vector2(float(on.head[k - 1]) - float(off.head[k - 1]), float(on.hips[k - 1]) - float(off.hips[k - 1]))
			step = maxf(step, (d1 - d0).length())
		if step > 4.0:
			bad.append("%s: the head moves %.2f units a tick against the plain run (4 at most: a hard stop from a dash is quick)" % [who, step])
	# busy: nothing in a lock
	var busy: Dictionary = _loco_busy_probe()
	if float(busy.lean) > 0.001:
		bad.append("the layer is still leaning (%.3f) 30 ticks after a lock began" % float(busy.lean))
	_expect(bad.is_empty(), "flight locomotion: the lean, the flare, the dash's coil, the bank and the hover's breath: %s" % str(bad))
	print("flight locomotion: %s" % " | ".join(seen))


func _loco_busy_probe() -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	RenderAnim._fighters.clear()
	f0.y = WorldWater.floorAt(S, f0.x, f0.z) + 400.0
	f0.state = "free"
	f0.face = 1.0
	var lean: float = 0.0
	for k in range(80):
		S.tick = 9300 + k
		S.T = 950.0 + float(k) / 60.0
		f0.vx = 300.0 + 400.0 * sin(float(k) / 6.0)
		f0.state = "locked" if k >= 30 else "free"
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		RenderAnim.debug_checks = true
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.debug_checks = false
		if k == 79:
			lean = absf(a0._lo_act) * absf(float(a0.debug.get("loco_lean", 0.0)))
	return {"lean": lean}


## Ground locomotion (docs/animation/ground-locomotion.md). A free fighter on the ground walks and runs on a gait that follows the distance he covers, kicks off the ground when he rises from it, and absorbs his landing by the arrival
## speed and the surface; none of it while he is busy. The sim's velocity is driven here with its own smoothing. Nothing may be NaN or past a limit, and nothing pops.
func _gl_run(who: String, course: Array, ticks: int, off: bool, surface: String) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1900.0
	f0.y = WorldWater.floorAt(S, f0.x, f0.z) + float(course[0][4]) if course[0].size() > 4 else WorldWater.floorAt(S, f0.x, f0.z)
	f1.y = WorldWater.floorAt(S, f1.x, f1.z)
	f0.state = "free"
	f1.state = "free"
	f0.face = 1.0
	f0.vx = 0.0
	f0.vy = 0.0
	RenderAnim.ground_loco = not off
	var res := {"nan": 0, "viol": 0, "foot": [], "hips": [], "head": [], "gait": [], "air": [], "surface": ""}
	var k_s: float = 1.0 - pow(0.0008, 1.0 / 60.0)
	var af0: AnimFighter = RenderAnim.fighter(S, f0)
	af0._gl_surface_override = surface
	for k in range(ticks):
		S.tick = 9600 + k
		S.T = 960.0 + float(k) / 60.0
		var seg: Array = course[0]
		for c in course:
			if k >= int(c[0]):
				seg = c
		var g: float = WorldWater.floorAt(S, f0.x, f0.z)
		var sp: float = 430.0
		f0.vx += (float(seg[1]) * sp - f0.vx) * k_s
		if bool(seg[3]):
			f0.vy = float(seg[2])   # a plain vertical velocity for the take-off and the fall
		else:
			f0.vy += (float(seg[2]) * sp * 0.85 - f0.vy) * k_s
		f0.y += f0.vy / 60.0
		if f0.y <= g:
			f0.y = g
			if f0.vy < 0.0:
				f0.vy = 0.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		RenderAnim.debug_checks = true
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		RenderAnim.debug_checks = false
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		var pel: Vector3 = a0.socket("pelvis")
		var ft: Vector3 = a0.socket("foot_r")
		var hd: Vector3 = a0.head_center()
		res.foot.append(ft.x - pel.x)
		res.hips.append(pel.y)
		res.head.append(hd.y)
		res.gait.append(float(a0.debug.get("gl_gait", 0.0)))
		res.air.append(f0.y - g)
		res.surface = String(a0.debug.get("gl_surface", ""))
	RenderAnim.ground_loco = true
	return res


## The step-up (docs/animation/step-up.md; Game Design, docs/design/buildings.md 2026-11-20): when the floor lifts a grounded fighter by more than half a body height between two solves (World's floor-rise: the sim moves him up in one tick,
## uncapped), the body plays the landing crouch's opening frames, read from the sim's height and never written to it. The bank is raised under him by hand here (the terrain's deform, and his height set to the new floor, as the sim's
## floor-rise does in one tick: the test's own writes), the body solved on the real rig.
## Rows, both fighters: a lift of 0.9 body heights crouches the pelvis by the landing's sink and lets go inside 14 ticks, without a pop; a lift of 0.3 does nothing; a jump of place (400 sideways) does nothing; a rise from the air
## does nothing; a lift with the row off does nothing; nothing is NaN or past a joint limit; the body is never moved down (the root offset's height stays 0).
## A flat piece of dry land for the step-up rows: the first place whose ground, 160 and 320 units either side, is within 4 units of its own and well over the sea (a bank raised on it is a floor of its own, not under water).
func _step_site(S: SimState) -> float:
	for c in range(SimConst.NC):
		var x: float = float(c) * SimConst.COL
		var g: float = WorldTerrain.groundY(S, x)
		if g < 30.0:
			continue
		var flat := true
		for d in [-320.0, -160.0, 160.0, 320.0, 480.0]:
			if absf(WorldTerrain.groundY(S, x + float(d)) - g) > 4.0:
				flat = false
				break
		if flat:
			return x
	return -1.0


func _step_run(who: String, lift: float, dx: float, in_air: bool, row_on: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	var site: float = _step_site(S)
	if site < 0.0:
		return {"nan": 0, "viol": 0, "pel": [], "root_y": 0.0, "step_ups": 0, "nosite": true}
	f0.x = site
	f1.x = site + 900.0
	var g0: float = WorldWater.floorAt(S, f0.x, f0.z)
	f0.y = g0 + (40.0 if in_air else 0.0)
	f1.y = WorldWater.floorAt(S, f1.x, f1.z)
	f0.state = "free"
	f1.state = "free"
	f0.face = 1.0
	f0.vx = 0.0
	f0.vy = 0.0
	var su: Dictionary = AnimData.ground_motion.get("step_up", {})
	var was_on: bool = bool(su.get("enabled", false))
	su["enabled"] = row_on
	var res := {"nan": 0, "viol": 0, "pel": [], "root_y": 0.0, "step_ups": 0}
	for k in range(60):
		S.tick = 9700 + k
		S.T = 970.0 + float(k) / 60.0
		if k == 30:
			# the floor rises under (or ahead of) him by `lift` in a bank 41 columns wide, and the sim, as World's floor-rise does, puts him on the new floor in the same tick
			var cc: int = int(SimWrap.wrap(f0.x + dx) / SimConst.COL)
			for c in range(cc - 20, cc + 21):
				S.deform[(c + SimConst.NC) % SimConst.NC] += lift
			f0.x += dx
			f0.y = WorldWater.floorAt(S, f0.x, f0.z)
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		RenderAnim.debug_checks = true
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		RenderAnim.debug_checks = false
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		(res.pel as Array).append(a0.socket("pelvis").y)
		res.root_y = minf(float(res.root_y), a0.root_off.y)
		res.step_ups = int(a0.debug.get("step_ups", 0))
	su["enabled"] = was_on
	return res


func _test_step_up() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		var on: Dictionary = _step_run(who, 0.9 * 75.0, 0.0, false, true)
		if on.has("nosite"):
			bad.append("no flat dry land to stage the step-up on")
			break
		# the pelvis against the same staging with no lift at all (it breathes a little by itself): positive is the crouch
		var calm: Dictionary = _step_run(who, 0.0, 0.0, false, true)
		var crouch: float = 0.0
		var last: int = 29
		var step: float = 0.0
		for k in range(30, 60):
			var dev: float = float((calm.pel as Array)[k]) - float((on.pel as Array)[k])
			crouch = maxf(crouch, dev)
			if absf(dev) > 0.3:
				last = k
			step = maxf(step, absf(float((on.pel as Array)[k]) - float((on.pel as Array)[k - 1]) - (float((calm.pel as Array)[k]) - float((calm.pel as Array)[k - 1]))))
		seen.append("%s crouch %.1f over %d ticks, step %.2f" % [who.substr(0, 1), crouch, last - 29, step])
		if int(on.nan) > 0 or int(on.viol) > 0:
			bad.append("%s: NaN %d, joint past a limit %d" % [who, int(on.nan), int(on.viol)])
		if crouch < 2.0 or crouch > 9.0:
			bad.append("%s: a lift of 0.9 body heights crouches the pelvis %.2f units (2 to 9 wanted)" % [who, crouch])
		if last - 29 > 14:
			bad.append("%s: the crouch lasts %d ticks (14 at most)" % [who, last - 29])
		if step > 3.2:
			bad.append("%s: the pelvis moves %.2f units in a solve over its own (3.2 at most: the idle body solves on twos)" % [who, step])
		if float(on.root_y) < -0.001:
			bad.append("%s: the body was moved down by %.2f (never into the bank)" % [who, float(on.root_y)])
		if int(on.step_ups) != 1:
			bad.append("%s: %d step-ups for one lift" % [who, int(on.step_ups)])
		# each of these against the same staging with no lift
		for c in [["a lift of 0.3 body heights", 0.3 * 75.0, 0.0, false, true], ["a jump of place (400 sideways)", 0.9 * 75.0, 400.0, false, true], ["a rise from the air", 0.9 * 75.0, 0.0, true, true], ["the row off", 0.9 * 75.0, 0.0, false, false]]:
			var off: Dictionary = _step_run(who, float(c[1]), float(c[2]), bool(c[3]), bool(c[4]))
			var ref: Dictionary = _step_run(who, 0.0, float(c[2]), bool(c[3]), true)
			var dm: float = 0.0
			for k in range(30, 60):
				dm = maxf(dm, absf(float((off.pel as Array)[k]) - float((ref.pel as Array)[k])))
			if dm > 0.05 or int(off.step_ups) != 0:
				bad.append("%s: %s moved the pelvis %.2f (%d step-ups)" % [who, String(c[0]), dm, int(off.step_ups)])
	_expect(bad.is_empty(), "step-up: %s" % str(bad))
	print("step-up: %d problems; %s" % [bad.size(), "; ".join(seen)])


func _test_ground_motion() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	# stand 0-39, walk 40-109 (stick 0.35), run 110-179 (stick 1), stop 180-249
	var walk: Array = [[0, 0.0, 0.0, false], [40, 0.35, 0.0, false], [110, 1.0, 0.0, false], [180, 0.0, 0.0, false]]
	# stand 0-29, rise 30-59 (vy 500), hover 60-89, fall 90-200 (vy -900) to the ground
	var hop: Array = [[0, 0.0, 0.0, false, 0.0], [30, 0.0, 500.0, true], [60, 0.0, 0.0, true], [90, 0.0, -900.0, true]]
	for who in ["PROTAGONIST", "RIVAL"]:
		var on: Dictionary = _gl_run(who, walk, 250, false, "")
		var off: Dictionary = _gl_run(who, walk, 250, true, "")
		if int(on.nan) > 0 or int(on.viol) > 0:
			bad.append("%s: nan %d viol %d" % [who, int(on.nan), int(on.viol)])
		var fw_lo: float = 1.0e9
		var fw_hi: float = -1.0e9
		var fr_lo: float = 1.0e9
		var fr_hi: float = -1.0e9
		for k in range(70, 110):
			fw_lo = minf(fw_lo, float(on.foot[k]) - float(off.foot[k]))
			fw_hi = maxf(fw_hi, float(on.foot[k]) - float(off.foot[k]))
		for k in range(140, 180):
			fr_lo = minf(fr_lo, float(on.foot[k]) - float(off.foot[k]))
			fr_hi = maxf(fr_hi, float(on.foot[k]) - float(off.foot[k]))
		var bob: float = 0.0
		for k in range(140, 180):
			bob = maxf(bob, absf(float(on.hips[k]) - float(off.hips[k])))
		seen.append("%s walk foot swing %.1f, run %.1f, bob %.1f" % [who.substr(0, 1), fw_hi - fw_lo, fr_hi - fr_lo, bob])
		if fw_hi - fw_lo < 3.0:
			bad.append("%s: the walk swings the foot only %.1f units (3 wanted)" % [who, fw_hi - fw_lo])
		if fr_hi - fr_lo < 8.0:
			bad.append("%s: the run swings the foot only %.1f units (8 wanted)" % [who, fr_hi - fr_lo])
		if bob < 0.5:
			bad.append("%s: the run bobs the hips only %.2f (0.5 wanted)" % [who, bob])
		if (on.gait.slice(10, 30) as Array).max() > 0.01:
			bad.append("%s: a gait while standing still (%.2f)" % [who, (on.gait.slice(10, 30) as Array).max()])
		if (on.gait.slice(235, 250) as Array).max() > 0.05:
			bad.append("%s: the gait goes on after the stop (%.2f)" % [who, (on.gait.slice(235, 250) as Array).max()])
		# nothing pops: the head moves 3 units a tick at most against the plain run
		var step: float = 0.0
		for k in range(1, 250):
			step = maxf(step, absf((float(on.head[k]) - float(off.head[k])) - (float(on.head[k - 1]) - float(off.head[k - 1]))))
		if step > 3.0:
			bad.append("%s: the head moves %.2f units a tick against the plain run (3 at most)" % [who, step])
		# the kick-off and the landing
		for surf in ["soil", "rock", "sand", "rubble", "water"]:
			var hon: Dictionary = _gl_run(who, hop, 230, false, surf)
			var hoff: Dictionary = _gl_run(who, hop, 230, true, surf)
			if int(hon.nan) > 0 or int(hon.viol) > 0:
				bad.append("%s %s hop: nan %d viol %d" % [who, surf, int(hon.nan), int(hon.viol)])
			var land_at: int = -1
			for k in range(91, 229):
				if float(hoff.air[k]) <= 0.5 and land_at < 0:
					land_at = k
			var sink: float = 0.0
			if land_at >= 0:
				for k in range(land_at, mini(land_at + 14, 229)):
					sink = maxf(sink, float(hoff.hips[k]) - float(hon.hips[k]))
			var kick: float = 0.0
			for k in range(31, 44):
				kick = maxf(kick, float(hoff.foot[k]) - float(hon.foot[k]))
			seen.append("%s %s kick %.1f sink %.1f" % [who.substr(0, 1), surf, kick, sink])
			if land_at < 0:
				bad.append("%s %s hop: never landed in the probe" % [who, surf])
			elif sink < 2.0:
				bad.append("%s %s: the landing sinks the hips only %.2f (2 wanted)" % [who, surf, sink])
			if kick < 1.5:
				bad.append("%s %s: the kick-off trails the foot only %.2f (1.5 wanted)" % [who, surf, kick])
	# water sinks deeper than rock, and sand is the one that slides the drawn body (the hop on each, Protagonist)
	var w_hon: Dictionary = _gl_run("PROTAGONIST", hop, 230, false, "water")
	var r_hon: Dictionary = _gl_run("PROTAGONIST", hop, 230, false, "rock")
	var wmin: float = 1.0e9
	var rmin: float = 1.0e9
	for k in range(100, 229):
		wmin = minf(wmin, float(w_hon.hips[k]))
		rmin = minf(rmin, float(r_hon.hips[k]))
	if wmin > rmin - 0.8:
		bad.append("water does not sink deeper than rock (%.1f against %.1f)" % [wmin, rmin])
	var busy: Dictionary = _gl_busy_probe()
	if float(busy.gait) > 0.001:
		bad.append("the gait still shows (%.3f) 30 ticks after a lock began" % float(busy.gait))
	_expect(bad.is_empty(), "ground locomotion: the gait, the kick-off and the landing by surface, none while busy: %s" % str(bad))
	print("ground locomotion: %s" % " | ".join(seen))


func _gl_busy_probe() -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	RenderAnim._fighters.clear()
	f0.y = WorldWater.floorAt(S, f0.x, f0.z)
	f0.face = 1.0
	var gait: float = 0.0
	for k in range(80):
		S.tick = 9800 + k
		S.T = 980.0 + float(k) / 60.0
		f0.vx = 300.0
		f0.state = "locked" if k >= 30 else "free"
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		RenderAnim.debug_checks = true
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.debug_checks = false
		if k == 79:
			gait = absf(a0._gl_act) * float(a0.debug.get("gl_gait", 0.0))
	return {"gait": gait}


## Hit reactions with variety (docs/animation/hit-reactions.md). Each blow picks a variant by weight, direction and body part, never the one the last blow picked, and the same hits pick the same variants on a replay; every variant and every
## recovery plays clean for both fighters, shows against the plain flinch, and hands the body back. Nothing may be NaN or past a limit.
func _hv_run(who: String, hits: Array, ticks: int, off: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1250.0
	f0.y = _stage_y(S, f0.x)
	f1.y = _stage_y(S, f1.x)
	f0.state = "free"
	f1.state = "free"
	RenderAnim.hit_variants = not off
	var res := {"nan": 0, "viol": 0, "head": [], "hips": [], "ids": [], "var": 0}
	var af: AnimFighter = RenderAnim.fighter(S, f0)
	for k in range(ticks):
		S.tick = 9900 + k
		S.T = 990.0 + float(k) / 60.0
		for h in hits:
			if int(h[0]) == k:
				af.on_hit(S.T, String(h[1]), bool(h[2]), clampf(float(h[3]), 0.2, 1.0), String(h[4]), Vector2(float(h[5]), float(h[6])), float(h[3]), S.tick, 0.0, 0)
				res.ids.append(String(af._reacts[-1].get("var", "")))
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		RenderAnim.debug_checks = true
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.debug_checks = false
		RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		var pel: Vector3 = a0.socket("pelvis")
		var hd: Vector3 = a0.head_center()
		res.head.append(Vector2((hd.x - pel.x) * a0.vface, hd.y - pel.y))
		res.hips.append(pel.y)
		res.var = int(a0.debug.get("reaction_variants", 0))
	RenderAnim.hit_variants = true
	return res


func _test_reactions() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	var R: Dictionary = AnimData.reactions
	if R.is_empty():
		bad.append("no reactions data")
	# one hit of each weight, region, direction and draw: [tick, region, front, force, kind, dx, dy]
	var specs: Array = []
	var k: int = 10
	for fo in [0.35, 0.8, 1.3]:
		for rg in ["head", "core", "arms", "legs"]:
			for fr in [true, false]:
				for dy in [0.0, -0.7]:
					specs.append([k, rg, fr, fo, "light" if fo < 0.5 else "heavy", -1.0 if fr else 1.0, dy])
					k += 60
	var all_used: Dictionary = {}
	var by_weight: Dictionary = {"light": {}, "medium": {}, "heavy": {}}
	var worst: float = 0.0
	for who in ["PROTAGONIST", "RIVAL"]:
		# the hits one at a time are too many runs: the whole list in one run each way, sampled by the hit
		var total: int = k + 80
		var on: Dictionary = _hv_run(who, specs, total, false)
		var off: Dictionary = _hv_run(who, specs, total, true)
		if int(on.nan) > 0 or int(on.viol) > 0:
			bad.append("%s: nan %d viol %d" % [who, int(on.nan), int(on.viol)])
		var prev: String = "-"
		for i in range(on.ids.size()):
			var id: String = String(on.ids[i])
			all_used[id] = true
			var sp: Array = specs[i]
			var wc: String = "light" if float(sp[3]) < 0.5 else ("medium" if float(sp[3]) < 1.0 else "heavy")
			by_weight[wc][id] = true
			if id == "":
				bad.append("%s hit %d (%s %s, force %.2f) picked no variant" % [who, i, String(sp[1]), "front" if bool(sp[2]) else "back", float(sp[3])])
			if id == prev and id != "":
				bad.append("%s: hit %d picked %s again" % [who, i, id])
			prev = id
		# each hit shows against the plain flinch: the head or the hips differ by 0.6 units somewhere in its first 0.6 s, and the body is back (0.4) 1.3 s after
		var shown: int = 0
		for i in range(specs.size()):
			var t0: int = int(specs[i][0])
			var dmax: float = 0.0
			for tt in range(t0, mini(t0 + 36, int(on.head.size()))):
				dmax = maxf(dmax, (Vector2(on.head[tt]) - Vector2(off.head[tt])).length() + absf(float(on.hips[tt]) - float(off.hips[tt])))
			worst = maxf(worst, dmax)
			if dmax >= 0.6:
				shown += 1
		if shown < specs.size() - 4:
			bad.append("%s: only %d of %d hits differ from the plain flinch by 0.6 units" % [who, shown, specs.size()])
		seen.append("%s %d hits, %d variants shown, the largest swing from plain %.1f" % [who.substr(0, 1), specs.size(), shown, worst])
	# the same hits draw the same variants on a replay
	var a: Dictionary = _hv_run("PROTAGONIST", specs.slice(0, 12), 12 * 60 + 80, false)
	var b: Dictionary = _hv_run("PROTAGONIST", specs.slice(0, 12), 12 * 60 + 80, false)
	if str(a.ids) != str(b.ids):
		bad.append("a replay picks other variants: %s against %s" % [str(a.ids), str(b.ids)])
	# a lighter blow and a heavier one do not draw from the same pool
	var shared: Array = []
	for id in by_weight.light:
		if by_weight.heavy.has(id):
			shared.append(id)
	if not shared.is_empty() and (by_weight.light.size() <= shared.size() or by_weight.heavy.size() <= shared.size()):
		bad.append("light and heavy draw the same variants: %s" % str(shared))
	all_used.erase("")
	if all_used.size() < 12:
		bad.append("only %d variants were picked in the sweep (12 or more wanted)" % all_used.size())
	_expect(bad.is_empty(), "hit reactions: variety by weight, direction and body part, never the same twice in a row, clean, back to the stand: %s" % str(bad))
	print("hit reactions: %s; %d variants used (%s)" % [" | ".join(seen), all_used.size(), ", ".join(PackedStringArray(all_used.keys()))])


## The air recovery (docs/animation/air-recovery.md). A launched body that gets control back well off the ground, at speed, catches itself: the arms fling, the torso rocks once and settles. Launched 20 to 59, free after; `height` is how high above the ground he is.
func _ar_run(who: String, speed: float, height: float, off: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1900.0
	f1.y = WorldWater.floorAt(S, f1.x, f1.z)
	f0.face = 1.0
	RenderAnim.air_recover = not off
	var res := {"nan": 0, "viol": 0, "head": [], "hips": [], "env": []}
	for k in range(150):
		S.tick = 9700 + k
		S.T = 970.0 + float(k) / 60.0
		var g: float = WorldWater.floorAt(S, f0.x, f0.z)
		if k < 20:
			f0.state = "free"
			f0.vx = 0.0
			f0.vy = 0.0
			f0.y = g + height
		elif k < 60:
			f0.state = "launched"
			f0.vx = speed * (1.0 - float(k - 20) / 45.0)
			f0.vy = 0.0
		else:
			f0.state = "free"
			f0.vx *= 0.9
			f0.vy = 0.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		RenderAnim.debug_checks = true
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		RenderAnim.debug_checks = false
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		var hd: Vector3 = a0.head_center()
		var pel: Vector3 = a0.socket("pelvis")
		res.head.append(Vector2((hd.x - pel.x) * a0.vface, hd.y - pel.y))
		res.hips.append(pel.y)
		res.env.append(float(a0.debug.get("ar_env", 0.0)))
	RenderAnim.air_recover = true
	return res


## The air brake's looks (docs/animation/air-brake-looks-plan.md): the plant, the regain and the skid landing, on the real solve, both fighters. The plant is the fighter's own (fists for the Anti-hero, open blades for the Protagonist); control back in the air unwinds
## the lean over six ticks or more (never the two it took), keeps the face on the foe the whole recovery (never the way he drifts), and tucks and opens; a landing out of the brake eases off the plant (no snap) and plays its own slide pose, every other slide the shared one.
func _test_air_brake_looks() -> void:
	AnimData.load_every_wave()
	var run := func(who: String, mode: String, brake: bool) -> Dictionary:
		_sm(4, {"p1": false, "p2": false})
		for i in range(10):
			main.frame(1.0 / 60.0)
		var S: SimState = main.host.S
		var f0 = S.fighters[0]
		var f1 = S.fighters[1]
		RenderAnim._fighters.clear()
		f0.id = who
		f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
		var gy: float = WorldWater.floorAt(S, 2000.0, 0.0)
		f0.x = 2000.0
		f1.x = 2300.0
		f0.y = gy + (300.0 if mode == "air" else 150.0)
		f1.y = gy
		f0.vx = -1600.0
		f0.vy = 0.0
		f0.state = "launched"
		f0.slide = 0.0
		f0.face = 1.0
		f1.face = -1.0
		var res := {"nan": 0, "viol": 0, "faces": [], "ld": [], "hipy": [], "abw_land": -1.0, "slide_id": "", "slide_id_late": "", "ctl": -1}
		for k in range(150):
			S.tick = 2000 + k
			S.T = 300.0 + float(k) / 60.0
			if brake and (k == 30 or (k == 60 and mode == "air")):
				var ev := SimState.FxEvent.new()
				ev.type = "air_brake"
				ev.actor = 0.0
				ev.text = "start" if k == 30 else "end"
				ev.kind = "held" if k == 30 else "speed"
				ev.amount = 1600.0
				RenderAnim.consume(S, [ev])
			if brake and k >= 30 and k < 60 and f0.state == "launched":
				f0.vx = minf(f0.vx + 40.0, 0.0)
			if k == 60 and mode == "air":
				f0.state = "free"
				res.ctl = k
			if k > 60 and f0.state == "free":
				f0.vx *= 0.94
			if mode == "land" and k >= 40 and f0.state == "launched":
				f0.vy = -380.0
			f0.x += f0.vx / 60.0
			f0.y += f0.vy / 60.0
			if mode == "land" and f0.y <= gy + 2.0 and f0.state == "launched" and f0.slide == 0.0:
				f0.y = gy
				f0.vy = 0.0
				f0.slide = 1.0
				res.ctl = k
				if brake:
					# the sim's brake ends on the ground on the tick he lands (SimBrake._end "ground")
					var ev3 := SimState.FxEvent.new()
					ev3.type = "air_brake"
					ev3.actor = 0.0
					ev3.text = "end"
					ev3.kind = "ground"
					ev3.amount = 1600.0
					RenderAnim.consume(S, [ev3])
			if mode == "land" and f0.slide > 0.0:
				f0.vx *= 0.97
			var te := SimState.FxEvent.new()
			te.type = "tick"
			te.dt = 1.0 / 60.0
			te.frozen = false
			RenderAnim.consume(S, [te])
			var a0: AnimFighter = RenderAnim.solve(S, f0)
			RenderAnim.solve(S, f1)
			for i in range(AnimRig.N):
				if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
					res.nan += 1
			res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
			(res.faces as Array).append(a0.vface)
			(res.ld as Array).append(absf(a0._lead_d))
			(res.hipy as Array).append(a0.hips.y)
			if mode == "land" and f0.slide > 0.0 and int(res.ctl) >= 0:
				if k == int(res.ctl) + 1:
					res.abw_land = a0._ab_w
					res.slide_id = a0.slide_pose_id(S)
				if k == int(res.ctl) + 70:
					res.slide_id_late = a0.slide_pose_id(S)
		return res
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		var pl: Dictionary = AnimData.brake.get("fighters", {}).get(who, {})
		var ids: Array = []
		for k in ["enter", "hold", "exit"]:
			ids.append(String(pl.get("poses", {}).get(k, "")))
		ids.append(String(pl.get("land", "")))
		for tk in ["tuck", "open"]:
			ids.append(String(AnimData.locomotion.get("recover", {}).get("fighters", {}).get(who, {}).get("poses", {}).get(tk, "")))
		for id in ids:
			if not AnimData.pose_exists(id):
				bad.append("%s: pose '%s' is not there" % [who, id])
			elif who == "RIVAL":
				# the Anti-hero keeps no open hand on any of these (RL-218 (2))
				var hands: Dictionary = AnimData.raw.get(id, {}).get("hands", {})
				if String(hands.get("r", "fist")) == "open" or String(hands.get("l", "fist")) == "open":
					bad.append("RIVAL: '%s' has an open hand" % id)
		var air: Dictionary = run.call(who, "air", true)
		var land: Dictionary = run.call(who, "land", true)
		var plain: Dictionary = run.call(who, "land", false)
		if int(air.nan) + int(land.nan) != 0 or int(air.viol) + int(land.viol) != 0:
			bad.append("%s: NaN %d/%d or joint past a limit %d/%d" % [who, int(air.nan), int(land.nan), int(air.viol), int(land.viol)])
		# the face: on the foe's side (+1) every tick of the recovery, never the way he drifts
		var flips := 0
		for k in range(60, 100):
			if float((air.faces as Array)[k]) != 1.0:
				flips += 1
		if flips > 0:
			bad.append("%s: the face turned away from the foe on %d ticks of the recovery" % [who, flips])
		# the unwind: from the lean at the tick before control back to under a fifth of it takes six ticks or more
		var l0: float = float((air.ld as Array)[59])
		var n_unwind := 0
		while n_unwind < 60 and float((air.ld as Array)[60 + n_unwind]) > 0.2 * l0:
			n_unwind += 1
		if l0 < 0.2 or n_unwind < 6:
			bad.append("%s: the lean (%.2f rad) unwinds in %d ticks (6 or more wanted)" % [who, l0, n_unwind])
		# the tuck and the open show: the pelvis sinks in the recovery against where it ends
		var hmin: float = 99.0
		for k in range(62, 100):
			hmin = minf(hmin, float((air.hipy as Array)[k]))
		var hend: float = float((air.hipy as Array)[140])
		if hend - hmin < 1.0:
			bad.append("%s: the tuck sinks the pelvis only %.2f units" % [who, hend - hmin])
		# the landing: the plant still has weight on the first tick of the slide, its own slide pose for a while, the shared one later and for a landing that was not out of the brake
		if float(land.abw_land) < 0.3:
			bad.append("%s: the plant has weight %.2f on the first tick of the landing (0.3 or more: no snap)" % [who, float(land.abw_land)])
		if String(land.slide_id) != String(pl.get("land", "?")) or String(land.slide_id_late) != "slide.brake" or String(plain.slide_id) != "slide.brake":
			bad.append("%s: slide poses '%s', later '%s', without a brake '%s'" % [who, String(land.slide_id), String(land.slide_id_late), String(plain.slide_id)])
		seen.append("%s unwind %d ticks (lean %.2f), tuck %.1f, plant %.2f on landing" % [who.substr(0, 1), n_unwind, l0, hend - hmin, float(land.abw_land)])
	_expect(bad.is_empty(), "air brake looks: %s" % str(bad))
	print("air brake looks: %d problems; %s" % [bad.size(), "; ".join(seen)])


func _test_air_recover() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		var on: Dictionary = _ar_run(who, 1500.0, 400.0, false)
		var off: Dictionary = _ar_run(who, 1500.0, 400.0, true)
		if int(on.nan) > 0 or int(on.viol) > 0:
			bad.append("%s: nan %d viol %d" % [who, int(on.nan), int(on.viol)])
		var peak: float = 0.0
		var step: float = 0.0
		var prev: float = 0.0
		for k in range(60, 100):
			var d: float = (Vector2(on.head[k]) - Vector2(off.head[k])).length()
			peak = maxf(peak, d)
			prev = d
		# no pop: the head's own step from tick to tick (the lean now unwinds over 8 ticks, so the track is compared with itself, not with the old snap)
		for k in range(61, 100):
			step = maxf(step, (Vector2(on.head[k]) - Vector2(on.head[k - 1])).length())
		var tail: float = 0.0
		for k in range(120, 150):
			tail = maxf(tail, (Vector2(on.head[k]) - Vector2(off.head[k])).length())
		var before: float = 0.0
		for k in range(0, 60):
			before = maxf(before, (Vector2(on.head[k]) - Vector2(off.head[k])).length())
		seen.append("%s catch %.1f, step %.2f, tail %.2f" % [who.substr(0, 1), peak, step, tail])
		if peak < 2.5:
			bad.append("%s: the air recovery moves the head only %.2f units (2.5 wanted)" % [who, peak])
		if step > 8.0:
			bad.append("%s: the recovery moves the head %.2f units in a tick (8 at most)" % [who, step])
		if tail > 0.3:
			bad.append("%s: the recovery has not let go 1 s on (%.2f)" % [who, tail])
		if before > 0.05:
			bad.append("%s: the recovery shows before the launch ends (%.2f)" % [who, before])
		# a slow launch and a launch near the ground are caught by nothing
		var slow_on: Dictionary = _ar_run(who, 150.0, 400.0, false)
		var slow_off: Dictionary = _ar_run(who, 150.0, 400.0, true)
		var low_on: Dictionary = _ar_run(who, 1500.0, 8.0, false)
		var low_off: Dictionary = _ar_run(who, 1500.0, 8.0, true)
		var sd: float = 0.0
		var ld: float = 0.0
		for k in range(60, 100):
			sd = maxf(sd, (Vector2(slow_on.head[k]) - Vector2(slow_off.head[k])).length())
			ld = maxf(ld, (Vector2(low_on.head[k]) - Vector2(low_off.head[k])).length())
		if sd > 0.05:
			bad.append("%s: a slow launch is caught anyway (%.2f)" % [who, sd])
		if ld > 0.05:
			bad.append("%s: a launch at the ground is caught anyway (%.2f)" % [who, ld])
	_expect(bad.is_empty(), "air recovery: a body that gets control back in the air at speed catches itself and lets go, none when slow or low: %s" % str(bad))
	print("air recovery: %s" % " | ".join(seen))


## A body meets a building (docs/animation/wall-body.md), on the real sim with the projectile meeting on: one body sent at a building for each outcome, drawn with the layer and without.
## The proud slide (docs/animation/slide-performance.md), on the sim's own landing: the beats in order, the short slide's one shape, nothing for the other fighter or a slide face first, and off
## it is as before. Also the tumble brace of a skid that slows into a tumble.
func _sp_drawn(a: AnimFighter, f) -> Array:
	var out: Array = []
	for j in ["head", "hand_r", "hand_l", "foot_r", "foot_l", "pelvis"]:
		var p: Vector3 = a.socket(j)
		out.append(Vector2((1.0 if a.vface >= 0.0 else -1.0) * p.x, p.y - FighterView.PIVOT_Y).rotated(-float(f.rot)) + Vector2(0.0, FighterView.PIVOT_Y))
	return out


## Every body that slides lying down (slide_all): the Protagonist performs it too, and with the switch off does not (the control); too slow at its touch to get up in, it braces with no try; a beaten pack body lies
## flat and stays flat, fast or slow, with no try and no brace.
func _test_slide_all() -> void:
	var fast: Dictionary = _sp_run({"on": true, "all": true, "who": 0, "vx": -3000.0})
	var off: Dictionary = _sp_run({"on": true, "all": false, "who": 0, "vx": -3000.0})
	var slow: Dictionary = _sp_run({"on": true, "all": true, "who": 0, "vx": -1900.0})
	var beat: Dictionary = _sp_run({"on": true, "all": true, "who": 0, "vx": -3000.0, "hd_phase": 6})
	var crawl: Dictionary = _sp_run({"on": true, "all": true, "who": 0, "vx": -1200.0, "hd_phase": 6})
	var said: String = "slide, every body: fast %s; switch off %s; slow %s; beaten %s; beaten and slow %s" % [str(fast.beats), str(off.beats), str(slow.beats), str(beat.beats), str(crawl.beats)]
	_expect("flat" in fast.beats and "stand" in fast.beats and "claw" in fast.beats and off.beats.is_empty(), said)
	_expect("flat" in slow.beats and "claw" in slow.beats and not ("stand" in slow.beats), said)
	for b in [beat.beats, crawl.beats]:
		_expect("flat" in b and not ("short" in b) and not ("sprawl" in b) and not ("stand" in b) and not ("claw" in b) and not ("stop" in b), said)
	print(said)


## A felled body that rolls (roll over): once over at most at the pace of the sim's spin, nothing with the switch off, and it comes to rest as it lay.
func _test_slide_roll() -> void:
	_sm(7, {"p1": false, "p2": false}, {"intro": false})
	var S: SimState = main.host.S
	var f = S.fighters[1]
	var a: AnimFighter = RenderAnim.fighter(S, f)
	var was: Array = [RenderAnim.roll_over, S.tick, f.state, f.tumbleT, f.slide, f.slideFeet, f.rot, f.hd]
	f.hd = SimState.HordeBody.new()
	f.hd.kind = 1
	f.hd.phase = 6
	a._hd_limp = 1.0
	var got: Array = []
	for on in [false, true]:
		RenderAnim.roll_over = on
		# three rolls at 0.3 radians a tick: past one turn; stopped past a quarter turn; stopped short of one. Each then lies still for 20 ticks.
		for ticks in [30, 11, 5]:
			a._ro_on = false
			a._ro_ang = 0.0
			f.state = "launched"
			f.tumbleT = 0
			f.slide = 600.0
			f.slideFeet = false
			var q0: Array = a.q.duplicate()
			var seen: Array = []
			for n in range(ticks):
				S.tick += 1
				f.rot = 0.3 * float(n)
				a.q.assign(q0)
				a._roll_layer(S, f)
				seen.append(a._ro_ang)
			f.state = "down"
			f.tumbleT = -1
			f.slide = 0.0
			for n in range(20):
				S.tick += 1
				a.q.assign(q0)
				a._roll_layer(S, f)
			got.append([seen[mini(8, ticks - 1)], seen.max(), a._ro_ang])
			a.q.assign(q0)
	var said: String = "slide, roll over: off %s; on: past a turn %s, stopped past a quarter %s, short of one %s (radians: early, the most, at rest)" % [str(got.slice(0, 3)), str(got[3]), str(got[4]), str(got[5])]
	var off_still: bool = float(got[0][1]) == 0.0 and float(got[1][1]) == 0.0 and float(got[2][1]) == 0.0
	var over: bool = absf(float(got[3][0]) - 2.4) < 0.01 and absf(float(got[3][1]) - TAU) < 0.001 and absf(float(got[3][2]) - TAU) < 0.001
	var finishes: bool = absf(float(got[4][1]) - 3.0) < 0.01 and absf(float(got[4][2]) - TAU) < 0.001
	var rocks_back: bool = absf(float(got[5][1]) - 1.2) < 0.01 and absf(float(got[5][2])) < 0.001
	_expect(off_still and over and finishes and rocks_back, said)
	print(said)
	RenderAnim.roll_over = was[0]
	S.tick = was[1]
	f.state = was[2]
	f.tumbleT = was[3]
	f.slide = was[4]
	f.slideFeet = was[5]
	f.rot = was[6]
	f.hd = was[7]
	a._hd_limp = 0.0
	a._ro_on = false
	a._ro_ang = 0.0


func _sp_run(o: Dictionary) -> Dictionary:
	# the skid's own ground, whatever the trial switches say: one clean slide (on the plain ground a skid hops its own furrow, as sim/core/tools/skid_check.gd notes)
	var trench_was: bool = WorldTrench.on()
	var cut_was: bool = WorldCraters.globeCutOnly()
	WorldTrench.setOn(true)
	WorldCraters.setCutOnly(true)
	_sm(1, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(DT)
	var S: SimState = main.host.S
	S.staminaOn = bool(o.get("stamina", false))   # the prices are on for a run only when it asks, whatever data/fight/skid.json says (a control must not breathe)
	RenderAnim._fighters.clear()
	var was_on: bool = RenderAnim.slide_proud
	var was_brace: bool = RenderAnim.tumble_brace
	RenderAnim.slide_proud = bool(o.on)
	RenderAnim.tumble_brace = bool(o.get("brace", false))
	var calm_was: bool = RenderAnim.reduced_motion
	if o.has("calm"):
		RenderAnim.reduced_motion = bool(o.calm)
	var spun: float = 2.0
	var trunk_was: float = 0.0
	var trunk_beat: String = ""
	var was_un: bool = RenderAnim.slide_untouched
	RenderAnim.slide_untouched = bool(o.get("untouched", false))
	var was_ladder: bool = RenderAnim.slide_ladder
	RenderAnim.slide_ladder = o.has("skd")
	var was_over: bool = RenderAnim.slide_tumble
	var was_off: bool = RenderAnim.slide_takeoff
	RenderAnim.slide_tumble = o.has("over") and not bool(o.get("dead", false))   # `dead`: staged the same, the switch off (a control)
	RenderAnim.slide_takeoff = o.has("off") and not bool(o.get("dead", false))
	var was_rungs: bool = RenderAnim.slide_rungs
	RenderAnim.slide_rungs = bool(o.get("rungs", false))
	var all_was: bool = RenderAnim.slide_all
	RenderAnim.slide_all = bool(o.get("all", false))
	var who: int = int(o.get("who", 1))
	var f = S.fighters[who]
	var hd_was = f.hd
	if o.has("hd_phase"):   # staged as a pack body in that phase (6: beaten)
		f.hd = SimState.HordeBody.new()
		f.hd.kind = 1
		f.hd.phase = int(o.hd_phase)
	if S.staminaOn and f.stm == null:   # the match was made without the meter the sim reads once the prices are on
		f.stm = SimFlee.newMeter()
	var x0: float = 0.0
	while x0 < float(SimConst.NC) * SimConst.COL:
		var g: float = WorldTerrain.groundY(S, x0)
		if g > 40.0 and WorldWater.depthAt(S, x0) <= 0.0 and absf(WorldTerrain.groundY(S, x0 - 400.0) - g) < 20.0 and absf(WorldTerrain.groundY(S, x0 - 900.0) - g) < 40.0:
			break
		x0 += 100.0
	var face: float = 1.0
	S.fighters[1 - who].x = SimWrap.wrap(x0 + 900.0)
	f.hp = 1.0e9
	f.state = "launched"
	f.stateT = 0.0
	f.launchT = 1.0
	f.launchPower = 1.0
	f.launchBy = S.fighters[1 - who]
	f.aimB = -1
	f.stunTicks = 0
	f.slide = 0.0
	f.flightHits = 0
	f.x = x0
	f.y = WorldTerrain.groundY(S, x0) + 20.0
	f.z = 0.0
	f.vx = float(o.vx)
	f.vy = -500.0
	f.rot = 0.0
	f.spin = 0.0
	f.face = face
	var res := {"beats": [], "at": {}, "viol": 0, "nan": 0, "slid": 0, "brace": 0, "q": [], "hang": 0.0, "jump": 0.0, "ride": [], "stop": [], "join": 0.0, "hang_beat": "", "swung": 0, "sunk": 1.0e9, "turned": 0.0, "turned_at": "", "judged": 0, "xs": [], "flat_was": null, "flat_n": 0, "still": 0, "sg": {}, "seen": [], "hands": [], "pts": []}
	var was: Array = []
	var was_beat: String = ""
	var brace_under: float = float(AnimData.slide.claw_below)
	var held: int = 0
	var tilt_cap: float = float(AnimData.slide.max_deg)
	if bool(o.get("level", false)):
		AnimData.slide.max_deg = 0.0   # the shapes alone: the staged ground is rough, and the switches change it under the body
	if bool(o.get("hip", false)):
		AnimData.slide.claw_below = 600.0   # this staged ground has no slide fast enough to be on the hip when the fall ends at the data's own brace speed
	for t in range(220):
		if f.state == "launched" or f.state == "down":
			f.face = face
		if bool(o.get("from_hip", false)) and was_beat == "sprawl":
			AnimData.slide.claw_below = 1.0e9   # the brace is wanted while he is down on his hip and still sliding (a staged throw stops dead before the speed gets there)
		if bool(o.get("roll", false)) and f.slide > 0.0:
			f.rot = wrapf(float(f.rot) + 0.12, -PI, PI)   # a body that rolls while it still slides (a long slide's tumble)
		if bool(o.get("round", false)) and f.slide > 0.0:
			spun += 0.12
			f.rot = wrapf(spun, -PI, PI)   # right round, through the half turn (the sim eases a roll back, so the run keeps its own count)
			f.tumbleT = 30
		if held > 0 and f.slide > 0.0:
			f.slide = maxf(float(f.slide), 350.0)   # the ride is wanted on screen: this staged ground stops him just after the brace
			held -= 1
		if o.has("skd"):   # the sim's ways out, staged: {from tick: {open, fallT, stopT}}, a fall or a get-up counting down from where it starts
			var st: Dictionary = {"open": false, "dig": false, "fallT": 0, "stopT": 0, "no": false}
			for from in (o.skd as Dictionary):
				if t >= int(from):
					var row: Dictionary = o.skd[from]
					st.open = bool(row.get("open", false))
					st.dig = bool(row.get("dig", false))
					st.openOff = bool(row.get("openOff", false))
					st.tired = bool(row.get("tired", false))
					st.fallT = maxi(int(row.get("fallT", 0)) - (t - int(from)), 0)
					st.stopT = maxi(int(row.get("stopT", 0)) - (t - int(from)), 0)
			if o.has("off") and t >= int(o.off):   # a take-off from that tick (tick 1 of the sim's table): offT on the ground, then flyT through the climb
				var k: int = t - int(o.off) + 1
				st.offT = maxi(4 - k, 0)
				st.flyT = maxi(19 - k, 0) if k >= 4 else 0
				if o.has("cut") and k > int(o.cut):   # something else has him: the sim's counts drop to nothing
					st.offT = 0
					st.flyT = 0
			RenderAnim.fighter(S, f).skd_stage = st
		if o.has("nothing") and t == int(o.nothing):
			RenderAnim.fighter(S, f).on_let_go_nothing(S.tick + 1)
		# a tumble and a take-off, staged: `over` and `off` are the tick each starts (the sim's fields stand in for these); a take-off lifts the staged body as §2 has it
		if o.has("over"):
			var al: int = int(o.over)
			RenderAnim.fighter(S, f).over_stage = 0 if t < al else maxi(int(AnimData.slide.over_sim_ticks) - (t - al), 0)
		if o.has("off"):   # and the staged body lifted as §2 has it
			var gone: int = t - int(o.off)
			if gone >= 3:
				f.slide = 0.0
				f.vy = float(o.get("climb", 0.0))
				f.y = WorldWater.floorAt(S, f.x, f.z) + 150.0 * minf(float(gone - 3) / 9.0, 1.0)
		main.frame(DT)
		var a: AnimFighter = RenderAnim.fighter(S, f)
		var b: String = String(a.debug.get("sp_beat", ""))
		var now: Array = _sp_drawn(a, f)   # where the body's ends are on screen, from the fighter's own spot
		# the drawn trunk (hips to head) from one tick to the next, while one beat is all the way in and the body slides
		var all_in: float = float(AnimData.slide.weight) * (0.6 if RenderAnim.reduced_motion else 1.0)
		if b != "" and f.slide > 0.0 and float(a.debug.get("sp_w", 0.0)) >= all_in - 0.001:
			var trunk: float = ((now[0] as Vector2) - (now[5] as Vector2)).angle()
			if trunk_beat == b:
				var by: float = absf(rad_to_deg(wrapf(trunk - trunk_was, -PI, PI)))
				res.judged += 1
				if by > res.turned:
					res.turned = by
					res.turned_at = "%s at tick %d, roll %.0f" % [b, t, rad_to_deg(float(f.rot))]
			trunk_was = trunk
			trunk_beat = b
		else:
			trunk_beat = ""
		if b == "claw" and was_beat != "claw" and bool(o.get("ride", false)):
			held = 30
		if float(a.debug.get("sp_w", 0.0)) > 0.9 and f.y - WorldWater.floorAt(S, f.x, f.z) <= 1.0:
			if b == "ride" and f.slide > 0.0:
				res.ride.append(now)
				if was_beat in ["claw", "ride"]:
					for i in range(now.size()):
						res.join = maxf(res.join, (now[i] as Vector2).distance_to(was[i]))
			elif b == "stop" and f.state == "down":
				res.stop.append(now)
		if b == "claw" and (was_beat == "sprawl" or (res.swung > 0 and res.swung < 12)):   # the whole swing of the legs into the brace, not its first tick
			res.swung += 1
			for i in range(now.size()):
				res.jump = maxf(res.jump, (now[i] as Vector2).distance_to(was[i]))
			res.sunk = minf(res.sunk, minf((now[3] as Vector2).y, (now[4] as Vector2).y))
		if f.slide > 0.0 and b != "" and b != "turn" and float(a.debug.get("sp_w", 0.0)) > 0.9 and f.y - WorldWater.floorAt(S, f.x, f.z) <= 1.0:
			var low: float = 1.0e9
			for v in now:
				low = minf(low, (v as Vector2).y)
			if low > res.hang:
				res.hang = low
				res.hang_beat = "%s, turned %.0f deg" % [b, rad_to_deg(float(f.rot))]
		res.xs.append([f.x, f.y, f.slide, f.state])
		res.seen.append([t, b, float(f.slide)])
		if o.has("skd") and f.slide > 0.0 and f.state == "launched" and b != "":   # each hand's height over the ground he is drawn on
			var gq: Array[Quaternion] = AnimPose.identity_q()
			var gp := PackedVector3Array()
			gp.resize(AnimRig.N)
			AnimPose.fk(a.q, a.hips, gq, gp)
			var hs: Array = []
			for n in ["hand_r", "hand_l"]:
				var v: Vector3 = gp[AnimRig.index[n]] + a.root_off
				hs.append(v.y - a._ground_at(v.x))
			var head: Vector3 = gp[AnimRig.index["head"]] + a.root_off
			var apart: float = absf(gp[AnimRig.index["hand_r"]].x - gp[AnimRig.index["hand_l"]].x)
			res.hands.append([t, hs[0], hs[1], head.y - a._ground_at(head.x), apart])
		if b == "flat" and f.slide > 0.0:   # how still the flat shape is held: the head and the near forearm from one tick to the next
			var pair: Array = [a.q[AnimRig.index["head"]], a.q[AnimRig.index["neck"]], a.q[AnimRig.index["forearm_r"]]]
			if res.flat_was != null and t > 0:
				var moved: float = 0.0
				for i in range(pair.size()):
					moved = maxf(moved, rad_to_deg((pair[i] as Quaternion).angle_to(res.flat_was[i])))
				res.flat_n += 1
				res.still += 1 if moved < 0.25 else 0
			res.flat_was = pair
		for kind in ["kick", "catch", "lift", "big"]:
			res.sg[kind] = int(a.debug.get("sg_" + kind, 0))
		was = now
		was_beat = b
		if b != "" and (res.beats.is_empty() or res.beats.back() != b):
			res.beats.append(b)
		if f.slide > 0.0:
			res.slid += 1
		res.viol += AnimJoints.violations(a.q, a._rd.shape_key).size()
		for i in range(AnimRig.N):
			if is_nan(a.q[i].x) or is_nan(a.q[i].w):
				res.nan += 1
		res.brace = int(a.debug.get("tumble_brace", 0))
		res.q.append(a.q.duplicate())
		if o.has("over") or o.has("off") or o.has("pts"):   # every joint where it is drawn, over the ground under it, and the trunk's angle
			var pts: Dictionary = {}
			for j in ["head", "neck", "pelvis", "hand_r", "hand_l", "forearm_r", "forearm_l", "upper_arm_r", "upper_arm_l", "foot_r", "foot_l", "shin_r", "shin_l", "thigh_r", "thigh_l"]:
				if not AnimRig.index.has(j):
					continue
				var p3: Vector3 = a.socket(j)
				var v: Vector2 = Vector2((1.0 if a.vface >= 0.0 else -1.0) * p3.x, p3.y - FighterView.PIVOT_Y).rotated(-float(f.rot)) + Vector2(0.0, FighterView.PIVOT_Y)
				pts[j] = Vector2(v.x, f.y + v.y - WorldWater.floorAt(S, f.x + v.x, f.z))
			res.pts.append([t, pts, a.vface])
		if b != "" and f.slide > 0.0:
			if not res.at.has(b):
				res.at[b] = float(f.slide)
	WorldTrench.setOn(trench_was)
	WorldCraters.setCutOnly(cut_was)
	AnimData.slide.claw_below = brace_under
	AnimData.slide.max_deg = tilt_cap
	RenderAnim.slide_proud = was_on
	RenderAnim.tumble_brace = was_brace
	RenderAnim.reduced_motion = calm_was
	RenderAnim.slide_untouched = was_un
	RenderAnim.slide_ladder = was_ladder
	RenderAnim.slide_tumble = was_over
	RenderAnim.slide_takeoff = was_off
	RenderAnim.slide_rungs = was_rungs
	RenderAnim.slide_all = all_was
	f.hd = hd_was
	return res


## The skid's ladder on Simulation's contract: flat until a let-go would work, hands down on the way to the knee, back down when it closes, the fall only on its event.
func _test_slide_ladder() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var none: Dictionary = _sp_run({"on": true, "vx": -3000.0, "skd": {}})
	var opened: int = -1
	for row in none.seen:
		if opened < 0 and String(row[1]) == "flat" and float(row[2]) > 0.0:
			opened = int(row[0]) + 6
	if opened < 0:
		_expect(false, "the ladder: the staged throw never shows the flat shape %s" % str(none.beats))
		return
	var good: Dictionary = _sp_run({"on": true, "vx": -3000.0, "skd": {opened: {"open": true}, opened + 20: {"open": false}}})
	var fall: Dictionary = _sp_run({"on": true, "vx": -3000.0, "skd": {opened: {"fallT": 20}}})
	# digging in: both hands in the ground while it bites, over whatever he is doing; no hand near it otherwise
	var dug: Dictionary = _sp_run({"on": true, "vx": -3000.0, "skd": {opened: {"dig": true}, opened + 8: {"dig": true, "open": true}, opened + 20: {}}})
	var both: int = 0
	var span: int = 0
	for row in dug.hands:
		if int(row[0]) >= opened + 4 and int(row[0]) < opened + 20:
			span += 1
			both += 1 if float(row[1]) <= 2.0 and float(row[2]) <= 2.0 else 0
	# the dig is a shape of its own: hands apart, the head low while too fast to get up and well higher once a let-go would do it
	var apart: int = 0
	var low: Array = []
	var high: Array = []
	for row in dug.hands:
		var at: int = int(row[0]) - opened
		if at >= 4 and at < 20:
			apart += 1 if float(row[4]) >= 10.0 else 0
		if at >= 4 and at < 8:
			low.append(float(row[3]))
		if at >= 16 and at < 20:
			high.append(float(row[3]))
	var rise: float = 0.0
	if not low.is_empty() and not high.is_empty():
		rise = high.reduce(func(s, v): return s + v, 0.0) / high.size() - low.reduce(func(s, v): return s + v, 0.0) / low.size()
	print("the dig: hands apart on %d of %d ticks, the head %.0f units higher once it is open" % [apart, span, rise])
	if apart * 10 < span * 8:
		bad.append("digging, the hands are apart on only %d of %d ticks" % [apart, span])
	if rise < 8.0:
		bad.append("the dig's head rises only %.0f units when a let-go opens" % rise)
	var touching: int = 0
	for row in none.hands + good.hands:
		touching += 1 if float(row[1]) < 3.0 or float(row[2]) < 3.0 else 0
	print("the ladder: nothing open %s; open then close %s; a wrong let-go %s; digging, both hands in on %d of %d ticks; not digging, a hand at the ground on %d of %d" % [str(none.beats), str(good.beats), str(fall.beats), both, span, touching, none.hands.size() + good.hands.size()])
	if span < 8 or both * 10 < span * 8:
		bad.append("digging, both hands are in the ground on only %d of %d ticks" % [both, span])
	if touching * 20 > none.hands.size() + good.hands.size():
		bad.append("not digging, a hand is at the ground on %d of %d ticks" % [touching, none.hands.size() + good.hands.size()])
	for b in ["claw", "turn", "stand", "pitch"]:
		if b in none.beats and none.seen.any(func(r): return String(r[1]) == b and float(r[2]) > 0.0):
			bad.append("with nothing open it plays \"%s\" while sliding" % b)
	if not ("claw" in good.beats):
		bad.append("open does not take him to the knee")
	if good.beats.find("claw") >= 0 and good.beats.find("flat", good.beats.find("claw")) < 0:
		bad.append("close does not put him back down")
	for b in ["stand", "pitch", "sprawl"]:
		if b in good.beats:
			bad.append("\"%s\" without a fall" % b)
		if not (b in fall.beats):
			bad.append("the fall never shows \"%s\"" % b)
	# the fall is seen whole: down on the ground by 18 ticks after the let-go, early in a skid and late in one (docs/design/the-skid.md)
	for from in [opened, opened + 14]:
		var one: Dictionary = fall if from == opened else _sp_run({"on": true, "vx": -3000.0, "skd": {from: {"fallT": 20}}})
		var down: int = -1
		for row in one.seen:
			if down < 0 and int(row[0]) >= from and String(row[1]) == "sprawl":
				down = int(row[0]) - from
		if down < 0 or down + int(AnimData.slide.blend_ticks) > 18:
			bad.append("a fall from tick %d is not down by 18 ticks (the last shape starts at %d)" % [from, down])
	var wave: Dictionary = _sp_run({"on": true, "vx": -3000.0, "skd": {}, "nothing": opened})
	var moved: int = 0
	var late: int = 0
	var arm: int = AnimRig.index["upper_arm_r"]
	for t in range(mini(wave.q.size(), none.q.size())):
		if rad_to_deg((wave.q[t][arm] as Quaternion).angle_to(none.q[t][arm])) > 15.0:
			if t - opened >= 0 and t - opened <= 8:
				moved += 1
			elif t - opened > 12:
				late += 1
	if moved < 3 or late > 0:
		bad.append("a let-go that does nothing shows the hand on %d ticks, and %d long after" % [moved, late])
	for res in [none, good, fall, wave, dug]:
		if res.viol > 0 or res.nan > 0:
			bad.append("%d joint violations, %d not-a-number" % [res.viol, res.nan])
			break
	if good.xs != none.xs or fall.xs != none.xs or wave.xs != none.xs or dug.xs != none.xs:
		bad.append("the ladder moved the fighter in the sim")
	_expect(bad.is_empty(), "the ladder (flat until open, hands on the way to the knee, down on close, the fall on its event only, the sim untouched) %s" % str(bad))


## The skid nobody answers (docs/animation/skid-untouched.md): no try and no fall, the ground moves the body, and the sim is left alone.
func _test_slide_ground() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var G: Dictionary = AnimData.slide.ground
	var kick: float = float(G.kick)
	var base: Dictionary = _sp_run({"on": true, "vx": -3000.0})
	var un: Dictionary = _sp_run({"on": true, "untouched": true, "vx": -3000.0})
	G.kick = 1.0   # every bend of this staged ground answered, big or small: that the three answers are drawn and stay in the joints' range
	var catch_was: float = float(G.catch)
	G.catch = 2.0
	var all: Dictionary = _sp_run({"on": true, "untouched": true, "vx": -3000.0})
	G.kick = kick
	G.catch = catch_was
	print("untouched skid: beats %s (with the try: %s); the flat shape still %d of %d ticks (%d of %d without); answers on this ground %s, with every bend answered %s" % [str(un.beats), str(base.beats), un.still, un.flat_n, base.still, base.flat_n, str(un.sg), str(all.sg)])
	for b in ["turn", "stand", "pitch", "sprawl"]:
		if b in un.beats:
			bad.append("the untouched skid plays \"%s\"" % b)
	for b in ["flat", "claw"]:
		if not (b in un.beats):
			bad.append("the untouched skid never shows \"%s\"" % b)
	if not ("turn" in base.beats):
		bad.append("control: with the switch off the try is gone too")
	if un.flat_n < 12 or un.still * 4 > un.flat_n:
		bad.append("the flat shape is still for %d of %d ticks" % [un.still, un.flat_n])
	if int(all.sg.get("kick", 0)) < 1 or int(all.sg.get("big", 0)) != 1:
		bad.append("no kick, or not exactly one big answer in the skid, with every bend answered: %s" % str(all.sg))
	if int(base.sg.get("kick", 0)) + int(base.sg.get("catch", 0)) + int(base.sg.get("lift", 0)) + int(base.sg.get("big", 0)) != 0:
		bad.append("control: the ground answered with the switch off")
	for res in [un, all]:
		if res.viol > 0 or res.nan > 0:
			bad.append("%d joint limit breaks and %d bad numbers" % [res.viol, res.nan])
		if str(res.xs) != str(base.xs):
			bad.append("the sim's fighter moved differently with the switch on")
	_expect(bad.is_empty(), "the skid nobody answers (no try or fall, the ground jolts him, the flat shape not held still, the sim untouched) %s" % str(bad))


## The trunk's angle from the pelvis to the neck, degrees, at a staged tick.
func _trunk(row: Array) -> float:
	var d: Vector2 = (row[1].neck as Vector2) - (row[1].pelvis as Vector2)
	return rad_to_deg(atan2(d.y, d.x))


func _test_slide_tumble() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var C: Dictionary = AnimData.slide
	var at: int = 6
	var n: int = int(C.over_ticks)
	var live: Dictionary = _sp_run({"on": true, "vx": -4500.0, "over": at, "skd": {}})
	var dead: Dictionary = _sp_run({"on": true, "vx": -4500.0, "over": at, "skd": {}, "dead": true})
	var turned: float = 0.0
	var control: float = 0.0
	var sunk: float = 0.0
	var worst: String = ""
	var near: int = 0
	var seen: int = 0
	for res in [live, dead]:   # over the head: the trunk has gone half round by the tick the legs come down
		var sum: float = 0.0
		for i in range(1, res.pts.size()):
			var k: int = int(res.pts[i][0])
			if k <= at or k > at + 13:
				continue
			sum += wrapf(_trunk(res.pts[i]) - _trunk(res.pts[i - 1]), -180.0, 180.0)
		if res == live:
			turned = sum
		else:
			control = sum
	# off the boots: they land, the hips and head stay down, and it ends lying as it would have
	var boots: float = 1.0e9
	var head: float = -1.0e9
	var off_end: float = 180.0
	for i in range(live.pts.size()):
		var k: int = int(live.pts[i][0]) - at
		var pts: Dictionary = live.pts[i][1]
		if k >= 15 and k <= 19:
			boots = minf(boots, minf((pts.foot_r as Vector2).y, (pts.foot_l as Vector2).y))
		if k >= 18 and k <= n:   # not standing: how far the head gets over the hips (an upright sit is 34 and more)
			head = maxf(head, (pts.head as Vector2).y - (pts.pelvis as Vector2).y)
		if k == n:
			off_end = absf(wrapf(_trunk(live.pts[i]) - _trunk(dead.pts[i]), -180.0, 180.0))
	# the lowest part over the ground, on the ticks where the staged ground does not bury the switch-off body by itself
	var lowest := func(pts: Dictionary) -> Array:
		var low: float = 1.0e9
		var who: String = ""
		for k in AnimFighter._SEAT:
			if pts.has(k) and (pts[k] as Vector2).y - float(AnimFighter._SEAT[k]) < low:
				low = (pts[k] as Vector2).y - float(AnimFighter._SEAT[k])
				who = k
		return [low, who]
	for i in range(live.pts.size()):
		var k: int = int(live.pts[i][0])
		if k < at + 1 or k >= at + n or (lowest.call(dead.pts[i][1])[0] as float) < -8.0:
			continue
		var low: Array = lowest.call(live.pts[i][1])
		if float(low[0]) < sunk:
			sunk = float(low[0])
			worst = "%s at tick %d" % [low[1], k]
		seen += 1
		near += 1 if float(low[0]) <= 18.0 else 0
	print("the tumble: the trunk goes %.0f degrees over (%.0f with the switch off), the boots come to %.0f units, after them the head is at most %.0f over the hips, it ends %.0f degrees from the control; the lowest part is %.0f units under the ground at worst (%s) and within 18 of it on %d of %d judged ticks" % [turned, control, boots, head, off_end, -sunk, worst, near, seen])
	if absf(absf(turned - control) - 180.0) > 40.0 or absf(control) > 90.0:
		bad.append("not half over by the boots (%.0f, %.0f with the switch off)" % [turned, control])
	if boots > 12.0:
		bad.append("the boots never come down (%.0f)" % boots)
	if head > 28.0:
		bad.append("it stands up off the boots (the head %.0f over the hips)" % head)
	if off_end > 30.0:
		bad.append("it does not end lying as it would have (%.0f degrees off)" % off_end)
	if sunk < -8.0:
		bad.append("a part of the body goes %.0f units under the ground" % -sunk)
	if seen < n * 2 / 3 or near * 10 < seen * 7:
		bad.append("the body floats or too few ticks were judged: near the ground on %d of %d" % [near, seen])
	if live.viol > 0 or live.nan > 0:
		bad.append("%d joint limit breaks and %d bad numbers" % [live.viol, live.nan])
	if str(live.xs) != str(dead.xs):
		bad.append("the sim's fighter moved differently with the switch on")
	_expect(bad.is_empty(), "the tumble partway (over the head, a second hit on the boots, round flat on to the back, the sim untouched) %s" % str(bad))


## §4's other two states while LT has hold ("can take off": up on straight arms; "too tired": on their face), and the hard breath when stamina is paid.
func _test_slide_rungs() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var at: int = 12
	var runs: Dictionary = {}
	for way in ["plain", "ready", "spent", "off"]:
		var row: Dictionary = {"dig": true, "openOff": way == "ready" or way == "off", "tired": way == "spent"}
		runs[way] = _sp_run({"on": true, "vx": -4500.0, "skd": {0: {"dig": true}, at: row}, "rungs": way != "off", "pts": true})
	var up := {}
	for way in runs:   # the trunk's angle off the ground, hips to neck, which is what the eye reads at the game's size
		var sum: float = 0.0
		var n_: int = 0
		for r in runs[way].pts:
			if int(r[0]) >= at + 4 and int(r[0]) < at + 14:
				var d_: Vector2 = (r[1].neck as Vector2) - (r[1].pelvis as Vector2)
				sum += rad_to_deg(atan2(d_.y, absf(d_.x)))
				n_ += 1
		up[way] = sum / maxi(n_, 1)
		if n_ < 6:
			bad.append("too few ticks of \"%s\" to judge (%d)" % [way, n_])
	# the breath: the same get-up with the prices on and off
	var free_: Dictionary = _sp_run({"on": true, "vx": -3000.0, "skd": {at: {"open": true}, at + 10: {"stopT": 12}}, "rungs": true, "pts": true})
	var paid: Dictionary = _sp_run({"on": true, "vx": -3000.0, "skd": {at: {"open": true}, at + 10: {"stopT": 12}}, "rungs": true, "pts": true, "stamina": true})   # the match's own switch, as a real one has it
	var neck: int = AnimRig.index["neck"]
	var chest: int = AnimRig.index["spine_2"]
	var breathed: float = 0.0
	var after: float = 0.0
	for i in range(mini(free_.q.size(), paid.q.size())):
		var d: float = rad_to_deg(maxf((free_.q[i][neck] as Quaternion).angle_to(paid.q[i][neck]), (free_.q[i][chest] as Quaternion).angle_to(paid.q[i][chest])))
		if i >= at + 10 and i < at + 50:
			breathed = maxf(breathed, d)
		elif i >= at + 55:
			after = maxf(after, d)
	var slump: float = 0.0   # and it goes the right way: the head ends up lower than on the free get-up
	for i in range(mini(free_.pts.size(), paid.pts.size())):
		var k: int = int(paid.pts[i][0]) - (at + 10)
		if k >= 16 and k <= 32:
			slump = minf(slump, (paid.pts[i][1].head as Vector2).y - (free_.pts[i][1].head as Vector2).y)
	if slump > -3.0:
		bad.append("the paid breath does not drop the head (%.0f units)" % slump)
	print("the paid breath drops the head %.0f units" % -slump)
	print("the states, the trunk off the ground: digging %.0f deg, can take off %.0f, too tired %.0f (switch off %.0f); the paid breath bends the body %.0f degrees at most and %.0f after it" % [up.plain, up.ready, up.spent, up.off, breathed, after])
	if up.ready - up.spent < 35.0:
		bad.append("can take off and too tired are only %.0f degrees apart" % (up.ready - up.spent))
	if up.ready - up.plain < 12.0:
		bad.append("can take off raises the trunk only %.0f degrees over the dig" % (up.ready - up.plain))
	if up.plain - up.spent < 8.0:
		bad.append("too tired lowers the trunk only %.0f degrees under the dig" % (up.plain - up.spent))
	if absf(up.off - up.plain) > 2.0:
		bad.append("control: with the switch off the states still show (%.0f, %.0f)" % [up.off, up.plain])
	if breathed < 10.0 or after > 2.0:
		bad.append("the paid breath: %.0f degrees at most, %.0f after it" % [breathed, after])
	for way in runs:
		if runs[way].viol > 0 or runs[way].nan > 0:
			bad.append("\"%s\": %d joint limit breaks and %d bad numbers" % [way, runs[way].viol, runs[way].nan])
		if str(runs[way].xs) != str(runs.off.xs):
			bad.append("the sim's fighter moved differently in \"%s\"" % way)
	_expect(bad.is_empty(), "the skid's two other states and the paid breath (chest up, on their face, the shoulders drop; off with the switch; the sim untouched) %s" % str(bad))


func _test_slide_takeoff() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var at: int = 14
	var live: Dictionary = _sp_run({"on": true, "vx": -3000.0, "off": at, "skd": {}})
	var dead: Dictionary = _sp_run({"on": true, "vx": -3000.0, "off": at, "skd": {}, "dead": true})
	var planted: float = 1.0e9
	var long: float = 0.0
	var differ: float = 0.0
	for i in range(live.pts.size()):
		var k: int = int(live.pts[i][0]) - at
		var p: Dictionary = live.pts[i][1]
		if k >= 1 and k <= 3:
			planted = minf(planted, minf((p.foot_r as Vector2).y, (p.foot_l as Vector2).y))
		if k >= 7 and k <= 12:
			var foot: Vector2 = ((p.foot_r as Vector2) + (p.foot_l as Vector2)) * 0.5
			long = maxf(long, foot.distance_to(p.head))
		if k >= 2 and k <= 12:
			differ = maxf(differ, ((p.head as Vector2) - (p.pelvis as Vector2)).distance_to((dead.pts[i][1].head as Vector2) - (dead.pts[i][1].pelvis as Vector2)))
	print("the take-off: a boot %.0f units up at its lowest as it loads; %.0f units from head to boots on the way up; the body %.0f units from its shape with the switch off" % [planted, long, differ])
	if planted > 10.0:
		bad.append("it does not load on its boots (%.0f units up)" % planted)
	if long < 48.0:
		bad.append("on the way up it is not one long line (%.0f units from head to boots)" % long)
	if differ < 10.0:
		bad.append("control: it draws as with the switch off")
	if live.viol > 0 or live.nan > 0:
		bad.append("%d joint limit breaks and %d bad numbers" % [live.viol, live.nan])
	if str(live.xs) != str(dead.xs):
		bad.append("the sim's fighter moved differently with the switch on")
	# a low take-off lies flatter than a steep one
	var trunk: Dictionary = {}
	for climb in [2000.0, -600.0]:
		var res: Dictionary = _sp_run({"on": true, "vx": -3000.0, "off": at, "skd": {}, "climb": climb})
		for row in res.pts:
			if int(row[0]) == at + 10:
				trunk[climb] = _trunk(row)
		if res.viol > 0 or res.nan > 0:
			bad.append("%d joint limit breaks and %d bad numbers climbing at %.0f" % [res.viol, res.nan, climb])
	var flatter: float = absf(wrapf(float(trunk.get(-600.0, 0.0)) - float(trunk.get(2000.0, 0.0)), -180.0, 180.0))
	# cut short on the ground and in the air: eased out, no joint jumping further in a tick than the take-off itself moves one
	var jump := func(res: Dictionary, first: int, last: int) -> float:
		var most: float = 0.0
		for i in range(1, res.pts.size()):
			var k: int = int(res.pts[i][0]) - at
			if k < first or k > last:
				continue
			var a: Dictionary = res.pts[i - 1][1]
			var b: Dictionary = res.pts[i][1]
			for n in b:
				most = maxf(most, ((b[n] as Vector2) - (b.pelvis as Vector2)).distance_to((a[n] as Vector2) - (a.pelvis as Vector2)))
		return most
	var whole: float = jump.call(live, 1, 16)
	var cuts: Array = []
	for cut in [2, 9]:   # measured from the tick it is cut
		var res: Dictionary = _sp_run({"on": true, "vx": -3000.0, "off": at, "skd": {}, "cut": cut})
		cuts.append(jump.call(res, cut, cut + 8))
		if res.viol > 0 or res.nan > 0:
			bad.append("%d joint limit breaks and %d bad numbers cut at tick %d" % [res.viol, res.nan, cut])
	print("the take-off: the trunk lies %.0f degrees flatter on a low climb; the furthest a joint moves in a tick is %.1f units whole, %.1f and %.1f cut short on the ground and in the air" % [flatter, whole, cuts[0], cuts[1]])
	if flatter < 10.0:
		bad.append("a low take-off draws like a steep one (%.0f degrees apart)" % flatter)
	if maxf(cuts[0], cuts[1]) > 22.0:
		bad.append("cut short, it snaps (%.1f and %.1f units in a tick, %.1f whole)" % [cuts[0], cuts[1], whole])
	_expect(bad.is_empty(), "the take-off from a skid (loads on its boots, then one long leaning line, the sim untouched) %s" % str(bad))


func _test_slide_proud() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var on: Dictionary = _sp_run({"on": true, "vx": -3000.0})
	var off: Dictionary = _sp_run({"on": false, "vx": -3000.0})
	var short: Dictionary = _sp_run({"on": true, "vx": -1100.0})
	var fwd: Dictionary = _sp_run({"on": true, "vx": 3000.0})
	var other: Dictionary = _sp_run({"on": true, "vx": -3000.0, "who": 0})
	var br: Dictionary = _sp_run({"on": false, "brace": true, "vx": -3000.0})
	var fast: Array = [_sp_run({"on": true, "vx": -4500.0}), _sp_run({"on": true, "vx": -6000.0}), _sp_run({"on": true, "vx": -3000.0, "hip": true})]
	var spr: bool = false
	for res in [on] + fast:
		print("proud slide: beats %s, first speed seen in each %s" % [str(res.beats), str(res.at)])
		spr = spr or res.beats.has("sprawl")
		if res.at.has("claw") and float(res.at.claw) >= float(AnimData.slide.claw_below):
			bad.append("the brace came in too fast: %d" % int(res.at.claw))
		if res.beats.has("claw") and not res.at.has("claw"):
			bad.append("the brace came only after the body had stopped")
	if not spr:
		bad.append("no staged slide played the sprawl")
	# which staged speed gets down on its hip depends on the ground the switches leave, so take the fastest one that does
	var hip_vx: float = -3000.0
	if fast[0].beats.has("sprawl"):
		hip_vx = -4500.0
	if fast[1].beats.has("sprawl"):
		hip_vx = -6000.0
	var rolled: Dictionary = _sp_run({"on": true, "vx": hip_vx, "hip": true, "roll": true, "level": true})
	var slow: Dictionary = _sp_run({"on": true, "vx": hip_vx, "hip": true, "from_hip": true, "level": true})
	var jump: float = float(slow.jump)
	print("proud slide: rolling, the lowest end of the body hangs %.1f units at most; from the hip into the brace (beats %s) the furthest end moves %.1f in a tick, the lower foot reaches %.1f" % [rolled.hang, str(slow.beats), jump, slow.sunk])
	# the ride is one low stance on both feet (no steps), and the stop is a knee and a hand; the head stays toward the thrower (ends: head, hands, feet, pelvis;
	# heights are over the body's own spot, the ground's tilt left out)
	var ridden: Dictionary = _sp_run({"on": true, "vx": -3000.0, "ride": true, "level": true})
	var high: float = 0.0
	var narrow: float = 1.0e9
	var lead: float = 1.0e9
	var buried: float = 1.0e9
	for at in ridden.ride:
		high = maxf(high, (at[5] as Vector2).y)
		narrow = minf(narrow, absf((at[3] as Vector2).x - (at[4] as Vector2).x))
		lead = minf(lead, (at[0] as Vector2).x - (at[5] as Vector2).x)
		for k in range(1, 5):
			buried = minf(buried, (at[k] as Vector2).y)
	var stop_high: float = 0.0
	var stop_hand: float = 1.0e9
	if not ridden.stop.is_empty():
		var at: Array = ridden.stop.back()
		stop_high = (at[5] as Vector2).y
		stop_hand = minf((at[1] as Vector2).y, (at[2] as Vector2).y)
		lead = minf(lead, (at[0] as Vector2).x - (at[5] as Vector2).x)
		for k in range(1, 5):
			buried = minf(buried, (at[k] as Vector2).y)
	print("proud slide: ride %d ticks, hips %.1f up at most, feet %.1f apart at least, the furthest end moves %.1f in a tick; stop %d ticks, hips %.1f, lower hand %.1f; head ahead of the hips by %.1f at least; the lowest hand or foot %.1f (beats %s)" % [ridden.ride.size(), high, narrow, ridden.join, ridden.stop.size(), stop_high, stop_hand, lead, buried, str(ridden.beats)])
	if ridden.ride.size() < 10 or high > 28.0 or narrow < 28.0:
		bad.append("the ride is not one low wide stance (%d ticks, hips %.0f, feet %.0f apart)" % [ridden.ride.size(), high, narrow])
	if float(ridden.join) > 8.0:
		bad.append("the brace into the ride moves %.0f units in a tick" % ridden.join)
	if ridden.stop.is_empty() or stop_high > 26.0 or stop_hand > 14.0 or ridden.beats.back() != "stop":
		bad.append("the stop is not a knee and a hand (hips %.0f, hand %.0f, beats %s)" % [stop_high, stop_hand, str(ridden.beats)])
	if lead < 0.0:
		bad.append("the head is not toward the thrower from the ride to the stop (%.0f)" % lead)
	if buried < -8.0:
		bad.append("a hand or foot is %.0f units under the body's ground in the ride or the stop" % -buried)
	if float(rolled.hang) > 20.0:
		bad.append("a rolling body hangs %.0f units over the ground (%s)" % [rolled.hang, rolled.hang_beat])
	# the staged slide holds the body to the ground only with the trench (data/biomes/trench.json, off outside the trial switches): without it the body leaves the ground at full speed, and the two judgements that need it down are skipped
	var ploughs: bool = WorldTrench.on()
	if not ploughs:
		print("proud slide: SKIPPED, the trench is off (data/biomes/trench.json): the brace from the hip, and how late the body gets up")
	if jump <= 0.0 and ploughs:
		bad.append("the brace from the hip was not staged")
	elif jump > 32.0:
		bad.append("the brace is a jump of %.0f units in one tick" % jump)
	if jump > 0.0 and float(slow.sunk) < -8.0:
		bad.append("a leg goes %.0f units under the ground on its way into the brace" % -float(slow.sunk))
	var line: String = "long %s (%d sliding ticks) | short %s | face first %s | other fighter %s | braces from the staged landing %d" % [str(on.beats), int(on.slid), str(short.beats), str(fwd.beats), str(other.beats), int(br.brace)]
	print("proud slide: " + line)
	if int(on.slid) < 20:
		bad.append("the long slide was not staged")
	if not (on.beats.has("flat") and on.beats.has("turn") and on.beats.has("stand") and on.beats.has("claw") and on.beats.has("stop")) or on.beats.has("short"):
		bad.append("the long slide did not play its beats: %s" % str(on.beats))
	# he ploughs on his back while the ground passes fast: nothing gets him up until about half the touch's speed, and a hop taken while still that fast lands him flat again
	for res in ([on] + fast if ploughs else []):
		for up in ["turn", "stand"]:
			if res.at.has(up) and res.at.has("flat") and float(res.at[up]) > 0.6 * float(res.at.flat):
				bad.append("up (%s) at %d of a slide that began at %d" % [up, int(res.at[up]), int(res.at.flat)])
	if not short.beats.has("short"):
		bad.append("the short slide has no shape of its own: %s" % str(short.beats))
	if not fwd.beats.is_empty() or not other.beats.is_empty() or not off.beats.is_empty():
		bad.append("it played where it should not")
	if int(on.nan) > 0 or int(on.viol) > int(off.viol):
		bad.append("nan %d, joint violations %d against %d without" % [int(on.nan), int(on.viol), int(off.viol)])
	# the brace of a skid that became a tumble, on the read itself: the staged landings reach their tumble by a `land`, which braces already
	var bf = main.host.S.fighters[1]
	var ba: AnimFighter = RenderAnim.fighter(main.host.S, bf)
	ba._gc_hold_t0 = -1.0
	ba._tb_was = false
	ba.debug.erase("tumble_brace")
	bf.state = "launched"
	bf.tumbleT = 3
	bf.slide = 500.0
	ba._tumble_brace_read(bf, 10.0)
	ba._tumble_brace_read(bf, 10.02)
	if int(ba.debug.get("tumble_brace", 0)) != 1 or ba._gc_hold_w <= 0.0:
		bad.append("a skid that became a tumble did not brace once")
	# back on the ground from a hop: still fast, he lands flat again in the cut; slow, the turn stays (the landing is read straight, the sim gives no hop to order)
	var landed: Array = []
	var was_proud: bool = RenderAnim.slide_proud
	RenderAnim.slide_proud = true
	for speed in [2500.0, 900.0]:
		ba._sp_beat = "turn"
		ba._sp_was = true
		ba._sp_on = false
		ba._sp_v0 = 3000.0
		ba._sp_touch = 3000.0
		ba._sp_dir = -1.0
		ba._sp_gap = 8.0
		ba._sp_bt = main.host.S.T
		bf.slide = speed
		bf.slideFeet = false
		bf.embedT = 0
		bf.y = WorldWater.floorAt(main.host.S, bf.x, bf.z)
		ba._slide_layer(main.host.S, bf, 1.0 / 60.0)
		landed.append(ba._sp_beat)
	RenderAnim.slide_proud = was_proud
	if landed != ["flat", "turn"]:
		bad.append("a landing from a hop gave %s, not flat while fast and the turn once slow" % str(landed))
	# the switches follow the data (what a trial build turns on) and stay off without it; the command line is checked by hand, a run can't give its own
	var kept: Array = [RenderAnim.slide_proud, RenderAnim.tumble_brace]
	RenderAnim.slide_proud = false
	RenderAnim.tumble_brace = false
	RenderAnim.slide_switches({})
	RenderAnim.slide_switches({"enabled": false, "tumbleBrace": false})
	if RenderAnim.slide_proud or RenderAnim.tumble_brace:
		bad.append("a switch came on with its data key off")
	RenderAnim.slide_switches({"enabled": true})
	if not RenderAnim.slide_proud or RenderAnim.tumble_brace:
		bad.append("`enabled` alone did not turn on the slide alone")
	RenderAnim.slide_switches({"tumbleBrace": true})
	if not RenderAnim.tumble_brace:
		bad.append("`tumbleBrace` did not turn on the brace")
	RenderAnim.slide_proud = kept[0]
	RenderAnim.tumble_brace = kept[1]
	# rolled right round while it slides, with Reduced motion off and on: the beat takes the whole roll out, so the drawn body never turns over from one tick to the next
	for calm in [false, true]:
		var round_: Dictionary = _sp_run({"on": true, "brace": true, "vx": -4500.0, "round": true, "ride": true, "level": true, "calm": calm})
		var setting: String = "on" if calm else "off"
		print("proud slide: rolled right round with Reduced motion %s, the drawn trunk turns %.0f degrees in a tick at most over %d ticks (%s)" % [setting, round_.turned, round_.judged, round_.turned_at])
		if round_.judged < 12:
			bad.append("the rolled slide with Reduced motion %s was judged on %d ticks only" % [setting, round_.judged])
		if float(round_.turned) > 45.0:   # mended, 29 at most; without the mend, 63 in the full trial state and 144 without it
			bad.append("rolled while it slides with Reduced motion %s, the body turns %.0f degrees in one tick (%s)" % [setting, round_.turned, round_.turned_at])
	_expect(bad.is_empty(), "the proud slide %s" % str(bad))


func _wb_run(o: Dictionary) -> Dictionary:
	var pile: bool = bool(o.get("pile", false))   # a Pile-On: the pack is in the match
	_sm(7 if pile else 1, {"p1": false, "p2": false}, {"horde": true, "juggle": true} if pile else null)
	for i in range(200 if pile else 10):
		main.frame(DT)
	var S: SimState = main.host.S
	RenderAnim._fighters.clear()
	S.meetOn = bool(o.get("meet", true))
	S.wallsOn = false   # the next copy's pairing: the meeting on, solid walls off
	RenderAnim.wall_body = bool(o.get("on", true))
	var lim: float = float(WorldBrunt.cfg().powerLowTowerMaxH)
	var b = null
	for x in S.buildings:
		var house: bool = WorldBrunt.isHouse(x)
		var kind: String = String(o.b)
		if x.alive and int(x.row) == 1 and ((kind == "house" and house) or (kind == "low" and not house and x.h < lim and x.floors >= WorldBrunt.FLOORS_MIN) or (kind == "tall" and not house and x.h >= lim)):
			b = x
			break
	var res := {"ok": b != null, "hit": -1, "kind": "", "behind": false, "w": [], "brace": [], "ang": [], "pose": [], "viol": 0, "nan": 0, "hits": 0, "fh": [], "roofs": 0}
	if b == null:
		RenderAnim.wall_body = true
		return res
	var f = S.fighters[0]
	var how: String = String(o.get("how", "launch"))
	if how == "juggle":   # a broken pack body, sent by the juggle
		f = null
		for k in range(2, S.fighters.size()):
			var g = S.fighters[k]
			if not g.out and g.hd != null and g.hd.kind != 0 and (g.hd.phase == 1 or g.hd.phase == 2):
				f = g
				break
		if f == null:
			res.ok = false
			RenderAnim.wall_body = true
			return res
	f.hp = 1.0e9
	f.state = "launched"
	f.stateT = 0.0
	f.launchT = 1.0
	f.launchPower = 1.0
	f.launchBy = S.fighters[1]
	f.aimB = -1
	f.stunTicks = 0
	f.wallZ = 0
	f.slide = 0.0
	f.splashed = PackedInt32Array()
	f.flightHits = 0
	f.x = SimWrap.wrap(b.x - 0.5 * b.w - float(o.get("from", 80.0)))
	f.y = WorldStructures.baseY(S, b) + float(o.k) * float(b.h)
	f.z = b.z
	f.vx = float(o.vx)
	f.vy = float(o.vy)
	f.spin = 7.0
	f.rot = 0.0
	f.face = float(o.get("face", -1.0))
	S.fighters[1].x = SimWrap.wrap(f.x - 900.0)
	if how == "juggle" and not SimJuggle.send(S, f, float(o.vx), float(o.vy), 0.0, {"by": S.fighters[0]}):
		res.ok = false
		RenderAnim.wall_body = true
		return res
	if how == "dash" or how == "send":   # a rush through where the building stands: his own dash meets nothing; the same rush marked as a blow's send does
		f.state = "free"
		f.vx = 0.0
		f.vy = 0.0
		var r := SimState.Rush.new()
		r.px = SimWrap.wrap(b.x + 200.0)
		r.py = f.y
		r.pz = f.z
		r.end = S.T + 0.3
		if how == "send":
			r.set("send", true)
		f.rush = r
	var met: int = int(RenderAnim.fighter(S, f).debug.get("wall_hits", 0))
	for t in range(110):
		if int(res.hit) < 0 and f.state == "launched":
			f.z = b.z   # his flight's drift back to the fight line would take him past the row before he got there
		main.frame(DT)
		var a: AnimFighter = RenderAnim.fighter(S, f)
		if int(res.hit) < 0 and int(a.debug.get("wall_hits", 0)) > met:
			res.hit = t
			if bool(o.get("knocked", false)):   # held there by a blow that was no launch: the sim's state is not "launched"
				f.state = "free"
		var hd: Vector3 = a.socket("head")
		var pel: Vector3 = a.socket("pelvis")
		var v := Vector2((hd.x - pel.x) * (-1.0 if a.vface < 0.0 else 1.0), hd.y - pel.y).rotated(-float(f.rot))
		res.ang.append(rad_to_deg(v.angle()))
		res.w.append(float(a.debug.get("wall_w", 0.0)))
		if float(a.debug.get("wall_roof", 0.0)) > 0.0:
			res.roofs += 1
		res.brace.append(float(a.debug.get("wall_brace", 0.0)))
		res.pose.append(a.q.duplicate())
		res.fh.append(int(f.flightHits))
		res.viol += AnimJoints.violations(a.q, a._rd.shape_key).size()
		for i in range(AnimRig.N):
			if is_nan(a.q[i].x) or is_nan(a.q[i].w):
				res.nan += 1
		if String(res.kind) == "":   # the first meeting is the one staged (a body can come to a second building after it)
			res.kind = String(a.debug.get("wall_kind", ""))
			res.behind = bool(a.debug.get("wall_behind", false))
		res.hits = int(a.debug.get("wall_hits", 0))
	RenderAnim.wall_body = true
	S.meetOn = false
	return res


func _wb_apart(a: Dictionary, b: Dictionary, t: int) -> float:
	var sum: float = 0.0
	for i in range(AnimRig.N):
		sum += rad_to_deg((a.pose[t][i] as Quaternion).angle_to(b.pose[t][i]))
	return sum


func _test_wall_body() -> void:
	AnimData.load_every_wave()
	var was: bool = RenderAnim.wall_body
	var bad: Array = []
	var seen: Array = []
	var cases := {
		"embed": {"b": "low", "vx": 1800.0, "vy": 200.0, "k": 0.35},
		"bounce": {"b": "tall", "vx": 1400.0, "vy": 200.0, "k": 0.3},
		"through": {"b": "house", "vx": 3000.0, "vy": 100.0, "k": 0.5},
		"stop": {"b": "tall", "vx": 700.0, "vy": 100.0, "k": 0.3},
	}
	for kind in cases:
		var on: Dictionary = _wb_run(cases[kind])
		var off_o: Dictionary = (cases[kind] as Dictionary).duplicate()
		off_o["on"] = false
		var off: Dictionary = _wb_run(off_o)
		if not bool(on.ok) or int(on.hit) < 0 or String(on.kind) != String(kind):
			bad.append("%s: not staged (hit %d, got '%s')" % [kind, int(on.hit), on.kind])
			continue
		if int(on.nan) > 0 or int(on.viol) > int(off.viol):
			bad.append("%s: nan %d, joint violations %d against %d without" % [kind, int(on.nan), int(on.viol), int(off.viol)])
		var h: int = on.hit
		var peak: float = 0.0
		var diff: float = 0.0
		for t in range(h, h + 6):
			peak = maxf(peak, float(on.w[t]))
			diff = maxf(diff, _wb_apart(on, off, t))
		if peak < 0.55 or diff < 60.0:
			bad.append("%s: the body barely takes it (weight %.2f, %.0f deg of joints apart)" % [kind, peak, diff])
		var gone: int = -1
		for t in range(h + 1, on.w.size()):
			if float(on.w[t]) <= 0.001:
				gone = t - h
				break
		if gone < 0 or gone > 60:
			bad.append("%s: the layer has not let go (%d ticks on)" % [kind, gone])
		if float(off.w.max()) > 0.0 or int(off.hits) > 0:
			bad.append("%s: with the switch off it still ran" % kind)
		# no pop coming off it: after the contact itself, no tick turns the torso more than 45 degrees, or 30 more than the same tick without the layer (his landing turns it by itself)
		var step: float = 0.0
		for t in range(h + 3, mini(h + 70, on.ang.size())):
			if int(on.fh[t]) != int(on.fh[t - 3]):
				continue   # a later contact (a second house) snaps like the first
			var own: float = absf(rad_to_deg(angle_difference(deg_to_rad(off.ang[t - 1]), deg_to_rad(off.ang[t]))))
			var mine: float = absf(rad_to_deg(angle_difference(deg_to_rad(on.ang[t - 1]), deg_to_rad(on.ang[t]))))
			step = maxf(step, mine - maxf(own - 15.0, 0.0))
		if step > 45.0:
			bad.append("%s: the torso jumps %.0f deg in a tick coming off it" % [kind, step])
		seen.append("%s at %d: weight %.2f, %.0f deg apart, gone %d, step %.0f, off a roof %d ticks" % [kind, h, peak, diff, gone, step, int(on.roofs)])
		if kind == "embed":
			# held: upright in the hole for the whole hold, where without the layer he goes on spinning in place
			var lean_on: float = 0.0
			var lean_off: float = 0.0
			for t in range(h + 1, h + 25):
				lean_on = maxf(lean_on, absf(rad_to_deg(angle_difference(deg_to_rad(90.0), deg_to_rad(on.ang[t])))))
				lean_off = maxf(lean_off, absf(rad_to_deg(angle_difference(deg_to_rad(90.0), deg_to_rad(off.ang[t])))))
			seen.append("held: torso %.0f deg off upright (%.0f without)" % [lean_on, lean_off])
			if lean_on > 40.0:
				bad.append("embed: held %.0f deg off upright" % lean_on)
			if lean_off < 60.0:
				bad.append("embed: the check is hollow (without the layer he is only %.0f deg off upright)" % lean_off)
			if not bool(on.behind):
				bad.append("embed: thrown in back first, but drawn facing the wall")
			var fo: Dictionary = (cases[kind] as Dictionary).duplicate()
			fo["face"] = 1.0
			var front: Dictionary = _wb_run(fo)
			if int(front.hit) < 0 or bool(front.behind):
				bad.append("embed: thrown in chest first, but drawn back to the wall")
	# the curl just before: there in the last ticks, not from far off
	var bo: Dictionary = (cases["embed"] as Dictionary).duplicate()
	bo["from"] = 600.0
	var br: Dictionary = _wb_run(bo)
	if int(br.hit) < 16:
		bad.append("brace: not staged (hit at %d)" % int(br.hit))
	else:
		var near: float = 0.0
		var far: float = 0.0
		for t in range(int(br.hit) - 8, int(br.hit)):
			near = maxf(near, float(br.brace[t]))
		for t in range(0, int(br.hit) - 14):
			far = maxf(far, float(br.brace[t]))
		seen.append("brace %.2f in the last 8 ticks, %.2f before" % [near, far])
		if near < 0.5 or far > 0.0:
			bad.append("brace: %.2f in the last ticks, %.2f from further off" % [near, far])
	# the next copy's pairing (meet on, solid walls off), in a Pile-On: a juggled pack body and a launched fighter into a house, a juggled body held in a low tower, a body held that is not "launched", and a fighter's own dash
	var pairs := {
		"pile juggled into a house": {"pile": true, "how": "juggle", "b": "house", "vx": 3000.0, "vy": 100.0, "k": 0.5},
		"pile launched into a house": {"pile": true, "b": "house", "vx": 3000.0, "vy": 100.0, "k": 0.5},
		"pile juggled into a low tower": {"pile": true, "how": "juggle", "b": "low", "vx": 1800.0, "vy": 200.0, "k": 0.35},
		"held, not launched": {"b": "low", "vx": 1800.0, "vy": 200.0, "k": 0.35, "knocked": true},
	}
	for name in pairs:
		var r: Dictionary = _wb_run(pairs[name])
		if not bool(r.ok) or int(r.hit) < 0 or bool(main.host.S.wallsOn):
			bad.append("%s: not staged (ok %s, hit %d, walls %s)" % [name, str(r.ok), int(r.hit), str(main.host.S.wallsOn)])
			continue
		var h: int = r.hit
		var top: float = 0.0
		for t in range(h, h + 8):
			top = maxf(top, float(r.w[t]))
		seen.append("%s: %s, weight %.2f, 20 ticks on %.2f" % [name, r.kind, top, float(r.w[h + 20])])
		if top < 0.55 or int(r.nan) > 0:
			bad.append("%s: the body barely takes it (%.2f, nan %d)" % [name, top, int(r.nan)])
		if String(r.kind) == "embed" and float(r.w[h + 20]) < 0.99:
			bad.append("%s: not held (%.2f at 20 ticks)" % [name, float(r.w[h + 20])])
	var dash: Dictionary = _wb_run({"b": "low", "vx": 0.0, "vy": 0.0, "k": 0.35, "how": "dash"})
	if not bool(dash.ok) or int(dash.hit) >= 0 or float(dash.w.max()) > 0.0 or float(dash.brace.max()) > 0.0:
		bad.append("his own dash drew it (weight %.2f, brace %.2f)" % [float(dash.w.max()), float(dash.brace.max())])
	if SimState.Rush.new().get("send") != null:   # the sim marks a blow's send (Simulation's meet-without-walls): the same rush, marked, is drawn
		var sent: Dictionary = _wb_run({"b": "house", "vx": 0.0, "vy": 0.0, "k": 0.5, "how": "send"})
		seen.append("knocked in by a send: %s, weight %.2f" % [sent.kind, float(sent.w.max()) if not sent.w.is_empty() else 0.0])
		if not bool(sent.ok) or int(sent.hit) < 0 or float(sent.w.max()) < 0.55:
			bad.append("a send into a house: not drawn (hit %d)" % int(sent.hit))
		var own: Dictionary = _wb_run({"b": "house", "vx": 0.0, "vy": 0.0, "k": 0.5, "how": "dash"})
		if int(own.hit) >= 0 or float(own.w.max()) > 0.0:
			bad.append("his own dash through a house drew it (%.2f)" % float(own.w.max()))
	else:
		seen.append("sends not marked in this sim: the knock not staged")
	# inert without the meeting, and the brunt's older building_hit (no side) starts nothing
	var mo: Dictionary = bo.duplicate()
	mo["meet"] = false
	var off_m: Dictionary = _wb_run(mo)
	if float(off_m.w.max()) > 0.0 or float(off_m.brace.max()) > 0.0 or int(off_m.hits) > 0:
		bad.append("meet off: the layer ran (weight %.2f, brace %.2f)" % [float(off_m.w.max()), float(off_m.brace.max())])
	var S: SimState = main.host.S
	var old := SimState.FxEvent.new()
	old.type = "building_hit"
	old.actor = 0
	var was_hits: int = int(RenderAnim.fighter(S, S.fighters[0]).debug.get("wall_hits", 0))
	RenderAnim.consume(S, [old])
	if int(RenderAnim.fighter(S, S.fighters[0]).debug.get("wall_hits", 0)) != was_hits:
		bad.append("the older building_hit with no side started the layer")
	# off a roof's edge out of a skid: no launched body gets this from the sim yet (it falls through the roof), so the state is set by hand, a skid on a tall roof and then past its edge
	var R: SimState = main.host.S
	R.meetOn = true
	RenderAnim._fighters.clear()
	var roof = null
	for x in R.buildings:
		if x.alive and int(x.row) == 1 and not WorldBrunt.isHouse(x):
			roof = x
			break
	var g = R.fighters[0]
	var top: float = WorldStructures.baseY(R, roof) + float(roof.h)
	var on_max: float = 0.0
	var step_max: float = 0.0
	var last: float = -999.0
	for k in range(50):
		R.tick = 5000 + k
		g.state = "launched"
		g.z = roof.z
		g.y = top if k < 12 else top - 2.0 * float(k - 12)
		g.x = SimWrap.wrap(roof.x + (0.0 if k < 12 else 0.5 * roof.w + 30.0 + 6.0 * float(k - 12)))
		g.slide = 300.0 if k < 12 else 0.0
		g.rot = 0.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = DT
		RenderAnim.consume(R, [te])
		var a: AnimFighter = RenderAnim.solve(R, g)
		var hd: Vector3 = a.socket("head")
		var pel: Vector3 = a.socket("pelvis")
		var ang: float = rad_to_deg(atan2(hd.y - pel.y, hd.x - pel.x))
		if k > 12 and last > -900.0:
			step_max = maxf(step_max, absf(rad_to_deg(angle_difference(deg_to_rad(last), deg_to_rad(ang)))))
		last = ang
		on_max = maxf(on_max, float(a.debug.get("wall_roof", 0.0)))
	R.meetOn = false
	seen.append("off a roof %.2f, step %.0f" % [on_max, step_max])
	if on_max < 0.6 or step_max > 30.0:
		bad.append("off a roof: weight %.2f, %.0f deg in a tick" % [on_max, step_max])
	RenderAnim.wall_body = was
	_expect(bad.is_empty(), "a body at a building: %s" % str(bad))
	print("wall body: %s" % " | ".join(seen))


## Follow-through (docs/animation/secondary-motion.md). A run, a stop, a hop and a landing, and a blow, with the head, upper back and forearms free against fixed; nothing pops, nothing stays moving, nothing moves standing still.
func _sec_run(who: String, off: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1900.0
	f0.y = WorldWater.floorAt(S, f0.x, f0.z)
	f1.y = WorldWater.floorAt(S, f1.x, f1.z)
	f0.state = "free"
	f1.state = "free"
	f0.face = 1.0
	f0.vx = 0.0
	f0.vy = 0.0
	RenderAnim.secondary_motion = not off
	var res := {"nan": 0, "viol": 0, "head": [], "hand": [], "ang": []}
	var k_s: float = 1.0 - pow(0.0008, 1.0 / 60.0)
	var af0: AnimFighter = RenderAnim.fighter(S, f0)
	for k in range(420):
		S.tick = 9800 + k
		S.T = 980.0 + float(k) / 60.0
		var g: float = WorldWater.floorAt(S, f0.x, f0.z)
		var stick: float = 1.0 if (k >= 30 and k < 90) else 0.0
		f0.vx += (stick * 430.0 - f0.vx) * k_s
		if k >= 140 and k < 160:
			f0.vy = 500.0
		elif k >= 160 and f0.y > g + 0.01:
			f0.vy = maxf(f0.vy - 25.0, -900.0)
		f0.y += f0.vy / 60.0
		if f0.y <= g:
			f0.y = g
			if f0.vy < 0.0:
				f0.vy = 0.0
		if k == 280:
			af0.on_hit(S.T, "core", true, 0.8, "heavy", Vector2(-1.0, 0.0), 1.0, S.tick, 0.0, 0)
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		RenderAnim.debug_checks = true
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		RenderAnim.debug_checks = false
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		var pel: Vector3 = a0.socket("pelvis")
		var hd: Vector3 = a0.head_center()
		var hn: Vector3 = a0.socket("hand_r")
		res.head.append(Vector2((hd.x - pel.x) * a0.vface, hd.y - pel.y))
		res.hand.append(Vector2((hn.x - pel.x) * a0.vface, hn.y - pel.y))
		res.ang.append(Vector2(float(a0.debug.get("fw_head", 0.0)), float(a0.debug.get("fw_arm", 0.0))))
	RenderAnim.secondary_motion = true
	return res


func _sec_diff(on: Array, off: Array, a: int, b: int) -> float:
	var m: float = 0.0
	for k in range(a, b):
		m = maxf(m, (Vector2(on[k]) - Vector2(off[k])).length())
	return m


func _test_secondary() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		var on: Dictionary = _sec_run(who, false)
		var off: Dictionary = _sec_run(who, true)
		if int(on.nan) > 0 or int(on.viol) > 0:
			bad.append("%s: nan %d viol %d" % [who, int(on.nan), int(on.viol)])
		var still: float = _sec_diff(on.hand, off.hand, 0, 30) + _sec_diff(on.head, off.head, 0, 30)
		var run_h: float = _sec_diff(on.hand, off.hand, 30, 80)
		var stop_h: float = _sec_diff(on.hand, off.hand, 90, 130)
		var land_h: float = _sec_diff(on.hand, off.hand, 160, 270)
		var land_d: float = _sec_diff(on.head, off.head, 160, 270)
		var hit_h: float = _sec_diff(on.hand, off.hand, 280, 340)
		var hit_d: float = _sec_diff(on.head, off.head, 280, 340)
		var tail: float = _sec_diff(on.hand, off.hand, 380, 420) + _sec_diff(on.head, off.head, 380, 420)
		# the angles themselves move smoothly: 0.09 rad a tick at most, and never past their bound
		var step: float = 0.0
		var top: float = 0.0
		for k in range(1, 420):
			step = maxf(step, (Vector2(on.ang[k]) - Vector2(on.ang[k - 1])).length())
			top = maxf(top, maxf(absf(Vector2(on.ang[k]).x), absf(Vector2(on.ang[k]).y)))
		seen.append("%s run %.1f stop %.1f land %.1f/%.1f hit %.1f/%.1f step %.3f top %.2f tail %.2f" % [who.substr(0, 1), run_h, stop_h, land_h, land_d, hit_h, hit_d, step, top, tail])
		if still > 0.02:
			bad.append("%s: follow-through while standing still (%.2f)" % [who, still])
		if run_h < 1.5 or stop_h < 1.5:
			bad.append("%s: the forearms barely follow a start or a stop (%.2f, %.2f; 1.5 wanted)" % [who, run_h, stop_h])
		if land_h < 2.0 or land_d < 0.5:
			bad.append("%s: the landing sets the forearms and head swinging only %.2f and %.2f (2 and 0.5 wanted)" % [who, land_h, land_d])
		if hit_h < 2.0 or hit_d < 0.6:
			bad.append("%s: a blow sets the forearms and head swinging only %.2f and %.2f (2 and 0.6 wanted)" % [who, hit_h, hit_d])
		if step > 0.09:
			bad.append("%s: the follow-through turns a part %.3f rad a tick (0.09 at most)" % [who, step])
		if tail > 0.3:
			bad.append("%s: the follow-through has not settled 1 s after the last blow (%.2f)" % [who, tail])
	_expect(bad.is_empty(), "secondary motion: the head, back and forearms follow a start, a stop, a landing and a blow, settle, and are still at rest: %s" % str(bad))
	print("secondary motion: %s" % " | ".join(seen))


## The pop (docs/animation/pop-juggle.md). The cue sequences of Encounter's pop on the popped fighter, drawn with and without the layer: up then land set, up then land reel, up then slam then land, up then burst; the body differs while he is up, nothing pops, nothing stays after.
func _pop_run(who: String, seq: Array, ticks: int, off: bool) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	f0.x = 1000.0
	f1.x = 1250.0
	f0.y = WorldWater.floorAt(S, f0.x, f0.z) + 90.0
	f1.y = WorldWater.floorAt(S, f1.x, f1.z)
	f0.state = "free"
	f1.state = "free"
	f0.vx = 0.0
	f0.vy = 0.0
	RenderAnim.pop_juggle = not off
	var res := {"nan": 0, "viol": 0, "head": [], "hips": [], "pops": 0}
	var af0: AnimFighter = RenderAnim.fighter(S, f0)
	for k in range(ticks):
		S.tick = 9900 + k
		S.T = 990.0 + float(k) / 60.0
		for c in seq:
			if int(c[0]) == k:
				af0.on_pop(String(c[1]), int(c[2]), float(c[3]), float(c[4]), S.T)
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		RenderAnim.debug_checks = true
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		RenderAnim.debug_checks = false
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		var pel: Vector3 = a0.socket("pelvis")
		var hd: Vector3 = a0.head_center()
		res.head.append(Vector2((hd.x - pel.x) * a0.vface, hd.y - pel.y))
		res.hips.append(pel.y)
		res.pops = int(a0.debug.get("pops", 0))
	RenderAnim.pop_juggle = true
	return res


func _test_pop() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	var seqs := {
		"up+set": [[10, "up", 40, 30, 2.5], [40, "land", 1, 0, 0.0]],
		"up+reel": [[10, "up", 40, 30, 2.5], [40, "land", 0, 0, 0.0]],
		"up+slam": [[10, "up", 40, 30, 2.5], [24, "slam", 30, 6, 0.0], [30, "land", 0, 0, 0.0]],
		"up+spike": [[10, "up", 40, 30, 2.5], [22, "spike", 0, 8, 0.0], [30, "land", 0, 0, 1.0]],
		"up+burst": [[10, "up", 40, 30, 2.5], [28, "burst", 0, 0, 0.0], [40, "land", 1, 0, 0.0]],
	}
	for who in ["PROTAGONIST", "RIVAL"]:
		for name in seqs:
			var on: Dictionary = _pop_run(who, seqs[name], 140, false)
			var off: Dictionary = _pop_run(who, seqs[name], 140, true)
			if int(on.nan) > 0 or int(on.viol) > 0:
				bad.append("%s %s: nan %d viol %d" % [who, name, int(on.nan), int(on.viol)])
			var peak: float = 0.0
			var step: float = 0.0
			var prev: float = 0.0
			for k in range(10, 140):
				var d: float = (Vector2(on.head[k]) - Vector2(off.head[k])).length() + absf(float(on.hips[k]) - float(off.hips[k]))
				peak = maxf(peak, d)
				step = maxf(step, absf(d - prev))
				prev = d
			var before: float = 0.0
			for k in range(0, 10):
				before = maxf(before, (Vector2(on.head[k]) - Vector2(off.head[k])).length())
			var tail: float = 0.0
			for k in range(120, 140):
				tail = maxf(tail, (Vector2(on.head[k]) - Vector2(off.head[k])).length() + absf(float(on.hips[k]) - float(off.hips[k])))
			seen.append("%s %s swing %.1f step %.2f tail %.2f" % [who.substr(0, 1), name, peak, step, tail])
			if peak < 4.0:
				bad.append("%s %s: the pop moves the body only %.2f units (4 wanted)" % [who, name, peak])
			if step > 0.45 * peak:
				bad.append("%s %s: the pop changes the body by %.2f of its %.2f units in one solve (0.45 at most: a snap)" % [who, name, step, peak])
			if tail > 0.3 or before > 0.05:
				bad.append("%s %s: not clean at the edges (before %.2f, after %.2f)" % [who, name, before, tail])
	# the tech plays the air tech's own sequence and no pop pose
	var t_on: Dictionary = _pop_run("PROTAGONIST", [[10, "up", 40, 30, 2.5], [30, "tech", 40, 0, 0.0]], 80, false)
	if int(t_on.pops) != 1:
		bad.append("a tech cue counted %d pops (the up alone is one)" % int(t_on.pops))
	_expect(bad.is_empty(), "the pop: the body shows the rise, the hang, the fall, the slam, the burst and the landing, without a snap, clean at both edges: %s" % str(bad))
	print("pop: %s" % " | ".join(seen))


## The horde's pictures (docs/animation/horde-poses.md; data/anim/horde.json; wave horde1). A horde match is started the way the game starts one (the setup's "horde": five slots, the pack the training fighter),
## one seat with a pad and no input, the other away. Each picture is staged through the sim's own hooks (the director's fell and down, a seat's hp, a pack body's phase) and read from the finished pose, tick by tick.
## Fall flight (docs/animation/carry-pose.md; docs/sim/fall-flight-api.md): a felled body moves from its place to a flight slot and its pose and fall run on. The real carry: DirHorde._fell (a heavy by seat 0) carries a sent body into the seat's
## flight slot and refills the place 2 ticks on (Encounter's wiring, GB-019); the host hands the sim's events to the animator as in play. `carry` false is the same fall left in its place (DirHorde.noCarryForTests, as fall_flight_check does).
func _hc_run(carry: bool) -> Dictionary:
	_sm(7, {"p1": false, "p2": true}, {"horde": true, "hordeFlight": true})
	var S: SimState = main.host.S
	var out: Dictionary = {"slot": 2, "rec": [], "same": true, "carries": 0, "view_ok": true, "refilled": false, "parked_pick": 0, "slots": S.fighters.size()}
	var ready: bool = false
	while main.host.ticks < 600 and not ready:
		main.frame(1.0 / 60.0)
		var G = S.fighters[2]
		ready = G.hd.phase == 2 and not G.out and main.host.ticks > 150
	if not ready:
		return out
	var M = S.fighters[2]
	var af: AnimFighter = RenderAnim.fighter(S, M)
	var views: Array = main.panes[0].fighter_views
	DirHorde.noCarryForTests = not carry
	DirHorde._fell(S, S.fighters[0], M, 3)
	DirHorde.noCarryForTests = false
	if carry:
		var j: int = S.fighters.find(M)
		out.slot = j
		if j < SimHorde.placeEnd():
			return out
		# the bad case, planted: the new slot's view last wrote the version this body is about to solve to (the numbers are each body's own), and holds other bones
		if views.size() > j and views[j].anim_body != null:
			RenderAnim.fighter(S, S.fighters[2]).version = af.version + 1
			views[j].anim_body.applied_version = af.version + 1
			views[j].anim_body.skel.set_bone_pose_rotation(1, Quaternion(Vector3(1, 0, 0), 2.7))
	var j2: int = int(out.slot)
	for t in range(240):
		main.frame(1.0 / 60.0)
		out.same = out.same and (M.out or RenderAnim.fighter(S, M) == af)   # (once it is out it is not drawn, and its state is let go)
		out.refilled = out.refilled or (carry and not S.fighters[2].out and S.fighters[2] != M)
		var P = S.fighters[0]
		var o = RenderAnim.fighter(S, P)._opponent(S, P)
		if o != null and o.out:
			out.parked_pick += 1
		if M.out:
			break
		var m: Dictionary = _hz_marks(S, j2)
		out.rec.append({"q": af.q.duplicate(), "head": m.head - m.pelvis, "phase": int(M.hd.phase)})
		if t <= 3 and carry:   # from the first frame after the carry (the host hands the cue over in it): the new slot's view shows this body's own bones
			out.view_ok = out.view_ok and views.size() > j2 and views[j2].visible and views[j2].anim_body != null and views[j2].anim_body.applied_version == af.version 					and views[j2].anim_body.skel.get_bone_pose_rotation(1).angle_to(Quaternion(Vector3(1, 0, 0), 2.7)) > 0.05
	out.carries = int(af.debug.get("horde_carries", 0))
	if carry:
		# a free flight slot over the very spot the seat stands on (where a body that landed there is parked): never its opponent
		var P = S.fighters[0]
		for q in range(SimHorde.placeEnd(), S.fighters.size()):
			if S.fighters[q].out:
				S.fighters[q].x = P.x
				if RenderAnim.fighter(S, P)._opponent(S, P) == S.fighters[q]:
					out.parked_pick += 1
				break
	return out


## The same tick's two moves (Audio's find): a body lands in a flight slot and another is carried into that slot. The sim renames the landing to the place.
func _hc_same_tick() -> Dictionary:
	_sm(7, {"p1": false, "p2": true}, {"horde": true, "hordeFlight": true})
	var S: SimState = main.host.S
	var out: Dictionary = {"staged": false}
	var a_k: int = -1
	var A = null
	var B = null
	var b_k: int = -1
	while main.host.ticks < 700 and A == null:
		main.frame(1.0 / 60.0)
		var G = S.fighters[2]
		if G.hd.phase == 2 and not G.out and main.host.ticks > 150:
			A = G
	if A == null:
		return out
	DirHorde._fell(S, S.fighters[0], A, 3)
	var j: int = S.fighters.find(A)
	if j < SimHorde.placeEnd():
		return out
	while main.host.ticks < 1200 and B == null:
		main.frame(1.0 / 60.0)
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var G2 = S.fighters[k]
			if B == null and G2.hd.phase == 2 and not G2.out and not A.out:
				B = G2
				b_k = k
	if B == null or A.out:
		return out
	var afa: AnimFighter = RenderAnim.fighter(S, A)
	var afb: AnimFighter = RenderAnim.fighter(S, B)
	var views: Array = main.panes[0].fighter_views
	var fall_t0: float = afa._hd_t0
	# one tick: A lands in its flight slot, then B is felled and carried into it
	DirHorde._away(S, j, "sent")
	DirHorde._fell(S, S.fighters[0], B, 3)   # carried into the slot the landing freed, by the real wiring
	var j2: int = S.fighters.find(B)
	if j2 != j or S.fighters[b_k] != A:
		return out
	S.fighters[b_k].hd.t = S.tick + 600   # (no refill of the place during the rows)
	var landed_named: bool = false
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "horde_fall" and String(e.text) == "sent" and int(e.actor) == b_k:
			landed_named = true
	# the bad case, planted: the flight slot's view holds the version B is about to solve to, with other bones
	if views.size() > j and views[j].anim_body != null:
		afa.version = afb.version + 1
		views[j].anim_body.applied_version = afb.version + 1
		views[j].anim_body.skel.set_bone_pose_rotation(1, Quaternion(Vector3(1, 0, 0), 2.7))
	main.frame(1.0 / 60.0)
	out.staged = true
	out.landed_named = landed_named
	out.same = (A.out or RenderAnim.fighter(S, A) == afa) and RenderAnim.fighter(S, B) == afb   # (A has landed and gone out: its state is let go)
	out.slots = [afa.gslot, b_k, afb.gslot, j]
	out.kept = is_equal_approx(afa._hd_t0, fall_t0) and afa._hd_ph == 6 and afb._hd_ph == 6 and afb._hd_t0 > fall_t0
	out.view = views.size() > j and views[j].anim_body != null and views[j].anim_body.applied_version == afb.version and views[j].anim_body.skel.get_bone_pose_rotation(1).angle_to(Quaternion(Vector3(1, 0, 0), 2.7)) > 0.05
	return out


func _test_horde_carry() -> void:
	var was_p: bool = RenderAnim.horde_poses
	RenderAnim.horde_poses = true
	var stay: Dictionary = _hc_run(false)
	var moved: Dictionary = _hc_run(true)
	var want: int = SimHorde.placeEnd() + SimHorde.seats * SimHorde.perSeatOf(main.host.S)   # the flight slots a seat follow the juggle switch (perSeatJuggle with it on)
	_expect(int(moved.slots) == want and int(moved.slot) >= SimHorde.placeEnd() and moved.rec.size() >= 20 and stay.rec.size() >= 20, "horde carry: every slot, and the felled body is carried to a flight slot and flies (%d slots, slot %d, %d ticks; %d left in place)" % [int(moved.slots), int(moved.slot), moved.rec.size(), stay.rec.size()])
	var worst: float = 0.0
	var n: int = mini(moved.rec.size(), stay.rec.size())
	for i in range(n):
		for b in range(AnimRig.N):
			worst = maxf(worst, moved.rec[i].q[b].angle_to(stay.rec[i].q[b]))
	_expect(bool(moved.same) and int(moved.carries) == 1 and n >= 20 and worst < 0.02, "horde carry: the fall runs on with its own state, as it would in its place (same body %s, %d carry, worst bone %.4f rad over %d ticks)" % [str(moved.same), int(moved.carries), worst, n])
	_expect(bool(moved.view_ok), "horde carry: the new slot's view shows this body and writes its bones from the first frame (%s)" % str(moved.view_ok))
	_expect(bool(moved.refilled) and int(moved.parked_pick) == 0, "horde carry: the place refills and no parked body is ever the seat's opponent (refilled %s, %d ticks on a parked body)" % [str(moved.refilled), int(moved.parked_pick)])
	var st: Dictionary = _hc_same_tick()
	_expect(bool(st.staged) and bool(st.get("landed_named", false)), "horde carry, same tick: a landing and a carry into the same flight slot are staged, and the sim names the landing by the place (%s)" % str(st))
	if bool(st.staged):
		_expect(bool(st.same) and int(st.slots[0]) == int(st.slots[1]) and int(st.slots[2]) == int(st.slots[3]) and bool(st.kept), "horde carry, same tick: the two states swap, none copied or dropped, and both falls run on (same %s, slots %s, kept %s)" % [str(st.same), str(st.slots), str(st.kept)])
		_expect(bool(st.view), "horde carry, same tick: the flight slot's view writes the newly carried body's bones (%s)" % str(st.view))
	# every slot in play: bodies felled and carried over 700 ticks (a landed flight slot is free again), every one solved each frame
	_sm(9, {"p1": false, "p2": true}, {"horde": true, "hordeFlight": true})
	var S: SimState = main.host.S
	var carried: int = 0
	var nan: int = 0
	var odd: int = 0
	for t in range(700):
		if t > 150 and t % 40 == 0:
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var G = S.fighters[k]
				if not G.out and G.hd.phase >= 1 and G.hd.phase <= 5:
					DirHorde._fell(S, S.fighters[0], G, 3 if (t / 40) % 5 == 0 else 2)   # mostly mediums: their short send frees the flight slot soon
					if S.fighters[k] != G:
						carried += 1
					break
		main.frame(1.0 / 60.0)
		for i in range(S.fighters.size()):
			var af: AnimFighter = RenderAnim.solve(S, S.fighters[i])
			for b in range(AnimRig.N):
				if is_nan(af.q[b].x) or is_nan(af.q[b].w):
					nan += 1
			if i < SimHorde.seats and int(af.gslot) != i:
				odd += 1
	_expect(S.fighters.size() == want and carried >= 6 and nan == 0 and odd == 0, "horde carry: %d slots hold up over repeated carries (%d carries in 700 ticks, %d bad numbers, %d seat slots moved)" % [want, carried, nan, odd])
	print("horde carry: slot %d, %d ticks in flight, worst bone %.5f, parked picks %d" % [int(moved.slot), moved.rec.size(), worst, int(moved.parked_pick)])
	RenderAnim.horde_poses = was_p


## A pose's outline side on, from its joints (hands, feet, head, knees, elbows, hips, chest, each with its thickness): x the area of the hull round it, y the longest line across it.
func _po_size(id: String) -> Vector2:
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var gp := PackedVector3Array()
	gp.resize(AnimRig.N)
	var P: AnimPose = AnimData.pose(id)
	AnimPose.fk(P.q, P.hips, gq, gp)
	var pts := PackedVector2Array()
	for n in ["pelvis", "spine_2", "head", "hand_r", "hand_l", "foot_r", "foot_l", "shin_r", "shin_l", "forearm_r", "forearm_l"]:
		var c := Vector2(gp[AnimRig.index[n]].x, gp[AnimRig.index[n]].y)
		for i in range(8):
			pts.append(c + Vector2.from_angle(TAU * i / 8.0) * (7.5 if n == "head" else 3.5))
	var hull: PackedVector2Array = Geometry2D.convex_hull(pts)
	var area: float = 0.0
	var span: float = 0.0
	for i in range(hull.size() - 1):   # (closed: the last point is the first)
		area += hull[i].cross(hull[i + 1])
		for k in range(i + 1, hull.size() - 1):
			span = maxf(span, hull[i].distance_to(hull[k]))
	return Vector2(absf(area) * 0.5, span)


## The swarm's posts and wind-ups (horde.json posts; docs/animation/pile-on-posts.md): off, today's picture; on, waiting is compact and a wind-up is the one thing that sticks out.
func _test_pile_posts() -> void:
	AnimData.ensure_wave("horde1")
	var C: Dictionary = AnimData.horde.get("posts", {})
	var was: bool = bool(C.get("enabled", false))
	var was_p: bool = RenderAnim.horde_poses
	RenderAnim.horde_poses = true
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var gp := PackedVector3Array()
	gp.resize(AnimRig.N)
	# no hand held out while waiting; and a wind-up's outline is bigger than any post's
	var poses: Array = C.values().filter(func(v): return v is Dictionary and v.has("pose")).map(func(v): return String(v.pose))
	for K in C.get("kinds", {}).values():
		for id in K.get("pose", {}).values():
			poses.append(String(id))
	var posts: Array = []
	var hands: float = 0.0
	for id in poses:
		if posts.has(id):
			continue
		_expect(AnimData.pose_exists(id), "pile posts: the pose %s is drawn" % id)
		if not AnimData.pose_exists(id):
			continue
		posts.append(id)
		var W: AnimPose = AnimData.pose(id)
		AnimPose.fk(W.q, W.hips, gq, gp)
		for b in ["hand_r", "hand_l"]:
			var d: Vector3 = gp[AnimRig.index[b]] - gp[AnimRig.index["spine_2"]]
			hands = maxf(hands, Vector2(d.x, d.y).length())
	_expect(hands <= 24.0, "pile posts: no post holds a hand out of the body (the furthest %.1f units from the chest; 24 at most)" % hands)
	var big := Vector2.ZERO
	for a in posts:
		print("pile posts:   post %s %.0f units2, %.1f across" % [a, _po_size(a).x, _po_size(a).y])
		big = big.max(_po_size(a))
	var least: Dictionary = {".go": Vector3(INF, INF, 0.0), ".top": Vector3(INF, INF, 0.0)}
	var named: Dictionary = {".go": "", ".top": ""}
	for id in C.wind.values() + C.wind_above.values():
		for at in [".go", ".top"]:
			var z: Vector2 = _po_size(String(id) + at) if AnimData.pose_exists(String(id) + at) else Vector2.ZERO
			print("pile posts:   %s%s %.2f of the area, %.1f longer" % [id, at, z.x / big.x, z.y - big.y])
			if z.x / big.x < least[at].x:
				named[at] = String(id)
			least[at] = Vector3(minf(least[at].x, z.x / big.x), minf(least[at].y, z.y - big.y), 0.0)
	print("pile posts: the biggest post %.0f units2, %.1f across; the smallest wind-up on its first tick %.2f of that area and %.1f longer (%s), whole %.2f and %.1f (%s)" % [big.x, big.y, least[".go"].x, least[".go"].y, named[".go"], least[".top"].x, least[".top"].y, named[".top"]])
	_expect(least[".go"].x >= 1.15 and least[".top"].x >= 1.35 and least[".top"].y >= 8.0, "pile posts: every wind-up's outline is bigger than any post's, from its first tick (%.2f of the area; 1.15 at least) and far bigger whole (%.2f, 1.35 at least; %.1f longer, 8 at least)" % [least[".go"].x, least[".top"].x, least[".top"].y])
	var count: Dictionary = {}
	for on in [false, true]:
		C["enabled"] = on
		var S: SimState = _hz_start(7)
		while main.host.ticks < 900:
			main.frame(1.0 / 60.0)
		var n: Dictionary = {}
		for k in range(SimHorde.seats, S.fighters.size()):
			var af: AnimFighter = RenderAnim.fighter(S, S.fighters[k])
			for key in af.debug:
				if String(key).begins_with("horde_post_"):
					n[key] = int(n.get(key, 0)) + int(af.debug[key])
		count[on] = n
	_expect((count[false] as Dictionary).is_empty(), "pile posts: off, no body takes a post (%s)" % [count[false]])
	_expect(not (count[true] as Dictionary).is_empty(), "pile posts: on, the waiting bodies take posts from where they are (%s)" % [count[true]])
	# the reading, staged: one body put at each place round its player
	C["enabled"] = true
	var S2: SimState = _hz_start(7)
	for i in range(240):
		main.frame(1.0 / 60.0)
	var f = S2.fighters[2]
	var P = DirBrawl.rivalOf(S2, f)
	var af2: AnimFighter = RenderAnim.fighter(S2, f)
	var read: Array = []
	var face: float = float(P.face)
	for row in [[2.2, 0.0], [4.5, 0.0], [-1.0, 2.8], [2.0, 3.0], [2.0, -2.0], [6.5, 0.0]]:
		f.x = SimWrap.wrap(P.x + face * float(row[0]) * DirBands.BH)
		f.y = P.y + float(row[1]) * DirBands.BH
		read.append(af2._post_read(S2, f, P, C))
	_expect(read == ["close", "off", "shoulder", "above", "below", "far"], "pile posts: each place round the player reads as its post (%s)" % [read])
	C["enabled"] = was
	RenderAnim.horde_poses = was_p


## A flurry's half (docs/animation/flurry-half.md; GB-020's speed half): a light that counts half reels a body a little, and never as a whole light does. A bruiser held in front of the seat, lights `gap` ticks apart; `seq` says which are halves
## ("w" whole, "h" half). The sim does not send the half yet, so the animator is told as the cue tells it: on_half for the tick the blow lands.
func _fh_run(seq: String, gap: int, calm: bool = false) -> Dictionary:
	# staged with the pack's stand-clear stop off, whatever Orb's switches say (pile_stand_clear): the row's scene is its own, not where the pack
	# is set to stand (stop on: another distance, and these two rows sit just past their bars)
	var was_clear: bool = DirHorde.standClear()
	DirHorde._c().play["standClear"] = false
	var got: Dictionary = _fh_run_staged(seq, gap, calm)
	DirHorde._c().play["standClear"] = was_clear
	return got


func _fh_run_staged(seq: String, gap: int, calm: bool = false) -> Dictionary:
	RenderAnim.reduced_motion = calm
	var S: SimState = _hz_start(7)
	var P = S.fighters[0]
	var ready: bool = false
	while main.host.ticks < 600 and not ready:
		main.frame(1.0 / 60.0)
		var G = S.fighters[2]
		if G.hd.phase == 2 and not G.out and main.host.ticks > 150:
			G.hd.kind = 2
			G.hd.worth = 99.0
			ready = true
	var M = S.fighters[2]
	for i in range(50):   # held still in front of the seat until its arrival is over and it has turned to face it
		M.x = SimWrap.wrap(P.x + 70.0 * P.face)
		M.y = P.y
		S.horde.mark[2] = 0
		M.hd.phase = 2
		M.vx = 0.0
		M.vy = 0.0
		M.rush = null
		M.face = -P.face
		for q in range(2, 5):
			S.fighters[q].hd.ready = S.tick + 600
		main.frame(1.0 / 60.0)
	var af: AnimFighter = RenderAnim.fighter(S, M)
	var out: Dictionary = {"hits": [], "blows": 0}
	var thrown: int = 0
	var worth: float = 99.0
	var prev: Dictionary = {}
	var pend: bool = false
	for t in range(gap * seq.length() + 8):
		if t % gap == 0 and thrown < seq.length():
			M.x = SimWrap.wrap(P.x + 70.0 * P.face)
			M.y = P.y
			S.horde.mark[0] = 2
			M.vx = 0.0
			M.vy = 0.0
			M.rush = null
			DirHorde._throwAt(S, P, 1, 2)
			pend = seq[thrown] == "h"
			thrown += 1
		for q in range(2, 5):
			S.fighters[q].hd.ready = S.tick + 600
		if int(P.hd.at) != 0:
			M.x = SimWrap.wrap(P.x + 70.0 * P.face)
			M.y = P.y
			if pend:
				af.on_half(int(P.hd.at))   # the cue the sim sends on the landing tick (the lunge may move it, so it is said again each tick until the blow lands)
		main.frame(1.0 / 60.0)
		var m: Dictionary = _hz_marks(S, 2)
		var now: Dictionary = {"head": Vector2(m.head.x - m.pelvis.x, m.head.y), "hand": (m.hr.y + m.hl.y) * 0.5}   # the body's own space, as _pr_run reads it
		if float(M.hd.worth) < worth:
			pend = false
			worth = float(M.hd.worth)
			out.hits.append({"at": t, "before": prev, "seen": []})
		for h in out.hits:
			if t - int(h.at) <= 13:
				h.seen.append(now)
		prev = now
	out.blows = int(af._hd_blows)
	out.reels = int(af.debug.get("horde_reels", 0))
	out.halves = int(af.debug.get("horde_halves", 0))
	return out


func _fh_move(h: Dictionary) -> float:
	# how far the head goes from the stance the blow found. Not from where it settles after: a struck body is held a moment and settles a few units further forward than it stood, which would count as the blow's move
	var worst: float = 0.0
	for i in range(1, 6):
		worst = maxf(worst, (Vector2(h.seen[i].head) - Vector2(h.before.head)).length())
	return worst


func _test_flurry_half() -> void:
	var was_hv: bool = RenderAnim.hit_variants
	RenderAnim.hit_variants = false   # the generic hit reaction under a reel is drawn with variety (which blows came before picks it): off, so the rows read the reels
	var was_m: bool = RenderAnim.reduced_motion
	var was_p: bool = RenderAnim.horde_poses
	RenderAnim.horde_poses = true
	var whole: Dictionary = _fh_run("w", 24)
	var half: Dictionary = _fh_run("h", 24)
	var mw: float = _fh_move(whole.hits[0]) if whole.hits.size() == 1 else -1.0
	var mh: float = _fh_move(half.hits[0]) if half.hits.size() == 1 else -1.0
	_expect(mw >= 10.0 and mh >= 1.5 and mh <= 0.4 * mw, "flurry half: a half moves the head %.1f units where a whole light moves it %.1f (at most 0.4 of it, at least 1.5)" % [mh, mw])
	# a half takes no turn of the two reels: whole, half, whole is back, then folded (hands high, then low)
	var seq: Dictionary = _fh_run("whw", 24)
	var four: Dictionary = _fh_run("wwhw", 24)
	if seq.hits.size() == 3 and four.hits.size() == 4:
		var hand_a: float = seq.hits[0].seen[3].hand
		var hand_c: float = seq.hits[2].seen[3].hand
		var hand_d: float = four.hits[3].seen[3].hand
		var hand_b: float = four.hits[1].seen[3].hand
		_expect(int(seq.reels) == 2 and int(seq.halves) == 1 and hand_a - hand_c >= 14.0, "flurry half: a half takes no turn of the two reels (whole, half, whole: %d reels, %d half; the first reel's hands at %.0f, the third light's at %.0f)" % [int(seq.reels), int(seq.halves), hand_a, hand_c])
		_expect(int(four.reels) == 3 and hand_d - hand_b >= 14.0 and absf(four.hits[0].seen[3].hand - hand_d) < absf(hand_d - hand_b), "flurry half: whole, whole, half, whole: the last light is the third whole one, so it throws back again like the first (nearer the first's hands than the second's) (%d reels; hands: first %.0f, second %.0f, last %.0f)" % [int(four.reels), four.hits[0].seen[3].hand, hand_b, hand_d])
	else:
		_expect(false, "flurry half: the staged lights landed (%d and %d of 3 and 4)" % [seq.hits.size(), four.hits.size()])
	# a half on a winding grunt still shrugs, and the half adds nothing to it
	for kd in [2, 3]:
		var sh1: Array = _gs_run(kd, "shrug")
		var sh2: Array = _gs_run(kd, "shrug_half")
		var worst_d: float = 0.0
		for i in range(mini(sh1.size(), sh2.size())):
			worst_d = maxf(worst_d, (sh1[i].head - sh2[i].head).length())
		_expect(sh1.size() >= 34 and sh2.size() >= 34 and worst_d < 0.001 and int(sh2[7].shrugs) == 1 and int(sh2[7].reacts) == int(sh1[7].reacts), "flurry half: a half on a winding %s still shrugs, and looks as a whole light's shrug does (worst %.4f units apart)" % ["bruiser" if kd == 2 else "speedster", worst_d])
	# a half inside a whole reel adds nothing of its own
	var inside: Dictionary = _fh_run("wh", 8)
	_expect(inside.hits.size() == 2 and int(inside.reels) == 1 and int(inside.halves) == 0, "flurry half: a half that lands while a whole reel is up shows nothing of its own (%d reel, %d nudge)" % [int(inside.reels), int(inside.halves)])
	RenderAnim.reduced_motion = true
	var rh: Dictionary = _fh_run("h", 24, true)
	_expect(rh.hits.size() == 1 and _fh_move(rh.hits[0]) >= 1.0, "flurry half: still seen under Reduce motion (%.1f units)" % (_fh_move(rh.hits[0]) if rh.hits.size() == 1 else -1.0))
	RenderAnim.reduced_motion = false
	# the cue finds its body by the key and tells it
	var S: SimState = _hz_start(7)
	var ce := SimState.FxEvent.new()
	ce.type = "cue"
	ce.tick = S.tick
	ce.actor = 0.0
	ce.kind = "horde_blow"
	ce.text = "half"
	ce.source = String(S.fighters[3].keys)
	RenderAnim.consume(S, [ce])
	var a3: AnimFighter = RenderAnim.fighter(S, S.fighters[3])
	var a2: AnimFighter = RenderAnim.fighter(S, S.fighters[2])
	_expect(a3._hf_tick == S.tick and a2._hf_tick != S.tick, "flurry half: the cue's key finds the body it is said of (slot 3 told %s, slot 2 not %s)" % [str(a3._hf_tick == S.tick), str(a2._hf_tick != S.tick)])
	RenderAnim.reduced_motion = was_m
	RenderAnim.hit_variants = was_hv
	RenderAnim.horde_poses = was_p


## A pack body felled in a horde match (weight 3 launched, 2 sent) with fall flight off or on, followed for `n` ticks wherever the sim keeps it: held = ticks in the fallen phase, peak_head = the highest the drawn head
## reaches from tick 12 on, last_head = its height on its last tick in that phase, moved = it ended in a flight slot. The body is the one felled, found by object each tick (the carry moves it from slot 2).
func _hz_fall(flight: bool, w: int, n: int, roof: bool = false, seed: int = 7) -> Dictionary:
	var roof_was: bool = WorldBrunt.roofOn()
	WorldBrunt.setRoof(roof)   # the row sets its own switch: a sent body flies the plain arc, or the roof's (a longer, tumbling one) when asked
	var out: Dictionary = _hz_fall_run(flight, w, n, seed, roof)
	WorldBrunt.setRoof(roof_was)
	return out


## The place for a roof send, chosen before play: the director's t21 way (sim/director, _roofPlace), the first along the towns with three row-1
## houses in the send's reach. It moves the seat to try each spot; the caller puts him back.
func _hz_roof_place(S: SimState) -> Dictionary:
	var A = S.fighters[0]
	var x0: float = A.x
	var hs: Array = []
	for k in range(S.buildings.size()):
		var b = S.buildings[k]
		if WorldBrunt.roofTarget(b) and b.row == 1.0 and b.z <= WorldBrunt.BR_Z_FRONT and -b.z <= WorldBrunt.BR_Z_BACK:
			var d: float = SimWrap.sdx(x0, b.x)
			hs.append([d if d >= 0.0 else d + SimConst.W, k])
	hs.sort_custom(func(p, q): return p[0] < q[0] or (p[0] == q[0] and p[1] < q[1]))
	var tried: int = 0
	for h in hs:
		var b = S.buildings[int(h[1])]
		var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		for off in [0.0, 600.0, -600.0]:
			var x: float = SimWrap.wrap(b.x + off)
			var g: float = WorldTerrain.groundY(S, x)
			tried += 1
			if g > top + 3.0 * DirBands.BH or WorldTerrain.seaAt(S, x) or WorldWater.surfaceAt(S, x) > g + 1.0 or not WorldBrunt.startClearAt(S, x):
				continue
			A.x = x
			A.y = top + 5.0 * DirBands.BH
			var near: int = WorldBrunt.roofCandidates(S, A, A).filter(func(q): return S.buildings[int(q)].row == 1.0).size()
			if near >= 3:
				return {"ok": true, "x": x, "top": top, "said": "the place at %.0f, %.0f body heights along from today's start at %.0f: %d row-1 houses in the send's reach, the roof %.1f body heights over the ground there; %d spots tried" % [x, SimWrap.sdx(x0, x) / DirBands.BH, x0, near, (top - g) / DirBands.BH, tried]}
	return {"ok": false, "x": x0, "top": 0.0, "said": "%d row-1 houses near the fight's plane, %d spots tried" % [hs.size(), tried]}


func _hz_over_house(S: SimState, P, spot: Dictionary) -> void:
	if not spot.ok:
		return
	P.x = spot.x
	P.y = float(spot.top) + 5.0 * DirBands.BH
	P.vx = 0.0
	P.vy = 0.0


func _hz_fall_run(flight: bool, w: int, n: int, seed: int = 7, over_house: bool = false) -> Dictionary:
	_sm(seed, {"p1": false, "p2": true}, {"horde": true, "hordeFlight": flight})
	var S: SimState = main.host.S
	var out: Dictionary = {"struck": -1, "house": -1, "place": "", "staged": false, "held": 0, "peak_head": 0.0, "last_head": 999.0, "moved": false, "tail": 0.0, "heads": [], "pick": "", "why": "", "limp": 0.0, "gone": false, "down": 0.0, "down_n": 0, "down_k": -1, "raw": 0.0, "at": ""}
	var spot: Dictionary = {"ok": false}
	if over_house:
		var at0: Vector2 = Vector2(S.fighters[0].x, S.fighters[0].y)
		spot = _hz_roof_place(S)
		S.fighters[0].x = at0.x
		S.fighters[0].y = at0.y
		out.place = String(spot.said)
	var M = null
	while main.host.ticks < 600 and M == null:
		main.frame(1.0 / 60.0)
		var G = S.fighters[2]
		if G.hd.phase == 2 and not G.out and main.host.ticks > 150:
			if over_house:
				_hz_over_house(S, S.fighters[0], spot)   # the planner offers a roof send only down into a house below, in reach
			G.x = SimWrap.wrap(S.fighters[0].x + 60.0)
			G.y = S.fighters[0].y
			DirHorde.roofWhyForTests = over_house
			DirHorde.roofWhyLog.clear()
			DirHorde._fell(S, S.fighters[0], G, w)
			for row in DirHorde.roofWhyLog:
				out.pick = String(row[4])
				out.why = String(row[3])
			DirHorde.roofWhyForTests = false
			M = G
	if M == null:
		return out
	out.staged = true
	var hp0: Array = []
	for b in S.buildings:
		hp0.append(b.hp if b.alive else -1.0)
	for k in range(n):
		var px: float = M.x
		main.frame(1.0 / 60.0)
		if over_house and int(out.struck) < 0:   # a house takes the body: its hp drops with the body at its footprint (a plain landing also takes a sent body away)
			for bi in WorldStructures.along(S, px, px, 600.0):
				var b = S.buildings[bi]
				var hn: float = b.hp if b.alive else -1.0
				if hn < float(hp0[bi]) - 0.01 and minf(absf(SimWrap.sdx(b.x, px)), absf(SimWrap.sdx(b.x, M.x))) < b.w * 0.5 + 100.0:
					out.struck = k
					out.house = bi
					break
		var j: int = S.fighters.find(M)
		if j < 0:
			break
		out.moved = j >= SimHorde.placeEnd()
		if M.out:
			out.gone = true   # a roof send ends in the house: the sim takes the body away (it does not come down), and its place may refill the same object later
		if M.hd.phase != 6:
			continue
		out.held += 1
		var mm: Dictionary = _hz_marks(S, j)
		out.last_head = float(mm.head.y)
		var ta: AnimFighter = mm.af
		if not M.out and float(ta.get("_hd_limp")) >= 0.999 and float(S.T) - float(ta.get("_hd_t0")) >= 12.0 / 60.0:   # fully limp, the blend over, still drawn
			if int(out.down_k) < 0:
				out.down_k = k
			out.down_n += 1
			# the pose's own head and hips: solve turns a low limp body against the view's spin (the view turns it back), so that turn comes off first
			var phi: float = wrapf(float(M.rot), -PI, PI) * (-1.0 if ta.vface < 0.0 else 1.0) * float(ta.get("_hd_flat")) * float(ta.get("_hd_limp"))
			var pv := Vector3(0.0, FighterView.PIVOT_Y, 0.0)
			var own_h: Vector3 = pv + Quaternion(Vector3(0, 0, 1), -phi) * (Vector3(mm.head) - pv)
			var own_p: Vector3 = pv + Quaternion(Vector3(0, 0, 1), -phi) * (Vector3(mm.pelvis) - pv)
			if maxf(own_h.y, own_p.y) > float(out.down):
				out.at = "tick %d head %.1f hips %.1f flat %.2f wall %s slide_beat %s roll %s finish %s state %s" % [k, own_h.y, own_p.y, float(ta.get("_hd_flat")), str(not (ta.get("_wb") as Dictionary).is_empty()), str(ta.get("_sp_beat")), str(ta.get("_ro_on")), str(ta.get("_fin_on")), M.state]
			out.down = maxf(out.down, maxf(own_h.y, own_p.y))
			out.raw = maxf(out.raw, float(mm.head.y))
		if k >= 12:
			out.limp = maxf(out.limp, float(mm.head.y))   # the pose itself (the body's own space, before the view turns it by the sim's rot)
		# the head as drawn: the view spins a launched body about its middle by the sim's rot (FighterView), so it is read through that turn
		var a6: AnimFighter = mm.af
		var piv := Vector3(0.0, FighterView.PIVOT_Y, 0.0)
		var drawn: Vector3 = piv + Quaternion(Vector3(0, 0, 1), -wrapf(float(M.rot), -PI, PI) * (-1.0 if a6.vface < 0.0 else 1.0)) * (Vector3(mm.head) - piv)
		out.heads.append(absf(drawn.y))
		if k >= 12:
			out.peak_head = maxf(out.peak_head, absf(drawn.y))
	var hn: int = out.heads.size()
	for q in range(maxi(hn - 4, 0), hn):
		out.tail = maxf(out.tail, float(out.heads[q]))
	return out



## Every match this check starts is the kind it names: a setup that names no "horde" plays a Pile-On when the data's horde switch is on (SimCore.newMatch; Orb's LAN build turns it on), and the game itself always
## names the mode (render/core/main.gd _horde_part). So a one-on-one scene says "horde": false; a horde scene names true itself.
func _sm(seed: int, ai: Dictionary = {}, setup = null) -> void:
	if setup == null:
		setup = main._match_setup(seed)   # what start_match makes of no setup (the manual plain one), now naming the mode
	if setup is Dictionary and not setup.has("horde"):
		setup = setup.duplicate()
		setup["horde"] = false
	main.start_match(seed, ai, setup)


func _hz_start(seed: int) -> SimState:
	_sm(seed, {"p1": false, "p2": true}, {"horde": true})
	return main.host.S


func _hz_kind(S: SimState, kind: int) -> void:
	# the kind of every pack body that is arriving or in the crowd, so its wind-up is that kind's (the wave's own mix is a keyed draw)
	for k in range(2, 5):
		var g = S.fighters[k]
		if not g.out and g.hd.kind != 0 and (g.hd.phase == 1 or g.hd.phase == 2):
			g.hd.kind = kind
			g.hd.worth = 99.0


func _hz_marks(S: SimState, i: int) -> Dictionary:
	var af: AnimFighter = RenderAnim.fighter(S, S.fighters[i])
	return {"head": af.socket("head"), "pelvis": af.socket("pelvis"), "hr": af.socket("hand_r"), "hl": af.socket("hand_l"), "af": af}


## Every tick of a pack body's wind-up and swing, from the finished pose: [phase, marks].
func _hz_tell(kind: int) -> Array:
	var S: SimState = _hz_start(7)
	var rec: Array = []
	var swung: int = 0
	while main.host.ticks < 800 and swung < 10:
		_hz_kind(S, kind)
		main.frame(1.0 / 60.0)
		var M = S.fighters[2]
		if M.hd.phase == 3 or M.hd.phase == 4:
			var m: Dictionary = _hz_marks(S, 2)
			rec.append([int(M.hd.phase), m])
			if M.hd.phase == 4:
				swung += 1
	return rec


## A seat's own blow in a horde match (docs/animation/horde-strikes.md). The sim has no exchange there: it sends the press's weight (f.hd.w) and landing tick (f.hd.at), and the body draws the strike from a private record of it.
## One blow staged the way `_test_horde_poses` stages its scenes: a pack body brought to `far` units from the first seat, a press of weight w thrown at it through the director's own hook, then every frame read until the follow-through is over.
func _hs_blow(w: int, far: float, spoil: bool = false) -> Dictionary:
	var S: SimState = _hz_start(7)
	var P = S.fighters[0]
	var staged: bool = false
	while main.host.ticks < 600 and not staged:
		main.frame(1.0 / 60.0)
		var M = S.fighters[2]
		if M.hd.phase == 2 and not M.out and main.host.ticks > 150:
			M.hd.worth = 99.0
			M.x = SimWrap.wrap(P.x + far)
			M.y = P.y
			DirHorde._throwAt(S, P, w, 2)   # at the body staged, whatever the seat's kept target is (with the kept target on, _throw picks by the held stick and the leash: another body)
			staged = true
	var af: AnimFighter = RenderAnim.fighter(S, P)
	var land: int = int(P.hd.at)
	var out: Dictionary = {"land": land, "parts": {}, "contact_ci_w": -1.0, "contact_dt": 99.0, "rush": false, "travel": 0.0, "frames": 0, "ci_after": 0.0}
	var hand0: Vector3 = af.socket("hand_r")
	var foot0: Vector3 = af.socket("foot_r")
	var c0: int = int(af.debug.get("contact_frames", 0))
	var g0: int = int(af.debug.get("gap_n", 0))
	var t_land: float = S.T + float(land - S.tick) * (1.0 / 60.0)
	var held_x: float = float(S.fighters[2].x)
	for k in range(44):
		if main.host.ticks < land:
			# the body stays where it was put until the blow lands: the pack steers to its circle's place at up to 1,000 units a second (2026-12-15), so a body left alone flew through the seat and the lunge ended past it,
			# the target behind the striker and no contact to read
			S.fighters[2].x = held_x
			S.fighters[2].vx = 0.0
		if spoil and main.host.ticks == land - 5:
			P.hd.at = 0   # a pack blow on the seat spoils its blow (the sim clears the tick)
		if int(P.hd.at) != 0 and int(P.hd.at) != land:
			land = int(P.hd.at)   # the sim paces a lunge and moves its landing: the rows read the tick it lands on
			t_land = S.T + float(land - S.tick) * (1.0 / 60.0)
			out.land = land
		main.frame(1.0 / 60.0)
		out.frames += 1
		if af._part != "":
			out.parts[af._part] = true
		if main.host.ticks == land:
			out.contact_ci_w = af._ci_w
			out.contact_dt = absf(af._ci_tc - t_land)
		if main.host.ticks > land + 1:
			out.ci_after = maxf(float(out.ci_after), af._ci_w)
		if af._rushing:
			out.rush = true
		out.travel = maxf(float(out.travel), maxf(af.socket("hand_r").distance_to(hand0), af.socket("foot_r").distance_to(foot0)))
	out["contact_frames"] = int(af.debug.get("contact_frames", 0)) - c0
	out["gap_n"] = int(af.debug.get("gap_n", 0)) - g0
	out["gap"] = float(af.debug.get("gap_max", 0.0))
	out["strikes"] = af._hs_n
	return out


## The juggle's pictures (docs/animation/juggle.md). The sim has no juggle yet, so a pack body of a real horde match is staged by hand: the sim is not stepped, the body's height and fall speed are set and Encounter's cues are said
## through the views' own consume, then the body is solved tick by tick.
func _jg_off(af: AnimFighter, id: String) -> float:
	var want: AnimPose = AnimData.pose(id)
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var a := PackedVector3Array()
	a.resize(AnimRig.N)
	var b := PackedVector3Array()
	b.resize(AnimRig.N)
	AnimPose.fk(af.q, af.hips, gq, a)
	AnimPose.fk(want.q, want.hips, gq, b)
	var worst: float = 0.0
	for i in range(AnimRig.N):
		worst = maxf(worst, a[i].distance_to(b[i]))
	return worst


## The body's lean as the screen shows it: pelvis to neck in the pose, with the view's turn by the sim's rot taken on top (the pose is mirrored with the facing).
func _jg_lean(q: Array[Quaternion], hips: Vector3) -> float:
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var gp := PackedVector3Array()
	gp.resize(AnimRig.N)
	AnimPose.fk(q, hips, gq, gp)
	var v: Vector3 = gp[AnimRig.index["neck"]] - gp[AnimRig.index["pelvis"]]
	return atan2(v.y, v.x)


func _jg_seen_angle(af: AnimFighter, M) -> float:
	return _jg_lean(af.q, af.hips) - float(M.rot) * (-1.0 if af.vface < 0.0 else 1.0)


func _jg_pose_angle(id: String) -> float:
	var p: AnimPose = AnimData.pose(id)
	return _jg_lean(p.q, p.hips)


func _jg_run(S: SimState, M, n: int, seen: Dictionary) -> AnimFighter:
	var af: AnimFighter = null
	for i in range(n):
		S.tick += 1
		S.T += 1.0 / 60.0
		af = RenderAnim.solve(S, M)
		seen.viol = int(seen.viol) + AnimJoints.violations(af.q, "").size()
	return af


func _jg_cue(S: SimState, M, kind: String, cam: String, bark: String) -> void:
	S.out.fx.clear()
	SimFx.cue(S, M, kind, cam, bark)
	RenderAnim.consume(S, S.out.fx)
	S.out.fx.clear()


func _jg_hash(on: bool) -> int:
	RenderAnim.juggle_poses = on
	_sm(7, {"p1": false, "p2": true}, {"horde": true, "juggle": false})
	var S: SimState = main.host.S
	var h: int = 0
	for t in range(600):
		var P = S.fighters[0]
		if t > 150 and t % 36 == 0 and not P.out and P.hd.at == 0:
			DirHorde._throw(S, P, 1 + (t / 36) % 3)
		main.frame(1.0 / 60.0)
		for f in S.fighters:
			var af: AnimFighter = RenderAnim.fighter(S, f)
			h = hash([h, af.q, af.hips, af.root_off])
	return h


## Blows at broken bodies, thrown by the director with the juggle on: each draws the piece its press drew.
func _jg_press_row() -> void:
	var S: SimState = _hz_start(7)
	S.jugOn = true
	var A = S.fighters[0]
	var qi: int = -1
	var due: int = -1
	var want: String = ""
	var had: Array = []
	var presses: int = 0
	var compared: int = 0
	var wrong: Array = []
	var names: Dictionary = {}
	while main.host.ticks < 3000 and compared < 8:
		if qi >= 0 and (S.fighters[qi].out or (S.fighters[qi].hd.phase != 2 and not DirHorde.broken(S.fighters[qi]))) and due < 0:
			qi = -1
		if qi < 0 and main.host.ticks > 150:
			for i in range(SimHorde.seats, S.fighters.size()):
				if S.fighters[i].hd.phase == 2 and not S.fighters[i].out:
					qi = i
					break
		if qi >= 0 and due < 0 and int(A.hd.at) == 0 and not A.out and A.hd.phase != 7:
			var Q = S.fighters[qi]
			Q.x = SimWrap.wrap(A.x + 60.0)
			Q.y = A.y
			S.horde.mark[0] = qi
			had = RenderAnim.fighter(S, A)._hs_pick.keys()
			S.out.fx.clear()
			if not DirHorde.broken(Q):
				DirHorde._break(S, A, Q, 1 if presses % 4 != 3 else 2, 0)
				RenderAnim.consume(S, S.out.fx)   # (its break, said as in a match)
				S.out.fx.clear()
			DirHorde._throwAt(S, A, 1 + presses % 3, qi)
			RenderAnim.consume(S, S.out.fx)
			S.out.fx.clear()
			presses += 1
			want = AnimData.resolve_strike(RenderAnim.fighter(S, A).pair_key, DirHorde.pressPiece(S, A))
			var fin: String = RenderAnim.fighter(S, A)._fin_way
			if fin != "" and RenderAnim.fighter(S, A)._fin_piece(A, fin) != "":
				want = RenderAnim.fighter(S, A)._fin_piece(A, fin)   # (a finishing blow throws the finisher's own fist, not the piece the press drew)
			due = int(A.hd.at) if int(A.hd.at) != 0 else -1
		if due >= 0 and S.tick < due:
			S.fighters[qi].x = SimWrap.wrap(A.x + 60.0)
			S.fighters[qi].vx = 0.0
		main.frame(1.0 / 60.0)
		if due >= 0 and S.tick >= due + 2:
			var picks: Dictionary = RenderAnim.fighter(S, A)._hs_pick
			for key in picks:
				if not had.has(key) and want != "":
					compared += 1
					names[want] = true
					if String(picks[key]) != want:
						wrong.append("%s for %s" % [picks[key], want])
					break
			due = -1
	_expect(compared >= 8 and wrong.is_empty(), "juggle poses: %d blows at broken bodies draw the piece their press drew (%d different; wrong: %s)" % [compared, names.size(), str(wrong)])


func _test_horde_juggle() -> void:
	AnimData.load_every_wave()
	var was_p: bool = RenderAnim.horde_poses
	var was_j: bool = RenderAnim.juggle_poses
	var was_s: bool = RenderAnim.horde_strikes
	RenderAnim.horde_poses = true
	RenderAnim.juggle_poses = true
	RenderAnim.horde_strikes = true
	var S: SimState = _hz_start(7)
	var k: int = -1
	while main.host.ticks < 600 and k < 0:
		main.frame(1.0 / 60.0)
		if main.host.ticks > 150:
			for i in range(SimHorde.seats, S.fighters.size()):
				if S.fighters[i].hd.phase == 2 and not S.fighters[i].out:
					k = i
					break
	_expect(k >= 0, "juggle poses: a pack body stands in the crowd to stage the juggle on")
	if k < 0:
		return
	var M = S.fighters[k]
	var floor_y: float = SimFighter.floorFor(S, M, M.x, 0.0)
	var H := "hz.hold.jg_"
	var seen: Dictionary = {"viol": 0}
	var lines: Array = []
	M.rot = 0.0
	M.slide = 0.0
	M.vx = 0.0
	M.y = floor_y + 300.0
	M.vy = 100.0
	# a list of steps: what is said or set, the ticks run, the pose wanted
	var steps: Array = [
		["a light break, popped up", ["horde_break", "light", "bruiser"], 100.0, 300.0, 3, H + "break_up"],
		["the rise, nothing said", [], 100.0, 300.0, 24, H + "hang"],
		["falling", [], -600.0, 300.0, 12, H + "fall"],
		["driven down fast", [], -1600.0, 300.0, 3, H + "slam_drive"],
		["a blow up into it", ["horde_juggle", "1", "medium/up"], 100.0, 300.0, 3, H + "hit_arch"],
		["another the same way", ["horde_juggle", "2", "medium/up"], 100.0, 300.0, 3, H + "hit_turn"],
		["one along", ["horde_juggle", "3", "heavy/along"], 100.0, 300.0, 3, H + "hit_fold"],
		["lands and lies open", [], 0.0, 0.0, 30, H + "open"],
		["a blow on the ground bounces it", ["horde_bounce", "", ""], 300.0, 20.0, 4, H + "bounce_rise"],
		["the slam", ["horde_slam", "", "B"], 0.0, 0.0, 3, H + "slam_hit"],
		["down after it", ["horde_fall", "down", "bruiser"], 0.0, 0.0, 30, "down.ko"],
	]
	for st in steps:
		M.vy = float(st[2])
		M.y = floor_y + float(st[3])
		if not st[1].is_empty():
			_jg_cue(S, M, st[1][0], st[1][1], st[1][2])
		var af: AnimFighter = _jg_run(S, M, int(st[4]), seen)
		var off: float = _jg_off(af, String(st[5]))
		lines.append("%s %.1f" % [String(st[5]).replace(H, ""), off])
		_expect(off <= 1.0, "juggle poses: %s draws %s (%.1f units off; 1 allowed)" % [st[0], st[5], off])
	_expect(int(seen.viol) == 0, "juggle poses: %d joints past a limit over the whole juggle, blends included (0 wanted)" % int(seen.viol))
	# the sim spins a sent body (up to 16 radians a second): what is seen tumbles at a share of that and never snaps as the angle wraps, and a hit pose eases upright
	RenderAnim.horde_fresh(S, M)
	M.hd.phase = 2
	M.y = floor_y + 300.0
	M.vy = 100.0
	M.rot = 0.0
	_jg_cue(S, M, "horde_break", "light", "bruiser")
	_jg_run(S, M, 20, seen)
	var prev: float = 0.0
	var jump: float = 0.0
	var travel: float = 0.0
	for t in range(90):
		M.rot = float(M.rot) + 16.0 / 60.0
		var st_af: AnimFighter = _jg_run(S, M, 1, seen)
		var a: float = _jg_seen_angle(st_af, M)
		if t > 0:
			var d: float = wrapf(a - prev, -PI, PI)
			jump = maxf(jump, absf(d))
			travel += d
		prev = a
	var want_travel: float = 89.0 * 16.0 / 60.0 * float(AnimData.horde.juggle.spin_keep)
	_expect(jump <= 0.2 and absf(absf(travel) - want_travel) <= 1.0, "juggle poses: a broken body spun by the sim tumbles smoothly (most %.2f radians in a tick, 0.2 allowed) at its share (%.1f radians in 1.5 s, %.1f wanted)" % [jump, absf(travel), want_travel])
	_jg_cue(S, M, "horde_juggle", "1", "heavy/up")
	for t in range(14):
		M.rot = float(M.rot) + 16.0 / 60.0
		_jg_run(S, M, 1, seen)
	var st_hit: AnimFighter = RenderAnim.fighter(S, M)
	var lean_off: float = absf(wrapf(_jg_seen_angle(st_hit, M) - _jg_pose_angle(H + "hit_arch"), -PI, PI))
	_expect(lean_off <= 0.25, "juggle poses: a hit pose is shown upright however the body was tumbling (%.2f radians off its own lean; 0.25 allowed)" % lean_off)
	M.rot = 0.0
	# an unbroken body struck off the ground reels with its legs hanging
	var had: bool = S.jugOn
	S.jugOn = true   # the airborne reel is drawn once the match's own switch is on
	RenderAnim.horde_fresh(S, M)
	M.hd.phase = 5
	M.y = floor_y + 200.0
	M.vy = 0.0
	M.hd.t = S.tick + 30
	var air: AnimFighter = _jg_run(S, M, 4, seen)
	var air_off: float = minf(_jg_off(air, H + "air_reel_a"), _jg_off(air, H + "air_reel_b"))
	var stood: float = minf(_jg_off(air, "hz.hold.reel_back"), _jg_off(air, "hz.hold.reel_fold"))
	_expect(air_off <= 5.0 and stood >= air_off + 4.0, "juggle poses: a blow on an unbroken body in the air draws the airborne reel (%.1f units off it, 5 allowed; %.1f off the standing reel)" % [air_off, stood])
	S.jugOn = had
	# the bruiser's guard: a guarded blow's jolt, and the standing guard while the director says it is up (a stand-in for DirHorde.guardUp)
	RenderAnim.horde_fresh(S, M)
	M.hd.phase = 2
	M.hd.kind = 2
	M.y = floor_y
	_jg_run(S, M, 4, seen)
	_jg_cue(S, M, "horde_guard", "front", "")
	var gj: AnimFighter = _jg_run(S, M, 2, seen)
	var jolt_off: float = _jg_off(gj, H + "guard_jolt")
	var stub := GDScript.new()
	stub.source_code = "extends RefCounted\nstatic func guardUp(_S, _f) -> bool:\n\treturn true\n"
	stub.reload()
	AnimFighter._guard_script = stub
	AnimFighter._guard_has = 1
	var gs: AnimFighter = _jg_run(S, M, 30, seen)
	var guard_off: float = _jg_off(gs, H + "guard")
	var unguarded: float = _jg_off(gs, "hz.hold.square")
	AnimFighter._guard_has = -1
	AnimFighter._guard_script = null
	_expect(jolt_off <= 5.0 and guard_off <= 5.0 and unguarded >= guard_off + 4.0, "juggle poses: a guarded blow draws the jolt (%.1f units off; 5 allowed) and a guarding bruiser stands in the guard (%.1f off it, 5 allowed; %.1f off the square-up)" % [jolt_off, guard_off, unguarded])
	# the seat's piece: a slam drives down; no rise after a rise; no stomp and nothing at the head on a body on the ground
	var P = S.fighters[0]
	var paf: AnimFighter = RenderAnim.fighter(S, P)
	var ex = DirExchange.newEx(P, M, "heavy")
	var slam_b: String = paf._juggle_pick(S, P, ex, 0, {"slam": true, "bk": 3}, true, "pr.uppercut")
	var slam_y: String = paf._juggle_pick(S, P, ex, 0, {"slam": true, "bk": 2}, false, "pr.uppercut")
	var rival_was: String = P.id
	P.id = "RIVAL"
	var slam_r: String = paf._juggle_pick(S, P, ex, 0, {"slam": true, "bk": 3}, true, "w1.uppercut")
	P.id = rival_was
	RenderAnim.horde_fresh(S, M)
	M.y = floor_y + 300.0
	_jg_cue(S, M, "horde_break", "medium", "bruiser")
	paf._hs_rose = true
	var after_rise: String = paf._juggle_pick(S, P, ex, 0, {"bk": 2}, false, "pr.uppercut")
	M.y = floor_y
	paf._hs_rose = false
	var on_ground: String = paf._juggle_pick(S, P, ex, 1, {"bk": 3}, true, "pr.stomp")
	var rising: Array = AnimData.horde.juggle.rising
	_expect(slam_b == "pr.axe_kick" and slam_y == "pz.spike_heel" and slam_r == "ru.su_heel", "juggle poses: a slam's piece drives down (B %s, a down strike %s, the Anti-hero's B %s)" % [slam_b, slam_y, slam_r])
	_expect(not rising.has(after_rise), "juggle poses: a rising blow is not followed by another on a body in the air (%s after a rise)" % after_rise)
	_expect(on_ground != "pr.stomp" and String(AnimData.keysets[on_ground].get("target", "chest")) != "head", "juggle poses: on a body on the ground no stomp and nothing at the head (%s)" % on_ground)
	# every key set the data names exists
	var missing: Array = []
	for id in AnimData.horde.juggle.rising + AnimData.horde.juggle.no_ground:
		if not AnimData.keysets.has(String(id)):
			missing.append(id)
	_expect(missing.is_empty(), "juggle poses: every key set the data lists exists (missing %s)" % str(missing))
	# a press at a broken body: what is drawn is the piece the director drew at the press (DirHorde.pressPiece), through its own throws
	_jg_press_row()
	# a real press said to slam, through the director's own throw
	S = _hz_start(7)
	var thrown: bool = false
	var parts: Dictionary = {}
	var whole: float = 0.0
	var land: int = -1
	while main.host.ticks < 700 and (not thrown or main.host.ticks <= land + 8):
		var Q = S.fighters[2]
		var A = S.fighters[0]
		if not thrown and Q.hd.phase == 2 and not Q.out and main.host.ticks > 150:
			Q.hd.worth = 99.0
			Q.x = SimWrap.wrap(A.x + 60.0)
			Q.y = A.y
			S.out.fx.clear()
			SimFx.cue(S, A, "horde_blow", "start", "slam")
			RenderAnim.consume(S, S.out.fx)
			S.out.fx.clear()
			DirHorde._throwAt(S, A, 3, 2)
			land = int(A.hd.at)
			thrown = true
		if thrown and main.host.ticks < land:
			Q.x = SimWrap.wrap(A.x + 60.0)
			Q.vx = 0.0
		main.frame(1.0 / 60.0)
		if thrown:
			var af2: AnimFighter = RenderAnim.fighter(S, A)
			if int(A.hd.at) != 0:
				land = int(A.hd.at)
			if af2._part != "":
				parts[af2._part] = true
			if main.host.ticks == land:
				whole = af2._ci_w
	_expect(parts.keys() == ["pr.axe_kick"] and whole >= 0.99, "juggle poses: a press said to slam draws the drop piece (%s) with its contact solve whole on the landing tick (%.2f)" % [str(parts.keys()), whole])
	# off: the cues draw nothing
	RenderAnim.juggle_poses = false
	var S2: SimState = main.host.S
	var B = S2.fighters[2]
	RenderAnim.horde_fresh(S2, B)
	_jg_cue(S2, B, "horde_break", "light", "fodder")
	_expect(RenderAnim.fighter(S2, B)._jg.is_empty(), "juggle poses: with --no-juggle-poses a break draws nothing")
	# with the sim sending no juggle (its switch off), a horde match is drawn exactly as without this layer
	var with_it: int = _jg_hash(true)
	var without: int = _jg_hash(false)
	_expect(with_it == without, "juggle poses: with no juggle from the sim a horde match is drawn exactly as without the layer (pose hash %d against %d)" % [with_it, without])
	RenderAnim.juggle_poses = was_j
	RenderAnim.horde_poses = was_p
	RenderAnim.horde_strikes = was_s
	print("juggle poses: %s; air reel %.1f, jolt %.1f, guard %.1f; slam %s/%s/%s, after a rise %s, on the ground %s; a real slam press %s" % [" | ".join(lines), air_off, jolt_off, guard_off, slam_b, slam_y, slam_r, after_rise, on_ground, str(parts.keys())])


# ------------------------------------------------------------------ the aimed finisher's follow-through (docs/animation/finish-hold.md)

## A seat stood still in a real horde match; the sim is not stepped: Encounter's cues and the sim's tick mark are said through the views' own consume.
func _fh_tick(S: SimState, A, n: int) -> AnimFighter:
	var af: AnimFighter = null
	for k in range(n):
		S.tick += 1
		S.T += 1.0 / 60.0
		S.out.fx.clear()
		SimFx.tickMark(S, 1.0 / 60.0, false)
		RenderAnim.consume(S, S.out.fx)
		S.out.fx.clear()
		af = RenderAnim.solve(S, A)
	return af


func _fh_cue(S: SimState, A, text: String, way: String) -> void:
	S.out.fx.clear()
	SimFx.cue(S, A, "horde_blow", text, String(S.fighters[2].keys))
	S.out.fx[S.out.fx.size() - 1].cause = way
	RenderAnim.consume(S, S.out.fx)
	S.out.fx.clear()


func _fh_still(S: SimState, A) -> void:
	A.rush = null
	A.state = "free"
	A.stunTicks = 0
	A.vx = 0.0
	A.vy = 0.0
	SimIntent.clearIntent(A.input)
	A.input.dash = false
	A.input.charge = false
	A.input.rsHeld = false
	A.input.rsStart = false
	RenderAnim.horde_fresh(S, A)


## A finish pressed and landed; the body as it is drawn `after` ticks on from the contact.
func _fh_blow(S: SimState, A, way: String, after: int, hit: String = "land") -> AnimFighter:
	_fh_still(S, A)
	_fh_tick(S, A, 2)
	_fh_cue(S, A, "start", way)
	_fh_tick(S, A, 8)
	_fh_cue(S, A, hit, "")
	return _fh_tick(S, A, after)


## The two hands of a hold as drawn: [highest y, lowest y, gap along x].
func _fh_hands(id: String) -> Array:
	var p: AnimPose = AnimData.pose(id)
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var gp := PackedVector3Array()
	gp.resize(AnimRig.N)
	AnimPose.fk(p.q, p.hips, gq, gp)
	var r: Vector3 = gp[AnimRig.index["hand_r"]]
	var l: Vector3 = gp[AnimRig.index["hand_l"]]
	return [maxf(r.y, l.y), minf(r.y, l.y), absf(r.x - l.x)]


func _test_finish_hold() -> void:
	AnimData.load_every_wave()
	var was: Array = [RenderAnim.finish_hold, RenderAnim.horde_poses, RenderAnim.horde_strikes]
	RenderAnim.finish_hold = true
	RenderAnim.horde_poses = true
	RenderAnim.horde_strikes = true
	var F: Dictionary = AnimData.horde.get("finish", {})
	_expect(not F.is_empty(), "finish hold: data/anim/horde.json has a finish section")
	if F.is_empty():
		return
	var S: SimState = _hz_start(7)
	while main.host.ticks < 200:
		main.frame(1.0 / 60.0)
	var A = S.fighters[0]
	var lines: Array = []
	var viol: int = 0
	var shape: Dictionary = {}
	for way in ["up", "upAway", "across", "downAway", "spike"]:
		var id: String = String(F.poses[way])
		var af: AnimFighter = _fh_blow(S, A, way, 4)
		var off4: float = _jg_off(af, id)
		var w4: float = float(af.debug.get("fin_w", 0.0))
		viol += AnimJoints.violations(af.q, "").size()
		af = _fh_tick(S, A, 8)   # 12 ticks on from the contact
		var w12: float = float(af.debug.get("fin_w", 0.0))
		var off12: float = _jg_off(af, id)
		af = _fh_tick(S, A, 12)   # 24: eased back
		var gone: bool = not af.debug.has("fin")
		var back: float = _jg_off(af, id)
		var h: Array = _fh_hands(id)
		shape[way] = h
		lines.append("%s %.1f/%.1f, back %.0f, hands %.0f/%.0f gap %.0f" % [way, off4, off12, back, h[0], h[1], h[2]])
		_expect(w4 >= 0.99 and off4 <= 10.0 and w12 >= 0.99 and off12 <= 6.0, "finish hold: %s is held in its shape from the blow to tick 12 (weight %.2f then %.2f, %.1f and %.1f units off; 10 then 6 allowed)" % [way, w4, w12, off4, off12])
		_expect(gone and back >= 12.0, "finish hold: %s has eased away by tick 24 (%s, %.0f units from the hold; 12 wanted)" % [way, "gone" if gone else "still on", back])
		_expect(float(h[0]) <= 82.0, "finish hold: %s keeps the hand at head height or lower (%.0f)" % [way, h[0]])
	_expect(viol == 0, "finish hold: %d joints past a limit in the five holds (0 wanted)" % viol)
	_expect(float(shape.up[0]) >= 66.0 and float(shape.upAway[0]) >= 58.0, "finish hold: up and up-and-away carry a hand high (%.0f, %.0f)" % [shape.up[0], shape.upAway[0]])
	_expect(float(shape.across[2]) >= 42.0 and float(shape.spike[0]) <= 34.0 and float(shape.downAway[1]) <= 28.0, "finish hold: across spreads the arms (%.0f), the spike has both hands low (%.0f), down and away one (%.0f)" % [shape.across[2], shape.spike[0], shape.downAway[1]])
	# what ends it: on the tick itself for a blow taken, damage, a lunge or a new blow; within cut_ticks for anything the player does
	var cut: int = int(F.cut_ticks)
	var rows: Array = [
		["a blow taken", "now", func(): A.hd.taken += 1],
		["damage", "now", func(): A.hp = float(A.hp) - 1.0],
		["a lunge at another enemy", "now", func(): A.rush = SimState.Rush.new()],
		["a new blow", "now", func(): _fh_cue(S, A, "start", "")],
		["X", "cut", func(): A.input.light = true],
		["a dodge", "cut", func(): A.input.dodge = true],
		["a guard", "cut", func(): A.input.guard = true],
		["the stick pushed", "cut", func(): A.input.mx = 1.0],
	]
	var ended: Array = []
	for r in rows:
		var hp: float = float(A.hp)
		var af: AnimFighter = _fh_blow(S, A, "across", 4)
		(r[2] as Callable).call()
		var n: int = 1 if r[1] == "now" else cut + 1
		af = _fh_tick(S, A, n)
		var off: bool = not af.debug.has("fin")
		ended.append("%s %s" % [r[0], "ends" if off else "HELD"])
		_expect(off, "finish hold: %s ends it within %d tick(s)" % [r[0], n])
		A.hp = hp
	# the stick held the way the finish was aimed is not a new act; turned, it is
	_fh_still(S, A)
	A.input.mx = 1.0
	_fh_tick(S, A, 2)
	_fh_cue(S, A, "start", "across")
	_fh_tick(S, A, 8)
	_fh_cue(S, A, "land", "")
	var held: AnimFighter = _fh_tick(S, A, 10)
	var aim_kept: bool = float(held.debug.get("fin_w", 0.0)) >= 0.99
	A.input.mx = 0.0
	A.input.my = 1.0
	held = _fh_tick(S, A, cut + 1)
	_expect(aim_kept and not held.debug.has("fin"), "finish hold: the stick still held as aimed keeps it (%s) and the stick turned ends it (%s)" % [aim_kept, not held.debug.has("fin")])
	# never: a blow that is no finish, a whiff, the switch off
	var plain: bool = not _fh_blow(S, A, "", 4).debug.has("fin")
	var whiff: bool = not _fh_blow(S, A, "across", 4, "whiff").debug.has("fin")
	RenderAnim.finish_hold = false
	var off_switch: bool = not _fh_blow(S, A, "across", 4).debug.has("fin")
	RenderAnim.finish_hold = true
	_expect(plain and whiff and off_switch, "finish hold: nothing held after a plain blow (%s), a whiff (%s) or with --no-finish-hold (%s)" % [plain, whiff, off_switch])
	# a real blow thrown by the director, near and a lunge off: the hold takes the body from the contact solve and is still whole 12 ticks on
	for cfg in [[60.0, "near"], [300.0, "a lunge off"]]:
		S = _hz_start(7)
		var P = S.fighters[0]
		var land: int = -1
		var af: AnimFighter = RenderAnim.fighter(S, P)
		var w6: float = 0.0
		var ci6: float = 1.0
		var w12: float = 0.0
		var x: float = 0.0
		while main.host.ticks < 700 and (land < 0 or main.host.ticks < land + 24):
			var M = S.fighters[2]
			if land < 0 and main.host.ticks > 150 and M.hd.phase == 2 and not M.out:
				M.hd.worth = 99.0
				M.x = SimWrap.wrap(P.x + float(cfg[0]))
				M.y = P.y
				S.out.fx.clear()
				DirHorde._throwAt(S, P, 3, 2)
				for e in S.out.fx:
					if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "start":
						e.cause = "across"
				RenderAnim.consume(S, S.out.fx)
				S.out.fx.clear()
				land = int(P.hd.at)
				x = float(M.x)
			if land >= 0 and main.host.ticks < land:
				S.fighters[2].x = x
				S.fighters[2].vx = 0.0
				if int(P.hd.at) != 0:
					land = int(P.hd.at)
			main.frame(1.0 / 60.0)
			if land >= 0 and main.host.ticks == land + 6:
				w6 = float(af.debug.get("fin_w", 0.0))
				ci6 = af._ci_w
			if land >= 0 and main.host.ticks == land + 12:
				w12 = float(af.debug.get("fin_w", 0.0))
		lines.append("real %s %.2f/%.2f ci %.2f" % [cfg[1], w6, w12, ci6])
		_expect(w6 >= 0.99 and w12 >= 0.99 and ci6 <= 0.01, "finish hold: a real blow %s is held whole (%.2f at tick 6, %.2f at 12) with the contact solve let go (%.2f)" % [cfg[1], w6, w12, ci6])
	RenderAnim.finish_hold = was[0]
	RenderAnim.horde_poses = was[1]
	RenderAnim.horde_strikes = was[2]
	print("finish hold: %s; %s" % [" | ".join(lines), ", ".join(ended)])


# ------------------------------------------------------------------ the finisher through Encounter's stop at the blow (docs/animation/finish-hold.md)

## A broken body pinned 7 body heights up beside seat 0, B pressed with the stick (x toward the body, y up), on the real director. `act` is done on the
## third tick of the stop; `dist` is how far off the body hangs, `hold` how long B is held. One record a tick from the press on: {stop, held, q, way, w, has, ci, body, pose}.
func _fs_run(sx: float, sy: float, act: String = "", dist: float = 90.0, hold: int = 0) -> Array:
	_sm(7, {"p1": false, "p2": false}, {"horde": true, "intro": false, "juggle": true, "v2": [true, true]})
	var S: SimState = main.host.S
	var A = S.fighters[0]
	var k: int = SimHorde.seats
	var x0: float = 0.0
	var rec: Array = []
	var in_stop: int = 0
	var froze: bool = false
	var press: int = 80
	for t in range(1, 230 if hold > 0 else 150):
		if t == 20:
			var R = S.horde
			R.rest = 0
			R.wave = maxi(R.wave, 1)
			R.mix = PackedInt32Array([0, 0, 0])
			R.up = 1
			for q in range(R.lane.size()):
				R.lane[q] = S.tick + 1000000
			for q in range(SimHorde.seats, S.fighters.size()):
				if not S.fighters[q].out:
					DirHorde._away(S, q, "check")
			S.fighters[1].out = true
			x0 = A.x
			SimHorde.fresh(S, k, String(SimHorde.packCfg(1).fighter), x0, 0.0)
			S.fighters[k].out = false
			SimHorde.clearBody(S.fighters[k].hd)
			S.fighters[k].hd.kind = 1
			S.fighters[k].hd.worth = 1.0
			S.horde.mark[k] = 0
			for q in range(SimHorde.seats, SimHorde.placeEnd()):
				S.fighters[q].hd.t = S.tick + 1000000
			var M0 = S.fighters[k]
			M0.x = SimWrap.wrap(x0 + dist)
			M0.y = SimJuggle._surface(S, M0.x, 1.0e6, 0.0) + 7.0 * 75.0
			M0.hd.phase = 5
			A.face = 1.0
			A.y = M0.y
			A.tier = 2.0
			S.horde.mark[0] = k
			DirHorde._ts(A, DirHorde.T_ON, 1)
			DirHorde._break(S, A, M0, 1, 0)
			k = S.fighters.find(M0)   # (with flight slots on, as in Orb's state, a broken body moves to one)
		var M = S.fighters[k]
		var i := SimIntent.new()
		A.ki = 100.0
		if t > 20 and t < press + hold + 60 and not M.out and DirHorde.broken(M) and not DirFinish.held(M) and in_stop == 0:
			_fs_pin(S, M, SimWrap.wrap(x0 + dist))
			if A.hd.at == 0:
				A.x = x0
				A.y = M.y
			A.vx = 0.0
			A.vy = 0.0
		i.sig = t == press
		i.sigHeld = t >= press and t < press + hold
		if t >= press and t <= press + hold:
			i.mx = sx
			i.my = sy
		if in_stop == 3:
			if act == "dodge":
				i.dodge = true
			elif act == "guard":
				i.guard = true
				i.guardPress = true
			elif act == "x":
				i.light = true
			elif act == "hit":
				A.hp = float(A.hp) - 5.0
		main.host.film_in = [i, SimIntent.new()]
		main.frame(1.0 / 60.0)
		if act == "freeze" and in_stop > 0 and not froze and not DirFinish.holding(A):
			froze = true
			S.dirS.stop = 6.0 / 60.0   # a hit's freeze the tick after the body leaves (as the game gives it)
		var af: AnimFighter = RenderAnim.fighter(S, A)
		var bf: AnimFighter = RenderAnim.fighter(S, M)
		if DirFinish.holding(A):
			in_stop += 1
		if t >= press:
			var ap: PackedVector3Array = _fs_points(af)
			var sh: Vector3 = ap[AnimRig.index["upper_arm_r"]]
			var el: Vector3 = ap[AnimRig.index["forearm_r"]]
			var hd: Vector3 = ap[AnimRig.index["hand_r"]]
			rec.append({"said": af._fin_way, "fore": Vector2(hd.x - el.x, hd.y - el.y), "lowest": _fs_head_lowest(M), "elbow": el.y - hd.y, "drop": _fs_drop(A, M), "cover": _fs_cover(A, M) if DirFinish.holding(A) else 99.0, "arm": Vector2(hd.x - sh.x, hd.y - sh.y), "open": sh.distance_to(hd) / maxf(sh.distance_to(el) + el.distance_to(hd), 0.1), "heads": _fs_heads(A, M) if DirFinish.holding(A) else 99.0, "part": af._part, "limb": af._ci_limb, "swap": af._ci_side, "meet": float(bf.debug.get("meet", 0.0)), "gap": _fs_gap(A, M, af) if DirFinish.holding(A) else 0.0, "miss": _fs_gap(A, M, af, 40.0) if DirFinish.holding(A) else 99.0, "stop": DirFinish.holding(A), "held": DirFinish.held(M), "q": af.q.duplicate(), "way": af._fin_on, "w": float(af.debug.get("fin_w", 0.0)), "has": af.debug.has("fin"), "ci": af._ci_w,
					"body": bf.q.duplicate(), "pose": String(bf.debug.get("juggle_pose", "")), "viol": AnimJoints.violations(af.q, "").size() + AnimJoints.violations(bf.q, "").size(), "off": _jg_off(af, String(AnimData.horde.finish.poses[af._fin_on])) if AnimData.horde.finish.poses.has(af._fin_on) else 99.0})
	main.host.film_in = [null, null]
	return rec


## Whether this body is drawn with its head under its chest and its hips (drawn places: a spun body's pose is counter-turned).
func _fs_head_lowest(M) -> bool:
	var SS: SimState = main.host.S
	var im: int = SS.fighters.find(M)
	if im >= main.fighter_views.size() or main.fighter_views[im].anim_body == null:
		return false
	var bf: AnimFighter = RenderAnim.fighter(SS, M)
	var p: PackedVector3Array = _fs_points(bf)
	var at := func(b: String) -> float:
		return (main.fighter_views[im].anim_body.global_transform * (p[AnimRig.index[b]] + bf.root_off)).y
	var h: float = at.call("head")
	return h < at.call("spine_2") - 1.0 and h < at.call("pelvis") - 1.0


## How far the struck head is drawn under the striker's near shoulder (sim units; negative: over it).
func _fs_drop(A, M) -> float:
	var SS: SimState = main.host.S
	var ia: int = SS.fighters.find(A)
	var im: int = SS.fighters.find(M)
	if maxi(ia, im) >= main.fighter_views.size() or main.fighter_views[ia].anim_body == null or main.fighter_views[im].anim_body == null:
		return -999.0
	var af: AnimFighter = RenderAnim.fighter(SS, A)
	var bf: AnimFighter = RenderAnim.fighter(SS, M)
	var sh: Vector3 = main.fighter_views[ia].anim_body.global_transform * (_fs_points(af)[AnimRig.index["upper_arm_r"]] + af.root_off)
	var he: Vector3 = main.fighter_views[im].anim_body.global_transform * (_fs_points(bf)[AnimRig.index["head"]] + bf.root_off)
	return sh.y - he.y


## In the two views as they stand: how far the end of the striking fist or foot is from the middle of the nearest limb or trunk of the other body (sim units). Read off the drawn nodes, not the solve's own sums.
func _fs_gap(A, M, af: AnimFighter, away: float = 0.0) -> float:
	var SS: SimState = main.host.S
	var ia: int = SS.fighters.find(A)
	var im: int = SS.fighters.find(M)
	if maxi(ia, im) >= main.fighter_views.size() or af._ci_limb == "" or main.fighter_views[ia].anim_body == null or main.fighter_views[im].anim_body == null:
		return 1.0e9
	var sv = main.fighter_views[ia]
	var bv = main.fighter_views[im]
	var limb: String = af._ci_limb
	if af._ci_side and limb.contains("_"):
		limb = limb.substr(0, limb.length() - 1) + ("l" if limb.ends_with("r") else "r")
	var sk: Dictionary = AnimData.sockets.get("limbs", {}).get(limb.get_slice("_", 0), {})
	var at := func(v, pt: Vector3) -> Vector2:
		var w: Vector3 = v.anim_body.global_transform * pt
		return Vector2(w.x, w.y)
	var ap: PackedVector3Array = _fs_points(af)
	var tips: Array = []
	if String(sk.get("mode", "")) == "ik":
		var w0: Vector3 = ap[AnimRig.index[limb]]
		var fore: Vector3 = ap[AnimRig.index[String(sk["chain"][1]) + "_" + limb.substr(limb.length() - 1)]]
		tips.append(at.call(sv, w0 + (w0 - fore).normalized() * float(sk.get("end_len", 6.0)) + af.root_off))
	elif limb.begins_with("elbow"):
		# an elbow or forearm strike meets the body anywhere from the elbow to the hand, of either arm when the strike names both
		var sides: Array = [limb.substr(limb.length() - 1)]
		if String(AnimData.keysets.get(af._part, {}).get("limb2", "")).begins_with("elbow"):
			sides = ["r", "l"]
		for s in sides:
			var e: Vector3 = ap[AnimRig.index["forearm_" + s]]
			var h: Vector3 = ap[AnimRig.index["hand_" + s]]
			for pt in [e, e.lerp(h, 0.5), h]:
				tips.append(at.call(sv, pt + af.root_off))
	else:
		return 0.0
	var bf: AnimFighter = RenderAnim.fighter(main.host.S, M)
	var bp: PackedVector3Array = _fs_points(bf)
	var off := Vector2(away * (1.0 if bv.anim_body.global_position.x >= sv.anim_body.global_position.x else -1.0), 0.0)   # (the body taken further from the striker: the measure's own miss case)
	var best: float = 1.0e9
	for part in AnimFighter.MEET_PARTS:
		var p0: Vector2 = at.call(bv, bp[AnimRig.index[part[0]]] + bf.root_off) + off
		var p1: Vector2 = at.call(bv, bp[AnimRig.index[part[1]]] + bf.root_off) + off
		for tip in tips:
			best = minf(best, tip.distance_to(Geometry2D.get_closest_point_to_segment(tip, p0, p1)))
	# the head is a ball above its joint, on no segment
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var gp := PackedVector3Array()
	gp.resize(AnimRig.N)
	AnimPose.fk(bf.q, bf.hips, gq, gp)
	var hi: int = AnimRig.index["head"]
	var crown: Vector2 = at.call(bv, gp[hi] + gq[hi] * Vector3(0.0, 6.0, 0.0) + bf.root_off)
	for tip in tips:
		best = minf(best, maxf(tip.distance_to(crown + off) - 2.0, 0.0))
	return best


## The arm a finisher's strike has: how far out it is at least at the blow (a straight arm, the overhand's bent drop, the two strikes that are bent by nature).
func _fs_arm(part: String) -> float:
	var bent: Dictionary = {"cross_arm_ram": 0.4, "rising_elbow": 0.55}
	for k in bent:
		if part.ends_with(k):
			return float(bent[k])
	return 0.5 if part.ends_with("overhand") else 0.75


func _fs_points(a: AnimFighter) -> PackedVector3Array:
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var gp := PackedVector3Array()
	gp.resize(AnimRig.N)
	AnimPose.fk(a.q, a.hips, gq, gp)
	return gp


## How far the struck body's trunk and legs are drawn from the middle of the striker's chest (sim units): it must not hang over the punch.
func _fs_cover(A, M) -> float:
	var SS: SimState = main.host.S
	var sv = main.fighter_views[SS.fighters.find(A)]
	var bv = main.fighter_views[SS.fighters.find(M)]
	if sv.anim_body == null or bv.anim_body == null:
		return 0.0
	var af: AnimFighter = RenderAnim.fighter(SS, A)
	var bf: AnimFighter = RenderAnim.fighter(SS, M)
	var at := func(v, pt: Vector3) -> Vector2:
		var w: Vector3 = v.anim_body.global_transform * pt
		return Vector2(w.x, w.y)
	var chest: Vector2 = at.call(sv, _fs_points(af)[AnimRig.index["spine_2"]] + af.root_off)
	var bp: PackedVector3Array = _fs_points(bf)
	var best: float = 1.0e9
	for part in AnimFighter.MEET_PARTS:
		var p0: Vector2 = at.call(bv, bp[AnimRig.index[part[0]]] + bf.root_off)
		var p1: Vector2 = at.call(bv, bp[AnimRig.index[part[1]]] + bf.root_off)
		best = minf(best, chest.distance_to(Geometry2D.get_closest_point_to_segment(chest, p0, p1)))
	return best


## How far apart the two heads are drawn (sim units): the struck body's head must not sit over the striker's face.
func _fs_heads(A, M) -> float:
	var SS: SimState = main.host.S
	var sv = main.fighter_views[SS.fighters.find(A)]
	var bv = main.fighter_views[SS.fighters.find(M)]
	if sv.anim_body == null or bv.anim_body == null:
		return 0.0
	var af: AnimFighter = RenderAnim.fighter(SS, A)
	var bf: AnimFighter = RenderAnim.fighter(SS, M)
	var p0: Vector3 = sv.anim_body.global_transform * (_fs_points(af)[AnimRig.index["head"]] + af.root_off)
	var p1: Vector3 = bv.anim_body.global_transform * (_fs_points(bf)[AnimRig.index["head"]] + bf.root_off)
	return Vector2(p0.x, p0.y).distance_to(Vector2(p1.x, p1.y))


## The broken body hangs 7 body heights up, fresh (as finish_check's _pin).
func _fs_pin(S: SimState, M, x: float) -> void:
	M.x = x
	M.z = 0.0
	M.y = SimJuggle._surface(S, x, 1.0e6, 0.0) + 7.0 * 75.0
	var rose: int = DirHorde._tg(M, DirHorde.T_JR)
	SimJuggle.send(S, M, 0.0, 1.0)
	M.vx = 0.0
	M.vy = 0.0
	DirHorde._ts(M, DirHorde.T_JS, S.tick + 1)
	DirHorde._ts(M, DirHorde.T_J0, S.tick + 1)
	DirHorde._ts(M, DirHorde.T_JR, rose)
	DirHorde._ts(M, DirHorde.T_JOK, 1)


## The furthest any bone turned between two drawn poses, radians.
func _fs_turn(a: Array, b: Array) -> float:
	var worst: float = 0.0
	for i in range(a.size()):
		worst = maxf(worst, (a[i] as Quaternion).angle_to(b[i]))
	return worst


## The last hit's two strikes a way (finish.named): each is posed and thrown with the near arm, every strike Combat's pools name has one, and the named one is drawn only with the director's switch on.
func _test_finish_named(main) -> void:
	var F: Dictionary = AnimData.horde.finish
	var pools: Dictionary = DirRecipe.rec().get("pools", {})
	for id in F.named:
		for nm in F.named[id]:
			var r: Array = F.named[id][nm]
			AnimData.ensure_wave(String(r[1]))
			if r.size() > 2 and String(r[2]).begins_with("zq."):
				AnimData.ensure_wave("pair3")
			var ks = AnimData.keysets.get(String(r[0]))
			var limb: String = String(ks.get("limb", "hand_r")) if ks != null else ""
			_expect(limb in ["hand_r", "elbow_r", "shoulder_r"], "last strike: %s's %s is posed and thrown with the near arm (%s %s)" % [id, nm, r[0], limb])
			for k in range(2, r.size()):
				_expect(String(r[k]) == "" or AnimData.pose_exists(String(r[k])), "last strike: %s's %s names a pose that exists (%s)" % [id, nm, r[k]])
		for way_k in ["up", "across", "down", "past"]:
			for row in pools.get(String(id).to_lower(), {}).get("brawl.last." + way_k, []):
				var want: String = String(row.id).trim_prefix("strike.")
				_expect((F.named[id] as Dictionary).has(want), "last strike: %s has a row for %s, which Combat's brawl.last.%s names" % [id, want, way_k])
	var who = main.host.S.fighters[0]
	var af: AnimFighter = RenderAnim.fighter(main.host.S, who)
	var cfg: Dictionary = DirFinish.cfg()
	var had = cfg.get("ownLast")
	for nm in F.named[String(who.id)]:
		af._jg_press = "strike." + String(nm)
		af.on_finish_press("up")
		cfg["ownLast"] = false
		var off: String = af._fin_piece(who, "up")
		cfg["ownLast"] = true
		var on: String = af._fin_piece(who, "up")
		_expect(off == String(F.strikes[String(who.id)]["up"][0]) and on == String(F.named[String(who.id)][nm][0]), "last strike: %s is drawn only with the switch on (off %s, on %s)" % [nm, off, on])
	if had == null:
		cfg.erase("ownLast")
	else:
		cfg["ownLast"] = had
	af._jg_press = ""
	af.on_finish_press("")


func _test_finish_stop() -> void:
	AnimData.load_every_wave()
	var was: Array = [RenderAnim.finish_hold, RenderAnim.horde_poses, RenderAnim.horde_strikes, RenderAnim.juggle_poses, DirInterrupt.data().target.enabled]
	RenderAnim.finish_hold = true
	RenderAnim.horde_poses = true
	RenderAnim.horde_strikes = true
	RenderAnim.juggle_poses = true
	DirFinish.force = 1
	DirHorde.setChargeForce(1)
	DirInterrupt.data().target.enabled = true
	var lines: Array = []
	var viol: int = 0
	for row in [["up", 0.0, 1.0], ["up and away", 0.7, 0.7], ["toward", 1.0, 0.0], ["down and away", 0.7, -0.7], ["spike", 0.0, -1.0]]:
		var rec: Array = _fs_run(float(row[1]), float(row[2]))
		var first: int = -1
		var leave: int = -1
		for n in range(rec.size()):
			viol += int(rec[n].viol)
			if rec[n].stop and first < 0:
				first = n
			elif first >= 0 and leave < 0 and not rec[n].stop:
				leave = n
		_expect(first >= 0 and leave - first >= 6 and leave + 30 < rec.size(), "finish stop: %s: the director stops the two at the blow (from %d to %d after the press)" % [row[0], first, leave])
		if first < 0 or leave < 0 or leave + 30 >= rec.size():
			continue
		var moved: float = 0.0
		var body_moved: float = 0.0
		var poses: Dictionary = {}
		for n in range(first, leave):
			moved = maxf(moved, _fs_turn(rec[first].q, rec[n].q))
			if n > first:
				body_moved = maxf(body_moved, _fs_turn(rec[first + 1].body, rec[n].body))
				poses[rec[n].pose] = true
		var gap: float = 0.0
		for n in range(first + 2, leave):   # (the first tick is drawn between two, and the striker's pose is taken on it)
			gap = maxf(gap, float(rec[n].gap))
		_expect(gap <= 6.0, "finish stop: %s: the fist or foot is on the body through the stop, from its third tick (%.1f units from the middle of the nearest limb as drawn; 6 allowed)" % [row[0], gap])
		var way: String = String(rec[leave + 2].way)
		var said: String = ""   # the way named at the press: the fist is picked by it. It can be "into" (a finish planned into something), which has no fist of its own and draws the straight one
		for n in range(first):
			if String(rec[n].said) != "":
				said = String(rec[n].said)
		var table: Dictionary = AnimData.horde.finish.strikes[String(main.host.S.fighters[0].id)]
		var fist: Array = table.get(said, table["across"])
		_expect(String(rec[first].part) == String(fist[0]) and String(rec[first].limb) == "hand_r" and not bool(rec[first].swap),
				"finish stop: %s: the finisher throws its own fist, the arm the follow-through leads with (%s wanted, got %s, %s%s)" % [row[0], fist[0], rec[first].part, rec[first].limb, " swapped to the far arm" if rec[first].swap else ""])
		var arm: Vector2 = rec[first + 2].arm
		var shape_ok: bool = way == "downAway" or way == "spike" or (float(rec[first + 2].open) >= 0.75 and (arm.y >= 8.0 if way.begins_with("up") else arm.x >= 14.0))   # (the overhand is bent and down: its own row below)
		_expect(shape_ok, "finish stop: %s: the held punch reads as one: the arm is out (%.2f of its length, hand %.0f ahead and %.0f above the shoulder)" % [row[0], rec[first + 2].open, arm.x, arm.y])
		_expect(float(rec[first + 2].heads) >= 10.0, "finish stop: %s: the struck head is clear of the striker's face (%.1f units apart)" % [row[0], rec[first + 2].heads])
		_expect(float(rec[first + 2].cover) >= 9.0, "finish stop: %s: the struck body does not hang over the punch (%.1f units from the striker's chest)" % [row[0], rec[first + 2].cover])
		var meet: float = float(rec[leave - 1].meet)
		var last: float = meet
		var jump: float = 0.0
		var eased: bool = true
		for n in range(leave, leave + 10):
			var now: float = float(rec[n].meet) if n < leave + 7 else 0.0
			eased = eased and now <= last + 0.01
			jump = maxf(jump, last - now)
			last = now
		_expect(eased and jump <= maxf(0.5 * meet, 1.0), "finish stop: %s: the body's move off the fist eases out as it flies (%.1f units, at most %.1f a tick)" % [row[0], meet, jump])
		if way == "downAway" or way == "spike":   # the overhand: held, and as the body leaves, the picture says "down"
			var h: Dictionary = rec[first + 2]
			var over: float = float(h.arm.y) - float(h.fore.y)   # the elbow over the shoulder
			var steep: float = rad_to_deg(atan2(-float(h.fore.y), float(h.fore.x)))
			_expect(over >= 3.0 and steep >= 55.0 and float(h.arm.y) <= -6.0 and float(h.drop) >= 10.0 and bool(h.lowest), "finish stop: %s: the held blow comes from above: the elbow over the shoulder, the forearm steeply down, the struck body under the shoulder with its head lowest (elbow %.0f over, forearm %.0f degrees, fist %.0f under, head %.0f under, lowest %s)" % [row[0], over, steep, -float(h.arm.y), h.drop, str(h.lowest)])
			var carried: bool = true
			for n in range(leave, leave + 4):
				carried = carried and String(rec[n].pose) == String(fist[3])
			_expect(carried and float(rec[leave].drop) >= 0.0 and float(rec[leave + 3].drop) >= 0.0, "finish stop: %s: the body leaves head down, never up past the shoulder (held shape carried %s; head %.0f then %.0f under)" % [row[0], str(carried), rec[leave].drop, rec[leave + 3].drop])
		var at2: float = float(rec[leave + 2].off)
		var at12: float = float(rec[leave + 12].off)
		lines.append("%s: %d ticks still (%.3f, body %.3f, %s, gap %.1f, cover %.1f), %s %.1f then %.1f" % [row[0], leave - first, moved, body_moved, str(poses.keys()), gap, rec[first + 2].cover, way, at2, at12])
		_expect(float(rec[first].ci) >= 0.99 and moved <= 0.01, "finish stop: %s: the strike's own hit frame is held, its contact solve whole (%.2f) and nothing turning (%.4f radians; 0.01 allowed)" % [row[0], rec[first].ci, moved])
		var hits: bool = not poses.is_empty()
		for id in poses:
			hits = hits and (String(id) == String(fist[3]) if fist.size() > 3 else String(id).begins_with("hz.hold.jg_hit"))
		_expect(hits and body_moved <= 0.001, "finish stop: %s: the held body is in one hit frame (%s), still (%.4f radians)" % [row[0], str(poses.keys()), body_moved])
		_expect(float(rec[leave].w) >= 0.0 and at2 <= 10.0 and float(rec[leave + 2].w) >= 0.99 and at12 <= 6.0 and float(rec[leave + 13].w) >= 0.99, "finish stop: %s: the %s shape within 2 ticks of the body leaving (%.1f units off; 10 allowed) and held (%.1f at tick 12)" % [row[0], way, at2, at12])
		_expect(not rec[leave + 26].has, "finish stop: %s: eased away 26 ticks after it left" % row[0])
	_test_finish_named(main)
	for id in AnimData.horde.finish.strikes:
		_expect((AnimData.horde.finish.strikes[id] as Dictionary).has("past") and AnimData.horde.finish.poses.has("past"), "finish stop: %s has a blow for the send back past the striker" % id)
		for way_k in AnimData.horde.finish.strikes[id]:
			var r: Array = AnimData.horde.finish.strikes[id][way_k]
			AnimData.ensure_wave(String(r[1]))
			if way_k == "past":
				AnimData.ensure_wave("pair3")
			var ks = AnimData.keysets.get(String(r[0]))
			_expect(ks != null and String(ks.get("limb", "hand_r")) == "hand_r", "finish stop: %s's %s blow is a near-hand fist (%s)" % [id, way_k, r[0]])
			if way_k == "downAway" or way_k == "spike" or way_k == "past":
				_expect(r.size() > 3 and AnimData.pose_exists(String(r[2])) and AnimData.pose_exists(String(r[3])), "finish stop: %s's %s blow has its own held frame and its body's (%s)" % [id, way_k, str(r)])
	for row in [["up", 0.0, 1.0], ["across", 1.0, 0.0], ["spike", 0.0, -1.0]]:
		var rec: Array = _fs_run(float(row[1]), float(row[2]), "", 9.0 * 75.0, 60)
		var first: int = -1
		for n in range(rec.size()):
			if rec[n].stop and first < 0:
				first = n
		if first < 0 or first + 5 >= rec.size():
			_expect(false, "finish stop: %s, full charge: no stop" % row[0])
			continue
		var r: Dictionary = rec[first + 3]
		lines.append("full %s: %s gap %.1f arm %.2f heads %.1f cover %.1f" % [row[0], r.part, r.gap, r.open, r.heads, r.cover])
		_expect(String(r.limb) == String(AnimData.keysets.get(String(r.part), {}).get("limb", "hand_r")) and float(r.open) >= _fs_arm(String(r.part)) and float(r.gap) <= 6.0 and float(r.miss) > 6.0 and float(r.heads) >= 10.0 and float(r.cover) >= 8.0,
				"finish stop: %s, full charge after a long lunge: its blow on the body, faces clear (%s, arm %.2f, gap %.1f, a miss reads %.1f, heads %.1f, cover %.1f)" % [row[0], r.part, r.open, r.gap, r.miss, r.heads, r.cover])
	# the straight punch: the director is asked for its plain across line, tap and full charge
	var toward: String = String(DirFinish.cfg().toward)
	DirFinish.cfg().toward = "across"
	for row in [["tap", 90.0, 0], ["full charge", 9.0 * 75.0, 60]]:
		var rec: Array = _fs_run(1.0, 0.0, "", float(row[1]), int(row[2]))
		var first: int = -1
		for n in range(rec.size()):
			if rec[n].stop and first < 0:
				first = n
		if first < 0 or first + 5 >= rec.size():
			_expect(false, "finish stop: across, %s: no stop" % row[0])
			continue
		var r: Dictionary = rec[first + 3]
		lines.append("across %s: %s gap %.1f arm %.2f %s heads %.1f cover %.1f meet %.1f" % [row[0], r.part, r.gap, r.open, str(r.arm.snapped(Vector2(0.1, 0.1))), r.heads, r.cover, r.meet])
		var straight: bool = String(r.part) == String(AnimData.horde.finish.strikes[String(main.host.S.fighters[0].id)]["across"][0])
		var ram: bool = String(r.part).ends_with("cross_arm_ram")   # (the director's other across blow, a bent arm)
		var out: bool = float(r.open) >= 0.9 and r.arm.x >= 14.0 and absf(r.arm.y) <= 0.3 * r.arm.x and float(r.heads) >= 17.0
		var bent: bool = float(r.open) >= _fs_arm(String(r.part)) and r.arm.x >= 8.0 and float(r.heads) >= 10.0
		_expect(((straight and out) or (ram and bent)) and float(r.gap) <= 6.0 and float(r.miss) > 6.0 and float(r.cover) >= 8.0,
				"finish stop: across, %s: the across blow on the body, faces clear (%s, arm %.2f and %.0f ahead, gap %.1f, a miss reads %.1f, heads %.1f, cover %.1f)" % [row[0], r.part, r.open, r.arm.x, r.gap, r.miss, r.heads, r.cover])
	DirFinish.cfg().toward = toward
	# what breaks the stop off, on its third tick
	var broke: Array = []
	for act in ["dodge", "guard", "hit", "x"]:
		var rec: Array = _fs_run(0.0, 1.0, act)
		var first: int = -1
		for n in range(rec.size()):
			if rec[n].stop and first < 0:
				first = n
		if first < 0 or first + 12 >= rec.size():
			_expect(false, "finish stop: %s: no stop to break" % act)
			continue
		var at: int = first + 3
		if act == "x":
			_expect(rec[at + 2].stop and _fs_turn(rec[first].q, rec[at + 2].q) <= 0.01, "finish stop: another press is kept and the hit frame stands")
			broke.append("x keeps it")
		else:
			var gone: bool = not rec[at].has and not rec[at + 1].has and not rec[at + 4].has and _fs_turn(rec[first].q, rec[at + 4].q) > 0.02
			_expect(gone, "finish stop: %s lets the hold go on that tick and it does not come back (%s, %.2f radians from the hit frame 4 ticks on)" % [act, rec[at].has, _fs_turn(rec[first].q, rec[at + 4].q)])
			broke.append("%s %s" % [act, "ends" if gone else "HELD"])
	# after a long lunge (9 body heights, B held): the legs and hips were eased out of the flight over five ticks by the join smoothing
	var far: Array = _fs_run(1.0, 0.0, "", 9.0 * 75.0, 60)
	var gone_at: int = -1
	for n in range(1, far.size()):
		if far[n - 1].stop and not far[n].stop:
			gone_at = n
			break
	_expect(gone_at >= 0 and gone_at + 6 < far.size() and float(far[gone_at + 2].off) <= 10.0 and float(far[gone_at + 3].off) <= 10.0,
			"finish stop: after a long lunge the shape is there within 2 ticks, legs and all (%.1f units off 2 ticks on, %.1f at 3; 10 allowed)" % [float(far[gone_at + 2].off), float(far[gone_at + 3].off)])
	# a freeze as the body leaves: the shape still arrives within 2 ticks, and holds through it
	var cold: Array = _fs_run(0.0, 1.0, "freeze")
	var went: int = -1
	for n in range(1, cold.size()):
		if cold[n - 1].stop and not cold[n].stop:
			went = n
			break
	_expect(went >= 0 and went + 14 < cold.size() and float(cold[went + 2].off) <= 10.0 and float(cold[went + 6].off) <= 10.0 and float(cold[went + 14].w) >= 0.99,
			"finish stop: a freeze as the body leaves does not hold the change half way (%.1f units off 2 ticks on, %.1f at 6; 10 allowed)" % [float(cold[went + 2].off), float(cold[went + 6].off)])
	_expect(viol == 0, "finish stop: %d joints past a limit through the stops (0 wanted)" % viol)
	DirFinish.force = -1
	DirHorde.setChargeForce(-1)
	DirInterrupt.data().target.enabled = was[4]
	RenderAnim.finish_hold = was[0]
	RenderAnim.horde_poses = was[1]
	RenderAnim.horde_strikes = was[2]
	RenderAnim.juggle_poses = was[3]
	print("finish stop: %s; %s" % [" | ".join(lines), ", ".join(broke)])
	_fin_into_row()
	_fin_meet_row()


## A finish planned into something takes the fist and the shape of its planned line (AnimFighter.fin_way_for), asked of the director's planner round real
## houses of a match: a wall met level, a wall met on a rising arc, a roof from above, a mountainside; and asking changes nothing in the sim.
func _fin_into_row() -> void:
	_sm(7, {"p1": false, "p2": false}, {"horde": true, "intro": false, "juggle": true, "v2": [true, true]})
	for i in range(30):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	var af: AnimFighter = RenderAnim.fighter(S, A)
	WorldBrunt.roofOn()   # (read once, then forced: the send down into a house is off on main, and is the down case)
	var was_roof: bool = WorldBrunt._rfOn
	WorldBrunt._rfOn = true
	M.out = false
	M.z = 0.0
	A.hd.w = 3
	A.face = 1.0
	DirHorde._ts(A, DirHorde.T_KDIR, 0)
	DirHorde._ts(A, DirHorde.T_JB, SimHorde.seats + 1)
	var found: Dictionary = {}
	var want: Dictionary = {"level": "across", "rising": "upAway", "down": "downAway"}
	var bad: Array = []
	var changed: int = 0
	var asked: int = 0
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if found.size() == want.size() or asked >= 400:
			break
		if not b.alive or (b.row != 1.0 and b.row != 2.0):
			continue
		var base: float = WorldStructures.baseY(S, b)
		var h: float = WorldStructures.curH(b)
		for spot in [[3.0, 0.5 * h], [8.0, 0.5 * h], [20.0, 0.5 * h], [3.0, h + 6.0 * DirBands.BH]]:
			M.x = SimWrap.wrap(b.x - 0.5 * b.w - float(spot[0]) * DirBands.BH)
			M.y = base + float(spot[1])
			A.x = SimWrap.wrap(M.x - 90.0)
			A.y = M.y
			DirHorde._ts(A, DirFinish.F_B, bi + 1)
			var before: String = SimHash.stateHash(S).gameplay
			var way: String = af.fin_way_for(S, A, "into")
			if SimHash.stateHash(S).gameplay != before:
				changed += 1
			asked += 1
			var p: Dictionary = DirFinish._plan(S, A, M, DirFinish.INTO, false, bi + 1, 1, S.tick, DirFinish._hx(A, M))
			if int(p.way) != DirFinish.INTO:
				if way != "across":
					bad.append("no line: %s" % way)
				continue
			var deg: float = rad_to_deg(atan2(float(p.plan.uy), absf(float(p.plan.ux))))
			var kind: String = "down" if deg < -20.0 else "rising" if deg > 20.0 else "level"
			if not found.has(kind):
				found[kind] = "%s %.0f deg %s" % [p.plan.name, deg, way]
				if way != String(want[kind]):
					bad.append("%s (%.0f deg): %s" % [kind, deg, way])
	WorldBrunt._rfOn = was_roof
	_expect(found.size() == want.size() and bad.is_empty(), "finish stop: a finish into a house takes the way of its planned line, level the straight one, clearly down the down-and-away one, clearly up the up one (%s; wrong: %s)" % [str(found), str(bad.slice(0, 3))])
	_expect(changed == 0 and asked > 0, "finish stop: asking the planner for the line changes nothing in the sim (%d of %d calls changed the state's hash)" % [changed, asked])
	DirHorde._ts(A, DirFinish.F_B, -1)
	var hill: String = af.fin_way_for(S, A, "into")
	var picks: Array = [af._fin_piece(A, "across"), af._fin_piece(A, "upAway"), af._fin_piece(A, "downAway")]
	_expect(hill == "across" and picks[0] != picks[1] and picks[0] != picks[2] and picks[1] != picks[2] and af.fin_way_for(S, A, "up") == "up",
			"finish stop: a mountainside is met level (%s), the three lines have three fists (%s), and a plain way passes unchanged" % [hill, str(picks)])
	# what the director says at the blow: still into, the shape picked stands; fallen back to a plain line, that line's
	af.fin_way_for(S, A, "into")
	af._fin_on = "upAway"
	var kept: String = af.fin_struck("into")
	af.fin_way_for(S, A, "into")
	af._fin_on = "upAway"
	var fell: String = af.fin_struck("across")
	var after: String = af._fin_on
	_expect(kept == "upAway" and fell == "across" and after == "across", "finish stop: at the blow a finish still into keeps its picked shape (%s), one fallen back takes the line's (%s, %s)" % [kept, fell, after])
	af._fin_on = ""


## The held body is brought to whatever strike is drawn (AnimFighter._meet_find): every strike in the data, both sides, finds its two bones and gives a
## move, and the function runs to its end (a script error in it stops it short of its mark, and the mark is what's read).
func _fin_meet_row() -> void:
	AnimData.load_every_wave()
	var S: SimState = main.host.S
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	var af: AnimFighter = RenderAnim.fighter(S, A)
	var bf: AnimFighter = RenderAnim.fighter(S, M)
	var keep: Array = [af._fin_self, af._ci_limb, af._ci_side, af._ci_target]
	af._fin_self = A
	var n: int = 0
	var bad: Array = []
	var kinds: Dictionary = {}
	for kid in AnimData.keysets:
		var ks = AnimData.keysets[kid]
		for key in ["limb", "limb2"]:
			var limb: String = String(ks.get(key, ""))
			if limb == "":
				continue
			kinds[limb.get_slice("_", 0)] = true
			for other in [false, true]:
				af._ci_limb = limb
				af._ci_side = other
				af._ci_target = String(ks.get("target", "chest"))
				bf._meet_done = false
				var move: Vector2 = bf._meet_find(M, af)
				n += 1
				if not bf._meet_done or move == Vector2.ZERO:
					bad.append("%s %s%s" % [kid, limb, " (other side)" if other else ""])
	_expect(n >= 300 and kinds.size() >= 6 and bad.is_empty(), "finish stop: every strike's limb, on both sides, finds its bones and brings the held body to it (%d calls, %d kinds of limb; %d bad: %s)" % [n, kinds.size(), bad.size(), str(bad.slice(0, 4))])
	# a limb this body has no bones for (a prop, a part it lacks): the pose as it was, and no error
	var limbs: Dictionary = AnimData.sockets.limbs
	limbs["prop"] = {"mode": "aim", "bone": "blade", "tip": "blade_tip"}
	var old: Array = []
	for limb in ["prop_r", "wing_l"]:
		af._ci_limb = limb
		af._ci_side = false
		bf._meet_done = false
		var move2: Vector2 = bf._meet_find(M, af)
		old.append(bf._meet_done and move2 == Vector2.ZERO)
	limbs.erase("prop")
	_expect(old == [true, true], "finish stop: a limb this body has no bones for leaves the pose as it was (%s)" % str(old))
	# the finisher's own fist latches no limb of its own, so the stop must hand the meet the fist, not the blow before it
	var was: Array = [af._fin_stop, af._fin_on, af._fin_blow, af._part]
	var left: Array = []
	for way in ["up", "upAway", "across", "downAway"]:
		var piece: String = af._fin_piece(A, way)
		af._ci_limb = "knee_r"
		af._ci_target = "legs"
		af._ci_side = true
		af._fin_stop = true
		af._fin_on = way
		af._fin_blow = true
		af._part = piece
		af._fin_q.clear()
		af._finish_still(Vector3.ZERO)
		if not af._ci_limb.begins_with("hand") or af._ci_side or af._ci_target == "legs":
			left.append("%s %s %s %s" % [way, piece, af._ci_limb, af._ci_target])
	af._fin_q.clear()
	af._fin_stop = was[0]
	af._fin_on = was[1]
	af._fin_blow = was[2]
	af._part = was[3]
	_expect(left.is_empty(), "finish stop: after a knee at the legs, the finisher's stop gives the meet its own fist and part (%s)" % str(left))
	af._fin_self = keep[0]
	af._ci_limb = keep[1]
	af._ci_side = keep[2]
	af._ci_target = keep[3]


func _test_horde_strikes() -> void:
	AnimData.load_every_wave()
	var was_s: bool = RenderAnim.horde_strikes
	var was_p: bool = RenderAnim.horde_poses
	var was_c: bool = RenderAnim.debug_checks
	RenderAnim.horde_strikes = true
	RenderAnim.horde_poses = true
	RenderAnim.debug_checks = true
	var lines: Array = []
	for cfg in [[1, 60.0, "X, near"], [2, 60.0, "Y, near"], [3, 60.0, "B, near"], [1, 300.0, "X, a lunge off"], [3, 300.0, "B, a lunge off"]]:
		var r: Dictionary = _hs_blow(int(cfg[0]), float(cfg[1]))
		var one_piece: bool = r.parts.size() == 1
		_expect(float(r.contact_ci_w) >= 0.99 and float(r.contact_dt) <= 0.5 / 60.0 + 0.0001, "horde strikes: %s: the contact solve is whole on the tick the sim lands the blow (weight %.2f, its clock %.1f ticks off; 0.5 allowed)" % [cfg[2], float(r.contact_ci_w), float(r.contact_dt) * 60.0])
		_expect(one_piece and int(r.contact_frames) >= 1, "horde strikes: %s: one piece plays for the whole blow (%s) and its contact frame is drawn (%d)" % [cfg[2], str(r.parts.keys()), int(r.contact_frames)])
		var limb_ok: bool = true
		for pid in r.parts:
			limb_ok = limb_ok and ["hand", "foot"].has(String(AnimData.keysets[pid].get("limb", "hand_r")).get_slice("_", 0))
		_expect(limb_ok and (float(cfg[1]) > 200.0 or (int(r.gap_n) >= 1 and float(r.gap) <= 3.0)), "horde strikes: %s: the piece's limb is a hand or a foot (%s) and, from 58 units, the contact solve ends %.1f units from the target in %d reading (3 allowed, 1 wanted; a lunge's landing is not read)" % [cfg[2], str(r.parts.keys()), float(r.gap), int(r.gap_n)])
		_expect(float(r.travel) >= 12.0, "horde strikes: %s: the striking limb travels %.1f units from its guard (12 wanted)" % [cfg[2], float(r.travel)])
		if float(cfg[1]) > 200.0:
			_expect(bool(r.rush), "horde strikes: %s: the lunge's flight is drawn" % cfg[2])
		lines.append("%s %d/%.0f/%.1f" % [cfg[2], len(r.parts), float(r.contact_ci_w), float(r.travel)])
	# a string of presses: each blow lands on its own tick and the record keeps them all
	var S: SimState = _hz_start(7)
	var P = S.fighters[0]
	var staged: bool = false
	var strikes_seen: int = 0
	var lands: Array = []
	while main.host.ticks < 600 and not staged:
		main.frame(1.0 / 60.0)
		var M = S.fighters[2]
		if M.hd.phase == 2 and not M.out and main.host.ticks > 150:
			M.hd.worth = 99.0
			M.x = SimWrap.wrap(P.x + 60.0)
			M.y = P.y
			staged = true
	if DirHorde.targetOn():
		DirHorde._setTarget(S, P, 2, "point")   # the seat's kept target is the body staged, so each press goes at it
	var af: AnimFighter = RenderAnim.fighter(S, P)
	var t_start: int = main.host.ticks
	var ok_ticks: int = 0
	for k in range(70):
		if k == 0 or k == 9 or k == 18:
			DirHorde.takes(S, P, "light")   # the press: a blow, or kept one deep behind a blow on its way
			if int(P.hd.at) != 0:
				lands.append(int(P.hd.at))
		main.frame(1.0 / 60.0)
		for L in lands:
			if main.host.ticks == int(L) and af._ci_w >= 0.99:
				ok_ticks += 1
	_expect(af._hs_n >= 3 and ok_ticks >= 3, "horde strikes: a string of three presses: the record took up %d blows (3 wanted) and the contact solve was whole on %d of their landing ticks (3 wanted)" % [af._hs_n, ok_ticks])
	# the picker with the fighter's own lists not yet baked (the first seconds of a web build): a knee or an elbow is still swapped for a hand or a foot, from the generic pool
	var knee: String = ""
	for kid in AnimData.keysets:
		if ["knee", "elbow"].has(String(AnimData.keysets[kid].get("limb", "hand_r")).get_slice("_", 0)):
			knee = String(kid)
			break
	var pk: String = af.pair_key
	af.pair_key = ""
	var got: String = af._horde_bridge(P, DirExchange.newEx(P, S.fighters[2], "light"), 0, false, knee)
	af.pair_key = pk
	_expect(knee != "" and af._bridges(got) and not af._bridges(knee), "horde strikes: with no lists of its own the picker still swaps %s (a knee or an elbow) for %s (a hand or a foot)" % [knee, got])
	# a blow the sim spoils before it lands is not drawn past the spoiling
	var sp: Dictionary = _hs_blow(2, 60.0, true)
	_expect(float(sp.ci_after) < 0.05 and float(sp.contact_ci_w) < 0.05, "horde strikes: a spoiled blow reaches no contact (weight at its landing tick %.2f, after it %.2f; under 0.05 wanted)" % [float(sp.contact_ci_w), float(sp.ci_after)])
	# the joint limits on screen with the seat throwing every 36 ticks, all five bodies
	S = _hz_start(7)
	P = S.fighters[0]
	var screen: int = 0
	var thrown: int = 0
	for k in range(900):
		if k % 36 == 20 and k > 120 and P.hd.phase != 7:
			DirHorde.takes(S, P, ["light", "heavy", "sig"][(k / 36) % 3])
			thrown += 1
		main.frame(1.0 / 60.0)
		for i in range(S.fighters.size()):
			var a2: AnimFighter = RenderAnim.fighter(S, S.fighters[i])
			screen += AnimJoints.violations(a2.q, a2._rd.shape_key).size()
	_expect(screen == 0 and thrown > 10, "horde strikes: %d joints past a limit on screen over 900 ticks with %d presses thrown (0 wanted)" % [screen, thrown])
	# off: with --no-horde-strikes no blow is drawn
	RenderAnim.horde_strikes = false
	var off: Dictionary = _hs_blow(2, 60.0)
	_expect(off.parts.is_empty() and int(off.contact_frames) == 0, "horde strikes: with --no-horde-strikes the press plays no piece and draws no contact (%d pieces, %d contact frames; the limb still moves %.1f units on the body's own poses, against 21.8 or more with the strike)" % [off.parts.size(), int(off.contact_frames), float(off.travel)])
	RenderAnim.horde_strikes = was_s
	RenderAnim.horde_poses = was_p
	RenderAnim.debug_checks = was_c
	print("horde strikes: %s; spoiled blow weight %.2f; presses %d" % [" | ".join(lines), float(sp.contact_ci_w), thrown])


## The horde's entrance, a slot's new body and the fallen picture's pose (docs/animation/horde-strikes.md, the second half).
## A new pack body arrives in phase 1: the flat-out pose over the sim's rush, then back to the guard; `--no-horde-poses` draws the guard throughout.
func _ha_arrival(poses_on: bool) -> Dictionary:
	var S: SimState = _hz_start(7)
	RenderAnim.horde_poses = poses_on
	var out: Dictionary = {"mid_x": -999.0, "mid_foot": 999.0, "late_x": 999.0, "viol": 0, "seen": false}
	var k_seen: int = -1
	var first: Dictionary = {}
	var landed: Dictionary = {}
	for i in range(200):
		main.frame(1.0 / 60.0)
		for k in range(2, 5):
			var g = S.fighters[k]
			if g.out or g.hd.kind == 0:
				continue
			var af: AnimFighter = RenderAnim.solve(S, g)
			out.viol += AnimJoints.violations(af.q, af._rd.shape_key).size()
			if g.hd.phase == 1 and not first.has(k):
				first[k] = S.T
			if g.hd.phase == 1 and k_seen < 0 and g.rush != null and g.rush.end > S.T + 6.0 / 60.0 and first.has(k) and S.T - float(first[k]) >= 5.0 / 60.0:
				k_seen = k
				out.seen = true
				out.mid_x = af.head_center().x
				out.mid_foot = af.socket("foot_r").x
			if g.hd.phase == 2 and not landed.has(k):
				landed[k] = S.T
			if k == k_seen and g.hd.phase == 2 and landed.has(k) and S.T - float(landed[k]) >= 14.0 / 60.0 and out.late_x == 999.0:
				out.late_x = af.head_center().x
		if out.late_x != 999.0:
			break
	return out


func _test_horde_arrive() -> void:
	AnimData.load_every_wave()
	var was_p: bool = RenderAnim.horde_poses
	var was_s: bool = RenderAnim.horde_strikes
	var was_c: bool = RenderAnim.debug_checks
	RenderAnim.debug_checks = true
	# the entrance
	var on: Dictionary = _ha_arrival(true)
	var off: Dictionary = _ha_arrival(false)
	_expect(bool(on.seen) and float(on.mid_x) - float(off.mid_x) >= 15.0 and float(on.mid_foot) <= -15.0, "horde arrive: mid-entrance the head leans %.1f units forward of the guard's %.1f (15 more wanted) and the back foot trails to %.1f (-15 or less wanted)" % [float(on.mid_x), float(off.mid_x), float(on.mid_foot)])
	_expect(float(on.late_x) != 999.0 and absf(float(on.late_x) - float(off.late_x)) < 6.0, "horde arrive: after the settle the body is where it is with --no-horde-poses (head %.1f forward against %.1f, within 6 wanted)" % [float(on.late_x), float(off.late_x)])
	_expect(int(on.viol) == 0, "horde arrive: %d joints past a limit through the entrance and the settle (0 wanted)" % int(on.viol))
	_expect(bool(off.seen) and float(off.mid_x) < 15.0, "horde arrive: with --no-horde-poses the entrance is not the streak (head %.1f forward, under 15 wanted)" % float(off.mid_x))
	# a slot's new body: forgotten and built again (the sim reuses the fighter object)
	var res: Array = []
	for on_now in [true, false]:
		RenderAnim.horde_poses = on_now
		var S: SimState = _hz_start(7)
		for i in range(60):
			main.frame(1.0 / 60.0)
		var g = S.fighters[2]
		var old: AnimFighter = RenderAnim.fighter(S, g)
		old._hd_worn = 0.5   # the last body's state (a marker; nothing reads it for a pack body)
		var v0: int = old.version
		var fresh_seen: bool = false
		DirHorde.fell(S, 2, 1)
		for i in range(30):
			main.frame(1.0 / 60.0)
		var nw: AnimFighter = RenderAnim.fighter(S, g)
		res.append([nw != old, float(nw._hd_worn), nw.version > v0, g.hd.kind])
	_expect(bool(res[0][0]) and float(res[0][1]) == 0.0 and bool(res[0][2]), "horde arrive: a refilled slot's body is built again (new %s, the last body's state %.2f, version goes on %s; new, 0.00, true wanted)" % [str(res[0][0]), float(res[0][1]), str(res[0][2])])
	_expect(not bool(res[1][0]) and float(res[1][1]) == 0.5, "horde arrive: with --no-horde-poses the slot keeps its object and state (same object %s, state %.2f; true, 0.50 wanted)" % [str(not bool(res[1][0])), float(res[1][1])])
	# the fallen picture's pose
	RenderAnim.horde_poses = true
	var ko: AnimPose = AnimData.pose(String(AnimData.horde.fallen.pose))
	var lie: AnimPose = RenderAnim.lying_pose()
	var lie0: AnimPose = RenderAnim.lying_pose(0.0)
	var worst: float = 0.0
	var worst0: float = 0.0
	for i in range(AnimRig.N):
		worst = maxf(worst, lie.q[i].angle_to(ko.q[i]))
		worst0 = maxf(worst0, lie0.q[i].angle_to(ko.q[i]))
	_expect(lie != null and worst < 0.0001 and lie.hips.distance_to(ko.hips) < 0.0001 and lie.family == "prone", "horde arrive: the lying pose, long after the fall, is the knock-out's (worst bone %.5f rad, family %s)" % [worst, lie.family])
	_expect(worst0 > 0.3, "horde arrive: at the moment of the fall it is the stagger (worst bone %.2f rad from the limp pose, 0.3 wanted)" % worst0)
	lie.q[0] = Quaternion(Vector3(1, 0, 0), 1.0)
	_expect(RenderAnim.lying_pose().q[0].angle_to(ko.q[0]) < 0.0001 and AnimData.pose(String(AnimData.horde.fallen.pose)).q[0].angle_to(ko.q[0]) < 0.0001, "horde arrive: the lying pose is a new one each ask (changing it changes no shared pose)")
	RenderAnim.horde_poses = false
	_expect(RenderAnim.lying_pose() == null, "horde arrive: with --no-horde-poses there is no lying pose (a view keeps what it had)")
	RenderAnim.horde_poses = was_p
	RenderAnim.horde_strikes = was_s
	RenderAnim.debug_checks = was_c
	print("horde arrive: mid-entrance head %.1f (guard %.1f), foot %.1f, settled %.1f; fresh %s; lying worst %.5f" % [float(on.mid_x), float(off.mid_x), float(on.mid_foot), float(on.late_x), str(res[0]), worst])


## Pile-On's weak enemies take three lights (docs/animation/pack-reel.md): every light that does not fell shows a reel of its own, the two poses in turn, and the fell reads as a knock-over. Real blows (DirHorde._throw) on a fodder held in reach.
func _pr_run(gap: int) -> Dictionary:
	var S: SimState = _hz_start(7)
	var P = S.fighters[0]
	var ready: bool = false
	while main.host.ticks < 600 and not ready:
		main.frame(1.0 / 60.0)
		var G = S.fighters[2]
		if G.hd.phase == 2 and not G.out and main.host.ticks > 150:
			G.hd.kind = 1
			G.hd.worth = 3.0
			ready = true
	var M = S.fighters[2]
	for i in range(12):   # held in front of the seat until it has turned to face it
		M.x = SimWrap.wrap(P.x + 70.0 * P.face)
		M.y = P.y
		S.horde.mark[2] = 0
		M.hd.phase = 2
		M.hd.ready = S.tick + 600
		M.vx = 0.0
		M.vy = 0.0
		M.rush = null
		M.face = -P.face
		main.frame(1.0 / 60.0)
	var out: Dictionary = {"hits": [], "felled": -1, "hash": ""}
	var thrown: int = 0
	var worth: float = 3.0
	var prev: Dictionary = {}
	for t in range(3 * gap + 8):
		if t % gap == 0 and thrown < 3 and not M.out:
			M.x = SimWrap.wrap(P.x + 70.0 * P.face)
			M.y = P.y
			S.horde.mark[0] = 2
			M.vx = 0.0
			M.vy = 0.0
			M.rush = null
			DirHorde._throwAt(S, P, 1, 2)   # at the watched body itself: _throw may pick another
			thrown += 1
		for q in range(2, 5):
			S.fighters[q].hd.ready = S.tick + 600   # no enemy winds up meanwhile: a blow on the seat would spoil its light
		if int(P.hd.at) != 0 and not M.out:
			M.x = SimWrap.wrap(P.x + 70.0 * P.face)   # held in reach until the blow lands
			M.y = P.y
		main.frame(1.0 / 60.0)
		if M.out or (S.jugOn and DirHorde.broken(M)):   # spent: it falls, or with the juggle on breaks open
			out.felled = t
			break
		var af: AnimFighter = RenderAnim.fighter(S, M)
		var m: Dictionary = _hz_marks(S, 2)
		var now: Dictionary = {"head": Vector2(m.head.x - m.pelvis.x, m.head.y), "hand": (m.hr.y + m.hl.y) * 0.5, "pelvis": m.pelvis.y}   # sockets are the body's own space (x ahead of it): no turn by the facing
		if float(M.hd.worth) < worth:
			worth = float(M.hd.worth)
			out.hits.append({"at": t, "before": prev, "seen": []})
		for h in out.hits:
			if t - int(h.at) <= 5:
				h.seen.append(now)
		prev = now
	out.hash = str(SimHash.stateHash(S).gameplay)
	return out


func _test_pack_reel() -> void:
	var was_hv: bool = RenderAnim.hit_variants
	RenderAnim.hit_variants = false   # the generic hit reaction under a reel is drawn with variety (which blows came before picks it): off, so the rows read the reels
	var was_m: bool = RenderAnim.reduced_motion
	var was_p: bool = RenderAnim.horde_poses
	RenderAnim.horde_poses = true
	for calm in [false, true]:
		RenderAnim.reduced_motion = calm
		var k: float = 0.75 if calm else 1.0
		for gap in [8, 18]:
			var r: Dictionary = _pr_run(gap)
			var tag: String = "pack reel (lights %d ticks apart%s)" % [gap, ", Reduce motion" if calm else ""]
			_expect(r.hits.size() == 2 and int(r.felled) >= 0, "%s: two lights land without spending it and the third does (%d reeled, fell at %d)" % [tag, r.hits.size(), int(r.felled)])
			if r.hits.size() != 2:
				continue
			var a: Dictionary = r.hits[0].seen[3]
			var b: Dictionary = r.hits[1].seen[3]
			var a1: Dictionary = r.hits[0].seen[1]
			var b1: Dictionary = r.hits[1].seen[1]
			_expect(a.head.x <= (-4.0 if calm else -8.0) and a.hand >= 36.0 + 16.0 * k, "%s: the first light throws it back (head %.1f behind the pelvis, hands at %.1f)" % [tag, -a.head.x, a.hand])
			_expect(b.head.x - a.head.x >= 18.0 * k and a.head.y - b.head.y >= 8.0 * k and a.hand - b.hand >= 14.0 * k, "%s: the second light doubles it over, plainly another pose (head %.1f further forward and %.1f lower, hands %.1f lower than the first reel)" % [tag, b.head.x - a.head.x, a.head.y - b.head.y, a.hand - b.hand])
			_expect(a1.head.x <= (-3.0 if calm else -8.0) and b1.head.x - a.head.x >= 14.0 * k, "%s: each reel is up within a tick of its blow (head %.1f behind after the first, %.1f forward of that after the second)" % [tag, -a1.head.x, b1.head.x - a.head.x])
	RenderAnim.reduced_motion = false
	RenderAnim.horde_poses = true
	var on: Dictionary = _pr_run(8)
	RenderAnim.horde_poses = false
	var off: Dictionary = _pr_run(8)
	_expect(String(on.hash) == String(off.hash) and int(on.felled) == int(off.felled), "pack reel: the reels change no state (hash and fall tick the same with the horde poses off)")
	# the fell: knocked off its feet, over, down, then flat; a third of a second, no jump
	RenderAnim.horde_poses = true
	var ko: AnimPose = AnimData.pose(String(AnimData.horde.fallen.pose))
	var n: int = int(AnimData.horde.fallen.in_ticks)
	var step: float = 0.0
	var kick: float = -99.0
	var last: AnimPose = null
	var hip0: float = 0.0
	var gq: Array[Quaternion] = []
	var gp := PackedVector3Array()
	gq.resize(AnimRig.N)
	gp.resize(AnimRig.N)
	for t in range(n + 1):
		var p: AnimPose = RenderAnim.lying_pose(float(t) / 60.0)
		AnimPose.fk(p.q, p.hips, gq, gp)
		var feet: float = maxf(gp[AnimRig.index["foot_l"]].y, gp[AnimRig.index["foot_r"]].y)
		var hip: float = gp[AnimRig.index["pelvis"]].y
		if t == 0:
			hip0 = hip
		kick = maxf(kick, feet - hip)
		if last != null:
			step = maxf(step, p.hips.distance_to(last.hips))
		last = p
	var worst: float = 0.0
	for i in range(AnimRig.N):
		worst = maxf(worst, last.q[i].angle_to(ko.q[i]))
	_expect(n >= 15 and n <= 24 and worst < 0.001, "pack reel: the fall ends in the knock-out pose at %d ticks (worst bone %.4f rad off)" % [n, worst])
	_expect(hip0 >= 24.0 and kick >= 10.0 and step <= 8.0, "pack reel: it starts on its feet (pelvis %.1f), the feet kick %.1f over the pelvis on the way down (10 wanted), and no tick moves the hips more than %.1f (8)" % [hip0, kick, step])
	RenderAnim.reduced_motion = was_m
	RenderAnim.hit_variants = was_hv
	RenderAnim.horde_poses = was_p


## A winding grunt shrugs a light (docs/animation/grunt-shrug.md; GB-020): the sim keeps the wind-up and says horde_shrug. The blow's damage and the cue are handed to the animator as the sim would send them, on the 6th tick of a wind-up. `send`: "" nothing, "hit" the damage alone, "shrug" both for a light, "shot" both for a bolt.
func _gs_run(kind: int, send: String) -> Array:
	var S: SimState = _hz_start(7)
	var rec: Array = []
	var seen: int = 0
	while main.host.ticks < 800 and seen < 34:
		_hz_kind(S, kind)
		main.frame(1.0 / 60.0)
		var M = S.fighters[2]
		if M.hd.phase != 3 and seen == 0:
			continue
		seen += 1
		var af: AnimFighter = RenderAnim.fighter(S, M)
		if seen == 6 and send != "":
			var de := SimState.FxEvent.new()
			de.type = "damage"
			de.tick = S.tick
			de.victim = 2.0
			de.attacker = 0.0
			de.kind = "light"
			de.amount = 26.0
			de.region = "core"
			var ev: Array = [de]
			if send == "shot":
				de.kind = "blast"
			if send == "shrug_half":
				af.on_half(S.tick)   # the cue of a flurry's half, said with the shrug's on the same tick
			if send == "shrug" or send == "shot" or send == "shrug_half":
				var ce := SimState.FxEvent.new()
				ce.type = "cue"
				ce.tick = S.tick
				ce.actor = 2.0
				ce.kind = "horde_shrug"
				ce.text = "shot" if send == "shot" else "light"
				ce.source = "bruiser" if kind == 2 else "speedster"
				ev.append(ce)
			RenderAnim.consume(S, ev)
		var m: Dictionary = _hz_marks(S, 2)
		rec.append({"head": m.head, "pelvis": m.pelvis, "hr": m.hr, "phase": int(M.hd.phase), "reacts": af._reacts.size(), "shrugs": int(af.debug.get("horde_shrugs", 0)), "bad": AnimJoints.violations(af.q, af._rd.shape_key).size()})
	return rec


func _test_grunt_shrug() -> void:
	var was_m: bool = RenderAnim.reduced_motion
	var was_p: bool = RenderAnim.horde_poses
	RenderAnim.horde_poses = true
	RenderAnim.reduced_motion = false
	var n: int = int(AnimData.horde.shrug.ticks)
	for pack in [[2, "bruiser", 8.0], [3, "speedster", 6.0]]:
		var tag: String = "grunt shrug (%s)" % pack[1]
		var base: Array = _gs_run(pack[0], "")
		var hit: Array = _gs_run(pack[0], "hit")
		var got: Array = _gs_run(pack[0], "shrug")
		if got.size() < 34 or base.size() < 34 or hit.size() < 34:
			_expect(false, "%s: no wind-up to stage (%d ticks)" % [tag, got.size()])
			continue
		var drop: float = 0.0
		var late: float = 0.0
		var bad: int = 0
		var same_phase: bool = true
		for i in range(got.size()):
			if i >= 5 and i < 5 + n:
				drop = maxf(drop, float(base[i].head.y) - float(got[i].head.y))
			if i >= 5 + n + 3:
				late = maxf(late, (got[i].head - base[i].head).length())
			bad = maxi(bad, int(got[i].bad) - int(base[i].bad))
			same_phase = same_phase and int(got[i].phase) == int(base[i].phase)
		_expect(drop >= float(pack[2]), "%s: the body gives under the blow (head %.1f units lower than the same wind-up unhit, %.0f wanted)" % [tag, drop, pack[2]])
		_expect(int(got[7].shrugs) == 1 and int(got[7].reacts) == int(base[7].reacts) and int(hit[7].reacts) > int(base[7].reacts), "%s: no flinch plays for a shrugged blow (reactions %d, unhit %d; the same blow without the cue %d)" % [tag, int(got[7].reacts), int(base[7].reacts), int(hit[7].reacts)])
		_expect(same_phase and late <= 1.0, "%s: the wind-up carries on and the shrug is gone after its %d ticks (head %.2f from the unhit run afterwards, phases the same %s)" % [tag, n, late, str(same_phase)])
		var bolt: Array = _gs_run(pack[0], "shot")
		_expect(bolt.size() > 7 and int(bolt[7].shrugs) == 1 and int(bolt[7].reacts) == int(base[7].reacts) and (bolt[7].head - got[7].head).length() < 0.001, "%s: a bolt is shrugged the same way, with no flinch" % tag)
		_expect(bad <= 0, "%s: within the joint limits (%d more violations than unhit)" % [tag, bad])
		RenderAnim.reduced_motion = true
		var rb: Array = _gs_run(pack[0], "")
		var rg: Array = _gs_run(pack[0], "shrug")
		var rdrop: float = 0.0
		for i in range(5, mini(5 + n, rg.size())):
			rdrop = maxf(rdrop, float(rb[i].head.y) - float(rg[i].head.y))
		_expect(rdrop >= float(pack[2]), "%s: whole under Reduce motion (head %.1f lower)" % [tag, rdrop])
		RenderAnim.reduced_motion = false
	RenderAnim.horde_poses = false
	var off_h: Array = _gs_run(2, "hit")
	var off_s: Array = _gs_run(2, "shrug")
	var diff: float = 0.0
	for i in range(mini(off_h.size(), off_s.size())):
		diff = maxf(diff, (off_h[i].head - off_s[i].head).length())
	_expect(diff < 0.001 and int(off_s[7].shrugs) == 0, "grunt shrug: with the horde poses off the cue changes nothing (head %.4f apart)" % diff)
	RenderAnim.reduced_motion = was_m
	RenderAnim.horde_poses = was_p


## The kept target's body cue (docs/animation/target-body.md; the target spec's step 2, "The body cue"). A horde match with the kept target on (data/director/interrupts.json target.enabled, set in place for the test and put back) and a
## scripted run of target changes made through the director's own `_setTarget` (so the cue horde_target is sent as the game sends it): a seat's target moves between pack bodies, one of them lifted 220 units, then to nobody. The same run
## is played with `RenderAnim.target_body` off as the control: the sim is the same in both (the cue is render only), so every difference between the two runs is this layer's.
func _tg_run(body_on: bool, sim_on: bool, ticks: int) -> Dictionary:
	# staged with the pack's stand-clear stop off, whatever Orb's switches say (pile_stand_clear): the row's scene is its own, not where the pack
	# is set to stand (stop on: another distance, and these two rows sit just past their bars)
	var was_clear: bool = DirHorde.standClear()
	DirHorde._c().play["standClear"] = false
	var got: Dictionary = _tg_run_staged(body_on, sim_on, ticks)
	DirHorde._c().play["standClear"] = was_clear
	return got


func _tg_run_staged(body_on: bool, sim_on: bool, ticks: int) -> Dictionary:
	var was_b: bool = RenderAnim.target_body
	var was_s = DirInterrupt.data().get("target", {}).get("enabled", false)
	RenderAnim.target_body = body_on
	DirInterrupt.data()["target"]["enabled"] = sim_on
	var S: SimState = _hz_start(7)
	var P = S.fighters[0]
	var af: AnimFighter = RenderAnim.fighter(S, P)
	var rec: Array = []
	var plan: Dictionary = {150: [2], 190: [3], 240: [2], 290: [3], 292: [2], 294: [4], 296: [3], 340: [-1], 420: [3, 2], 450: [4], 451: [3]}
	var hash0: String = ""
	var head: int = AnimRig.index["head"]
	while main.host.ticks < ticks:
		var tk: int = main.host.ticks
		if plan.has(tk) and sim_on:
			for k in plan[tk]:
				DirHorde._setTarget(S, P, int(k), "point" if int(k) >= 0 else "leash")
		if tk >= 140:
			S.fighters[3].y = P.y + 220.0   # one body lifted, so two targets can differ in height
		if tk >= 240 and tk < 240 + int(AnimData.horde.target.gaze_ticks) + 2:
			S.fighters[2].x = S.fighters[3].x   # tick 240's change is between two bodies at the same pitch: the new target is held where the old one is, whatever the pack's own spacing (the lanes' gap is Pile-On's tuning)
			S.fighters[2].y = S.fighters[3].y
		main.frame(1.0 / 60.0)
		var T_now: float = S.T
		var row: Dictionary = {"tick": main.host.ticks, "gaze": af._tg_cur, "to": af._tg_to, "ti": af._tg_i, "rdy": af._rdy, "vface": af.vface, "sface": float(P.face), "flips": int(af.debug.get("face_flips", 0)), "turns": int(af.debug.get("tg_turns", 0)),
				"head": af.q[head], "mode": af._tg_mode, "viol": AnimJoints.violations(af.q, af._rd.shape_key).size(), "hand": af.socket("hand_r"), "hd": af.socket("head"), "b": []}
		for k in range(2, 5):
			var g = S.fighters[k]
			var ag: AnimFighter = RenderAnim.fighter(S, g)
			var hsq: Dictionary = ag._hd_seq
			row.b.append({"seq": "%s@%.4f" % [str(hsq.get("id", "")), float(hsq.get("t0", 0.0))], "vf": ag.vface, "turned": T_now - ag._turn_t0, "ph": int(g.hd.phase), "sq": ag._sq_t0 > -1.0e8, "sqs": ag._sq_seat, "sqt": ag._sq_tick, "hand": ag.socket("hand_r"), "hd": ag.socket("head"), "out": g.out, "viol": AnimJoints.violations(ag.q, ag._rd.shape_key).size(), "sq_n": int(ag.debug.get("tg_squares", 0))})
		rec.append(row)
	hash0 = str(SimHash.stateHash(S).gameplay)
	RenderAnim.target_body = was_b
	DirInterrupt.data()["target"]["enabled"] = was_s
	return {"rec": rec, "hash": hash0}


## A dropped kept press (the stand-in's table: the felling blow's follow-through holds a beat, then the ready stance, no extra swing). Staged as `_hs_blow` stages a blow: a pack body 60 units from the seat, a light press
## thrown at it, then the target let go as the blow lands (what a fall does). The ready stance must wait for the follow-through (the blow's record is alive) and come after it; the seat draws no second blow.
func _tg_after_blow() -> Dictionary:
	var was_s = DirInterrupt.data().get("target", {}).get("enabled", false)
	DirInterrupt.data()["target"]["enabled"] = true
	var S: SimState = _hz_start(7)
	var P = S.fighters[0]
	var af: AnimFighter = RenderAnim.fighter(S, P)
	var staged: bool = false
	while main.host.ticks < 600 and not staged:
		main.frame(1.0 / 60.0)
		var M = S.fighters[2]
		if M.hd.phase == 2 and not M.out and main.host.ticks > 150:
			M.hd.worth = 99.0
			M.x = SimWrap.wrap(P.x + 60.0)
			M.y = P.y
			DirHorde._setTarget(S, P, 2, "point")
			DirHorde._throw(S, P, 1)
			staged = true
	var land: int = int(P.hd.at)
	var n0: int = af._hs_n
	var held_early: float = 0.0
	var ready_late: float = 0.0
	var alive_ticks: int = 0
	var let_go: bool = false
	for k in range(110):
		if not let_go and main.host.ticks >= land:
			DirHorde._setTarget(S, P, -1, "fall", true)
			let_go = true
		main.frame(1.0 / 60.0)
		if af._hs_ex != null:
			alive_ticks += 1
			if main.host.ticks > land + 8:   # (the weight left over from the seat's nobody before the press eases out over the first ticks)
				held_early = maxf(held_early, af._rdy)
		elif let_go:
			ready_late = maxf(ready_late, af._rdy)
	var out: Dictionary = {"held": held_early, "late": ready_late, "alive": alive_ticks, "blows": af._hs_n - n0}
	DirInterrupt.data()["target"]["enabled"] = was_s
	return out


## Nobody targeted, one enemy 10 bh behind, the fighter facing the other way, and a press: a swing at the air (X) or a refused shot (RB with X). The sim turns the fighter to the nearest body on the press (Encounter moves the
## mark on it), and the drawn face must follow: with nobody the drawing is the sim's own facing, not a kept one. The mark starts on a body 40 bh ahead (so the sim faces ahead and nothing is near on that side).
func _tg_nobody_turn(shot: bool) -> Dictionary:
	var was_s = DirInterrupt.data().get("target", {}).get("enabled", false)
	DirInterrupt.data()["target"]["enabled"] = true
	var S: SimState = _hz_start(7)
	var P = S.fighters[0]
	var af: AnimFighter = RenderAnim.fighter(S, P)
	while main.host.ticks < 160:
		main.frame(1.0 / 60.0)
	DirHorde._setTarget(S, P, -1, "escape")
	S.horde.mark[0] = 3
	var bh: float = float(DirBands.BH)
	var ahead: float = 1.0
	var before: float = 0.0
	for k in range(70):
		S.fighters[3].x = SimWrap.wrap(P.x + ahead * 40.0 * bh)
		S.fighters[4].x = SimWrap.wrap(P.x + ahead * 45.0 * bh)
		S.fighters[2].x = SimWrap.wrap(P.x - ahead * 10.0 * bh)
		for bi in [2, 3, 4]:
			S.fighters[bi].y = P.y
		if k == 20:
			before = af.vface
			if shot:
				P.act.mode = 1
			DirHorde.takes(S, P, "light")
		main.frame(1.0 / 60.0)
	var out: Dictionary = {"before": before, "after": af.vface, "want": -ahead, "sim": float(P.face)}
	DirInterrupt.data()["target"]["enabled"] = was_s
	return out


func _test_target_body() -> void:
	AnimData.load_every_wave()
	var was_p: bool = RenderAnim.horde_poses
	var was_c: bool = RenderAnim.debug_checks
	RenderAnim.horde_poses = true
	RenderAnim.debug_checks = true
	var on: Dictionary = _tg_run(true, true, 520)
	var ctl: Dictionary = _tg_run(false, true, 520)
	var off_a: Dictionary = _tg_run(true, false, 520)
	var off_b: Dictionary = _tg_run(false, false, 520)
	RenderAnim.horde_poses = was_p
	RenderAnim.debug_checks = was_c
	var R: Array = on.rec
	var C: Array = ctl.rec
	var C0: Dictionary = AnimData.horde.target
	var gt: int = int(C0.gaze_ticks)
	_expect(str(on.hash) == str(ctl.hash), "target body: the sim is the same with the body cue on and off (render only: gameplay hash %s against %s)" % [str(on.hash).left(8), str(ctl.hash).left(8)])
	# row 1: a change turns the head and chest to the new target within the data's 6 ticks, eased, with no jump; never rate-limited
	var ix: Dictionary = {}
	for r in R:
		ix[int(r.tick)] = r
	var lines: Array = []
	var best: Array = [150, "the first change"]   # (the isolated changes, ticks 150, 190 and 240: the rows read the one whose turn is longest, whatever the bodies' heights are)
	var best_tot: float = -1.0
	for t_try in [150, 190, 240]:
		var tt: float = absf(ix[int(t_try) + gt + 1].to.y - ix[int(t_try)].gaze.y)
		if tt > best_tot:
			best_tot = tt
			best = [t_try, "at tick %d" % t_try]
	for pair in [best]:
		var t0: int = int(pair[0])   # the change is made before the frame of tick t0; the frame that follows (record t0 + 1) is the first to draw it
		var a: Vector2 = ix[t0].gaze
		var done: Dictionary = ix[t0 + gt + 1]
		var tot: float = absf(done.to.y - a.y)
		var step: float = 0.0
		var moving: int = 0
		var hs: float = 0.0
		for t in range(t0, t0 + gt + 1):
			var d: float = absf(ix[t + 1].gaze.y - ix[t].gaze.y)
			step = maxf(step, d)
			if d > 0.004:
				moving += 1
			hs = maxf(hs, float(ix[t].head.angle_to(ix[t + 1].head)))
		_expect(tot > 0.25, "target body: the change %s turns the gaze %.2f rad (0.25 wanted)" % [pair[1], tot])
		_expect(absf(done.gaze.y - done.to.y) <= 0.02 * maxf(tot, 0.1) + 0.003, "target body: the turn %s is done %d ticks after the frame that draws it (%.3f of %.3f rad left)" % [pair[1], gt, absf(done.gaze.y - done.to.y), tot])
		_expect(moving >= 4 and step <= 0.45 * tot + 0.02, "target body: the turn %s is eased, in %d steps, the biggest %.3f of %.3f rad (no skipped frame)" % [pair[1], moving, step, tot])
		_expect(hs <= 0.5 * tot + 0.02, "target body: the head bone moves at most %.3f rad a tick over a %.3f rad turn (%s)" % [hs, tot, pair[1]])
		lines.append("%s %.2f rad in %d steps" % [pair[1], tot, moving])
	# a change to a body at the same pitch still shows: tick 240 moves the target between two bodies the head sees at the same angle, and the nod (a dip and back) reads it. It is read as the gaze's dip under its own target, which
	# only the nod makes (the head bone's turn is not a test of it: with the nod at 0 the head still turns 0.255 rad); with the nod's data set to 0 the same read must come out empty
	var nod_k: float = absf(float(AnimData.horde.target.nod))
	var nod_max: float = 0.0
	var nod_turn: float = 0.0
	for t in range(240, 240 + gt + 2):
		nod_max = maxf(nod_max, absf(float(ix[t].gaze.y) - float(ix[t].to.y)))
		nod_turn = maxf(nod_turn, float(ix[t].head.angle_to(ix[239].head)))
	_expect(absf(ix[239].to.y - ix[240 + gt + 1].to.y) < 0.02 and nod_max >= 0.5 * nod_k and nod_k >= 0.05, "target body: a change to a body at the same pitch still shows: the gaze dips %.3f rad under its target (the nod %.2f; half of it wanted), the head turning %.3f" % [nod_max, nod_k, nod_turn])
	var nod_was = AnimData.horde.target.nod
	AnimData.horde.target["nod"] = 0.0
	var nod0: Dictionary = _tg_run(true, true, 260)
	AnimData.horde.target["nod"] = nod_was
	var ctl_dip: float = 0.0
	for r in nod0.rec:
		if int(r.tick) >= 240 and int(r.tick) < 240 + gt + 2:
			ctl_dip = maxf(ctl_dip, absf(float(r.gaze.y) - float(r.to.y)))
	_expect(ctl_dip < 0.01, "target body: with the nod's data at 0 the same read finds no dip (%.4f; the head still turns, which is why the read is the dip)" % ctl_dip)
	# a change inside the last turn starts its own from where the head is: ticks 290, 292, 294, 296 are four changes in seven ticks, every one a new turn (never limited), the last one done 6 ticks after it is drawn
	var turns: int = int(ix[297].turns) - int(ix[289].turns)
	_expect(turns == 4, "target body: four changes in seven ticks are four turns, none dropped (%d)" % turns)
	_expect(absf(ix[296 + gt + 1].gaze.y - ix[296 + gt + 1].to.y) <= 0.02, "target body: the last of them reaches its target %d ticks after it is drawn (%.3f against %.3f)" % [gt, ix[296 + gt + 1].gaze.y, ix[296 + gt + 1].to.y])
	# two changes in one tick (420: to 3 then to 2) turn once, to the last
	_expect(int(ix[421].turns) - int(ix[419].turns) == 1 and int(ix[421].ti) == 2, "target body: two changes in one tick make one turn, to the last (%d turn, to slot %d)" % [int(ix[421].turns) - int(ix[419].turns), int(ix[421].ti)])
	# row 2: the new target squares up, 12 ticks at most, once in 60, never over a wind-up or a blow
	var starts: Dictionary = {}
	var longest: int = 0
	var bad_phase: int = 0
	var gaps_ok: bool = true
	var seen_sq: int = 0
	var cut_phase: int = 0
	for bi in range(3):
		var run: int = 0
		var last_start: int = -100000
		for r in R:
			var bb: Dictionary = r.b[bi]
			if bb.sq:
				run += 1
				longest = maxi(longest, run)
				if run == 1:
					seen_sq += 1
					if int(bb.ph) != 1 and int(bb.ph) != 2:
						bad_phase += 1
					if int(r.tick) - last_start < 60:
						gaps_ok = false
					last_start = int(r.tick)
			else:
				run = 0
	_expect(seen_sq >= 3, "target body: %d squares up in the run (3 or more wanted)" % seen_sq)
	_expect(longest <= int(C0.square.ticks) + 1, "target body: a square-up lasts at most %d ticks (longest %d, one more allowed for the tick the cue lands on)" % [int(C0.square.ticks), longest])
	_expect(bad_phase == 0, "target body: no square-up begins on a body winding up, striking, reeling or down (%d did)" % bad_phase)
	_expect(gaps_ok, "target body: a body squares up at most once in 60 ticks")
	var worst_wind: float = 0.0
	var wind_n: int = 0
	var worst_sq: float = 0.0
	var seq_bad: int = 0
	var ph_age: Array = [0, 0, 0]   # ticks since each body's phase last changed (the first ticks of a wind-up still carry the springs of the pose before it)
	var ph_last: Array = [-1, -1, -1]
	for i in range(R.size()):
		for bi in range(3):
			ph_age[bi] = 0 if int(R[i].b[bi].ph) != int(ph_last[bi]) else int(ph_age[bi]) + 1
			ph_last[bi] = int(R[i].b[bi].ph)
			if int(R[i].b[bi].ph) == 3 and R[i].b[bi].seq != C[i].b[bi].seq:
				seq_bad += 1
			var bb: Dictionary = R[i].b[bi]
			var cb: Dictionary = C[i].b[bi]
			var d: float = maxf(bb.hand.distance_to(cb.hand), bb.hd.distance_to(cb.hd))
			var same_face: bool = float(bb.vf) == float(cb.vf) and float(bb.turned) > 0.8 and float(cb.turned) > 0.8 and ph_age[bi] >= 8   # (a body turned to face the seat is drawn in the turn and its springs ring on after it: only the ticks both bodies face one way and last turned over 0.8 s ago are compared)
			if int(bb.ph) >= 3 and int(bb.ph) <= 5 and same_face:
				wind_n += 1
				worst_wind = maxf(worst_wind, d)
			if bb.sq:
				worst_sq = maxf(worst_sq, d)
	_expect(seq_bad == 0, "target body: every wind-up is the same sequence from the same start as without the cue (%d ticks of a wind-up differ; its pose %.1f units off the control at the worst over %d settled ticks, reported)" % [seq_bad, worst_wind, wind_n])
	var over_wind: int = 0
	for r in R:
		for bb in r.b:
			if bb.sq and int(bb.ph) >= 3:
				over_wind += 1
	_expect(over_wind <= 3 * seen_sq, "target body: a wind-up that begins in a square-up cuts it within 3 ticks (%d ticks of the pose over a wind-up, %d square-ups)" % [over_wind, seen_sq])
	_expect(worst_sq >= 4.0, "target body: the square-up moves the body (a hand or the head %.1f units off the control; 4 wanted)" % worst_sq)
	# row 3: nobody: the ready stance, the face kept, no turn by itself, the head level
	var nb: Dictionary = ix[380]
	_expect(int(nb.ti) == -1 and nb.gaze.length() <= 0.01 and float(nb.rdy) >= 0.6, "target body: with nobody targeted the head is level (%.3f) and the ready stance is in (%.2f of its weight; 0.6 wanted)" % [nb.gaze.length(), float(nb.rdy)])
	var flips: int = int(ix[415].flips) - int(ix[345].flips)
	var sim_flips: int = 0
	for t in range(346, 416):
		if float(ix[t].sface) != float(ix[t - 1].sface):
			sim_flips += 1
	_expect(float(ix[415].vface) == float(ix[415].sface) and flips <= sim_flips, "target body: with nobody targeted for 70 ticks the drawn face is the sim's and turns no oftener than it (%d drawn turns, the sim's face turned %d times)" % [flips, sim_flips])
	var rdy_hand: float = 0.0
	for t in range(360, 415):
		rdy_hand = maxf(rdy_hand, ix[t].hand.distance_to(C[t - int(R[0].tick)].hand))
	_expect(rdy_hand >= 2.0, "target body: the ready stance moves the hand (%.1f units off the control; 2 wanted)" % rdy_hand)
	# the face: a target on the other side turns the body once
	var seat_flips: int = int(R[R.size() - 1].flips) - int(R[0].flips)
	var ctl_flips: int = int(C[C.size() - 1].flips) - int(C[0].flips)
	var ab: Dictionary = _tg_after_blow()
	_expect(int(ab.alive) >= 10 and float(ab.held) <= 0.05, "target body: after a target is let go as the blow lands the ready stance waits for the follow-through (%d ticks of it, ready weight %.2f meanwhile; 0.05 allowed)" % [int(ab.alive), float(ab.held)])
	_expect(float(ab.late) >= 0.6 and int(ab.blows) == 1, "target body: then the ready stance comes in (%.2f of its weight; 0.6 wanted) with no second swing (%d blow drawn; 1 wanted)" % [float(ab.late), int(ab.blows)])
	for shot in [false, true]:
		var nt: Dictionary = _tg_nobody_turn(shot)
		_expect(float(nt.before) != float(nt.want) and float(nt.after) == float(nt.want) and float(nt.sim) == float(nt.want), "target body: with nobody targeted and one enemy 10 bh behind, %s turns the drawn face to it (was %.0f, now %.0f, the sim has %.0f, behind is %.0f)" % ["a refused shot" if shot else "a swing at the air", float(nt.before), float(nt.after), float(nt.sim), float(nt.want)])
	# the joints
	var viol: int = 0
	for r in R:
		viol += int(r.viol)
		for bb in r.b:
			viol += int(bb.viol)
	_expect(viol == 0, "target body: %d joints past a limit over %d ticks, the seat and three pack bodies (0 wanted)" % [viol, R.size()])
	for id in ["hz.hold.ready", "hz.hold.square"]:
		_expect(AnimData.pose_exists(id) and AnimJoints.violations(AnimData.pose(id).q, "").size() == 0, "target body: the hold %s is within the joint limits" % id)
	# off: with the switch off, nothing is drawn differently
	var off_worst: float = 0.0
	for i in range(off_a.rec.size()):
		var x: Dictionary = off_a.rec[i]
		var y: Dictionary = off_b.rec[i]
		off_worst = maxf(off_worst, maxf(x.hand.distance_to(y.hand), x.hd.distance_to(y.hd)))
		for bi in range(3):
			off_worst = maxf(off_worst, maxf(x.b[bi].hand.distance_to(y.b[bi].hand), x.b[bi].hd.distance_to(y.b[bi].hd)))
	_expect(off_worst == 0.0 and str(off_a.hash) == str(off_b.hash), "target body: with the kept-target switch off the seat and the pack are drawn exactly as without the layer (worst %.4f units)" % off_worst)
	print("target body: %s; squares up %d (longest %d ticks); ready %.2f; flips %d against %d; worst square-up %.1f units" % [" | ".join(lines), seen_sq, longest, float(nb.rdy), seat_flips, ctl_flips, worst_sq])


## Pile-On: a body that is away (out of the run, not drawn) gets no work on a tick, and one that comes back is started afresh (docs/animation/pending/away-bodies).
func _test_away_bodies() -> void:
	AnimData.load_every_wave()
	var S: SimState = _hz_start(7)
	var was_on: bool = RenderAnim.horde_poses
	RenderAnim.horde_poses = true
	for i in range(200):
		main.frame(DT)
	var worked: int = 0
	var wanted: int = 0
	var away_seen: int = 0
	for i in range(120):
		var c0: int = RenderAnim.tick_bodies
		var t0: int = S.tick
		main.frame(DT)
		var ticks: int = S.tick - t0
		worked += RenderAnim.tick_bodies - c0
		for f in S.fighters:
			if f.out:
				away_seen += ticks
			else:
				wanted += ticks
	print("away bodies: %d bodies worked on for %d in play (%d away) over 120 frames of %d slots" % [worked, wanted, away_seen, S.fighters.size()])
	_expect(away_seen > 0 and wanted > 0, "away bodies: the staged match had %d away and %d in play" % [away_seen, wanted])
	_expect(worked == wanted, "away bodies: a tick worked on %d bodies where %d were in play" % [worked, wanted])
	# one goes away and comes back: nothing it was doing comes with it, its view writes it anew, and it is worked on from its first tick back
	var k: int = -1
	for i in range(2, S.fighters.size()):
		if not S.fighters[i].out:
			k = i
			break
	var bad: Array = []
	if k < 0:
		bad.append("no pack body was in play")
	else:
		var f = S.fighters[k]
		var old: AnimFighter = RenderAnim.fighter(S, f)
		old.on_skim(S.T, 800.0)
		old.debug["left_with"] = 1
		var ver: int = old.version
		var was_phase: int = f.hd.phase
		var at := Vector2(f.x, f.y)
		f.hd.phase = 0   # away, with no refill booked (the sim books one with hd.t and would bring it straight back)
		f.hd.t = 0
		f.out = true
		SimHorde.park(f)
		main.frame(DT)
		var held: AnimFighter = RenderAnim.fighter(S, f)
		var c1: int = RenderAnim.tick_bodies
		main.frame(DT)
		main.frame(DT)
		if RenderAnim.fighter(S, f) != held:
			bad.append("it was built again while it stayed away")
		if not f.out:
			bad.append("the staged body did not stay away")
		f.out = false
		f.hd.phase = was_phase
		f.x = at.x
		f.y = at.y
		main.frame(DT)
		var back: AnimFighter = RenderAnim.fighter(S, f)
		if back == old or back.debug.has("left_with"):
			bad.append("it came back with the state it left with")
		if back.version <= ver:
			bad.append("its view would not write it anew (version %d, was %d)" % [back.version, ver])
		if back.resting:
			bad.append("it came back still marked as resting")
		if RenderAnim.tick_bodies <= c1:
			bad.append("nothing was worked on after it came back")
	_expect(bad.is_empty(), "away bodies, one gone and back: %s" % str(bad))
	RenderAnim.horde_poses = was_on


func _test_horde_poses() -> void:
	AnimData.load_every_wave()
	var was_on: bool = RenderAnim.horde_poses
	var was_checks: bool = RenderAnim.debug_checks
	RenderAnim.horde_poses = true
	RenderAnim.debug_checks = true
	var data: Dictionary = AnimData.horde
	# the poses: every pose of the wave is in a sequence, and stands within the joint limits (the lint reads them all, this names them)
	var used: Dictionary = {}
	for sid in AnimData.entries:
		if String(sid).begins_with("hz."):
			for ph in AnimData.entries[sid].phases:
				used[String(ph.pose)] = true
	var npose: int = 0
	var over: Array = []
	for id in AnimData.poses:
		if String(id).begins_with("hz.") and not String(id).begins_with("hz.hold."):   # (the two holds of the target body cue are read by their own row)
			npose += 1
			var viol: int = AnimJoints.violations(AnimData.pose(String(id)).q, "").size()
			if viol > 0 or not used.has(String(id)):
				over.append("%s (%d joints past a limit, used %s)" % [id, viol, str(used.has(String(id)))])
	_expect(npose == 20 and over.is_empty(), "horde poses: %d poses of wave horde1 (20 expected), each in a sequence and within the joint limits; the others: %s" % [npose, str(over)])
	# the juggle's poses (docs/animation/juggle-plan.md): fifteen holds, within the joint limits, and no two of them (nor any and the knock-out) near the same outline, or a pinball reads as one limp tumble
	var sil = load("res://render/anim/tools/silhouette_lint.gd")
	var jg: Array = []
	var jg_over: Array = []
	for id in AnimData.poses:
		if String(id).begins_with("hz.hold.jg_"):
			jg.append(String(id))
			if AnimJoints.violations(AnimData.pose(String(id)).q, "").size() > 0:
				jg_over.append(String(id))
	var masks: Dictionary = {}
	for id in jg + ["down.ko"]:
		masks[id] = sil.mask(AnimData.pose(String(id)))
	var near: float = 0.0
	var near_pair: String = ""
	var keys: Array = masks.keys()
	for i in range(keys.size()):
		for j in range(i + 1, keys.size()):
			var v: float = sil.iou(masks[keys[i]], masks[keys[j]])
			if v > near:
				near = v
				near_pair = "%s and %s" % [keys[i], keys[j]]
	_expect(jg.size() == 15 and jg_over.is_empty() and near < 0.6, "juggle poses: %d holds (15 expected), past a joint limit: %s; the two nearest outlines, %s, overlap %.2f (under 0.60 wanted)" % [jg.size(), str(jg_over), near_pair, near])
	for kd in ["wind", "swing"]:
		for kn in ["fodder", "bruiser", "speedster"]:
			_expect(AnimData.entries.has(String(data.get(kd, {}).get(kn, ""))), "horde poses: the %s %s has a sequence in the data" % [kn, kd])
	var sim_wind: Dictionary = {"fodder": 14, "bruiser": 18, "speedster": 12}
	# the three tells and their swings
	var fod: Array = _hz_tell(1)
	var bru: Array = _hz_tell(2)
	var spd: Array = _hz_tell(3)
	var lines: Array = []
	for pack in [[fod, "fodder"], [bru, "bruiser"], [spd, "speedster"]]:
		var rec: Array = pack[0]
		var winds: int = 0
		for r in rec:
			if int(r[0]) == 3:
				winds += 1
		_expect(winds >= int(sim_wind[pack[1]]) and rec.size() > winds + 6, "horde poses: the %s winds up for at least %d ticks (%d) and then swings (%d ticks seen)" % [pack[1], int(sim_wind[pack[1]]), winds, rec.size() - winds])
	# fodder: both fists overhead (above the head, apart) at the end of the tell, then both dropped low
	var wl: Dictionary = {}
	var top: float = 0.0
	var apart: float = 0.0
	var low: float = 999.0
	for r in fod:
		var m: Dictionary = r[1]
		if int(r[0]) == 3:
			wl = m
			var hy: float = minf(float(m.hr.y), float(m.hl.y)) - float(m.head.y)
			top = maxf(top, hy)
			if hy >= 10.0:
				apart = maxf(apart, absf(float(m.hr.z) - float(m.hl.z)))   # the widest the fists are in depth while overhead: where the tell stands when the swing starts depends on the pack's arrival (2026-12-15: the slower pack steering ends it a little short of the sequence's last pose), so it is not read at one tick
		else:
			low = minf(low, maxf(float(m.hr.y), float(m.hl.y)))
	_expect(top >= 10.0 and apart >= 8.0 and low <= 45.0, "horde poses: the fodder's both fists go %.1f above the head, and while overhead they are %.1f apart in depth (10 and 8 wanted; the sequence's own last pose is wider, about 15, and the pack's pace decides how far it gets), and the swing drops both to %.1f (45 or lower)" % [top, apart, low])
	# bruiser: one arm far back behind the body, the other forward, then driven through
	var back: float = 0.0
	var fwd_free: float = -99.0
	var through: float = -99.0
	for r in bru:
		var m2: Dictionary = r[1]
		var rx: float = float(m2.hr.x) - float(m2.pelvis.x)
		if int(r[0]) == 3:
			back = minf(back, rx)
			fwd_free = maxf(fwd_free, float(m2.hl.x) - float(m2.pelvis.x))
		else:
			through = maxf(through, rx)
	_expect(back <= -22.0 and fwd_free >= 4.0 and through >= 14.0, "horde poses: the bruiser's arm goes %.1f behind the pelvis (22 wanted), the other hand %.1f ahead (4), and the swing drives it %.1f ahead (14)" % [-back, fwd_free, through])
	# speedster: a deep crouch, then a long lunge
	var sink: float = 999.0
	var p0: float = float(spd[0][1].pelvis.x)
	var lunge_x: float = 0.0
	var reach: float = 0.0
	for r in spd:
		var m3: Dictionary = r[1]
		if int(r[0]) == 3:
			sink = minf(sink, float(m3.pelvis.y))
		else:
			lunge_x = maxf(lunge_x, float(m3.pelvis.x) - p0)
			reach = maxf(reach, float(m3.hr.x) - float(m3.pelvis.x))
	_expect(sink <= 18.0 and lunge_x >= 14.0 and reach >= 30.0, "horde poses: the speedster crouches to a pelvis height of %.1f (18 or lower; 32 standing), then lunges %.1f and reaches %.1f ahead of the pelvis (14 and 30)" % [sink, lunge_x, reach])
	# the reel of a pack body struck and still up, the fall, the downed seat, the flinch, the worn read: staged in one match each
	var S: SimState = _hz_start(7)
	var staged: bool = false
	var t0: int = 0
	var head0: float = 0.0
	var reel_dx: float = 0.0
	var reel_end: float = 0.0
	while main.host.ticks < 600 and not staged:
		main.frame(1.0 / 60.0)
		var M = S.fighters[2]
		if M.hd.phase == 2 and not M.out and main.host.ticks > 150:
			M.hd.phase = 5
			M.hd.t = main.host.ticks + 13
			staged = true
			t0 = main.host.ticks
			head0 = float(_hz_marks(S, 2).head.x)
	var tk: int = 0
	while staged and tk < 24:
		main.frame(1.0 / 60.0)
		tk += 1
		var dx: float = float(_hz_marks(S, 2).head.x) - head0
		if tk <= 6:
			reel_dx = minf(reel_dx, dx)
	_expect(reel_dx <= -8.0, "horde poses: a pack body struck and still up reels back %.1f units (8 wanted)" % -reel_dx)
	# the fall: launched (a heavy) and sent (a medium) pack bodies go limp, flat on the back, and stay while the sim keeps the phase. Staged with fall flight off, then on: the body is followed wherever
	# the sim puts it (with flight on DirHorde._fell carries it to a flight slot at once, and its place refills), never read from slot 2
	for fl in [false, true]:
		var fh: Dictionary = _hz_fall(fl, 3, 40)
		_expect(fh.staged and fh.held >= 16 and fh.peak_head <= 16.0 and fh.moved == fl, "horde poses: a launched pack body stays limp (%d ticks in the fallen phase), its head no higher than %.1f from tick 12 on (16 or lower; 68 standing), fall flight %s (carried to a flight slot: %s)" % [fh.held, fh.peak_head, "on" if fl else "off", str(fh.moved)])
		# the roof send's arc (WorldBrunt.setRoof(true)): a longer flight that turns the limp body end over end (the sim's rot goes past lying, so mid-flight the head is high), and he lands down: the last 4 fallen ticks
		# the roof's arc: the staged fall is over a house (the planner offers a roof send only down into one) and the row reads only a send the planner picked as ROOF SMASH (DirHorde.roofWhyForTests); the pick is a
		# score among the sends, so it is tried on the next seed until the roof wins
		var fr: Dictionary = {}
		var tries: int = 0
		var used_rs: int = 7
		var got: Dictionary = {}   # the last roof send: searched on until the old wall layer also does harm on it
		for rs in [7, 11, 21, 39, 5, 9, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47]:
			tries += 1
			# 120 ticks: the flight and the house taking him
			fr = _hz_fall(fl, 3, 120, true, rs)
			if not (fr.staged and fr.pick == "ROOF SMASH"):
				continue
			got = fr
			used_rs = rs
			RenderAnim.wall_limp = false
			var old: Dictionary = _hz_fall(fl, 3, 120, true, rs)
			RenderAnim.wall_limp = true
			print("horde poses: roof send, seed %d, %s; house %d struck at tick %d: head up to %.1f mended, %.1f with the wall layer as it was (%s)" % [rs, got.place, got.house, got.struck, got.down, old.down, "the layer moved him" if absf(float(old.down) - float(got.down)) > 0.05 else "the layer never touched him"])
			if int(got.struck) >= 0 and int(old.struck) >= 0 and old.down_n > 0 and old.down > 16.0:
				break
		if not got.is_empty():
			fr = got
		var roof: bool = fr.staged and fr.pick == "ROOF SMASH" and fr.gone and int(fr.struck) >= 0   # (no house struck: the row saw nothing)
		_expect(roof and fr.down_n > 0 and fr.down <= 16.0 and fr.held >= 28 and fr.peak_head > 30.0 and fr.moved == fl, "horde poses: a pack body sent over a roof stays limp until the house takes it, head and hips%s: staged %s, send %s, house %s, up to %.1f (16 or lower; head before the turn comes off %.1f) over %d fully limp ticks (1 or more) from tick %d, held %d (28 or more), drawn head %.1f (over 30), flight slot %s (fall flight %s)" % ["" if roof else " (NO STAGE)", str(fr.staged), fr.pick, str(fr.gone), fr.down, fr.raw, fr.down_n, fr.down_k, fr.held, fr.peak_head, str(fr.moved), str(fl)])
		RenderAnim.wall_limp = false   # the control: the wall layer as it was
		var ctl: Dictionary = _hz_fall(fl, 3, 120, true, used_rs)
		RenderAnim.wall_limp = true
		_expect(int(ctl.struck) >= 0 and ctl.down_n > 0 and ctl.down > 16.0, "horde poses: control, with the wall layer as it was the same send fails that row; no seed that does means the row saw nothing (up to %.1f over %d fully limp ticks)" % [ctl.down, ctl.down_n])
		var fs: Dictionary = _hz_fall(fl, 2, 10)
		_expect(fs.staged and fs.held >= 4 and fs.last_head <= 40.0 and fs.moved == fl, "horde poses: a sent pack body (%d ticks in the fallen phase) is down to a head height of %.1f by its last tick (40 or lower), fall flight %s (carried to a flight slot: %s)" % [fs.held, fs.last_head, "on" if fl else "off", str(fs.moved)])
	# a downed seat: limp and still down for as long as the phase holds, up again when the wave ends
	S = _hz_start(7)
	staged = false
	while main.host.ticks < 600 and not staged:
		main.frame(1.0 / 60.0)
		if S.fighters[2].hd.phase == 2 and main.host.ticks > 150:
			DirHorde._down(S, S.fighters[0])
			staged = true
	var d20: float = 0.0
	var d45: float = 0.0
	for k in range(46):
		main.frame(1.0 / 60.0)
		if k == 20:
			d20 = float(_hz_marks(S, 0).head.y)
		if k == 45:
			d45 = float(_hz_marks(S, 0).head.y)
	var down_phase: int = int(S.fighters[0].hd.phase)
	DirHorde._cleared(S)
	var stand: float = 0.0
	for k in range(45):
		main.frame(1.0 / 60.0)
		stand = float(_hz_marks(S, 0).head.y)
	_expect(down_phase == 7 and d20 <= 16.0 and d45 <= 16.0 and stand >= 55.0, "horde poses: a downed seat is limp at tick 20 (head %.1f) and tick 45 (%.1f) while down (16 or lower), and standing again 45 ticks after the wave's end (head %.1f; 55 or higher)" % [d20, d45, stand])
	# the flinch: a seat struck by a pack blow shows it for that blow's flinchTicks (6, 10, 8 for fodder, bruiser, speedster)
	var durs: Array = []
	for kind in [1, 2, 3]:
		S = _hz_start(7)
		staged = false
		var base_x: float = 0.0
		while main.host.ticks < 600 and not staged:
			main.frame(1.0 / 60.0)
			var M4 = S.fighters[2]
			if M4.hd.phase == 2 and not M4.out and main.host.ticks > 150:
				base_x = float(_hz_marks(S, 0).head.x)
				M4.x = SimWrap.wrap(S.fighters[0].x + 60.0)
				M4.y = S.fighters[0].y
				M4.hd.kind = kind
				M4.hd.phase = 3
				M4.hd.ln = 0
				M4.hd.at = main.host.ticks + 1
				staged = true
		var n_dev: int = 0
		var fl_n: int = 0
		for k in range(24):
			main.frame(1.0 / 60.0)
			if float(_hz_marks(S, 0).head.x) - base_x < -5.0:   # thrown BACK: over these ticks the head drifts about 4 forward on its own, so "moved more than 3" passed with no flinch at all (w9b's negative control)
				n_dev += 1
			fl_n = maxi(fl_n, int(_hz_marks(S, 0).af._hd_fl_n))
		durs.append([n_dev, fl_n])
	var want: Array = [int(SimHorde.packCfg(1).blow.flinchTicks), int(SimHorde.packCfg(2).blow.flinchTicks), int(SimHorde.packCfg(3).blow.flinchTicks)]
	var fl_ok: bool = true
	for i in range(3):
		fl_ok = fl_ok and int(durs[i][1]) == int(want[i]) and int(durs[i][0]) >= 3
	_expect(fl_ok, "horde poses: a seat struck by a fodder, a bruiser and a speedster flinches for the data's flinchTicks %s ticks (the layer's own %s) and its head is thrown back more than 5 units for at least 3 (%s)" % [str(want), str([durs[0][1], durs[1][1], durs[2][1]]), str([durs[0][0], durs[1][0], durs[2][0]])])
	# the worn read: the stance sags more with each stage, never a bar
	S = _hz_start(7)
	var sag: Array = []
	var wts: Array = []
	var P = S.fighters[0]
	for stage_hp in [1.0, 0.45, 0.2, 0.0]:
		P.hp = P.maxhp * stage_hp
		for k in range(60):
			main.frame(1.0 / 60.0)
		var mw: Dictionary = _hz_marks(S, 0)
		sag.append(snappedf(float(mw.hr.y) + float(mw.hl.y), 0.1) * 0.5)
		wts.append(snappedf(float(mw.af._hd_worn), 0.01))
	_expect(float(wts[0]) == 0.0 and float(wts[1]) > 0.1 and float(wts[2]) > float(wts[1]) and float(wts[3]) > float(wts[2]), "horde poses: the worn weight rises with each stage, %s (the hands' mean height %s)" % [str(wts), str(sag)])
	# the joint limits on screen, over a whole stretch of play, every body every tick
	S = _hz_start(7)
	var screen: int = 0
	var beats: int = 0
	for k in range(900):
		main.frame(1.0 / 60.0)
		for i in range(S.fighters.size()):
			var af: AnimFighter = RenderAnim.fighter(S, S.fighters[i])
			screen += AnimJoints.violations(af.q, af._rd.shape_key).size()
			beats += int(af.debug.get("horde_winds", 0)) if k == 899 else 0
	_expect(screen == 0 and beats > 0, "horde poses: %d joints past a limit on screen over 900 ticks of a horde match, %d wind-ups played (0 and more than 0 wanted)" % [screen, beats])
	# off: the switch (and a match with no horde) leaves the layer idle
	RenderAnim.horde_poses = false
	S = _hz_start(7)
	for k in range(400):
		main.frame(1.0 / 60.0)
	var idle_n: int = 0
	for i in range(S.fighters.size()):
		var d2: Dictionary = RenderAnim.fighter(S, S.fighters[i]).debug
		idle_n += int(d2.get("horde_winds", 0)) + int(d2.get("horde_swings", 0)) + int(d2.get("horde_downs", 0))
	RenderAnim.horde_poses = true
	_sm(4, {"p1": true, "p2": true})
	S = main.host.S
	for k in range(400):
		main.frame(1.0 / 60.0)
	for i in range(S.fighters.size()):
		var d3: Dictionary = RenderAnim.fighter(S, S.fighters[i]).debug
		idle_n += int(d3.get("horde_winds", 0)) + int(d3.get("horde_swings", 0)) + int(d3.get("horde_downs", 0))
	_expect(idle_n == 0 and not S.hordeOn, "horde poses: with --no-horde-poses in a horde match, and in a match with no horde, no horde picture plays (%d played)" % idle_n)
	RenderAnim.horde_poses = was_on
	RenderAnim.debug_checks = was_checks
	print("horde poses: fodder fists %.1f above the head %.1f apart; bruiser arm %.1f back, %.1f through; speedster crouch %.1f, lunge %.1f; flinch ticks %s of %s; worn weights %s" % [top, apart, -back, through, sink, lunge_x, str([durs[0][1], durs[1][1], durs[2][1]]), str(want), str(wts)])


## A blow in reach can still end short where the arm cannot turn that far (docs/animation/contact-makeup.md): the Anti-hero's cross onto a head a little above, 30 units off. The body makes the difference up
## (`RenderAnim.contact_makeup`). Staged, so it does not depend on which blows a seed's match happens to throw.
func _test_contact_makeup() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	var checks_was: bool = RenderAnim.debug_checks
	var made_was: bool = RenderAnim.contact_makeup
	var dist_was: float = _tier_dist
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	RenderAnim.debug_checks = true
	var gaps := {}
	for on in [false, true]:
		RenderAnim.contact_makeup = on
		_tier_dist = 30.0
		_tier_dy = 12.0
		_tier_scene(S, "antihero", "speed", ["cross"], [30], {}, "light")
		var d: Dictionary = RenderAnim.fighter(S, S.fighters[0]).debug
		var worst: float = -1.0
		for i in range(0, d.gaps.size(), 2):
			if float(d.gaps[i + 1]) <= 0.0:   # the blows the solve counts as in reach
				worst = maxf(worst, float(d.gaps[i]))
		gaps[on] = worst
	_tier_dy = 0.0
	_tier_dist = dist_was
	RenderAnim.contact_makeup = made_was
	RenderAnim.debug_checks = checks_was
	RenderAnim.press_styles = styles_was
	RenderAnim.ground_feet = ground_was
	_expect(float(gaps[false]) > 3.0, "contact make-up: the staged cross ends %.2f short without it (over 3, or the case no longer tests it)" % float(gaps[false]))
	_expect(float(gaps[true]) >= 0.0 and float(gaps[true]) <= 3.0, "contact make-up: the staged cross ends %.2f short with it (3 allowed)" % float(gaps[true]))
	print("contact make-up: the staged cross ends %.2f short without it, %.2f with it" % [gaps[false], gaps[true]])


func _test_pulled() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var press_was: bool = RenderAnim.press_styles
	var ground_was: bool = RenderAnim.ground_feet
	var dist_was: float = _tier_dist
	RenderAnim.press_styles = true
	RenderAnim.ground_feet = false
	_tier_damage = true
	var offs := {}
	var dad := DirAccess.open("res://data/anim/waves")
	for fn in dad.get_files():
		if String(fn).ends_with(".manifest.json"):
			var mm = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/waves/" + String(fn)))
			for st in mm.get("strikes", []):
				offs[String(st.id)] = float(st.get("offset", 58.0))
	var totals := {}
	for own in [false, true]:
		var n30: int = 0
		var n20: int = 0
		var sets: int = 0
		var bad: Array = []
		for who in ["protagonist", "antihero"]:
			S.fighters[0].id = "PROTAGONIST" if who == "protagonist" else "RIVAL"
			var key: String = String(AnimData.ensure_fighter(String(S.fighters[0].id)))
			var names: Array = []
			for nm in AnimData.pair_lists[key].by_name:
				var id: String = String(AnimData.pair_lists[key].by_name[nm])
				if AnimData.keysets.has(id) and not String(nm).contains("."):
					names.append([String(nm), id])
			names.sort()
			for pr in names:
				var heavy: bool = String(AnimData.keysets[pr[1]].get("weight", "light")) == "heavy"
				var nm2: String = String(pr[0])
				var is_bolt: bool = nm2.begins_with("bolt_")
				var is_blast: bool = nm2.begins_with("blast_")
				_tier_dist = float(offs.get(String(pr[1]), 58.0)) if own else 60.0
				var extra: Dictionary = {"windup": 12} if is_blast else ({"windup": 28} if heavy else ({"windup": 2} if is_bolt else {}))
				var r: Dictionary = _tier_scene(S, who, "super" if (heavy and not is_blast) else "speed", [nm2], [44] if heavy else [30], extra, "heavy" if heavy else "light")
				sets += 1
				n30 += int(r.get("fix_n30", 0))
				n20 += int(r.get("fix_n20", 0))
				if int(r.get("fix_n30", 0)) > 0 and bad.size() < 6:
					bad.append(String(pr[1]))
		totals["own" if own else "60"] = [sets, n30, n20]
		_expect(n30 == 0 and n20 <= 2, "pulled: %d key sets %s: %d frames of the last pass pulling over 30 degrees (0 allowed; 35 and 39 before) and %d over 20 (2 or fewer): %s" % [sets, "at their own range" if own else "at 60 units", n30, n20, str(bad)])
	_tier_dist = dist_was
	RenderAnim.press_styles = press_was
	RenderAnim.ground_feet = ground_was
	print("pulled: %s" % str(totals))


## The styles' distinctness (homework 4b). A cell is one scene (a button's tap, mash or hold, one fighter, every style of a button throwing the SAME piece). Its features over the blows' window:
## the mean and the spread of nine joints about the pelvis (pose), how far and how low the pelvis goes (travel), and the hand-speed peaks a second, the hand's speed and the pelvis's bob (rhythm).
## The distance of two cells is pose (RMS of the means / 4 units + RMS of the spreads / 2) + travel (range / 6, mean height / 3, lowest / 4, averaged) + rhythm (peak rate / 2 Hz, speed / 2,
## bob / 1, averaged). The threshold is 2.5: Orb called the fighters "different people" and the same cell thrown by the two fighters is 2.1 apart (the median), and the two NEAREST different
## buttons are 3.7 apart; a style pair must read at least a third farther apart than the fighters do and two thirds as far as the nearest two buttons (2.5, set on a hovering body).
## On a standing body (this test stages one: `_standing`) the same cell is 1.9 apart between the fighters and the buttons 3.7 apart, and the pose half of every distance is smaller (the stance already leans and sinks, so a run's lean
## and dip add less to the pelvis-relative means), so the threshold is the fighters' own distance, 1.9: a pair of styles of a button reads at least as far apart as two people do (docs/animation/standing-beats.md).
func _cell_features(rows: Array, tag: String) -> Dictionary:
	var ct: Array = CELL_CONTACTS[tag]
	var k0: int = int(ct[0]) - 12
	var k1: int = int(ct[ct.size() - 1]) + 14
	var poses: Array = []
	var pxs: Array = []
	var pys: Array = []
	var hs: Array = []
	var prev_h: Array = []
	for r in rows:
		if int(r.k) < k0 or int(r.k) > k1:
			continue
		var pel: Vector3 = r.pel
		var v: Array = []
		for jn in [r.head, r.r.el, r.l.el, r.r.wr, r.l.wr, r.r.kn, r.l.kn, r.r.ft, r.l.ft]:
			var d: Vector3 = jn - pel
			v.append(d.x)
			v.append(d.y)
			v.append(d.z)
		poses.append(v)
		pxs.append(pel.x)
		pys.append(pel.y)
		var hsum: float = 0.0
		if not prev_h.is_empty():
			hsum = (r.r.wr - prev_h[0]).length() + (r.l.wr - prev_h[1]).length()
		prev_h = [r.r.wr, r.l.wr]
		hs.append(hsum)
	var n: int = poses.size()
	var m: int = (poses[0] as Array).size()
	var mean := []
	var sd := []
	for j in range(m):
		var s: float = 0.0
		for p in poses:
			s += float(p[j])
		s /= float(n)
		var vv: float = 0.0
		for p in poses:
			vv += (float(p[j]) - s) * (float(p[j]) - s)
		mean.append(s)
		sd.append(sqrt(vv / float(n)))
	var xmin: float = 1.0e9
	var xmax: float = -1.0e9
	var ym: float = 0.0
	var ymin: float = 1.0e9
	for i in range(n):
		xmin = minf(xmin, float(pxs[i]))
		xmax = maxf(xmax, float(pxs[i]))
		ym += float(pys[i])
		ymin = minf(ymin, float(pys[i]))
	ym /= float(n)
	var ysd: float = 0.0
	for i in range(n):
		ysd += (float(pys[i]) - ym) * (float(pys[i]) - ym)
	ysd = sqrt(ysd / float(n))
	var hmax: float = 0.0
	var hrms: float = 0.0
	for h in hs:
		hmax = maxf(hmax, float(h))
		hrms += float(h) * float(h)
	hrms = sqrt(hrms / float(n))
	var peaks: int = 0
	for i in range(1, n - 1):
		if float(hs[i]) > 0.5 * hmax and float(hs[i]) >= float(hs[i - 1]) and float(hs[i]) > float(hs[i + 1]):
			peaks += 1
	return {"mean": mean, "sd": sd, "xr": xmax - xmin, "ym": ym, "ymin": ymin, "ysd": ysd, "rate": float(peaks) / (float(n) / 60.0), "hrms": hrms}


func _cell_distance(a: Dictionary, b: Dictionary) -> float:
	var dm: float = 0.0
	var ds: float = 0.0
	var m: int = (a.mean as Array).size()
	for j in range(m):
		dm += (float(a.mean[j]) - float(b.mean[j])) * (float(a.mean[j]) - float(b.mean[j]))
		ds += (float(a.sd[j]) - float(b.sd[j])) * (float(a.sd[j]) - float(b.sd[j]))
	var d_pose: float = sqrt(dm / float(m)) / 4.0 + sqrt(ds / float(m)) / 2.0
	var d_travel: float = (absf(float(a.xr) - float(b.xr)) / 6.0 + absf(float(a.ym) - float(b.ym)) / 3.0 + absf(float(a.ymin) - float(b.ymin)) / 4.0) / 3.0
	var d_rhythm: float = (absf(float(a.rate) - float(b.rate)) / 2.0 + absf(float(a.hrms) - float(b.hrms)) / 2.0 + absf(float(a.ysd) - float(b.ysd)) / 1.0) / 3.0
	return d_pose + d_travel + d_rhythm


func _test_styles() -> void:
	_standing = true
	AnimData.load_every_wave()
	RenderAnim.hit_variants = false   # the styles are the attackers' own: the defender answers with the plain flinch here
	_run_cells(true)
	var feat := {}
	var groups := {}
	for r in _bn_rows:
		var key: String = "%s:%s" % [r.tag, r.who]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(r)
	for key in groups:
		feat[key] = _cell_features(groups[key], String(key).get_slice(":", 0))
	var inner: Array = []
	var worst: String = ""
	var worst_d: float = 1.0e9
	for who in ["protagonist", "antihero"]:
		for b in ["x", "y", "b"]:
			var names: Array = [b + "tap", b + "mash", b + "hold"]
			for i in range(3):
				for j in range(i + 1, 3):
					var d: float = _cell_distance(feat["%s:%s" % [names[i], who]], feat["%s:%s" % [names[j], who]])
					inner.append(d)
					if d < worst_d:
						worst_d = d
						worst = "%s %s~%s" % [who, names[i], names[j]]
	var fighters: Array = []
	for c in CELLS:
		fighters.append(_cell_distance(feat["%s:protagonist" % c], feat["%s:antihero" % c]))
	fighters.sort()
	var cross_min: float = 1.0e9
	for who in ["protagonist", "antihero"]:
		for i in range(CELLS.size()):
			for j in range(i + 1, CELLS.size()):
				if String(CELLS[i]).substr(0, 1) != String(CELLS[j]).substr(0, 1):
					cross_min = minf(cross_min, _cell_distance(feat["%s:%s" % [CELLS[i], who]], feat["%s:%s" % [CELLS[j], who]]))
	RenderAnim.hit_variants = true
	_expect(worst_d >= 1.9, "styles: the nearest two styles of a button are %.2f apart (%s); the threshold is 1.9 (the fighters are %.2f apart at the median, the nearest two buttons %.2f)" % [worst_d, worst, float(fighters[fighters.size() / 2]), cross_min])
	print("styles: 18 style pairs, nearest %.2f (%s); the fighters %.2f apart at the median; the nearest two buttons %.2f" % [worst_d, worst, float(fighters[fighters.size() / 2]), cross_min])
	_standing = false


func _test_march() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	var one: Dictionary = _tier_scene(S, "protagonist", "super", ["su_edge_step"], [64], {"windup": 28, "hand": "r"}, "heavy")
	var two: Dictionary = _tier_scene(S, "protagonist", "super", ["su_edge_step", "su_edge_step"], [64, 150], {"windup": 28, "hand": "r"}, "heavy")
	_expect(float(one.get("march", 0.0)) == 0.0 and float(two.get("march", 0.0)) >= 0.5, "march: a lone heavy does not march (%.2f), a second within 140 ticks does (%.2f)" % [float(one.get("march", 0.0)), float(two.get("march", 0.0))])
	_expect(int(two.nan) == 0 and int(two.screen) == 0 and int(two.frames) == 2 and float(two.err) < 0.25, "march: two heavies: %d NaN, %d on screen, %d of 2 contacts, error %.3f" % [int(two.nan), int(two.screen), int(two.frames), float(two.err)])
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	print("march: a second heavy within 140 ticks marches %.2f, a lone one %.2f" % [float(two.get("march", 0.0)), float(one.get("march", 0.0))])


func _test_tell_sinks() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	var seen: Array = []
	for pc in [["protagonist", "su_edge_step", true], ["protagonist", "su_blade_jaw", true], ["protagonist", "su_edge_unwind", true], ["antihero", "su_ram", true], ["antihero", "su_plate", true],
			["antihero", "su_hook", true], ["antihero", "su_knee", true], ["antihero", "su_heel", false], ["protagonist", "su_drive", false]]:
		var r: Dictionary = _tier_scene(S, String(pc[0]), "super", [String(pc[1])], [64], {"windup": 28, "hand": "r"}, "heavy")
		var base_y: float = -1.0
		var low_y: float = 1.0e9
		for tr in r.get("trace", []):
			if int(tr.dt) == -32:
				base_y = float(tr.pv_y)
			elif int(tr.dt) >= -28 and int(tr.dt) <= -4:
				low_y = minf(low_y, float(tr.pv_y))
		var drop: float = base_y - low_y
		seen.append("%s %.1f" % [pc[1], drop])
		if bool(pc[2]):
			_expect(drop >= 5.0, "tell sinks: %s %s sinks %.1f units over its wind-up (5 or more)" % [pc[0], pc[1], drop])
		else:
			_expect(drop <= 2.5, "tell sinks: %s %s, a fall, sinks %.1f units (it rises: 2.5 or less)" % [pc[0], pc[1], drop])
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	print("tell sinks: %s" % ", ".join(seen))


## The super-heavy tier's drives (docs/combat/pending/movegen/three-strengths.md section 3, Legal D1 to D5), read off the three key poses of every piece: where the body is at the tell and where it ends, so a flurry's next
## blow starts where the last stopped. step_through: a full pace behind the blow; turn: half a turn, never more, wound away and unwound through; unwind: one limb crossed over his centre in the tell, out the other side at the
## blow; heave: sunk deep, then stood tall, the feet keeping their place; fall: risen at the tell with the limb at shoulder height or lower, sunk lower at the blow; full_turn: one turn, wound away, a quarter past.
func _test_tier_drives() -> void:
	AnimData.load_every_wave()
	var judged: int = 0
	var bad: Array = []
	for kid in AnimData.keysets:
		var ks: Dictionary = AnimData.keysets[kid]
		if not (String(kid).begins_with("ru.su_") or String(kid).begins_with("pu.su_")):
			continue
		var drive: String = String(ks.get("drive", ""))
		var ch: Dictionary = AnimData.raw.get(String(kid) + ".chamber", {})
		var ct: Dictionary = AnimData.raw.get(String(kid) + ".contact", {})
		var fo: Dictionary = AnimData.raw.get(String(kid) + ".follow", {})
		if drive == "" or ch.is_empty() or ct.is_empty() or fo.is_empty():
			bad.append("%s has no drive or a missing key pose" % kid)
			continue
		judged += 1
		var limb: String = String(ks.get("limb", "hand_r"))
		var lk: String = limb.replace("elbow", "hand").replace("knee", "foot").replace("shoulder", "hand")
		var twc: float = float(ch.get("hip_twist", 0.0)) + float(ch.get("spine", {}).get("twist", 0.0))
		var twk: float = float(ct.get("hip_twist", 0.0)) + float(ct.get("spine", {}).get("twist", 0.0))
		var twf: float = float(fo.get("hip_twist", 0.0)) + float(fo.get("spine", {}).get("twist", 0.0))
		var hc: float = float(ch.get("hips", [0, 0, 0])[1])
		var hk: float = float(ct.get("hips", [0, 0, 0])[1])
		var hf: float = float(fo.get("hips", [0, 0, 0])[1])
		match drive:
			"step_through":
				if float(fo.hips[0]) - float(ch.hips[0]) < 25.0:
					bad.append("%s: a stepping heavy carries the body %.0f (a full pace is 25 or more)" % [kid, float(fo.hips[0]) - float(ch.hips[0])])
			"turn":
				if not (twc <= -50.0 and twk >= 40.0 and absf(twk - twc) <= 190.0 and absf(twk) < 100.0):
					bad.append("%s: a turning heavy winds %.0f and unwinds %.0f (half a turn, never more)" % [kid, twc, twk])
			"unwind":
				var zc: float = float(ch.get(lk, [0, 0, 0])[2])
				var zk: float = float(ct.get(lk, [0, 0, 0])[2])
				if not (zc < -2.0 and zk > 2.0):
					bad.append("%s: an unwinding heavy's limb is at z %.0f in the tell and %.0f at the blow (it crosses his centre, then goes out)" % [kid, zc, zk])
				var other: String = "hand_l" if lk.begins_with("hand") else "hand_r"
				if lk.begins_with("hand") and float(ch.get("hand_l", [0, 0, -8])[2]) > 2.0:
					bad.append("%s: both arms cross his centre in the tell" % kid)
			"heave":
				if not (hc <= -16.0 and hf >= hc + 16.0):
					bad.append("%s: a heaving heavy sinks to %.0f and stands to %.0f (sunk deep, then 16 or more taller)" % [kid, hc, hf])
				for fk in ["foot_r", "foot_l"]:
					if fk != limb and absf(float(ch[fk][0]) - float(ct[fk][0])) > 4.0 and float(ch[fk][1]) <= 3.0:
						bad.append("%s: %s moves %.0f between the tell and the blow (a heave keeps its feet in place)" % [kid, fk, float(ch[fk][0]) - float(ct[fk][0])])
			"fall":
				var ly: float = float(ch.get(lk, [0, 0, 0])[1])
				if not (hc >= 2.0 and hk <= hc - 8.0 and ly <= 70.0):
					bad.append("%s: a falling heavy is at %.0f in the tell (limb %.0f high) and %.0f at the blow (risen, the limb at shoulder height, then sunk 8 or more)" % [kid, hc, ly, hk])
			"full_turn":
				if not (twc <= -60.0 and twk >= 50.0 and twf >= 20.0 and twf <= 60.0):
					bad.append("%s: a full turn winds %.0f, unwinds %.0f and ends %.0f (a quarter past the rival)" % [kid, twc, twk, twf])
			_:
				bad.append("%s: unknown drive %s" % [kid, drive])
		# the chamber is a tell in plain sight: the loaded limb at shoulder height or lower, never both hands together (the held lint also judges it)
		var hr = ch.get("hand_r")
		var hl = ch.get("hand_l")
		if hr != null and hl != null and Vector3(float(hr[0]) - float(hl[0]), float(hr[1]) - float(hl[1]), float(hr[2]) - float(hl[2])).length() < 10.0:
			bad.append("%s: both hands together in the tell" % kid)
	_expect(bad.is_empty(), "tier drives: %s" % "; ".join(bad))
	_expect(judged >= 16, "tier drives: only %d pieces of the tier were found (16 are the first set)" % judged)
	print("tier drives: %d pieces of the super-heavy tier read as their drive (a pace, half a turn, one limb crossing, sunk then tall, risen then sunk, one turn)" % judged)


## The reach table (docs/animation/cues-c2.md section 2; the closing rule of Encounter's C2t): for every strike key set of the launch pair, how many units beyond its own striking distance (the manifest row's
## `range.offset`: where the blow is drawn from) the rival may stand and the hand, foot, elbow or knee still ends within 1.5 units of the target at the contact, with the body's own lunge and step: `cover`. Bisected
## on the real solve (a wind-up of 2 ticks for a light bolt, 4 for a light, 12 for a medium or a blast, 28 for the super-heavy tier), the rival staged at offset + slack. Writes data/anim/reach.json (`--reach=path` on
## anim_check, or call it from a harness). A planted heave (its step is 22 at most) and a bolt (step 4) come out low; a stepping drive and the generic strikes high.
func _reach_scan(out_path: String) -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	_tier_damage = false
	var cover := {}
	var da := DirAccess.open("res://data/anim/waves")
	var files: Array = Array(da.get_files())
	files.sort()
	for fn in files:
		if not String(fn).ends_with(".manifest.json"):
			continue
		var wn: String = String(fn).trim_suffix(".manifest.json")
		var who: String = "protagonist" if (wn.begins_with("protag")) else ("antihero" if (wn.begins_with("wave") or wn.begins_with("rival") or wn.begins_with("guard")) else "")
		if who == "":
			continue
		var m = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/waves/" + String(fn)))
		for st in m.get("strikes", []):
			var sid: String = String(st.id)
			if String(st.get("name", "")).begins_with("tail") or not AnimData.keysets.has(sid):
				continue
			var key: String = String(AnimData.ensure_fighter("PROTAGONIST" if who == "protagonist" else "RIVAL"))
			AnimData.ensure_fighter("RIVAL" if who == "protagonist" else "PROTAGONIST")
			AnimData.pair_lists[key].by_name[sid] = sid
			var heavy: bool = String(st.weight) == "heavy"
			var tier: bool = sid.contains(".su_")
			var wu: int = 28 if tier else (12 if heavy else (2 if sid.contains(".bolt_") else 4))
			var style: String = "super" if tier else ("medium" if heavy else "speed")
			var base: float = float(st.get("offset", 58.0))
			var lo: int = 0
			var hi: int = 160
			while lo < hi:
				var mid: int = (lo + hi + 1) / 2
				_tier_dist = base + float(mid)
				var r: Dictionary = _tier_scene(S, who, style, [sid], [40], {"windup": wu, "hand": "r"}, "heavy" if heavy else "light")
				if float(r.get("gap", 99.0)) <= 1.5:
					lo = mid
				else:
					hi = mid - 1
			if lo == 0:
				_tier_dist = base
				var r0: Dictionary = _tier_scene(S, who, style, [sid], [40], {"windup": wu, "hand": "r"}, "heavy" if heavy else "light")
				if float(r0.get("gap", 0.0)) > 1.5:
					lo = -int(ceil(float(r0.get("gap", 0.0))))   # short even at its own striking distance: how far
			cover[sid] = lo
	_tier_dist = 60.0
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	var keys: Array = cover.keys()
	keys.sort()
	var lines: PackedStringArray = []
	for k2 in keys:
		lines.append("  %s: %d" % [JSON.stringify(k2), int(cover[k2])])
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string('{\n "schema": "anim.reach/1",\n "_about": "How many units beyond its own striking distance (the manifest row\'s range.offset) the rival may stand and a strike key set still lands: the hand, foot, elbow or knee ends within 1.5 units of the target at the contact, with the body\'s own lunge and step (render only; a negative number is how far it ends short even at its own striking distance). Measured on the real solve by render/anim/tools/anim_check.gd `_reach_scan` (a wind-up of 2 ticks for a bolt, 4 for a light, 12 for a medium or a blast, 28 for the super-heavy tier), at most 160. Encounter\'s closing rule keeps a blow\'s slack inside this number (docs/animation/cues-c2.md section 2).",\n "cover": {\n' + ",\n".join(lines) + '\n }\n}\n')
	f.close()
	print("reach scan: %d key sets, written to %s" % [cover.size(), out_path])


## A heave may take one sliding half step (Legal h08): when the closing slack is more than its pose bridges (the rival 30 units farther than its striking distance), the body steps in, up to about 22 units, and
## the rear foot stays on the ground the whole way, the other foot never leaves the ground (a foot blow's own foot excepted: it is loaded low behind and goes at the blow), there is no leap, and nothing rises before
## the blow: the stand is the heave's own. Played on all four heaves with a 30-unit slack and a 62-tick hold too.
func _test_heave_step() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	var bad: Array = []
	var seen: Array = []
	for pc in [["antihero", "su_elbow_heave", false], ["antihero", "su_fist_heave", false], ["protagonist", "su_palm_heave", false], ["protagonist", "su_ball_heave", true]]:
		for wu in [28, 62]:
			_tier_dist = 60.0 + 30.0
			var r: Dictionary = _tier_scene(S, pc[0], "super", [String(pc[1])], [96], {"windup": wu, "hand": "r"}, "heavy")
			_tier_dist = 60.0
			var fl: Array = r.get("feet", [])
			var ground: float = 1.0e9
			for e in fl:
				if int(e[0]) >= -14 and int(e[0]) <= -4:
					ground = minf(ground, minf(float(e[1]), float(e[2])))
			var worst_stand: float = 0.0
			var worst_strike: float = 0.0
			var rise: float = 0.0
			var hy0: float = -1.0e9
			for e in fl:
				if int(e[0]) == -14:
					hy0 = float(e[3])   # the tell is reached by the middle of a 28-tick wind-up: from there to the blow nothing may rise
				if int(e[0]) >= -14 and int(e[0]) <= -4:
					worst_stand = maxf(worst_stand, float(e[2]) - ground if bool(pc[2]) else maxf(float(e[1]), float(e[2])) - ground)
					worst_strike = maxf(worst_strike, float(e[1]) - ground)
					if hy0 > -1.0e8:
						rise = maxf(rise, float(e[3]) - hy0)
			if worst_stand > 4.0 or (bool(pc[2]) and worst_strike > 12.0) or rise > 1.5 or int(r.nan) > 0 or int(r.screen) > 0 or int(r.frames) != 1:
				bad.append("%s %s on %d ticks with a 30-unit slack: a standing foot is %.1f off the ground, the loaded foot %.1f, the pelvis rises %.1f before the blow (%d of 1 contacts)" % [pc[0], pc[1], wu, worst_stand, worst_strike, rise, int(r.frames)])
			elif wu == 28:
				seen.append("%s: feet down to %.1f, pelvis up %.1f, short by %.1f" % [pc[1], worst_stand, rise, float(r.get("gap", 0.0))])
	_expect(bad.is_empty(), "heave step: %s" % "; ".join(bad))
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	print("heave step (30-unit slack): %s" % " | ".join(seen))


## The body's tint and palette (the dynamic sky's light on the bodies, Art's colour-vision presets): the tint is one multiply colour per body, white by default (no change by a pixel); the lane colour's parts carry a
## 0 alpha in the mesh and every other vertex 1, which the body shader reads as its tint mask; a hit flash is drawn untinted; a new palette swaps the cached mesh and keeps the bones.
func _test_body_tint() -> void:
	var pal := {"body": Color("#3d8fdc"), "legs": Color("#1b1f2a"), "arms": Color("#e6b995"), "skin": Color("#efc7a2"), "gear": Color("#cdd6e4"), "accent": Color("#4fb9a8"), "hair": Color("#22c7a0")}
	var b := AnimBody.new()
	b.build(pal, true)
	var arr: Array = b.mi.mesh.surface_get_arrays(0)
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var lane: int = 0
	var other: int = 0
	var bad: int = 0
	var acc: Color = pal["accent"]
	for c in cols:
		if c.a < 0.01:
			lane += 1
			if absf(c.r - acc.r) > 0.02 or absf(c.g - acc.g) > 0.02 or absf(c.b - acc.b) > 0.02:
				bad += 1
		elif c.a > 0.99:
			other += 1
		else:
			bad += 1
	_expect(lane > 0 and other > lane and bad == 0, "body tint: the mask is wrong (%d lane vertices, %d others, %d wrong)" % [lane, other, bad])
	var mat: ShaderMaterial = b.mi.material_override
	b.set_tint(Color(0.5, 0.55, 0.7))
	_expect((mat.get_shader_parameter("tint") as Color).is_equal_approx(Color(0.5, 0.55, 0.7)), "body tint: set_tint did not set the uniform")
	b.set_look(1.0, false)
	_expect((mat.get_shader_parameter("tint") as Color).is_equal_approx(Color.WHITE), "body tint: a hit flash is tinted")
	b.set_look(0.0, false)
	_expect((mat.get_shader_parameter("tint") as Color).is_equal_approx(Color(0.5, 0.55, 0.7)), "body tint: the tint did not come back after the flash")
	b.set_tint(Color.WHITE)
	var pal2: Dictionary = pal.duplicate()
	pal2["accent"] = Color("#e69f00")
	var mesh1: Mesh = b.mi.mesh
	b.set_palette(pal2)
	_expect(b.mi.mesh != mesh1 and b.mi.skin != null, "body tint: set_palette did not swap the mesh")
	b.free()
	print("body tint: %d lane-colour vertices left out of the tint, %d tinted; the flash is untinted; a palette swap keeps the skin" % [lane, other])


## The nine cells in the live three-strength brawl (docs/animation/nine-cells.md; Game Design's brawl-second-pass section 15): a scripted pad on slot 0 against the medium AI, each cell pressed its own way, read off
## the body's own debug. A held X plays the burst row (blows 2 to 8) with its set pose in the gap; Y plays the medium row and B the super row, each with the sim's own wind-up drawn whole (the cue `windup`); a B
## held past its landing is drawn in its chamber and loads (never thrown at its 28th tick, never idle through the charge), and its release is the sim's next beat; a heavy winding barely moves for a light.
var _cells_held := {}
func _cells_btn(host, name: String, down: bool) -> void:
	var k := "0:" + name
	if down == _cells_held.has(k):
		return
	if down:
		_cells_held[k] = true
	else:
		_cells_held.erase(k)
	host.hub.pad_button(0, name, down)


func _cells_run(btn: String, pat: Callable, ticks: int, seed: int) -> Dictionary:
	_cells_held.clear()
	RenderAnim._fighters.clear()
	_sm(seed, {"p1": false, "p2": true}, {})
	var host = main.host
	host.release_all()
	host.hub.pad_button(0, "back", true)
	host.hub.pad_button(0, "back", false)
	host.take_players()
	var S: SimState = host.S
	var res := {"hold": 0, "held_coil": 0.0, "set": 0.0, "styles": {}, "phases": {}, "blows": 0, "cue_windups": 0, "ttc_first": [], "dig": 0.0, "lean": 0.0, "march": 0.0, "drop": 0.0, "_idle_y": -1.0, "shine": 0.0}
	var t0: int = -1
	var stick: float = 0.0
	var last_blow: int = -1
	for tick in range(ticks + 900):
		var f0 = S.fighters[0]
		var f1 = S.fighters[1]
		var dx: float = SimWrap.sdx(f0.x, f1.x)
		var brawl: bool = S.dirS.ex != null and String(S.dirS.ex.tpl) == "brawl"
		if brawl and t0 < 0:
			t0 = tick
		var want: float = signf(dx) if (absf(dx) > 110.0 and t0 < 0) else 0.0
		if want != stick:
			stick = want
			host.hub.pad_stick(0, want, 0.0)
		var rel: int = tick - t0 if t0 >= 0 else -1
		_cells_btn(host, btn, rel >= 0 and rel < ticks and bool(pat.call(rel)))
		host.acc = SimConst.DT * 0.9999
		main.frame(SimConst.DT)
		var a0: AnimFighter = RenderAnim.fighter(S, S.fighters[0])
		if rel >= 0 and not a0.press.is_empty():
			var st: String = String(a0.press.style)
			res.styles[st] = true
			var ph: String = String(a0.press.phase)
			res.phases[ph] = int(res.phases.get(ph, 0)) + 1
			if ph == "hold":
				res.hold += 1
			if int(a0.press.blow) != last_blow:
				last_blow = int(a0.press.blow)
				res.blows += 1
		res.held_coil = maxf(float(res.held_coil), a0.hold_coil)
		res.dig = maxf(float(res.dig), a0.dig_w)
		res.lean = maxf(float(res.lean), a0.press_lean)
		res.shine = maxf(float(res.shine), a0.hand_shine)
		var py: float = a0.socket("pelvis").y
		if float(res._idle_y) < 0.0 and rel >= 0:
			res._idle_y = py
		if rel >= 0 and not a0.press.is_empty():
			res.drop = maxf(float(res.drop), float(res._idle_y) - py)
		res.march = maxf(float(res.march), a0.march_w)
		res.set = maxf(float(res.set), a0.burst_set)
		if t0 >= 0 and rel > ticks + 60:
			break
	var d: Dictionary = RenderAnim.fighter(S, S.fighters[0]).debug
	res.cue_windups = int(d.get("cue_windups", 0))
	host.release_all()
	return res


func _test_cells() -> void:
	AnimData.load_every_wave()
	load("res://sim/director/ai.gd").set("level", "medium")
	var seen: Array = []
	# the shipped default is today's picture: the sim stamps a style on every brawl beat, and until Encounter's hook drops it the strength map is not reached (a mashed Y plays the heavy row, no medium)
	var forced_was: bool = RenderAnim.strength_styles
	RenderAnim.strength_styles = false
	var yd: Dictionary = _cells_run("north", func(t): return (t % 12) < 3, 200, 21)
	# with the recipes' hook in (the brawl asks by cell and names no style) the cells' looks are the picture with the switch off: a mashed Y plays the medium row, wound in plain sight, and the hook has been seen
	_expect(yd.styles.has("medium") and not yd.styles.has("heavy") and RenderAnim.hook_seen and yd.cue_windups > 0, "cells: by default (the hook landed) a mashed Y plays the medium row with the sim's wind-ups drawn whole (%s, hook seen %s, %d wind-ups drawn whole)" % [str(yd.styles.keys()), str(RenderAnim.hook_seen), yd.cue_windups])
	RenderAnim.strength_styles = true
	var xh: Dictionary = _cells_run("west", func(t): return true, 140, 21)
	_expect(xh.styles.has("burst") and float(xh.set) > 0.5, "cells: a held X plays the burst row and its set pose (styles %s, set %.2f)" % [str(xh.styles.keys()), float(xh.set)])
	var xm: Dictionary = _cells_run("west", func(t): return (t % 7) < 3, 200, 21)
	var xt: Dictionary = _cells_run("west", func(t): return (t % 70) < 2, 220, 21)
	_expect(float(xt.shine) >= 0.5, "cells: a tapped X's hand shines while its hit is held (%.2f)" % float(xt.shine))
	_expect(float(xm.lean) >= 0.08 and float(xt.lean) == 0.0, "cells: a mashed X leans in (%.2f rad) and a tapped X does not (%.2f)" % [float(xm.lean), float(xt.lean)])
	_expect(float(xh.dig) >= 0.5 and float(xm.dig) == 0.0, "cells: a held X digs in (%.2f) and a mashed X does not (%.2f)" % [float(xh.dig), float(xm.dig)])
	_expect(xm.styles.has("speed") and not xm.styles.has("burst") and xm.blows >= 12, "cells: a mashed X plays the speed row (%s, %d blows)" % [str(xm.styles.keys()), xm.blows])
	var ym: Dictionary = _cells_run("north", func(t): return (t % 12) < 3, 200, 21)
	_expect(float(ym.lean) >= 0.1, "cells: a mashed Y leans in (%.2f rad)" % float(ym.lean))
	_expect(ym.styles.has("medium") and not ym.styles.has("heavy") and ym.cue_windups > 0, "cells: a mashed Y plays the medium row with the sim's wind-up (%s, %d wind-ups drawn whole)" % [str(ym.styles.keys()), ym.cue_windups])
	var bt: Dictionary = _cells_run("east", func(t): return (t % 130) < 4, 150, 33)
	_expect(float(bt.drop) >= 4.0, "cells: a tapped B sinks %.1f units over its tell in the live brawl (4 or more)" % float(bt.drop))
	var bh: Dictionary = _cells_run("east", func(t): return t >= 70 and t < 125, 200, 33)
	_expect(bh.styles.has("super") and bh.hold >= 10 and float(bh.held_coil) >= 0.9, "cells: a held B is drawn in its chamber and loads (%d hold ticks, coil %.2f)" % [bh.hold, float(bh.held_coil)])
	RenderAnim.strength_styles = forced_was
	seen.append("held X: burst %.2f set; mashed Y %d blows on the medium row; held B %d hold ticks, coil %.2f" % [float(xh.set), ym.blows, bh.hold, float(bh.held_coil)])
	print("cells: %s" % "; ".join(seen))


## The strength map's precedence (Combat's and Encounter's window): a beat that names a style row keeps it (today's picture); a beat that carries a strength and names none gets the strength's row, flurry or not,
## and that is how Animation sees that the hook has landed; the switch `strength_styles` forces the map over a beat's explicit style.
func _test_strength_map() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f = S.fighters[0]
	var af: AnimFighter = RenderAnim.fighter(S, f)
	var press_was: bool = RenderAnim.press_styles
	var forced_was: bool = RenderAnim.strength_styles
	var seen_was: bool = RenderAnim.hook_seen
	RenderAnim.press_styles = true
	RenderAnim.strength_styles = false
	RenderAnim.hook_seen = false
	var n: int = 9000
	var cases := [
		["explicit heavy on a medium", {"brawl": true, "strength": "medium", "style": "heavy", "flurry": false}, "heavy", false],
		["explicit speed on a light", {"brawl": true, "strength": "light", "style": "speed", "flurry": false}, "speed", false],
		["no style, a medium", {"brawl": true, "strength": "medium", "flurry": false}, "medium", true],
		["no style, a heavy", {"brawl": true, "strength": "heavy", "flurry": false}, "super", true],
		["no style, a light in a flurry", {"brawl": true, "strength": "light", "flurry": true}, "speed", true],
		["no style, a burst blow", {"brawl": true, "strength": "light", "burst": 4, "flurry": true}, "burst", true],
	]
	for c in cases:
		n += 1
		RenderAnim.hook_seen = false
		var ex := {"n": n}
		var sk: Array = [0.0, 1, c[1], "heavy" if String(c[1].get("strength", "")) == "heavy" else "light"]
		af._pr_cache.clear()
		var got: String = af._press_style(S, f, ex, sk)
		_expect(got == String(c[2]), "strength map %s: plays %s, wanted %s" % [c[0], got, c[2]])
		_expect(RenderAnim.hook_seen == bool(c[3]), "strength map %s: hook seen %s, wanted %s" % [c[0], str(RenderAnim.hook_seen), str(c[3])])
	RenderAnim.strength_styles = true
	RenderAnim.hook_seen = false
	af._pr_cache.clear()
	var forced: String = af._press_style(S, f, {"n": n + 1}, [0.0, 1, {"brawl": true, "strength": "medium", "style": "heavy", "flurry": false}, "light"])
	_expect(forced == "medium", "strength map forced: an explicit heavy on a medium plays %s, wanted medium" % forced)
	# the plain light's pin (the perfect follow-up's window opens as it lets go): on by default for one brawl light that is no flurry's or chain's (no change to a sim data file), on for a beat that says `plain`, off with the switch
	var pin_was: bool = RenderAnim.plain_pin
	var lt := {"brawl": true, "strength": "light", "flurry": false, "k": 1, "burst": 0}
	_expect(RenderAnim.plain_pin and int(af._press_prof({}, "speed", lt).get("ci_pin", 0)) == 6, "plain pin: on by default, a plain light pins 6 ticks")
	_expect(int(af._press_prof({}, "speed", {"plain": true}).get("ci_pin", 0)) == 6, "plain pin: a beat that says plain pins 6 ticks")
	RenderAnim.plain_pin = false
	_expect(not af._press_prof({}, "speed", lt).has("ci_pin"), "plain pin: with the switch off a plain light does not")
	RenderAnim.plain_pin = true
	var fl: Dictionary = lt.duplicate()
	fl["flurry"] = true
	_expect(not af._press_prof({}, "speed", fl).has("ci_pin"), "plain pin: a flurry's light does not")
	var k3: Dictionary = lt.duplicate()
	k3["k"] = 3
	_expect(not af._press_prof({}, "speed", k3).has("ci_pin"), "plain pin: a chain's later light does not")
	RenderAnim.plain_pin = pin_was
	RenderAnim.press_styles = press_was
	RenderAnim.strength_styles = forced_was
	RenderAnim.hook_seen = seen_was
	S.dirS.ex = null
	print("strength map: %d cases" % (cases.size() + 1))


## Fighters in depth (docs/animation/fighters-in-depth.md): all of it inert with depth off (no yaw, no line, no stride, the step layer draws nothing), and with depth on the body turns toward the rival's depth
## (positive toward the camera), the step layer lifts the feet only when his depth changes, the contact reach is three-axis.
func _test_depth() -> void:
	AnimData.load_every_wave()
	_sm(5, {"p1": false, "p2": false}, {})
	for i in range(30):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var af0: AnimFighter = RenderAnim.fighter(S, f0)
	_expect(not S.depthOn and not af0.depth_on and af0.depth_yaw == 0.0 and af0.depth_line == 0.0 and af0._stride == 0.0, "depth off: no yaw, no line, no stride (yaw %.3f)" % af0.depth_yaw)
	af0.depth_vz = 2.0   # a forced read: with depth off the layer must still draw nothing
	var h0: Vector3 = af0.hips
	af0._depth_step_layer(S, f0)
	_expect(af0.hips == h0, "depth off: the step layer draws nothing")
	af0.depth_vz = 0.0
	_sm(5, {"p1": false, "p2": false}, {"depth": true})
	for i in range(30):
		main.frame(1.0 / 60.0)
	S = main.host.S
	_expect(S.depthOn, "depth on: the probe match has depth physical")
	var a = S.fighters[0]
	var b = S.fighters[1]
	for i in range(40):
		a.z = 0.0
		a.zT = 0.0
		b.z = 40.0
		b.zT = 40.0
		b.x = a.x + 150.0   # close enough for the line to turn them (it fades out from 300 to 700 units)
		main.frame(1.0 / 60.0)
	var aa: AnimFighter = RenderAnim.fighter(S, a)
	var ab: AnimFighter = RenderAnim.fighter(S, b)
	_expect(aa.depth_on and aa.depth_line > 0.0 and aa.depth_yaw > 0.0, "depth on: he turns toward the camera when the rival is nearer it (line %.1f deg, yaw %.3f)" % [aa.depth_line, aa.depth_yaw])
	_expect(ab.depth_yaw < 0.0 and absf(aa.depth_yaw + ab.depth_yaw) < 0.02, "depth on: the rival turns the other way, the same amount (%.3f, %.3f)" % [aa.depth_yaw, ab.depth_yaw])
	_expect(absf(aa.depth_yaw) <= 0.6 + 1.0e-6, "depth on: the turn is capped (%.3f)" % aa.depth_yaw)
	# a step in depth lifts the feet: his depth changes by 2 a tick for 20 ticks, then stands
	a.state = "free"
	var feet_lift: float = 0.0
	for i in range(20):
		a.z += 2.0
		a.zT = a.z
		b.x = a.x + 150.0
		main.frame(1.0 / 60.0)
	_expect(absf(aa.depth_vz) >= 1.0 and aa._stride > 0.5, "depth on: his speed in depth is read from his depth (vz %.2f, stride %.2f)" % [aa.depth_vz, aa._stride])
	var q_a: Array = aa.q.duplicate()
	var hips_a: Vector3 = aa.hips
	aa.depth_vz = 0.0
	aa._depth_step_layer(S, a)
	_expect(aa.hips == hips_a and aa.q == q_a, "depth on: standing still, the step layer draws nothing")
	aa.depth_vz = 2.0
	aa._depth_step_layer(S, a)
	_expect(aa.hips != hips_a or aa.q != q_a, "depth on: a step in depth is drawn over the base pose")
	# the reach is three-axis: the rival's depth lengthens the distance the contact IK must cover
	var dx: float = absf(SimWrap.sdx(a.x, b.x))
	print("depth: line %.1f deg, yaw %.3f / %.3f, gap %.0f units" % [aa.depth_line, aa.depth_yaw, ab.depth_yaw, dx])


## The burst's set (Game Design brawl-second-pass section 3; data/anim/press_styles.json burst.set; docs/animation/energy-reach.md section 5): one light at once, then about 10 ticks of a set pose before the stream
## at 18, 22, 26, 31, 37, 45 and 56 ticks from the press. Played on the new ticks the set shows between the first light and the stream's first blow and nowhere else; the stream's own gaps (4 to 11) show none.
func _test_burst_set() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	var seen: Array = []
	for who in ["protagonist", "antihero"]:
		var r: Dictionary = _tier_scene(S, who, "burst", ["cross", "palm_heel", "spear_hand", "cross", "palm_heel", "spear_hand", "cross", "palm_heel"], [30, 46, 50, 54, 59, 65, 73, 84], {}, "light")
		var n: int = int(r.get("set_ticks", 0))
		_expect(n >= 7 and n <= 13 and int(r.get("set_first", 0)) >= 32 and int(r.get("set_last", 9999)) <= 44, "burst set %s: the set pose shows %d ticks (%d to %d): it belongs between the first light (30) and the stream (46), about 10 ticks" % [who, n, int(r.get("set_first", 0)), int(r.get("set_last", 0))])
		_expect(int(r.nan) == 0 and int(r.screen) == 0 and int(r.frames) == 8, "burst set %s: %d NaN, %d joint violations on screen, %d of 8 contacts" % [who, int(r.nan), int(r.screen), int(r.frames)])
		# honest to h05 although short of 12 ticks: the hands a shoulder width apart (16 or more), never above the shoulder (76), never together
		_expect(float(r.get("set_apart", 0.0)) >= 16.0 and float(r.get("set_top", 999.0)) <= 76.0, "burst set %s: the hands come within %.1f of each other, or up to %.0f high (16 apart, 76 at most)" % [who, float(r.get("set_apart", 0.0)), float(r.get("set_top", 999.0))])
		var r2: Dictionary = _tier_scene(S, who, "burst", ["cross", "palm_heel", "spear_hand", "cross"], [30, 34, 38, 43], {}, "light")
		_expect(int(r2.get("set_ticks", 0)) == 0, "burst set %s: the stream's own gaps (4 and 5 ticks) show the set pose %d ticks" % [who, int(r2.get("set_ticks", 0))])
		seen.append("%s: %d ticks (%d to %d), hands %.0f apart and no higher than %.0f" % [who, n, int(r.get("set_first", 0)), int(r.get("set_last", 0)), float(r.get("set_apart", 0.0)), float(r.get("set_top", 0.0))])
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	print("burst set: %s" % " | ".join(seen))


## The cues of the next chain (Encounter's brawl-plan.md section 10.3; the sim side does not exist yet, so the cues are made here): launcher_open shows the plain stagger on the target for the ticks it lasts and closes
## cleanly; miss shows a whiff for its word; windup, energy_reach, energy_land and double_hit are kept for VFX and move nothing; a flurry blow's strength picks its style and the old text is not needed.
func _test_c2_cues() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.id = "PROTAGONIST"
	f1.id = "RIVAL"
	RenderAnim._fighters.clear()
	AnimData.ensure_fighter("PROTAGONIST")
	AnimData.ensure_fighter("RIVAL")
	f0.x = 500.0
	f1.x = 560.0
	for f in [f0, f1]:
		f.y = _stage_y(S, f.x)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
	S.dirS.ex = null
	var ground_was: bool = RenderAnim.ground_feet
	var step3_was: bool = RenderAnim.step3_cues
	RenderAnim.ground_feet = false
	RenderAnim.step3_cues = true
	var seen: Array = []
	var head0: float = 0.0
	for k in range(60):
		S.tick = 3000 + k
		S.T = 300.0 + float(k) / 60.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		if k == 20:
			head0 = RenderAnim.solve(S, f1).socket("head").y
			var ce := SimState.FxEvent.new()
			ce.type = "cue"
			ce.kind = "launcher_open"
			ce.actor = 0.0
			ce.target = 1.0
			ce.text = "stun"
			ce.n = float(S.tick + 30)
			ce.tick = S.tick
			RenderAnim.consume(S, [ce])
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		var a1: AnimFighter = RenderAnim.solve(S, f1)
		if k == 20 + 18:
			_expect(String(a1._seq.get("id", "")) == "lq.open" and String(a0.launcher.get("role", "")) == "actor" and String(a1.launcher.get("role", "")) == "target", "c2 cues: launcher_open did not show the stagger on the target (%s) or mark the launcher (%s)" % [str(a1._seq.get("id", "")), str(a0.launcher)])
			var drop: float = head0 - a1.socket("head").y
			_expect(drop >= 8.0, "c2 cues: the launcher's stagger leaves the head only %.1f lower than before (it is doubled over, dazed)" % drop)
			seen.append("the stagger doubles him over by %.0f" % drop)
		if k == 20 + 34:
			_expect(String(a1._seq.get("id", "")) == "", "c2 cues: the stagger still plays after its n")
		if k == 20 + 24:
			var cl := SimState.FxEvent.new()
			cl.type = "cue"
			cl.kind = "launcher_close"
			cl.actor = 0.0
			cl.text = "lapsed"
			cl.tick = S.tick
			RenderAnim.consume(S, [cl])
	_expect(a_is_empty(RenderAnim.solve(S, f1).launcher), "c2 cues: launcher_close did not clear the cue")
	# a miss for each word: he is carried forward and open
	for w in ["gave_ground", "reach", "dodge"]:
		RenderAnim._fighters.clear()
		AnimData.ensure_fighter("PROTAGONIST")
		for k in range(40):
			S.tick = 3100 + k
			S.T = 310.0 + float(k) / 60.0
			var te2 := SimState.FxEvent.new()
			te2.type = "tick"
			te2.dt = 1.0 / 60.0
			te2.frozen = false
			RenderAnim.consume(S, [te2])
			if k == 10:
				var me := SimState.FxEvent.new()
				me.type = "cue"
				me.kind = "miss"
				me.actor = 0.0
				me.text = w
				me.n = 20.0
				me.tick = S.tick
				RenderAnim.consume(S, [me])
			var m0: AnimFighter = RenderAnim.solve(S, f0)
			RenderAnim.solve(S, f1)
			if k == 10 + 12:
				_expect(String(m0._seq.get("id", "")) == "mi." + w and String(m0.miss_cue.get("text", "")) == w, "c2 cues: miss %s did not show its whiff (%s)" % [w, str(m0._seq.get("id", ""))])
				seen.append("miss %s plays mi.%s" % [w, w])
	# a flurry blow's strength picks its style (the text flurry is retired)
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	S = main.host.S
	for pr in [["light", "speed"], ["medium", "medium"], ["heavy", "super"]]:
		var r: Dictionary = _tier_scene(S, "protagonist", "", ["cross"], [40], {"flurry": true, "strength": pr[0], "hand": "r"}, "light")
		_expect(r.get("styles", {}).has(pr[1]), "c2 cues: a flurry blow of strength %s played %s, not %s" % [pr[0], str(r.get("styles", {}).keys()), pr[1]])
	seen.append("a flurry blow's strength light, medium, heavy plays speed, medium, super")
	RenderAnim.ground_feet = ground_was
	RenderAnim.step3_cues = step3_was
	S.dirS.ex = null
	print("c2 cues: %s" % "; ".join(seen))


func a_is_empty(d: Dictionary) -> bool:
	return d.is_empty()


## Energy in reach (slice C2t; docs/animation/energy-reach.md; Legal e06, e08, e09): the twelve point-blank pieces read as a blow and a shot at once, and a mashed run reads as varied on screen. A bolt lands below the
## collar (the hand 38 to 62 high), a line is level, a flick rises and a sweep falls in the side view (the three paths differ at the contact itself, by the forearm's angle), and in Combat's sample run of twelve
## (the order, the arm and the mirror of each bolt) the two heads keep a hand's width (18 or more) between them.
func _test_energy_reach() -> void:
	_standing = true
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	_tier_damage = true
	var seen: Array = []
	var runs := {
		"protagonist": [["bolt_flat", "bolt_thrust", "bolt_sweep", "bolt_flick", "bolt_thrust", "bolt_sweep", "bolt_flick", "bolt_thrust", "bolt_flat", "bolt_flick", "bolt_sweep", "bolt_thrust"], ["r", "r", "r", "l", "r", "r", "r", "r", "l", "r", "r", "r"]],
		"antihero": [["bolt_blade", "bolt_fist", "bolt_sweep", "bolt_flick", "bolt_fist", "bolt_blade", "bolt_sweep", "bolt_fist", "bolt_flick", "bolt_sweep", "bolt_fist", "bolt_blade"], ["r", "r", "r", "l", "r", "r", "l", "r", "r", "r", "r", "r"]],
	}
	var lines := {"protagonist": ["bolt_thrust", "bolt_flat", "bolt_flick", "bolt_sweep"], "antihero": ["bolt_blade", "bolt_fist", "bolt_flick", "bolt_sweep"]}
	for who in ["protagonist", "antihero"]:
		var fa: Dictionary = {}
		for nm in lines[who]:
			var r: Dictionary = _tier_scene(S, who, "speed", [String(nm)], [40], {"windup": 2, "hand": "r"}, "light")
			_expect(int(r.nan) == 0 and int(r.screen) == 0 and int(r.frames) == 1 and float(r.err) < 0.25, "energy reach %s %s: %d NaN, %d on screen, %d of 1 contacts, error %.3f" % [who, nm, int(r.nan), int(r.screen), int(r.frames), float(r.err)])
			for tr in r.get("trace", []):
				if int(tr.dt) == 0:
					fa[nm] = float(tr.fa)
					_expect(float(tr.abs_hand_r) >= 38.0 and float(tr.abs_hand_r) <= 62.0, "energy reach %s %s: the hand lands %.0f high (the chest or the gut: 38 to 62, below the collar)" % [who, nm, float(tr.abs_hand_r)])
		var line_a: float = maxf(float(fa.get(lines[who][0], 0.0)), float(fa.get(lines[who][1], 0.0)))
		var flick_a: float = float(fa.get("bolt_flick", 0.0))
		var sweep_a: float = float(fa.get("bolt_sweep", 0.0))
		_expect(flick_a > line_a + 12.0 and sweep_a < minf(float(fa.get(lines[who][0], 0.0)), float(fa.get(lines[who][1], 0.0))) - 6.0, "energy reach %s: the contacts do not differ by path: forearm angle %.0f flick, %.0f sweep, %.0f and %.0f the lines (a flick rises, a sweep falls)" % [who, flick_a, sweep_a, float(fa.get(lines[who][0], 0.0)), float(fa.get(lines[who][1], 0.0))])
		var run: Array = runs[who]
		var cs: Array = []
		for i in range(12):
			cs.append(30 + 6 * i)
		var rr: Dictionary = _tier_scene(S, who, "speed", run[0], cs, {"windup": 2, "_hands": run[1]}, "light")
		_expect(int(rr.nan) == 0 and int(rr.screen) == 0, "energy reach %s run: %d NaN, %d joint violations on screen" % [who, int(rr.nan), int(rr.screen)])
		_expect(float(rr.get("hmin", 0.0)) >= 18.0, "energy reach %s run: the heads come within %.1f of each other (a hand's width, 18 or more, Legal e09)" % [who, float(rr.get("hmin", 0.0))])
		seen.append("%s: flick %.0f, sweep %.0f, lines %.0f and %.0f degrees; the run's heads no nearer than %.0f" % [who, flick_a, sweep_a, float(fa.get(lines[who][0], 0.0)), float(fa.get(lines[who][1], 0.0)), float(rr.get("hmin", 0.0))])
	_tier_damage = false
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	print("energy reach: %s" % " | ".join(seen))
	_standing = false


## The free arm (Legal e09: a mashed run must not pump one arm): every bolt and blast of both fighters and every hand piece of the tier, thrown with the left hand, through the real solve: the same contact reached
## (error under 0.25, one contact, nothing on screen, no NaN) and the bolts' hand at the chest or the gut (38 to 62 high, below the collar) with the left hand as with the right. Mirroring is the renderer's
## (`side` from the beat's `hand`): this proves each piece plays whole on the other arm.
## What the solve's last pass has to pull back (Combat's finding on `ru.su_knee`, `pk.bolt_flat` and `pk.bolt_thrust`: over 30 degrees on some live frames): each of the three, and the other pieces of their kind, on
## the real solve at their own striking distance and at the slack the closing rule may leave them (data/anim/reach.json), the frames whose correction goes over 30 degrees counted. The flagged knee and the heel,
## the four new pieces and the three bolts that showed it may have none up to 20 units of slack; the rest are measured and printed.
func _test_fix30() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	_tier_damage = true
	var lines: Array = []
	var offs := {}
	var cover: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/reach.json")).get("cover", {})
	var dad := DirAccess.open("res://data/anim/waves")
	for fn in dad.get_files():
		if String(fn).ends_with(".manifest.json"):
			var mm = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/waves/" + String(fn)))
			for st in mm.get("strikes", []):
				offs[String(st.id)] = float(st.get("offset", 58.0))
	# [who, name, style, wind-up, weight, must be clean]: the pieces that were flagged and the four new ones must be; the rest are measured and printed (a one-frame pull on a joint that the last pass corrects is
	# the solve's net doing its work: the library has them, and they pass the joint scan)
	for pc in [["antihero", "su_knee", "super", 28, "heavy", true], ["antihero", "su_edge_legs", "super", 28, "heavy", true], ["antihero", "su_plate_arm", "super", 28, "heavy", true],
			["protagonist", "su_knee_legs", "super", 28, "heavy", true], ["protagonist", "su_elbow_jaw", "super", 28, "heavy", true],
			["antihero", "su_heel", "super", 28, "heavy", true],
			["protagonist", "bolt_flat", "speed", 2, "light", true], ["protagonist", "bolt_thrust", "speed", 2, "light", true], ["antihero", "bolt_fist", "speed", 2, "light", true],
			["antihero", "su_ram", "super", 28, "heavy", false]]:
		var row: Array = []
		var pre0: String = ("ru." if pc[0] == "antihero" else "pu.") if String(pc[1]).begins_with("su_") else ("rk." if pc[0] == "antihero" else "pk.")
		var cov: float = float(cover.get(pre0 + String(pc[1]), 10.0))
		for over in [0.0, minf(cov, 10.0), minf(cov, 20.0)]:
			_tier_dist = float(offs.get(pre0 + String(pc[1]), 58.0)) + over
			var bx := {"windup": int(pc[3]), "hand": "r"}
			if String(pc[1]).begins_with("bolt_"):
				bx["strength"] = "bolt"   # a bolt's return is 3 ticks longer (data beat.bolt_recover_add): the arm is let go as it comes home
			var r: Dictionary = _tier_scene(S, String(pc[0]), String(pc[2]), [String(pc[1])], [40], bx, String(pc[4]))
			row.append("+%d: %.0f deg, %d frames over 30" % [int(over), rad_to_deg(float(r.get("fix_max", 0.0))), int(r.get("fix_n30", 0))])
			if bool(pc[5]):
				_expect(int(r.get("fix_n30", 0)) == 0, "fix30 %s %s +%d: %d frames of the last pass pulling over 30 degrees (worst %.0f)" % [pc[0], pc[1], int(over), int(r.get("fix_n30", 0)), rad_to_deg(float(r.get("fix_max", 0.0)))])
		lines.append("%s %s [%s]" % [pc[0], pc[1], " | ".join(row)])
	_tier_dist = 60.0
	_tier_damage = false
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	print("fix30: %s" % "; ".join(lines))


func _test_free_arm() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var kp: String = AnimData.ensure_fighter("PROTAGONIST")
	var kr: String = AnimData.ensure_fighter("RIVAL")
	_expect(AnimData.resolve_strike(kp, "strike.bolt_flick") == "pk.bolt_flick" and AnimData.resolve_strike(kp, "strike.bolt_sweep") == "pk.bolt_sweep", "free arm: the Protagonist's bolts keep strike.bolt_flick and strike.bolt_sweep")
	_expect(AnimData.resolve_strike(kr, "strike.bolt_flick_gut") == "rk.bolt_flick" and AnimData.resolve_strike(kr, "strike.bolt_sweep_chest") == "rk.bolt_sweep" and AnimData.resolve_strike(kr, "strike.bolt_flick") == "rk.bolt_flick", "free arm: the rival's bolts answer to strike.bolt_flick_gut and strike.bolt_sweep_chest (and still to the old name)")
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	_tier_damage = true
	var plan := {
		"protagonist": [["bolt_thrust", 2, "speed", "light", true], ["bolt_flat", 2, "speed", "light", true], ["bolt_flick", 2, "speed", "light", true], ["bolt_sweep", 2, "speed", "light", true],
			["blast_chest", 12, "medium", "heavy", false], ["blast_gut", 12, "medium", "heavy", false],
			["su_drive", 28, "super", "heavy", false], ["su_turn", 28, "super", "heavy", false], ["su_blade_jaw", 28, "super", "heavy", false], ["su_palm_heave", 28, "super", "heavy", false],
			["su_hammer_arm", 28, "super", "heavy", false], ["su_elbow_jaw", 28, "super", "heavy", false], ["su_knee_legs", 28, "super", "heavy", false]],
		"antihero": [["bolt_blade", 2, "speed", "light", true], ["bolt_fist", 2, "speed", "light", true], ["bolt_flick", 2, "speed", "light", true], ["bolt_sweep", 2, "speed", "light", true],
			["blast_chest", 12, "medium", "heavy", false], ["blast_gut", 12, "medium", "heavy", false],
			["su_ram", 28, "super", "heavy", false], ["su_plate", 28, "super", "heavy", false], ["su_hook", 28, "super", "heavy", false], ["su_fist_heave", 28, "super", "heavy", false],
			["su_hammer", 28, "super", "heavy", false], ["su_plate_arm", 28, "super", "heavy", false], ["su_edge_legs", 28, "super", "heavy", false]],
	}
	var n: int = 0
	for who in plan:
		for pc in plan[who]:
			var r: Dictionary = _tier_scene(S, who, String(pc[2]), [String(pc[0])], [40], {"windup": int(pc[1]), "hand": "l"}, String(pc[3]))
			n += 1
			_expect(int(r.nan) == 0 and int(r.screen) == 0 and int(r.frames) == 1 and float(r.err) < 0.25, "free arm %s %s: %d NaN, %d on screen, %d of 1 contacts, error %.3f" % [who, pc[0], int(r.nan), int(r.screen), int(r.frames), float(r.err)])
			if bool(pc[4]):
				for tr in r.get("trace", []):
					if int(tr.dt) == 0:
						_expect(float(tr.abs_hand_l) >= 38.0 and float(tr.abs_hand_l) <= 62.0, "free arm %s %s: the left hand lands %.0f high (38 to 62, below the collar)" % [who, pc[0], float(tr.abs_hand_l)])
	_tier_damage = false
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	print("free arm: %d pieces thrown left-handed" % n)


## Combat's eight rules for a medium on Y's 12-tick wind-up (data/anim/medium_wind.json, docs/animation/super-heavy.md): the data covers the mediums, the held-only ones are named, and the rules do what they say:
## w7 (an arc) and w8 (a rise) reach less of their chamber 6 ticks before the contact, w6 (a line) travels about half as far, w4 (a dropping kick) lifts its leg less; nothing else changes with the flag off.
func _test_medium_wind() -> void:
	_standing = true
	AnimData.load_every_wave()
	var mw: Dictionary = AnimData.medium_wind
	_expect(mw.get("sets", {}).size() >= 20 and mw.get("held_only", []).size() >= 8 and mw.get("rules", {}).has("w7"), "medium wind: data/anim/medium_wind.json did not load or is thin (%d sets)" % mw.get("sets", {}).size())
	for sid in mw.get("sets", {}):
		_expect(AnimData.keysets.has(String(sid)), "medium wind: %s is not a key set" % sid)
	for sid in mw.get("held_only", []):
		_expect(AnimData.keysets.has(String(sid)) and not mw.sets.has(String(sid)), "medium wind: %s is held-only but is not a key set, or also has a rule" % sid)
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var ground_was: bool = RenderAnim.ground_feet
	var styles_was: bool = RenderAnim.press_styles
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	var seen: Array = []
	for pc in [["roundhouse", "w7", "tw"], ["uppercut", "w8", "pv_y"], ["driving_knee", "w6", "px"], ["stomp", "w4", "foot_r"]]:
		var ys: Array = []
		for on in [true, false]:
			RenderAnim.medium_wind = on
			var r: Dictionary = _tier_scene(S, "antihero", "medium", [String(pc[0])], [40], {"hand": "r"}, "heavy")
			var rowt: Dictionary = {}
			for tr in r.get("trace", []):
				if int(tr.dt) == -4 or int(tr.dt) == 0 or int(tr.dt) == -28:
					rowt[int(tr.dt)] = tr
			if not rowt.has(-4) or not rowt.has(0):
				ys.append(0.0)
			elif String(pc[2]) == "px":
				ys.append(float(rowt[0].px) - float(rowt[-28].px) if rowt.has(-28) else float(rowt[0].px))
			elif String(pc[2]) == "tw":
				ys.append(float(rowt[-4].tw))   # the shoulders turned: a flatter wind-up turns less
			elif String(pc[2]) == "pv_y":
				ys.append(float(rowt[-4].pv_y))   # the pelvis's height: w8 is "no dip first", and on a standing body (whose guard hand is already at the chamber's height) the dip is the pelvis's, not the hand's
			else:
				ys.append(float(rowt[-4][String(pc[2])].y))
		RenderAnim.medium_wind = true
		seen.append("%s %s %.1f with, %.1f without" % [pc[0], pc[1], float(ys[0]), float(ys[1])])
		if String(pc[2]) == "pv_y":
			_expect(float(ys[0]) > float(ys[1]) + 0.5, "medium wind: %s (%s) has the pelvis at %.1f 4 ticks out with the rule against %.1f without (a flatter wind-up dips less)" % [pc[0], pc[1], float(ys[0]), float(ys[1])])
		elif String(pc[2]) == "px":
			_expect(float(ys[0]) < float(ys[1]) - 0.5, "medium wind: %s (%s) travels %.1f with the rule against %.1f without (a half step)" % [pc[0], pc[1], float(ys[0]), float(ys[1])])
		elif String(pc[1]) == "w4":
			_expect(float(ys[0]) <= float(ys[1]) + 0.01, "medium wind: %s (%s) lifts its foot to %.1f with the rule against %.1f without (never higher)" % [pc[0], pc[1], float(ys[0]), float(ys[1])])
		else:
			_expect(float(ys[0]) < float(ys[1]) - 0.5, "medium wind: %s (%s) reaches %.1f (height, or the shoulders' turn) 4 ticks out with the rule against %.1f without (a flatter wind-up)" % [pc[0], pc[1], float(ys[0]), float(ys[1])])
	RenderAnim.medium_wind = true
	RenderAnim.ground_feet = ground_was
	RenderAnim.press_styles = styles_was
	S.dirS.ex = null
	print("medium wind: %d mediums on a rule, %d held-only; %s" % [mw.sets.size(), mw.held_only.size(), "; ".join(seen)])
	_standing = false


func _test_press_styles() -> void:
	_expect(_press_default, "press styles: the flag must be ON by default (brawl B1 stamps every beat; --no-press-styles is the before)")
	_expect(not AnimData.press.is_empty() and AnimData.press.get("styles", {}).has("tech") and AnimData.press.styles.has("speed") and AnimData.press.styles.has("heavy"), "press styles: data/anim/press_styles.json did not load")
	var scenes := {
		"tech": ["light", [[42, "strike.jab", "tech", 26.0], [72, "strike.cross", "tech", 26.0]]],
		"speed": ["light", [[36, "strike.jab", "speed", 20.0], [44, "strike.cross", "speed", 20.0], [52, "strike.jab", "speed", 20.0]]],
		"heavy": ["heavy", [[60, "strike.haymaker", "heavy", 66.0]]],
	}
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var audit_was: bool = RenderAnim.joint_audit
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.joint_audit = true
	RenderAnim.ground_feet = false
	AnimData.ensure_fighter("PROTAGONIST")
	AnimData.ensure_fighter("RIVAL")
	for who in ["protagonist", "antihero"]:
		for sc in scenes:
			RenderAnim.press_styles = true
			var on: Dictionary = _press_scene(S, who, scenes[sc][0], scenes[sc][1])
			RenderAnim.press_styles = false
			var off: Dictionary = _press_scene(S, who, scenes[sc][0], scenes[sc][1])
			var tag: String = "press styles %s %s" % [who, sc]
			_expect(on.styles.has(sc) and on.styles.size() == 1, "%s: the beat's style was not played (%s)" % [tag, on.styles.keys()])
			_expect(off.styles.is_empty() and float(off.dx_max) == 0.0, "%s: with the flag off the style layer still ran" % tag)
			_expect(int(on.frames) == scenes[sc][1].size() and float(on.err) < 0.2, "%s: contact frames %d of %d, the style layer is %.3f rad from the contact key (limit 0.2)" % [tag, int(on.frames), scenes[sc][1].size(), float(on.err)])
			_expect(int(on.nan) == 0, "%s: NaN rotations" % tag)
			_expect(int(on.viol) <= int(off.viol), "%s: %d joint violations against %d for the plain blow" % [tag, int(on.viol), int(off.viol)])
			_expect(on.phases.has("contact") and on.phases.has("load") and int(on.ring) > 0 and int(on.path) > 0, "%s: the hand-off (press, press_pose, press_path) is empty (phases %s, ring %d, path %d)" % [tag, on.phases.keys(), int(on.ring), int(on.path)])
			if sc == "tech":
				_expect(on.phases.has("hold") and float(on.tip_drift) < 1.5, "%s: the held beat moved the fist %.2f units off the contact point" % [tag, float(on.tip_drift)])
			if sc == "speed":
				_expect(int(on.get("load_ticks", 99)) <= 2, "%s: the first blow from idle winds up %d ticks ahead (the ruling: 2, press-to-blow wins)" % [tag, int(on.get("load_ticks", 99))])
			if sc == "heavy":
				_expect(on.phases.has("smear") and float(on.dx_max) > 1.0, "%s: no smear frame or lunge (%s, dx %.2f)" % [tag, on.phases.keys(), float(on.dx_max)])
	RenderAnim.press_styles = _press_default
	RenderAnim.joint_audit = audit_was
	RenderAnim.ground_feet = ground_was
	# a real seeded match: the flag moves no gameplay hash, and the styles come from the press log when the beat names none
	var hs: Dictionary = {}
	var counts: Dictionary = {}
	for on_flag in [false, true]:
		RenderAnim.press_styles = on_flag
		RenderAnim._fighters.clear()
		_sm(7, {"p1": true, "p2": true})
		var S2: SimState = main.host.S
		for k in range(1500):
			main.frame(1.0 / 60.0)
			for i in range(2):
				RenderAnim.solve(S2, S2.fighters[i])
		hs[on_flag] = str(SimHash.stateHash(S2).gameplay)
		if on_flag:
			for i in range(2):
				var pn: Dictionary = RenderAnim.fighter(S2, S2.fighters[i]).debug.get("press_n", {})
				for kk in pn:
					counts[kk] = int(counts.get(kk, 0)) + int(pn[kk])
	RenderAnim.press_styles = _press_default
	_expect(hs[false] == hs[true], "press styles: the gameplay hash differs with the flag on")
	var total: int = 0
	for kk in counts:
		total += int(counts[kk])
	_expect(total > 5, "press styles: in a 1500-tick match no blow was given a style (%s)" % [counts])
	print("  press styles in a 1500-tick AI match: %s" % [counts])


## The hand state of a blow's tip (data/anim/tips.json, RenderAnim.hand_tips): the rival's posed heavy hands close to a fist at the contact tick, the Protagonist's stay open,
## a beat's own `tip` wins, a light blow of the rival stays a blade, the flag off leaves the key set's own hands, and the same blow lands the same way either way.
func _hand_scene(S: SimState, who: String, piece: String, tip: String, heavy: bool) -> Dictionary:
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.id = "PROTAGONIST" if who == "protagonist" else "RIVAL"
	f1.id = "RIVAL" if who == "protagonist" else "PROTAGONIST"
	RenderAnim._fighters.clear()
	f0.x = 500.0
	f1.x = 558.0
	for f in [f0, f1]:
		f.y = _stage_y(S, f.x)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
	var ex := DirExchange.newEx(f0, f1, "heavy" if heavy else "light")
	ex.n = 933
	ex.tag = "CHK"
	var args := {"a": "A", "dmg": 66.0 if heavy else 22.0, "piece": piece, "o": {"big": heavy}}
	if tip != "":
		args["tip"] = tip
	DirExchange.schedule(ex, 60.0 / 60.0, "strike", args)
	S.dirS.ex = ex
	var res := {"curl": 0.0, "kid": ""}
	for k in range(75):
		S.tick = 1000 + k
		S.T = 200.0 + float(k) / 60.0
		ex.t = float(k) / 60.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		var af0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		if k == 60:
			res["curl"] = af0.curl.y
			res["kid"] = af0._part
	return res


func _test_hand_tips() -> void:
	_expect(RenderAnim.hand_tips and not AnimData.tips.is_empty() and AnimData.tips.reaim.size() >= 80, "hand tips: data/anim/tips.json did not load (%d re-aim rows)" % AnimData.tips.get("reaim", {}).size())
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	AnimData.ensure_fighter("PROTAGONIST")
	AnimData.ensure_fighter("RIVAL")
	var untagged: Array = []
	var n_tagged: int = 0
	for kid in AnimData.keysets:
		var ksx: Dictionary = AnimData.keysets[kid]
		if String(ksx.get("_combat", "")) == "":
			continue
		n_tagged += 1
		if not ["fist", "blade", "palm", "heel", "plate", "ball", "instep", "edge", "sole", "point", "cap", "brow"].has(String(ksx.get("tip", ""))) or not ["line", "arc_in", "arc_out", "rise", "drop", "spin"].has(String(ksx.get("path", ""))):
			untagged.append(kid)
	_expect(n_tagged >= 60 and untagged.is_empty(), "hand tips: %d of %d strike key sets have no tip or path (%s)" % [untagged.size(), n_tagged, untagged.slice(0, 5)])
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.ground_feet = false
	var fist: float = float(AnimData.tips.curl.fist)
	var a: Dictionary = _hand_scene(S, "antihero", "strike.haymaker", "", true)
	_expect(absf(float(a.curl) - fist) < 0.05 and String(a.kid) == "w1.haymaker", "hand tips: the rival's haymaker (posed blade) has hand curl %.2f at contact, a fist is %.2f (%s)" % [float(a.curl), fist, a.kid])
	var l: Dictionary = _hand_scene(S, "antihero", "strike.jab", "", false)
	_expect(float(l.curl) < 0.05, "hand tips: the rival's light jab changed its blade hand (curl %.2f)" % float(l.curl))
	var p: Dictionary = _hand_scene(S, "protagonist", "strike.haymaker", "", true)
	_expect(float(p.curl) < 0.05, "hand tips: the Protagonist's haymaker closed its hand (curl %.2f)" % float(p.curl))
	var t: Dictionary = _hand_scene(S, "protagonist", "strike.jab", "fist", false)
	_expect(absf(float(t.curl) - fist) < 0.05, "hand tips: a beat's own tip (fist) was not shown (curl %.2f)" % float(t.curl))
	var t2: Dictionary = _hand_scene(S, "antihero", "strike.haymaker", "blade", true)
	_expect(float(t2.curl) < 0.05, "hand tips: a beat's own tip (blade) did not win over the rule (curl %.2f)" % float(t2.curl))
	RenderAnim.hand_tips = false
	var o: Dictionary = _hand_scene(S, "antihero", "strike.haymaker", "", true)
	RenderAnim.hand_tips = true
	_expect(float(o.curl) < 0.05, "hand tips: with the flag off the haymaker still closed (curl %.2f)" % float(o.curl))
	RenderAnim.ground_feet = ground_was
	print("  hand tips: the rival's heavy hand closes to a fist (%.2f), his light blade and the Protagonist's heavy stay open, a beat's own tip wins" % float(a.curl))


## The LT zip's body (docs/animation/zip.md, RenderAnim.press_styles): each reading on each launch fighter, the sim's part played by hand (the zipper moved along the zip, the strike beats
## with `zip: true`, the damage events). The phases come in order, the screen never sees a joint past its limit, every reading is drawn travelling for at least 4 ticks each way (Legal RL-076: no vanish and reappear, the tech zip included) and the heavy one has a smear frame, the
## hand-off (zip, zip_path, press_pose with a world position) is filled, and with the flag off nothing plays.
func _zip_scene(S: SimState, who: String, reading: String, off: bool, extra: Dictionary = {}) -> Dictionary:
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.id = "PROTAGONIST" if who == "protagonist" else "RIVAL"
	f1.id = "RIVAL" if who == "protagonist" else "PROTAGONIST"
	RenderAnim._fighters.clear()
	for f in [f0, f1]:
		f.vx = 0.0
		f.vy = 0.0
		f.y = _stage_y(S, f.x)
		f.state = "free"
	f1.x = 500.0
	var row: Dictionary = AnimData.zip.readings[reading]
	var pre: int = 20
	var t1: int = int(row.tell)
	var t2: int = t1 + int(row["in"])
	var t3: int = t2 + int(row.hits) * int(row.hd)
	var t4: int = t3 + int(row.out)
	var heavy: bool = reading == "heavy"
	var ex := DirExchange.newEx(f0, f1, "heavy" if heavy else "light")
	ex.n = 951
	ex.tag = "ZCK"
	var pcs: Array = ["strike.jab", "strike.cross", "strike.jab"]
	if heavy:
		pcs = ["strike.hook"]
	for i in range(int(row.hits)):
		DirExchange.schedule(ex, float(pre + t2 + i * int(row.hd)) / 60.0, "strike", {"a": "A", "dmg": 66.0 if heavy else 22.0, "piece": String(pcs[i % pcs.size()]), "style": reading, "zip": true, "o": {"big": heavy}})
	S.dirS.ex = ex
	var res := {"phases": [], "viol": 0, "in_travel": 0, "out_ticks": 0, "smear": 0, "path": 0, "ghost_pos": false, "frames": 0, "err": 0.0}
	for k in range(pre + t4 + 30):
		S.tick = 1000 + k
		S.T = 200.0 + float(k) / 60.0
		ex.t = float(k) / 60.0
		var tk: float = float(k - pre)
		var x: float = 375.0
		if tk >= float(t2) and tk < float(t3):
			x = 444.0
		elif tk >= float(t1) and tk < float(t2):
			x = lerpf(375.0, 444.0, clampf((tk - float(t1)) / maxf(float(t2 - t1), 1.0), 0.0, 1.0))
		elif tk >= float(t3) and tk < float(t4):
			x = lerpf(444.0, 375.0, clampf((tk - float(t3)) / maxf(float(t4 - t3), 1.0), 0.0, 1.0))
		f0.x = x
		if k == pre:
			var zspec := {"reading": reading, "btn": "x"}
			zspec.merge(extra, true)
			RenderAnim.zip_start(S, f0, zspec)
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		for i in range(int(row.hits)):
			if k == pre + t2 + i * int(row.hd):
				var de := SimState.FxEvent.new()
				de.type = "damage"
				de.victim = 1.0
				de.attacker = 0.0
				de.kind = "heavy" if heavy else "light"
				de.amount = 66.0 if heavy else 22.0
				de.region = "core"
				RenderAnim.consume(S, [de])
		var af0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		res.viol += AnimJoints.violations(af0.q, af0._rd.shape_key).size()
		if not af0.zip.is_empty():
			if res.phases.is_empty() or String(res.phases[res.phases.size() - 1]) != String(af0.zip.phase):
				res.phases.append(String(af0.zip.phase))
			res.in_travel += 1 if (String(af0.zip.phase) == "in" and bool(af0.zip.travelling)) else 0
			res.out_ticks += 1 if String(af0.zip.phase) == "out" else 0
			res.smear += 1 if bool(af0.zip.smear) else 0
			res.path = maxi(int(res.path), af0.zip_path.size())
			var e: Dictionary = af0.press_pose(2)
			if not e.is_empty() and e.has("pos"):
				res.ghost_pos = true
	var d: Dictionary = RenderAnim.fighter(S, f0).debug
	res.frames = int(d.get("contact_frames", 0))
	res.err = float(d.get("contact_err_max", 0.0))
	res["entries"] = int(d.get("entries", 0))
	return res


func _test_zip() -> void:
	_expect(not AnimData.zip.is_empty() and AnimData.zip.readings.has("speed") and AnimData.zip.readings.has("heavy"), "zip: data/anim/zip.json did not load")
	for rdn in ["speed", "tech", "heavy", "press", "hold"]:
		var rrow: Dictionary = AnimData.zip.readings.get(rdn, {})
		_expect(int(rrow.get("in", 0)) >= 4 and int(rrow.get("out", 0)) >= 4 and String(rrow.get("travel_pose", "")) != "", "zip: the %s reading's way in is %d ticks, its way out %d, its travel pose %s (floor: 4 ticks each way and a drawn travel pose)" % [rdn, int(rrow.get("in", 0)), int(rrow.get("out", 0)), rrow.get("travel_pose", "")])
	for id in ["zp.hold.tackle", "zp.hold.carried", "zp.hold.lift", "zp.hold.lifted", "zp.hold.throw"]:
		_expect(AnimData.pose_exists(id), "zip: the grab pose %s is not baked" % id)
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	AnimData.ensure_fighter("PROTAGONIST")
	AnimData.ensure_fighter("RIVAL")
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.ground_feet = false
	for who in ["protagonist", "antihero"]:
		for rd in ["speed", "tech", "heavy"]:
			RenderAnim.press_styles = true
			var on: Dictionary = _zip_scene(S, who, rd, false)
			RenderAnim.press_styles = false
			var off: Dictionary = _zip_scene(S, who, rd, true)
			var tag: String = "zip %s %s" % [who, rd]
			_expect(on.phases == ["tell", "in", "reach", "out", "settle"], "%s: the phases were %s" % [tag, on.phases])
			_expect(off.phases.is_empty(), "%s: with the flag off a zip still played (%s)" % [tag, off.phases])
			_expect(int(on.viol) == 0, "%s: %d joint violations reach the screen" % [tag, int(on.viol)])
			_expect(int(on.frames) >= 1 and float(on.err) < 0.2, "%s: contact frames %d, the style layer is %.3f rad from the contact key" % [tag, int(on.frames), float(on.err)])
			_expect(int(on.path) > 6 and bool(on.ghost_pos), "%s: the hand-off is empty (zip_path %d, previous poses with a position %s)" % [tag, int(on.path), on.ghost_pos])
			_expect(int(on.in_travel) >= 4 and int(on.out_ticks) >= 4, "%s: the body travels %d ticks in and %d out; Legal's floor (RL-076) is 4 each way, drawn on every tick" % [tag, int(on.in_travel), int(on.out_ticks)])
			_expect(int(on.smear) == 0 or rd == "heavy", "%s: a smear frame outside the heavy zip" % tag)
			if rd == "heavy":
				_expect(int(on.smear) >= 1, "%s: no smear frame on the way in" % tag)
	RenderAnim.press_styles = _press_default
	RenderAnim.ground_feet = ground_was
	print("  zip: speed, tech and heavy on both fighters play tell, in, reach, out; no joint past its limit on screen; every reading is drawn travelling at least 4 ticks each way, the heavy one smears")


## What the beat tells (Encounter's slice B0: style, grade, k, n, closing, charge, hand, ender; a chainStrike carries a and d): read in place of the press log, behind the press-styles flag.
## A perfect tech blow holds its beat longer than a good one, the beat's `hand` is the striking side, a held heavy squashes deeper than a tapped one, the closing blow of a string holds,
## and a chainStrike's own style is the one played.
func _bm(a: Dictionary, b: Dictionary) -> Dictionary:
	var o: Dictionary = a.duplicate()
	o.merge(b, true)
	return o


func _beat_scene(S: SimState, who: String, ops: Array) -> Dictionary:
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.id = "PROTAGONIST" if who == "protagonist" else "RIVAL"
	f1.id = "RIVAL" if who == "protagonist" else "PROTAGONIST"
	RenderAnim._fighters.clear()
	f0.x = 500.0
	f1.x = 560.0
	for f in [f0, f1]:
		f.y = _stage_y(S, f.x)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
	var ex := DirExchange.newEx(f0, f1, "light")
	ex.n = 961
	ex.tag = "BCK"
	var last: int = 0
	for o in ops:
		DirExchange.schedule(ex, float(o[0]) / 60.0, String(o[1]), o[2])
		last = maxi(last, int(o[0]))
	S.dirS.ex = ex
	var res := {"hold_ticks": 0, "sides": [], "squash": 0.0, "styles": {}, "ghosts": 0, "release_ticks": 0, "guard_dev": 0.0}
	var gpose: AnimPose = AnimData.pose(String(AnimData.press.get("guard", {}).get("pose", "stance.defensive")))
	var ua_l: int = AnimRig.index["upper_arm_l"]
	for k in range(last + 40):
		S.tick = 1000 + k
		S.T = 200.0 + float(k) / 60.0
		ex.t = float(k) / 60.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		var af0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		if not af0.press.is_empty():
			res.styles[String(af0.press.style)] = true
			res.hold_ticks += 1 if String(af0.press.phase) == "hold" else 0
			res.release_ticks += 1 if String(af0.press.phase) == "release" else 0
			if String(af0.press.phase) == "contact":
				res.guard_dev = maxf(float(res.guard_dev), af0.q[ua_l].angle_to(gpose.q[ua_l]))
			res.squash = maxf(float(res.squash), float(af0.press.squash))
			res.ghosts = maxi(int(res.ghosts), int(af0.press.ghosts))
			if String(af0.press.phase) == "contact":
				res.sides.append(bool(af0.press.side))
	return res


func _test_beat_fields() -> void:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	AnimData.ensure_fighter("PROTAGONIST")
	AnimData.ensure_fighter("RIVAL")
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	for who in ["protagonist", "antihero"]:
		var base := {"a": "A", "d": "D", "dmg": 26.0, "piece": "strike.cross", "o": {"big": false}}
		var perfect: Dictionary = _beat_scene(S, who, [[60, "strike", _bm(base, {"style": "tech", "grade": "perfect", "k": 1, "n": 1, "hand": "r", "closing": false, "charge": 0.0, "ender": false})]])
		var good: Dictionary = _beat_scene(S, who, [[60, "strike", _bm(base, {"style": "tech", "grade": "good", "k": 1, "n": 1, "hand": "l", "closing": false, "charge": 0.0, "ender": false})]])
		var tag: String = "beat fields %s" % who
		_expect(int(perfect.hold_ticks) > int(good.hold_ticks) and int(perfect.hold_ticks) >= 8, "%s: a perfect tech blow holds %d ticks and a good one %d (the data: 10 and 6)" % [tag, int(perfect.hold_ticks), int(good.hold_ticks)])
		_expect(int(perfect.ghosts) == 3 and int(good.ghosts) == 2, "%s: the grade's after-images are %d and %d (3 and 2)" % [tag, int(perfect.ghosts), int(good.ghosts)])
		_expect(perfect.sides == [false] and good.sides == [true], "%s: the beat's hand did not set the side (r %s, l %s)" % [tag, perfect.sides, good.sides])
		var held: Dictionary = _beat_scene(S, who, [[80, "strike", _bm(base, {"piece": "strike.haymaker", "dmg": 66.0, "style": "heavy", "grade": "none", "k": 1, "n": 1, "hand": "r", "closing": false, "charge": 1.0, "ender": false, "o": {"big": true}})]])
		var tapped: Dictionary = _beat_scene(S, who, [[80, "strike", _bm(base, {"piece": "strike.haymaker", "dmg": 66.0, "style": "heavy", "grade": "none", "k": 1, "n": 1, "hand": "r", "closing": false, "charge": 0.0, "ender": false, "o": {"big": true}})]])
		_expect(float(held.squash) > float(tapped.squash) + 0.1, "%s: a held heavy squashes %.2f and a tapped one %.2f" % [tag, float(held.squash), float(tapped.squash)])
		var plain: Dictionary = _beat_scene(S, who, [[60, "strike", _bm(base, {"style": "speed", "grade": "none", "k": 1, "n": 1, "hand": "r", "closing": false, "charge": 0.0, "ender": false})]])
		var closer: Dictionary = _beat_scene(S, who, [[60, "strike", _bm(base, {"style": "speed", "grade": "none", "k": 1, "n": 1, "hand": "r", "closing": true, "charge": 0.0, "ender": false})]])
		_expect(int(closer.hold_ticks) > int(plain.hold_ticks), "%s: the closing blow holds %d ticks against %d for a plain one" % [tag, int(closer.hold_ticks), int(plain.hold_ticks)])
		var chain: Dictionary = _beat_scene(S, who, [[50, "strike", _bm(base, {"style": "speed", "k": 1, "n": 2, "hand": "r"})], [70, "chainStrike", {"a": "A", "d": "D", "style": "tech", "grade": "perfect", "k": 2, "n": 2, "hand": "l", "closing": true, "charge": 0.0, "ender": false}]])
		_expect(chain.styles.has("tech") and chain.styles.has("speed"), "%s: a chainStrike's own style was not played (%s)" % [tag, chain.styles.keys()])
	RenderAnim.press_styles = _press_default
	RenderAnim.ground_feet = ground_was
	print("  beat fields: grade sets a tech blow's hold and after-images, hand the side, charge a heavy's squash, closing the hold, and a chainStrike plays its own style")


## "Tech" means the same thing everywhere (the EP's rule, docs/ep/vision.md questionnaire 18): the strike pose lands on the contact tick with no in-between, held the same beat, returning
## the same way, whether the blow comes from idle, at the end of a string or at the end of a zip's dash; the dash itself gets no snap. The same perfect tech cross, three ways, the
## pose of every bone compared on the contact tick and the twelve after it.
func _tech_poses(S: SimState, who: String, mode: String) -> Array:
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.id = "PROTAGONIST" if who == "protagonist" else "RIVAL"
	f1.id = "RIVAL" if who == "protagonist" else "PROTAGONIST"
	RenderAnim._fighters.clear()
	for f in [f0, f1]:
		f.y = _stage_y(S, f.x)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
	f1.x = 560.0
	var pre: int = 20
	var tc: int = pre + (40 if mode != "zip" else 10)   # contact tick
	var ex := DirExchange.newEx(f0, f1, "light")
	ex.n = 971
	ex.tag = "TCK"
	var tech := {"a": "A", "d": "D", "dmg": 26.0, "piece": "strike.cross", "style": "tech", "grade": "perfect", "k": 1, "n": 1, "hand": "r", "closing": false, "charge": 0.0, "ender": false, "o": {"big": false}}
	if mode == "zip":
		tech["zip"] = true
	if mode == "string":
		DirExchange.schedule(ex, float(tc - 14) / 60.0, "strike", {"a": "A", "d": "D", "dmg": 20.0, "piece": "strike.jab", "style": "speed", "grade": "none", "k": 1, "n": 2, "hand": "l", "closing": false, "charge": 0.0, "ender": false, "o": {"big": false}})
		tech["k"] = 2
		tech["n"] = 2
	DirExchange.schedule(ex, float(tc) / 60.0, "strike", tech)
	S.dirS.ex = ex
	var out: Array = []
	var row: Dictionary = AnimData.zip.readings.tech
	for k in range(tc + 14):
		S.tick = 1000 + k
		S.T = 200.0 + float(k) / 60.0
		ex.t = float(k) / 60.0
		var x: float = 500.0
		if mode == "zip":
			var t1: int = pre + int(row.tell)
			var t2: int = tc
			x = lerpf(375.0, 500.0, clampf(float(k - t1) / maxf(float(t2 - t1), 1.0), 0.0, 1.0)) if k >= t1 else 375.0
			if k == pre:
				RenderAnim.zip_start(S, f0, {"reading": "tech", "btn": "x", "tell": int(row.tell), "in": tc - pre - int(row.tell), "hits": 1, "hd": 16, "out": 4})
		f0.x = x
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		if k == tc:
			var de := SimState.FxEvent.new()
			de.type = "damage"
			de.victim = 1.0
			de.attacker = 0.0
			de.kind = "light"
			de.amount = 26.0
			de.region = "core"
			RenderAnim.consume(S, [de])
		var af0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		if k >= tc:
			out.append(af0.q.duplicate())
	return out


func _test_tech_consistency() -> void:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	AnimData.ensure_fighter("PROTAGONIST")
	AnimData.ensure_fighter("RIVAL")
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	var worst: float = 0.0
	var where: String = ""
	for who in ["protagonist", "antihero"]:
		var idle: Array = _tech_poses(S, who, "idle")
		for mode in ["string", "zip"]:
			var other: Array = _tech_poses(S, who, mode)
			_expect(idle.size() == other.size() and idle.size() >= 13, "tech consistency %s %s: %d and %d frames from the contact tick on" % [who, mode, idle.size(), other.size()])
			for i in range(mini(idle.size(), other.size())):
				var d: float = 0.0
				for b in range(AnimRig.N):
					d = maxf(d, (idle[i][b] as Quaternion).angle_to(other[i][b]))
				if d > worst:
					worst = d
					where = "%s %s, %d ticks after contact" % [who, mode, i]
	RenderAnim.press_styles = _press_default
	RenderAnim.ground_feet = ground_was
	_expect(worst < 0.15, "tech consistency: the tech blow's pose differs by %.3f rad between idle, a string and a zip (%s); the limit is 0.15 (the contact solve's small differences)" % [worst, where])
	print("  tech consistency: the same perfect tech cross from idle, in a string and at the end of a zip: worst difference %.3f rad (%s)" % [worst, where])


## The zip slice: an entry of his own played at the zip's speed over the way in, a far-side pass by name, the guard layer a check is thrown over, and the push style (no impact snap).
func _test_zip_slice() -> void:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	AnimData.ensure_fighter("PROTAGONIST")
	AnimData.ensure_fighter("RIVAL")
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.ground_feet = false
	RenderAnim.press_styles = true
	for who in ["protagonist", "antihero"]:
		var plain: Dictionary = _zip_scene(S, who, "speed", false)
		var spiral: Dictionary = _zip_scene(S, who, "speed", false, {"entry_in": "spiral"})
		var over: Dictionary = _zip_scene(S, who, "speed", false, {"pass": "over"})
		var round: Dictionary = _zip_scene(S, who, "speed", false, {"pass": "round"})
		var missing: Dictionary = _zip_scene(S, who, "speed", false, {"entry_in": "no_such_entry"})
		var tag: String = "zip slice %s" % who
		_expect(int(spiral.entries) > int(plain.entries) and int(over.entries) > int(plain.entries) and int(round.entries) > int(plain.entries), "%s: the entries did not play (spiral %d, over %d, round %d against %d)" % [tag, int(spiral.entries), int(over.entries), int(round.entries), int(plain.entries)])
		_expect(int(spiral.viol) == 0 and int(over.viol) == 0 and int(round.viol) == 0, "%s: a joint past its limit reaches the screen with an entry (spiral %d, over %d, round %d)" % [tag, int(spiral.viol), int(over.viol), int(round.viol)])
		_expect(missing.phases == ["tell", "in", "reach", "out", "settle"] and int(missing.entries) == int(plain.entries), "%s: a name he has no entry for should play the run pose (%s, %d entries)" % [tag, missing.phases, int(missing.entries)])
		var base := {"a": "A", "d": "D", "dmg": 12.0, "piece": "strike.cross", "o": {"big": false}}
		var chk: Dictionary = _beat_scene(S, who, [[60, "strike", _bm(base, {"style": "speed", "check": true, "hand": "r"})]])
		var nochk: Dictionary = _beat_scene(S, who, [[60, "strike", _bm(base, {"style": "speed", "hand": "r"})]])
		_expect(float(chk.guard_dev) < float(nochk.guard_dev) - 0.15, "%s: a check keeps the other arm in the guard (%.2f rad from it against %.2f without)" % [tag, float(chk.guard_dev), float(nochk.guard_dev)])
		var push: Dictionary = _beat_scene(S, who, [[60, "strike", _bm(base, {"piece": "strike.shoulder_check", "style": "push"})]])
		var tech: Dictionary = _beat_scene(S, who, [[60, "strike", _bm(base, {"style": "tech", "grade": "perfect"})]])
		_expect(push.styles.has("push") and int(push.release_ticks) >= 4 and int(tech.release_ticks) <= 1, "%s: a push should drive into its contact with no snap (%d ticks of drive against %d for a tech blow)" % [tag, int(push.release_ticks), int(tech.release_ticks)])
	RenderAnim.press_styles = _press_default
	RenderAnim.ground_feet = ground_was
	print("  zip slice: an entry plays at zip speed over the way in, a far-side pass over or round, a missing entry falls back, a check holds the guard arm, a push drives with no snap")


## The intro gestures (Narrative's ten intents, docs/animation/intro-gestures.md): the sim's `intro_gesture {actor, intent, at}` event, staged here, starts the fighter's own motion for the intent
## over his idle. Every intent plays on both launch fighters (the table is complete), a masked one leaves the legs where the idle has them, no joint past its limit reaches the screen, a gesture
## plays on the intro's tick clock (the match clock is frozen at 0 in the intro), a fighter with no entry for an intent plays nothing and no error, and the flag off plays nothing.
func _gesture_run(S: SimState, who: String, intent: String, state: String, ticks: int) -> Dictionary:
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.id = "PROTAGONIST" if who == "protagonist" else ("RIVAL" if who == "antihero" else "NOBODY")
	f1.id = "RIVAL" if who == "protagonist" else "PROTAGONIST"
	RenderAnim._fighters.clear()
	S.dirS.ex = null
	for f in [f0, f1]:
		f.y = _stage_y(S, f.x)
		f.vx = 0.0
		f.vy = 0.0
		f.state = state
	f0.x = 500.0
	f1.x = 560.0
	var res := {"played": false, "viol": 0, "legs": 0.0, "moved": 0.0}
	var thigh: int = AnimRig.index["thigh_r"]
	var idle_thigh: Quaternion = Quaternion.IDENTITY
	for pass_i in range(2):   # the first pass without the event, for the idle's legs; the second with it
		RenderAnim._fighters.clear()
		for k in range(ticks):
			S.tick = 1000 + k
			S.T = 0.0 if state == "intro" else 200.0 + float(k) / 60.0
			var te := SimState.FxEvent.new()
			te.type = "tick"
			te.dt = 1.0 / 60.0
			te.frozen = false
			RenderAnim.consume(S, [te])
			if pass_i == 1 and k == 10:
				var ge := SimState.FxEvent.new()
				ge.type = "intro_gesture"
				ge.actor = 0.0
				ge.kind = intent
				ge.text = "land_first"
				ge.tick = S.tick
				RenderAnim.consume(S, [ge])
			var a0: AnimFighter = RenderAnim.solve(S, f0)
			RenderAnim.solve(S, f1)
			if pass_i == 0 and k == 24:
				idle_thigh = a0.q[thigh]
			if pass_i == 1:
				res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
				if not a0._gest.is_empty():
					res.played = true
					res.moved = maxf(float(res.moved), a0.q[AnimRig.index["head"]].angle_to(AnimData.pose("stance.aggressive").q[AnimRig.index["head"]]))
				if k == 24:
					res.legs = a0.q[thigh].angle_to(idle_thigh)
	return res


## The other fight's bodies on a 2v2 stage (RenderAnim.fight_view; docs/animation/fight-view.md): a read-only view of S whose swapped fields are fight 1's own record, so the layers that read the exchange from S.dirS, the
## opponent from S.fighters and the clock from S.T draw fight 1's bodies from fight 1's own state. The pose through the view must equal the pose of the same body with the fight swapped into S (SimStage.enter, the sim's own
## swap), the view must write nothing (the state hash, S.stage.cur and S.fighters are as they were), and a match with no stage must give S back.
func _test_fight_view() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: String = ""
	_sm(7, {"p1": true, "p2": true}, {"planet": 7, "touch": 3, "planetGen": 3, "intro": false, "fights": 2})
	for i in range(240):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	if S.stage == null or S.stage.fights.size() < 2:
		bad.append("no stage: the match did not open two fights")
	else:
		var h0: String = str(SimHash.stateHash(S).gameplay)
		var fighters0: Array = S.fighters
		var cur0: int = int(S.stage.cur)
		var rec = S.stage.fights[1]
		var V: SimState = RenderAnim.fight_view(S, 1)
		if V == S or V.fighters != rec.fighters or V.dirS != rec.dirS or V.game != rec.game or V.T != rec.T or V.tick != S.tick or V.stage != null:
			bad.append("the view is not fight 1's record in its swapped fields")
		if RenderAnim.fight_view(S, 0) != S:
			bad.append("the view of the fight S holds is not S itself")
		# the truth: fight 1 swapped into S, solved there, swapped back
		var truth: Array = []
		RenderAnim._fighters.clear()
		SimStage.enter(S, 1)
		for f in S.fighters:
			var a: AnimFighter = RenderAnim.solve(S, f)
			var qs: Array = []
			for i in range(AnimRig.N):
				qs.append(a.q[i])
			truth.append({"q": qs, "hips": a.hips, "face": a.vface})
		var n_in: int = int(S.fighters.size())
		# how much two solves of the same swapped fight differ by themselves (the springs read the wall clock between solves): the view is held to that and a little more
		var jitter: float = 0.0
		RenderAnim._fighters.clear()
		for i in range(S.fighters.size()):
			var a1: AnimFighter = RenderAnim.solve(S, S.fighters[i])
			for j in range(AnimRig.N):
				jitter = maxf(jitter, (truth[i].q[j] as Quaternion).angle_to(a1.q[j]))
		SimStage.enter(S, 0)
		# the view of the same tick, fresh bodies
		RenderAnim._fighters.clear()
		RenderAnim._sid = 0
		V = RenderAnim.fight_view(S, 1)
		for i in range(V.fighters.size()):
			var a2: AnimFighter = RenderAnim.solve(V, V.fighters[i])
			var worst: float = 0.0
			for j in range(AnimRig.N):
				worst = maxf(worst, (truth[i].q[j] as Quaternion).angle_to(a2.q[j]))
			seen += "body %d: view %.5f rad, two swapped solves differ by %.5f; " % [i, worst, jitter]
			if worst > maxf(0.0001, jitter * 3.0 + 0.002) or (truth[i].hips as Vector3).distance_to(a2.hips) > 0.01 or absf(float(truth[i].face) - a2.vface) > 0.0001:
				bad.append("fight 1 body %d: the pose through the view differs from the swapped one (%.5f rad)" % [i, worst])
			if a2.gslot != 2 + i:
				bad.append("fight 1 body %d: his input slot is %d, not %d" % [i, a2.gslot, 2 + i])
		# a negative control: the same bodies solved against fight 0's state (what drawing them without the view would do) must NOT equal the swapped pose, or the check could not tell a view from none
		RenderAnim._fighters.clear()
		RenderAnim._sid = 0
		var wrong: float = 0.0
		for i in range(V.fighters.size()):
			var aw: AnimFighter = RenderAnim.solve(S, V.fighters[i])
			for j in range(AnimRig.N):
				wrong = maxf(wrong, (truth[i].q[j] as Quaternion).angle_to(aw.q[j]))
		seen += "without the view: %.5f rad" % wrong
		if wrong < 0.02:
			bad.append("the check cannot tell a view from none: the bodies solved against fight 0 differ only %.4f rad from the swapped pose" % wrong)
		RenderAnim.consume(V, [])
		if n_in != 2 or V.fighters.size() != 2:
			bad.append("fight 1 does not hold two bodies")
		if str(SimHash.stateHash(S).gameplay) != h0 or int(S.stage.cur) != cur0 or S.fighters != fighters0:
			bad.append("the view or the solve wrote the sim (hash, stage.cur or fighters changed)")
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S1: SimState = main.host.S
	if RenderAnim.fight_view(S1, 1) != S1:
		bad.append("a match with no stage did not give S back")
	_expect(bad.is_empty(), "fight view: fight 1's bodies are drawn from fight 1's own record, equal to the swapped solve, writing nothing: %s" % str(bad))
	print("fight view: %d problems; %s" % [bad.size(), seen])


## A flight strike's loop (docs/animation/flight-strikes.md): an arc over is a rush bowed up, an arc under bowed down, with the blow thrown at the top or the bottom. The body tilts along the path (up on the rise, level at the
## apex, down on the fall: the zip's tilt, `zip.json` loop for a bow of 20 or more) and eases toward level round the blow's contact. Staged on the real solve with the sim's own rush path (SimFighter.rushAt).
var _loop_y: Array = [400.0, 340.0, 320.0]   # the attacker's start, the defender's and the path's end, above the floor

func _loop_probe(who: String, arc: float, piece: String, ticks: int, contact: int, flight: bool = true) -> Dictionary:
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	RenderAnim._fighters.clear()
	f0.id = who
	f1.id = "PROTAGONIST" if who == "RIVAL" else "RIVAL"
	var gy: float = WorldWater.floorAt(S, 1000.0, 0.0)
	f0.x = 1000.0
	f1.x = 1000.0 + 150.0
	f0.y = gy + float(_loop_y[0])   # in the air: an arc under must have room below it (the sim clamps a path at the floor)
	f1.y = gy + float(_loop_y[1])
	f0.state = "free"
	f1.state = "free"
	f1.vx = 0.0
	var ex := DirExchange.newEx(f0, f1, "light")
	ex.n = 970
	ex.tag = "TIER"
	DirExchange.schedule(ex, float(contact) / 60.0, "strike", {"a": "A", "dmg": 20.0, "piece": "strike." + piece, "style": "speed", "o": {"big": false}, "windup": 6})
	S.dirS.ex = ex
	var r := SimState.Rush.new()
	r.x0 = f0.x
	r.y0 = f0.y
	r.px = f1.x + 70.0
	r.py = gy + float(_loop_y[2])
	r.pz = f1.z
	r.arc = arc
	r.dur = float(ticks) / 60.0
	f0.rush = r
	RenderAnim.fighter(S, f0).flight_loop = flight   # the cue's path word: only a flight strike's arc takes the loop's tilt
	var res := {"nan": 0, "viol": 0, "tilt": [], "ttc": [], "maxtilt": 0.0}
	for k in range(ticks + 12):
		S.tick = 8200 + k
		S.T = 800.0 + float(k) / 60.0
		ex.t = float(k) / 60.0
		if k == 0:
			r.end = S.T + r.dur + SimConst.DT
		if k <= ticks:
			var u: float = SimFighter.rushU(S, f0)
			var pa: PackedFloat64Array = SimFighter.rushAt(S, f0, u)
			f0.x = pa[0]
			f0.y = pa[1]
		else:
			f0.rush = null
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		var a0: AnimFighter = RenderAnim.solve(S, f0)
		RenderAnim.solve(S, f1)
		for i in range(AnimRig.N):
			if is_nan(a0.q[i].x) or is_nan(a0.q[i].w):
				res.nan += 1
		res.viol += AnimJoints.violations(a0.q, a0._rd.shape_key).size()
		res.tilt.append(a0._zip_tilt)
		res.ttc.append(int(a0.press.get("ticks_to_contact", 99)) if not a0.press.is_empty() else 99)
		res.maxtilt = maxf(float(res.maxtilt), absf(a0._zip_tilt))
	S.dirS.ex = null
	f0.rush = null
	return res


## The flight strikes' blows (docs/animation/flight-strikes.md; docs/design/playable-build.md section 1): the tell is the beat's `windup` (X 6, Y 10, B 14, a chained one at least 4), so the body must reach its contact on the tick
## the sim says whatever the piece. The two blows the library lacked, one pair a fighter (the arc under's heavy low blow, the parting shot's light), are named pieces: found by the beat's `piece`, in no pick list, in the
## manifest at the right weight and limb, and played whole through the real solve at their own tell.
func _test_flight_blows() -> void:
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var bad: Array = []
	var seen: Array = []
	var press_was: bool = RenderAnim.press_styles
	RenderAnim.press_styles = true
	var new_rows := {"protagonist": [["pl.skim_heel", "heavy", "foot_r", 10], ["pl.trail_backhand", "light", "hand_r", 6]], "antihero": [["rl.slide_knee", "heavy", "knee_r", 10], ["rl.trail_elbow", "light", "elbow_r", 6]]}
	for who in ["protagonist", "antihero"]:
		var key: String = String(AnimData.ensure_fighter("PROTAGONIST" if who == "protagonist" else "RIVAL"))
		for spec in new_rows[who]:
			var id: String = String(spec[0])
			var name: String = id.substr(3)
			if AnimData.resolve_strike(key, "strike." + name) != id:
				bad.append("%s does not resolve by the beat's piece name" % id)
				continue
			if AnimData.pair_lists[key].light.has(id) or AnimData.pair_lists[key].heavy.has(id):
				bad.append("%s is in a pick list (it must be named only)" % id)
			var r: Dictionary = _tier_scene(S, who, "medium" if String(spec[1]) == "heavy" else "speed", [name], [60], {"windup": int(spec[3])}, String(spec[1]))
			seen.append("%s tell %d: contact error %.2f, first load tick %s" % [id, int(spec[3]), float(r.err), str(r.get("load_first"))])
			if int(r.nan) > 0 or int(r.screen) > 0 or int(r.frames) != 1 or float(r.err) > 0.25:
				bad.append("%s: nan %d, %d on screen, %d of 1 contacts, error %.2f" % [id, int(r.nan), int(r.screen), int(r.frames), float(r.err)])
		# the three tells and a chained one reach their contact on the sim's tick, for an existing piece of each strength
		for t in [["speed", "cross", 6, "light"], ["medium", "roundhouse", 10, "heavy"], ["super", "su_drive" if who == "protagonist" else "su_ram", 14, "heavy"], ["speed", "cross", 4, "light"]]:
			var rt: Dictionary = _tier_scene(S, who, String(t[0]), [String(t[1])], [60], {"windup": int(t[2])}, String(t[3]))
			var lf: Array = rt.get("load_first", [])
			if int(rt.nan) > 0 or int(rt.screen) > 0 or float(rt.err) > 0.25 or lf.is_empty() or absi(int(lf[0]) - int(t[2])) > 1:
				bad.append("%s %s: the %d-tick tell did not reach its contact on the tick (first load %s, error %.2f)" % [who, t[1], int(t[2]), str(lf), float(rt.err)])
	RenderAnim.press_styles = press_was
	S.dirS.ex = null
	_expect(bad.is_empty(), "flight blows: the new heavy low blow and light parting shot of each fighter play whole at their tell, and the tells 6, 10, 14 and a chained 4 reach their contacts: %s" % str(bad))
	print("flight blows: %s" % " | ".join(seen))


func _test_flight_loop() -> void:
	AnimData.load_every_wave()
	var bad: Array = []
	var seen: Array = []
	for who in ["PROTAGONIST", "RIVAL"]:
		var up: Dictionary = _loop_probe(who, 150.0, "cross", 24, 12)
		var tl: Array = up.tilt
		var rise: float = -1.0e9
		for tk in range(2, 11):
			rise = maxf(rise, float(tl[tk]))
		var fall: float = 1.0e9
		for tk in range(16, 25):
			fall = minf(fall, float(tl[tk]))
		var top: float = float(tl[12])
		seen.append("%s arc over: rises to %.2f, level %.2f at the blow, falls to %.2f, peak %.2f" % [who.substr(0, 1), rise, top, fall, float(up.maxtilt)])
		if int(up.nan) > 0 or int(up.viol) > 0:
			bad.append("%s arc over: nan %d viol %d" % [who, int(up.nan), int(up.viol)])
		if rise < 0.3 or fall > -0.3:
			bad.append("%s arc over: the body does not tilt up on the rise (%.2f) and down on the fall (%.2f)" % [who, rise, fall])
		if absf(top) > 0.5 * float(up.maxtilt):
			bad.append("%s arc over: the body is not level at the blow (%.2f against a peak of %.2f)" % [who, top, float(up.maxtilt)])
		var dn: Dictionary = _loop_probe(who, -150.0, "sweep", 24, 12)
		var dl: Array = dn.tilt
		var late: float = -1.0e9
		for tk in range(18, 25):
			late = maxf(late, float(dl[tk]))
		seen.append("%s arc under: down %.2f at tick 5, level %.2f at the blow, up to %.2f late" % [who.substr(0, 1), float(dl[5]), float(dl[12]), late])
		if float(dl[5]) > -0.3 or late < 0.1:
			bad.append("%s arc under: the body does not tilt down on the way under (%.2f) and up on the way out (%.2f)" % [who, float(dl[5]), late])
		if absf(float(dl[12])) > 0.6 * absf(float(dl[5])):
			bad.append("%s arc under: the body is not eased toward level at the blow (%.2f against %.2f)" % [who, float(dl[12]), float(dl[5])])
		if int(dn.nan) > 0 or int(dn.viol) > 0:
			bad.append("%s arc under: nan %d viol %d" % [who, int(dn.nan), int(dn.viol)])
		# every other bowed rush (a pop, a recoil flip, the stance circle, a zip's pass) is a bowed rush with no flight path: it keeps the zip's own tilt, as if the loop row were not in the data
		var plain: Dictionary = _loop_probe(who, 150.0, "cross", 24, 12, false)
		var saved: Dictionary = (AnimData.zip.get("loop", {}) as Dictionary).duplicate()
		AnimData.zip.erase("loop")
		var bare: Dictionary = _loop_probe(who, 150.0, "cross", 24, 12, false)
		AnimData.zip["loop"] = saved
		var same: bool = true
		for tk in range(plain.tilt.size()):
			if absf(float(plain.tilt[tk]) - float(bare.tilt[tk])) > 0.000001:
				same = false
		if not same:
			bad.append("%s: a bowed rush with no flight path tilts differently with the loop row in the data" % who)
		if float(plain.maxtilt) > 1.2 * 0.85 + 0.001:
			bad.append("%s: a bowed rush with no flight path tilts %.2f, past the zip's own cap" % [who, float(plain.maxtilt)])
		seen.append("%s a bowed rush with no flight path: peak %.2f, the same with or without the loop row" % [who.substr(0, 1), float(plain.maxtilt)])
		var flat: Dictionary = _loop_probe(who, 0.0, "cross", 24, 12)
		if float(flat.maxtilt) > float(up.maxtilt):
			bad.append("%s: a straight rush tilts more (%.2f) than a loop (%.2f)" % [who, float(flat.maxtilt), float(up.maxtilt)])
	_expect(bad.is_empty(), "flight loop: an arc over and an arc under tilt along the path and are level at the blow, within limits: %s" % str(bad))
	print("flight loop: %s" % " | ".join(seen))


func _test_gestures() -> void:
	_expect(AnimData.pair.get("gesture_groups", {}).has("head") and AnimData.pair.roles.protagonist.has("gestures") and AnimData.pair.roles.antihero.has("gestures"), "gestures: pair_live.json has no gestures table")
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	AnimData.ensure_fighter("PROTAGONIST")
	AnimData.ensure_fighter("RIVAL")
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.ground_feet = false
	var intents: Array = ["acknowledge", "appraise", "dismiss", "defer", "brace", "ease", "claim", "check", "soften", "harden"]
	for who in ["protagonist", "antihero"]:
		var tbl: Dictionary = AnimData.pair.roles[who].gestures
		_expect(tbl.size() == 10, "gestures %s: %d of the ten intents have a motion" % [who, tbl.size()])
		for intent in intents:
			var r: Dictionary = _gesture_run(S, who, intent, "free", 90)
			_expect(bool(r.played) and int(r.viol) == 0, "gestures %s %s: played %s, %d joint violations on screen" % [who, intent, r.played, int(r.viol)])
			if (tbl[intent].get("mask", []) as Array).has("legs") == false and (tbl[intent].get("mask", []) as Array).size() > 0:
				_expect(float(r.legs) < 0.05, "gestures %s %s: a masked gesture moved the legs by %.3f rad" % [who, intent, float(r.legs)])
		var ri: Dictionary = _gesture_run(S, who, "appraise", "intro", 90)
		_expect(bool(ri.played), "gestures %s: a gesture did not play on the intro's tick clock" % who)
	var none: Dictionary = _gesture_run(S, "nobody", "claim", "free", 60)
	_expect(not bool(none.played), "gestures: a fighter with no table played a motion")
	var unk: Dictionary = _gesture_run(S, "protagonist", "no_such_intent", "free", 60)
	_expect(not bool(unk.played), "gestures: an unknown intent played a motion")
	RenderAnim.intro_gestures = false
	var offr: Dictionary = _gesture_run(S, "protagonist", "claim", "free", 60)
	RenderAnim.intro_gestures = true
	_expect(not bool(offr.played), "gestures: with the flag off a gesture still played")
	RenderAnim.ground_feet = ground_was
	print("  gestures: all ten intents play on both launch fighters over their idles (masked ones leave the legs), on the intro's tick clock too, a fighter or an intent with no entry is a silent skip")


func _test_pair_live() -> void:
	_expect(RenderAnim.pair_live and not AnimData.pair.is_empty(), "pair live test: data/anim/pair_live.json did not load or the live pair is off")
	_expect(AnimData.fighter_key("PROTAGONIST") == "protagonist" and AnimData.fighter_key("RIVAL") == "antihero" and AnimData.fighter_key("rival") == "antihero" and AnimData.fighter_key("Protagonist") == "protagonist" and AnimData.fighter_key("NOBODY") == "", "pair live test: a roster id did not map to its fighter")
	_expect(AnimData.fighter_key("KAI") == "" and AnimData.fighter_key("VORR") == "", "pair live test: a placeholder spelling (KAI, VORR) still maps to a fighter after the rename clean-up")
	AnimRagdoll.setup()   # shape_of is filled by the first ragdoll built: a part run can reach this test before any fighter is
	_expect(String(AnimRagdoll.shape_of.get("PROTAGONIST", "")) == "P" and String(AnimRagdoll.shape_of.get("RIVAL", "")) == "A" and not AnimRagdoll.shape_of.has("KAI") and not AnimRagdoll.shape_of.has("VORR"), "pair live test: ragdoll_motion.json must key the launch pair by PROTAGONIST and RIVAL (else the rival falls with the Protagonist's shape)")
	var kp: String = AnimData.ensure_fighter("PROTAGONIST")
	var kr: String = AnimData.ensure_fighter("RIVAL")
	var lp: Dictionary = AnimData.pair_lists.get(kp, {})
	var lr: Dictionary = AnimData.pair_lists.get(kr, {})
	_expect(kp == "protagonist" and kr == "antihero" and lp.light.size() >= 15 and lp.heavy.size() >= 15 and lr.light.size() >= 12 and lr.heavy.size() >= 15, "pair live test: his pick lists were not built (%d and %d lights, %d and %d heavies)" % [lp.light.size(), lr.light.size(), lp.heavy.size(), lr.heavy.size()])
	var tail_free := true
	for id in lp.light + lp.heavy + lr.light + lr.heavy:
		tail_free = tail_free and not String(id).contains("tail") and AnimData.keysets.has(String(id))
	_expect(tail_free, "pair live test: a pick list names a tail strike or a key set that is not baked")
	_expect(AnimData.resolve_entry(kp, "entry.hop_back") == "pe.hop_back" and AnimData.resolve_entry(kr, "entry.hop_back") == "w2.hop_back" and AnimData.resolve_entry(kp, "entry.air_roll") == "pe.air_roll" and AnimData.resolve_entry(kr, "entry.air_roll") == "", "pair live test: an entry id did not resolve to the fighter's own")
	_expect(AnimData.resolve_strike(kp, "strike.palm_push") == "pr.palm_push" and AnimData.resolve_strike(kp, "strike.body_hook") == "ph.body_hook" and AnimData.resolve_strike(kr, "strike.body_hook") == "rb.body_hook" and AnimData.resolve_strike(kr, "strike.jab") == "w1.jab" and AnimData.resolve_strike(kr, "strike.palm_push") == "" and AnimData.resolve_strike(kr, "strike.tail_jab") == "", "pair live test: a strike id did not resolve to the fighter's own key set")
	# a real match: every blow he throws is one of his own key sets
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	var seen: Array = [{}, {}]
	for k in range(1500):
		main.frame(1.0 / 60.0)
		for i in range(2):
			RenderAnim.solve(S, S.fighters[i])
	# "his own": a key set of one of the packs his pick list is built from (the recipes' pieces now include the tier, the energy pieces and the mediums, so the prefixes are read off his own lists)
	var mine: Array = [{}, {}]
	for i2 in range(2):
		var lst: Dictionary = AnimData.pair_lists.get(kp if i2 == 0 else kr, {})
		for nm2 in lst.get("by_name", {}):
			mine[i2][String(lst.by_name[nm2]).get_slice(".", 0)] = true
	var own := [true, true]
	var n_picks := 0
	for i in range(2):
		var af0: AnimFighter = RenderAnim.fighter(S, S.fighters[i])
		n_picks += int(af0.debug.get("pair_picks", 0))
		for ksid in af0.debug.get("keysets", {}):
			var pre: String = String(ksid).get_slice(".", 0)
			if not mine[i].has(pre):
				own[i] = false
	_expect(own[0] and own[1] and n_picks > 20, "pair live test: in a 1500-tick match his blows were not all his own key sets (protagonist own %s, rival own %s, %d picks)" % [own[0], own[1], n_picks])
	# the energy press and the pair's own events, on stub bodies outside an exchange: the match is stepped on until no exchange runs (the poses do not start for a fighter in
	# one, and a brawl's lunge may be mid-flight at tick 1,500), and if one still runs after 400 ticks it is cleared: this test is of the stub bodies, not of the match
	var guard: int = 0
	while S.dirS.ex != null and guard < 400:
		main.frame(1.0 / 60.0)
		guard += 1
	if S.dirS.ex != null:
		S.dirS.ex = null
	var rows: Array = [["protagonist", "pg.bolt", "pg.spray", "pn.hold.brace_load", "pn.hold.brace_hold", "pn.hold.palm_thrust"], ["antihero", "rw.bolt", "en.spray", "rw.charged_brace.charge", "rw.charged_brace.charge", "rw.charged_brace.release"]]
	var ok_energy := true
	var why := ""
	for r in rows:
		var ae := AnimFighter.new(0)
		ae.pair_key = r[0]
		var fe = S.fighters[0]
		ae.on_blast_cue("blast_windup", 1.0, S, fe)
		if String(ae._seq.get("id", "")) != r[1]:
			ok_energy = false
			why += " %s windup %s;" % [r[0], ae._seq.get("id", "")]
		ae.on_shot("bolt", 1.1, S, fe, 100, 1)
		if absf(float(ae._seq.get("t0", 0.0)) - (1.1 - 4.0 / 60.0)) > 0.001:
			ok_energy = false
			why += " %s bolt not aligned;" % r[0]
		ae.on_shot("bolt", 1.2, S, fe, 104, 1)
		if String(ae._seq.get("id", "")) != r[2]:
			ok_energy = false
			why += " %s spray %s;" % [r[0], ae._seq.get("id", "")]
		ae.on_blast_cue("blast_charge", 3.0, S, fe)
		if ae._en_pose != r[3] or ae._en_t1 >= 0.0:
			ok_energy = false
			why += " %s charge %s;" % [r[0], ae._en_pose]
		ae.on_blast_cue("blast_full", 3.5, S, fe)
		if ae._en_pose != r[4]:
			ok_energy = false
			why += " %s full %s;" % [r[0], ae._en_pose]
		ae.q = AnimData.pose("stance.aggressive").q.duplicate()
		var q0: Quaternion = ae.q[AnimRig.index["upper_arm_r"]]
		ae._energy_layer(S, fe, 3.6)
		if ae.q[AnimRig.index["upper_arm_r"]].angle_to(q0) < 0.05:
			ok_energy = false
			why += " %s the charge pose did not show;" % r[0]
		ae.on_shot("charged", 3.7, S, fe, 200, 2)
		if ae._en_pose != r[5] or ae._en_t1 < 0.0:
			ok_energy = false
			why += " %s release %s;" % [r[0], ae._en_pose]
		ae.on_blast_cue("blast_charge", 5.0, S, fe)
		ae.on_blast_cue("blast_cancel", 5.2, S, fe)
		if ae._en_t1 < 0.0:
			ok_energy = false
			why += " %s cancel did not end the charge;" % r[0]
		ae.on_deflect(6.0, S, fe)
		if String(ae._seq.get("id", "")) != "en.swat":
			ok_energy = false
			why += " %s swat;" % r[0]
		ae.on_agency("taunt_start", 7.0, {})
		var tid: String = String(ae._seq.get("id", ""))
		if not AnimData.pair.roles[r[0]].taunts.has(tid):
			ok_energy = false
			why += " %s taunt %s;" % [r[0], tid]
		ae.on_agency("taunt_end_cut", 7.2, {})
		if not ae._seq.is_empty():
			ok_energy = false
			why += " %s taunt not cut;" % r[0]
	_expect(ok_energy, "pair live test: the energy events did not start his own poses:" + why)
	# off: no fighter plays his own waves (the live loader is skipped)
	var was: bool = RenderAnim.pair_live
	RenderAnim.pair_live = false
	var af_off := AnimFighter.new(0)
	af_off.pair_key = "protagonist"
	af_off.on_blast_cue("blast_windup", 1.0, S, S.fighters[0])
	RenderAnim.pair_live = was
	_expect(af_off._seq.is_empty(), "pair live test: with the live pair off a blast cue still started a sequence")
	print("pair live test: PROTAGONIST plays as %s (%d lights, %d heavies, %d entries), RIVAL as %s (%d, %d, %d); %d own picks in 1500 ticks; the energy presses, taunts and swat start his own poses; the pair's waves baked in %.0f ms (%d poses)" % [kp, lp.light.size(), lp.heavy.size(), lp.entries.size(), kr, lr.light.size(), lr.heavy.size(), lr.entries.size(), n_picks, float(AnimData.pair_bake_usec) / 1000.0, AnimData.pair_bake_poses])


## The joint limits (docs/animation/joint-limits.md): no knee or elbow can be bent past its end or the wrong way, from any source.
## 1. every authored pose (near and far side, each shape's scale) of every wave is inside the limits; 2. every sequence frame, after the solve's last pass;
## 3. the rule itself: a thigh twisted 170 degrees (the flipped knee of a kick) is out of range, and the pass folds the knee the right way;
## 4. the limited IK reaches a kick, a high kick and a hand behind the shoulder with the bend plane inside the twist range and the end where it was asked;
## 5. a ragdoll thrown to its extremes keeps every elbow and knee inside its hinge before the last pass; 6. a live match: no frame that reaches the screen is past a limit.
## Legal's held-pose rules (RL-087 scope, render/anim/anim_held_lint.gd): no pose held 12 ticks or more fails the pair, emitter, arms-wide or crouch tests; the scope must be present in Legal's file.
func _test_held() -> void:
	var r: Dictionary = AnimHeldLint.scan()
	_expect(bool(r.ok), "held poses: the heldScope is missing from docs/legal/movegen-banned.json")
	_expect(int(r.held) >= 100, "held poses: only %d held poses found (the scan lost its sources)" % int(r.held))
	var names: Array = []
	for f in r.fails:
		names.append("%s: %s" % [f.pose, "; ".join(f.why)])
	_expect((r.fails as Array).is_empty(), "held poses: %d fail Legal's held rules (%s)" % [(r.fails as Array).size(), " | ".join(names.slice(0, 3))])


func _test_joints() -> void:
	AnimData.load_every_wave()
	var rp: Dictionary = AnimJointLint.poses()
	var bad_p: int = AnimJointLint.sum(rp.groups, "bad_frames")
	_expect(bad_p == 0, "joint limits: %d pose frames are past a limit (%s)" % [bad_p, ", ".join(rp.bad_ids.slice(0, 6))])
	var rs: Dictionary = AnimJointLint.sequences()
	var bad_s: int = AnimJointLint.sum(rs.groups, "bad_frames")
	_expect(bad_s == 0, "joint limits: %d sequence frames are past a limit (%s)" % [bad_s, ", ".join(rs.bad_ids.slice(0, 6))])
	var ix: Dictionary = AnimRig.index
	# 3. a flipped knee
	var flip: Array[Quaternion] = AnimPose.identity_q()
	flip[ix["thigh_r"]] = Quaternion(Vector3(0, 1, 0), deg_to_rad(170.0)) * Quaternion(Vector3(0, 0, 1), deg_to_rad(80.0))
	flip[ix["shin_r"]] = Quaternion(Vector3(0, 0, 1), deg_to_rad(-60.0))
	var before: Array = AnimJoints.violations(flip, "")
	AnimJoints.enforce(flip, "")
	var after: Array = AnimJoints.violations(flip, "")
	var tw_after: float = AnimJoints.twist_of(flip[ix["thigh_r"]])
	_expect(not before.is_empty() and after.is_empty() and absf(tw_after) <= deg_to_rad(86.0), "joint limits: a thigh twisted 170 degrees was not brought inside the range (twist now %.0f)" % rad_to_deg(tw_after))
	# 4. limited IK on a kick, a high kick and a hand behind the shoulder
	var base: AnimPose = AnimData.pose("stance.aggressive")
	var worst_end: float = 0.0
	var worst_tw: float = 0.0
	var n_ik := 0
	for lean in [0.0, 25.0, -20.0]:
		for tgt in [Vector3(52, 44, 6), Vector3(48, 54, 8), Vector3(40, 20, 6), Vector3(60, 30, 6), Vector3(22, 14, 6)]:
			var lq: Array[Quaternion] = base.q.duplicate()
			lq[ix["pelvis"]] = Quaternion(Vector3(0, 0, 1), -deg_to_rad(lean))
			var gq: Array[Quaternion] = []
			gq.resize(AnimRig.N)
			var gp := PackedVector3Array()
			gp.resize(AnimRig.N)
			AnimPose.fk(lq, base.hips, gq, gp)
			var th: int = ix["thigh_r"]
			AnimPose.ik_limb(lq, gq, gp, th, th + 1, th + 2, tgt, gp[th] + Vector3(10, 1, 0), -1.0)
			AnimPose.fk(lq, base.hips, gq, gp)
			var ex: Vector2 = AnimJoints.ball_excess(lq, th, "")
			worst_tw = maxf(worst_tw, ex.x + ex.y)
			worst_end = maxf(worst_end, (gp[th + 2] - tgt).length() if (tgt - gp[th]).length() < 33.0 else 0.0)
			n_ik += 1
	_expect(worst_tw <= 0.0005 and worst_end < 0.5, "joint limits: the limited IK left a thigh %.3f rad past its range or the foot %.2f units from a reachable target" % [worst_tw, worst_end])
	# 5. a ragdoll thrown to its extremes
	var rd_bad := 0
	for sgn in [1.0, -1.0]:
		for mag in [0.6, 1.5, 3.0]:
			var af := AnimFighter.new(0)
			af._rd.reset()
			for i in range(AnimRagdoll.N):
				af._rd.th[i] = mag * sgn * (1.0 if i % 2 == 0 else -1.0)
			var rq: Array[Quaternion] = base.q.duplicate()
			af._rd.apply(rq, 1.0)
			for nm in ["forearm_l", "forearm_r", "shin_l", "shin_r"]:
				var bi: int = ix[nm]
				var th2: float = AnimJoints.hinge_state(rq[bi], bi).x
				if th2 < AnimJoints.hinge_min[bi] - 0.02 or th2 > AnimJoints.hinge_max[bi] + 0.02:
					rd_bad += 1
	_expect(rd_bad == 0, "joint limits: the ragdoll folded %d elbows or knees past their hinge" % rd_bad)
	# 6. a live match
	RenderAnim.enabled = true
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	var live_bad := 0
	var live_n := 0
	RenderAnim.joint_audit = true
	var src_bad := 0
	while main.host.ticks < 2400 and not (S.game.ko != null and S.game.koT > 3.0):
		main.frame(DT)
		for f in S.fighters:
			var a: AnimFighter = RenderAnim.fighter(S, f)
			if a.version == 0:
				continue
			live_n += 1
			if not AnimJoints.violations(a.q, a._rd.shape_key).is_empty():
				live_bad += 1
			if a.audit.has("D") and not (a.audit["D"] as Array).is_empty():
				src_bad += 1
	RenderAnim.joint_audit = false
	_expect(live_bad == 0 and live_n > 1000, "joint limits: %d of %d live fighter-frames reach the screen past a limit" % [live_bad, live_n])
	print("joint limits: %d poses and %d sequence frames inside the limits; a flipped thigh is brought in; the limited IK keeps %d targets legal (worst %.4f rad); ragdoll hinges kept; live %d frames, %d reach the screen past a limit (the sources alone leave %d for the last pass)" % [AnimJointLint.sum(rp.groups, "frames") / 10, AnimJointLint.sum(rs.groups, "frames"), n_ik, worst_tw, live_n, live_bad, src_bad])


## The agency slice's events (docs/animation/pose-pipeline.md 9.22): a knockback holds its pose for the event's own length and lets go; the embed plays its sequence
## over the held-down ticks; the far taunt plays its shrug and is cut by taunt_end_cut; a charge holds its flight pose until a fall (or the exchange) ends it, and a
## feint swaps it for the peel; reduced motion plays them at 60%; switched off, none of it plays.
func _test_agency() -> void:
	var A: Dictionary = AnimData.agency
	_expect(not A.is_empty() and AnimData.pose_exists("ag.hold.charge_heavy") and AnimData.entries.has("ag.taunt") and AnimData.entries.has("ag.embed"), "agency test: the agency data or its poses did not load")
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	var f = S.fighters[0]
	var base: AnimPose = AnimData.pose("stance.aggressive")
	var ix: Dictionary = AnimRig.index
	var th: int = ix["thigh_l"]
	# a knockback: mixed in while it lasts, gone after it
	var af := AnimFighter.new(0)
	af.on_agency("knockback", 1.0, {"kind": "slideLong", "dur": 0.6})
	var seen := 0.0
	var gone := false
	for tk in range(0, 120, 3):
		af.q = base.q.duplicate()
		af.hips = base.hips
		af._agency_layer(S, f, 1.0 + float(tk) / 60.0)
		if tk == 18:
			seen = af.q[th].angle_to(base.q[th])
		if tk == 117:
			gone = af.q[th].angle_to(base.q[th]) < 0.0001 and af._ag_t0 < 0.0
	_expect(seen > 0.1 and gone, "agency test: the knockback pose %s (%.3f rad mid-slide) and %s after it" % ["did not play" if seen <= 0.1 else "played", seen, "was gone" if gone else "stayed"])
	# the embed and the taunt: sequences, the taunt cut
	af.on_agency("embed", 2.0, {"dur": 1.0})
	_expect(String(af._ag_sq.get("id", "")) == "ag.embed" and absf(float(af._ag_sq.dur) - 0.88) < 0.001, "agency test: the embed sequence did not start for the held-down time")
	af.on_agency("taunt_start", 3.0, {})
	_expect(String(af._seq.get("id", "")) == "ag.taunt", "agency test: the taunt did not start")
	af.on_agency("taunt_end_cut", 3.2, {})
	_expect(af._seq.is_empty(), "agency test: the taunt was not cut")
	# a charge: held until a fall; a feint takes the peel
	var ac := AnimFighter.new(0)
	ac.on_agency("charge_heavy", 5.0, {})
	f.state = "free"
	ac.q = base.q.duplicate()
	ac._agency_layer(S, f, 5.5)
	var held: bool = ac._ag_t1 < 0.0 and ac._ag_hold == "ag.hold.charge_heavy"
	f.state = "launched"
	ac._agency_layer(S, f, 5.6)
	var ended: bool = ac._ag_t1 >= 0.0
	f.state = "free"
	ac.on_agency("charge_feint", 6.0, {})
	_expect(held and ended and ac._ag_hold == "ag.hold.charge_peel" and ac._ag_t1 > 6.0, "agency test: the charge held %s, ended on a fall %s, the feint took the peel %s" % [held, ended, ac._ag_hold == "ag.hold.charge_peel"])
	# every way a charge or a taunt ends: no pose runs to its cap
	for end_kind in ["dodge_cancel", "challenge_answered"]:
		var ae := AnimFighter.new(0)
		ae.on_agency("charge_light", 7.0, {})
		ae.on_agency(end_kind, 7.4, {})
		_expect(ae._ag_t1 >= 7.4 and ae._ag_t1 < 7.5, "agency test: a charge was not ended by %s" % end_kind)
	for cut_kind in ["taunt_end_cut", "taunt_end_accepted", "taunt_end_takeoff_light", "taunt_end_takeoff_heavy"]:
		var at := AnimFighter.new(0)
		at.on_agency("taunt_start", 8.0, {})
		at.on_agency(cut_kind, 8.1, {})
		_expect(at._seq.is_empty(), "agency test: a taunt was not ended by %s" % cut_kind)
	# reduced motion plays at 60%
	var red_was: bool = RenderAnim.reduced_motion
	RenderAnim.reduced_motion = true
	var ar := AnimFighter.new(0)
	ar.on_agency("knockback", 1.0, {"kind": "slideShort", "dur": 0.5})
	var w_red: float = ar._ag_w
	RenderAnim.reduced_motion = red_was
	var ar2 := AnimFighter.new(0)
	ar2.on_agency("knockback", 1.0, {"kind": "slideShort", "dur": 0.5})
	_expect(w_red < ar2._ag_w * 0.7, "agency test: reduced motion plays the knockback at %.2f of %.2f" % [w_red, ar2._ag_w])
	# switched off: nothing
	RenderAnim.agency_poses = false
	var ao := AnimFighter.new(0)
	ao.on_agency("knockback", 1.0, {"kind": "slideShort", "dur": 0.5})
	ao.on_agency("embed", 1.0, {"dur": 1.0})
	RenderAnim.agency_poses = true
	_expect(ao._ag_t0 < 0.0 and ao._seq.is_empty() and ao._ag_sq.is_empty(), "agency test: the events played with the agency poses off")
	print("agency test: knockback mid-slide %.3f rad, embed, taunt cut, charge held and ended on a fall, feint peel, reduced motion %.2f of %.2f, off plays nothing" % [seen, w_red, ar2._ag_w])


## The raw (unrounded) ragdoll states of the one-tick and the two-tick runs must agree to this much. The two runs do the same float operations in the same order, so they agree to within float noise
## (1e-12 or so); a tick-driven term that reads something stepped per rendered frame is off by about 1e-6 or more (the stale wear was 5e-6 a tick). The test used to round both to 0.0001 before comparing,
## which passed or failed on whether a value straddled a rounding boundary and hid how large the difference was.
const RD_FRAME_TOL := 1.0e-7


## The active ragdoll (overhaul unit A): the same match at one tick a frame and at two ticks a frame ends with the same ragdoll state
## (it is stepped per sim tick, never per frame); reduced motion shrinks the motion; the overhaul can be switched off; the ground
## events of World's plan (a stub shaped like docs/world/ground-contact.md) move the body. The gameplay hash is compared in the main loop.
func _rd_run(per_frame: int, until: int, reduced: bool, enabled: bool = true) -> Dictionary:
	RenderAnim.enabled = true
	RenderAnim.ragdoll_enabled = enabled
	RenderAnim.reduced_motion = reduced
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	var maxe := 0.0
	var maxlook := 0.0
	var active := 0
	while main.host.ticks < until:
		main.frame(DT * per_frame)
		for f in S.fighters:
			var rd: AnimRagdoll = RenderAnim.fighter(S, f)._rd
			maxe = maxf(maxe, rd.energy())
			maxlook = maxf(maxlook, absf(RenderAnim.fighter(S, f)._look))
			if rd.out_w > 0.5:
				active += 1
	var th: Array = []
	for f in S.fighters:
		var rd2: AnimRagdoll = RenderAnim.fighter(S, f)._rd
		for i in range(AnimRagdoll.N):
			th.append(rd2.th[i])
		th.append(rd2.out_w)
		var afx: AnimFighter = RenderAnim.fighter(S, f)
		for i in range(5):
			th.append(afx._sx[i])
		th.append(afx._look)
	RenderAnim.reduced_motion = false
	return {"th": th, "maxe": maxe, "active": active, "ticks": main.host.ticks, "look": maxlook}


func _test_ragdoll() -> void:
	var a: Dictionary = _rd_run(1, 1200, false)
	var b: Dictionary = _rd_run(2, 1200, false)
	_expect(a.ticks == b.ticks, "ragdoll test: the runs ended on different ticks (%d, %d)" % [a.ticks, b.ticks])
	var di: int = -1
	for i in range(mini(a.th.size(), b.th.size())):
		if absf(float(a.th[i]) - float(b.th[i])) > RD_FRAME_TOL:
			di = i
			break
	_expect(di < 0, "ragdoll test: the ragdoll state differs between one tick a frame and two at entry %d of %d (%s against %s; per fighter: 12 joints, out_w, 5 cloth, look)" % [di, a.th.size(), str(a.th[di] if di >= 0 else 0), str(b.th[di] if di >= 0 else 0)])
	_expect(a.active > 20, "ragdoll test: the ragdoll was never active (%d frames)" % a.active)
	var r: Dictionary = _rd_run(1, 1200, true)
	# reduced motion narrows every joint to half its range as well as shrinking the drive, so even a whole match with hard tumbles is calmer by a good margin
	_expect(r.maxe < a.maxe * 0.6, "ragdoll test: reduced motion moves %.2f against %.2f" % [r.maxe, a.maxe])
	var kick_e: Array = []
	for amp_k in [1.0, 0.35]:
		var rdk := AnimRagdoll.new()
		rdk.crumple(1.0, amp_k)
		var mk := 0.0
		for tk in range(40):
			rdk.step(DT, Vector2.ZERO, Vector2.ZERO, 1.0, amp_k, float(tk) * DT)
			mk = maxf(mk, rdk.energy())
		kick_e.append(mk)
	_expect(float(kick_e[1]) < float(kick_e[0]) * 0.5, "ragdoll test: the same crumple moves %.2f at reduced motion against %.2f" % [kick_e[1], kick_e[0]])
	var off: Dictionary = _rd_run(1, 600, false, false)
	_expect(off.maxe == 0.0, "ragdoll test: the switch left the ragdoll moving (%.3f)" % off.maxe)
	RenderAnim.ragdoll_enabled = true
	# World's ground events, a stub in the planned shape
	var S: SimState = main.host.S
	var af := AnimFighter.new(0)
	af.on_ground_event("bounce", {"actor": 0, "k": 1, "vn": -2400.0, "vt": 900.0, "keep": 0.5, "surface": "soil"}, 1.0)
	var e1: float = af._rd.energy() + af._rd.om[0] * 0.0
	var w1 := 0.0
	for i in range(AnimRagdoll.N):
		w1 += absf(af._rd.om[i])
	af.on_ground_event("land", {"actor": 0, "kind": "slam", "sin_a": 0.96, "surface": "soil"}, 1.1)
	var w2 := 0.0
	for i in range(AnimRagdoll.N):
		w2 += absf(af._rd.om[i])
	_expect(w1 > 1.0 and w2 > w1, "ragdoll test: the ground events did not move the body (%.2f, %.2f)" % [w1, w2])
	_expect(a.look > 0.03, "ragdoll test: the head never looked at the opponent (%.3f)" % a.look)
	var sk := AnimFighter.new(0)
	sk.on_skim(2.0, 3000.0)
	_expect(sk._skim_t0 == 2.0 and absf(sk._rd.om[1]) > 1.0, "ragdoll test: a water skim did not start the arch")
	print("ragdoll test: same state at one and two ticks a frame, %d active frames, reduced %.2f of %.2f, ground-event stub %.1f then %.1f rad/s" % [a.active, r.maxe, a.maxe, w1, w2])


## Hit reactions computed from the blow (overhaul unit B): the direction decides which way the head snaps, the force and the
## victim's wear scale it, two hits in a row differ, the same hit at the same tick is the same (a replay), reduced motion shrinks it.
func _hit(af: AnimFighter, d: Vector2, force: float, tick: int, region: String = "head") -> Array:
	af._rd.reset()
	af.on_hit(1.0, region, d.x < 0.0, 0.5, "", d, force, tick)
	return [af._rd.om[0], af._rd.om[1], af._rd.om[2], af._rd.om[5]]


func _test_hits() -> void:
	RenderAnim.ragdoll_enabled = true
	RenderAnim.reduced_motion = false
	var af := AnimFighter.new(0)
	var front: Array = _hit(af, Vector2(-1, 0), 0.8, 100)
	var back: Array = _hit(af, Vector2(1, 0), 0.8, 100)
	_expect(front[0] > 1.0 and back[0] < -1.0, "hit test: the head snaps %.2f from the front and %.2f from behind" % [front[0], back[0]])
	var gut: Array = _hit(af, Vector2(-1, 0), 0.8, 100, "core")
	_expect(gut[1] < -1.0, "hit test: a blow to the gut from the front should fold the spine forward (%.2f)" % gut[1])
	var small: Array = _hit(af, Vector2(-1, 0), 0.3, 100)
	var big: Array = _hit(af, Vector2(-1, 0), 1.2, 100)
	_expect(absf(big[0]) > absf(small[0]) * 2.5, "hit test: force 1.2 gives %.2f, force 0.3 gives %.2f" % [big[0], small[0]])
	af._worn = 0.9
	var worn: Array = _hit(af, Vector2(-1, 0), 0.8, 100)
	af._worn = 0.0
	var fresh: Array = _hit(af, Vector2(-1, 0), 0.8, 100)
	_expect(absf(worn[0]) > absf(fresh[0]) * 1.3, "hit test: a worn fighter's head snaps %.2f against %.2f fresh" % [worn[0], fresh[0]])
	var first: Array = _hit(af, Vector2(-1, 0), 0.8, 200)
	var second: Array = _hit(af, Vector2(-1, 0), 0.8, 200)
	_expect(first != second, "hit test: two identical hits in a row came out identical")
	var a1 := AnimFighter.new(1)
	var a2 := AnimFighter.new(1)
	var r1: Array = _hit(a1, Vector2(-1, 0), 0.8, 300)
	var r2: Array = _hit(a2, Vector2(-1, 0), 0.8, 300)
	_expect(r1 == r2, "hit test: the same hit at the same tick differs between two bodies (a replay would differ)")
	RenderAnim.reduced_motion = true
	var red: Array = _hit(AnimFighter.new(1), Vector2(-1, 0), 0.8, 300)
	RenderAnim.reduced_motion = false
	_expect(absf(red[0]) < absf(r1[0]) * 0.5, "hit test: reduced motion head snap %.2f against %.2f" % [red[0], r1[0]])
	# the contact catch's smear: the body lags the anchor and catches up in 3 ticks; the contact solve reaches that far
	var cs := AnimFighter.new(0)
	cs._smear = -20.0
	cs._smear_t0 = 1.0
	_expect(cs._smear_now(1.0) == -20.0 and cs._smear_now(1.025) < -2.0 and cs._smear_now(1.025) > -18.0 and cs._smear_now(1.06) == 0.0, "hit test: the catch smear does not ease out")
	print("hit test: head snap front %.1f behind %.1f, force 0.3 gives %.1f and 1.2 gives %.1f, worn %.1f fresh %.1f, two in a row %.1f then %.1f" % [front[0], back[0], small[0], big[0], worn[0], fresh[0], first[0], second[0]])


## Feet on a slope (overhaul unit D): a crater is dug beside a stand on open ground; with the feet placed the ankles must sit on the
## ground under each foot (the pose's own ankle height, 2.5 u), without they float or sink. The fighter is a stub (position and
## state only) on a real terrain, so the check does not depend on where an AI match happens to fight.
func _slope_run(on: bool, S: SimState, X: float) -> Dictionary:
	var f := {"x": X, "y": WorldWater.floorAt(S, X), "z": 0.0, "state": "free", "slide": 0.0, "vx": 0.0, "vy": 0.0}
	var af := AnimFighter.new(0)
	af.vface = 1.0
	var base: AnimPose = AnimData.pose("stance.aggressive")
	for i in range(AnimRig.N):
		af.q[i] = base.q[i]
	af.hips = base.hips
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var gp := PackedVector3Array()
	gp.resize(AnimRig.N)
	var err := 0.0
	var n := 0
	var worst := 0.0
	var g0: float = WorldWater.floorAt(S, X)
	for k in range(-20, 40):
		# stand at a series of places across the crater wall
		var x: float = X + float(k) * 10.0
		f.x = x
		f.y = WorldWater.floorAt(S, x)
		for i in range(AnimRig.N):
			af.q[i] = base.q[i]
		af.hips = base.hips
		if on:
			for rep in range(40):
				for i in range(AnimRig.N):
					af.q[i] = base.q[i]
				af.hips = base.hips
				af._gf_gtick = -100
				af._gf_x_valid = false
				af._ground_feet(S, f, 0.05)
		AnimPose.fk(af.q, af.hips, gq, gp)
		for nm in ["foot_l", "foot_r"]:
			var gpf: Vector3 = gp[AnimRig.index[nm]]
			var fx: float = x + gpf.x
			var gd: float = WorldWater.floorAt(S, fx) - WorldWater.floorAt(S, x)
			if absf(gd) > 3.0:
				var e: float = absf(gpf.y - gd - 2.5)
				err += e
				worst = maxf(worst, e)
				n += 1
	return {"n": n, "mean": err / maxf(1.0, n), "worst": worst}


func _test_slope_run() -> void:
	RenderAnim.enabled = true
	RenderAnim.ragdoll_enabled = true
	RenderAnim.ground_feet = true
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	for i in range(5):
		main.frame(DT)
	var X: float = -1.0
	var xs: float = 0.0
	while xs < 100000.0:
		var g: float = WorldWater.floorAt(S, xs)
		if g > 40.0 and absf(WorldWater.floorAt(S, xs + 120.0) - g) < 1.0 and absf(WorldWater.floorAt(S, xs - 120.0) - g) < 1.0:
			X = xs
			break
		xs += 100.0
	_expect(X >= 0.0, "slope test: found no flat land for the test crater")
	if X < 0.0:
		return
	WorldCrater.dig(S, SimWrap.wrap(X + 150.0), 1.0, S.fighters[1], "impact", 0.0, 1.0, false)
	var off: Dictionary = _slope_run(false, S, X)
	var on: Dictionary = _slope_run(true, S, X)
	_expect(on.n > 5, "slope test: the stand was never on a slope (%d foot samples)" % on.n)
	_expect(on.mean < 1.5 and on.mean < off.mean * 0.5, "slope test: the ankle is %.2f u off the ground with the feet placed and %.2f without" % [on.mean, off.mean])
	print("slope test: %d foot samples on a crater wall, ankle height error %.2f u with the feet placed (worst %.1f), %.2f without" % [on.n, on.mean, on.worst, off.mean])


## Anticipation and follow-through by the blow's weight, and the beam's aim (overhaul unit D).
func _test_weight_aim() -> void:
	var w20: float = AnimFighter._blow_weight({"dmg": 20.0})
	var w50: float = AnimFighter._blow_weight({"dmg": 50.0})
	var w90: float = AnimFighter._blow_weight({"dmg": 90.0})
	_expect(w20 < w50 and w50 < w90 and w90 <= 1.4, "weight test: the blow weights are %.2f, %.2f, %.2f" % [w20, w50, w90])
	_expect(AnimFighter._blow_weight({"o": {"big": true}}) == 1.0 and AnimFighter._blow_weight({}) < 1.0, "weight test: a chain link or a blow without damage reads wrong")
	var af := AnimFighter.new(0)
	var before: Quaternion = af.q[AnimRig.index["upper_arm_r"]]
	af._aim_arms(0.5, 1.0)
	var turned: float = af.q[AnimRig.index["upper_arm_r"]].angle_to(before)
	_expect(absf(turned - 0.5) < 0.02, "aim test: the arm turned %.3f rad for an aim of 0.5" % turned)
	print("weight test: blow weights %.2f %.2f %.2f for 20 50 90 damage; aim turns the arms %.2f rad for 0.5" % [w20, w50, w90, turned])


## Unit E: the defender's side and the fighters' own flinch shapes.
func _test_defender() -> void:
	var stub: Dictionary = {"cancel": false, "t": 0.0, "kind": "heavy", "beats": [{"op": "strike", "t": 0.1, "done": false, "args": {"a": "A", "dmg": 60.0}}, {"op": "strike", "t": 0.4, "done": false, "args": {"a": "A", "dmg": 0.0}}]}
	var nb: Array = AnimFighter._next_blow(stub)
	_expect(nb.size() == 4 and absf(float(nb[0]) - 0.1) < 0.001 and nb[1] == true and float(nb[2]) == 60.0, "defender test: the next blow is %s" % str(nb))
	stub.cancel = true
	_expect(AnimFighter._next_blow(stub).is_empty(), "defender test: a parried exchange still has a next blow")
	stub.cancel = false
	stub.t = 0.42
	var miss: Array = AnimFighter._next_blow(stub)
	_expect(miss.size() == 4 and float(miss[2]) == 0.0 and float(miss[0]) < 0.0, "defender test: a blow just missed should be found (%s)" % str(miss))
	stub.beats.append({"op": "dodge", "t": 0.2, "done": true, "args": {}})
	_expect(AnimFighter._has_evade(stub), "defender test: a dodge beat is not seen")
	# the flinch keys differ per fighter: the same heavy blow, a few ticks of the ragdoll, two shapes
	RenderAnim.ragdoll_enabled = true
	RenderAnim.reduced_motion = false
	var res: Array = []
	for rid in ["PROTAGONIST", "RIVAL"]:
		var af := AnimFighter.new(0)
		af._rd.set_shape(rid)
		af.on_hit(1.0, "core", true, 0.9, "", Vector2(-1, 0), 1.2, 500)
		for i in range(25):
			af._rd.w_crumple = af._hit_crum * af._hit_w * 0.5
			af._rd.w_brace = (1.0 - af._hit_crum) * af._hit_w * 0.45
			af._hit_w = maxf(0.0, af._hit_w - (1.0 / 60.0) / 0.3)
			af._rd.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, 0.4, 1.0, 1.0 + i / 60.0)
		res.append(af._rd.th.duplicate())
	var dist := 0.0
	for i in range(AnimRagdoll.N):
		dist += absf(res[0][i] - res[1][i])
	_expect(dist > 0.3, "defender test: two fighters flinch the same (%.3f rad apart in total)" % dist)
	var ev: Array = AnimFighter._next_evade({"beats": [{"op": "dodge", "t": 0.5, "args": {}}, {"op": "slip", "t": 0.3, "args": {}}], "t": 0.2})
	_expect(ev.size() == 2 and absf(float(ev[0]) - 0.1) < 0.001 and int(ev[1]) == 1, "defender test: the next evade is %s" % str(ev))
	var ms: Array = AnimFighter._next_miss({"beats": [{"op": "strike", "t": 0.3, "args": {"a": "A", "dmg": 0.0}}, {"op": "strike", "t": 0.1, "args": {"a": "A", "dmg": 40.0}}], "t": 0.25})
	_expect(ms.size() == 2 and absf(float(ms[0]) - 0.05) < 0.001 and int(ms[1]) == 0, "defender test: the next whiff is %s" % str(ms))
	var lean := AnimFighter.new(0)
	lean._lean_away(1.0, 1.0)
	var over := AnimFighter.new(0)
	over._over_commit(1.0, 1.0)
	var blk := AnimFighter.new(0)
	blk.on_blocked(1.0)
	_expect(lean._rd.om[0] > 3.0 and over._rd.om[1] < -3.0 and blk._rd.om[2] < -3.0, "defender test: lean-away, over-commit and blocked recoil do not point the right ways (%.1f, %.1f, %.1f)" % [lean._rd.om[0], over._rd.om[1], blk._rd.om[2]])
	_expect(lean._evade_offsets(1.15) < -0.5 and over._evade_offsets(1.15) > 0.5 and blk._evade_offsets(1.03) < -1.0, "defender test: the evade root offsets do not move the body the right way")
	print("defender test: next blow %s, a miss is found, the two shapes flinch %.2f rad apart in total" % [str(nb), dist])


## Unit F: idles with personality, the guard's overlap, the turn-around step.
func _test_personality() -> void:
	RenderAnim.ragdoll_enabled = true
	RenderAnim.reduced_motion = false
	var ranges: Dictionary = {}
	for stance in [1, 2]:
		var lo := 99.0
		var hi := -99.0
		for k in range(240):
			var af := AnimFighter.new(0)
			af.hips = Vector3.ZERO
			af._personality_layer(float(k) / 60.0, stance, 0, 1.0)
			lo = minf(lo, af.hips.y)
			hi = maxf(hi, af.hips.y)
		ranges[stance] = hi - lo
	_expect(ranges[2] > ranges[1] * 2.0, "personality test: the evasive bounce is %.2f and the defensive %.2f" % [ranges[2], ranges[1]])
	var chest: Array = []
	for tier in [0, 3]:
		var m := 0.0
		for k in range(240):
			var af2 := AnimFighter.new(0)
			af2._personality_layer(float(k) / 60.0, 0, tier, 1.0)
			m = maxf(m, af2.q[AnimRig.index["spine_2"]].angle_to(Quaternion.IDENTITY))
		chest.append(m)
	_expect(chest[1] > chest[0] * 1.15, "personality test: the breath of tier 4 (%.4f) is not deeper than tier 1 (%.4f)" % [chest[1], chest[0]])
	var g := AnimFighter.new(0)
	g._stance_kick(0, 1)
	var up: float = g._rd.om[2]
	var g2 := AnimFighter.new(0)
	g2._stance_kick(1, 0)
	var down: float = g2._rd.om[2]
	_expect(up > 1.0 and down < -1.0, "personality test: the guard kicks are %.2f up and %.2f down" % [up, down])
	var t := AnimFighter.new(0)
	t._turn_t0 = 5.0
	t._turn_dir = 1.0
	t._turn_layer(5.11)
	_expect(t.hips.y < -0.8 and t.q[AnimRig.index["thigh_r"]].angle_to(Quaternion.IDENTITY) > 0.2, "personality test: the turn step does not dip and swing (%.2f)" % t.hips.y)
	var t2 := AnimFighter.new(0)
	t2._turn_t0 = 5.0
	t2._turn_layer(5.3)
	_expect(t2.hips == Vector3.ZERO, "personality test: the turn step runs past its time")
	print("personality test: bounce %.2f evasive against %.2f defensive, breath %.4f tier 4 against %.4f tier 1, guard kicks %.1f up %.1f down, turn dip %.2f" % [ranges[2], ranges[1], chest[1], chest[0], up, down, t.hips.y])


## Unit G: the gait events, the shudder of a nearby impact, the bank.
func _test_flight() -> void:
	_expect(AnimFighter._gait_event(20000.0, 100.0, 300.0) == "burst", "flight test: a hard push from nearly still is not a burst")
	_expect(AnimFighter._gait_event(20000.0, 900.0, 1100.0) == "", "flight test: a run getting faster is a burst")
	_expect(AnimFighter._gait_event(-12000.0, 900.0, 600.0) == "brake", "flight test: a hard slowdown from a run is not a brake")
	_expect(AnimFighter._gait_event(-12000.0, 100.0, 80.0) == "", "flight test: a slow body is braking")
	RenderAnim.ragdoll_enabled = true
	RenderAnim.reduced_motion = false
	var af := AnimFighter.new(0)
	af.on_shock(1.0, 0.8)
	var h := 0.0
	for k in range(30):
		af.hips = Vector3.ZERO
		af._shock_layer(1.0 + float(k) / 60.0)
		h = maxf(h, absf(af.hips.y))
	var late := AnimFighter.new(0)
	late.on_shock(1.0, 0.8)
	late.hips = Vector3.ZERO
	late._shock_layer(2.5)
	_expect(h > 0.5 and late.hips.y == 0.0, "flight test: the shudder is %.2f at its height and %.2f after 1.5 s" % [h, late.hips.y])
	var far := AnimFighter.new(0)
	far.on_shock(1.0, 0.0)
	_expect(far._shock_amp == 0.0, "flight test: an impact of no strength shook him")
	print("flight test: gait events found, the shudder of a nearby impact peaks at %.2f u" % h)


## Unit H: the quality levels switch the layers they list off, and only those, and never touch the simulation.
func _test_quality() -> void:
	RenderAnim.ragdoll_enabled = true
	RenderAnim.set_quality("high")
	for nm in ["ragdoll", "feet", "look", "aim", "personality", "transitions", "defender", "flight", "cloth", "lean"]:
		_expect(RenderAnim.layer(nm), "quality test: layer %s is off at high" % nm)
	RenderAnim.set_quality("medium")
	_expect(not RenderAnim.layer("look") and not RenderAnim.layer("feet") and not RenderAnim.layer("personality") and RenderAnim.layer("ragdoll") and RenderAnim.layer("defender"), "quality test: medium switches the wrong layers")
	RenderAnim.set_quality("low")
	_expect(RenderAnim.layer("ragdoll") and not RenderAnim.layer("cloth") and not RenderAnim.layer("flight"), "quality test: low keeps the ragdoll and drops the cloth and flight layers")
	RenderAnim.set_quality("minimal")
	_expect(not RenderAnim.layer("ragdoll"), "quality test: minimal keeps the ragdoll")
	var hashes: Dictionary = {}
	for lv in ["high", "low", "minimal"]:
		RenderAnim.set_quality(lv)
		_sm(4, {"p1": true, "p2": true})
		var S: SimState = main.host.S
		while main.host.ticks < 600:
			main.frame(DT)
		hashes[lv] = str(SimHash.stateHash(S).gameplay)
	RenderAnim.set_quality("high")
	_expect(hashes.high == hashes.low and hashes.high == hashes.minimal, "quality test: the gameplay hash differs between quality levels (%s)" % str(hashes))
	print("quality test: levels switch their layers, the gameplay hash is the same at high, low and minimal (%s)" % hashes.high)
	# the player's own level, apart from VFX's
	RenderAnim.quality_pref = ""
	_expect(RenderAnim.quality_for(false) == "high" and RenderAnim.quality_for(true) == "low", "quality test: with no setting of its own the level follows VFX (high, low at its lowest)")
	RenderAnim.quality_pref = "minimal"
	_expect(RenderAnim.quality_for(false) == "minimal" and RenderAnim.quality_for(true) == "minimal", "quality test: a level of its own holds whatever VFX is")
	RenderAnim.quality_pref = "nonsense"
	_expect(RenderAnim.quality_for(true) == "low", "quality test: a level that does not exist is no setting")
	RenderAnim.quality_pref = ""


## Unit K: the winner's beats after a KO (stand, survey, then hold or a raised fist by shape) and the KO's fall, on stub fighters
## (position and state only) in a real world.
func _tq_nearest(af: AnimFighter, ids: Array) -> String:
	var best: String = ""
	var bd := 1.0e9
	for id in ids:
		var p: AnimPose = AnimData.pose(id)
		var d := 0.0
		for i in range(AnimRig.N):
			d += af._tq[i].angle_to(p.q[i])
		if d < bd:
			bd = d
			best = id
	return best


func _stub(S: SimState, state: String, st: float, id: String) -> Dictionary:
	return {"state": state, "stateT": st, "slide": 0.0, "stance": 0, "vx": 0.0, "vy": 0.0, "ki": 50.0, "x": S.fighters[0].x, "y": WorldWater.floorAt(S, S.fighters[0].x), "id": id, "tier": 1.0, "beamCharge": null}


func _test_win_ko() -> void:
	RenderAnim.enabled = true
	RenderAnim.ragdoll_enabled = true
	_sm(4, {"p1": true, "p2": true})
	var S: SimState = main.host.S
	for i in range(5):
		main.frame(DT)
	S.game.ko = S.fighters[1]
	var cands: Array = ["win.stand", "win.survey", "emote.victory", "stance.aggressive"]
	var got: Array = []
	for pair in [[1.2, "PROTAGONIST"], [2.5, "PROTAGONIST"], [6.0, "PROTAGONIST"], [6.0, "RIVAL"]]:
		S.game.koT = pair[0]
		var af := AnimFighter.new(0)
		af._target_base(S, _stub(S, "free", 0.0, pair[1]), 5.0)
		got.append(_tq_nearest(af, cands))
	_expect(got == ["win.stand", "win.survey", "win.survey", "emote.victory"], "win test: the winner's beats are %s" % str(got))
	var f2: Dictionary = _stub(S, "down", 0.0, "PROTAGONIST")
	S.game.ko = f2
	var early := AnimFighter.new(0)
	early._target_base(S, f2, 5.0)
	f2.stateT = 0.6
	var late := AnimFighter.new(0)
	late._target_base(S, f2, 5.0)
	var fall: Array = [_tq_nearest(early, ["react.stagger", "down.ko"]), _tq_nearest(late, ["react.stagger", "down.ko"])]
	_expect(fall == ["react.stagger", "down.ko"], "win test: the KO falls %s" % str(fall))
	S.game.ko = null
	print("win test: the winner's beats %s, a KO falls %s" % [str(got), str(fall)])


## The clavicle hunch effector and the socket table: the shoulder goes where it is told on both sides, a baked pose with a hand
## target past the arm's reach carries its shoulder toward it, an authored hunch moves the shoulder of its pose, and the table
## names every limb and region a key set may use.
func _test_hunch() -> void:
	var ix: Dictionary = AnimRig.index
	var gq: Array[Quaternion] = []
	gq.resize(AnimRig.N)
	var gp := PackedVector3Array()
	gp.resize(AnimRig.N)
	var q0: Array[Quaternion] = AnimPose.identity_q()
	AnimPose.fk(q0, Vector3.ZERO, gq, gp)
	var rest: Dictionary = {"r": gp[ix["upper_arm_r"]], "l": gp[ix["upper_arm_l"]]}
	var moved: Array = []
	for sd in ["r", "l"]:
		var lq: Array[Quaternion] = AnimPose.identity_q()
		AnimPose.hunch(lq, sd, 3.0, 2.0)
		AnimPose.fk(lq, Vector3.ZERO, gq, gp)
		var dlt: Vector3 = gp[ix["upper_arm_" + sd]] - rest[sd]
		moved.append(snappedf(dlt.x, 0.1))
		moved.append(snappedf(dlt.y, 0.1))
		_expect(absf(dlt.x - 3.0) < 0.15 and absf(dlt.y - 2.0) < 0.3, "hunch test: the %s shoulder moved by %s, not (3, 2)" % [sd, str(dlt)])
	# a hand target past the arm's reach: the baked shoulder comes toward it, and nothing moves with the hunch off
	var d: Dictionary = {"family": "upright", "hand_r": [45, 60, 5], "hand_l": [0, 30, -10]}
	var on: AnimPose = AnimPose.bake("t_on", d)
	var was: bool = AnimPose.hunch_auto
	AnimPose.hunch_auto = false
	var off: AnimPose = AnimPose.bake("t_off", d)
	AnimPose.hunch_auto = was
	var shx: Array = []
	for pz in [on, off]:
		AnimPose.fk(pz.q, pz.hips, gq, gp)
		shx.append(gp[ix["upper_arm_r"]].x)
	_expect(float(shx[0]) > float(shx[1]) + 1.0, "hunch test: the shoulder reached %.1f with the hunch, %.1f without" % [shx[0], shx[1]])
	# the table names every limb and region the key sets use
	var limbs: Dictionary = AnimData.sockets.get("limbs", {})
	var regs: Dictionary = AnimData.sockets.get("regions", {})
	for k in AnimData.keysets:
		var ks = AnimData.keysets[k]
		if typeof(ks) != TYPE_DICTIONARY or not ks.has("limb"):
			continue
		var lb: String = String(ks.get("limb", "hand_r"))
		_expect(limbs.has(lb.get_slice("_", 0)), "hunch test: key set %s names the limb %s, not in sockets.json" % [k, lb])
		_expect(regs.has(String(ks.get("target", "chest"))), "hunch test: key set %s names the region %s, not in sockets.json" % [k, ks.get("target", "chest")])
	print("hunch test: shoulder moved by %s, the reach hunch brought it %.1f units forward, %d limbs and %d regions in the socket table" % [str(moved), float(shx[0]) - float(shx[1]), limbs.size(), regs.size()])


## Per-fighter tuning against the four shape languages (data/anim/shapes.json): the same blow flinches each shape by its own
## amount (the heavy build least, the sweeping build most in the arms and spine), and every shape has an idle entry.
func _test_shapes() -> void:
	var out: Dictionary = {}
	for key in ["P", "A", "E", "C"]:
		AnimRagdoll.shape_of["T_" + key] = key
		var rd := AnimRagdoll.new()
		rd.set_shape("T_" + key)
		rd.hit(1.0, 0.0, 1.0, 1, 0.0, 0.0)
		var sums: Dictionary = {"head": 0.0, "spine": 0.0, "arms": 0.0, "legs": 0.0}
		for i in range(AnimRagdoll.N):
			var bn: String = String(AnimRig.BONES[AnimRagdoll.bone_a[i]][0])
			var grp: String = "legs"
			if bn.begins_with("head") or bn.begins_with("neck"):
				grp = "head"
			elif bn.begins_with("spine") or bn.begins_with("pelvis"):
				grp = "spine"
			elif bn.begins_with("upper_arm") or bn.begins_with("forearm") or bn.begins_with("clavicle"):
				grp = "arms"
			sums[grp] = float(sums[grp]) + absf(rd.om[i])
		out[key] = sums
		_expect(AnimData.shapes.get(key, {}).has("idle") and AnimData.shapes.get(key, {}).has("hit"), "shape test: no idle and hit entry for shape %s" % key)
		AnimRagdoll.shape_of.erase("T_" + key)
	_expect(float(out["C"].head) < float(out["P"].head) and float(out["C"].head) < float(out["A"].head), "shape test: the heavy build's head does not flinch least (%s)" % str(out))
	_expect(float(out["E"].arms) > float(out["A"].arms) and float(out["E"].arms) > float(out["C"].arms), "shape test: the sweeping build's arms do not flinch most (%s)" % str(out))
	print("shape test: head flinch P %.1f A %.1f E %.1f C %.1f, arms P %.1f A %.1f E %.1f C %.1f" % [out.P.head, out.A.head, out.E.head, out.C.head, out.P.arms, out.A.arms, out.E.arms, out.C.arms])


## The entry layer (parked sequences of poses played by an `entry` beat): a phase with ticks holds that long, the last phase is shown at the end,
## and the first at the start.
func _test_entry() -> void:
	AnimData.entries["t.entry"] = {"phases": [{"pose": "stance.aggressive", "ticks": 3}, {"pose": "move.dash"}, {"pose": "move.brake", "ticks": 3}]}
	var ix: Dictionary = AnimRig.index
	var errs: Array = []
	for pair in [[0.0, "stance.aggressive"], [0.5, "move.dash"], [0.9999, "move.brake"]]:
		var af := AnimFighter.new(0)
		var dur: float = 0.4
		af._entry_layer(0.0, dur, "t.entry", float(pair[0]) * dur, 1.0 / 60.0)
		var pz: AnimPose = AnimData.pose(String(pair[1]))
		var worst: float = 0.0
		for bn in ["upper_arm_r", "thigh_l", "spine_2"]:
			worst = maxf(worst, af.q[ix[bn]].angle_to(pz.q[ix[bn]]))
		errs.append(snappedf(worst, 0.001))
		_expect(worst < 0.05, "entry test: at %.2f of the entry the pose is %.3f rad from %s" % [float(pair[0]), worst, String(pair[1])])
	AnimData.entries.erase("t.entry")
	print("entry test: the entry's start, middle and end are %s rad from their poses" % str(errs))


## World's ground-contact events as the sim sends them (spd, n, k, vn, vt, sina, slope, vx, vy, cause, kind, surface, dur): a bounce starts the bounce
## sequence at a weight by its speed and its surface, a launch off a lip or a crest the launch sequence, a tumble's landing holds the brace until the
## tumble ends, a recovery is the tech flip, and the end of the journey lets the brace go.
func _test_ground() -> void:
	var af := AnimFighter.new(0)
	var G: Dictionary = AnimData.ground
	_expect(not G.is_empty() and AnimData.entries.has("gc.bounce") and AnimData.pose_exists("gc.hold.brace_tumble"), "ground test: the ground data or poses are not loaded")
	af.on_ground_event("bounce", {"actor": 0, "n": 1, "k": 1, "vn": -1800.0, "vt": 900.0, "surface": "rock", "sina": 0.7, "slope": 0.1, "spd": 1500.0}, 1.0)
	_expect(String(af._seq.get("id", "")) == "gc.bounce" and float(af._seq.wt) > 0.99, "ground test: a hard bounce on rock did not start gc.bounce at full weight (%s)" % str(af._seq))
	var af2 := AnimFighter.new(0)
	af2.on_ground_event("bounce", {"actor": 0, "n": 1, "k": 1, "vn": -900.0, "vt": 100.0, "surface": "sand", "sina": 0.5, "slope": 0.0, "spd": 900.0}, 1.0)
	_expect(float(af2._seq.wt) < float(af._seq.wt) - 0.2, "ground test: a soft bounce on sand is not lighter than a hard one on rock (%.2f against %.2f)" % [float(af2._seq.wt), float(af._seq.wt)])
	var af3 := AnimFighter.new(0)
	af3.on_ground_event("left_ground", {"actor": 0, "n": 1, "cause": "bounce", "vx": 100.0, "vy": 800.0, "spd": 800.0}, 1.0)
	_expect(af3._seq.is_empty(), "ground test: leaving the ground by a bounce started a launch sequence")
	af3.on_ground_event("left_ground", {"actor": 0, "n": 1, "cause": "lip", "vx": 900.0, "vy": 500.0, "spd": 1800.0, "slope": -0.7}, 2.0)
	_expect(String(af3._seq.get("id", "")) == "gc.lip_launch", "ground test: a launch off a lip did not start gc.lip_launch")
	af3.on_ground_event("land", {"actor": 0, "n": 1, "kind": "tumble", "surface": "soil", "contacts": 2}, 3.0)
	_expect(af3._gc_hold_t0 >= 0.0 and af3._gc_hold_t1 < 0.0, "ground test: a tumble's landing did not hold the brace")
	af3.on_ground_event("tumble_end", {"actor": 0, "n": 1, "kind": "recover", "contacts": 2}, 4.0)
	_expect(af3._gc_hold_t1 >= 0.0 and String(af3._seq.get("id", "")) == "gc.tech_flip", "ground test: a recovery did not release the brace and flip")
	var af5 := AnimFighter.new(0)
	af5.on_ground_event("land", {"actor": 0, "kind": "tumble", "surface": "soil", "spd": 250.0}, 1.0)
	var firm_w: float = af5._gc_hold_w
	var af6 := AnimFighter.new(0)
	af6.on_ground_event("land", {"actor": 0, "kind": "tumble", "surface": "soil", "spd": 1800.0}, 1.0)
	var loose_w: float = af6._gc_hold_w
	var af7 := AnimFighter.new(0)
	af7._worn = 1.0
	af7.on_ground_event("land", {"actor": 0, "kind": "tumble", "surface": "soil", "spd": 250.0}, 1.0)
	_expect(firm_w > loose_w + 0.2 and af7._gc_hold_w < firm_w - 0.15 and loose_w < 0.5 and firm_w <= 0.85, "ground test: the brace is not firmer when slow and looser when fast or worn (%.2f slow, %.2f fast, %.2f slow and worn)" % [firm_w, loose_w, af7._gc_hold_w])
	var af4 := AnimFighter.new(0)
	af4.on_ground_event("land", {"actor": 0, "kind": "tumble", "surface": "soil"}, 1.0)
	af4.on_ground_event("journey_end", {"actor": 0, "kind": "stop"}, 2.0)
	_expect(af4._gc_hold_t1 >= 0.0, "ground test: the end of the journey left the brace held")
	print("ground test: bounce weights %.2f (rock, hard) and %.2f (sand, soft), the lip launch, the tumble brace (%.2f slow, %.2f fast, %.2f slow and worn) and its release, the tech flip" % [float(af._seq.wt), float(af2._seq.wt), firm_w, loose_w, af7._gc_hold_w])


## The opening (docs/architecture/intro-phase.md): the sim's events on the sim's tick (the match clock is frozen) drive the pose: the fall until the landing, the
## landing sequence, the staredown set and its tension near the clock, reduced motion standing from the start, and clock_start handing the body back.
func _test_intro() -> void:
	AnimData.load_all()
	if AnimData.intro.is_empty() or not AnimData.entries.has("in.land"):
		_expect(false, "intro test: the opening's data is not loaded")
		return
	_sm(4, {"p1": false, "p2": false})
	var S: SimState = main.host.S
	var f = S.fighters[0]
	f.state = "intro"
	var ix: Dictionary = AnimRig.index
	var af := AnimFighter.new(0)
	var evs: Array = []
	for spec in [["intro_start", 0, 0.0], ["entrance_fall", 0, 0.6], ["entrance_land", 36, 0.0], ["staredown_start", 144, 2.6]]:
		var e := SimState.FxEvent.new()
		e.type = String(spec[0])
		e.tick = int(spec[1])
		e.dur = float(spec[2])
		evs.append(e)
		af.on_intro(e.type, float(e.tick) / 60.0, e.dur, "")
	_expect(not af._intro.is_empty() and float(af._intro.land_t) > 0.0, "intro test: the events did not set the opening")
	var errs: Array = []
	for pair in [[20, "in.hold.fall"], [200, "in.hold.set"]]:
		af.q = AnimPose.identity_q()
		S.tick = int(pair[0])
		af._intro_layer(S, f)
		var pz: AnimPose = AnimData.pose(String(pair[1]))
		var worst: float = 0.0
		for bn in ["spine_2", "upper_arm_r", "thigh_l"]:
			worst = maxf(worst, af.q[ix[bn]].angle_to(pz.q[ix[bn]]))
		errs.append(snappedf(worst, 0.001))
		_expect(worst < 0.4, "intro test: at tick %d the pose is %.2f rad from %s" % [int(pair[0]), worst, String(pair[1])])
	# the tension near the clock is the tense pose, and reduced motion stands from the start
	af.q = AnimPose.identity_q()
	S.tick = 285
	af._intro_layer(S, f)
	var tp: AnimPose = AnimData.pose("in.hold.tense")
	_expect(af.q[ix["spine_2"]].angle_to(tp.q[ix["spine_2"]]) < 0.15, "intro test: the pose near the clock is not the tension")
	RenderAnim.reduced_motion = true
	af.q = AnimPose.identity_q()
	S.tick = 20
	af._intro_layer(S, f)
	var sp: AnimPose = AnimData.pose("in.hold.set")
	_expect(af.q[ix["spine_2"]].angle_to(sp.q[ix["spine_2"]]) < 0.05, "intro test: reduced motion did not stand while falling")
	RenderAnim.reduced_motion = false
	af.on_intro("clock_start", 5.0, 0.0, "full")
	_expect(af._intro.is_empty(), "intro test: clock_start did not hand the body back")
	f.state = "free"
	print("intro test: the fall, the set and the tension are %s rad from their poses; reduced motion stands; the clock ends it" % str(errs))


## The opening through the sim's own state and events (a match started with the setup's "intro": true): the mannequin follows the fall, the landing and the
## staredown, the tension is in before the clock, and the clock hands the body back; the gameplay hash is compared in the main loop.
func _test_intro_real() -> void:
	RenderAnim.enabled = true
	# the ground opening: both fighters land. The default match now starts one of them in the air (World's hovering start), which _test_air_arrival reads.
	var hover_was: float = float(WorldPlanet.cfg().get("openingHoverDy", 0.0))
	WorldPlanet.cfg()["openingHoverDy"] = 0.0
	_sm(4, {"p1": false, "p2": false}, {"intro": true})
	var S: SimState = main.host.S
	var ix: Dictionary = AnimRig.index
	# the very first frame, before the first tick's events: both fighters are in the fall pose, not standing
	for j0 in range(2):
		var af0: AnimFighter = RenderAnim.solve(S, S.fighters[j0])
		var pz0: AnimPose = AnimData.pose("in.hold.fall")
		var w0: float = 0.0
		for bn0 in ["spine_2", "upper_arm_r", "thigh_l"]:
			w0 = maxf(w0, af0.q[ix[bn0]].angle_to(pz0.q[ix[bn0]]))
		_expect(S.fighters[j0].state == "intro" and w0 < 0.5, "intro real test: on the first frame fighter %d is %s and %.2f rad from the fall pose" % [j0, S.fighters[j0].state, w0])
	var checks: Array = [[20, 0, "in.hold.fall"], [110, 0, "in.hold.set"], [60, 1, "in.hold.fall"], [270, 0, "in.hold.tense"], [270, 1, "in.hold.tense"]]
	var results: Array = []
	var ci: int = 0
	while main.host.ticks < 300 and ci < checks.size():
		main.frame(DT)
		var ck: Array = checks[ci]
		if S.tick >= int(ck[0]):
			var f = S.fighters[int(ck[1])]
			var af: AnimFighter = RenderAnim.solve(S, f)
			af.socket("foot_l")
			var pz: AnimPose = AnimData.pose(String(ck[2]))
			var worst: float = 0.0
			for bn in ["spine_2", "upper_arm_r", "thigh_l"]:
				worst = maxf(worst, af.q[ix[bn]].angle_to(pz.q[ix[bn]]))
			results.append(snappedf(worst, 0.01))
			_expect(f.state == "intro" and worst < 0.5, "intro real test: at tick %d fighter %d is %s and %.2f rad from %s" % [int(ck[0]), int(ck[1]), f.state, worst, String(ck[2])])
			ci += 1
	_expect(ci == checks.size(), "intro real test: the opening did not reach all its checks (%d of %d)" % [ci, checks.size()])
	for i in range(40):
		main.frame(DT)
	_expect(S.fighters[0].state == "free" and S.fighters[1].state == "free", "intro real test: the fighters are not free after the clock")
	_expect(RenderAnim.fighter(S, S.fighters[0])._intro.is_empty(), "intro real test: the clock did not end the opening in the animator")
	print("intro real test: the animator follows the sim's own opening: %s rad from the fall, set, fall, tension, tension poses" % str(results))
	WorldPlanet.cfg()["openingHoverDy"] = hover_was   # (the sim asks every tick of the entrance, so the pin holds to here)


## The air arrival (docs/animation/air-arrival.md; World's hovering start): on the default match and the highest hover of World's 45 openings the one who starts in the air brakes and stops with no ground landing,
## settles into the air idle facing the rival with no pop, and the other still lands. A first arrival that waits does it in the air idle. With --no-air-arrival the ground landing plays in mid-air (the old look).
func _test_air_arrival() -> void:
	AnimData.load_all()
	if not AnimData.intro.has("air") or not AnimData.pose_exists("in.hold.air_brake"):
		_expect(false, "air arrival: the data or poses are not loaded")
		return
	var out: Array = []
	for c in [["default", 7, 3], ["highest", 3, 2]]:
		var setup: Dictionary = {"planet": int(c[1]), "touch": int(c[2]), "planetGen": 3, "planetSize": "medium", "intro": true}
		var on: Dictionary = _air_play(4, setup, 340)
		RenderAnim.air_arrival = false
		var off: Dictionary = _air_play(4, setup, 340)
		RenderAnim.air_arrival = true
		var nm: String = String(c[0])
		_expect(int(on.slot) >= 0, "air arrival (%s): nobody hovers (World's hovering start is not in this build)" % nm)
		if int(on.slot) < 0:
			continue
		_expect(float(on.brake_err) < 0.3, "air arrival (%s): at the stop the body is %.2f rad from the brake" % [nm, float(on.brake_err)])
		_expect(float(on.low_hips) > -12.0, "air arrival (%s): the hips drop to %.1f in mid-air (the ground landing's crouch; -12 or higher wanted)" % [nm, float(on.low_hips)])
		_expect(float(off.low_hips) < -20.0, "air arrival (%s): switched off, the ground landing does not play in mid-air (hips %.1f), so the row above proves nothing" % [nm, float(off.low_hips)])
		_expect(float(on.idle_err) < 0.2, "air arrival (%s): 40 ticks after the stop the body is %.2f rad from the air idle" % [nm, float(on.idle_err)])
		_expect(float(on.pop) <= 45.0, "air arrival (%s): a bone turns %.1f degrees in one tick (tick %d; 45 at most)" % [nm, float(on.pop), int(on.pop_tick)])
		_expect(bool(on.faces), "air arrival (%s): it does not face the rival" % nm)
		_expect(int(on.viol) == 0, "air arrival (%s): %d joints past a limit (0 wanted)" % [nm, int(on.viol)])
		_expect(float(on.other_hips) < -20.0, "air arrival (%s): the one on the ground no longer lands (hips %.1f)" % [nm, float(on.other_hips)])
		out.append("%s: lifted %.0f, hips %.1f (off %.1f), idle %.2f rad, worst turn %.1f deg" % [nm, float(on.lift), float(on.low_hips), float(off.low_hips), float(on.idle_err), float(on.pop)])
	# a first arrival that waits for the other does so in the air idle (the composer's own openings: the first seed that has one)
	var waited: Dictionary = {}
	for seed in range(1, 21):
		var r: Dictionary = _air_play(seed, {"planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "intro": {"play": true}}, 200)
		if int(r.wait_ticks) > 30:
			waited = r
			waited["seed"] = seed
			break
	_expect(not waited.is_empty(), "air arrival: no opening in seeds 1 to 20 has the hovering fighter waiting, so the wait is untested")
	if not waited.is_empty():
		_expect(float(waited.wait_err) < 0.2, "air arrival: waiting, the body is %.2f rad from the air idle" % float(waited.wait_err))
		_expect(float(waited.pop) <= 45.0, "air arrival (waiting): a bone turns %.1f degrees in one tick (tick %d; 45 at most)" % [float(waited.pop), int(waited.pop_tick)])
		out.append("seed %d waits %d ticks at %.2f rad from the idle" % [int(waited.seed), int(waited.wait_ticks), float(waited.wait_err)])
	print("air arrival: %s" % "; ".join(PackedStringArray(out)))


## One opening played for `n` ticks, read on the fighter who ends in the air: the pose at the stop and 40 ticks on, the lowest hips after the stop, the worst one-tick turn, the wait.
func _air_play(seed: int, setup: Dictionary, n: int) -> Dictionary:
	_sm(seed, {"p1": false, "p2": false}, setup)
	var S: SimState = main.host.S
	var r: Dictionary = {"slot": -1, "lift": 0.0, "brake_err": 9.0, "idle_err": 9.0, "wait_err": 0.0, "wait_ticks": 0, "low_hips": 0.0, "other_hips": 0.0, "pop": 0.0, "pop_tick": 0, "faces": false, "viol": 0}
	var traces: Array = [[], []]
	for t in range(n):
		main.frame(DT)
		for j in range(2):
			var f = S.fighters[j]
			var af: AnimFighter = RenderAnim.solve(S, f)
			var land_t: float = float(af._intro.get("land_t", -1.0)) if not af._intro.is_empty() else -1.0
			traces[j].append({"q": af.q.duplicate(), "hips": af.hips.y, "tick": S.tick, "state": String(f.state), "land": land_t, "viol": AnimJoints.violations(af.q, af._rd.shape_key).size()})
	for j in range(2):
		var f = S.fighters[j]
		if f.y - WorldWater.floorAt(S, f.x) > 40.0:
			r.slot = j
			r.lift = f.y - WorldWater.floorAt(S, f.x)
	if int(r.slot) < 0:
		return r
	var k: int = int(r.slot)
	var idle: AnimPose = AnimData.pose("stance.air")
	var brake: AnimPose = AnimData.pose("in.hold.air_brake")
	var land_tick: int = -1
	for row in traces[k]:
		if float(row.land) >= 0.0:
			land_tick = int(round(float(row.land) * 60.0))
			break
	var prev: Array = []
	for row in traces[k]:
		var tk: int = int(row.tick)
		var shown: bool = land_tick >= 0 and tk >= land_tick - 14   # from the turn-over on; higher up the body is far out of the picture
		if shown and not prev.is_empty():
			for i in range(AnimRig.N):
				var a: float = rad_to_deg(row.q[i].angle_to(prev[i]))
				if a > float(r.pop):
					r.pop = a
					r.pop_tick = tk
		prev = row.q
		r.viol = int(r.viol) + int(row.viol)
		if land_tick >= 0 and tk >= land_tick and tk <= land_tick + 40:
			r.low_hips = minf(float(r.low_hips), float(row.hips))
		if land_tick >= 0 and tk >= land_tick and tk <= land_tick + 1:
			r.brake_err = minf(float(r.brake_err), _air_err(row.q, brake))
		if land_tick >= 0 and tk >= land_tick + 40 and tk <= land_tick + 41:
			r.idle_err = minf(float(r.idle_err), _air_err(row.q, idle))
		if String(row.state) == "waiting":
			r.wait_ticks = int(r.wait_ticks) + 1
			if land_tick >= 0 and tk >= land_tick + 40:
				r.wait_err = maxf(float(r.wait_err), _air_err(row.q, idle))
	for row in traces[1 - k]:
		r.other_hips = minf(float(r.other_hips), float(row.hips))
	var f_k = S.fighters[k]
	r.faces = RenderAnim.fighter(S, f_k).vface == signf(SimWrap.sdx(f_k.x, S.fighters[1 - k].x))
	return r


## How far the legs and the torso are from a pose, in radians (the arms carry the staredown's own beats).
func _air_err(q: Array, p: AnimPose) -> float:
	var worst: float = 0.0
	for bn in ["pelvis", "spine_1", "thigh_l", "thigh_r", "shin_l", "shin_r"]:
		worst = maxf(worst, q[AnimRig.index[bn]].angle_to(p.q[AnimRig.index[bn]]))
	return worst


## The last stand's body cue (docs/architecture/last-stand.md): ready starts the steadying beat of his shape and the held resolve, `expired` slumps him, `used`
## only lets the resolve go; reduced motion plays it at 60%.
func _test_last_stand() -> void:
	AnimData.load_all()
	_expect(not AnimData.last_stand.is_empty() and AnimData.entries.has("ls.ready_a") and AnimData.pose_exists("ls.hold.resolve"), "last stand test: the data or poses are not loaded")
	var got: Array = []
	for pair in [["PROTAGONIST", "ls.ready_p"], ["RIVAL", "ls.ready_a"]]:
		var af := AnimFighter.new(0)
		af._rd.set_shape(String(pair[0]))
		af.on_last_stand("last_stand_ready", 5.0, 20.0, "")
		got.append(String(af._seq.get("id", "")))
		_expect(String(af._seq.get("id", "")) == String(pair[1]) and af._ls_t0 == 5.0, "last stand test: %s plays %s, not %s" % [String(pair[0]), String(af._seq.get("id", "")), String(pair[1])])
		af.on_last_stand("last_stand_end", 9.0, 0.0, "used")
		_expect(af._ls_t1 == 9.0 and String(af._seq.get("id", "")) == String(pair[1]), "last stand test: a used window slumped him or kept the resolve held")
	var ex := AnimFighter.new(0)
	ex.on_last_stand("last_stand_ready", 5.0, 20.0, "")
	ex.on_last_stand("last_stand_end", 25.0, 0.0, "expired")
	_expect(String(ex._seq.get("id", "")) == "ls.slump", "last stand test: an expired window did not slump")
	RenderAnim.reduced_motion = true
	var rd := AnimFighter.new(0)
	rd.on_last_stand("last_stand_ready", 5.0, 20.0, "")
	_expect(float(rd._seq.wt) < 0.7, "last stand test: reduced motion does not soften the beat")
	RenderAnim.reduced_motion = false
	print("last stand test: %s for the two shapes in play, the slump on expiry, reduced motion softer" % str(got))


# ------------------------------------------------------------------ the sections, and their split into parts
## Every section of the check, in the order a whole run does them. This is the only list: a whole run walks it, and `--part=i/n` walks its i-th share of n (shares are stretches of this list,
## balanced by SECONDS below, so a section keeps the neighbours it has in a whole run). A new section is added here and nowhere else; `--parts-selftest` fails when a `_test_` function is
## neither listed, nor called by another function, nor in OFF, and when the parts of any n are not every section exactly once. "matches" stands for one section per seed of `--seeds`; the
## sections after it run with the opening pinned, the drawing on and no style forced, in a part that played no match as in one that did.
const SECTIONS := [
	"_scan_writes",
	"_test_beats",
	"_test_form",
	"_test_hunch",
	"_test_shapes",
	"_test_entry",
	"_test_ground",
	"_test_intro",
	"_test_intro_real",
	"_test_air_arrival",
	"_test_last_stand",
	"matches",
	"_test_wounds",
	"_test_heavy_arm",
	"_test_ragdoll",
	"_test_slope",
	"_test_step_up",
	"_test_hits",
	"_test_weight_aim",
	"_test_defender",
	"_test_personality",
	"_test_flight",
	"_test_quality",
	"_test_win_ko",
	"_test_agency",
	"_test_flight_lead",
	"_test_zip_lead_cap",
	"_test_pair_live",
	"_test_press_styles",
	"_test_flurry_tiers",
	"_test_windups",
	"_test_tier_drives",
	"_test_tell_sinks",
	"_test_many_bodies",
	"_test_march",
	"_test_round10",
	"_test_pieces",
	"_test_arms",
	"_test_pulls",
	"_test_guard",
	"_test_ragdoll_vary",
	"_test_ragdoll_weight",
	"_test_ragdoll_families",
	"_test_ragdoll_oop",
	"_test_air_brake",
	"_test_chain",
	"_test_grapple_c0_c1",
	"_test_charge_cut",
	"_test_grip",
	"_test_recoil",
	"_test_press_ack",
	"_test_beam_shove",
	"_test_snap_poses",
	"_test_charge_plant",
	"_test_charge_held",
	"_test_charge_handin",
	"_test_brawl_charge",
	"_test_brawl_enders",
	"_test_stick_pre",
	"_test_lunge_crouch",
	"_test_locomotion",
	"_test_ground_motion",
	"_test_reactions",
	"_test_air_recover",
	"_test_air_brake_looks",
	"_test_secondary",
	"_test_pop",
	"_test_struggle",
	"_test_beam_hand",
	"_test_grip_feed",
	"_test_grip_throw",
	"_test_tow",
	"_test_shake",
	"_test_incremental_bake",
	"_test_pose_lookup",
	"_test_bake_order",
	"_test_pair_ready",
	"_test_tick_fast",
	"_test_pulled",
	"_test_contact_makeup",
	"_test_horde_poses",
	"_test_horde_carry",
	"_test_horde_strikes",
	"_test_finish_hold",
	"_test_finish_stop",
	"_test_rush_brace",
	"_test_rush_ring",
	"_test_setback_hop",
	"_test_horde_arrive",
	"_test_away_bodies",
	"_test_target_body",
	"_test_pile_posts",
	"_test_pack_reel",
	"_test_flurry_half",
	"_test_grunt_shrug",
	"_test_horde_juggle",
	"_test_pile_charge",
	"_test_tap_raise",
	"_test_held_x_pile",
	"_test_off_feet_no_reel",
	"_test_wall_body",
	"_test_slide_all",
	"_test_slide_roll",
	"_test_slide_proud",
	"_test_slide_tumble",
	"_test_slide_takeoff",
	"_test_slide_rungs",
	"_test_slide_ground",
	"_test_slide_ladder",
	"_test_lead_in",
	"_test_follow_through",
	"_test_solve_carry",
	"_test_bends",
	"_test_styles",
	"_test_medium_wind",
	"_test_energy_reach",
	"_test_free_arm",
	"_test_fix30",
	"_test_plan_limb_same",
	"_test_burst_set",
	"_test_cells",
	"_test_strength_map",
	"_test_depth",
	"_test_body_tint",
	"_test_heave_step",
	"_test_c2_cues",
	"_test_zip_view",
	"_test_riposte",
	"_test_hand_tips",
	"_test_zip",
	"_test_beat_fields",
	"_test_tech_consistency",
	"_test_zip_slice",
	"_test_gestures",
	"_test_flight_loop",
	"_test_flight_blows",
	"_test_fight_view",
	"_test_joints",
	"_test_pieces23",
	"_test_stick_class",
	"_test_beam_aim",
	"_test_held",
	"_test_new_ground",   # World's row on the new ground (the rest of the check is pinned to today's planet)
	"_test_water_stance",   # last: it runs a match with the floor switched on, and what that leaves in the sim's statics is not undone
	"_test_water_stance_globe",   # after it, for the same reason: it too leaves the floor as it found it
]
## `--set=<name>` runs a short list from SECTIONS, in SECTIONS' order (with --part=i/n, the i-th share of the set). "push" is what every push runs in Orb's state, kept to about 6 minutes on this PC (twice that on a CI runner):
## the sections another director's change is likeliest to break. Everything else runs nightly, and whole before any render/anim change is parked. `--parts-selftest` proves every name is a section.
const SETS := {
	"tapraise": ["_test_tap_raise"],
	"posts": ["_test_pile_posts"],
	"sp": ["_test_slide_all", "_test_slide_roll", "_test_slide_proud", "_test_slide_ground", "_test_slide_ladder", "_test_slide_tumble", "_test_slide_takeoff", "_test_slide_rungs"],
	"tow": ["_test_tow"],
	"heldx": ["_test_held_x_pile"],
	"offfeet": ["_test_off_feet_no_reel"],
	"fin": ["_test_finish_hold", "_test_finish_stop"],
	"away": ["_test_away_bodies"],
	"beam": ["_test_struggle", "_test_beam_hand", "_test_beam_aim"],
	"rr": ["_test_rush_ring", "_test_rush_brace"],
	"push": [
		"_test_horde_poses",     # the pack's tells, falls and roof arc: Encounter's phases, World's roof and Simulation's flight slots all land here
		"_test_target_body",     # the body turns and nods to Encounter's target, the part of Pile-On changing most
		"_test_setback_hop",       # a heavy blow's body no longer hops forward when its hold ends: Animation's own, about 60 s
		"_test_rush_ring",        # the poses kept along a lunge for VFX's copies: Animation's own, about 12 s
		"_test_rush_brace",       # the braced stop at the end of a lunge: Animation's own, about 12 s
		"_test_finish_stop",     # the same through Encounter's stop at the blow: DirFinish.holding and held
		"_test_finish_hold",     # the striker's held shape after an aimed finish: Encounter's press cause and land cue
		"_test_horde_strikes",   # a player's blows on the pack from Encounter's throw and timing; a kept-target change broke these staged blows
		"_test_away_bodies",     # an away body gets no work on a tick, and comes back afresh: a few seconds
		"_test_horde_carry",     # a felled body carried to a flight slot: Simulation's and Encounter's slot numbering
		"_test_pack_reel",       # a struck pack body's reels and
		"_test_flurry_half",     # the flurry's half nudge: they sat red in Orb's state after the pack's pace changed, seen only by a whole run (2026-12-15; about 80 s)
		"_test_horde_juggle",    # the broken body's juggle, slam and guard, staged from Encounter's cues
		"_test_pile_charge",     # the charged strike held in Pile-On, on the real sim
		"_test_tap_raise",     # a tapped B's raise from the press
		"_test_held_x_pile",      # Pile-On's held X drawn as one on one's burst, beside a mashed one: a few seconds
		"_test_off_feet_no_reel",  # a pack body knocked off its feet draws the fall, not the reel: a few seconds
		"_test_wall_body",       # a sent body at a building, on the sim's own meeting: Simulation's, World's and Encounter's events
		"_test_charge_plant",    # the planted charge reads the ground; World's well broke it
		"_test_intro_real",      # a real match's opening: World's planet and the game's own scene
		# the rest take under 3 s each, about a minute together: most read data or cues that others edit, and leaving one out saves nothing
		"_scan_writes", "_test_beats", "_test_form", "_test_hunch", "_test_shapes",
		"_test_entry", "_test_ground", "_test_intro", "_test_last_stand", "_test_heavy_arm",
		"_test_slope", "_test_hits", "_test_weight_aim", "_test_defender", "_test_personality",
		"_test_flight", "_test_win_ko", "_test_agency", "_test_flight_lead", "_test_zip_lead_cap",
		"_test_tier_drives", "_test_tell_sinks", "_test_march", "_test_pieces", "_test_arms",
		"_test_guard", "_test_ragdoll_vary", "_test_ragdoll_weight", "_test_ragdoll_families", "_test_ragdoll_oop",
		"_test_chain", "_test_grapple_c0_c1", "_test_charge_cut", "_test_incremental_bake", "_test_pose_lookup",
		"_test_bake_order", "_test_pair_ready", "_test_contact_makeup", "_test_medium_wind", "_test_energy_reach",
		"_test_plan_limb_same", "_test_burst_set", "_test_strength_map", "_test_body_tint", "_test_heave_step",
		"_test_hand_tips", "_test_zip", "_test_beat_fields", "_test_tech_consistency", "_test_zip_slice",
		"_test_flight_blows", "_test_pieces23", "_test_stick_class", "_test_beam_aim", "_test_held",
		"_test_water_stance",
		"_test_new_ground",      # World's row on the planet change's ground: a throw, a slam and a hit at a house, drawn
		"_test_tow",              # the moving pair's hold: hands and spacing, level and tipped; a few seconds
	],
}

## Functions named like a section that no run does, each with why.
const OFF := {}
## Seconds each section took on this PC in Orb's full state, for balancing the parts (a section not here counts DEFAULT_SECONDS, so it still lands in a part). Read them off the "section" lines of a run.
const SECONDS := {
	"_scan_writes": 0, "_test_beats": 0, "_test_form": 0, "_test_hunch": 0, "_test_shapes": 0,
	"_test_entry": 0, "_test_ground": 0, "_test_intro": 2, "_test_intro_real": 5, "_test_air_arrival": 83.8,
	"_test_last_stand": 0, "match:4": 110.8, "match:12345": 127.7, "_test_wounds": 14, "_test_heavy_arm": 0,
	"_test_ragdoll": 44.4, "_test_slope": 2, "_test_step_up": 38.4, "_test_hits": 0, "_test_weight_aim": 0,
	"_test_defender": 0, "_test_personality": 0.1, "_test_flight": 0, "_test_quality": 24.8, "_test_win_ko": 1.9,
	"_test_agency": 1.9, "_test_flight_lead": 1.8, "_test_zip_lead_cap": 1.9, "_test_pair_live": 17.7, "_test_press_styles": 35.3,
	"_test_flurry_tiers": 4.2, "_test_windups": 9.8, "_test_tier_drives": 0, "_test_tell_sinks": 2.6, "_test_many_bodies": 6.6,
	"_test_march": 2.2, "_test_round10": 4, "_test_pieces": 2.5, "_test_arms": 2.3, "_test_pulls": 3,
	"_test_guard": 0.1, "_test_ragdoll_vary": 0, "_test_ragdoll_weight": 0, "_test_ragdoll_families": 0.1, "_test_ragdoll_oop": 0,
	"_test_air_brake": 3.9, "_test_chain": 2, "_test_grapple_c0_c1": 1.9, "_test_charge_cut": 1.9, "_test_grip": 76.5,
	"_test_recoil": 66.2, "_test_horde_juggle": 57.0, "_test_pile_charge": 60.0, "_test_held_x_pile": 20.0, "_test_off_feet_no_reel": 20.0, "_test_wall_body": 30.0, "_test_slide_proud": 20.0, "_test_slide_ground": 15.0, "_test_slide_ladder": 12.0, "_test_slide_tumble": 8.0, "_test_slide_takeoff": 8.0, "_test_slide_rungs": 10.0, "_test_press_ack": 27.7, "_test_beam_shove": 15.7, "_test_snap_poses": 92.9, "_test_charge_plant": 10.1, "_test_charge_held": 60.0, "_test_charge_handin": 10.0,
	"_test_brawl_charge": 5.5, "_test_brawl_enders": 9.5, "_test_stick_pre": 36.7, "_test_lunge_crouch": 33.1, "_test_locomotion": 10.1,
	"_test_ground_motion": 54, "_test_reactions": 17.8, "_test_air_recover": 24, "_test_air_brake_looks": 12.1, "_test_secondary": 8.2,
	"_test_pop": 41.2, "_test_struggle": 27.3, "_test_grip_feed": 3.8, "_test_grip_throw": 21.1, "_test_tow": 28.0, "_test_shake": 17.5,
	"_test_incremental_bake": 0, "_test_pose_lookup": 0.1, "_test_bake_order": 0, "_test_pair_ready": 0.1, "_test_tick_fast": 26.5,
	"_test_pulled": 21.1, "_test_contact_makeup": 2, "_test_horde_poses": 100.4, "_test_horde_carry": 28.8, "_test_horde_strikes": 59.4, "_test_finish_hold": 30.0, "_test_finish_stop": 50.0, "_test_rush_brace": 12, "_test_rush_ring": 12, "_test_setback_hop": 60,
	"_test_horde_arrive": 12.3, "_test_away_bodies": 8.0, "_test_target_body": 66.2, "_test_pile_posts": 40.0, "_test_pack_reel": 30.6, "_test_flurry_half": 51.4, "_test_grunt_shrug": 47.7,
	"_test_lead_in": 3.9, "_test_follow_through": 3, "_test_solve_carry": 3.1, "_test_bends": 4.4, "_test_styles": 4.3,
	"_test_medium_wind": 2.4, "_test_energy_reach": 2.6, "_test_free_arm": 3.5, "_test_fix30": 3.7, "_test_plan_limb_same": 0.6,
	"_test_burst_set": 2.3, "_test_cells": 37.7, "_test_strength_map": 2, "_test_depth": 5.5, "_test_body_tint": 0,
	"_test_heave_step": 2.6, "_test_c2_cues": 4, "_test_zip_view": 41.3, "_test_riposte": 3.3, "_test_hand_tips": 2.2,
	"_test_zip": 2.6, "_test_beat_fields": 2.7, "_test_tech_consistency": 2.2, "_test_zip_slice": 2.9, "_test_gestures": 3.2,
	"_test_flight_loop": 19.2, "_test_flight_blows": 2.7, "_test_fight_view": 6.7, "_test_joints": 21.3, "_test_pieces23": 2.2,
	"_test_stick_class": 2.8, "_test_beam_aim": 2, "_test_held": 0, "_test_water_stance": 1.2, "_test_water_stance_globe": 10.9,
}
const DEFAULT_SECONDS := 4.0

## One seed's real match, drawn off and in the three styles (the hashes are compared, so the four stay together).
func _match_section(seed: int) -> void:
	var hashes: Dictionary = {}
	for mode in ["off", "mix", "snappy", "fluid"]:
		RenderAnim.enabled = mode != "off"
		RenderAnim.style_override = mode if (mode == "snappy" or mode == "fluid") else ""
		RenderAnim.solve_usec = 0
		RenderAnim.solve_count = 0
		_sm(seed, {"p1": true, "p2": true})
		var S: SimState = main.host.S
		while main.host.ticks < max_ticks and not (S.game.ko != null and S.game.koT > 3.0):
			main.frame(DT)
		hashes[mode] = str(SimHash.stateHash(S).gameplay)
		if mode == "off":
			continue
		var frames := 0
		var cerr := 0.0
		var parts := 0
		var nan := 0
		var ikf := 0
		var gmax := 0.0
		var gsum := 0.0
		var gn := 0
		var flips := 0
		var gl: Array = []
		var far := 0
		var blows := 0
		var rdt := 0
		var rdu := 0
		var catches := 0
		var vars: Dictionary = {}
		var ksets: Dictionary = {}
		var s3n: int = 0
		var lsn: int = 0
		var late := 0
		var supers := 0
		var cstyle: String = ""
		for id in RenderAnim._fighters:
			var d: Dictionary = RenderAnim._fighters[id].debug
			supers += int(d.get("press_n", {}).get("super", 0))
			frames += int(d.contact_frames)
			if float(d.contact_err_max) > cerr:
				cstyle = String(d.get("contact_err_info", "")).get_slice(" ", 1)   # the press style of the blow with the largest error
			cerr = maxf(cerr, float(d.contact_err_max))
			parts += int(d.parts)
			nan += int(d.nan)
			ikf += int(d.ik_frames)
			gmax = maxf(gmax, float(d.gap_max))
			gsum += float(d.gap_sum)
			gn += int(d.gap_n)
			flips += int(d.face_flips)
			blows += int(d.blows)
			rdt += int(d.rd_ticks)
			rdu += int(d.rd_usec)
			catches += int(d.catches)
			s3n += int(d.get("step3", 0))
			lsn += int(d.get("last_stand", 0))
			for kk in d.get("keysets", {}):
				ksets[kk] = int(ksets.get(kk, 0)) + int(d.keysets[kk])
			for vk in d.variants:
				vars[vk] = int(vars.get(vk, 0)) + int(d.variants[vk])
			late += int(d.late)
			if mode == "mix":
				for ln in d.late_notes:
					print("    late: seed %d %s" % [seed, ln])
			for gi in range(0, d.gaps.size(), 2):
				if float(d.gaps[gi + 1]) <= 0.0:
					gl.append(float(d.gaps[gi]))
				else:
					far += 1
			if mode == "mix":
				for nt in d.notes:
					print("    short: seed %d %s" % [seed, nt])
		_expect(nan == 0, "seed %d %s: %d NaN rotations" % [seed, mode, nan])
		_expect(frames > 0, "seed %d %s: no blow reached its contact frame (%d part frames)" % [seed, mode, parts])
		# the press styles' own body at the contact tick (a mashed blow twists the spine, up to the data's cap of 0.08 rad on spine_1 and spine_2, measured on every real seed) is not an error: the limit is that cap plus a margin
		var c_lim: float = 0.1 if RenderAnim.press_styles else 0.02
		if RenderAnim.press_styles and supers > 0:
			c_lim = 0.2   # the super row's own body at the contact: a stretch of the spine of 0.34 (the tier's blow), which is the style and not an error
		if cstyle == "burst":
			c_lim = maxf(c_lim, float(AnimData.press.get("styles", {}).get("burst", {}).get("twist", 0.08)) * 1.25)   # a flurry's blow carries the burst's own body twist (press_styles.json burst.twist 0.16, on spine_1 and spine_2), the style and not an error; a seed whose fight has a 3-blow flurry (Orb's state: beam_trial with ballistic_shots) reads 0.150
		_expect(cerr < c_lim, "seed %d %s: the pose on a contact frame is %.4f rad from the contact key (limit %.2f)" % [seed, mode, cerr, c_lim])
		gl.sort()
		var gworst: float = gl.back() if gl.size() > 0 else 0.0
		_expect(ikf > 0 and gl.size() > 0, "seed %d %s: the contact solve never ran (%d IK frames, %d reachable contacts)" % [seed, mode, ikf, gl.size()])
		# measured on the plane (the side-on view cannot show a few units of depth). 3 units, not 1: the limit-respecting solve (the pulled-frames patch) stops an arm raised to the head at its shoulder's range, 2.4 units short at worst on the real seeds (seed 12345 tick 2509: 5.0 as a three-dimensional gap)
		_expect(gworst < 3.0, "seed %d %s: a blow within reach ends %.2f units short of the defender (3 allowed)" % [seed, mode, gworst])
		report.runs.append({"seed": seed, "mode": mode, "contact_err_max": cerr, "contact_gap_worst": gworst, "contacts_within_reach": gl.size(), "contacts_beyond_reach": far, "solve_us": float(RenderAnim.solve_usec) / maxf(1.0, RenderAnim.solve_count), "late_blows": late, "blows": blows, "catches": catches})
		print("  contact solve: %d IK frames, %d contacts within reach (worst gap %.2f units), %d beyond reach (the sim put the fighters farther apart than the arm, lunge and step-in reach), %d facing flips" % [ikf, gl.size(), gworst, far, flips])
		print("  base variants played: %s" % [vars])
		if mode == "mix":
			print("  key sets played: %s" % [ksets])
			if RenderAnim.step3_cues:
				print("  step 3 cue sequences played: %d, last stand cues: %d" % [s3n, lsn])
		print("  ragdoll step: %.1f us a tick a fighter (%d ticks), %d contact catches smeared" % [float(rdu) / maxf(1.0, rdt), rdt, catches])
		print("  blows: %d, announced under 4 ticks ahead (no wind-up possible): %d" % [blows, late])
		print("seed %d %s: %d ticks, %d part frames, %d contact frames, worst contact error %.5f rad, solve %.1f us each (%d solves), hash %s" % [seed, mode, main.host.ticks, parts, frames, cerr, float(RenderAnim.solve_usec) / maxf(1.0, RenderAnim.solve_count), RenderAnim.solve_count, hashes[mode]])
	_expect(hashes["off"] == hashes["snappy"] and hashes["off"] == hashes["fluid"] and hashes["off"] == hashes["mix"], "seed %d: the gameplay hash differs with the mannequin (off %s, mix %s, snappy %s, fluid %s)" % [seed, hashes["off"], hashes["mix"], hashes["snappy"], hashes["fluid"]])


## The sections of this run in order: SECTIONS with "matches" opened into one "match:<seed>" a seed.
func _sections() -> Array:
	var out: Array = []
	for n in SECTIONS:
		if n == "matches":
			for seed in seeds:
				out.append("match:%d" % int(seed))
		else:
			out.append(n)
	return out


## `all` cut into n stretches whose longest is as short as it can be, by `seconds`. A stretch is never empty while there are sections left for it.
static func _partition(all: Array, seconds: Dictionary, n: int) -> Array:
	var w: Array = []
	for nm in all:
		w.append(float(seconds.get(nm, DEFAULT_SECONDS)))
	var lo: float = 0.0
	var hi: float = 0.0
	for x in w:
		lo = maxf(lo, x)
		hi += x
	for it in range(50):   # the smallest longest-stretch that n stretches can hold
		var mid: float = (lo + hi) * 0.5
		var used: int = 1
		var acc: float = 0.0
		for x in w:
			if acc + x > mid:
				used += 1
				acc = 0.0
			acc += x
		if used > n:
			lo = mid
		else:
			hi = mid
	var out: Array = []
	var cur: Array = []
	var sum: float = 0.0
	for k in range(all.size()):
		var parts_left: int = n - out.size() - 1   # stretches still to open after this one
		if not cur.is_empty() and parts_left > 0 and (sum + float(w[k]) > hi or all.size() - k <= parts_left):
			out.append(cur)
			cur = []
			sum = 0.0
		cur.append(all[k])
		sum += float(w[k])
	out.append(cur)
	while out.size() < n:
		out.append([])
	return out


## What is wrong with a split of `all`: a section left out, done twice, out of order, or a part with nothing while there was enough for all.
static func _split_problems(all: Array, split: Array) -> Array:
	var bad: Array = []
	var seen: Array = []
	for part in split:
		if part.is_empty() and split.size() <= all.size():
			bad.append("a part is empty")
		seen.append_array(part)
	for nm in all:
		var c: int = seen.count(nm)
		if c != 1:
			bad.append("%s is in the parts %d times" % [nm, c])
	if bad.is_empty() and seen != all:
		bad.append("the parts do not keep the list's order")
	return bad


## What is wrong with a named set: empty, or a name that is no section, or named twice.
static func _set_problems(all: Array, names: Array) -> Array:
	var bad: Array = []
	if names.is_empty():
		bad.append("is empty")
	for nm in names:
		if not all.has(nm):
			bad.append("names %s, which is no section" % nm)
		if names.count(nm) > 1:
			bad.append("names %s twice" % nm)
	return bad


## `--parts-selftest`: no match, no scene. The list against this file's own functions, then every split from 1 to 8 parts, then the splitter's check on splits broken on purpose.
func _parts_selftest() -> void:
	var bad: Array = []
	var all: Array = _sections()
	var src: String = FileAccess.get_file_as_string((get_script() as Script).resource_path)
	var re := RegEx.new()
	re.compile("(?m)^(?:static )?func (_test_\\w+)\\(")
	var defined: Array = []
	for m in re.search_all(src):
		defined.append(m.get_string(1))
	var code: String = ""
	for line in src.split("\n"):
		if not line.strip_edges().begins_with("#"):
			code += line.get_slice("  #", 0) + "\n"
	for nm in defined:
		var use := RegEx.new()
		use.compile("(?<![\\w.])%s\\s*\\(" % nm)
		var called: bool = use.search_all(code).size() > 1   # the definition is one
		if not all.has(nm) and not called and not OFF.has(nm):
			bad.append("%s is in no list: add it to SECTIONS, or to OFF with why" % nm)
		if OFF.has(nm) and all.has(nm):
			bad.append("%s is both a section and OFF" % nm)
	for nm in all:
		if all.count(nm) > 1:
			bad.append("%s is listed %d times" % [nm, all.count(nm)])
		if not nm.begins_with("match:") and not has_method(nm):
			bad.append("%s is listed and is not a function here" % nm)
	if defined.size() < 100 or all.size() < 100:
		bad.append("read %d test functions and %d sections: the list or the file was not read" % [defined.size(), all.size()])
	for n in range(1, 9):
		for pr in _split_problems(all, _partition(all, SECONDS, n)):
			bad.append("%d parts: %s" % [n, pr])
	var three: Array = _partition(all, SECONDS, 3)
	var dropped: Array = three.duplicate(true)
	dropped[1].pop_back()
	var doubled: Array = three.duplicate(true)
	doubled[2].append(all[0])
	var swapped: Array = [three[1], three[0], three[2]]
	for broken in [dropped, doubled, swapped, [all, [], []]]:
		if _split_problems(all, broken).is_empty():
			bad.append("a split broken on purpose passed")
	for n in range(3, 7):   # what each way of cutting it costs, by SECONDS (this PC; a CI runner takes about twice as long)
		var row: PackedStringArray = []
		for part in _partition(all, SECONDS, n):
			var est: float = 0.0
			for nm in part:
				est += float(SECONDS.get(nm, DEFAULT_SECONDS))
			row.append("%.0f" % est)
		print("%d parts: %s s" % [n, ", ".join(row)])
	for sn in SETS:
		for pr in _set_problems(all, SETS[sn]):
			bad.append("set %s %s" % [sn, pr])
		var secs: float = 0.0
		for nm in SETS[sn]:
			secs += float(SECONDS.get(nm, DEFAULT_SECONDS))
		print("set %s: %d sections, about %.0f s here" % [sn, SETS[sn].size(), secs])
	for broken in [[], ["_test_no_such"], [all[0], all[0]]]:
		if _set_problems(all, broken).is_empty():
			bad.append("a set broken on purpose passed")
	for b in bad:
		print("FAIL  " + String(b))
	print("ANIM PARTS: %d failed" % bad.size())
	quit(0 if bad.is_empty() else 1)


func _run() -> void:
	await process_frame
	AnimData.load_all()
	WorldPin.oldPlanet()   # World's pin (EP, 27 December): this check's stages are at fixed places on today's planet; _test_new_ground is its row on the new ground
	var all: Array = _sections()
	var mine: Array = all if part_n == 0 else _partition(all, SECONDS, part_n)[part_i - 1]
	if set_name != "":
		var in_set: Array = all.filter(func(nm): return SETS[set_name].has(nm))
		if in_set.size() != SETS[set_name].size():
			fails.append("set %s names %d sections and %d are in this run (--seeds?)" % [set_name, SETS[set_name].size(), in_set.size()])
		mine = in_set if part_n == 0 else _partition(in_set, SECONDS, part_n)[part_i - 1]   # --part: that share of the set
	var first_match: int = SECTIONS.find("matches")
	var in_matches: bool = false
	var pinned: bool = false
	var t_all: int = Time.get_ticks_msec()
	for nm in mine:
		var t0: int = Time.get_ticks_msec()
		var c0: int = checks
		if not in_matches and all.find(nm) >= first_match:
			in_matches = true
			RenderAnim.debug_checks = true   # set once, as a whole run sets it
		if nm.begins_with("match:"):
			_match_section(int(nm.get_slice(":", 1)))
		else:
			if all.find(nm) >= first_match + seeds.size() and not pinned:
				pinned = true
				_pin_opening()   # from here on bodies are staged by hand (see _pin_opening)
				RenderAnim.enabled = true
				RenderAnim.style_override = ""   # as _test_wounds, the first of them, leaves it
			await Callable(self, nm).call()
		var secs: float = float(Time.get_ticks_msec() - t0) / 1000.0
		print("section %s: %.1f s, %d checks" % [nm, secs, checks - c0])
		report.sections.append({"name": nm, "s": secs, "checks": checks - c0})
	RenderAnim.enabled = true
	RenderAnim.style_override = ""
	RenderAnim.debug_checks = false
	var label: String = "" if part_n == 0 else " PART %d OF %d" % [part_i, part_n]
	if set_name != "":
		label = " SET " + set_name.to_upper()
	if mine.is_empty() or checks == 0:
		fails.append("nothing was checked (%d sections, %d checks)" % [mine.size(), checks])
	print("Anim check%s  %d sections of %d, %d checks, %.0f s" % [label.to_lower(), mine.size(), all.size(), checks, float(Time.get_ticks_msec() - t_all) / 1000.0])
	if report_out != "":
		report["checks"] = checks
		report["failures"] = fails
		var rf := FileAccess.open(report_out, FileAccess.WRITE)
		rf.store_string(JSON.stringify(report))
		rf.close()
	if fails.is_empty():
		print("\nanim check passed")
	else:
		for f in fails.slice(0, 20):
			print("FAIL  " + f)
		print("\nanim check FAILED (%d)" % fails.size())
	print("ANIM CHECK%s: %d failed" % [label, fails.size()])
	quit(0 if fails.is_empty() else 1)


## The right stick's class (docs/animation/stick-class.md): nine pieces a fighter in `protag13` and `rival10` (a quick and a charged blow for up, down, toward and away, and an air spike), each findable by the beat's
## `piece` (`named`: in no pick list, so no other blow's look changes) and drawn through the real solve. A charged piece's chamber is the charge stance of its direction (the held layer draws it while the stick is
## out), so the four chambers of a fighter have to read apart without a marker; Legal's lines hold (zip-screen.md): a dropping blow is lowered at once and never held, a palm rise stays an open hand with the feet down.
const STICK_CLASS := {
	"protagonist": {"pre": "pz.", "quick": ["flick_rise", "scythe_sweep", "heel_thrust", "wheel_blade"], "charged": ["lifting_heave", "plunge_blade", "drive_palm", "turning_edge"], "air": "spike_heel", "drops": ["plunge_blade", "spike_heel"], "palm_rises": ["flick_rise", "lifting_heave"], "held_open": ["lifting_heave", "drive_palm"]},
	"antihero": {"pre": "rz.", "quick": ["lift_fist", "skid_kick", "short_ram", "swing_plate"], "charged": ["knee_launch", "hammer_drop", "plate_ram", "swing_elbow"], "air": "spike_knee", "drops": ["hammer_drop", "spike_knee"], "palm_rises": [], "held_open": []},
}
const STICK_WAVE := {"protagonist": "protag13", "antihero": "rival10"}


func _stick_chamber_vec(sk: Dictionary) -> Array:
	var hr: Array = sk.get("hand_r", [0, 0, 0])
	var hl: Array = sk.get("hand_l", [0, 0, 0])
	var hp: Array = sk.get("hips", [0, 0, 0])
	var sp: Dictionary = sk.get("spine", {})
	var fr: Array = sk.get("foot_r", [0, 0, 0])
	var fl: Array = sk.get("foot_l", [0, 0, 0])
	return [float(hp[1]) * 1.5, float(hr[0]) * 0.6, float(hr[1]) * 0.6, float(hl[0]) * 0.6, float(sp.get("twist", 0.0)) * 0.5, float(sk.get("hip_twist", 0.0)) * 0.5, float(sk.get("lean", 0.0)) * 0.6, absf(float(fl[0]) - float(fr[0])) * 0.5]


func _test_stick_class() -> void:
	AnimData.load_every_wave()
	var unresolved: Array = []
	var in_picks: Array = []
	var count: int = 0
	var bad_data: Array = []
	var apart: Array = []
	var extremes: Array = []
	var palms: Array = []
	var held_up: Array = []
	var open_hands: Array = []
	var head_hits: Array = []
	var back_wide: Array = []
	var held_hands: Array = []
	for who in STICK_CLASS:
		var sc: Dictionary = STICK_CLASS[who]
		var pre: String = sc.pre
		var key: String = String(AnimData.ensure_fighter("PROTAGONIST" if who == "protagonist" else "RIVAL"))
		var names: Array = []
		names.append_array(sc.quick)
		names.append_array(sc.charged)
		names.append(sc.air)
		for nm in names:
			count += 1
			if AnimData.resolve_strike(key, "strike." + String(nm)) != pre + String(nm):
				unresolved.append("%s %s" % [who, nm])
			if AnimData.pair_lists[key].light.has(pre + String(nm)) or AnimData.pair_lists[key].heavy.has(pre + String(nm)):
				in_picks.append("%s %s" % [who, nm])
		# the class's timing on the manifest rows (rulings section 2): a quick blow and the spike have the 7-tick wind-up (a light; it was 10: windTicks 7), a charged release is the 4-tick blow out of the held chamber (a heavy)
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/waves/%s.manifest.json" % STICK_WAVE[who]))
		var rows: Dictionary = {}
		for r in man.get("strikes", []):
			rows[String(r.id)] = r
		for nm in names:
			var r: Dictionary = rows.get(pre + String(nm), {})
			if String(r.get("target", "")) == "head":
				head_hits.append("%s %s" % [who, nm])   # Legal RL-218: a head-target blow lands on the torso or on a downed foe's ground, so none of the class aims at the head
			var charged: bool = sc.charged.has(nm)
			if r.is_empty() or not bool(r.get("named", false)) or int(r.ticks.load) != (4 if charged else 7) or String(r.weight) != ("heavy" if charged else "light"):
				bad_data.append("%s %s" % [who, nm])
		# the four charge stances read apart: no two are alike, and each direction has its own extreme (up the lowest hips, down the highest hand, away the widest wind of the spine)
		var vecs: Array = []
		var raws: Array = []
		for nm in sc.charged:
			var sk: Dictionary = AnimData.raw.get(pre + String(nm) + ".chamber", {})
			raws.append(sk)
			vecs.append(_stick_chamber_vec(sk))
		var minpair: float = 1.0e9
		for i in range(4):
			for j in range(i + 1, 4):
				var d2: float = 0.0
				for c in range(vecs[i].size()):
					d2 += pow(float(vecs[i][c]) - float(vecs[j][c]), 2.0)
				minpair = minf(minpair, sqrt(d2))
		if minpair < 16.0:
			apart.append("%s: the two nearest charge stances are %.1f apart" % [who, minpair])
		var low_i: int = 0
		var hi_i: int = 0
		var tw_i: int = 0
		for i in range(1, 4):
			if float(raws[i].get("hips", [0, 0, 0])[1]) < float(raws[low_i].get("hips", [0, 0, 0])[1]):
				low_i = i
			if float(raws[i].get("hand_r", [0, 0, 0])[1]) > float(raws[hi_i].get("hand_r", [0, 0, 0])[1]):
				hi_i = i
			if absf(float(raws[i].get("spine", {}).get("twist", 0.0))) > absf(float(raws[tw_i].get("spine", {}).get("twist", 0.0))):
				tw_i = i
		if low_i != 0 or hi_i != 1 or tw_i != 3:
			extremes.append("%s: lowest hips %d, highest hand %d, widest spine %d (want 0, 1, 3)" % [who, low_i, hi_i, tw_i])
		# a charged chamber is a held pose (a charge can be held for 68 ticks): no hand above 76, an arm cocked and never straight up (Legal zip-screen section 4); the held palms are open hands with the feet down
		for nm in sc.charged:
			var ck: Dictionary = AnimData.raw.get(pre + String(nm) + ".chamber", {})
			for hk in ["hand_r", "hand_l"]:
				if float(ck.get(hk, [0, 0, 0])[1]) > 76.0:
					held_up.append("%s%s.chamber: %s at %.0f" % [pre, nm, hk, float(ck[hk][1])])
			if sc.held_open.has(nm):
				var hh: Dictionary = ck.get("hands", {})
				if String(hh.get("r", "open")) != "open" or String(hh.get("l", "open")) != "open" or float(ck.get("foot_r", [0, 0, 0])[1]) > 5.0 or float(ck.get("foot_l", [0, 0, 0])[1]) > 5.0:
					held_hands.append("%s%s.chamber" % [pre, nm])
		# Legal RL-218: the Anti-hero's hands are closed fists in every pose of his wave and of his beam poses (no open hand to read as a palm); the behind-him cast keeps both hands under 32 out to the side (h02)
		if who == "antihero":
			for pid in AnimData.raw:
				if String(pid).begins_with("rz.") or (String(pid).begins_with("bn.hold.") and String(pid).ends_with("_antihero")):
					var hs2: Dictionary = AnimData.raw[pid].get("hands", {})
					if String(hs2.get("r", "open")) == "open" or String(hs2.get("l", "open")) == "open":
						open_hands.append(String(pid))
		var bk: Dictionary = AnimData.raw.get("bn.hold.fire_back_" + who, {})
		if bk.is_empty() or absf(float(bk.get("hand_r", [0, 0, 99])[2])) >= 32.0 or absf(float(bk.get("hand_l", [0, 0, 99])[2])) >= 32.0:
			back_wide.append("bn.hold.fire_back_" + String(who))
		# a palm rise stays an open hand with both feet down in every key
		for nm in sc.palm_rises:
			for role in ["chamber", "contact", "follow"]:
				var pk: Dictionary = AnimData.raw.get(pre + String(nm) + "." + role, {})
				var hs: Dictionary = pk.get("hands", {})
				var fr: Array = pk.get("foot_r", [0, 0, 0])
				var fl: Array = pk.get("foot_l", [0, 0, 0])
				if pk.is_empty() or String(hs.get("r", "open")) != "open" or String(hs.get("l", "open")) != "open" or float(fr[1]) > 5.0 or float(fl[1]) > 5.0:
					palms.append("%s.%s.%s" % [pre, nm, role])
	_expect(count == 18 and unresolved.is_empty(), "stick class: all 18 pieces resolve to their own key sets (%d checked; not: %s)" % [count, str(unresolved.slice(0, 4))])
	_expect(in_picks.is_empty(), "stick class: none is in a fighter's pick list, so no other blow's look changes (%s)" % str(in_picks.slice(0, 4)))
	_expect(bad_data.is_empty(), "stick class: each manifest row is named, a quick blow and the spike light with the 10-tick wind-up, a charged one heavy with the 4-tick release (not: %s)" % str(bad_data.slice(0, 4)))
	_expect(apart.is_empty() and extremes.is_empty(), "stick class: the four charge stances of a fighter read apart without a marker (%s %s)" % [str(apart), str(extremes)])
	_expect(open_hands.is_empty() and head_hits.is_empty() and back_wide.is_empty(), "stick class: Legal RL-218: the Anti-hero has no open hand in his wave or beam poses (%s), no piece aims at the head (%s), the behind-him cast keeps both hands under 32 out to the side (%s)" % [str(open_hands.slice(0, 3)), str(head_hits), str(back_wide)])
	_expect(held_up.is_empty(), "stick class: no charge stance has a hand above 76, an arm is cocked and never held straight up (not: %s)" % str(held_up.slice(0, 3)))
	_expect(held_hands.is_empty(), "stick class: the held palms of lifting_heave and drive_palm are open hands with the feet down (not: %s)" % str(held_hands.slice(0, 3)))
	_expect(palms.is_empty(), "stick class: the palm rises are open hands with both feet down in every key (not: %s)" % str(palms.slice(0, 3)))
	# through the real solve: one contact each, no NaN, nothing past a limit on screen; a dropping blow lowers at once (a hand at 76 or lower six ticks after the contact, 80 after)
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var press_was: bool = RenderAnim.press_styles
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.press_styles = true
	RenderAnim.ground_feet = false
	_tier_damage = true
	var bad_run: Array = []
	var held: Array = []
	var worst_hand: float = 0.0
	for who in STICK_CLASS:
		var sc: Dictionary = STICK_CLASS[who]
		var names2: Array = []
		names2.append_array(sc.quick)
		names2.append_array(sc.charged)
		names2.append(sc.air)
		for nm in names2:
			var r: Dictionary = _tier_scene(S, who, "speed", [nm], [30], {}, "heavy" if sc.charged.has(nm) else "light")
			if int(r.frames) != 1 or int(r.nan) != 0 or int(r.screen) != 0:
				bad_run.append("%s %s: %d of 1 contacts, %d NaN, %d past a limit on screen" % [who, nm, int(r.frames), int(r.nan), int(r.screen)])
			if sc.drops.has(nm) and not String(nm).begins_with("spike"):
				for tr in r.get("trace", []):
					if int(tr.dt) >= 6:
						for hk in ["abs_hand_r", "abs_hand_l"]:
							var hy: float = float(tr[hk])
							worst_hand = maxf(worst_hand, hy)
							if hy > (76.0 if int(tr.dt) == 6 else 80.0):
								held.append("%s %s: a hand is at %.0f %d ticks after the contact" % [who, nm, hy, int(tr.dt)])
	RenderAnim.press_styles = press_was
	RenderAnim.ground_feet = ground_was
	S.dirS.ex = null
	# the stances still read apart after a long hold: a held medium (the stick's blow is one) sinks and winds toward one shared body from tick 10 (press_styles `hold`), and a stick piece takes only its
	# `hold_w` of that coil, so the four directions keep their own bodies for the 68 ticks a charge can last
	var coil: Dictionary = AnimData.press.get("styles", {}).get("medium", {}).get("hold", {})
	var held_far: Array = []
	var far_note: Array = []
	for who in STICK_CLASS:
		var sc3: Dictionary = STICK_CLASS[who]
		S.fighters[0].id = "PROTAGONIST" if who == "protagonist" else "RIVAL"
		RenderAnim._fighters.clear()
		AnimData.ensure_fighter(String(S.fighters[0].id))
		var afh: AnimFighter = RenderAnim.fighter(S, S.fighters[0])
		var before: Array = []
		var after: Array = []
		var shared: Array = []
		for nm in sc3.charged:
			var kid: String = String(sc3.pre) + String(nm)
			for variant in [0, 1, 2]:
				afh._set_pose(AnimData.pose(kid + ".chamber"))
				if variant == 1:
					afh._hold_coil(coil, 60.0, 200.0, -1.0, S.T, float(AnimData.keysets[kid].get("hold_w", 1.0)))
				elif variant == 2:
					afh._hold_coil(coil, 60.0, 200.0, -1.0, S.T, 1.0)
				var snap: Dictionary = {"q": afh.q.duplicate(), "h": afh.hips}
				(before if variant == 0 else (after if variant == 1 else shared)).append(snap)
		var dmin: Array = [1.0e9, 1.0e9, 1.0e9]
		for gi in range(3):
			var grp: Array = [before, after, shared][gi]
			for i in range(4):
				for j in range(i + 1, 4):
					var tot: float = 0.0
					for bi in range(AnimRig.N):
						tot += rad_to_deg((grp[i].q[bi] as Quaternion).angle_to(grp[j].q[bi]))
					tot = tot / float(AnimRig.N) + absf((grp[i].h as Vector3).y - (grp[j].h as Vector3).y) * 0.5
					dmin[gi] = minf(float(dmin[gi]), tot)
		far_note.append("%s: nearest two stances %.1f at rest, %.1f after 60 ticks held (%.1f with the whole coil)" % [who, dmin[0], dmin[1], dmin[2]])
		if float(dmin[1]) < 0.75 * float(dmin[0]):
			held_far.append(far_note[far_note.size() - 1])
		for nm in sc3.charged:
			if float(AnimData.keysets[String(sc3.pre) + String(nm)].get("hold_w", 1.0)) > 0.3:
				held_far.append("%s%s takes more than 0.3 of the hold coil" % [sc3.pre, nm])
	_expect(held_far.is_empty(), "stick class: the four charge stances still read apart after a long hold, a piece takes only its hold_w of the held medium's coil: %s" % str(far_note))
	_expect(bad_run.is_empty(), "stick class: every piece draws one contact through the real solve with no NaN and nothing past a limit on screen (not: %s)" % str(bad_run.slice(0, 3)))
	_expect(held.is_empty(), "stick class: the dropping blows lower at once (76 or lower by 6 ticks, 80 after): %s" % str(held.slice(0, 3)))
	print(far_note)
	print("stick class: %d pieces resolve, are in no pick list, carry the class's timing; the charge stances read apart (%s); every piece draws through the solve (highest hand after a drop %.0f)" % [count, "four by four", worst_hand])


## The right stick's beam poses (docs/animation/stick-class.md; wave beam2, data/anim/pair_live.json `roles.<fighter>.beam`): a firing pose by aim (up and down at 45 degrees, behind him) and a snap pose, mixed in by
## `AnimFighter._beam_layer` by the beam's own line. Checked on a staged beam: each aim draws its own pose (the hand higher up, lower down, behind him), nothing is NaN or past a limit on screen, the snap-beam
## draws its own pose, and a fighter who has none of the ids (and the switch off) casts exactly as before.
func _beam_scene(S: SimState, id: String, ang: float, life: float, t: float) -> AnimFighter:
	var f0 = S.fighters[0]
	var f1 = S.fighters[1]
	f0.id = id
	f1.id = "RIVAL" if id == "PROTAGONIST" else "PROTAGONIST"
	RenderAnim._fighters.clear()
	AnimData.ensure_fighter(String(f0.id))
	AnimData.ensure_fighter(String(f1.id))
	f0.x = 500.0
	f1.x = 560.0
	for f in [f0, f1]:
		f.y = 0.0
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
	f0.beamCharge = null
	S.dirS.ex = null
	var b := SimState.Beam.new()
	b.A = f0
	b.ox = f0.x
	b.oy = 50.0
	b.ux = cos(ang) * float(f0.face)
	b.uy = sin(ang)
	b.len = 600.0
	b.t = t
	b.life = life
	S.beams.clear()
	S.beams.append(b)
	var af: AnimFighter = null
	for k in range(8):
		S.tick = 2000 + k
		S.T = 300.0 + float(k) / 60.0
		var te := SimState.FxEvent.new()
		te.type = "tick"
		te.dt = 1.0 / 60.0
		te.frozen = false
		RenderAnim.consume(S, [te])
		b.t = t
		af = RenderAnim.solve(S, f0)
	return af


func _test_beam_aim() -> void:
	# the live game loads `shared` of pair_live.json for the pair: the wave of the beam poses has to be named there, and the ids the roles name have to be in it
	var pl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/pair_live.json"))
	var bp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/waves/beam2.poses.json")).get("poses", {})
	var missing: Array = []
	for who in ["protagonist", "antihero"]:
		var rb: Dictionary = pl.get("roles", {}).get(who, {}).get("beam", {})
		for k in ["fire_up", "fire_down", "fire_back", "snap"]:
			if not bp.has(String(rb.get(k, "")).replace("bn.hold.", "bn.hold.")):
				missing.append("%s %s" % [who, k])
	_expect((pl.get("shared", []) as Array).has("beam2") and missing.is_empty(), "beam aim: pair_live.json loads the beam poses' wave (`shared` names beam2) and each role's four ids are in it (not: %s)" % str(missing))
	AnimData.load_every_wave()
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var problems: Array = []
	var hands: Dictionary = {}
	var poses: Dictionary = {}
	var nan: int = 0
	var past: int = 0
	for who in ["PROTAGONIST", "RIVAL"]:
		for aim in [["toward", 0.0], ["up", PI / 4.0], ["down", -PI / 4.0], ["back", PI]]:
			var af: AnimFighter = _beam_scene(S, who, float(aim[1]), 0.95, 0.2)
			for qq in af.q:
				if is_nan(qq.x) or is_nan(qq.y) or is_nan(qq.z) or is_nan(qq.w):
					nan += 1
			past += AnimJoints.violations(af.q, af._rd.shape_key).size()
			hands[who + aim[0]] = af.socket("hand_r")
			poses[who + aim[0]] = String(af.cast.get("pose", ""))
		var sn: AnimFighter = _beam_scene(S, who, 0.0, 0.13, 0.03)
		poses[who + "snap"] = String(sn.cast.get("pose", ""))
		past += AnimJoints.violations(sn.q, sn._rd.shape_key).size()
		var h_up: Vector3 = hands[who + "up"]
		var h_to: Vector3 = hands[who + "toward"]
		var h_dn: Vector3 = hands[who + "down"]
		var h_bk: Vector3 = hands[who + "back"]
		if not (h_up.y - h_to.y >= 12.0 and h_to.y - h_dn.y >= 12.0):
			problems.append("%s: the casting hand is not higher up and lower down (%.0f, %.0f, %.0f)" % [who, h_up.y, h_to.y, h_dn.y])
		if h_bk.x > -5.0:
			problems.append("%s: the casting hand is not behind him for a beam behind (x %.0f)" % [who, h_bk.x])
		var tail: String = "protagonist" if who == "PROTAGONIST" else "antihero"
		if poses[who + "snap"] != "bn.hold.snap_" + tail:
			problems.append("%s: the snap-beam draws %s" % [who, poses[who + "snap"]])
		if poses[who + "toward"] == poses[who + "snap"]:
			problems.append("%s: a long beam draws the snap pose" % who)
	_expect(problems.is_empty() and nan == 0 and past == 0, "beam aim: each aim draws its own pose, the snap-beam its own, no NaN (%d) and nothing past a limit on screen (%d): %s" % [nan, past, str(problems.slice(0, 3))])
	# a fighter with none of the ids casts as before, switch on or off, to the last bit (the training dummy has no beam role)
	var same: int = 0
	var diff: Array = []
	for aim in [0.0, PI / 4.0, -PI / 4.0, PI]:
		RenderAnim.beam_aim_poses = true
		var a_on: AnimFighter = _beam_scene(S, "REFERENCE", float(aim), 0.95, 0.2)
		var q_on: Array = a_on.q.duplicate()
		var h_on: Vector3 = a_on.hips
		RenderAnim.beam_aim_poses = false
		var a_off: AnimFighter = _beam_scene(S, "REFERENCE", float(aim), 0.95, 0.2)
		for i in range(AnimRig.N):
			if q_on[i] != a_off.q[i]:
				diff.append("aim %.2f bone %d" % [float(aim), i])
				break
		if h_on != a_off.hips:
			diff.append("aim %.2f hips" % float(aim))
		same += 1
	RenderAnim.beam_aim_poses = true
	S.beams.clear()
	_expect(diff.is_empty(), "beam aim: a fighter with none of the aim poses casts exactly as before, switch on or off (%d aims; not: %s)" % [same, str(diff.slice(0, 3))])
	print("beam aim: each aim draws its own casting pose and the snap-beam its own for both fighters; a fighter with none casts as before")


## The 23 pieces of protag7 and rival4 (docs/animation/pieces23.md): the sim throws them from live pools, and each now draws its own key set (`named`: findable by the beat's piece, in no pick list, so
## no other blow's look changes). Legal's conditions (zip-screen.md, RL-079): fist_drop, plate_hammer and palm_heave lower at once and are never held, a tell, a victory or a taunt; the palm rises stay
## open hands, feet down.
const PIECES23 := {
	"protagonist": ["knee_hook", "back_chop", "palm_rise", "palm_lift", "lift_kick", "edge_crescent", "fist_chop", "palm_heave"],
	"antihero": ["elbow_drop", "forearm_drop", "fist_drop", "short_uppercut", "knee_lift", "arm_chop", "lift_kick", "fist_sweep", "plate_drop", "low_thrust", "gut_rise", "plate_hammer", "knee_hook", "fist_rise", "heel_backhand"],
}


func _test_pieces23() -> void:
	AnimData.load_every_wave()
	var unresolved: Array = []
	var in_picks: Array = []
	var count: int = 0
	for who in PIECES23:
		var key: String = String(AnimData.ensure_fighter("PROTAGONIST" if who == "protagonist" else "RIVAL"))
		var pre: String = "pm." if who == "protagonist" else "rm."
		for pc in PIECES23[who]:
			count += 1
			if AnimData.resolve_strike(key, "strike." + String(pc)) != pre + String(pc):
				unresolved.append("%s %s" % [who, pc])
			if AnimData.pair_lists[key].light.has(pre + String(pc)) or AnimData.pair_lists[key].heavy.has(pre + String(pc)):
				in_picks.append("%s %s" % [who, pc])
	_expect(count == 23 and unresolved.is_empty(), "pieces23: all 23 pieces resolve to their own key set (%d checked; not: %s)" % [count, str(unresolved.slice(0, 4))])
	_expect(in_picks.is_empty(), "pieces23: none is in a fighter's pick list, so no other blow's look changes (%s)" % str(in_picks.slice(0, 4)))
	# Legal: the three lower at once and are never held (a hand at 76 or lower by 6 ticks after the contact, 80 after), on the speed style and on a perfect tech press that holds the contact key
	_sm(4, {"p1": false, "p2": false})
	for i in range(10):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var press_was: bool = RenderAnim.press_styles
	var ground_was: bool = RenderAnim.ground_feet
	RenderAnim.press_styles = true
	RenderAnim.ground_feet = false
	_tier_damage = true
	var held: Array = []
	var worst_hand: float = 0.0
	for pw in [["antihero", "fist_drop"], ["antihero", "plate_hammer"], ["protagonist", "palm_heave"]]:
		for sty in [["speed", {}], ["tech", {"grade": "perfect"}]]:
			var r: Dictionary = _tier_scene(S, pw[0], sty[0], [pw[1]], [30], sty[1], "light")
			_expect(int(r.frames) == 1 and int(r.nan) == 0 and int(r.screen) == 0, "pieces23: %s %s on the %s style: %d of 1 contacts, %d NaN, %d past a limit on screen" % [pw[0], pw[1], sty[0], int(r.frames), int(r.nan), int(r.screen)])
			for tr in r.get("trace", []):
				if int(tr.dt) >= 6:
					for hk in ["abs_hand_r", "abs_hand_l"]:
						var hy: float = float(tr[hk])
						worst_hand = maxf(worst_hand, hy)
						if hy > (76.0 if int(tr.dt) == 6 else 80.0):
							held.append("%s %s (%s): a hand is at %.0f %d ticks after the contact" % [pw[0], pw[1], sty[0], hy, int(tr.dt)])
	_expect(held.is_empty(), "pieces23: fist_drop, plate_hammer and palm_heave lower at once (76 or lower by 6 ticks, 80 after): %s" % str(held.slice(0, 3)))
	RenderAnim.press_styles = press_was
	RenderAnim.ground_feet = ground_was
	S.dirS.ex = null
	# the palm rises stay open hands, feet down, in every key of the three
	var palms: Array = []
	for pc in ["palm_rise", "palm_lift", "palm_heave"]:
		for role in ["chamber", "contact", "follow"]:
			var sk: Dictionary = AnimData.raw.get("pm.%s.%s" % [pc, role], {})
			var hs: Dictionary = sk.get("hands", {})
			var fr: Array = sk.get("foot_r", [0, 0, 0])
			var fl: Array = sk.get("foot_l", [0, 0, 0])
			if sk.is_empty() or String(hs.get("r", "open")) != "open" or String(hs.get("l", "open")) != "open" or float(fr[1]) > 4.0 or float(fl[1]) > 4.0:
				palms.append("pm.%s.%s" % [pc, role])
	_expect(palms.is_empty(), "pieces23: the palm rises are open hands with both feet down in every key (not: %s)" % str(palms.slice(0, 3)))
	# never a tell, victory or taunt: no sequence, entry, moment, intro or last-stand data names one of the 23
	var ids: Array = []
	for who in PIECES23:
		for pc in PIECES23[who]:
			ids.append(("pm." if who == "protagonist" else "rm.") + String(pc))
	var named_in: Array = []
	for fn2 in ["moments.json", "intro.json", "laststand.json", "agency.json", "cues.json", "winner.json", "chain.json", "clinch.json", "personality.json", "zip.json", "flight.json", "ground.json", "forms.json"]:
		var txt: String = FileAccess.get_file_as_string("res://data/anim/" + fn2)
		for id in ids:
			if txt.contains("\"" + String(id) + "."):
				named_in.append("%s in %s" % [id, fn2])
	_expect(named_in.is_empty(), "pieces23: no tell, victory, taunt, intro or moment names one of the 23 (%s)" % str(named_in.slice(0, 3)))
	print("pieces23: 23 pieces resolve to their own key sets and are in no pick list; fist_drop, plate_hammer and palm_heave lower at once (highest hand %.0f from 6 ticks on, both styles); the palm rises are open hands with feet down; nothing names them as a tell or a taunt" % worst_hand)


## The braced stop at the end of a rush (docs/animation/rush-brace.md): a staged lunge of the first seat at a pack body 300 units off, on the ground, read around the tick the blow lands. With the switch on the pelvis sinks at least 4 units
## on the arrival and the blow's contact solve is whole on the landing tick as before; the stop has let go (the pelvis within 1.5 units of the run with it off) by 9 ticks after; with the switch off nothing changes from a run with the layer's data gone.
func _rb_run(on: bool) -> Dictionary:
	RenderAnim.rush_brace = on
	_sm(7, {"p1": false, "p2": true}, {"horde": true})
	var S: SimState = main.host.S
	var P = S.fighters[0]
	var ready: bool = false
	while main.host.ticks < 600 and not ready:
		main.frame(1.0 / 60.0)
		var G = S.fighters[2]
		if G.hd.phase == 2 and not G.out and main.host.ticks > 150:
			ready = true
	var M = S.fighters[2]
	P.y = WorldWater.floorAt(S, P.x, P.z)
	var af: AnimFighter = RenderAnim.fighter(S, P)
	M.x = SimWrap.wrap(P.x + 300.0 * P.face)
	M.y = P.y
	M.vx = 0.0
	M.vy = 0.0
	M.hd.phase = 2
	M.hd.worth = 999.0
	S.horde.mark[0] = 2
	DirHorde._throwAt(S, P, 1, 2)
	var land: int = int(P.hd.at)
	var out: Dictionary = {"before": 0.0, "low": 999.0, "late": 0.0, "braces": 0, "ci_w": -1.0, "rush": false, "btick": -99, "bon": false, "bon9": true, "land": land}
	for t in range(40):
		if int(P.hd.at) != 0:
			land = int(P.hd.at)
		M.hd.worth = 999.0
		for q in range(2, 5):
			S.fighters[q].hd.ready = S.tick + 600
		main.frame(1.0 / 60.0)
		var dt: int = main.host.ticks - land
		var py: float = af.socket("pelvis").y
		if af._rushing:
			out.rush = true
		if dt == -1:
			out.before = py
		if dt >= 0 and dt <= 4:
			out.low = minf(float(out.low), py)
		if dt == 0:
			out.ci_w = af._ci_w
			out.land = main.host.ticks
		if dt >= 1 and dt <= 3 and int(af.brace.get("tick", -1)) >= 0:
			out.btick = int(af.brace.tick)
			out.bon = bool(af.brace.on)
		if dt == 9:
			out.late = py
			out.bon9 = bool(af.brace.get("on", false))
	out.braces = int(af.debug.get("braces", 0))
	return out


func _test_rush_brace() -> void:
	AnimData.load_every_wave()
	var was_b: bool = RenderAnim.rush_brace
	var was_s: bool = RenderAnim.horde_strikes
	var was_p: bool = RenderAnim.horde_poses
	var was_c: bool = RenderAnim.debug_checks
	RenderAnim.horde_strikes = true
	RenderAnim.horde_poses = true
	RenderAnim.debug_checks = true
	var off: Dictionary = _rb_run(false)
	var on: Dictionary = _rb_run(true)
	var sink: float = float(on.before) - float(on.low)
	_expect(bool(on.rush) and bool(off.rush), "rush brace: the staged blow is a lunge (a rush drawn: on %s, off %s)" % [str(on.rush), str(off.rush)])
	_expect(int(off.braces) == 0 and absf(float(off.before) - float(off.low)) < 2.5, "rush brace: switched off nothing is braced (%d braces, the pelvis moves %.1f units at the landing)" % [int(off.braces), float(off.before) - float(off.low)])
	_expect(int(on.braces) >= 5 and sink >= 4.0, "rush brace: on, the pelvis sinks %.1f units on the arrival (4 wanted; %d frames braced)" % [sink, int(on.braces)])
	_expect(absf(float(on.late) - float(off.late)) <= 1.5, "rush brace: it has let go by 9 ticks after the landing (the pelvis %.1f units from the run with the switch off; 1.5 allowed)" % absf(float(on.late) - float(off.late)))
	_expect(float(on.ci_w) >= 0.99 and float(off.ci_w) >= 0.99, "rush brace: the contact solve is whole on the landing tick either way (%.2f on, %.2f off)" % [float(on.ci_w), float(off.ci_w)])
	_expect(bool(on.bon) and absi(int(on.btick) - int(on.land)) <= 1 and not bool(on.bon9), "rush brace: the cue VFX reads (AnimFighter.brace) is on at the arrival with its tick (%d, the blow lands on %d; 1 allowed) and is off by 9 ticks after (on %s, off %s)" % [int(on.btick), int(on.land), str(on.bon), str(not bool(on.bon9))])
	RenderAnim.rush_brace = was_b
	RenderAnim.horde_strikes = was_s
	RenderAnim.horde_poses = was_p
	RenderAnim.debug_checks = was_c


## The body hop at a heavy blow's hold end (docs/animation/set-back-latch.md): a heavy thrown at a pack body 70 units off, the drawn pelvis read for 14 ticks after the contact. A body set back to reach the defender followed
## the limb home, and when the hold ended it moved forward up to 16 units in one tick. With the latch on no tick after the contact moves it more than 10 (the worst of 16 heavies; 7.96 measured, 13.6 without it).
func _sb_run(on: bool) -> float:
	RenderAnim.step_latch = on
	_sm(7, {"p1": false, "p2": true}, {"horde": true})
	var S: SimState = main.host.S
	var P = S.fighters[0]
	var ready: bool = false
	while main.host.ticks < 600 and not ready:
		main.frame(1.0 / 60.0)
		var G = S.fighters[2]
		if G.hd.phase == 2 and not G.out and main.host.ticks > 150:
			ready = true
	var M = S.fighters[2]
	var af: AnimFighter = RenderAnim.fighter(S, P)
	var worst: float = 0.0
	for n in range(48):
		var w: int = 1 + n / 16   # sixteen lights, sixteen mediums, then sixteen heavies: the piece a press plays follows the blow's number, and the hopping ones come up in this run
		M.x = SimWrap.wrap(P.x + 70.0 * P.face)
		M.y = P.y
		M.vx = 0.0
		M.vy = 0.0
		M.hd.phase = 2
		M.hd.worth = 999.0
		S.horde.mark[0] = 2
		DirHorde._throwAt(S, P, w, 2)
		var land: int = int(P.hd.at)
		var last: float = 0.0
		for t in range(48):
			if int(P.hd.at) != 0:
				M.x = SimWrap.wrap(P.x + 70.0 * P.face)
				M.y = P.y
				land = int(P.hd.at)
			M.hd.worth = 999.0
			for q in range(2, 5):
				S.fighters[q].hd.ready = S.tick + 600
			main.frame(1.0 / 60.0)
			var dt: int = main.host.ticks - land
			var px: float = af.socket("pelvis").x
			if w == 3 and dt >= 2 and dt <= 14:
				worst = maxf(worst, absf(px - last))
			last = px
	return worst


func _test_setback_hop() -> void:
	AnimData.load_every_wave()
	var was_l: bool = RenderAnim.step_latch
	var was_s: bool = RenderAnim.horde_strikes
	var was_p: bool = RenderAnim.horde_poses
	RenderAnim.horde_strikes = true
	RenderAnim.horde_poses = true
	var off: float = _sb_run(false)
	var on: float = _sb_run(true)
	_expect(on <= 10.0, "set-back latch: after a heavy's contact no tick moves the drawn pelvis more than %.1f units (10 allowed)" % on)
	_expect(off >= 11.0, "set-back latch: the control, with the latch off the body hops %.1f units in a tick (11 or more, or the row reads nothing)" % off)
	RenderAnim.step_latch = was_l
	RenderAnim.horde_strikes = was_s
	RenderAnim.horde_poses = was_p


## The last solved poses kept during a rush (docs/animation/rush-brace.md, "The kept poses"): a staged lunge of the first seat at a pack body 300 units off. While it flies press_pose(0 to 4) hands VFX five real poses with
## their world positions, each a tick apart and strung along the path; with the switch off only what a styled blow keeps remains.
func _rr_run(on: bool) -> Dictionary:
	RenderAnim.rush_ring = on
	_sm(7, {"p1": false, "p2": true}, {"horde": true})
	var S: SimState = main.host.S
	var P = S.fighters[0]
	var ready: bool = false
	while main.host.ticks < 600 and not ready:
		main.frame(1.0 / 60.0)
		var G = S.fighters[2]
		if G.hd.phase == 2 and not G.out and main.host.ticks > 150:
			ready = true
	var M = S.fighters[2]
	P.y = WorldWater.floorAt(S, P.x, P.z)
	var af: AnimFighter = RenderAnim.fighter(S, P)
	M.x = SimWrap.wrap(P.x + 300.0 * P.face)
	M.y = P.y
	M.vx = 0.0
	M.vy = 0.0
	M.hd.phase = 2
	M.hd.worth = 999.0
	S.horde.mark[0] = 2
	DirHorde._throwAt(S, P, 1, 2)
	var out: Dictionary = {"flew": 0, "five": 0, "ordered": true, "moved": 0, "real": true, "kept": 0, "ticked": true}
	for t in range(40):
		M.hd.worth = 999.0
		for q in range(2, 5):
			S.fighters[q].hd.ready = S.tick + 600
		main.frame(1.0 / 60.0)
		if af._rushing:
			out.flew += 1
			if af.press_ring.size() >= 5:
				out.five += 1
				var last_t: float = -1.0
				for b in range(4, -1, -1):
					var e: Dictionary = af.press_pose(b)
					if e.is_empty() or e.q.size() != AnimRig.N or not is_finite(float(e.hips.y)):
						out.real = false
						continue
					if float(e.T) <= last_t:
						out.ordered = false
					if int(e.get("tick", -1)) < 0 or not e.has("curl"):
						out.ticked = false
					last_t = float(e.T)
				var span: float = absf(SimWrap.sdx(float(af.press_pose(4).pos.x), float(af.press_pose(0).pos.x)))
				if span >= 4.0:
					out.moved = int(out.moved) + 1
	out.kept = af.press_ring.size()
	return out


func _test_rush_ring() -> void:
	AnimData.load_every_wave()
	var was_r: bool = RenderAnim.rush_ring
	var was_s: bool = RenderAnim.horde_strikes
	var was_p: bool = RenderAnim.horde_poses
	RenderAnim.horde_strikes = true
	RenderAnim.horde_poses = true
	var on: Dictionary = _rr_run(true)
	var off: Dictionary = _rr_run(false)
	_expect(int(on.flew) >= 6, "rush ring: the staged lunge flies for %d ticks (6 or more)" % int(on.flew))
	_expect(int(on.five) >= int(on.flew) - 5 and bool(on.real), "rush ring: five poses are kept from the sixth tick of the flight (%d of %d ticks, every one a full pose)" % [int(on.five), int(on.flew)])
	_expect(bool(on.ordered) and int(on.moved) * 2 >= int(on.five), "rush ring: press_pose(4) to (0) run forward in time and the copies are strung along the path (ordered %s; the five span 4 units or more on %d of %d ticks)" % [str(on.ordered), int(on.moved), int(on.five)])
	_expect(bool(on.ticked), "rush ring: every kept pose carries the tick it was solved on and the hands' curl (VFX's capsule read needs both)")
	_expect(int(off.five) <= 2 and int(off.five) < int(on.five), "rush ring: with the switch off the flight keeps next to nothing (%d ticks with five, against %d on)" % [int(off.five), int(on.five)])
	RenderAnim.rush_ring = was_r
	RenderAnim.horde_strikes = was_s
	RenderAnim.horde_poses = was_p


## The new ground (World's planet change): the one row of this check that plays it. A throw, a slam and a hit at a house on planet 4, big, stepped and drawn by the game.
func _test_new_ground() -> void:
	var NG = load("res://sim/world/tools/new_ground.gd")
	WorldPin.newPlanet()
	_sm(7, {"p1": false, "p2": false}, NG.SETUP.duplicate())
	var S: SimState = main.host.S
	for kind in NG.KINDS:
		var st: Dictionary = NG.send(S, kind)
		for i in range(NG.TICKS):
			main.frame(DT)
		var why: String = NG.failed(S, st)
		_expect(why == "", "new ground (planet 4, big): the %s is drawn and does its work (%s)" % [kind, why])
	WorldPin.oldPlanet()
