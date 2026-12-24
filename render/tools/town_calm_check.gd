extends "res://render/tools/house_foot_check.gd"
## The town's calm while the view moves fast past it (Rendering, 2026-12-23; RenderLook.CALM_FAST, trial row calm_town), through the game's own main: a tier 4 throw toward the rival with the
## split screen and Reduce flashing on, every pane on every tick from the set-down to STILL ticks after the thrown fighter stands. The view's travel is measured here from the camera, not taken from
## the code under test. It passes when
##   - when a half of the split first moves at FAST pixels a tick or more, two thirds of the calm is there, and all of it from the fourth such tick: it began with the blow;
##   - it never comes on in a view that hardly moves with nobody thrown, never by more than STEP a tick, and goes no faster than over a second, so no step of it can be seen;
##   - it is gone again at the end, and was never there before the throw;
##   - with Reduce flashing off, or without its key, there is none.
##   godot --headless --path . --script res://render/tools/town_calm_check.gd [-- --x=23200 --tier=4 --planet=7]
## --late: the calm waits for the view to move. It must fail.

const FAST: float = 40.0
const SLOW: float = 5.0
const STEP: float = 0.13

var t_at := {}          # pane -> [tick, cam x, calm]
var t_fast: int = 0
var t_late: int = 0
var t_run := {}         # pane -> its fast ticks so far
var t_late_at: String = ""
var t_first: String = "the second pane never came on"
var t_jump: float = 0.0   # the most it rose in a tick in a view that hardly moved
var t_rise: float = 0.0   # ... the most it rose in any
var t_drop: float = 0.0   # ... and the most it fell in any
var t_most: float = 0.0
var t_end := {}
var t_front: float = 0.0


func _look(_what: String) -> void:
	pass


func _count(what: String) -> void:
	var tk: int = main.host.ticks
	for pw in _panes():
		var q: int = main.panes.find(pw)
		var both: Vector2 = pw.planet._bld_mat.get_shader_parameter("calm_town")
		var calm: float = both.x   # behind the fight; what stands in front passes faster, so it is never less calm
		t_front = minf(t_front, both.y - both.x)
		var at: Array = t_at.get(q, [])
		var fresh: bool = at.is_empty() or tk - int(at[0]) > 1
		if not at.is_empty() and tk == int(at[0]):
			continue
		if fresh and q > 0 and t_at.has(0):
			at = [tk - 1, t_at[0][1], 0.0, true]   # a pane that comes on: what it shows was in the first pane's picture
			if t_first.begins_with("the second"):
				t_first = "the second pane comes on at tick %d with %.2f of it" % [tk, calm]
		if not at.is_empty() and int(at[0]) >= tk - 1:
			var px: float = absf(SimWrap.sdx(at[1], pw.view_cam_x)) * 360.0 / (tan(deg_to_rad(pw.cam_rig.fov) * 0.5) * (pw.cam_rig.position.z + absf(RenderLook.CALM_FAST_Z.x)))
			if px >= FAST and px < RenderLook.CALM_FAST_CUT:
				t_fast += 1
				t_run[q] = int(t_run.get(q, 0)) + 1
				if calm < (0.99 if t_run[q] > 3 else 0.65):
					t_late += 1
					t_late_at = "%s, pane %d, tick %d: %.0f px and %.2f of it" % [what, q, tk, px, calm]
			if not at[3] and (q == 0 or pw.sky_own >= 1.0):   # (as the split closes a second pane's becomes the first's)
				t_rise = maxf(t_rise, calm - float(at[2]))
				if px < SLOW and not main.host.S.fighters.any(func(f) -> bool: return f.state == "launched"):
					t_jump = maxf(t_jump, calm - float(at[2]))
				t_drop = maxf(t_drop, float(at[2]) - calm)
		t_most = maxf(t_most, calm)
		t_at[q] = [tk, pw.view_cam_x, calm, false]
		t_end[q] = [tk, calm]


func _one(calm: bool, key: bool) -> void:
	RenderSeeThrough.calm = key
	t_at.clear()
	t_run.clear()
	t_most = 0.0
	_begin(int(opt.seed))
	main.ui_hud.opts["reduce_flashing"] = calm   # the player's own setting
	main.ui_hud.opts["reduced_motion"] = false
	_throw(float(opt.x))
	for _k in range(int(RenderLook.CALM_FAST_HOLD_S / SimConst.DT)):   # it holds before it goes
		_frame(SimIntent.new())
		_count("the rest")


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true
	main.split_view = SplitView.new()
	main.add_child(main.split_view)
	main.split_view.attach(main)
	PaneWorld.calm_ahead = not has.has("late")
	_one(true, true)
	var ok: bool = _say(t_fast > 5 and t_late == 0, "a view that moves %.0f px a tick or more is calm: %d looks, %d late%s; %s" % [FAST, t_fast, t_late, "" if t_late == 0 else " (the last: %s)" % t_late_at, t_first])
	ok = _say(t_jump <= 0.07 and t_rise <= STEP and t_drop <= 0.02 and t_drop > 0.0, "in a view that hardly moves it rises by %.3f a tick at the most, in any by %.3f, and it goes by %.3f at the most" % [t_jump, t_rise, t_drop]) and ok
	ok = _say(t_front >= -0.03, "what stands in front of the fight is never calmed later or less (%.3f)" % t_front) and ok
	var left: float = 0.0
	for q in t_end:
		if int(t_end[q][0]) == main.host.ticks:
			left = maxf(left, float(t_end[q][1]))
	ok = _say(left == 0.0 and t_most == 1.0, "it is gone %d ticks after the fighter stands (%.2f left)" % [STILL + int(RenderLook.CALM_FAST_HOLD_S / SimConst.DT), left]) and ok
	_one(false, true)
	var off: float = t_most
	_one(true, false)
	ok = _say(off == 0.0 and t_most == 0.0, "with Reduce flashing off there is none (%.2f), nor without its key (%.2f)" % [off, t_most]) and ok
	print("town calm check %s" % ("passed" if ok else "FAILED"))
	quit(0 if ok else 1)


func _say(ok: bool, what: String) -> bool:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	return ok
