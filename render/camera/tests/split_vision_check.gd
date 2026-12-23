extends SceneTree
## The split vision's two switches (docs/camera/split-vision.md). eased_merge: two pictures are never blended, in real AI fights. split_ignores_power: the split opens at the same distance at any power, and the line moves over time.
##   godot --headless --path . --script res://render/camera/tests/split_vision_check.gd

var fails: int = 0
var checks: int = 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL ", what)


func _match(seed: int) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": true, "p2": true}, {"planet": 7, "touch": 1, "planetGen": 3, "intro": false, "horde": false})   # a duel: a setup that names no "horde" plays a Pile-On in Orb's state
	S.dt = SplitRig.DT
	return S


func _step(S: SimState, rig: SplitRig) -> SplitFrame:
	SimCore.step(S)
	var ev: Array = S.out.fx.duplicate()
	S.out.fx.clear()
	S.out.feed.clear()
	rig.step(S, 1280.0, 720.0, ev)
	return rig.current()


func _merge() -> void:
	var closings: int = 0
	var left_apart: float = 0.0
	for seed in [12345, 2, 5]:   # (seed 5 since GW1b: with its slower flight the first two give one merge between them, and the row needs two to judge)
		var S: SimState = _match(seed)
		var rig := SplitRig.new()
		rig.eased_merge = true
		rig.reset(S, 1280.0, 720.0)
		var soft: int = 0
		var part: int = 0
		var prev_mode: String = "merged"
		var last_gap: float = 0.0
		for t in range(3600):
			var f: SplitFrame = _step(S, rig)
			if f.feather > 0.0:
				soft += 1
			if f.line_alpha != 0.0 and f.line_alpha != 1.0:
				part += 1
			if f.mode == "merged" and prev_mode == "closing":
				closings += 1
				left_apart = maxf(left_apart, last_gap)
			var A = S.fighters[0]
			var mx: float = SimWrap.wrap(A.x + 0.5 * SimWrap.sdx(A.x, S.fighters[1].x))
			var my: float = 0.5 * (A.y + S.fighters[1].y)
			last_gap = (f.screen_pos(0, mx, my) - f.screen_pos(1, mx, my)).length()
			prev_mode = f.mode
		_ok(soft == 0, "seed %d: %d ticks with a soft edge" % [seed, soft])
		_ok(part == 0, "seed %d: %d ticks with a part-faded line" % [seed, part])
	_ok(closings >= 2, "only %d merges to judge" % closings)
	_ok(left_apart < 3.0, "the line went with the pictures still %.1f px apart" % left_apart)
	print("merge: %d merges, the pictures at most %.1f px apart when the line goes" % [closings, left_apart])


func _power() -> void:
	# one flight, both at power 4: the split must open at about the same distance as at power 1
	# (pinned to the field world as main lays it: World's plans.everywhere, on in the 9 November data, lays every place and moves the ground
	# under this staged flight. split_ignores_power is a switch only this check turns on; no build reads it)
	WorldPlan.everywhereOverride = 0
	var at: Array = []
	for tier in [1.0, 4.0]:
		var S: SimState = _match(12345)
		var rig := SplitRig.new()
		rig.split_ignores_power = true
		rig.reset(S, 1280.0, 720.0)
		var open_at: float = -1.0
		var x0: float = S.fighters[0].x
		var biggest: float = 0.0
		var last: float = rig._r_split()
		for t in range(900):
			S.fighters[0].tier = tier
			S.fighters[1].tier = tier
			var d: float = 300.0 if t < 500 else 300.0 + (t - 500) * 8.0
			S.fighters[0].ai = null
			S.fighters[1].ai = null
			S.fighters[0].state = "free"
			S.fighters[1].state = "free"
			S.fighters[0].x = SimWrap.wrap(x0 - d * 0.5)
			S.fighters[1].x = SimWrap.wrap(x0 + d * 0.5)
			S.fighters[0].y = WorldTerrain.groundY(S, S.fighters[0].x) + 500.0
			S.fighters[1].y = WorldTerrain.groundY(S, S.fighters[1].x) + 500.0
			S.fighters[0].vx = 0.0
			S.fighters[1].vx = 0.0
			var f: SplitFrame = _step(S, rig)
			biggest = maxf(biggest, absf(rig._r_split() - last))
			last = rig._r_split()
			if t >= 500 and open_at < 0.0 and rig.split_wanted:
				open_at = d
		at.append(open_at)
		_ok(open_at > 0.0, "power %.0f: the split never opened" % tier)
		_ok(biggest <= CamParams.R_SPLIT * SplitRig.DT / CamParams.SPLIT_POWER_EASE + 1e-9, "the line jumped %f in a tick" % biggest)
	WorldPlan.everywhereOverride = -1
	print("the split opened at %.0f apart at power 1, %.0f at power 4" % [at[0], at[1]])
	_ok(absf(float(at[0]) - float(at[1])) < 0.1 * float(at[0]), "the split's distance moved with power: %.0f and %.0f" % [at[0], at[1]])


## hud_anchor never hands out a place from behind the camera (an empty second seat waits 400 body heights up: UI was given a height over 100,000
## pixels). Every point of a spread round a tilted picture: near the screen, exactly screen_pos's; anywhere, within HUD_FAR screens, on the same side.
func _anchor() -> void:
	var f := SplitFrame.new()
	f.vw = 1280.0
	f.vh = 720.0
	f.active = [true, false]
	f.cam_x = [1000.0, 1000.0]
	f.cam_y = [2000.0, 2000.0]
	f.cam_z = [0.7, 0.7]
	f.focus_z = [0.0, 0.0]
	var wild := 0
	for pitch in [0.0, -4.0, -25.0, 12.0]:
		f.pitch = pitch
		for dx in [-30000.0, -900.0, -5.0, 0.0, 300.0, 30000.0]:
			for dy in [-30000.0, -400.0, 0.0, 250.0, 3000.0, 30000.0]:
				for z in [-400.0, 0.0, 900.0, 1800.0]:
					var p: Vector2 = f.screen_pos(0, 1000.0 + dx, 2000.0 + dy + CamParams.CHEST, z)
					var h: Dictionary = f.hud_anchor(0, 1000.0 + dx, 2000.0 + dy, z)
					var q: Vector2 = h["pos"]
					if absf(p.x) > 100000.0 or absf(p.y) > 100000.0:
						wild += 1
					_ok(absf(q.x - 640.0) <= 1280.0 * 4.6 and absf(q.y - 360.0) <= 720.0 * 4.6 and float(h["h"]) <= 720.0 * 4.0, "hud_anchor says %s, height %.0f, at pitch %.0f" % [str(q), h["h"], pitch])
					if absf(p.x - 640.0) <= 1280.0 and absf(p.y - 360.0) <= 720.0:
						_ok(q == p, "hud_anchor moved a point near the screen: %s for %s" % [str(q), str(p)])
					_ok(signf(q.x - 640.0) == signf(p.x - 640.0) or absf(p.x - 640.0) < 1.0, "hud_anchor turned a point to the other side: %s for %s" % [str(q), str(p)])
	_ok(wild > 0, "the spread has no point that used to run away, so it shows nothing")


## One picture on the screen: both fighters are read in it. Whichever slot is asked, and on whichever side of where the divider would be, a body in the
## picture is "visible" at the place it is drawn; a body off the picture is not. With both panes up, each slot is still read in its own, on its own side.
func _one_picture() -> void:
	var f := SplitFrame.new()
	f.vw = 1280.0
	f.vh = 720.0
	f.cam_x = [1000.0, 1300.0]
	f.cam_y = [2000.0, 2000.0]
	f.cam_z = [0.7, 0.7]
	f.focus_z = [0.0, 0.0]
	f.feather = 0.0
	for shown in [0, 1]:
		f.active = [shown == 0, shown == 1]
		for slot in [0, 1]:
			for dx in [-500.0, -10.0, 10.0, 500.0]:
				var wx: float = float(f.cam_x[shown]) + dx
				var drawn: Vector2 = f.screen_pos(shown, wx, 2000.0 + CamParams.CHEST)
				var h: Dictionary = f.hud_anchor(slot, wx, 2000.0, 0.0)
				_ok(bool(h["visible"]) and (h["pos"] as Vector2) == drawn and f.sees(slot, wx, 2000.0), "one picture (pane %d), slot %d, %.0f off its middle: visible %s at %s, drawn at %s" % [shown, slot, dx, h["visible"], h["pos"], drawn])
			var far_x: float = float(f.cam_x[shown]) + 3000.0
			_ok(not bool(f.hud_anchor(slot, far_x, 2000.0, 0.0)["visible"]) and not f.sees(slot, far_x, 2000.0), "one picture (pane %d), slot %d: a body off the picture reads visible" % [shown, slot])
	f.active = [true, true]
	for slot in [0, 1]:
		var side: float = -200.0 if slot == 0 else 200.0
		_ok(bool(f.hud_anchor(slot, float(f.cam_x[slot]) + side, 2000.0, 0.0)["visible"]), "two panes, slot %d on its own side: not visible" % slot)
		_ok(not bool(f.hud_anchor(slot, float(f.cam_x[slot]) - side, 2000.0, 0.0)["visible"]), "two panes, slot %d past the divider: visible" % slot)


func _initialize() -> void:
	_merge()
	_power()
	_anchor()
	_one_picture()
	print("split_vision_check: %d checks, %d failed" % [checks, fails] if fails > 0 else "split_vision_check: %d checks passed" % checks)
	quit(1 if fails > 0 else 0)
